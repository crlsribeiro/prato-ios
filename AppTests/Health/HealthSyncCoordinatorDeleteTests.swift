import Core
import Foundation
import Testing
@testable import Prato

/// Deleting a meal also deletes it from Apple Health (RN13, RN14), at the coordinator level (2a-09).
@MainActor
@Suite("Health sync coordinator · Delete")
struct HealthSyncCoordinatorDeleteTests {
    @Test("Apagar uma refeição sincronizada: message and delete in Apple Health", .tags(.acceptance))
    func deleteSynced() async throws {
        // Dado
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let lunch = try await written(rig.lunch(), rig: rig, coordinator: coordinator)
        #expect(coordinator.deletionMentionsHealth(mealID: lunch.id))
        let previous = coordinator.healthState(of: lunch.id)

        // Quando
        try rig.repository.delete(id: lunch.id)
        let outcome = await coordinator.mealDeleted(id: lunch.id, previousState: previous)

        // Então
        #expect(outcome == .done)
        #expect(rig.store.deleteCalls == [lunch.id])
        #expect(rig.store.meals.isEmpty)
        #expect(rig.preferences.counters.deleted == 1)
    }

    @Test("Apagar uma refeição que não foi para o Saúde: no message, no call", .tags(.acceptance))
    func deleteSkipped() async throws {
        let rig = HealthTestRig(access: .denied)
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: coordinator)
        _ = await coordinator.undoWindowClosed(for: lunch)
        #expect(!coordinator.deletionMentionsHealth(mealID: lunch.id))

        let outcome = await coordinator.mealDeleted(id: lunch.id, previousState: .skipped)

        #expect(outcome == .done)
        #expect(rig.store.deleteCalls.isEmpty)
    }

    @Test("A slice 1a meal (no state) never mentions Apple Health")
    func sliceOneMeal() throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let old = rig.lunch()
        try rig.repository.save(old)

        #expect(!coordinator.deletionMentionsHealth(mealID: old.id))
    }

    @Test("Apagar depois de desligar o Saúde: kept in Apple Health, nothing queued", .tags(.acceptance))
    func deleteWithoutPermission() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let lunch = try await written(rig.lunch(), rig: rig, coordinator: coordinator)
        rig.store.deleteError = .notAuthorized

        try rig.repository.delete(id: lunch.id)
        let outcome = await coordinator.mealDeleted(id: lunch.id, previousState: .synced)

        #expect(outcome == .keptInHealth)
        #expect(rig.preferences.pendingDeletions.isEmpty)
        #expect(rig.preferences.counters.deleted == 0)
    }

    @Test("A temporary failure queues the id for the next activation (RN14)")
    func temporaryFailureIsQueued() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let lunch = try await written(rig.lunch(), rig: rig, coordinator: coordinator)
        rig.store.deleteError = .failed

        try rig.repository.delete(id: lunch.id)
        let outcome = await coordinator.mealDeleted(id: lunch.id, previousState: .synced)

        #expect(outcome == .done)
        #expect(rig.preferences.pendingDeletions == [lunch.id])
    }

    @Test("Deleting a pending meal inside the undo window does not call Apple Health")
    func deletePendingInWindow() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: coordinator)
        #expect(coordinator.deletionMentionsHealth(mealID: lunch.id))

        try rig.repository.delete(id: lunch.id)
        let outcome = await coordinator.mealDeleted(id: lunch.id, previousState: .pending)

        #expect(outcome == .done)
        #expect(rig.store.deleteCalls.isEmpty)
        #expect(!coordinator.isInFlight(lunch.id))
    }

    @Test("A pending meal outside the window may already be in Apple Health: it is deleted too")
    func deletePendingOutsideWindow() async throws {
        let rig = HealthTestRig()
        rig.store.saveError = .failed
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: coordinator)
        _ = await coordinator.undoWindowClosed(for: lunch)

        try rig.repository.delete(id: lunch.id)
        _ = await coordinator.mealDeleted(id: lunch.id, previousState: .pending)

        #expect(rig.store.deleteCalls == [lunch.id])
    }

    @Test("The deletion queue has no duplicates and survives a relaunch")
    func queuePersists() {
        let rig = HealthTestRig()
        let id = UUID()

        rig.preferences.enqueueDeletion(id)
        rig.preferences.enqueueDeletion(id)

        #expect(HealthSyncPreferences(defaults: rig.defaults).pendingDeletions == [id])
        rig.preferences.removeDeletions([id])
        #expect(rig.preferences.pendingDeletions.isEmpty)
    }

    private func written(
        _ meal: MealRecord,
        rig: HealthTestRig,
        coordinator: HealthSyncCoordinator
    ) async throws -> MealRecord {
        _ = try await rig.confirm(meal, with: coordinator)
        _ = await coordinator.undoWindowClosed(for: meal)
        #expect(try rig.repository.healthSync(for: meal.id) == .synced)
        return meal
    }
}
