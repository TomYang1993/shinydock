import Foundation
import ShinyDockCore

/// Maps config `kind` strings to provider implementations.
public enum ProviderFactory {
    public static func make(_ config: ProviderConfig) throws -> any Provider {
        let interval = config.refreshInterval
        switch config.kind {
        case "demo":
            return DemoProvider(id: config.id, target: config.target, refreshInterval: interval ?? 20)
        case "deepseek.balance":
            return DeepSeekBalanceProvider(
                id: config.id, target: config.target, refreshInterval: interval ?? 1800,
                keychainAccount: config.option("keychainAccount") ?? "deepseek",
                lowBalance: config.option("lowBalance").flatMap(Double.init) ?? 5)
        case "github.release":
            guard case .app(let bundleID) = config.target else { throw ProviderError.missingOption("target.app") }
            guard let repo = config.option("repo") else { throw ProviderError.missingOption("repo") }
            return GitHubReleaseUpdateProvider(id: config.id, bundleID: bundleID, repo: repo,
                                               refreshInterval: interval ?? 86_400)
        case "xcode.activeWorkspace":
            return XcodeActiveWorkspaceProvider(id: config.id, refreshInterval: interval ?? 300)
        case "codex.usage":
            return CodexUsageProvider(id: config.id, target: config.target, refreshInterval: interval ?? 300)
        case "claude.statusline":
            return ClaudeStatuslineProvider(id: config.id, target: config.target, refreshInterval: interval ?? 60)
        case "claude.usage":
            return ClaudeUsageProvider(id: config.id, target: config.target, refreshInterval: interval ?? 300)
        case "rclone.about":
            guard let remote = config.option("remote") else { throw ProviderError.missingOption("remote") }
            return RcloneAboutProvider(id: config.id, target: config.target, remote: remote,
                                       refreshInterval: interval ?? 3600)
        case "shell.json":
            guard let command = config.option("command") else { throw ProviderError.missingOption("command") }
            return ShellJSONProvider(id: config.id, target: config.target, command: command,
                                     refreshInterval: interval ?? 300)
        default:
            throw ProviderError.notImplemented("provider kind '\(config.kind)'")
        }
    }

    /// Builds all enabled providers, collecting config errors instead of failing the whole app.
    public static func makeAll(_ config: AppConfig) -> (providers: [any Provider], errors: [String: String]) {
        var providers: [any Provider] = []
        var errors: [String: String] = [:]
        for entry in config.providers where entry.enabled ?? true {
            do { providers.append(try make(entry)) } catch { errors[entry.id] = String(describing: error) }
        }
        return (providers, errors)
    }
}
