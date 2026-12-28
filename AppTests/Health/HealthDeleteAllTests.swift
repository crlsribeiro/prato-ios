import Core
import Foundation
import Testing
@testable import Prato

/// Every meal leaves Prato and Apple Health (login, PR 2a), at the coordinator level.
@MainActor
@Suite("Health sync coordinator · Delete every meal")
struct HealthDeleteAllTests {
    private typealias Outcome = HealthSyncCoordinator.DeleteAllOutcome

    @Test("Apagar conta e refeições: 12 refeições saem do Prato e do Apple Saúde", .tags(.acceptance))
    func deletesEverywhere() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        try await addSyncedMeals(12, to: rig)

        try coordinator.deleteAllMeals(in: rig.repository)
        let outcome = await coordinator.finishDeletingAllMeals()

        #expect(outcome == .deleted)
        #expect(rig.repository.saved.isEmpty)
        #expect(rig.store.meals.isEmpty)
        #expect(rig.preferences.pendingDeletions.isEmpty)
        #expect(rig.preferences.counters.deleted == 12)
    }

    @Test("Apple Saúde não apaga na hora: some do Prato, fica na fila e sai depois", .tags(.acceptance))
    func temporaryFailure() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let ids = try await addSyncedMeals(3, to: rig)
        rig.store.deleteError = .failed

        try coordinator.deleteAllMeals(in: rig.repository)
        let outcome = await coordinator.finishDeletingAllMeals()

        #expect(outcome == .queued)
        #expect(rig.repository.saved.isEmpty)
        #expect(Set(rig.preferences.pendingDeletions) == Set(ids))

        rig.store.deleteError = nil
        await coordinator.appBecameActive()
        #expect(rig.store.meals.isEmpty)
        #expect(rig.preferences.pendingDeletions.isEmpty)
    }

    @Test("The app closes right after deleting: the next launch takes them out of Apple Health")
    func closedWithTheQueuePending() async throws {
        let rig = HealthTestRig()
        try await addSyncedMeals(3, to: rig)
        try rig.makeCoordinator().deleteAllMeals(in: rig.repository)
        #expect(rig.store.meals.count == 3)

        let relaunched = relaunchedCoordinator(rig)
        await relaunched.appBecameActive()

        #expect(rig.store.meals.isEmpty)
        #expect(rig.preferences.pendingDeletions.isEmpty)
    }

    @Test("The app closes after queueing and before deleting: a meal still in Prato stays in Apple Health")
    func closedBeforeDeleting() async throws {
        let rig = HealthTestRig()
        let ids = try await addSyncedMeals(2, to: rig)
        rig.preferences.enqueueDeletions(ids)

        await relaunchedCoordinator(rig).appBecameActive()

        #expect(rig.store.deleteCalls.isEmpty)
        #expect(rig.store.meals.count == 2)
        #expect(rig.preferences.pendingDeletions.isEmpty)
    }

    @Test("When the store cannot be read, the queue waits instead of deleting blindly")
    func unreadableStoreWaits() async throws {
        let rig = HealthTestRig()
        let ids = try await addSyncedMeals(1, to: rig)
        rig.preferences.enqueueDeletions(ids)
        rig.repository.failsToReadLedger = true

        _ = await rig.makeCoordinator().drainDeletions()

        #expect(rig.store.deleteCalls.isEmpty)
        #expect(rig.preferences.pendingDeletions == ids)
    }

    @Test("When Prato cannot delete, nothing changes: meals, Apple Health and queue")
    func storageFailure() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        try await addSyncedMeals(2, to: rig)
        let earlier = UUID()
        rig.preferences.enqueueDeletion(earlier)
        rig.repository.failsToDelete = true

        #expect(throws: AppError.storageFailed) { try coordinator.deleteAllMeals(in: rig.repository) }

        #expect(rig.repository.saved.count == 2)
        #expect(rig.store.meals.count == 2)
        #expect(rig.preferences.pendingDeletions == [earlier])
    }

    @Test("When it cannot know what is in Apple Health, it deletes nothing")
    func unreadableStatesStopIt() async throws {
        let rig = HealthTestRig()
        try await addSyncedMeals(2, to: rig)
        rig.repository.failsToReadLedger = true

        #expect(throws: AppError.storageFailed) { try rig.makeCoordinator().deleteAllMeals(in: rig.repository) }

        #expect(rig.repository.saved.count == 2)
        #expect(rig.preferences.pendingDeletions.isEmpty)
    }

    @Test("Without permission it says that it may stay, and promises no new try", arguments: [
        HealthStoreError.notAuthorized, .unavailable
    ])
    func withoutPermission(error: HealthStoreError) async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        try await addSyncedMeals(2, to: rig)
        rig.store.currentAccess = .denied
        rig.store.deleteError = error

        try coordinator.deleteAllMeals(in: rig.repository)

        #expect(await coordinator.finishDeletingAllMeals() == .mayStay)
        #expect(rig.repository.saved.isEmpty)
        #expect(rig.preferences.pendingDeletions.isEmpty)
    }

    @Test("With only some types allowed, it does not claim that everything left Apple Health")
    func partialPermission() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        try await addSyncedMeals(1, to: rig)
        rig.store.currentAccess = .authorized([.energy])

        try coordinator.deleteAllMeals(in: rig.repository)

        #expect(await coordinator.finishDeletingAllMeals() == .mayStay)
    }

    @Test("Without meals there is nothing to do in Apple Health")
    func noMeals() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()

        try coordinator.deleteAllMeals(in: rig.repository)

        #expect(await coordinator.finishDeletingAllMeals() == .nothingThere)
        #expect(rig.store.deleteRequests == 0)
    }

    @Test("Only synced and pending meals go to the queue, never skipped or older ones")
    func onlyWhatPratoWrote() async throws {
        let rig = HealthTestRig()
        let synced = try await addSyncedMeals(1, to: rig)
        let pending = rig.lunch(minutesLater: 60)
        try rig.repository.save(pending)
        try rig.repository.setHealthSync(.pending, for: pending.id, at: rig.clock.now)
        _ = try rig.skippedMeal(daysAgo: 1)
        try rig.repository.save(rig.lunch(minutesLater: 90))

        try rig.makeCoordinator().deleteAllMeals(in: rig.repository)

        #expect(rig.preferences.pendingDeletions == synced + [pending.id])
        #expect(rig.repository.saved.isEmpty)
    }

    @Test("Undo window open: the meal was never written, and never will be")
    func undoWindowOpen() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: coordinator)

        try coordinator.deleteAllMeals(in: rig.repository)

        #expect(await coordinator.finishDeletingAllMeals() == .nothingThere)
        #expect(!coordinator.isInFlight(lunch.id))
        #expect(await coordinator.undoWindowClosed(for: lunch) == .silent)
        #expect(rig.store.saveCalls.isEmpty)
    }

    @Test("Apple Health never asked: pending meals are not reported as left behind")
    func neverAsked() async throws {
        let rig = HealthTestRig(access: .notDetermined)
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: rig.makeCoordinator())
        let relaunched = relaunchedCoordinator(rig)
        await relaunched.appBecameActive()

        try relaunched.deleteAllMeals(in: rig.repository)

        #expect(await relaunched.finishDeletingAllMeals() == .nothingThere)
    }

    @Test("Deleted while a meal is being written: it is taken out when the write ends")
    func deletedWhileWriting() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: coordinator)
        rig.store.onSave = { try? coordinator.deleteAllMeals(in: rig.repository) }

        _ = await coordinator.undoWindowClosed(for: lunch)

        #expect(rig.store.meals.isEmpty)
        #expect(rig.preferences.pendingDeletions.isEmpty)
    }

    @Test("Deleted while writing and Apple Health fails: the meal waits in the queue")
    func deletedWhileWritingFails() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: coordinator)
        rig.store.deleteError = .failed
        rig.store.onSave = { try? coordinator.deleteAllMeals(in: rig.repository) }

        _ = await coordinator.undoWindowClosed(for: lunch)

        #expect(rig.preferences.pendingDeletions == [lunch.id])
    }

    @Test("Deleted while the week is being completed: nothing else is written and no notice shows")
    func deletedDuringBackfill() async throws {
        let rig = HealthTestRig()
        for day in 1...3 { _ = try rig.skippedMeal(daysAgo: Double(day)) }
        rig.preferences.backfillDue = true
        let coordinator = rig.makeCoordinator()
        rig.store.onSave = { try? coordinator.deleteAllMeals(in: rig.repository) }

        await coordinator.appBecameActive()

        #expect(rig.store.saveCalls.count == 1)
        #expect(rig.store.meals.isEmpty)
        #expect(coordinator.backfillNotice == nil)
    }

    @Test("Many meals go in a few requests, and only the part that failed stays in the queue")
    func manyMeals() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let ids = try await addSyncedMeals(1_050, to: rig)
        rig.store.failingMealIDs = [ids[150]]

        try coordinator.deleteAllMeals(in: rig.repository)
        let outcome = await coordinator.finishDeletingAllMeals()

        #expect(outcome == .queued)
        #expect(rig.store.deleteRequests == 11)
        #expect(rig.preferences.pendingDeletions == Array(ids[100..<200]))
        #expect(rig.store.meals.count == 100)
    }

    /// Meals already in Apple Health, oldest first.
    @discardableResult
    private func addSyncedMeals(_ count: Int, to rig: HealthTestRig) async throws -> [UUID] {
        var ids: [UUID] = []
        for index in 0..<count {
            let meal = rig.lunch(minutesLater: Double(index))
            try rig.repository.save(meal)
            try rig.repository.setHealthSync(.synced, for: meal.id, at: meal.takenAt)
            let entry = HealthMealEntry(meal: meal, foodNames: [])
            try await rig.store.save(entry, nutrients: Set(HealthNutrient.allCases), version: 1)
            ids.append(meal.id)
        }
        return ids
    }

    /// Only what is on disk survives: the meals and the preferences.
    private func relaunchedCoordinator(_ rig: HealthTestRig) -> HealthSyncCoordinator {
        rig.makeCoordinator()
    }
}
