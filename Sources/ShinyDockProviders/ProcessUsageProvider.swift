import AppKit
import Darwin
import ShinyDockCore

/// CPU and memory of one app, including its helper processes (anything running from inside
/// its .app bundle). The same numbers Activity Monitor shows: CPU time from proc_pid_rusage
/// over a short window, memory as the physical footprint. Same-user processes only; no
/// permission needed. Sampled on demand (hovering the icon), not polled in the background.
public struct ProcessUsageProvider: Provider {
    public let id: String
    public let displayName = "CPU & memory"
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    /// Local and cheap: fresh numbers every time you point at the icon.
    public var hoverRefreshAge: TimeInterval { 5 }
    public let requiredPermissions: Set<Permission> = []
    let bundleID: String

    public init(id: String, bundleID: String, refreshInterval: TimeInterval = 900) {
        self.id = id
        self.bundleID = bundleID
        self.target = .app(bundleID: bundleID)
        self.refreshInterval = refreshInterval
    }

    public func fetch() async throws -> Snapshot {
        guard let bundlePath = InstalledApp.url(bundleID: bundleID)?.path,
              NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty == false else {
            throw ProviderError.waiting("Not running")
        }
        let first = Self.sample(bundlePath: bundlePath)
        let start = DispatchTime.now().uptimeNanoseconds
        try await Task.sleep(nanoseconds: 500_000_000)
        let second = Self.sample(bundlePath: bundlePath)
        let wall = Double(DispatchTime.now().uptimeNanoseconds - start)
        let cpu = wall > 0 ? Double(second.cpuNanoseconds &- first.cpuNanoseconds) / wall * 100 : 0
        return Snapshot(providerID: id, target: target,
                        metrics: Self.metrics(cpuPercent: max(0, cpu), footprintBytes: second.footprint),
                        reliability: .local)
    }

    /// CPU is in % of one core (can pass 100 on multi-core work, like Activity Monitor).
    static func metrics(cpuPercent: Double, footprintBytes: UInt64) -> [Metric] {
        let gb = Double(footprintBytes) / 1_073_741_824
        let memory: Metric = gb >= 1
            ? .quantity(label: "Memory", value: (gb * 10).rounded() / 10, unit: "GB")
            : .quantity(label: "Memory", value: (gb * 1024).rounded(), unit: "MB")
        return [.quantity(label: "CPU", value: cpuPercent.rounded(), unit: "%"), memory]
    }

    struct Sample { var cpuNanoseconds: UInt64 = 0; var footprint: UInt64 = 0 }

    static func sample(bundlePath: String) -> Sample {
        let prefix = bundlePath.hasSuffix("/") ? bundlePath : bundlePath + "/"
        let capacity = Int(proc_listallpids(nil, 0)) + 64
        var pids = [pid_t](repeating: 0, count: max(capacity, 64))
        let count = Int(proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size)))
        var timebase = mach_timebase_info_data_t()
        mach_timebase_info(&timebase)
        var result = Sample()
        var path = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
        for pid in pids.prefix(max(0, count)) where pid > 0 {
            guard proc_pidpath(pid, &path, UInt32(path.count)) > 0,
                  String(cString: path).hasPrefix(prefix) else { continue }
            var info = rusage_info_v2()
            let status = withUnsafeMutablePointer(to: &info) { pointer in
                pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                    proc_pid_rusage(pid, RUSAGE_INFO_V2, $0)
                }
            }
            guard status == 0 else { continue }
            // ri_*_time are Mach absolute time units (ticks on Apple silicon).
            let ticks = info.ri_user_time &+ info.ri_system_time
            result.cpuNanoseconds &+= ticks &* UInt64(timebase.numer) / UInt64(max(timebase.denom, 1))
            result.footprint &+= info.ri_phys_footprint
        }
        return result
    }
}
