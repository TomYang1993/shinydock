import Foundation

/// System permissions a provider may need. Shown in onboarding before the provider is enabled.
public enum Permission: Hashable, Codable, Sendable, CustomStringConvertible {
    /// Read the Dock's AX tree (icon geometry, native badges) or other apps' windows.
    case accessibility
    /// Send Apple Events to an app (e.g. ask Xcode for its active workspace).
    case automation(bundleID: String)
    /// Read a secret from the login Keychain (our own items, or another app's after a prompt).
    case keychain
    case network
    /// Run a local command-line tool (e.g. a custom script, agy, pikpak).
    case shell

    public var description: String {
        switch self {
        case .accessibility: "Accessibility"
        case .automation(let id): "Automation (\(id))"
        case .keychain: "Keychain"
        case .network: "Network"
        case .shell: "Run local commands"
        }
    }
}

/// A data connector. One provider produces one snapshot for one tile.
///
/// Providers must be cheap to construct and side-effect free until `fetch()` is called.
/// The scheduler owns timing, backoff and cancellation.
public protocol Provider: Sendable {
    /// Stable id from config, e.g. "deepseek".
    var id: String { get }
    var displayName: String { get }
    var target: TileTarget { get }
    /// Seconds between successful refreshes.
    var refreshInterval: TimeInterval { get }
    var requiredPermissions: Set<Permission> { get }
    /// Pointing at the icon refreshes the provider if its data is older than this. Network
    /// sources keep their normal interval so hovering never hammers an API; cheap local
    /// sources (CPU & memory) can refresh on every hover.
    var hoverRefreshAge: TimeInterval { get }
    func fetch() async throws -> Snapshot
}

public extension Provider {
    var hoverRefreshAge: TimeInterval { refreshInterval }
}
