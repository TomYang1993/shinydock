import Foundation
import ShinyDockCore

/// Grok Bot's weekly allowance, read from the small JSON cache the Grok Bot app keeps for its
/// own usage meter in ~/Library/Application Support/Grok Bot/sand-client-persistence.
/// The cache key is in the filename (.blob) or on the first line (.kblob).
///
/// UNOFFICIAL and local: no network, no login, no Keychain. The app refreshes the cache itself
/// (at least when it starts), so the reading can be hours old; the chip shows when it was read.
public struct GrokBotUsageProvider: Provider {
    public let id: String
    public let displayName = "Grok Bot usage"
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = []
    let directory: URL

    public static var defaultDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Grok Bot/sand-client-persistence")
    }

    public init(id: String, target: TileTarget, refreshInterval: TimeInterval = 300,
                directory: URL = GrokBotUsageProvider.defaultDirectory) {
        self.id = id
        self.target = target
        self.refreshInterval = refreshInterval
        self.directory = directory
    }

    public func fetch() async throws -> Snapshot {
        guard let data = Self.cacheData(in: directory) else {
            throw ProviderError.waiting("Open Grok Bot once so it saves your weekly usage")
        }
        guard let reading = Self.parse(data) else {
            throw ProviderError.badResponse("Grok Bot's usage cache changed format")
        }
        return Snapshot(providerID: id, target: target, metrics: reading.metrics,
                        fetchedAt: reading.readAt ?? Date(), reliability: .unofficial)
    }

    struct Reading { let metrics: [Metric]; let readAt: Date? }

    /// {"value": {"reading": {"readAtMs": …, "usage": {"percentUsed": 13.7, "nextResetMs": …}}}}
    static func parse(_ data: Data, now: Date = Date()) -> Reading? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let value = root["value"] as? [String: Any],
              let reading = value["reading"] as? [String: Any],
              let usage = reading["usage"] as? [String: Any],
              let percent = (usage["percentUsed"] as? NSNumber)?.doubleValue else { return nil }
        let resets = (usage["nextResetMs"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue / 1000) }
        let readAt = (reading["readAtMs"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue / 1000) }
        // Past the reset time the week has restarted, even if the app hasn't re-read it yet.
        let expired = resets.map { $0 <= now } ?? false
        var metrics: [Metric] = [.gauge(label: "Wk", fraction: expired ? 0 : min(max(percent / 100, 0), 1),
                                        resetsAt: expired ? nil : resets)]
        if usage["wouldRefuseSend"] as? Bool == true, !expired {
            metrics.append(.status(.critical, message: "Limit reached"))
        }
        return Reading(metrics: metrics, readAt: readAt)
    }

    /// Both formats can coexist during migration. Prefer the newest weekly usage key.
    static func cacheData(in directory: URL) -> Data? {
        let keys: [URLResourceKey] = [.contentModificationDateKey, .fileSizeKey]
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: keys) else { return nil }
        let blobs = files.filter { $0.pathExtension == "blob" || $0.pathExtension == "kblob" }
            .map { url -> (URL, Date, Int) in
                let values = try? url.resourceValues(forKeys: Set(keys))
                return (url, values?.contentModificationDate ?? .distantPast, values?.fileSize ?? .max)
            }
            .sorted { $0.1 > $1.1 }
        let suffix = ".weekly-usage.cache"
        for (url, _, size) in blobs {
            if url.pathExtension == "kblob" {
                // Long keys use opaque filenames. The first line is a JSON string, followed
                // by the same JSON payload as a .blob. Skip large files such as transcripts.
                guard size < 8192, let data = try? Data(contentsOf: url),
                      let newline = data.firstIndex(of: 0x0A),
                      let key = try? JSONDecoder().decode(String.self, from: data[..<newline]),
                      key.hasSuffix(suffix) else { continue }
                return Data(data[(newline + 1)...])
            }
            if decodedName(url)?.hasSuffix(suffix) == true {
                return try? Data(contentsOf: url)
            }
        }
        // Preserve the fallback for unrecognized legacy filenames.
        for (url, _, size) in blobs where url.pathExtension == "blob" && size < 8192 {
            if let data = try? Data(contentsOf: url), parse(data) != nil { return data }
        }
        return nil
    }

    static func decodedName(_ url: URL) -> String? {
        let stem = url.deletingPathExtension().lastPathComponent
        for alphabet in ["ABCDEFGHIJKLMNOPQRSTUVWXYZ234567", "0123456789ABCDEFGHIJKLMNOPQRSTUV"] {
            if let data = base32Decode(stem, alphabet: alphabet),
               let text = String(data: data, encoding: .utf8) {
                return text.removingPercentEncoding ?? text
            }
        }
        return nil
    }

    static func base32Decode(_ string: String, alphabet: String) -> Data? {
        let table = Dictionary(uniqueKeysWithValues: alphabet.enumerated().map { ($1, UInt32($0)) })
        var buffer: UInt32 = 0, bits = 0
        var bytes: [UInt8] = []
        for char in string.uppercased() where char != "=" {
            guard let value = table[char] else { return nil }
            buffer = (buffer << 5) | value
            bits += 5
            if bits >= 8 {
                bits -= 8
                bytes.append(UInt8((buffer >> UInt32(bits)) & 0xFF))
            }
        }
        return bytes.isEmpty ? nil : Data(bytes)
    }
}
