import AppKit
import ApplicationServices

/// One icon in the native Dock, read through the Accessibility API.
public struct DockItem: Hashable, Sendable {
    public let title: String
    /// File URL of the app (or folder/file) the item points to; nil for separators, Trash, etc.
    public let url: URL?
    /// Frame in AX coordinates (origin top-left of the primary display, y grows downward).
    public let frame: CGRect
    /// Native badge text (Notion/Slack/Mail unread count), from AXStatusLabel.
    public let badge: String?
    /// "AXApplicationDockItem", "AXFolderDockItem", "AXTrashDockItem", ...
    public let subrole: String?

    public var bundleID: String? { url.flatMap { Bundle(url: $0)?.bundleIdentifier } }
}

/// Reads the Dock's AX tree. Requires the Accessibility permission (not available to
/// sandboxed / App Store apps), which is the main reason SmartDock ships outside the App Store.
public enum DockAccessibility {
    public static var isTrusted: Bool { AXIsProcessTrusted() }

    /// Shows the system "allow Accessibility" prompt if not yet trusted.
    @discardableResult
    public static func requestTrust() -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    /// Adds SmartDock to the Accessibility list (via the system prompt) and opens that pane of
    /// System Settings, so the user only has to flip the switch. The prompt alone shows just once.
    public static func openSettings() {
        requestTrust()
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    /// The Dock's process id and its icon list element (the target for AXObserver notifications).
    public static func dockList() -> (pid: pid_t, list: AXUIElement)? {
        guard isTrusted,
              let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first
        else { return nil }
        let app = AXUIElementCreateApplication(dock.processIdentifier)
        guard let children = elements(app, kAXChildrenAttribute),
              let list = children.first(where: { string($0, kAXRoleAttribute) == kAXListRole }) else { return nil }
        return (dock.processIdentifier, list)
    }

    /// Whether the user turned on Dock magnification (System Settings > Desktop & Dock).
    public static var magnificationEnabled: Bool {
        UserDefaults(suiteName: "com.apple.dock")?.bool(forKey: "magnification") ?? false
    }

    /// Whether the Dock sits on the left or right edge. Chips are laid out for a bottom Dock only.
    public static var isOnSide: Bool {
        let orientation = UserDefaults(suiteName: "com.apple.dock")?.string(forKey: "orientation") ?? "bottom"
        return orientation != "bottom"
    }

    /// One AX tree read (a few ms). Call it on a change, never on a fast timer.
    public static func items() -> [DockItem] {
        guard let list = dockList()?.list,
              let icons = elements(list, kAXChildrenAttribute) else { return [] }

        return icons.compactMap { icon in
            guard let origin = point(icon, kAXPositionAttribute), let size = size(icon, kAXSizeAttribute) else {
                return nil
            }
            return DockItem(
                title: string(icon, kAXTitleAttribute) ?? "",
                url: url(icon, kAXURLAttribute),
                frame: CGRect(origin: origin, size: size),
                badge: string(icon, "AXStatusLabel"),
                subrole: string(icon, kAXSubroleAttribute))
        }
    }

    // MARK: - AX helpers

    private static func copy(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value
    }

    private static func elements(_ element: AXUIElement, _ name: String) -> [AXUIElement]? {
        copy(element, name) as? [AXUIElement]
    }

    private static func string(_ element: AXUIElement, _ name: String) -> String? {
        copy(element, name) as? String
    }

    private static func url(_ element: AXUIElement, _ name: String) -> URL? {
        copy(element, name) as? URL
    }

    private static func point(_ element: AXUIElement, _ name: String) -> CGPoint? {
        guard let value = copy(element, name), CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var result = CGPoint.zero
        return AXValueGetValue(value as! AXValue, .cgPoint, &result) ? result : nil
    }

    private static func size(_ element: AXUIElement, _ name: String) -> CGSize? {
        guard let value = copy(element, name), CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var result = CGSize.zero
        return AXValueGetValue(value as! AXValue, .cgSize, &result) ? result : nil
    }
}
