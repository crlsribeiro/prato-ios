import Core
import Foundation
import Security
import Testing
@testable import Prato

/// How the account goes to the Keychain (RN4, L4). The real Keychain needs a signed build:
/// see `KeychainIntegrationTests`.
@Suite("Keychain account store")
struct KeychainAccountStoreTests {
    private let account = StoredAccount(userID: "001.user", name: "Ana", installID: UUID())

    @Test("Every query points to the single Prato item and never syncs")
    func matchQuery() {
        let query = KeychainAccountStore.matchQuery(service: "app.prato.account")

        #expect(query[kSecClass as String] as? String == kSecClassGenericPassword as String)
        #expect(query[kSecAttrService as String] as? String == "app.prato.account")
        #expect(query[kSecAttrAccount as String] as? String == "account")
        #expect(query[kSecAttrSynchronizable as String] as? Bool == false)
    }

    @Test("The item is readable only with this iPhone unlocked and never moves to another one")
    func itemAttributes() {
        let data = Data([1, 2])

        let attributes = KeychainAccountStore.itemAttributes(data: data)

        #expect(attributes[kSecValueData as String] as? Data == data)
        let accessible = attributes[kSecAttrAccessible as String] as? String
        #expect(accessible == kSecAttrAccessibleWhenUnlockedThisDeviceOnly as String)
    }

    @Test("A found item becomes the account")
    func readsFoundItem() throws {
        let data = try JSONEncoder().encode(account)

        #expect(try KeychainAccountStore.account(status: errSecSuccess, data: data) == account)
    }

    @Test("No item is not an error")
    func noItem() throws {
        #expect(try KeychainAccountStore.account(status: errSecItemNotFound, data: nil) == nil)
    }

    @Test("An item that cannot be decoded counts as no item: a new login replaces it")
    func unreadableContent() throws {
        #expect(try KeychainAccountStore.account(status: errSecSuccess, data: Data([0xFF])) == nil)
        #expect(try KeychainAccountStore.account(status: errSecSuccess, data: nil) == nil)
    }

    @Test("A Keychain that cannot be read is an error, never \"no account\"", arguments: [
        errSecInteractionNotAllowed, errSecMissingEntitlement, errSecNotAvailable
    ])
    func unreadableKeychain(status: OSStatus) {
        #expect(throws: KeychainError(status: status)) {
            try KeychainAccountStore.account(status: status, data: nil)
        }
    }

    @Test("Deleting what does not exist succeeds; any other failure is an error")
    func deleteStatus() throws {
        try KeychainAccountStore.checkDeletion(errSecSuccess)
        try KeychainAccountStore.checkDeletion(errSecItemNotFound)
        #expect(throws: KeychainError(status: errSecInteractionNotAllowed)) {
            try KeychainAccountStore.checkDeletion(errSecInteractionNotAllowed)
        }
    }
}
