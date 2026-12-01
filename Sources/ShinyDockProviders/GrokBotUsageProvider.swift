import Foundation
import ShinyDockCore

/// Grok Bot's weekly allowance, read from the small JSON cache the Grok Bot app keeps for its
/// own usage meter: ~/Library/Application Support/Grok Bot/sand-client-persistence/<name>.blob,
/// where <name> is base32 of "sand.client.slice.account.grok|<user id>.weekly-usage.cache".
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
        guard let file = Self.cacheFile(in: directory), let data = try? Data(contentsOf: file) else {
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

    /// Finds the blob by decoding file names (so no user id is hard-coded); if the naming
    /// scheme changes, falls back to the newest small blob that looks like a usage reading.
    static func cacheFile(in directory: URL) -> URL? {
        let keys: [URLResourceKey] = [.contentModificationDateKey, .fileSizeKey]
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: keys) else { return nil }
        let blobs = files.filter { $0.pathExtension == "blob" }
            .map { url -> (URL, Date, Int) in
                let values = try? url.resourceValues(forKeys: Set(keys))
                return (url, values?.contentModificationDate ?? .distantPast, values?.fileSize ?? .max)
            }
            .sorted { $0.1 > $1.1 }
        if let named = blobs.first(where: { decodedName($0.0)?.hasSuffix(".weekly-usage.cache") == true }) {
            return named.0
        }
        return blobs.first { $0.2 < 8192 && (try? Data(contentsOf: $0.0)).flatMap { parse($0) } != nil }?.0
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
