import Combine
import Foundation

/// Latest snapshot (or error) per provider. Renderers observe this.
@MainActor
public final class SnapshotStore: ObservableObject {
    @Published public private(set) var snapshots: [String: Snapshot] = [:]
    @Published public private(set) var errors: [String: String] = [:]

    public init() {}

    public func record(_ snapshot: Snapshot) {
        snapshots[snapshot.providerID] = snapshot
        errors[snapshot.providerID] = nil
    }

    /// Keeps the last good snapshot so a flaky source shows stale data rather than nothing.
    public func recordError(providerID: String, message: String) {
        errors[providerID] = message
    }

    public func snapshots(for target: TileTarget) -> [Snapshot] {
        snapshots.values.filter { $0.target == target }.sorted { $0.providerID < $1.providerID }
    }
}
