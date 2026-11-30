import Foundation
import ShinyDockCore

/// Asks Xcode (via its scripting dictionary) for the active workspace document.
/// Needs Automation permission for Xcode and NSAppleEventsUsageDescription in Info.plist.
/// Fallback idea: read the front window's AXTitle via Accessibility.
public struct XcodeActiveWorkspaceProvider: Provider {
    public let id: String
    public let displayName = "Xcode project"
    public let target: TileTarget = .app(bundleID: "com.apple.dt.Xcode")
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = [.automation(bundleID: "com.apple.dt.Xcode")]

    public init(id: String, refreshInterval: TimeInterval = 10) {
        self.id = id
        self.refreshInterval = refreshInterval
    }

    private static let source = """
    if application id "com.apple.dt.Xcode" is running then
        tell application id "com.apple.dt.Xcode" to return name of active workspace document
    end if
    return ""
    """

    public func fetch() async throws -> Snapshot {
        // NSAppleScript is not thread-safe; run it on the main actor.
        let name: String = try await MainActor.run {
            var error: NSDictionary?
            guard let script = NSAppleScript(source: Self.source) else {
                throw ProviderError.badResponse("Could not compile AppleScript")
            }
            let result = script.executeAndReturnError(&error)
            if let error {
                // -1743: user denied Automation permission.
                if (error[NSAppleScript.errorNumber] as? Int) == -1743 {
                    throw ProviderError.permissionDenied(.automation(bundleID: "com.apple.dt.Xcode"))
                }
                throw ProviderError.badResponse("AppleScript error \(error)")
            }
            return result.stringValue ?? ""
        }
        let metrics: [Metric] = name.isEmpty ? [] : [.text(label: "Project", value: name)]
        return Snapshot(providerID: id, target: target, metrics: metrics, reliability: .local)
    }
}
