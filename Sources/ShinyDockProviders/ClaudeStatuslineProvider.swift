import Foundation
import ShinyDockCore

/// Claude Code usage with no Keychain access and no network: reads the file written by
/// scripts/claude-statusline-bridge.sh, which Claude Code runs as its statusLine command.
/// The `rate_limits` data is documented (code.claude.com/docs/en/statusline) and present for
/// Pro/Max plans. Numbers update whenever Claude Code finishes a response.
public struct ClaudeStatuslineProvider: Provider {
    public let id: String
    public let displayName = "Claude Code usage"
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = []
    let fileURL: URL

    public static var defaultFileURL: URL {
        AppConfig.defaultURL.deletingLastPathComponent().appendingPathComponent("claude-usage.json")
    }

    public init(id: String, target: TileTarget, refreshInterval: TimeInterval = 60,
                fileURL: URL = ClaudeStatuslineProvider.defaultFileURL) {
        self.id = id
        self.target = target
        self.refreshInterval = refreshInterval
        self.fileURL = fileURL
    }

    public func fetch() async throws -> Snapshot {
        guard let data = try? Data(contentsOf: fileURL) else {
            throw ProviderError.badResponse("No usage yet. Set up the Claude Code status line bridge (see README) and send Claude Code a message.")
        }
        let metrics = try Self.parse(data)
        return Snapshot(providerID: id, target: target, metrics: metrics, reliability: .official)
    }

    struct File: Decodable {
        struct Window: Decodable { let used_percentage: Double; let resets_at: Double? }
        struct Limits: Decodable { let five_hour: Window?; let seven_day: Window? }
        let updated_at: Double?
        let rate_limits: Limits
    }

    /// A window whose reset time has passed counts as 0% (it restarted since the last update).
    public static func parse(_ data: Data, now: Date = Date()) throws -> [Metric] {
        let file = try JSONDecoder().decode(File.self, from: data)
        var metrics: [Metric] = []
        for (label, window) in [("5h", file.rate_limits.five_hour), ("Wk", file.rate_limits.seven_day)] {
            guard let window else { continue }
            let resets = window.resets_at.map { Date(timeIntervalSince1970: $0) }
            let expired = resets.map { $0 <= now } ?? false
            let fraction = expired ? 0 : min(max(window.used_percentage / 100, 0), 1)
            metrics.append(.gauge(label: label, fraction: fraction, resetsAt: expired ? nil : resets))
        }
        guard !metrics.isEmpty else { throw ProviderError.badResponse("No rate limits in status line data") }
        return metrics
    }
}
