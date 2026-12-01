import Foundation

/// Runs each provider on its own slow loop with exponential backoff on failure.
///
/// Efficiency rules (docs/DESIGN.md, "Efficiency budget"):
/// - Intervals are minutes to hours; the fastest default is 5 minutes.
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
                while !Task.isCancelled {
                    guard let self else { return }
                    if await self.isPaused {
                        try? await Task.sleep(nanoseconds: 60 * 1_000_000_000)
                        continue
                    }
                    let ok = await self.fetch(provider)
                    backoff = ok ? 0 : min(max(backoff * 2, 30), 3600)
                    var wait = max(provider.refreshInterval, backoff)
                    if ProcessInfo.processInfo.isLowPowerModeEnabled { wait *= 3 }
                    try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
                }
            }
        }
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

    /// Refresh providers bound to a target, unless they ran in the last `seconds`.
    /// Called when the user switches to an app, so its chip is fresh when they look at it.
    public func refreshNow(target: TileTarget, ifOlderThan seconds: TimeInterval) async {
        let now = Date()
        for provider in providers where provider.target == target {
            if let last = lastFetch[provider.id], now.timeIntervalSince(last) < seconds { continue }
            await fetch(provider)
        }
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
            return true
        } catch {
            await store.recordError(providerID: provider.id, message: String(describing: error))
            // "Waiting for data" is not a failure: keep the normal interval, no backoff.
            if case ProviderError.waiting = error { return true }
            return false
        }
    }
}
