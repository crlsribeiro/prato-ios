import Foundation
import Security

/// The App Attest key of this iPhone. The key itself never leaves the Secure Enclave: this is only its name.
struct DeviceKey: Codable, Equatable, Sendable {
    let id: String
    /// `false` between creating the key and the server accepting it.
    var isRegistered: Bool
}

protocol DeviceKeyStoring: Sendable {
    func load() async throws -> DeviceKey?
    func save(_ key: DeviceKey) async throws
    func delete() async throws
}

/// In the Keychain, only on this iPhone, in an item apart from the account: signing out or deleting the account
/// does not touch it.
actor KeychainDeviceKeyStore: DeviceKeyStoring {
    static let defaultService = "app.prato.device"
    private let query: [String: Any]

    init(service: String = defaultService) {
        query = KeychainAccountStore.matchQuery(service: service)
    }

    func load() throws -> DeviceKey? {
        let reading: [String: Any] = [kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query.merging(reading) { $1 } as CFDictionary, &result)
        return try Self.key(status: status, data: result as? Data)
    }

    /// Replaces the item: there is only one key at a time.
    func save(_ key: DeviceKey) throws {
        let attributes = KeychainAccountStore.itemAttributes(data: try JSONEncoder().encode(key))
        try delete()
        let status = SecItemAdd(query.merging(attributes) { $1 } as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError(status: status) }
    }

    func delete() throws {
        try KeychainAccountStore.checkDeletion(SecItemDelete(query as CFDictionary))
    }

    static func key(status: OSStatus, data: Data?) throws -> DeviceKey? {
        switch status {
        case errSecSuccess: data.flatMap { try? JSONDecoder().decode(DeviceKey.self, from: $0) }
        case errSecItemNotFound: nil
        default: throw KeychainError(status: status)
        }
    }
}
