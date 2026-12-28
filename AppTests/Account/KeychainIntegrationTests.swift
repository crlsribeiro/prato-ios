import Core
import Foundation
import Testing
@testable import Prato

/// Talks to the real Keychain. Local only, never in CI (the CI build is not signed: `-34018`).
///
/// How to run (simulator or iPhone, signed Dev build):
/// `xcodebuild test -scheme Prato-Dev -only-testing:PratoTests/KeychainIntegrationTests`
/// with `TEST_RUNNER_PRATO_KEYCHAIN_IT=1` in the environment. It uses its own item, not the app's.
@Suite(
    "Keychain integration (local)",
    .enabled(if: ProcessInfo.processInfo.environment["PRATO_KEYCHAIN_IT"] == "1"),
    .serialized
)
struct KeychainIntegrationTests {
    private let store = KeychainAccountStore(service: "app.prato.account.tests")

    @Test("Save, save again, read and delete")
    func fullCycle() async throws {
        try await store.delete()
        #expect(try await store.load() == nil)

        var account = StoredAccount(userID: "001.user", name: "Ana", installID: UUID())
        try await store.save(account)
        #expect(try await store.load() == account)

        account.name = "Aninha"
        try await store.save(account)
        #expect(try await store.load() == account)

        try await store.delete()
        #expect(try await store.load() == nil)
    }

    @Test("Deleting without an item succeeds")
    func deleteNothing() async throws {
        try await store.delete()
        try await store.delete()
    }
}
