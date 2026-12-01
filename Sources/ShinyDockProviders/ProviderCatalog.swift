import Foundation
import ShinyDockCore

/// Human-facing description of each provider kind, for the Settings window.
public struct ProviderInfo: Sendable {
    public enum Setup: Sendable {
        case none
        /// One-click connect that edits another tool's settings (Claude Code status line).
        case claudeCode
        /// An API key kept in the Keychain under the given option (default account).
        case apiKey(optionKey: String, defaultAccount: String)
        /// Plain text options shown as fields (e.g. "repo", "remote", "command").
        case options([String])
    }

    public let title: String
    public let detail: String
    public let setup: Setup
}

public enum ProviderCatalog {
    public static func info(for kind: String) -> ProviderInfo {
        switch kind {
        case "claude.statusline":
            return ProviderInfo(title: "Claude Code usage",
                                detail: "5-hour and weekly limits, from Claude Code's status line. No Keychain, no network.",
                                setup: .claudeCode)
        case "claude.usage":
            return ProviderInfo(title: "Claude usage (Keychain, unofficial)",
                                detail: "Asks Anthropic directly using Claude Code's saved login. Shows a Keychain prompt.",
                                setup: .none)
        case "codex.usage":
            return ProviderInfo(title: "Codex usage",
                                detail: "5-hour and weekly limits from Codex session logs in ~/.codex. Unofficial format.",
                                setup: .none)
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
                                setup: .options(["remote"]))
        case "shell.json":
            return ProviderInfo(title: "Custom script",
                                detail: "Any command that prints ShinyDock's small JSON format.",
                                setup: .options(["command"]))
        default:
            return ProviderInfo(title: kind, detail: "", setup: .none)
        }
    }
}
