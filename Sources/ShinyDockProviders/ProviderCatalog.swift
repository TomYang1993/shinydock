import Foundation
import ShinyDockCore

/// Human-facing description of each provider kind, for the Settings window.
public struct ProviderInfo: Sendable {
    public enum Setup: Sendable {
        case none
        /// Optional "live mode": Claude Code's status line feeds ShinyDock directly.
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
}

public enum ProviderCatalog {
    public static func info(for kind: String) -> ProviderInfo {
        switch kind {
        case "claude.usage", "claude.statusline":
            return ProviderInfo(title: "Claude Code usage",
                                detail: "5-hour and weekly limits, read with Claude Code's saved login. "
                                    + "Read-only: ShinyDock never changes or renews your login.",
                                setup: .claudeCode, unofficial: true)
        case "codex.usage":
            return ProviderInfo(title: "Codex usage",
                                detail: "5-hour and weekly limits from Codex's own app server, falling back "
                                    + "to its saved login and session logs.",
                                setup: .none, unofficial: true)
        case "grokbot.usage":
            return ProviderInfo(title: "Grok Bot usage",
                                detail: "Weekly allowance used, from the usage meter Grok Bot saves on this Mac. "
                                    + "No login or network; as fresh as Grok Bot's last check.",
                                setup: .none, unofficial: true)
        case "xcode.activeWorkspace":
            return ProviderInfo(title: "Xcode project",
                                detail: "Name of the project open in Xcode. Asks once to control Xcode.",
                                setup: .none)
        case "deepseek.balance":
            return ProviderInfo(title: "DeepSeek balance",
                                detail: "API credit left, from DeepSeek's official balance API.",
                                setup: .apiKey(optionKey: "keychainAccount", defaultAccount: "deepseek"))
        case "github.release":
            return ProviderInfo(title: "Update available",
                                detail: "Compares the installed version with the latest GitHub release.",
                                setup: .options(["repo"]))
        case "rclone.about":
            return ProviderInfo(title: "Cloud storage left",
                                detail: "Free space via rclone (works for PikPak, Google Drive, Dropbox…).",
                                setup: .options(["remote"]), unofficial: true)
        case "shell.json":
            return ProviderInfo(title: "Custom script",
                                detail: "Any command that prints ShinyDock's small JSON format.",
                                setup: .options(["command"]))
        default:
            return ProviderInfo(title: kind, detail: "", setup: .none)
        }
    }
}
