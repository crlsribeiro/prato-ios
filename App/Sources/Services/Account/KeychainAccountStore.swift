import Core
import Foundation
import Security

/// A Keychain answer that is neither success nor "no item".
struct KeychainError: Error, Equatable {
    let status: OSStatus
}

/// The account in a single Keychain item (L4): saving and deleting are all or nothing.
/// It stays on this iPhone, does not sync and is only readable with the iPhone unlocked.
/// An `actor` because the Keychain calls block: they run one at a time, off the main thread.
actor KeychainAccountStore: AccountStoring {
    private let service: String

    init(service: String = "app.prato.account") {
        self.service = service
    }

    func load() throws -> StoredAccount? {
        var query = Self.matchQuery(service: service)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        return try Self.account(status: status, data: result as? Data)
    }

    func save(_ account: StoredAccount) throws {
        let attributes = Self.itemAttributes(data: try JSONEncoder().encode(account))
        let query = Self.matchQuery(service: service)
        var status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            status = SecItemAdd(query.merging(attributes) { _, new in new } as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw KeychainError(status: status) }
    }

    func delete() throws {
        try Self.checkDeletion(SecItemDelete(Self.matchQuery(service: service) as CFDictionary))
    }

    // MARK: Queries and answers (tested without a Keychain)

    static func matchQuery(service: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: "account",
            kSecAttrSynchronizable as String: false
        ]
    }

    static func itemAttributes(data: Data) -> [String: Any] {
        [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
    }

    /// Content that cannot be decoded will never be readable: it counts as no item, and a new login replaces it.
    static func account(status: OSStatus, data: Data?) throws -> StoredAccount? {
        switch status {
        case errSecSuccess: data.flatMap { try? JSONDecoder().decode(StoredAccount.self, from: $0) }
        case errSecItemNotFound: nil
        default: throw KeychainError(status: status)
        }
    }

    static func checkDeletion(_ status: OSStatus) throws {
        guard status == errSecSuccess || status == errSecItemNotFound else { throw KeychainError(status: status) }
    }
}
