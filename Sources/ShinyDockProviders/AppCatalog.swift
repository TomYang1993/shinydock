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

    /// The same app listed under another category (the user moved it).
    public func with(category: ProviderCategory) -> SupportedApp {
        SupportedApp(name: name, bundleID: bundleID, category: category, kind: kind, providerID: providerID,
                     info: info, audit: audit, requirement: requirement)
    }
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
            name: "Antigravity", bundleID: "com.google.antigravity", category: .aiTools,
            kind: "antigravity.usage", providerID: "antigravity-usage",
            info: [.init(label: "5h", title: "5-hour limit"), .init(label: "Wk", title: "Weekly limit")],
            audit: .init(appVersion: "2.36.0 (agy 1.5.16)", reviewed: "2026-12-01",
                         source: "Google's agy tool: agy -p /usage --output-format json (unofficial format, runs no model turn)."),
            requirement: "Needs Google's agy tool, signed in."),
        SupportedApp(
            name: "DeepSeek Harness", bundleID: "com.deepseek.dsh", category: .aiTools,
            kind: "dsh.usage", providerID: "dsh-balance",
            info: [.init(label: "Balance", title: "Balance left"), .init(label: "Today", title: "Spent today")],
            audit: .init(appVersion: "0.2.2-rc.5", reviewed: "2026-12-01",
                         source: "The spending meter DeepSeek Harness saves in ~/.dsh/.dshw-usage.json (unofficial, no network). Its credentials file is never opened."),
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

    /// Any app can be connected; until its category has a curated trait it shows CPU and
    /// memory. It is listed under what the app is (category(for:name:)), not under "CPU".
    public static func processApp(bundleID: String, name: String) -> SupportedApp {
        SupportedApp(
            name: name, bundleID: bundleID, category: category(for: bundleID, name: name),
            kind: "process.usage", providerID: "proc-\(bundleID)",
            info: [.init(label: "CPU", title: "CPU"), .init(label: "Memory", title: "Memory")],
            audit: .init(appVersion: "any version", reviewed: "2026-12-01",
                         source: "macOS per-process stats for the app and its helpers (CPU time, memory footprint), the same numbers Activity Monitor shows. No permission needed."),
            requirement: nil)
    }

    // MARK: - What kind of app is this?

    /// Curated categories for common apps, by bundle id.
    static let knownCategories: [String: ProviderCategory] = [
        "com.apple.finder": .utilities, "com.apple.shortcuts": .productivity, "com.apple.Safari": .browsers,
        "org.mozilla.firefox": .browsers, "com.google.Chrome": .browsers, "company.thebrowser.Browser": .browsers,
        "com.microsoft.edgemac": .browsers, "com.brave.Browser": .browsers,
        "com.apple.dt.Xcode": .developerTools, "dev.zed.Zed": .developerTools, "com.microsoft.VSCode": .developerTools,
        "com.docker.docker": .developerTools, "com.apple.Terminal": .developerTools, "com.googlecode.iterm2": .developerTools,
        "org.godotengine.godot": .developerTools, "com.todesktop.230313mzl4w4u92": .aiTools,
        "notion.id": .productivity, "md.obsidian": .productivity, "com.apple.reminders": .productivity,
        "com.apple.Notes": .productivity, "com.apple.TextEdit": .productivity, "com.apple.iCal": .productivity,
        "com.lemon.lvoverseas": .designMedia, "com.figma.Desktop": .designMedia, "com.apple.FinalCut": .designMedia,
        "us.zoom.xos": .communication, "ru.keepcoder.Telegram": .communication, "com.tinyspeck.slackmacgap": .communication,
        "com.apple.MobileSMS": .communication, "com.apple.mail": .communication, "com.hnc.Discord": .communication,
        "com.apple.ActivityMonitor": .utilities, "com.apple.AppStore": .utilities, "com.apple.ScreenContinuity": .utilities,
        "com.apple.Siri": .utilities, "com.apple.systempreferences": .utilities,
        "com.google.antigravity": .aiTools, "com.deepseek.dsh": .aiTools, "com.openmausbot.app": .aiTools,
        "com.purpledoubled.locally-uncensored": .aiTools, "com.adspower.global": .browsers,
        "com.electron.dockerdesktop": .developerTools, "com.tdesktop.Telegram": .communication,
        "com.pikcloud.pikpak.mac": .cloudDrives, "com.getdropbox.dropbox": .cloudDrives, "com.google.drivefs": .cloudDrives,
    ]

    /// Name hints for apps not in the list (checked before the App Store category).
    static let nameHints: [(String, ProviderCategory)] = [
        ("antigravity", .aiTools), ("deepseek", .aiTools), ("chatgpt", .aiTools), ("claude", .aiTools),
        ("grok", .aiTools), ("gemini", .aiTools), ("copilot", .aiTools), ("cursor", .aiTools), ("bot", .aiTools),
        ("capcut", .designMedia), ("browser", .browsers), ("adspower", .browsers),
        ("godot", .developerTools), ("unity", .developerTools), ("unreal", .developerTools),
    ]

    /// Curated map first, then name hints, then the app's own App Store category
    /// (LSApplicationCategoryType); anything else is Other.
    public static func category(for bundleID: String, name: String) -> ProviderCategory {
        if let known = app(bundleID: bundleID)?.category ?? knownCategories[bundleID] { return known }
        let lower = name.lowercased()
        if let hint = nameHints.first(where: { lower.contains($0.0) }) { return hint.1 }
        let declared = InstalledApp.url(bundleID: bundleID)
            .flatMap { Bundle(url: $0)?.infoDictionary?["LSApplicationCategoryType"] as? String }
        return declared.map(category(appStoreType:)) ?? .other
    }

    static func category(appStoreType: String) -> ProviderCategory {
        switch appStoreType.replacingOccurrences(of: "public.app-category.", with: "") {
        case "developer-tools": .developerTools
        case "productivity", "business", "finance", "education", "reference": .productivity
        case "graphics-design", "photography", "video", "music", "entertainment": .designMedia
        case "social-networking": .communication
        case let type where type.hasSuffix("games"): .games
        case "utilities": .utilities
        default: .other
        }
    }

    /// Kinds that belong to a supported app; the rest (API keys, scripts) are config-file only.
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
