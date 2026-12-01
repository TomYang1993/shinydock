import Foundation
import ShinyDockCore

/// The curated list of apps ShinyDock supports. Nothing is open-ended: every app lists only
/// the info we have verified we can read, and records when and against which app version
/// that was last checked by hand (docs/AUDIT.md). Adding an app or an option means auditing
/// it first, then adding it here.
public struct SupportedApp: Identifiable, Sendable {
    /// One piece of info the chip can show. `label` matches the provider's metric label.
    public struct InfoOption: Identifiable, Sendable {
        public let label: String
        public let title: String
        public var id: String { label }
    }

    /// Result of the last manual review.
    public struct Audit: Sendable {
        /// App version the source was verified against.
        public let appVersion: String
        /// Day of the review, "YYYY-MM-DD".
        public let reviewed: String
        /// Where the data comes from, in one line.
        public let source: String
    }

    public let name: String
    public let bundleID: String
    public let category: ProviderCategory
    /// ProviderFactory kind and the config id used when the user turns the app on.
    public let kind: String
    public let providerID: String
    public let info: [InfoOption]
    public let audit: Audit
    /// Set when the app is supported in principle but needs a step outside ShinyDock first.
    public let requirement: String?

    public var id: String { bundleID }
}

public enum AppCatalog {
    public static let apps: [SupportedApp] = [
        SupportedApp(
            name: "Claude", bundleID: "com.anthropic.claudefordesktop", category: .aiTools,
            kind: "claude.usage", providerID: "claude-usage",
            info: [.init(label: "5h", title: "5-hour limit"), .init(label: "Wk", title: "Weekly limit")],
            audit: .init(appVersion: "Claude Code 2.x", reviewed: "2026-12-01",
                         source: "Claude Code's saved login, read-only, and its usage endpoint (unofficial). Optional live mode uses the documented status line."),
            requirement: nil),
        SupportedApp(
            name: "Codex", bundleID: "com.openai.codex", category: .aiTools,
            kind: "codex.usage", providerID: "codex-usage",
            info: [.init(label: "5h", title: "5-hour limit"), .init(label: "Wk", title: "Weekly limit")],
            audit: .init(appVersion: "codex CLI app-server", reviewed: "2026-12-01",
                         source: "codex app-server account/rateLimits/read, then saved login + usage endpoint, then session logs."),
            requirement: nil),
        SupportedApp(
            name: "Grok Bot", bundleID: "com.anysphere.sand", category: .aiTools,
            kind: "grokbot.usage", providerID: "grokbot-usage",
            info: [.init(label: "Wk", title: "Weekly allowance")],
            audit: .init(appVersion: "1.4.0", reviewed: "2026-12-01",
                         source: "The weekly-usage cache Grok Bot saves on this Mac (unofficial, no network)."),
            requirement: nil),
        SupportedApp(
            name: "PikPak", bundleID: "com.pikcloud.pikpak.mac", category: .cloudDrives,
            kind: "rclone.about", providerID: "pikpak-storage",
            info: [.init(label: "Used", title: "Storage used"), .init(label: "Free", title: "Space free")],
            audit: .init(appVersion: "2.7.1", reviewed: "2026-12-01",
                         source: "rclone's PikPak backend (open source). The app keeps no readable usage, and PikPak has no public quota API."),
            requirement: "Needs rclone with a PikPak remote: brew install rclone, then rclone config."),
        SupportedApp(
            name: "Xcode", bundleID: "com.apple.dt.Xcode", category: .developerTools,
            kind: "xcode.activeWorkspace", providerID: "xcode-project",
            info: [.init(label: "Project", title: "Open project")],
            audit: .init(appVersion: "16", reviewed: "2026-12-01",
                         source: "Xcode's own scripting interface (asks once to control Xcode)."),
            requirement: nil),
    ]

    public static func app(bundleID: String) -> SupportedApp? {
        apps.first { $0.bundleID == bundleID }
    }

    /// Any app can be connected for CPU and memory; it gets this generic, reviewed entry.
    public static func processApp(bundleID: String, name: String) -> SupportedApp {
        SupportedApp(
            name: name, bundleID: bundleID, category: .system,
            kind: "process.usage", providerID: "proc-\(bundleID)",
            info: [.init(label: "CPU", title: "CPU"), .init(label: "Memory", title: "Memory")],
            audit: .init(appVersion: "any version", reviewed: "2026-12-01",
                         source: "macOS per-process stats for the app and its helpers (CPU time, memory footprint), the same numbers Activity Monitor shows. No permission needed."),
            requirement: nil)
    }

    /// Kinds that belong to a supported app; the rest are "more sources" (API keys, scripts).
    public static func isAppKind(_ kind: String) -> Bool {
        kind == "claude.statusline" || kind == "process.usage" || apps.contains { $0.kind == kind }
    }

    /// "1.4.0" vs the audited "1.4.0": nil if unknown, true if the installed app is newer
    /// than what we reviewed (only compared when the audit names a plain version number).
    public static func isNewerThanAudit(_ app: SupportedApp) -> Bool? {
        guard app.audit.appVersion.first?.isNumber == true,
              let installed = InstalledApp.shortVersion(bundleID: app.bundleID) else { return nil }
        return VersionCompare.isNewer(installed, than: app.audit.appVersion)
    }
}

/// Drops the metrics a user turned off for an app ("hide" option, comma-separated labels).
public struct FilteredProvider: Provider {
    let base: any Provider
    let hidden: Set<String>

    public init(base: any Provider, hidden: Set<String>) {
        self.base = base
        self.hidden = hidden
    }

    public var id: String { base.id }
    public var displayName: String { base.displayName }
    public var target: TileTarget { base.target }
    public var refreshInterval: TimeInterval { base.refreshInterval }
    public var requiredPermissions: Set<Permission> { base.requiredPermissions }

    public func fetch() async throws -> Snapshot {
        var snapshot = try await base.fetch()
        snapshot.metrics.removeAll { hidden.contains($0.label ?? "") }
        return snapshot
    }
}

extension Metric {
    public var label: String? {
        switch self {
        case .gauge(let label, _, _), .quantity(let label, _, _), .text(let label, _): return label
        case .badge, .status: return nil
        }
    }
}
