import Foundation
import Security

/// Generic-password Keychain access. Our own secrets use `service`; reading another
/// app's item (e.g. Claude Code's OAuth token) triggers a user-visible Keychain prompt.
public enum KeychainStore {
    public static let service = "app.smartdock.secrets"

    public static func set(_ value: String, account: String, service: String = service) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
        var add = query
        add[kSecValueData as String] = Data(value.utf8)
        let status = SecItemAdd(add as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }

    public static func get(account: String?, service: String = service) -> String? {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        if let account { query[kSecAttrAccount as String] = account }
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else {
            // Saved before the rename to SmartDock: move it to the new service once.
            if service == Self.service, let account,
               let old = get(account: account, service: legacyService) {
                try? set(old, account: account)
                delete(account: account, service: legacyService)
                return old
            }
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    /// The service name used while the app was called ShinyDock.
    static let legacyService = "app.shinydock.secrets"

    public static func delete(account: String, service: String = service) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}
