import Foundation
import Security
import OSLog

struct StoredSession: Codable, Equatable, Sendable {
    let token: String
    let user: APIUser
}

@MainActor
protocol TokenStorageProtocol {
    func load() throws -> StoredSession?
    func save(_ session: StoredSession) throws
    func delete() throws
}

enum TokenStorageError: Error, Equatable {
    case keychain(OSStatus), invalidData
}

struct KeychainTokenStorage: TokenStorageProtocol {
    let account: String
    var service = "ru.niktsvtks.PlantHelper.session"

    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
         kSecAttrAccount as String: account]
    }

    func load() throws -> StoredSession? {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        try check(status)
        guard let data = item as? Data else { throw TokenStorageError.invalidData }
        do {
            return try JSONDecoder().decode(StoredSession.self, from: data)
        } catch {
            AppLog.authentication.error("Invalid stored session")
            throw TokenStorageError.invalidData
        }
    }

    func save(_ session: StoredSession) throws {
        let data = try JSONEncoder().encode(session)
        let attributes: [String: Any] = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var item = query
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            let added = SecItemAdd(item as CFDictionary, nil)
            try check(added == errSecDuplicateItem ? SecItemUpdate(query as CFDictionary, attributes as CFDictionary) : added)
        } else {
            try check(status)
        }
    }

    func delete() throws {
        let status = SecItemDelete(query as CFDictionary)
        if status != errSecItemNotFound { try check(status) }
    }

    private func check(_ status: OSStatus) throws {
        guard status == errSecSuccess else {
            AppLog.authentication.error("Keychain status \(status, privacy: .public)")
            throw TokenStorageError.keychain(status)
        }
    }
}

@MainActor
struct SessionPersistence {
    static let legacyToken = "auth_token"
    static let legacyUser = "current_user"
    static let legacyCache = "SavedPlants"

    let storage: any TokenStorageProtocol
    let defaults: UserDefaults
    let namespace: String
    let migrateLegacy: Bool

    private var revoked: String { "PendingLogout.\(namespace)" }
    private var legacyOwner: String { "LegacyCacheOwner.\(namespace)" }

    func restore() throws -> StoredSession? {
        if defaults.bool(forKey: revoked) {
            try clear()
            return nil
        }
        let stored = try storage.load()
        guard migrateLegacy, let token = defaults.string(forKey: Self.legacyToken), !token.isEmpty,
              let data = defaults.data(forKey: Self.legacyUser) else { return stored }
        if let stored, stored.token != token { return stored }
        let user: APIUser
        do {
            user = try JSONDecoder().decode(APIUser.self, from: data)
        } catch {
            AppLog.authentication.error("Invalid legacy profile")
            throw TokenStorageError.invalidData
        }
        guard !user.id.isEmpty else { throw TokenStorageError.invalidData }
        let migrated = StoredSession(token: token, user: user)
        if stored == nil { try storage.save(migrated) }
        defaults.set(user.id, forKey: legacyOwner)
        clearLegacyCredentials()
        AppLog.authentication.info("Migrated session to Keychain")
        return stored ?? migrated
    }

    func save(_ session: StoredSession) throws {
        try storage.save(session)
        defaults.removeObject(forKey: revoked)
        // If a fresh login was required, retain legacy data only for its original account.
        if migrateLegacy, let data = defaults.data(forKey: Self.legacyUser) {
            do {
                let profile = try JSONDecoder().decode(APIUser.self, from: data)
                if profile.id == session.user.id { defaults.set(profile.id, forKey: legacyOwner) }
            } catch {
                AppLog.authentication.error("Invalid legacy profile during login")
            }
        }
        clearLegacyCredentials()
    }

    func clear() throws {
        defaults.set(true, forKey: revoked)
        clearLegacyCredentials()
        defaults.removeObject(forKey: Self.legacyCache)
        defaults.removeObject(forKey: legacyOwner)
        try storage.delete()
        defaults.removeObject(forKey: revoked)
    }

    func legacyPlants(userID: String) -> [Plant] {
        guard defaults.string(forKey: legacyOwner) == userID, let data = defaults.data(forKey: Self.legacyCache)
        else { return [] }
        do {
            return try JSONDecoder().decode([Plant].self, from: data)
        } catch {
            AppLog.persistence.error("Invalid legacy plant cache")
            return []
        }
    }

    func finishMigration(userID: String) {
        guard defaults.string(forKey: legacyOwner) == userID else { return }
        defaults.removeObject(forKey: Self.legacyCache)
        defaults.removeObject(forKey: legacyOwner)
    }

    private func clearLegacyCredentials() {
        defaults.removeObject(forKey: Self.legacyToken)
        defaults.removeObject(forKey: Self.legacyUser)
    }
}
