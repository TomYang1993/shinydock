import Foundation
import ShinyDockCore

/// Fake data so the overlay can be tested with no API keys. Bound to Finder by default
/// (always in the Dock). The 5h gauge creeps up each refresh so you can watch the chip
/// change color at 75% and 90%. Turn it off in config.json once real providers work.
public struct DemoProvider: Provider {
    public let id: String
    public let displayName = "Demo"
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = []

    public init(id: String, target: TileTarget, refreshInterval: TimeInterval = 20) {
        self.id = id
        self.target = target
        self.refreshInterval = refreshInterval
    }

    public func fetch() async throws -> Snapshot {
        let step = Int(Date().timeIntervalSince1970 / refreshInterval) % 20
        let fiveHour = 0.40 + Double(step) * 0.03  // 40% ... 97%
        return Snapshot(providerID: id, target: target, metrics: [
            .gauge(label: "5h", fraction: fiveHour, resetsAt: Date().addingTimeInterval(2 * 3600)),
            .gauge(label: "Wk", fraction: 0.18, resetsAt: nil),
        ], reliability: .local)
    }
}
