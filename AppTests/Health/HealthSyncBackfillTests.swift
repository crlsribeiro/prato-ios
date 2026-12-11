import Core
import Foundation
import Testing
@testable import Prato

/// "Religou? Completei a semana" (slice 2c, RN16), at the coordinator level.
@MainActor
@Suite("Health sync coordinator · Turning Apple Health back on")
struct HealthSyncBackfillTests {
    private let everything = HealthAccess.authorized(Set(HealthNutrient.allCases))

    @Test(
        "Religar o Saúde completa a semana: the 5 meals of the week go with each photo time, the 2 older stay",
        .tags(.acceptance)
    )
    func completesTheWeek() async throws {
        // Dado: Apple Health denied, 5 meals in the last 7 days and 2 before that.
        let rig = HealthTestRig(access: .denied)
        let week = try [0.1, 1, 2, 4, 6].map { try rig.skippedMeal(daysAgo: $0) }
        let older = try [7, 12].map { try rig.skippedMeal(daysAgo: $0) }
        await rig.makeCoordinator().appBecameActive()

        // Quando: turned on in the iPhone Settings, back to Prato (a new launch reads what was kept).
        rig.store.currentAccess = everything
        let coordinator = rig.makeCoordinator()
        await coordinator.appBecameActive()

        // Então
        #expect(Set(rig.store.saveCalls.map(\.entry.id)) == Set(week.map(\.id)))
        #expect(Set(rig.store.saveCalls.map(\.entry.date)) == Set(week.map(\.takenAt)))
        for meal in week {
            #expect(try rig.repository.healthSync(for: meal.id) == .synced)
        }
        for meal in older {
            #expect(try rig.repository.healthSync(for: meal.id) == .skipped)
        }
        let notice = try #require(coordinator.backfillNotice)
        #expect(notice.count == 5)
        #expect(notice.meals.map(\.id) == week.map(\.id))
        #expect(rig.preferences.counters.backfilled == 5)
    }

    @Test("The notice shows once: dismissed, the next activation neither writes nor warns again")
    func noticeOnlyOnce() async throws {
        let rig = HealthTestRig(access: .denied)
        _ = try rig.skippedMeal(daysAgo: 1)
        let coordinator = rig.makeCoordinator()
        await coordinator.appBecameActive()
        rig.store.currentAccess = everything
        await coordinator.appBecameActive()
        #expect(coordinator.backfillNotice?.count == 1)

        coordinator.dismissBackfillNotice()
        await coordinator.appBecameActive()

        #expect(coordinator.backfillNotice == nil)
        #expect(rig.store.saveCalls.count == 1)
        #expect(rig.preferences.counters.backfilled == 1)
    }

    @Test("Religar sem nada para completar: nothing in the week, no notice", .tags(.acceptance))
    func nothingToComplete() async throws {
        let rig = HealthTestRig(access: .denied)
        _ = try rig.skippedMeal(daysAgo: 9)
        let coordinator = rig.makeCoordinator()
        await coordinator.appBecameActive()

        rig.store.currentAccess = everything
        await coordinator.appBecameActive()

        #expect(coordinator.backfillNotice == nil)
        #expect(rig.store.saveCalls.isEmpty)
        #expect(rig.preferences.counters.backfilled == 0)
    }

    @Test("Partial error: the notice counts only what arrived; the others stay pending (RN11)")
    func partialError() async throws {
        let rig = HealthTestRig(access: .denied)
        let first = try rig.skippedMeal(daysAgo: 1)
        let failing = try rig.skippedMeal(daysAgo: 2)
        let third = try rig.skippedMeal(daysAgo: 3)
        let coordinator = rig.makeCoordinator()
        await coordinator.appBecameActive()

        rig.store.currentAccess = everything
        rig.store.failingMealIDs = [failing.id]
        await coordinator.appBecameActive()

        #expect(coordinator.backfillNotice?.meals.map(\.id) == [first.id, third.id])
        #expect(try rig.repository.healthSync(for: failing.id) == .pending)
        #expect(rig.preferences.counters.backfilled == 2)

        // The pending one follows RN11 on the next return, silently.
        coordinator.dismissBackfillNotice()
        rig.store.failingMealIDs = []
        await coordinator.appBecameActive()
        #expect(try rig.repository.healthSync(for: failing.id) == .synced)
        #expect(coordinator.backfillNotice == nil)
    }

