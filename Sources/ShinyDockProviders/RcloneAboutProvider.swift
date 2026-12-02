import Foundation
import ShinyDockCore

/// The person's own rclone (usually from Homebrew). SmartDock never installs it, never bundles
/// it and never reads its config file: the person signs in to PikPak through rclone in
/// Terminal, and SmartDock only runs read-only commands (`listremotes`, `about`).
/// rclone is always run directly by full path, never through a shell.
public enum Rclone {
    /// Where Homebrew (Apple silicon, Intel), rclone's own installer and MacPorts put it.
    static let folders = ["/opt/homebrew/bin", "/usr/local/bin", "/opt/local/bin"]

    public static var executable: URL? { find("rclone") }
    public static var homebrew: URL? { find("brew", in: ["/opt/homebrew/bin", "/usr/local/bin"]) }

    static func find(_ name: String, in folders: [String] = folders) -> URL? {
        folders.map { "\($0)/\(name)" }
            .first { FileManager.default.isExecutableFile(atPath: $0) }
            .map { URL(fileURLWithPath: $0) }
    }

    /// Never wait for a password: an encrypted rclone config fails fast instead of hanging.
    static let quiet = ["--ask-password=false"]

    public struct Remote: Hashable, Sendable, Identifiable {
        public let name: String
        public let type: String
        /// What rclone takes on the command line, e.g. "pikpak:".
        public var spec: String { name + ":" }
        public var id: String { name }
    }

    /// Remote names and types only (`rclone listremotes --long`); no secrets are read.
    public static func remotes(_ rclone: URL) async throws -> [Remote] {
        let data = try await Shell.exec(rclone, arguments: ["listremotes", "--long"] + quiet, timeout: 15)
        return parseRemotes(String(decoding: data, as: UTF8.self))
    }

    /// Lines look like "pikpak:   pikpak" (newer rclone may add a description after the type).
    /// Names can hold spaces but never a colon, so split at the first colon.
    public static func parseRemotes(_ text: String) -> [Remote] {
        text.split(whereSeparator: \.isNewline).compactMap { line in
            guard let colon = line.firstIndex(of: ":") else { return nil }
            let name = line[..<colon].trimmingCharacters(in: .whitespaces)
            let type = line[line.index(after: colon)...].split(separator: " ").first.map(String.init) ?? ""
            return name.isEmpty ? nil : Remote(name: name, type: type.lowercased())
        }
    }

    /// A remote spec SmartDock is willing to pass on: "name:" and nothing that could read as a
    /// flag or a local path.
    public static func isValidSpec(_ spec: String) -> Bool {
        guard spec.hasSuffix(":"), !spec.hasPrefix("-") else { return false }
        let name = spec.dropLast()
        return !name.isEmpty && name.allSatisfy { $0.isLetter || $0.isNumber || " _-.+@".contains($0) }
            && name.first != " " && name.last != " "
    }

    /// "pikpak", or "pikpak2", "pikpak3"… when that name is already taken by another remote.
    public static func freeName(_ base: String = "pikpak", taken: [Remote]) -> String {
        let names = Set(taken.map(\.name))
        if !names.contains(base) { return base }
        return (2...).lazy.map { "\(base)\($0)" }.first { !names.contains($0) }!
    }

    // MARK: - Terminal steps (the person runs these; SmartDock only writes them out)

    public static let homebrewInstall =
        #"/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)""#

    public static func rcloneInstall(brew: URL?) -> String {
        "\(brew.map { quote($0.path) } ?? "brew") install rclone"
    }

    /// Asks for the PikPak email and password in Terminal (the password hidden), saves them
    /// to rclone's own config, then checks that PikPak answers. The password never touches
    /// SmartDock, and only rclone's obscured form ever appears in a command's arguments.
    /// `again` updates an existing remote (new password) instead of adding one, and keeps it
    /// if PikPak says no.
    public static func signInScript(rclone: URL, name: String, again: Bool = false) -> String {
        let r = quote(rclone.path), n = quote(name), spec = quote(name + ":")
        let save = again ? "config update \(n) user \"$who\" pass \"$obscured\""
            : "config create \(n) pikpak user \"$who\" pass \"$obscured\""
        let undo = again ? "" : "\(r) config delete \(n) >/dev/null 2>&1"
        return """
        clear
        echo "Sign in to PikPak for rclone"
        echo "Your password goes only into rclone's own settings. SmartDock never sees it."
        echo
        read "who?PikPak email or phone: "
        read -s "secret?PikPak password (hidden): "; echo
        obscured=$(printf '%s' "$secret" | \(r) obscure -); unset secret
        \(r) \(save) --no-obscure --non-interactive >/dev/null
        unset obscured
        echo "Checking with PikPak…"
        if \(r) about \(spec); then
          echo; echo "✓ Done. Go back to SmartDock; you can close this window."
        else
          \(undo)
          echo; echo "✗ PikPak didn't accept that. Close this window and try again from SmartDock."
        fi
        """
    }

    static func quote(_ text: String) -> String { "'" + text.replacingOccurrences(of: "'", with: #"'\''"#) + "'" }
}

/// Cloud storage used and free, via `rclone about <remote> --json`. For PikPak, rclone's
/// pikpak backend (open source, built on PikPak's unofficial API). With no remote chosen it
/// uses the first PikPak remote rclone has.
public struct RcloneAboutProvider: Provider {
    public let id: String
    public let displayName = "Storage"
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = [.shell, .network]
    let remote: String?

    public init(id: String, target: TileTarget, remote: String?, refreshInterval: TimeInterval = 3600) {
        self.id = id
        self.target = target
        self.remote = remote
        self.refreshInterval = refreshInterval
    }

    struct About: Decodable { let total: Double?; let used: Double?; let free: Double? }

    public static func parse(_ data: Data) throws -> [Metric] {
        let about = try JSONDecoder().decode(About.self, from: data)
        var metrics: [Metric] = []
        if let total = about.total, let used = about.used, total > 0 {
            metrics.append(.gauge(label: "Used", fraction: min(max(used / total, 0), 1), resetsAt: nil))
        }
        if let free = about.free ?? about.total.flatMap({ t in about.used.map { t - $0 } }) {
            metrics.append(.quantity(label: "Free", value: free / 1_000_000_000, unit: "GB"))
        }
        return metrics
    }

    /// One `rclone about`, for the provider and for the setup's last step.
    public static func about(rclone: URL, spec: String) async throws -> [Metric] {
        guard Rclone.isValidSpec(spec) else { throw ProviderError.missingOption("remote") }
        let data: Data
        do {
            data = try await Shell.exec(rclone, arguments: ["about", spec, "--json"] + Rclone.quiet, timeout: 60)
        } catch {
            throw ProviderError.waiting("Sign in again: PikPak didn't answer through rclone")
        }
        let metrics = try parse(data)
        guard !metrics.isEmpty else { throw ProviderError.badResponse("rclone didn't report PikPak's storage") }
        return metrics
    }

    public func fetch() async throws -> Snapshot {
        guard let rclone = Rclone.executable else {
            throw ProviderError.waiting("Waiting for rclone: see the steps in Settings")
        }
        var spec = remote
        if spec == nil {
            let remotes = (try? await Rclone.remotes(rclone)) ?? []
            spec = remotes.first { $0.type == "pikpak" }?.spec
        }
        guard let spec else { throw ProviderError.waiting("Sign in to PikPak in rclone: see the steps in Settings") }
        let metrics = try await Self.about(rclone: rclone, spec: spec)
        return Snapshot(providerID: id, target: target, metrics: metrics, reliability: .unofficial)
    }
}
