import Foundation
import ShinyDockCore

/// Cloud storage left via `rclone about <remote> --json`. Covers PikPak (rclone has a
/// pikpak backend, itself built on PikPak's unofficial API) plus Drive, Dropbox, OneDrive, etc.
/// Requires rclone installed and the remote configured with `rclone config`.
public struct RcloneAboutProvider: Provider {
    public let id: String
    public let displayName: String
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = [.shell, .network]
    let remote: String

    public init(id: String, target: TileTarget, remote: String, refreshInterval: TimeInterval = 3600) {
        self.id = id
        self.displayName = "Storage (\(remote))"
        self.target = target
        self.remote = remote
        self.refreshInterval = refreshInterval
    }

    struct About: Decodable { let total: Double?; let used: Double?; let free: Double? }

    public static func parse(_ data: Data) throws -> [Metric] {
        let about = try JSONDecoder().decode(About.self, from: data)
        var metrics: [Metric] = []
        if let total = about.total, let used = about.used, total > 0 {
            metrics.append(.gauge(label: "Used", fraction: used / total, resetsAt: nil))
        }
        if let free = about.free ?? about.total.flatMap({ t in about.used.map { t - $0 } }) {
            metrics.append(.quantity(label: "Free", value: free / 1_000_000_000, unit: "GB"))
        }
        return metrics
    }

    public func fetch() async throws -> Snapshot {
        // Single-quote the remote for the shell; reject quotes to avoid injection via config.
        guard !remote.contains("'") else { throw ProviderError.missingOption("remote") }
        let data = try await Shell.run("rclone about '\(remote)' --json", timeout: 60)
        return Snapshot(providerID: id, target: target, metrics: try Self.parse(data), reliability: .unofficial)
    }
}