    @Test("Total error: no notice, every meal of the week stays pending")
    func totalError() async throws {
        let rig = HealthTestRig(access: .denied)
        let meals = try [1.0, 2].map { try rig.skippedMeal(daysAgo: $0) }
        let coordinator = rig.makeCoordinator()
        await coordinator.appBecameActive()

        rig.store.currentAccess = everything
        rig.store.saveError = .failed
        await coordinator.appBecameActive()

        #expect(coordinator.backfillNotice == nil)
        for meal in meals {
            #expect(try rig.repository.healthSync(for: meal.id) == .pending)
        }
    }

    @Test("Turned on only in part: the week goes with the allowed nutrients (H3)")
    func partialAccess() async throws {
        let rig = HealthTestRig(access: .denied)
        _ = try rig.skippedMeal(daysAgo: 1)
        let coordinator = rig.makeCoordinator()
        await coordinator.appBecameActive()

        rig.store.currentAccess = .authorized([.energy, .protein])
        await coordinator.appBecameActive()

        #expect(rig.store.saveCalls.map(\.nutrients) == [[.energy, .protein]])
        #expect(coordinator.backfillNotice?.count == 1)
    }

    @Test("Said no in the sheet, turned on later: the week is completed")
    func deniedInTheSheet() async throws {
        let rig = HealthTestRig(access: .notDetermined, afterRequest: .denied)
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        #expect(try await rig.confirm(lunch, with: coordinator) == .needsPermission)
        _ = await coordinator.requestPermission()
        _ = await coordinator.undoWindowClosed(for: lunch)
        #expect(try rig.repository.healthSync(for: lunch.id) == .skipped)

        rig.store.currentAccess = everything
        await coordinator.appBecameActive()

        #expect(rig.store.meals[lunch.id] != nil)
        #expect(coordinator.backfillNotice?.count == 1)
    }

    @Test("A change first seen by a save is still completed on the next return")
    func changeSeenBySave() async throws {
        let rig = HealthTestRig(access: .denied)
        let earlier = try rig.skippedMeal(daysAgo: 2)
        let coordinator = rig.makeCoordinator()
        await coordinator.appBecameActive()

        rig.store.currentAccess = everything
        _ = try await rig.confirm(rig.lunch(), with: coordinator)
        await coordinator.appBecameActive()

        #expect(rig.store.meals[earlier.id] != nil)
        #expect(coordinator.backfillNotice?.meals.map(\.id) == [earlier.id])
    }

    @Test("Never asked, or always on: nothing is completed")
    func noDenialNoBackfill() async throws {
        let rig = HealthTestRig(access: .notDetermined)
        _ = try rig.skippedMeal(daysAgo: 1)
        let coordinator = rig.makeCoordinator()
        await coordinator.appBecameActive()

        rig.store.currentAccess = everything
        await coordinator.appBecameActive()

        #expect(rig.store.saveCalls.isEmpty)
        #expect(coordinator.backfillNotice == nil)
    }

    @Test("Diagnostics: \"Completadas ao religar\" counts the completed meals (RN19)")
    func diagnosticsCountBackfill() async throws {
        let rig = HealthTestRig(access: .denied)
        _ = try [1.0, 3].map { try rig.skippedMeal(daysAgo: $0) }
        let coordinator = rig.makeCoordinator()
        await coordinator.appBecameActive()

        rig.store.currentAccess = everything
        await coordinator.appBecameActive()

        #expect(coordinator.diagnostics().counters.backfilled == 2)
        #expect(coordinator.diagnostics().counters.written == 2)
    }
}
