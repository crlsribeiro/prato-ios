import Foundation
import SwiftData
import Testing
@testable import Prato

/// The in-memory fallback of the store is reported, so the day list can warn the user.
@MainActor
@Suite("Persistence controller")
struct PersistenceControllerTests {
    @Test("A store that opens on disk is not temporary")
    func opensOnDisk() {
        let store = PersistenceController.makeAppStore {
            try PersistenceController.makeContainer(inMemory: true)
        }

        #expect(!store.isTemporary)
    }

    @Test("A store that fails on disk falls back to memory and says it is temporary")
    func fallsBackToMemory() {
        let store = PersistenceController.makeAppStore {
            throw CocoaError(.fileWriteNoPermission)
        }

        #expect(store.isTemporary)
    }
}
