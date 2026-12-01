import Foundation
import ShinyDockCore

/// Claude Code's 5-hour and weekly limits. Default method, read-only:
///
/// 1. Live mode (optional): if the status line bridge wrote fresh data in the last 15 minutes,
///    use it. That data is documented and needs no network.
/// 2. Otherwise read Claude Code's saved login (~/.claude/.credentials.json, else the login
///    Keychain via /usr/bin/security) and ask the same undocumented endpoint Claude Code's
///    `/usage` view uses. UNOFFICIAL: it can change without notice.
///
/// SmartDock never refreshes or writes the token. Claude Code refreshes it whenever it runs;
/// if it has expired or is rejected, the chip asks you to open Claude Code instead.
public struct ClaudeUsageProvider: Provider {
    public let id: String
    public let displayName = "Claude Code usage"
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = [.keychain, .network]
    let liveFileURL: URL

    public init(id: String, target: TileTarget, refreshInterval: TimeInterval = 300,
                liveFileURL: URL = ClaudeStatuslineProvider.defaultFileURL) {
        self.id = id
        self.target = target
        self.refreshInterval = refreshInterval
        self.liveFileURL = liveFileURL
    }

    public func fetch() async throws -> Snapshot {
        let live = try? Data(contentsOf: liveFileURL)
        if let live, let updated = Self.updatedAt(live), Date().timeIntervalSince(updated) < 15 * 60,
           let metrics = try? ClaudeStatuslineProvider.parse(live) {
            return Snapshot(providerID: id, target: target, metrics: metrics, reliability: .official)
        }
        do {
            let metrics = try await fetchFromEndpoint()
            return Snapshot(providerID: id, target: target, metrics: metrics, reliability: .unofficial)
        } catch {
            // Older live-mode numbers beat nothing (expired windows read as 0%).
            if let live, let metrics = try? ClaudeStatuslineProvider.parse(live) {
                return Snapshot(providerID: id, target: target, metrics: metrics, reliability: .official)
            }
            throw error
        }
    }

    private func fetchFromEndpoint() async throws -> [Metric] {
        guard let login = Self.readLogin() else {
            if KeychainGate.declined {
                throw ProviderError.waiting("Keychain access was declined. Quit and reopen SmartDock to ask again")
            }
            throw ProviderError.waiting("Sign in to Claude Code to see usage")
        }
        if let expires = login.expiresAt, expires <= Date() {
            throw ProviderError.waiting("Claude Code's sign-in expired. Open Claude Code to renew it")
        }
        let (data, status) = try await HTTP.get(
            URL(string: "https://api.anthropic.com/api/oauth/usage")!,
            headers: ["Authorization": "Bearer \(login.token)", "anthropic-beta": "oauth-2025-04-20",
                      "Accept": "application/json"])
        switch status {
        case 200..<300: break
        case 401, 403: throw ProviderError.waiting("Sign in to Claude Code again")
        case 429: throw ProviderError.rateLimited("Anthropic asked for fewer checks. Showing the last numbers; trying again in 15 min")
        default: throw ProviderError.badResponse("HTTP \(status) from api.anthropic.com")
        }
        let metrics = Self.parse(data)
        guard !metrics.isEmpty else { throw ProviderError.badResponse("Unrecognized usage response") }
        return metrics
    }

    // MARK: - Saved login (read-only)

    struct Login { let token: String; let expiresAt: Date? }

    static func readLogin() -> Login? {
        let file = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/.credentials.json")
        if let data = try? Data(contentsOf: file), let login = parseLogin(data) { return login }
        if let data = keychainItem(service: "Claude Code-credentials"), let login = parseLogin(data) { return login }
        return nil
    }

    /// {"claudeAiOauth": {"accessToken": "...", "expiresAt": <ms since 1970>, ...}}
    static func parseLogin(_ data: Data) -> Login? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let oauth = json["claudeAiOauth"] as? [String: Any],
              let token = oauth["accessToken"] as? String, !token.isEmpty else { return nil }
        let expires = (oauth["expiresAt"] as? NSNumber).map { value -> Date in
            let raw = value.doubleValue
            return Date(timeIntervalSince1970: raw > 1e11 ? raw / 1000 : raw)
        }
        return Login(token: token, expiresAt: expires)
    }

    /// Reads the item with Apple's `security` tool (the same way other usage meters do), so the
    /// Keychain prompt names `security` and SmartDock is never added to the item's access list.
    static func keychainItem(service: String) -> Data? {
        guard !KeychainGate.declined else { return nil }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/security")
        process.arguments = ["find-generic-password", "-s", service, "-w"]
        let out = Pipe()
        process.standardOutput = out
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return nil }
        // Don't hang forever on an unanswered Keychain prompt.
        let killer = DispatchWorkItem { if process.isRunning { process.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 120, execute: killer)
        let data = out.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        killer.cancel()
        // 44 = no such item. Anything else (Deny, timeout) stops asking until SmartDock restarts,
        // so a declined prompt never comes back every five minutes.
        if process.terminationStatus != 0 {
            if process.terminationStatus != 44 { KeychainGate.declined = true }
            return nil
        }
        let text = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("{") { return Data(text.utf8) }
        return hexDecode(text)  // `security -w` prints hex when the value isn't plain text
    }

    static func hexDecode(_ hex: String) -> Data? {
        guard hex.count % 2 == 0, !hex.isEmpty else { return nil }
        var bytes = [UInt8]()
        bytes.reserveCapacity(hex.count / 2)
        var index = hex.startIndex
        while index < hex.endIndex {
            let next = hex.index(index, offsetBy: 2)
            guard let byte = UInt8(hex[index..<next], radix: 16) else { return nil }
            bytes.append(byte)
            index = next
        }
        return Data(bytes)
    }

    static func updatedAt(_ live: Data) -> Date? {
        guard let json = try? JSONSerialization.jsonObject(with: live) as? [String: Any],
              let seconds = (json["updated_at"] as? NSNumber)?.doubleValue else { return nil }
        return Date(timeIntervalSince1970: seconds)
    }

    // MARK: - Response

    /// {"five_hour": {"utilization": 42.0, "resets_at": "<ISO8601>"}, "seven_day": {...}}.
    public static func parse(_ data: Data) -> [Metric] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [] }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let isoPlain = ISO8601DateFormatter()
        var metrics: [Metric] = []
        for (key, label) in [("five_hour", "5h"), ("seven_day", "Wk")] {
            // A missing or null window means this plan has no such limit: leave it out.
            guard let window = root[key] as? [String: Any],
                  let used = (window["utilization"] as? NSNumber)?.doubleValue else { continue }
            let resetString = window["resets_at"] as? String
            let resets = resetString.flatMap { iso.date(from: $0) ?? isoPlain.date(from: $0) }
            metrics.append(.gauge(label: label, fraction: min(max(used / 100, 0), 1), resetsAt: resets))
        }
        return metrics
    }
}

/// Remembers a declined Keychain prompt for the rest of this run.
enum KeychainGate {
    private static let lock = NSLock()
    private static var value = false
    static var declined: Bool {
        get { lock.lock(); defer { lock.unlock() }; return value }
        set { lock.lock(); value = newValue; lock.unlock() }
    }
}
