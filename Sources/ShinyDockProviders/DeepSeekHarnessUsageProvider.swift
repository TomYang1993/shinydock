import Foundation
import ShinyDockCore

/// DeepSeek on its Dock icon (the DeepSeek Harness app). DeepSeek is a pay-as-you-go API
/// balance, so there is no usage limit: the icon shows the balance against a budget, or
/// today's spend against a daily limit (see `DeepSeekDisplay`).
///
/// Two sources, best first:
/// 1. With a DeepSeek API key saved in Settings (Keychain): DeepSeek's OFFICIAL balance API.
///    Today's spend is worked out from the balance dropping (`SpendMeter`), or taken from
///    DeepSeek Harness's own meter when that has today's number.
/// 2. Without a key: the spending meter DeepSeek Harness keeps in
///    ~/.dsh/.dshw-usage.json: {"lastBalance": 91.80, "todayUsage": 1.2, "date": "2026-12-01", …}
///    (amounts in CNY, the currency DeepSeek bills in). UNOFFICIAL and local: no network, no
///    login. SmartDock never opens the app's credentials file next to it.
public struct DeepSeekHarnessUsageProvider: Provider {
    public let id: String
    public let displayName = "DeepSeek balance"
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = [.network, .keychain]
    let file: URL
    let keychainAccount: String
    let settings: DeepSeekDisplay.Settings

    public static var defaultFile: URL {
        let home = ProcessInfo.processInfo.environment["DSH_HOME"].map { URL(fileURLWithPath: $0) }
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".dsh")
        return home.appendingPathComponent(".dshw-usage.json")
    }

    /// Where Settings saves the API key (shared with the menu-only DeepSeek balance).
    public static let defaultKeychainAccount = "deepseek"

    public init(id: String, target: TileTarget, refreshInterval: TimeInterval = 300,
                file: URL = DeepSeekHarnessUsageProvider.defaultFile,
                keychainAccount: String = DeepSeekHarnessUsageProvider.defaultKeychainAccount,
                settings: DeepSeekDisplay.Settings = .init()) {
        self.id = id
        self.target = target
        self.refreshInterval = refreshInterval
        self.file = file
        self.keychainAccount = keychainAccount
        self.settings = settings
    }

    public func fetch() async throws -> Snapshot {
        let now = Date()
        let harness = (try? Data(contentsOf: file)).flatMap { Self.reading($0, now: now) }

        if let key = KeychainStore.get(account: keychainAccount), !key.isEmpty {
            let balance = try await DeepSeekBalanceProvider.fetchBalance(key: key)
            let meter = SpendMeter.next(SpendMeter.load(), balance: balance, day: DeepSeekDisplay.day(now))
            meter.save()
            // Harness counts every request today, including ones before SmartDock looked.
            let spent = max(meter.spent, harness?.spent ?? 0)
            return Snapshot(providerID: id, target: target,
                            metrics: DeepSeekDisplay.metrics(balance: balance, spent: spent, settings: settings),
                            reliability: .official)
        }

        guard let data = try? Data(contentsOf: file) else {
            throw ProviderError.waiting("Add your DeepSeek API key, or use DeepSeek Harness once so it saves your balance")
        }
        guard let reading = Self.reading(data, now: now) else {
            throw ProviderError.badResponse("DeepSeek Harness's usage file changed format")
        }
        let saved = (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
        return Snapshot(providerID: id, target: target,
                        metrics: DeepSeekDisplay.metrics(balance: reading.balance, spent: reading.spent, settings: settings),
                        fetchedAt: saved ?? now, reliability: .unofficial)
    }

    /// Balance and today's spend from Harness's meter. Spending is only "today" while the
    /// file's date is today.
    static func reading(_ data: Data, now: Date = Date()) -> (balance: Double, spent: Double)? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let balance = (root["lastBalance"] as? NSNumber)?.doubleValue else { return nil }
        let isToday = (root["date"] as? String) == DeepSeekDisplay.day(now)
        let spent = isToday ? ((root["todayUsage"] as? NSNumber)?.doubleValue ?? 0) : 0
        return (balance, spent)
    }
}
