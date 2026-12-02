import AppKit
import Foundation
import ShinyDockCore

/// Runs a command through a login zsh so Homebrew/user PATH entries are available.
public enum Shell {
    public static func run(_ command: String, timeout: TimeInterval = 20) async throws -> Data {
        try await exec(URL(fileURLWithPath: "/bin/zsh"), arguments: ["-lc", command], timeout: timeout)
    }

    /// Runs a program directly, with fixed arguments: no shell, no profile scripts, nothing
    /// in the arguments is ever interpreted.
    public static func exec(_ executable: URL, arguments: [String], timeout: TimeInterval = 20,
                            environment: [String: String] = [:]) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                let process = Process()
                process.executableURL = executable
                process.arguments = arguments
                if !environment.isEmpty {
                    process.environment = ProcessInfo.processInfo.environment.merging(environment) { $1 }
                }
                let stdout = Pipe()
                process.standardOutput = stdout
                process.standardError = FileHandle.nullDevice
                do {
                    try process.run()
                } catch {
                    continuation.resume(throwing: error)
                    return
                }
                let killer = DispatchWorkItem { if process.isRunning { process.terminate() } }
                DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: killer)
                let data = stdout.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()
                killer.cancel()
                if process.terminationStatus == 0 {
                    continuation.resume(returning: data)
                } else {
                    continuation.resume(throwing: ProviderError.commandFailed(status: process.terminationStatus))
                }
            }
        }
    }
}

public enum InstalledApp {
    public static func url(bundleID: String) -> URL? {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
    }

    public static func shortVersion(bundleID: String) -> String? {
        guard let url = url(bundleID: bundleID) else { return nil }
        return Bundle(url: url)?.infoDictionary?["CFBundleShortVersionString"] as? String
    }

    /// Sparkle feed, if the app uses Sparkle. Enables a generic "update available" provider.
    public static func sparkleFeedURL(bundleID: String) -> URL? {
        guard let url = url(bundleID: bundleID),
              let feed = Bundle(url: url)?.infoDictionary?["SUFeedURL"] as? String else { return nil }
        return URL(string: feed)
    }
}

public enum VersionCompare {
    /// "v4.3.1-stable" -> [4, 3, 1]; non-numeric parts count as 0.
    public static func components(_ version: String) -> [Int] {
        let core = version.split(whereSeparator: { $0 == "-" || $0 == " " || $0 == "+" }).first.map(String.init) ?? version
        return core.split(separator: ".").map { Int($0.filter(\.isNumber)) ?? 0 }
    }

    public static func isNewer(_ candidate: String, than installed: String) -> Bool {
        let a = components(candidate), b = components(installed)
        for i in 0..<max(a.count, b.count) {
            let l = i < a.count ? a[i] : 0
            let r = i < b.count ? b[i] : 0
            if l != r { return l > r }
        }
        return false
    }
}

enum HTTP {
    /// No disk cache and no cookie jar: responses can carry account data, and requests carry
    /// sign-in tokens, so nothing is kept after the app quits.
    static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: configuration)
    }()

    /// GET that hands back the status code instead of throwing on non-2xx, so callers can
    /// tell "signed out" (401/403) from "slow down" (429).
    static func get(_ url: URL, headers: [String: String] = [:]) async throws -> (Data, Int) {
        var request = URLRequest(url: url, timeoutInterval: 20)
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        let (data, response) = try await session.data(for: request)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? -1)
    }

    static func getJSON(_ url: URL, headers: [String: String] = [:]) async throws -> Data {
        var request = URLRequest(url: url, timeoutInterval: 20)
        headers.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw ProviderError.badResponse("HTTP \(code) from \(url.host ?? "?")")
        }
        return data
    }
}
