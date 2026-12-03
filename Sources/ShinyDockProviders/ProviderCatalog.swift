import Foundation
import ShinyDockCore

/// App categories: each one has a standard trait its connectors show (docs/DESIGN.md, section 2).
public enum ProviderCategory: Int, CaseIterable, Sendable, Comparable {
    case aiTools, aiCredit, cloudDrives, developerTools, productivity, designMedia, communication,
         browsers, games, utilities, other

    public var title: String {
        switch self {
        case .aiTools: "AI tools"
        case .aiCredit: "AI API credit"
        case .cloudDrives: "Cloud drives"
        case .developerTools: "Developer tools"
        case .productivity: "Productivity"
        case .designMedia: "Design & media"
        case .communication: "Communication"
        case .browsers: "Browsers"
        case .games: "Games"
        case .utilities: "Utilities"
        case .other: "Other"
        }
    }

    /// The one thing every connector in the category shows. Categories without a curated
    /// trait yet fall back to CPU & memory.
    public var trait: String {
        switch self {
        case .aiTools: "Usage left before a limit, and when it resets"
        case .aiCredit: "Prepaid credit left"
        case .cloudDrives: "Storage used and free"
        case .developerTools: "Current project and updates"
        default: "CPU and memory use"
        }
    }

    public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }

    /// Stable name for config.json ("aiTools", "productivity", …).
    public var key: String { String(describing: self) }

    public init?(key: String) {
        guard let match = Self.allCases.first(where: { $0.key == key }) else { return nil }
        self = match
    }
}

/// Human-facing description of each provider kind, for the Settings window.
public struct ProviderInfo: Sendable {
    public enum Setup: Sendable {
        case none
        /// Optional "live mode": Claude Code's status line feeds SmartDock directly.
        case claudeCode
        /// An API key kept in the Keychain under the given option (default account).
        case apiKey(optionKey: String, defaultAccount: String)
        /// Plain text options shown as fields (e.g. "repo", "remote", "command").
        case options([String])
    }

    public let title: String
    public let detail: String
    public let setup: Setup
    /// Relies on an undocumented endpoint or file format that can change without notice.
    public var unofficial = false
    public var category: ProviderCategory = .other
}

public enum ProviderCatalog {
    public static func info(for kind: String) -> ProviderInfo {
        switch kind {
        case "claude.usage", "claude.statusline":
            return ProviderInfo(title: "Claude Code usage",
                                detail: "5-hour and weekly limits, read with Claude Code's saved login. "
                                    + "Read-only: SmartDock never changes or renews your login.",
                                setup: .claudeCode, unofficial: true, category: .aiTools)
        case "codex.usage":
            return ProviderInfo(title: "Codex usage",
                                detail: "5-hour and weekly limits from Codex's own app server, falling back "
                                    + "to its session logs. SmartDock never reads Codex's login.",
                                setup: .none, unofficial: true, category: .aiTools)
        case "grokbot.usage":
            return ProviderInfo(title: "Grok Bot usage",
                                detail: "Weekly allowance used, from the usage meter Grok Bot saves on this Mac. "
                                    + "No login or network; as fresh as Grok Bot's last check.",
                                setup: .none, unofficial: true, category: .aiTools)
        case "antigravity.usage":
            return ProviderInfo(title: "Antigravity usage",
                                detail: "5-hour and weekly limits from the usage report of Google's agy tool. "
                                    + "Uses agy's own sign-in; SmartDock never reads Antigravity's login.",
                                setup: .none, unofficial: true, category: .aiTools)
        case "dsh.usage":
            return ProviderInfo(title: "DeepSeek balance",
                                detail: "Money left on your DeepSeek account, and today's spend, from the meter "
                                    + "DeepSeek Harness saves on this Mac. Pay as you go, so there is no usage limit. "
                                    + "No login or network.",
                                setup: .none, unofficial: true, category: .aiTools)
        case "pikpak.storage":
            return ProviderInfo(title: "PikPak storage",
                                detail: "Storage used and free, from PikPak's official command-line tool. "
                                    + "Uses the tool's own sign-in; SmartDock never sees your PikPak login.",
                                setup: .none, category: .cloudDrives)
        case "xcode.activeWorkspace":
            return ProviderInfo(title: "Xcode project",
                                detail: "Name of the project open in Xcode. Asks once to control Xcode.",
                                setup: .none, category: .developerTools)
        case "deepseek.balance":
            return ProviderInfo(title: "DeepSeek balance",
                                detail: "API credit left, from DeepSeek's official balance API.",
                                setup: .apiKey(optionKey: "keychainAccount", defaultAccount: "deepseek"), category: .aiCredit)
        case "github.release":
            return ProviderInfo(title: "Update available",
                                detail: "Compares the installed version with the latest GitHub release.",
                                setup: .options(["repo"]), category: .developerTools)
        case "process.usage":
            return ProviderInfo(title: "CPU & memory",
                                detail: "The app's CPU and memory use, including its helpers. Same numbers as Activity Monitor.",
                                setup: .none, category: .other)
        case "shell.json":
            return ProviderInfo(title: "Custom script",
                                detail: "Any command that prints SmartDock's small JSON format.",
                                setup: .options(["command"]), category: .other)
        default:
            return ProviderInfo(title: kind, detail: "", setup: .none)
        }
    }
}
