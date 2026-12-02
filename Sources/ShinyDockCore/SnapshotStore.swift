import Combine
import Foundation

/// Latest snapshot (or error) per provider. Renderers observe this.
@MainActor
public final class SnapshotStore: ObservableObject {
    @Published public private(set) var snapshots: [String: Snapshot] = [:]
    @Published public private(set) var errors: [String: String] = [:]

    /// Where the last good snapshots are kept between launches, so a restart (or a source
    /// that is briefly unavailable, like a rate-limited API) still shows the last numbers.
    private let fileURL: URL?

    public init(persistTo fileURL: URL? = nil) {
        self.fileURL = fileURL
        if let fileURL, let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode([String: Snapshot].self, from: data) {
            snapshots = saved
        }
    }

    public func record(_ snapshot: Snapshot) {
        snapshots[snapshot.providerID] = snapshot
        errors[snapshot.providerID] = nil
        save()
    }

    private func save() {
        guard let fileURL, let data = try? JSONEncoder().encode(snapshots) else { return }
        try? FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: fileURL, options: .atomic)
    }

    /// Keeps the last good snapshot so a flaky source shows stale data rather than nothing.
    public func recordError(providerID: String, message: String) {
        errors[providerID] = message
    }

    /// Forgets one provider's data, e.g. CPU & memory of an app that has quit.
    public func clear(providerID: String) {
        guard snapshots[providerID] != nil || errors[providerID] != nil else { return }
        snapshots[providerID] = nil
        errors[providerID] = nil
        save()
    }

    /// Drops data for providers that were removed or turned off.
    public func retain(providerIDs: Set<String>) {
        snapshots = snapshots.filter { providerIDs.contains($0.key) }
        errors = errors.filter { providerIDs.contains($0.key) }
        save()
    }

    public func snapshots(for target: TileTarget) -> [Snapshot] {
        snapshots.values.filter { $0.target == target }.sorted { $0.providerID < $1.providerID }
    }
}
