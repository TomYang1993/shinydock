import Foundation
import ShinyDockCore

/// Connects SmartDock to Claude Code without the user editing files by hand.
///
/// Connect: installs the bridge script to ~/Library/Application Support/SmartDock/, backs up
/// ~/.claude/settings.json, and sets `statusLine.command` to the bridge, passing the user's
/// previous status line command through so their status line looks the same.
/// Disconnect: restores the exact previous `statusLine` value (or removes the key if there
/// was none). Only the `statusLine` key is ever changed.
public enum ClaudeCodeConnector {
    public static let bridgeName = "claude-statusline-bridge.sh"

    public static var settingsURL: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/settings.json")
    }

    static var supportDir: URL { AppConfig.defaultURL.deletingLastPathComponent() }
    public static var installedBridgeURL: URL { supportDir.appendingPathComponent(bridgeName) }
    static var originalStatusLineURL: URL { supportDir.appendingPathComponent("claude-statusline-original.json") }

    // MARK: - Status

    public enum State: Equatable, Sendable {
        case notConnected
        case connected
        /// We connected earlier, but the status line no longer runs the bridge (another tool,
        /// a dotfiles sync, or the user changed it).
        case changedElsewhere
        /// An organization-managed settings file sets its own status line, which wins.
        case managedOverride
        /// settings.json can't be written (locked, read-only, or owned by someone else).
        case readOnly
        case unreadable(String)
    }

    /// Claude Code's enterprise policy file; its settings override the user's.
    public static let managedSettingsURL = URL(fileURLWithPath: "/Library/Application Support/ClaudeCode/managed-settings.json")

    public static var isConnected: Bool { state == .connected }

    public static var state: State {
        if let data = try? Data(contentsOf: managedSettingsURL),
           let managed = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           managed["statusLine"] != nil {
            return .managedOverride
        }
        let settings: [String: Any]
        do { settings = try readSettings() } catch { return .unreadable(String(describing: error)) }
        if isBridge(settings["statusLine"]) { return .connected }
        if FileManager.default.fileExists(atPath: originalStatusLineURL.path) { return .changedElsewhere }
        if !isWritable { return .readOnly }
        return .notConnected
    }

    /// Writable through any symlink (e.g. a dotfiles repo) and not locked.
    static var isWritable: Bool {
        let target = resolvedSettingsURL
        let fm = FileManager.default
        if fm.fileExists(atPath: target.path) {
            let locked = (try? fm.attributesOfItem(atPath: target.path)[.immutable] as? Bool) ?? false
            return !locked && fm.isWritableFile(atPath: target.path)
        }
        return fm.isWritableFile(atPath: target.deletingLastPathComponent().path)
            || !fm.fileExists(atPath: target.deletingLastPathComponent().path)
    }

    /// settings.json with symlinks resolved, so writes go into a dotfiles repo instead of
    /// replacing the link with a plain file.
    static var resolvedSettingsURL: URL { settingsURL.resolvingSymlinksInPath() }

    /// What Connect would set, for the confirmation dialog and the manual fallback.
    public static func proposedChange(installedBridgePath: String? = nil) -> (before: String?, after: String) {
        let settings = (try? readSettings()) ?? [:]
        let before = (settings["statusLine"] as? [String: Any])?["command"] as? String
        let after = wrappedCommand(bridgePath: installedBridgePath ?? installedBridgeURL.path, previous: before)
        return (before, after)
    }

    /// JSON to paste by hand when SmartDock can't write the file.
    public static func manualSnippet() -> String {
        let change = proposedChange()
        let statusLine: [String: Any] = ["type": "command", "command": change.after]
        guard let data = try? JSONSerialization.data(withJSONObject: ["statusLine": statusLine],
                                                     options: [.prettyPrinted, .withoutEscapingSlashes]),
              let text = String(data: data, encoding: .utf8) else { return change.after }
        return text
    }

    /// Install (or update) the bridge script without touching settings.json, so a hand-pasted
    /// snippet points at a real file.
    public static func installBridge(from bundledBridge: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: supportDir, withIntermediateDirectories: true)
        let data = try Data(contentsOf: bundledBridge)
        try data.write(to: installedBridgeURL, options: .atomic)
        try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: installedBridgeURL.path)
    }

    /// Seconds since Claude Code last delivered usage, or nil if never.
    public static var lastUpdate: Date? {
        let url = ClaudeStatuslineProvider.defaultFileURL
        return (try? FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate]) as? Date
    }

    // MARK: - Connect / disconnect

    /// `bundledBridge`: the script shipped inside SmartDock.app (Contents/Resources).
    public static func connect(bundledBridge: URL) throws {
        try installBridge(from: bundledBridge)
        guard isWritable else { throw ConnectError.readOnly }

        var settings = try readSettings()
        if isBridge(settings["statusLine"]) { return }  // already connected
        try backupSettings()

        // Remember the exact previous value for disconnect.
        let original: [String: Any] = ["statusLine": settings["statusLine"] ?? NSNull()]
        try JSONSerialization.data(withJSONObject: original, options: [.prettyPrinted])
            .write(to: originalStatusLineURL, options: .atomic)

        settings["statusLine"] = connectedStatusLine(previous: settings["statusLine"], bridgePath: installedBridgeURL.path)
        try writeSettings(settings)
        // Verify: something (a file guard, a sync tool) may have refused or reverted the write.
        guard isBridge(try readSettings()["statusLine"]) else { throw ConnectError.notApplied }
    }

    public enum ConnectError: Error, CustomStringConvertible {
        case readOnly, notApplied
        public var description: String {
            switch self {
            case .readOnly: return "~/.claude/settings.json can't be written (read-only or locked)."
            case .notApplied: return "The change didn't stick: something else rewrote ~/.claude/settings.json."
            }
        }
    }

    /// Run at launch. If Claude Code is connected, keep it working without user action:
    /// refresh the installed bridge from the app bundle (picks up script updates), and if the
    /// status line points at some other copy of the bridge (an older install, a hand-made setup
    /// pointing into the repo), re-point it at the installed copy, keeping the wrapped command.
    /// Returns true if anything changed.
    @discardableResult
    public static func repairIfNeeded(bundledBridge: URL) throws -> Bool {
        var settings = try readSettings()
        guard isBridge(settings["statusLine"]),
              let command = (settings["statusLine"] as? [String: Any])?["command"] as? String else { return false }
        var changed = false
        let fm = FileManager.default
        let bundled = try Data(contentsOf: bundledBridge)
        if (try? Data(contentsOf: installedBridgeURL)) != bundled {
            try fm.createDirectory(at: supportDir, withIntermediateDirectories: true)
            try bundled.write(to: installedBridgeURL, options: .atomic)
            try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: installedBridgeURL.path)
            changed = true
        }
        let expected = wrappedCommand(bridgePath: installedBridgeURL.path, previous: previousCommand(from: command))
        if command != expected {
            try backupSettings()
            var statusLine = settings["statusLine"] as? [String: Any] ?? [:]
            statusLine["command"] = expected
            settings["statusLine"] = statusLine
            try writeSettings(settings)
            changed = true
        }
        return changed
    }

    public static func disconnect() throws {
        var settings = try readSettings()
        guard isBridge(settings["statusLine"]) else {
            // Already changed by something else: just forget our saved state.
            try? FileManager.default.removeItem(at: originalStatusLineURL)
            return
        }
        try backupSettings()
        if let data = try? Data(contentsOf: originalStatusLineURL),
           let saved = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            settings["statusLine"] = saved["statusLine"].flatMap { $0 is NSNull ? nil : $0 }
        } else {
            // Connected by hand (no saved original): unwrap the command instead.
            settings["statusLine"] = disconnectedStatusLine(settings["statusLine"])
        }
        try writeSettings(settings)
        try? FileManager.default.removeItem(at: originalStatusLineURL)
    }

    // MARK: - Pure helpers (unit-tested)

    static func isBridge(_ statusLine: Any?) -> Bool {
        guard let dict = statusLine as? [String: Any], let command = dict["command"] as? String else { return false }
        return command.contains(bridgeName)
    }

    /// Keeps the previous status line's other keys (e.g. padding) and wraps its command.
    static func connectedStatusLine(previous: Any?, bridgePath: String) -> [String: Any] {
        var result = (previous as? [String: Any]) ?? [:]
        let previousCommand = (previous as? [String: Any])?["command"] as? String
        result["type"] = "command"
        result["command"] = wrappedCommand(bridgePath: bridgePath, previous: previousCommand)
        return result
    }

    static func wrappedCommand(bridgePath: String, previous: String?) -> String {
        var command = shellQuote(bridgePath)
        if let previous, !previous.isEmpty { command += " " + shellQuote(previous) }
        return command
    }

    /// The status line without the bridge: the wrapped previous command, or nil if none.
    static func disconnectedStatusLine(_ statusLine: Any?) -> [String: Any]? {
        guard var dict = statusLine as? [String: Any], let command = dict["command"] as? String,
              let previous = previousCommand(from: command) else { return nil }
        dict["command"] = previous
        return dict
    }

    /// `'/path/claude-statusline-bridge.sh' 'old cmd'` -> `old cmd`
    static func previousCommand(from command: String) -> String? {
        guard let range = command.range(of: bridgeName) else { return nil }
        var rest = Substring(command[range.upperBound...])
        if rest.first == "'" || rest.first == "\"" { rest = rest.dropFirst() }
        let trimmed = rest.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        return shellUnquote(trimmed)
    }

    /// Minimal POSIX shell-word unquoting for one argument.
    static func shellUnquote(_ text: String) -> String {
        var out = ""
        var quote: Character? = nil
        var i = text.startIndex
        while i < text.endIndex {
            let c = text[i]
            let next = text.index(after: i)
            if quote == "'" {
                if c == "'" { quote = nil } else { out.append(c) }
            } else if quote == "\"" {
                if c == "\"" { quote = nil }
                else if c == "\\", next < text.endIndex { out.append(text[next]); i = next }
                else { out.append(c) }
            } else if c == "'" || c == "\"" {
                quote = c
            } else if c == "\\", next < text.endIndex {
                out.append(text[next]); i = next
            } else {
                out.append(c)
            }
            i = text.index(after: i)
        }
        return out
    }

    /// POSIX single-quote: 'it'\''s'
    static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    // MARK: - File IO

    static func readSettings() throws -> [String: Any] {
        guard FileManager.default.fileExists(atPath: settingsURL.path) else { return [:] }
        let data = try Data(contentsOf: resolvedSettingsURL)
        if data.isEmpty { return [:] }
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ProviderError.badResponse("~/.claude/settings.json is not a JSON object")
        }
        return object
    }

    static func writeSettings(_ settings: [String: Any]) throws {
        let target = resolvedSettingsURL  // write through symlinks, never replace them
        try FileManager.default.createDirectory(at: target.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        let data = try JSONSerialization.data(withJSONObject: settings,
                                              options: [.prettyPrinted, .withoutEscapingSlashes])
        try data.write(to: target, options: .atomic)
    }

    /// ~/.claude/settings.json.smartdock-<timestamp>.bak
    static func backupSettings() throws {
        guard FileManager.default.fileExists(atPath: settingsURL.path) else { return }
        let source = resolvedSettingsURL
        let stamp = Int(Date().timeIntervalSince1970)
        let backup = settingsURL.deletingLastPathComponent()
            .appendingPathComponent("settings.json.smartdock-\(stamp).bak")
        try FileManager.default.copyItem(at: source, to: backup)
    }
}
