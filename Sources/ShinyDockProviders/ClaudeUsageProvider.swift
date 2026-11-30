import Foundation
import ShinyDockCore

/// UNOFFICIAL, disabled by default. Claude Code's `/usage` view is backed by an undocumented
/// OAuth endpoint. This reads Claude Code's own OAuth token from the login Keychain
/// (service "Claude Code-credentials"; macOS shows a consent prompt the first time) and asks
/// that endpoint for the 5-hour and 7-day utilization. Endpoint, header and response shape
/// can change without notice; on failure the panel shows the last good value as stale.
public struct ClaudeUsageProvider: Provider {
    public let id: String
    public let displayName = "Claude usage"
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = [.keychain, .network]

    public init(id: String, target: TileTarget, refreshInterval: TimeInterval = 300) {
        self.id = id
        self.target = target
        self.refreshInterval = refreshInterval
    }

    public func fetch() async throws -> Snapshot {
        guard let raw = KeychainStore.get(account: nil, service: "Claude Code-credentials"),
              let json = try? JSONSerialization.jsonObject(with: Data(raw.utf8)) as? [String: Any],
              let oauth = json["claudeAiOauth"] as? [String: Any],
              let token = oauth["accessToken"] as? String else {
            throw ProviderError.missingSecret(account: "Claude Code-credentials")
        }
        let data = try await HTTP.getJSON(
            URL(string: "https://api.anthropic.com/api/oauth/usage")!,
            headers: ["Authorization": "Bearer \(token)", "anthropic-beta": "oauth-2025-04-20"])
        let metrics = Self.parse(data)
        guard !metrics.isEmpty else { throw ProviderError.badResponse("Unrecognized usage response") }
        return Snapshot(providerID: id, target: target, metrics: metrics, reliability: .unofficial)
    }

    /// Expected shape: {"five_hour": {"utilization": 42.0, "resets_at": "<ISO8601>"}, "seven_day": {...}}
    public static func parse(_ data: Data) -> [Metric] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [] }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let isoPlain = ISO8601DateFormatter()
        var metrics: [Metric] = []
        for (key, label) in [("five_hour", "5h"), ("seven_day", "Week")] {
            guard let window = root[key] as? [String: Any],
                  let used = (window["utilization"] as? NSNumber)?.doubleValue else { continue }
            let resetString = window["resets_at"] as? String
            let resets = resetString.flatMap { iso.date(from: $0) ?? isoPlain.date(from: $0) }
            metrics.append(.gauge(label: label, fraction: min(max(used / 100, 0), 1), resetsAt: resets))
        }
        return metrics
    }
}
