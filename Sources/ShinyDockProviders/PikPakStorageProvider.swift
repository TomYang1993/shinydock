import Foundation
import ShinyDockCore

/// PikPak's official command-line tool (`pikpak`, github.com/pikcloud). The person installs it
/// and signs in with it (browser sign-in, so Google and Apple accounts work); SmartDock never
/// sees that login. SmartDock only runs `pikpak auth status -F json`, directly by path.
public enum PikPakCLI {
    /// PikPak's installer uses ~/.local/bin; Homebrew uses /opt/homebrew/bin or /usr/local/bin.
    public static var executable: URL? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return find("pikpak", in: ["\(home)/.local/bin", "/opt/homebrew/bin", "/usr/local/bin"])
    }

    public static var homebrew: URL? { find("brew", in: ["/opt/homebrew/bin", "/usr/local/bin"]) }

    static func find(_ name: String, in folders: [String]) -> URL? {
        folders.map { "\($0)/\(name)" }
            .first { FileManager.default.isExecutableFile(atPath: $0) }
            .map { URL(fileURLWithPath: $0) }
    }

    /// Whether the CLI has a saved sign-in, from file names only (nothing is opened or read).
    /// Cheap enough to check every few seconds while the person signs in.
    public static var hasSavedSignIn: Bool {
        let folder = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".pikpak")
        return [".credentials.json", ".pat.json"].contains {
            FileManager.default.fileExists(atPath: folder.appendingPathComponent($0).path)
        }
    }

    /// No update reminders or diagnostic log when SmartDock runs it in the background.
    static let environment = ["PIKPAK_NO_UPDATE_NOTIFIER": "1", "PIKPAK_NO_LOG": "1", "PIKPAK_NO_SKILL_SYNC": "1"]

    /// Account panel as JSON: logged_in, storage {total, used, in_trash, is_unlimited}, vip…
    public static func status(_ pikpak: URL) async throws -> Data {
        try await Shell.exec(pikpak, arguments: ["auth", "status", "-F", "json"], timeout: 30, environment: environment)
    }

    // MARK: - Terminal steps (the person runs these; SmartDock only writes them out)

    public static func install(brew: URL?) -> String {
        if let brew { return "\(quote(brew.path)) install pikcloud/tap/pikpak-cli" }
        return "curl -fsSL https://download.mypikpak.com/cli/install.sh | bash"
    }

    public static func signIn(pikpak: URL?) -> String {
        "\(pikpak.map { quote($0.path) } ?? "pikpak") auth login"
    }

    static func quote(_ text: String) -> String { "'" + text.replacingOccurrences(of: "'", with: #"'\''"#) + "'" }
}

/// PikPak storage used and free, from the official CLI's account panel.
public struct PikPakStorageProvider: Provider {
    public let id: String
    public let displayName = "PikPak storage"
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = [.shell, .network]

    public init(id: String, target: TileTarget, refreshInterval: TimeInterval = 3600) {
        self.id = id
        self.target = target
        self.refreshInterval = refreshInterval
    }

    public enum Status: Equatable {
        case signedOut
        case storage([Metric])
    }

    /// Reads `auth status -F json`. Sizes may come as numbers, numeric strings or display
    /// strings ("1.2 TB"), so all three are accepted.
    public static func parse(_ data: Data) -> Status? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        if root["logged_in"] as? Bool == false { return .signedOut }
        guard let storage = root["storage"] as? [String: Any] else { return nil }
        var metrics: [Metric] = []
        let total = bytes(storage["total"]), used = bytes(storage["used"])
        let unlimited = storage["is_unlimited"] as? Bool ?? false
        if !unlimited, let total, let used, total > 0 {
            metrics.append(.gauge(label: "Used", fraction: min(max(used / total, 0), 1), resetsAt: nil))
            metrics.append(.quantity(label: "Free", value: max(total - used, 0) / 1_000_000_000, unit: "GB"))
        } else if let used {
            metrics.append(.quantity(label: "Stored", value: used / 1_000_000_000, unit: "GB"))
        }
        return metrics.isEmpty ? nil : .storage(metrics)
    }

    /// 1234 / "1234" / "1.2 TB" / "512MB" -> bytes (decimal units, like Finder).
    static func bytes(_ value: Any?) -> Double? {
        if let number = value as? NSNumber, !(value is Bool) { return number.doubleValue }
        guard let text = (value as? String)?.trimmingCharacters(in: .whitespaces), !text.isEmpty else { return nil }
        if let plain = Double(text) { return plain }
        let pattern = #"^([0-9]+(?:\.[0-9]+)?)\s*([KMGTP]?)I?B?$"#
        guard let match = text.uppercased().range(of: pattern, options: .regularExpression) else { return nil }
        let token = String(text.uppercased()[match])
        let number = Double(token.prefix { $0.isNumber || $0 == "." }) ?? 0
        let unit = token.drop { $0.isNumber || $0 == "." || $0 == " " }.first.map(String.init) ?? ""
        let power = ["": 0, "B": 0, "K": 1, "M": 2, "G": 3, "T": 4, "P": 5][unit] ?? 0
        return number * pow(1000, Double(power))
    }

    /// One status check, for the provider and for the setup's last step.
    public static func check(_ pikpak: URL) async throws -> [Metric] {
        let data: Data
        do {
            data = try await PikPakCLI.status(pikpak)
        } catch {
            throw ProviderError.waiting(PikPakCLI.hasSavedSignIn
                ? "Waiting for PikPak: the PikPak CLI didn't answer"
                : "Sign in to the PikPak CLI: see the steps in Settings")
        }
        switch parse(data) {
        case .storage(let metrics): return metrics
        case .signedOut: throw ProviderError.waiting("Sign in to the PikPak CLI: see the steps in Settings")
        case nil: throw ProviderError.badResponse("the PikPak CLI's account report changed format")
        }
    }

    public func fetch() async throws -> Snapshot {
        guard let pikpak = PikPakCLI.executable else {
            throw ProviderError.waiting("Waiting for the PikPak CLI: see the steps in Settings")
        }
        return Snapshot(providerID: id, target: target, metrics: try await Self.check(pikpak), reliability: .official)
    }
}
