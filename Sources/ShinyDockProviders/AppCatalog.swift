import Foundation
import ShinyDockCore

/// The curated list of apps SmartDock supports. Nothing is open-ended: every app lists only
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
    /// Set when the app is supported in principle but needs a step outside SmartDock first.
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
            requirement: "Needs Google's Antigravity CLI (agy), a separate install from the app: see antigravity.google/docs/getting-started, then run agy once to sign in."),
        SupportedApp(
            name: "DeepSeek Harness", bundleID: "com.deepseek.dsh", category: .aiTools,
            kind: "dsh.usage", providerID: "dsh-balance",
            info: [.init(label: "Balance", title: "Balance left"), .init(label: "Today", title: "Spent today")],
            audit: .init(appVersion: "0.2.2-rc.5", reviewed: "2026-12-01",
                         source: "The spending meter DeepSeek Harness saves in ~/.dsh/.dshw-usage.json (unofficial, no network). Its credentials file is never opened."),
            requirement: nil),
        SupportedApp(
            name: "PikPak", bundleID: "com.pikcloud.pikpak.mac", category: .cloudDrives,
            kind: "pikpak.storage", providerID: "pikpak-storage",
            info: [.init(label: "Used", title: "Storage used")],
            audit: .init(appVersion: "2.7.1 (PikPak CLI)", reviewed: "2026-12-02",
                         source: "PikPak's official command-line tool: pikpak auth status -F json (read-only). You sign in with the tool yourself; SmartDock never sees your PikPak login."),
            requirement: nil),
        SupportedApp(
            name: "Xcode", bundleID: "com.apple.dt.Xcode", category: .developerTools,
            kind: "xcode.activeWorkspace", providerID: "xcode-project",
            info: [.init(label: "Project", title: "Open project")],
            audit: .init(appVersion: "16", reviewed: "2026-12-01",
                         source: "Xcode's own scripting interface (asks once to control Xcode)."),
            requirement: nil),
    ]

    /// Whether a source can run on this Mac at all (its helper tool is installed). When it
    /// can't, the app falls back to CPU & memory and its card says what's missing.
    public static func isAvailable(kind: String) -> Bool {
        switch kind {
        case "antigravity.usage": return AntigravityUsageProvider.executable != nil
        case "pikpak.storage": return PikPakCLI.executable != nil
        default: return true
        }
    }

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
        // Added for 0.1.0-alpha.1: more common Mac apps, so fewer land in Other.
        "com.openai.chat": .aiTools, "com.anthropic.claudefordesktop": .aiTools,
        "com.google.GeminiMacOS": .aiTools, "ai.perplexity.mac": .aiTools,
        "com.exafunction.windsurf": .aiTools, "ai.elementlabs.lmstudio": .aiTools,
        "com.electron.ollama": .aiTools, "com.microsoft.copilot-mac": .aiTools,
        "com.raycast.macos": .utilities, "com.apple.Console": .utilities, "com.bitwarden.desktop": .utilities,
        "com.1password.1password": .utilities, "com.apple.Passwords": .utilities,
        "com.apple.DiskUtility": .utilities, "com.apple.calculator": .utilities, "com.apple.Maps": .utilities,
        "com.apple.weather": .utilities, "com.apple.clock": .utilities, "com.apple.Home": .utilities,
        "com.apple.findmy": .utilities, "com.apple.Automator": .utilities,
        "com.apple.Image_Capture": .utilities, "com.apple.iPhoneMirroring": .utilities,
        "com.apple.launchpad.launcher": .utilities, "com.apple.apps.launcher": .utilities,
        "com.runningwithcrayons.Alfred": .utilities, "com.lwouis.alt-tab-macos": .utilities,
        "com.surteesstudios.Bartender": .utilities, "com.knollsoft.Rectangle": .utilities,
        "cc.ffitch.shottr": .utilities, "com.objective-see.lulu.app": .utilities,
        "com.macpaw.CleanMyMac-mas": .utilities, "com.nordvpn.macos": .utilities,
        "com.tailscale.ipn.macos": .utilities, "io.tailscale.ipn.macos": .utilities,
        "com.adguard.mac.adguard": .utilities,
        "com.vivaldi.Vivaldi": .browsers, "com.operasoftware.Opera": .browsers,
        "com.google.Chrome.canary": .browsers, "com.kagi.kagimacOS": .browsers,
        "org.chromium.Chromium": .browsers, "app.zen-browser.zen": .browsers,
        "com.apple.SafariTechnologyPreview": .browsers, "com.duckduckgo.macos.browser": .browsers,
        "com.jetbrains.intellij": .developerTools, "com.jetbrains.intellij.ce": .developerTools,
        "com.jetbrains.pycharm": .developerTools, "com.jetbrains.pycharm.ce": .developerTools,
        "com.jetbrains.WebStorm": .developerTools, "com.jetbrains.goland": .developerTools,
        "com.jetbrains.rider": .developerTools, "com.jetbrains.CLion": .developerTools,
        "com.google.android.studio": .developerTools, "com.sublimetext.4": .developerTools,
        "com.panic.Nova": .developerTools, "com.github.GitHubClient": .developerTools,
        "com.fournova.Tower3": .developerTools, "com.mitchellh.ghostty": .developerTools,
        "dev.warp.Warp-Stable": .developerTools, "net.kovidgoyal.kitty": .developerTools,
        "com.postmanlabs.mac": .developerTools, "com.apple.dt.Instruments": .developerTools,
        "com.apple.iphonesimulator": .developerTools, "com.orbstack.OrbStack": .developerTools,
        "com.tinyapp.TablePlus": .developerTools, "com.unity3d.UnityEditor5.x": .developerTools,
        "com.unity3d.unityhub": .developerTools, "com.apple.ScriptEditor2": .developerTools,
        "com.epicgames.EpicGamesLauncher": .games, "com.valvesoftware.steam": .games,
        "com.apple.games": .games, "com.blizzard.Battle.net": .games, "com.gog.galaxy": .games,
        "com.apple.iWork.Pages": .productivity, "com.apple.iWork.Numbers": .productivity,
        "com.apple.iWork.Keynote": .productivity, "com.microsoft.Word": .productivity,
        "com.microsoft.Excel": .productivity, "com.microsoft.Powerpoint": .productivity,
        "com.microsoft.onenote.mac": .productivity, "com.linear": .productivity,
        "com.culturedcode.ThingsMac": .productivity, "com.todoist.mac.Todoist": .productivity,
        "com.agiletortoise.Drafts-OSX": .productivity, "net.shinyfrog.bear": .productivity,
        "com.apple.Preview": .productivity, "com.apple.freeform": .productivity,
        "com.apple.AddressBook": .productivity, "com.readdle.PDFExpert-Mac": .productivity,
        "com.adobe.Acrobat.Pro": .productivity, "com.apple.iBooksX": .productivity,
        "com.apple.Stickies": .productivity, "com.apple.VoiceMemos": .productivity,
        "com.apple.news": .productivity, "com.apple.stocks": .productivity,
        "com.apple.Music": .designMedia, "com.spotify.client": .designMedia, "com.apple.TV": .designMedia,
        "com.apple.Photos": .designMedia, "com.apple.podcasts": .designMedia,
        "com.apple.garageband10": .designMedia, "com.apple.logic10": .designMedia,
        "com.apple.QuickTimePlayerX": .designMedia, "org.videolan.vlc": .designMedia,
        "com.colliderli.iina": .designMedia, "com.adobe.Photoshop": .designMedia,
        "com.adobe.illustrator": .designMedia, "com.adobe.PremierePro": .designMedia,
        "com.blackmagic-design.DaVinciResolve": .designMedia, "com.bohemiancoding.sketch3": .designMedia,
        "org.blenderfoundation.blender": .designMedia, "com.seriflabs.affinityphoto2": .designMedia,
        "com.seriflabs.affinitydesigner2": .designMedia, "com.pixelmatorteam.pixelmator.x": .designMedia,
        "com.obsproject.obs-studio": .designMedia, "com.apple.iMovieApp": .designMedia,
        "com.apple.Photo-Booth": .designMedia,
        "com.microsoft.teams2": .communication, "com.microsoft.Outlook": .communication,
        "net.whatsapp.WhatsApp": .communication, "com.tencent.xinWeChat": .communication,
        "com.tencent.qq": .communication, "org.whispersystems.signal-desktop": .communication,
        "com.apple.FaceTime": .communication, "com.readdle.smartemail-Mac": .communication,
        "com.superhuman.electron": .communication, "com.lark.feishu": .communication,
        "com.alibaba.DingTalkMac": .communication, "com.skype.skype": .communication,
        "com.microsoft.OneDrive": .cloudDrives, "com.apple.CloudDocs.iCloudDriveFileProvider": .cloudDrives,
        "com.box.desktop": .cloudDrives, "com.baidu.BaiduNetdisk-mac": .cloudDrives,
        "com.alicloud.smartdrive": .cloudDrives, "com.synology.SynologyDrive": .cloudDrives,
    ]

    /// Name hints for apps not in the list (checked before the App Store category).
    static let nameHints: [(String, ProviderCategory)] = [
        ("antigravity", .aiTools), ("deepseek", .aiTools), ("chatgpt", .aiTools), ("claude", .aiTools),
        ("grok", .aiTools), ("gemini", .aiTools), ("copilot", .aiTools), ("cursor", .aiTools), ("bot", .aiTools),
        ("capcut", .designMedia), ("browser", .browsers), ("adspower", .browsers),
        ("godot", .developerTools), ("unity", .developerTools), ("unreal", .developerTools),
        ("ollama", .aiTools), ("perplexity", .aiTools), ("windsurf", .aiTools), ("lm studio", .aiTools),
        ("jetbrains", .developerTools), ("terminal", .developerTools), ("steam", .games),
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
