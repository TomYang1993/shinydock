import CoreGraphics
import Foundation

/// Runs each provider on its own slow loop with exponential backoff on failure.
///
/// Efficiency rules (docs/DESIGN.md, "Efficiency budget"):
/// - Intervals are minutes to hours; the fastest default is 5 minutes.
/// - Providers run at their interval only while you're active (input in the last 15 minutes);
///   when you're away they slow to hourly, and catch up within a minute of your return.
/// - Paused while the screens sleep; intervals triple in Low Power Mode.
/// - Event-driven refreshes (switching to an app) replace fast polling.
public actor RefreshScheduler {
    private let providers: [any Provider]
    private let store: SnapshotStore
    private var tasks: [String: Task<Void, Never>] = [:]
    private var lastFetch: [String: Date] = [:]
    private var paused = false

    public init(providers: [any Provider], store: SnapshotStore) {
        self.providers = providers
        self.store = store
    }

    public func start() {
        for provider in providers where tasks[provider.id] == nil {
            tasks[provider.id] = Task { [weak self] in
                var backoff: TimeInterval = 0
                var last = Date.distantPast
                while !Task.isCancelled {
                    guard let self else { return }
                    let elapsed = Date().timeIntervalSince(last)
                    var due = max(provider.refreshInterval, backoff)
                    if Self.userIsIdle { due = max(due, 3600) }
                    if ProcessInfo.processInfo.isLowPowerModeEnabled { due *= 3 }
                    let paused = await self.isPaused
                    let held = await self.isHeld(provider.id)
                    if !paused, !held, elapsed >= due {
                        last = Date()
                        let ok = await self.fetch(provider)
                        backoff = ok ? 0 : min(max(backoff * 2, 30), 3600)
                    }
                    // One cheap wake a minute re-checks activity; no work happens unless due.
                    try? await Task.sleep(nanoseconds: 60 * 1_000_000_000)
                }
            }
        }
    }

    /// No keyboard, mouse or trackpad input for 15 minutes.
    static var userIsIdle: Bool {
        let anyEvent = CGEventType(rawValue: ~0)!
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyEvent) > 15 * 60
    }

    public var isPaused: Bool { paused }

    public func setPaused(_ value: Bool) {
        paused = value
    }

    /// Refresh one provider now (e.g. a menu click).
    public func refreshNow(id: String) async {
        guard let provider = providers.first(where: { $0.id == id }) else { return }
        await fetch(provider)
    }

    public func refreshAll() async {
        for provider in providers { await fetch(provider) }
    }

    /// Refresh providers bound to a target, unless they ran recently: within `seconds`, or
    /// within the provider's own `hoverRefreshAge` if that is longer (network sources), or
    /// while a failure backoff or a rate limit is in force.
    /// Called when the user points at or switches to an app, so its chip is fresh.
    public func refreshNow(target: TileTarget, ifOlderThan seconds: TimeInterval) async {
        let now = Date()
        for provider in providers where provider.target == target {
            let minimumAge = max(seconds, provider.hoverRefreshAge)
            if let last = lastFetch[provider.id], now.timeIntervalSince(last) < minimumAge { continue }
            if isHeld(provider.id) { continue }
            await fetch(provider)
        }
    }

    /// No request before this time, shared by the timer loop and hover refreshes.
    private var notBefore: [String: Date] = [:]
    private var failures: [String: Int] = [:]

    func isHeld(_ id: String) -> Bool {
        notBefore[id].map { Date() < $0 } ?? false
    }

    public func stop() {
        tasks.values.forEach { $0.cancel() }
        tasks.removeAll()
    }

    @discardableResult
    private func fetch(_ provider: any Provider) async -> Bool {
        lastFetch[provider.id] = Date()
        do {
            let snapshot = try await provider.fetch()
            await store.record(snapshot)
            failures[provider.id] = nil
            notBefore[provider.id] = nil
            return true
        } catch ProviderError.notRunning {
            // Drop the old numbers; Settings still says "Not running".
            await store.clear(providerID: provider.id)
            await store.recordError(providerID: provider.id, message: ProviderError.notRunning.description)
            return true
        } catch {
            await store.recordError(providerID: provider.id, message: String(describing: error))
            // "Waiting for data" is not a failure: keep the normal interval, no backoff.
            if case ProviderError.waiting = error { return true }
            let count = (failures[provider.id] ?? 0) + 1
            failures[provider.id] = count
            var wait = min(30 * pow(2, Double(count - 1)), 3600)
            if case ProviderError.rateLimited = error { wait = max(wait, 15 * 60) }
            notBefore[provider.id] = Date().addingTimeInterval(wait)
            return false
        }
    }
}
