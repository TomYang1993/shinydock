import Foundation

/// Runs each provider on its own loop with exponential backoff on failure.
public actor RefreshScheduler {
    private let providers: [any Provider]
    private let store: SnapshotStore
    private var tasks: [String: Task<Void, Never>] = [:]

    public init(providers: [any Provider], store: SnapshotStore) {
        self.providers = providers
        self.store = store
    }

    public func start() {
        for provider in providers where tasks[provider.id] == nil {
            let store = self.store
            tasks[provider.id] = Task {
                var backoff: TimeInterval = 0
                while !Task.isCancelled {
                    do {
                        let snapshot = try await provider.fetch()
                        await store.record(snapshot)
                        backoff = 0
                    } catch {
                        await store.recordError(providerID: provider.id, message: String(describing: error))
                        backoff = min(max(backoff * 2, 30), 3600)
                    }
                    let wait = max(provider.refreshInterval, backoff)
                    try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
                }
            }
        }
    }

    /// Force an immediate refresh of one provider (e.g. user clicked "Refresh").
    public func refreshNow(id: String) async {
        guard let provider = providers.first(where: { $0.id == id }) else { return }
        do {
            let snapshot = try await provider.fetch()
            await store.record(snapshot)
        } catch {
            await store.recordError(providerID: id, message: String(describing: error))
        }
    }

    public func stop() {
        tasks.values.forEach { $0.cancel() }
        tasks.removeAll()
    }
}
