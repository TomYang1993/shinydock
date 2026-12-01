import Foundation
import ShinyDockCore

/// DeepSeek Harness runs on a pay-as-you-go DeepSeek API balance, so it has no usage limit to
/// show; the useful number is money left. The app keeps its own spending meter in
/// ~/.dsh/.dshw-usage.json: {"lastBalance": 91.80, "todayUsage": 1.2, "date": "2026-12-01", …}
/// (amounts in CNY, the currency DeepSeek bills in).
///
/// UNOFFICIAL and local: no network, no login, no Keychain. SmartDock never opens the app's
/// credentials file next to it. As fresh as the app's last request.
public struct DeepSeekHarnessUsageProvider: Provider {
    public let id: String
    public let displayName = "DeepSeek Harness balance"
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = []
    let file: URL

    public static var defaultFile: URL {
        let home = ProcessInfo.processInfo.environment["DSH_HOME"].map { URL(fileURLWithPath: $0) }
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".dsh")
        return home.appendingPathComponent(".dshw-usage.json")
    }

    public init(id: String, target: TileTarget, refreshInterval: TimeInterval = 300,
                file: URL = DeepSeekHarnessUsageProvider.defaultFile) {
        self.id = id
        self.target = target
        self.refreshInterval = refreshInterval
        self.file = file
    }

    public func fetch() async throws -> Snapshot {
        guard let data = try? Data(contentsOf: file) else {
            throw ProviderError.waiting("Use DeepSeek Harness once so it saves your balance")
        }
        guard let metrics = Self.parse(data) else {
            throw ProviderError.badResponse("DeepSeek Harness's usage file changed format")
        }
        let saved = (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
        return Snapshot(providerID: id, target: target, metrics: metrics,
                        fetchedAt: saved ?? Date(), reliability: .unofficial)
    }

    /// Spending is only "today" while the file's date is today.
    static func parse(_ data: Data, now: Date = Date()) -> [Metric]? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let balance = (root["lastBalance"] as? NSNumber)?.doubleValue else { return nil }
        var metrics: [Metric] = [.text(label: "Balance", value: money(balance))]
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        let isToday = (root["date"] as? String) == formatter.string(from: now)
        let spent = isToday ? ((root["todayUsage"] as? NSNumber)?.doubleValue ?? 0) : 0
        metrics.append(.text(label: "Today", value: "\(money(spent)) today"))
        if balance < 5 { metrics.append(.status(.warning, message: "Low balance")) }
        return metrics
    }

    static func money(_ amount: Double) -> String { String(format: "¥%.2f", amount) }
}
