import Foundation

/// Where a snapshot is displayed.
public enum TileTarget: Hashable, Codable, Sendable {
    /// A real app in the Dock, matched by bundle identifier (e.g. "com.apple.dt.Xcode").
    case app(bundleID: String)
    /// A tile with no app behind it (e.g. DeepSeek API balance). Shown in the panel,
    /// and optionally as its own "tile app" in the Dock (see docs/DESIGN.md).
    case virtual(id: String)
}

public enum Status: String, Codable, Sendable, Comparable {
    case ok, info, warning, critical

    private var rank: Int {
        switch self {
        case .ok: return 0
        case .info: return 1
        case .warning: return 2
        case .critical: return 3
        }
    }
    public static func < (lhs: Status, rhs: Status) -> Bool { lhs.rank < rhs.rank }
}

/// How much to trust a data source. Surfaced in the UI so fragile numbers are labeled.
public enum Reliability: String, Codable, Sendable {
    /// Documented public API (DeepSeek balance, GitHub releases, Sparkle appcast).
    case official
    /// Derived from local files / app state we can read directly (Info.plist, AX tree).
    case local
    /// Reverse-engineered or undocumented; may break without notice (Claude/Codex limits, PikPak).
    case unofficial
}

/// One piece of information about a tile. Renderers decide how to draw each kind.
public enum Metric: Hashable, Codable, Sendable {
    /// Fraction used, 0...1 (e.g. 5h usage window at 0.42). Renders as a ring/bar.
    case gauge(label: String, fraction: Double, resetsAt: Date?)
    /// A number with a unit (e.g. 23.40 CNY, 812 GB free).
    case quantity(label: String, value: Double, unit: String)
    /// Free text (e.g. current Xcode project name).
    case text(label: String, value: String)
    /// A short badge string (e.g. "3", "↑").
    case badge(String)
    /// A state flag (e.g. "Update available: 4.4").
    case status(Status, message: String)
}

extension Metric {
    /// Words for a metric label in the interface. Labels stay short internally ("5h", "Wk")
    /// because settings and providers key on them; people read "5-hour" and "Weekly".
    public static func displayName(_ label: String) -> String {
        switch label {
        case "Wk": return "Weekly"
        case "5h": return "5-hour"
        default: return label
        }
    }

    /// Usage-limit windows ("5h", "Wk", "30m"…) as opposed to other gauges like storage.
    public static func isLimitWindow(_ label: String) -> Bool {
        label == "Wk" || label.range(of: #"^\d+[mhd]$"#, options: .regularExpression) != nil
    }
}

public struct Snapshot: Hashable, Codable, Sendable {
    public var providerID: String
    public var target: TileTarget
    public var metrics: [Metric]
    public var fetchedAt: Date
    public var reliability: Reliability

    public init(providerID: String, target: TileTarget, metrics: [Metric],
                fetchedAt: Date = Date(), reliability: Reliability) {
        self.providerID = providerID
        self.target = target
        self.metrics = metrics
        self.fetchedAt = fetchedAt
        self.reliability = reliability
    }

    /// Worst status implied by the metrics; drives tint/attention in renderers.
    public var overallStatus: Status {
        metrics.reduce(Status.ok) { worst, metric in
            switch metric {
            case .status(let s, _): return max(worst, s)
            case .gauge(_, let f, _): return max(worst, f >= 0.8 ? .critical : .ok)  // like Apple's battery: red at 20% left
            default: return worst
            }
        }
    }
}

public enum ProviderError: Error, Sendable, CustomStringConvertible {
    case missingSecret(account: String)
    case missingOption(String)
    case appNotInstalled(bundleID: String)
    case permissionDenied(Permission)
    case badResponse(String)
    case commandFailed(status: Int32)
    case notImplemented(String)
    /// Not an error: the source has no data yet (e.g. waiting for Claude Code's first reply).
    case waiting(String)
    /// Not an error: the app isn't open, so its last numbers no longer mean anything.
    /// The scheduler drops the old snapshot instead of keeping it.
    case notRunning
    /// The service asked us to slow down (HTTP 429). The scheduler waits at least 15 minutes.
    case rateLimited(String)

    public var description: String {
        switch self {
        case .missingSecret(let a): "Missing API key in Keychain (\(a))"
        case .missingOption(let o): "Missing config option '\(o)'"
        case .appNotInstalled(let b): "App not installed: \(b)"
        case .permissionDenied(let p): "Permission needed: \(p)"
        case .rateLimited(let m): m
        case .badResponse(let m): "Unexpected response: \(m)"
        case .commandFailed(let s): "Command exited with status \(s)"
        case .notImplemented(let m): "Not implemented: \(m)"
        case .waiting(let m): m
        case .notRunning: "Not running"
        }
    }
}
