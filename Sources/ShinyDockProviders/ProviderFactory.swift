import Foundation
import ShinyDockCore

/// Maps config `kind` strings to provider implementations.
public enum ProviderFactory {
    public static func make(_ config: ProviderConfig) throws -> any Provider {
        let interval = config.refreshInterval
        switch config.kind {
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
        case "codex.usage":
            return CodexUsageProvider(id: config.id, target: config.target, refreshInterval: interval ?? 300)
        case "claude.usage", "claude.statusline":  // statusline = old config; live mode is built in now
            return ClaudeUsageProvider(id: config.id, target: config.target, refreshInterval: interval ?? 300)
        case "grokbot.usage":
            return GrokBotUsageProvider(id: config.id, target: config.target, refreshInterval: interval ?? 300)
        case "antigravity.usage":
            return AntigravityUsageProvider(id: config.id, target: config.target, refreshInterval: interval ?? 600)
        case "dsh.usage":
            return DeepSeekHarnessUsageProvider(
                id: config.id, target: config.target, refreshInterval: interval ?? 300,
                keychainAccount: config.option("keychainAccount") ?? DeepSeekHarnessUsageProvider.defaultKeychainAccount,
                settings: DeepSeekDisplay.Settings(options: config.options))
        case "pikpak.storage":
            return PikPakStorageProvider(id: config.id, target: config.target, refreshInterval: interval ?? 3600)
        case "process.usage":
            guard case .app(let bundleID) = config.target else { throw ProviderError.missingOption("target.app") }
            return ProcessUsageProvider(id: config.id, bundleID: bundleID, refreshInterval: interval ?? 900)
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
            do {
                let provider = try make(entry)
                // DeepSeek's numbers are all needed for its icon (its tabs pick what shows).
                let hidden: Set<String> = entry.kind == "dsh.usage" ? []
                    : Set((entry.option("hide") ?? "").split(separator: ",").map(String.init))
                providers.append(hidden.isEmpty ? provider : FilteredProvider(base: provider, hidden: hidden))
            } catch {
                errors[entry.id] = String(describing: error)
            }
        }
        return (providers, errors)
    }
}
