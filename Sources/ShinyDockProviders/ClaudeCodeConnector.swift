import Foundation
import ShinyDockCore

/// Connects ShinyDock to Claude Code without the user editing files by hand.
///
/// Connect: installs the bridge script to ~/Library/Application Support/ShinyDock/, backs up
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

    public static var isConnected: Bool {
        guard let settings = try? readSettings() else { return false }
        return isBridge(settings["statusLine"])
    }

    // MARK: - Connect / disconnect

    /// `bundledBridge`: the script shipped inside ShinyDock.app (Contents/Resources).
    public static func connect(bundledBridge: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: supportDir, withIntermediateDirectories: true)
        if fm.fileExists(atPath: installedBridgeURL.path) { try fm.removeItem(at: installedBridgeURL) }
        try fm.copyItem(at: bundledBridge, to: installedBridgeURL)
        try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: installedBridgeURL.path)

        var settings = try readSettings()
        if isBridge(settings["statusLine"]) { return }  // already connected
        try backupSettings()

        // Remember the exact previous value for disconnect.
        let original: [String: Any] = ["statusLine": settings["statusLine"] ?? NSNull()]
        try JSONSerialization.data(withJSONObject: original, options: [.prettyPrinted])
            .write(to: originalStatusLineURL, options: .atomic)

        settings["statusLine"] = connectedStatusLine(previous: settings["statusLine"], bridgePath: installedBridgeURL.path)
        try writeSettings(settings)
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
        guard isBridge(settings["statusLine"]) else { return }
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
        let data = try Data(contentsOf: settingsURL)
        if data.isEmpty { return [:] }
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ProviderError.badResponse("~/.claude/settings.json is not a JSON object")
        }
        return object
    }

    static func writeSettings(_ settings: [String: Any]) throws {
        try FileManager.default.createDirectory(at: settingsURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        let data = try JSONSerialization.data(withJSONObject: settings,
                                              options: [.prettyPrinted, .withoutEscapingSlashes])
        try data.write(to: settingsURL, options: .atomic)
    }

    /// ~/.claude/settings.json.shinydock-<timestamp>.bak
    static func backupSettings() throws {
        guard FileManager.default.fileExists(atPath: settingsURL.path) else { return }
        let stamp = Int(Date().timeIntervalSince1970)
        let backup = settingsURL.deletingLastPathComponent()
            .appendingPathComponent("settings.json.shinydock-\(stamp).bak")
        try FileManager.default.copyItem(at: settingsURL, to: backup)
    }
}
