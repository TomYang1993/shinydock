import Foundation
import ShinyDockCore

/// Antigravity's 5-hour and weekly limits, from Google's own `agy` command-line tool:
/// `agy -p /usage --output-format json` prints the same usage report as /usage inside the app.
/// It runs no model turn and takes a few seconds. Shape (agy 1.5.16):
/// {"command": {"name": "usage", "data": {"groups": [{"name": "Gemini Models", "buckets": [
///   {"window": "5h", "remaining_fraction": 0.62, "reset_time": "2026-12-02T00:39:05Z"},
///   {"window": "weekly", "remaining_fraction": 1, "reset_time": "…"}]}]}}}
/// With several model groups, each window shows the group closest to its limit.
///
/// Uses agy's own login; SmartDock never reads Antigravity's credentials or its background
/// server's tokens. The report format is not documented, so it is marked unofficial.
public struct AntigravityUsageProvider: Provider {
    public let id: String
    public let displayName = "Antigravity usage"
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = []

    public init(id: String, target: TileTarget, refreshInterval: TimeInterval = 600) {
        self.id = id
        self.target = target
        self.refreshInterval = refreshInterval
    }

    /// Where agy installs (its own installer uses ~/.local/bin). Run directly, without a shell.
    static var executable: URL? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return ["\(home)/.local/bin/agy", "/opt/homebrew/bin/agy", "/usr/local/bin/agy"]
            .first { FileManager.default.isExecutableFile(atPath: $0) }
            .map { URL(fileURLWithPath: $0) }
    }

    public func fetch() async throws -> Snapshot {
        let data: Data
        do {
            guard let agy = Self.executable else {
                throw ProviderError.waiting("Antigravity CLI (agy) isn't installed")
            }
            data = try await Shell.exec(agy, arguments: ["-p", "/usage", "--output-format", "json"], timeout: 60)
        } catch let error as ProviderError {
            throw error
        } catch {
            throw ProviderError.waiting("agy didn't answer. Run agy once in Terminal to sign in")
        }
        guard let metrics = Self.parse(data), !metrics.isEmpty else {
            throw ProviderError.badResponse("agy's usage report changed format")
        }
        return Snapshot(providerID: id, target: target, metrics: metrics, reliability: .unofficial)
    }

    static func parse(_ data: Data, now: Date = Date()) -> [Metric]? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let command = root["command"] as? [String: Any],
              let payload = command["data"] as? [String: Any],
              let groups = payload["groups"] as? [[String: Any]] else { return nil }
        // window label -> (used fraction, reset); keep the group nearest its limit.
        var windows: [String: (used: Double, resets: Date?)] = [:]
        let iso = ISO8601DateFormatter()
        for group in groups {
            for bucket in group["buckets"] as? [[String: Any]] ?? [] {
                guard let remaining = (bucket["remaining_fraction"] as? NSNumber)?.doubleValue,
                      let window = bucket["window"] as? String else { continue }
                let label = window.lowercased().hasPrefix("week") ? "Wk" : window
                var resets = (bucket["reset_time"] as? String).flatMap(iso.date(from:))
                var used = min(max(1 - remaining, 0), 1)
                if let date = resets, date <= now { used = 0; resets = nil }  // the window has restarted
                if used >= (windows[label]?.used ?? -1) { windows[label] = (used, resets) }
            }
        }
        return windows.sorted { UsageOrder.minutes($0.key) < UsageOrder.minutes($1.key) }
            .map { entry -> Metric in .gauge(label: entry.key, fraction: entry.value.used, resetsAt: entry.value.resets) }
    }
}

enum UsageOrder {
    static func minutes(_ label: String) -> Int {
        if label == "Wk" { return 10_080 }
        let digits = Int(label.filter(\.isNumber)) ?? 0
        return label.hasSuffix("h") ? digits * 60 : (label.hasSuffix("m") ? digits : Int.max)
    }
}
