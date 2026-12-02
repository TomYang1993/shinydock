import AppKit
import Darwin
import ShinyDockCore

/// CPU and memory of one app, including its helper processes (anything running from inside
/// its .app bundle). CPU time from proc_pid_rusage over a short window, memory as the physical
/// footprint, both summed over the whole process family (Chrome's renderers, GPU process…).
/// Same-user processes only; no permission needed. Sampled on demand (hovering the icon), not
/// polled in the background.
///
/// CPU is a share of the whole Mac (all cores), 0–100%, like the "CPU Load" graph, so a busy
/// multi-process app reads as a believable number that fits the ring instead of Activity
/// Monitor's per-core figure (which can run to several hundred percent).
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
              Self.isOpenInDock(bundleID: bundleID) else {
            throw ProviderError.notRunning
        }
        let first = Self.sample(bundlePath: bundlePath)
        let start = DispatchTime.now().uptimeNanoseconds
        try await Task.sleep(nanoseconds: 500_000_000)
        let second = Self.sample(bundlePath: bundlePath)
        let wall = Double(DispatchTime.now().uptimeNanoseconds - start)
        let cpu = Self.cpuPercent(first: first, second: second, wallNanoseconds: wall,
                                  cores: ProcessInfo.processInfo.activeProcessorCount)
        return Snapshot(providerID: id, target: target,
                        metrics: Self.metrics(cpuPercent: cpu, footprintBytes: second.footprint),
                        reliability: .local)
    }

    /// True when the app is open the way the Dock shows it (with the running dot). An app
    /// that closed its window but stays in the menu bar (PikPak, many cloud drives) switches to
    /// an "accessory" app: no dot, so no CPU & memory chip either, to match what the Dock says.
    public static func isOpenInDock(bundleID: String) -> Bool {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).contains {
            $0.activationPolicy == .regular && !$0.isTerminated
        }
    }

    /// Share of the whole Mac's CPU used between two samples, 0–100.
    ///
    /// Counted per process, and only for processes alive in both samples: apps like Chrome
    /// start and end helper processes all the time, and one that exits between samples takes
    /// its CPU time with it. Subtracting family totals then went negative and wrapped around
    /// to absurd numbers (trillions of percent).
    static func cpuPercent(first: Sample, second: Sample, wallNanoseconds: Double, cores: Int) -> Double {
        guard wallNanoseconds > 0 else { return 0 }
        var busy: UInt64 = 0
        for (pid, after) in second.cpuByPID {
            guard let before = first.cpuByPID[pid], after >= before else { continue }
            busy += after - before
        }
        let percent = Double(busy) / (wallNanoseconds * Double(max(cores, 1))) * 100
        return percent.isFinite ? min(max(percent, 0), 100) : 0
    }

    /// CPU in % of the whole Mac (0–100), memory as the family's total footprint.
    static func metrics(cpuPercent: Double, footprintBytes: UInt64) -> [Metric] {
        let gb = Double(footprintBytes) / 1_073_741_824
        let memory: Metric = gb >= 1
            ? .quantity(label: "Memory", value: (gb * 10).rounded() / 10, unit: "GB")
            : .quantity(label: "Memory", value: (gb * 1024).rounded(), unit: "MB")
        return [.quantity(label: "CPU", value: cpuPercent.rounded(), unit: "%"), memory]
    }

    struct Sample {
        /// Total CPU time so far (user + system) of each process in the family.
        var cpuByPID: [pid_t: UInt64] = [:]
        var footprint: UInt64 = 0
    }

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
            let ticks = Double(info.ri_user_time) + Double(info.ri_system_time)
            let nanoseconds = ticks * Double(timebase.numer) / Double(max(timebase.denom, 1))
            result.cpuByPID[pid] = UInt64(min(nanoseconds, Double(UInt64.max / 2)))
            result.footprint &+= info.ri_phys_footprint
        }
        return result
    }
}
