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
/// sandboxed / App Store apps), which is the main reason ShinyDock ships outside the App Store.
public enum DockAccessibility {
    public static var isTrusted: Bool { AXIsProcessTrusted() }

    /// Shows the system "allow Accessibility" prompt if not yet trusted.
    @discardableResult
    public static func requestTrust() -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    public static func items() -> [DockItem] {
        guard isTrusted,
              let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first
        else { return [] }
        let app = AXUIElementCreateApplication(dock.processIdentifier)
        guard let children = elements(app, kAXChildrenAttribute),
              let list = children.first(where: { string($0, kAXRoleAttribute) == kAXListRole }),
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
