import Foundation
import ShinyDockCore

/// UNOFFICIAL. The Codex CLI writes session rollouts to ~/.codex/sessions/**/*.jsonl and
/// recent versions include `rate_limits` (primary = 5h window, secondary = weekly) in
/// token_count events. The format is undocumented and has changed between releases, so
/// parsing is deliberately tolerant. Numbers only update while Codex is being used.
public struct CodexUsageProvider: Provider {
    public let id: String
    public let displayName = "Codex usage"
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = []
    let sessionsDir: URL

    public init(id: String, target: TileTarget, refreshInterval: TimeInterval = 120,
                sessionsDir: URL = FileManager.default.homeDirectoryForCurrentUser
                    .appendingPathComponent(".codex/sessions")) {
        self.id = id
        self.target = target
        self.refreshInterval = refreshInterval
        self.sessionsDir = sessionsDir
    }

    public func fetch() async throws -> Snapshot {
        guard let file = Self.newestRollout(in: sessionsDir) else {
            throw ProviderError.badResponse("No Codex sessions found in \(sessionsDir.path)")
        }
        let tail = try Self.readTail(of: file, bytes: 512 * 1024)
        let metrics = Self.parseLatestRateLimits(jsonl: tail)
        guard !metrics.isEmpty else { throw ProviderError.badResponse("No rate_limits in latest Codex session") }
        return Snapshot(providerID: id, target: target, metrics: metrics, reliability: .unofficial)
    }

    static func newestRollout(in dir: URL) -> URL? {
        let keys: [URLResourceKey] = [.contentModificationDateKey]
        guard let walker = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: keys) else { return nil }
        var best: (URL, Date)?
        for case let url as URL in walker where url.pathExtension == "jsonl" {
            let date = (try? url.resourceValues(forKeys: Set(keys)).contentModificationDate) ?? .distantPast
            if best == nil || date > best!.1 { best = (url, date) }
        }
        return best?.0
    }

    static func readTail(of url: URL, bytes: UInt64) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let size = try handle.seekToEnd()
        try handle.seek(toOffset: size > bytes ? size - bytes : 0)
        let data = try handle.readToEnd() ?? Data()
        return String(decoding: data, as: UTF8.self)
    }

    /// Scans lines from the end and returns gauges from the last `rate_limits` object found.
    public static func parseLatestRateLimits(jsonl: String, now: Date = Date()) -> [Metric] {
        for line in jsonl.split(separator: "\n").reversed() where line.contains("rate_limits") {
            guard let object = try? JSONSerialization.jsonObject(with: Data(line.utf8)),
                  let limits = findKey("rate_limits", in: object) as? [String: Any] else { continue }
            var metrics: [Metric] = []
            for key in ["primary", "secondary"] {
                guard let window = limits[key] as? [String: Any],
                      let used = (window["used_percent"] as? NSNumber)?.doubleValue else { continue }
                let minutes = (window["window_minutes"] as? NSNumber)?.intValue
                let label = minutes.map(windowLabel) ?? (key == "primary" ? "5h" : "Week")
                var resets: Date?
                if let at = (window["resets_at"] as? NSNumber)?.doubleValue {
                    resets = Date(timeIntervalSince1970: at)
                } else if let inSeconds = (window["resets_in_seconds"] as? NSNumber)?.doubleValue {
                    resets = now.addingTimeInterval(inSeconds)
                }
                metrics.append(.gauge(label: label, fraction: min(max(used / 100, 0), 1), resetsAt: resets))
            }
            if !metrics.isEmpty { return metrics }
        }
        return []
    }

    static func windowLabel(_ minutes: Int) -> String {
        switch minutes {
        case 10_080: return "Week"
        case let m where m % 60 == 0: return "\(m / 60)h"
        default: return "\(minutes)m"
        }
    }

    static func findKey(_ key: String, in object: Any) -> Any? {
        if let dict = object as? [String: Any] {
            if let hit = dict[key] { return hit }
            for value in dict.values { if let hit = findKey(key, in: value) { return hit } }
        } else if let array = object as? [Any] {
            for value in array { if let hit = findKey(key, in: value) { return hit } }
        }
        return nil
    }
}
