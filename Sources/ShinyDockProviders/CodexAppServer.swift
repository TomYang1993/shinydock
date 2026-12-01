import Foundation
import ShinyDockCore

/// Talks to `codex app-server` (newline-delimited JSON-RPC over stdio) just long enough to
/// ask for the account's rate limits, then quits it. Read-only: no thread is ever started.
/// If Codex isn't installed or the call fails, it isn't tried again for an hour.
enum CodexAppServer {
    private static let lock = NSLock()
    private static var skipUntil = Date.distantPast

    static func readRateLimits(timeout: TimeInterval = 10) async -> [Metric]? {
        if shouldSkip() { return nil }
        let result = await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(returning: run(timeout: timeout))
            }
        }
        if result == nil { skipForAnHour() }
        return result
    }

    private static func shouldSkip() -> Bool {
        lock.lock(); defer { lock.unlock() }
        return Date() < skipUntil
    }

    private static func skipForAnHour() {
        lock.lock(); defer { lock.unlock() }
        skipUntil = Date().addingTimeInterval(3600)
    }

    /// Blocking; runs on a background queue.
    private static func run(timeout: TimeInterval) -> [Metric]? {
        let process = Process()
        // A login shell finds codex (and node, for npm installs) on the user's PATH.
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-lc", "exec codex app-server"]
        let input = Pipe(), output = Pipe()
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return nil }
        let killer = DispatchWorkItem { if process.isRunning { process.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: killer)
        defer {
            killer.cancel()
            try? input.fileHandleForWriting.close()
            if process.isRunning { process.terminate() }
        }

        func send(_ message: [String: Any]) {
            guard var data = try? JSONSerialization.data(withJSONObject: message) else { return }
            data.append(0x0A)
            try? input.fileHandleForWriting.write(contentsOf: data)
        }

        var buffer = Data()
        /// Reads lines until the response with `id` arrives (or the process ends / times out).
        func response(id: Int) -> [String: Any]? {
            while true {
                while let newline = buffer.firstIndex(of: 0x0A) {
                    let line = buffer[buffer.startIndex..<newline]
                    buffer.removeSubrange(buffer.startIndex...newline)
                    guard let object = try? JSONSerialization.jsonObject(with: line) as? [String: Any],
                          (object["id"] as? NSNumber)?.intValue == id else { continue }
                    return object
                }
                let chunk = output.fileHandleForReading.availableData
                if chunk.isEmpty { return nil }  // closed: exited or killed by the timeout
                buffer.append(chunk)
            }
        }

        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1"
        send(["id": 0, "method": "initialize",
              "params": ["clientInfo": ["name": "shinydock", "title": "ShinyDock", "version": version]]])
        guard let initialized = response(id: 0), initialized["error"] == nil else { return nil }
        send(["method": "initialized"])
        send(["id": 1, "method": "account/rateLimits/read"])
        guard let reply = response(id: 1), let result = reply["result"],
              let data = try? JSONSerialization.data(withJSONObject: result) else { return nil }
        let metrics = CodexUsageProvider.parseUsageResponse(data)
        return metrics.isEmpty ? nil : metrics
    }
}
