import Foundation
import ShinyDockCore

/// Codex 5-hour and weekly limits, trying the most stable source first:
///
/// 1. `codex app-server`, Codex's own JSON-RPC interface: `account/rateLimits/read`.
///    First-party and read-only; SmartDock never starts a thread or runs a command.
/// 2. ~/.codex/auth.json plus chatgpt.com/backend-api/wham/usage (UNOFFICIAL, read-only:
///    SmartDock never refreshes or writes the token).
/// 3. The newest session log in ~/.codex/sessions (UNOFFICIAL format; only as fresh as the
///    last Codex reply).
public struct CodexUsageProvider: Provider {
    public let id: String
    public let displayName = "Codex usage"
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = [.network]
    let sessionsDir: URL
    let codexHome: URL

    public init(id: String, target: TileTarget, refreshInterval: TimeInterval = 300,
                codexHome: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex")) {
        self.id = id
        self.target = target
        self.refreshInterval = refreshInterval
        self.codexHome = codexHome
        self.sessionsDir = codexHome.appendingPathComponent("sessions")
    }

    public func fetch() async throws -> Snapshot {
        if let metrics = await CodexAppServer.readRateLimits(), !metrics.isEmpty {
            return Snapshot(providerID: id, target: target, metrics: metrics, reliability: .local)
        }
        var signedOut = false
        do {
            let metrics = try await fetchFromWham()
            if !metrics.isEmpty {
                return Snapshot(providerID: id, target: target, metrics: metrics, reliability: .unofficial)
            }
        } catch ProviderError.waiting {
            signedOut = true
        } catch {}
        if let file = Self.newestRollout(in: sessionsDir),
           let tail = try? Self.readTail(of: file, bytes: 512 * 1024) {
            let metrics = Self.parseLatestRateLimits(jsonl: tail)
            if !metrics.isEmpty {
                return Snapshot(providerID: id, target: target, metrics: metrics, reliability: .unofficial)
            }
        }
        throw ProviderError.waiting(signedOut ? "Sign in to Codex again" : "Waiting for Codex: sign in and send one message")
    }

    private func fetchFromWham() async throws -> [Metric] {
        guard let data = try? Data(contentsOf: codexHome.appendingPathComponent("auth.json")),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tokens = json["tokens"] as? [String: Any],
              let access = tokens["access_token"] as? String else { return [] }
        var headers = ["Authorization": "Bearer \(access)", "Accept": "application/json"]
        if let account = tokens["account_id"] as? String { headers["ChatGPT-Account-Id"] = account }
        let (body, status) = try await HTTP.get(URL(string: "https://chatgpt.com/backend-api/wham/usage")!,
                                               headers: headers)
        if status == 401 || status == 403 { throw ProviderError.waiting("Sign in to Codex again") }
        guard (200..<300).contains(status) else { throw ProviderError.badResponse("HTTP \(status) from chatgpt.com") }
        return Self.parseUsageResponse(body)
    }

    /// Tolerant parser for both the app-server result (`rateLimits.primary`, camelCase) and the
    /// wham response (`rate_limit.primary_window`, snake_case).
    public static func parseUsageResponse(_ data: Data, now: Date = Date()) -> [Metric] {
        guard let root = try? JSONSerialization.jsonObject(with: data) else { return [] }
        let limits = (findKey("rateLimits", in: root) ?? findKey("rate_limit", in: root)
                      ?? findKey("rate_limits", in: root) ?? root) as? [String: Any] ?? [:]
        var metrics: [Metric] = []
        for (keys, fallback) in [(["primary", "primary_window"], "5h"), (["secondary", "secondary_window"], "Wk")] {
            guard let window = keys.lazy.compactMap({ limits[$0] as? [String: Any] }).first,
                  let metric = windowMetric(window, fallbackLabel: fallback, now: now) else { continue }
            metrics.append(metric)
        }
        return metrics
    }

    static func windowMetric(_ window: [String: Any], fallbackLabel: String, now: Date) -> Metric? {
        func number(_ keys: String...) -> Double? {
            keys.lazy.compactMap { (window[$0] as? NSNumber)?.doubleValue }.first
        }
        guard let used = number("usedPercent", "used_percent") else { return nil }
        var minutes = number("windowDurationMins", "window_minutes").map { Int($0) }
        if minutes == nil, let seconds = number("limit_window_seconds", "window_seconds") { minutes = Int(seconds / 60) }
        var resets: Date?
        if let at = number("resetsAt", "resets_at", "reset_at") {
            resets = Date(timeIntervalSince1970: at > 1e11 ? at / 1000 : at)
        } else if let inSeconds = number("resets_in_seconds", "reset_after_seconds") {
            resets = now.addingTimeInterval(inSeconds)
        }
        let label = minutes.map(windowLabel) ?? fallbackLabel
        return .gauge(label: label, fraction: min(max(used / 100, 0), 1), resetsAt: resets)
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
            for (key, fallback) in [("primary", "5h"), ("secondary", "Wk")] {
                guard let window = limits[key] as? [String: Any],
                      let metric = windowMetric(window, fallbackLabel: fallback, now: now) else { continue }
                metrics.append(metric)
            }
            if !metrics.isEmpty { return metrics }
        }
        return []
    }

    static func windowLabel(_ minutes: Int) -> String {
        switch minutes {
        case 10_080: return "Wk"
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
