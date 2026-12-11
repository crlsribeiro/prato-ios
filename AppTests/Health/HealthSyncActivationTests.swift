import Core
import Foundation
import SwiftUI
import Testing
@testable import Prato

/// What happens when the app becomes active (RN11, RN14), at the coordinator level (2a-10).
@MainActor
@Suite("Health sync coordinator · App becomes active")
struct HealthSyncActivationTests {
    private let day: TimeInterval = 24 * 60 * 60

    @Test("App fechado durante o Desfazer: written once on the next launch, with no toast", .tags(.acceptance))
    func closedDuringUndo() async throws {
        // Dado
        let rig = HealthTestRig()
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: rig.makeCoordinator())

        // Quando
        let relaunched = rig.makeCoordinator()
        rig.clock.advance(by: 3_600)
        await relaunched.appBecameActive()
        await relaunched.appBecameActive()

        // Então
        #expect(rig.store.saveCalls.count == 1)
        #expect(rig.store.meals[lunch.id] != nil)
        #expect(try rig.repository.healthSync(for: lunch.id) == .synced)
    }

    @Test("Nova tentativa não duplica: greater version, same id, one meal in Apple Health", .tags(.acceptance))
    func retryReplaces() async throws {
        // Dado: written partly before the app closed, still pending in Prato.
        let rig = HealthTestRig()
        let lunch = rig.lunch()
        try rig.repository.save(lunch)
        try rig.repository.setHealthSync(.pending, for: lunch.id, at: rig.clock.now)
        let entry = HealthMealEntry(meal: lunch, foodNames: ["Arroz"])
        try await rig.store.save(entry, nutrients: [.energy], version: 1)

        // Quando
        rig.clock.advance(by: 60)
        await rig.makeCoordinator().appBecameActive()

        // Então
        #expect(rig.store.meals.count == 1)
        let stored = try #require(rig.store.meals[lunch.id])
        #expect(stored.nutrients == Set(HealthNutrient.allCases))
        #expect(stored.version > 1)
        #expect(try rig.repository.healthSync(for: lunch.id) == .synced)
    }

    @Test("A pending meal older than 7 days becomes skipped and is not written (RN11)")
    func abandonsOldPending() async throws {
        let rig = HealthTestRig()
        let old = rig.lunch()
        try rig.repository.save(old)
        try rig.repository.setHealthSync(.pending, for: old.id, at: rig.clock.now.addingTimeInterval(-8 * day))

        await rig.makeCoordinator().appBecameActive()

        #expect(try rig.repository.healthSync(for: old.id) == .skipped)
        #expect(rig.store.saveCalls.isEmpty)
    }

    @Test("Pending and never asked: nothing is asked on launch (RN2)")
    func pendingNotDetermined() async throws {
        let rig = HealthTestRig(access: .notDetermined)
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: rig.makeCoordinator())

        await rig.makeCoordinator().appBecameActive()

        #expect(rig.store.requestCount == 0)
        #expect(rig.store.saveCalls.isEmpty)
        #expect(try rig.repository.healthSync(for: lunch.id) == .pending)
    }

    @Test("Pending and now denied: becomes skipped")
    func pendingDenied() async throws {
        let rig = HealthTestRig(access: .denied)
        let lunch = rig.lunch()
        try rig.repository.save(lunch)
        try rig.repository.setHealthSync(.pending, for: lunch.id, at: rig.clock.now)

        await rig.makeCoordinator().appBecameActive()

        #expect(try rig.repository.healthSync(for: lunch.id) == .skipped)
        #expect(rig.store.saveCalls.isEmpty)
    }

    @Test("A meal inside its undo window is never written by the launch routine")
    func ignoresInFlight() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: coordinator)

        await coordinator.appBecameActive()

        #expect(rig.store.saveCalls.isEmpty)
        #expect(try rig.repository.healthSync(for: lunch.id) == .pending)
    }

    @Test("The deletion queue drains: deleted or refused leave it, temporary failures stay (RN14)")
    func drainsDeletionQueue() async throws {
        let rig = HealthTestRig()
        let first = UUID()
        let second = UUID()
        rig.preferences.enqueueDeletion(first)
        rig.preferences.enqueueDeletion(second)

        await rig.makeCoordinator().appBecameActive()

        #expect(Set(rig.store.deleteCalls) == [first, second])
        #expect(rig.preferences.pendingDeletions.isEmpty)
        #expect(rig.preferences.counters.deleted == 2)

        let third = UUID()
        rig.preferences.enqueueDeletion(third)
        rig.store.deleteError = .failed
        await rig.makeCoordinator().appBecameActive()
        #expect(rig.preferences.pendingDeletions == [third])

        rig.store.deleteError = .notAuthorized
        await rig.makeCoordinator().appBecameActive()
        #expect(rig.preferences.pendingDeletions.isEmpty)
    }

    @Test("Only a return from the background runs the routine; the Apple Health sheet does not", arguments: [
        (ScenePhase.background, ScenePhase.active, true),
        (.inactive, .active, false),
        (.active, .inactive, false),
        (.active, .background, false)
    ])
    func activationRule(old: ScenePhase, new: ScenePhase, runs: Bool) {
        #expect(HealthActivation.shouldRun(from: old, to: new) == runs)
    }

    @Test("Diagnostics show the counters and the meals pending now (RN19)")
    func diagnostics() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: coordinator)
        _ = await coordinator.undoWindowClosed(for: lunch)
        rig.store.saveError = .failed
        let dinner = rig.lunch(minutesLater: 300)
        _ = try await rig.confirm(dinner, with: coordinator)
        _ = await coordinator.undoWindowClosed(for: dinner)

        let diagnostics = coordinator.diagnostics()

        #expect(diagnostics.counters.written == 1)
        #expect(diagnostics.counters.writeFailed == 1)
        #expect(diagnostics.pendingNow == 1)
    }
}
