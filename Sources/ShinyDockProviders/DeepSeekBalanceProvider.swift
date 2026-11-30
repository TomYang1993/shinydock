import Foundation
import ShinyDockCore

/// Official API: GET https://api.deepseek.com/user/balance (Bearer API key).
/// The key is stored in the Keychain under `keychainAccount`, never in config.json.
public struct DeepSeekBalanceProvider: Provider {
    public let id: String
    public let displayName = "DeepSeek balance"
    public let target: TileTarget
    public let refreshInterval: TimeInterval
    public let requiredPermissions: Set<Permission> = [.network, .keychain]
    let keychainAccount: String
    /// Warn when the balance falls below this amount.
    let lowBalance: Double

    public init(id: String, target: TileTarget, refreshInterval: TimeInterval = 900,
                keychainAccount: String = "deepseek", lowBalance: Double = 5) {
        self.id = id
        self.target = target
        self.refreshInterval = refreshInterval
        self.keychainAccount = keychainAccount
        self.lowBalance = lowBalance
    }

    struct Response: Decodable {
        struct Info: Decodable {
            let currency: String
            let total_balance: String
        }
        let is_available: Bool
        let balance_infos: [Info]
    }

    public static func parse(_ data: Data) throws -> [(currency: String, amount: Double)] {
        let response = try JSONDecoder().decode(Response.self, from: data)
        return response.balance_infos.map { ($0.currency, Double($0.total_balance) ?? 0) }
    }

    public func fetch() async throws -> Snapshot {
        guard let key = KeychainStore.get(account: keychainAccount) else {
            throw ProviderError.missingSecret(account: keychainAccount)
        }
        let data = try await HTTP.getJSON(URL(string: "https://api.deepseek.com/user/balance")!,
                                          headers: ["Authorization": "Bearer \(key)", "Accept": "application/json"])
        var metrics: [Metric] = []
        for balance in try Self.parse(data) {
            metrics.append(.quantity(label: "Balance", value: balance.amount, unit: balance.currency))
            if balance.amount < lowBalance {
                metrics.append(.status(.warning, message: "Low balance"))
            }
        }
        return Snapshot(providerID: id, target: target, metrics: metrics, reliability: .official)
    }
}
