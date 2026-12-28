import Foundation
import Testing
@testable import Core

@Suite("StoredAccount")
struct StoredAccountTests {
    @Test("Survives encoding, with and without a name", arguments: ["Ana", nil])
    func roundTrip(name: String?) throws {
        let account = StoredAccount(userID: "001.user", name: name, installID: UUID())

        let decoded = try JSONDecoder().decode(StoredAccount.self, from: JSONEncoder().encode(account))

        #expect(decoded == account)
    }

    @Test("Counters start at zero")
    func countersStartAtZero() {
        let counters = LoginCounters()

        #expect(counters == LoginCounters(
            seen: 0, signedIn: 0, skipped: 0, canceled: 0, failed: 0, signedOut: 0, deleted: 0
        ))
    }
}
