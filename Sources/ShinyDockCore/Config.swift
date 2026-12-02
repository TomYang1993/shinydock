import Foundation

/// One configured provider instance. `kind` selects the implementation in ProviderFactory;
/// `options` are kind-specific string settings (never secrets: those live in the Keychain).
public struct ProviderConfig: Codable, Sendable, Hashable {
    public var id: String
    public var kind: String
    public var target: TileTarget
    public var refreshInterval: TimeInterval?
    public var enabled: Bool?
    public var options: [String: String]?

    public init(id: String, kind: String, target: TileTarget, refreshInterval: TimeInterval? = nil,
                enabled: Bool? = true, options: [String: String]? = nil) {
        self.id = id
        self.kind = kind
        self.target = target
        self.refreshInterval = refreshInterval
        self.enabled = enabled
        self.options = options
    }

    public func option(_ key: String) -> String? { options?[key] }
}

/// Optional per-app look for chips, keyed by bundle id in config.json `styles`.
/// Anything left out is chosen automatically from the icon's own colors.
public struct ChipStyle: Codable, Sendable, Hashable {
    /// "auto" (default), "black", "white", or a hex color like "#1A1A1A".
    public var text: String?
    /// "auto" (default), "none", or a hex color for the soft fade behind the text.
    public var scrim: String?
    /// 0...1, strength of the scrim. Default 0.35.
    public var scrimOpacity: Double?
    /// Thin outline + soft shadow so text lifts off the icon. Default true.
    public var halo: Bool?

    public init(text: String? = nil, scrim: String? = nil, scrimOpacity: Double? = nil, halo: Bool? = nil) {
        self.text = text
        self.scrim = scrim
        self.scrimOpacity = scrimOpacity
        self.halo = halo
    }
}

public struct AppConfig: Codable, Sendable {
    public var providers: [ProviderConfig]
    /// Per-app chip overrides, keyed by bundle id. Optional.
    public var styles: [String: ChipStyle]?
    /// Categories the user picked by dragging in Settings, keyed by bundle id. Optional.
    public var categories: [String: String]?

    public init(providers: [ProviderConfig], styles: [String: ChipStyle]? = nil,
                categories: [String: String]? = nil) {
        self.providers = providers
        self.styles = styles
        self.categories = categories
    }

    /// ~/Library/Application Support/SmartDock/config.json
    public static var defaultURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("SmartDock/config.json")
    }

    public static func load(from url: URL = defaultURL) throws -> AppConfig {
        try JSONDecoder().decode(AppConfig.self, from: Data(contentsOf: url))
    }

    /// Drops or moves sources SmartDock no longer ships: PikPak through rclone gave way to
    /// PikPak's official CLI. The old entry not tied to PikPak's icon is dropped; the one on
    /// PikPak's icon moves to the CLI, switched off until its setup is done.
    /// Returns true if anything changed.
    @discardableResult
    public mutating func removeRetiredSources() -> Bool {
        let before = providers
        providers.removeAll { $0.kind == "rclone.about" && $0.target == .virtual(id: "pikpak") }
        for index in providers.indices where providers[index].kind == "rclone.about" {
            providers[index].kind = "pikpak.storage"
            providers[index].options = nil
            providers[index].enabled = false
        }
        return providers != before
    }

    /// One-time upgrade for configs written before the read-only login method became the
    /// default: the old status-line entry folds into `claude.usage` (live mode is built in),
    /// and Claude and Codex usage are switched on. Returns true if anything changed.
    @discardableResult
    public mutating func migrateUsageSources() -> Bool {
        var changed = false
        let before = providers.count
        providers.removeAll { $0.kind == "demo" }  // the old demo chip is gone for good
        if providers.count != before { changed = true }
        if let old = providers.firstIndex(where: { $0.kind == "claude.statusline" }) {
            if let usage = providers.firstIndex(where: { $0.kind == "claude.usage" }) {
                providers[usage].target = providers[old].target
                providers.remove(at: old)
            } else {
                providers[old].kind = "claude.usage"
                providers[old].refreshInterval = 300
            }
            changed = true
        }
        if !providers.contains(where: { $0.kind == "grokbot.usage" }),
           var grok = AppConfig.sample.providers.first(where: { $0.kind == "grokbot.usage" }) {
            grok.enabled = true  // upgrades keep their old behaviour; only new installs start off
            providers.append(grok)
            changed = true
        }
        for index in providers.indices where ["claude.usage", "codex.usage"].contains(providers[index].kind) {
            if providers[index].enabled == false { providers[index].enabled = true; changed = true }
        }
        return changed
    }

    public func save(to url: URL = defaultURL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(self).write(to: url, options: .atomic)
    }

    /// Mirrors Config/config.sample.json; written on first launch. Everything starts switched
    /// off: people turn on only the apps they care about in Connect apps.
    public static let sample = AppConfig(providers: [
        ProviderConfig(id: "xcode-project", kind: "xcode.activeWorkspace", target: .app(bundleID: "com.apple.dt.Xcode"),
                       refreshInterval: 300, enabled: false),
        ProviderConfig(id: "deepseek", kind: "deepseek.balance", target: .virtual(id: "deepseek"),
                       refreshInterval: 1800, enabled: false, options: ["keychainAccount": "deepseek"]),
        ProviderConfig(id: "godot-update", kind: "github.release", target: .app(bundleID: "org.godotengine.godot"),
                       refreshInterval: 86_400, enabled: false, options: ["repo": "godotengine/godot"]),
        ProviderConfig(id: "codex-usage", kind: "codex.usage", target: .app(bundleID: "com.openai.codex"),
                       refreshInterval: 300, enabled: false),
        ProviderConfig(id: "claude-usage", kind: "claude.usage", target: .app(bundleID: "com.anthropic.claudefordesktop"),
                       refreshInterval: 300, enabled: false),
        ProviderConfig(id: "grokbot-usage", kind: "grokbot.usage", target: .app(bundleID: "com.anysphere.sand"),
                       refreshInterval: 300, enabled: false),
    ])
}
