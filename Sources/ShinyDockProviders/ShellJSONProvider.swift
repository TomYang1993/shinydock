import Foundation
import ShinyDockCore

/// The escape hatch that makes ShinyDock generic: run any script that prints
///
///     {"metrics": [{"type": "gauge", "label": "CPU", "fraction": 0.3},
///                  {"type": "text", "label": "Branch", "value": "main"},
///                  {"type": "quantity", "label": "Free", "value": 12, "unit": "GB"},
///                  {"type": "status", "level": "warning", "message": "Disk low"},
///                  {"type": "badge", "value": "3"}]}
///
/// and bind the result to any app or virtual tile. No Swift needed for new data sources.
public struct ShellJSONProvider: Provider {
    public let id: String
    public let displayName: String
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = [.shell]
    let command: String

    public init(id: String, target: TileTarget, command: String, refreshInterval: TimeInterval = 300) {
        self.id = id
        self.displayName = id
        self.target = target
        self.command = command
        self.refreshInterval = refreshInterval
    }

    struct Output: Decodable {
        struct Item: Decodable {
            let type: String
            let label: String?
            let value: AnyScalar?
            let fraction: Double?
            let unit: String?
            let level: String?
            let message: String?
        }
        let metrics: [Item]
    }

    /// Accepts either a number or a string for `value`.
    enum AnyScalar: Decodable {
        case number(Double), string(String)
        init(from decoder: Decoder) throws {
            let c = try decoder.singleValueContainer()
            if let d = try? c.decode(Double.self) { self = .number(d) } else { self = .string(try c.decode(String.self)) }
        }
        var string: String { switch self { case .number(let d): String(d); case .string(let s): s } }
        var number: Double? { switch self { case .number(let d): d; case .string(let s): Double(s) } }
    }

    public static func parse(_ data: Data) throws -> [Metric] {
        try JSONDecoder().decode(Output.self, from: data).metrics.compactMap { item -> Metric? in
            let label = item.label ?? ""
            switch item.type {
            case "gauge": return item.fraction.map { .gauge(label: label, fraction: $0, resetsAt: nil) }
            case "text": return item.value.map { .text(label: label, value: $0.string) }
            case "quantity": return item.value?.number.map { .quantity(label: label, value: $0, unit: item.unit ?? "") }
            case "badge": return item.value.map { .badge($0.string) }
            case "status": return .status(Status(rawValue: item.level ?? "info") ?? .info, message: item.message ?? "")
            default: return nil
            }
        }
    }

    public func fetch() async throws -> Snapshot {
        let data = try await Shell.run(command)
        return Snapshot(providerID: id, target: target, metrics: try Self.parse(data), reliability: .local)
    }
}
