import Foundation
import ShinyDockCore

/// "Update available" for apps that publish GitHub releases (Godot: godotengine/godot).
/// Compares the installed CFBundleShortVersionString with the latest release tag.
/// For Sparkle-based apps, a sibling SparkleUpdateProvider would read SUFeedURL instead.
public struct GitHubReleaseUpdateProvider: Provider {
    public let id: String
    public let displayName: String
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = [.network]
    let repo: String
    let bundleID: String

    public init(id: String, bundleID: String, repo: String, refreshInterval: TimeInterval = 21_600) {
        self.id = id
        self.displayName = "Updates for \(repo)"
        self.target = .app(bundleID: bundleID)
        self.refreshInterval = refreshInterval
        self.repo = repo
        self.bundleID = bundleID
    }

    struct Release: Decodable { let tag_name: String }

    public func fetch() async throws -> Snapshot {
        guard let installed = InstalledApp.shortVersion(bundleID: bundleID) else {
            throw ProviderError.appNotInstalled(bundleID: bundleID)
        }
        let url = URL(string: "https://api.github.com/repos/\(repo)/releases/latest")!
        let data = try await HTTP.getJSON(url, headers: ["Accept": "application/vnd.github+json"])
        let latest = try JSONDecoder().decode(Release.self, from: data).tag_name
        let metric: Metric = VersionCompare.isNewer(latest, than: installed)
            ? .status(.info, message: "Update available: \(latest)")
            : .status(.ok, message: "Up to date (\(installed))")
        return Snapshot(providerID: id, target: target, metrics: [metric], reliability: .official)
    }
}
