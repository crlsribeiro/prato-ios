import Core
import Foundation
import Testing
@testable import Prato

/// Slice 2a scenarios at the coordinator level (Dado/Quando/Então), with a fake Apple Health,
/// the in-memory repository as ledger and a test clock (2a-06).
@MainActor
@Suite("Health sync coordinator · Scenarios")
struct HealthSyncCoordinatorTests {
    @Test("Primeiro salvamento pede a permissão: asks once, only when not determined", .tags(.acceptance))
    func firstSaveAsks() async throws {
        // Dado
        let rig = HealthTestRig(access: .notDetermined, afterRequest: .authorized(Set(HealthNutrient.allCases)))
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()

        // Quando
        let start = try await rig.confirm(lunch, with: coordinator)

        // Então
        #expect(start == .needsPermission)
        #expect(rig.store.requestCount == 0)
        #expect(try rig.repository.healthSync(for: lunch.id) == .pending)
        #expect(await coordinator.requestPermission() == HealthToastPolicy.Detail.none)
        #expect(rig.store.requestCount == 1)
        #expect(rig.preferences.counters.granted == 1)

        let dinner = rig.lunch(minutesLater: 400)
        #expect(try await rig.confirm(dinner, with: coordinator) == .ready(.none))
        #expect(rig.store.requestCount == 1)
    }

    @Test("Gravação depois do Desfazer: writes 640/38/72/21 at 12:47 with the food names", .tags(.acceptance))
    func writesAfterUndoWindow() async throws {
        // Dado
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        #expect(try await rig.confirm(lunch, with: coordinator) == .ready(.none))

        // Quando
        rig.clock.advance(by: 5)
        let outcome = await coordinator.undoWindowClosed(for: lunch)

        // Então
        #expect(outcome == .inHealth)
        let stored = try #require(rig.store.meals[lunch.id])
        #expect(stored.entry.values == [.energy: 640, .protein: 38, .carbs: 72, .fat: 21])
        #expect(stored.entry.date == lunch.takenAt)
        #expect(stored.entry.foodName == "Arroz, feijão carioca, frango grelhado")
        #expect(stored.nutrients == Set(HealthNutrient.allCases))
        #expect(stored.version == Int64(rig.clock.now.timeIntervalSince1970 * 1000))
        #expect(try rig.repository.healthSync(for: lunch.id) == .synced)
        #expect(rig.preferences.counters.written == 1)
    }

    @Test("A meal from the photo goes to Apple Health with the names it was saved with")
    func namesFromThePhoto() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        var meal = rig.lunch()
        meal.items = [
            .init(foodID: "cola", portion: .normal, grams: 355, name: "Refrigerante de cola"),
            .init(foodID: .outsideTable, portion: .normal, grams: 30, name: "Molho da casa")
        ]
        _ = try await rig.confirm(meal, with: coordinator)

        _ = await coordinator.undoWindowClosed(for: meal)

        #expect(rig.store.meals[meal.id]?.entry.foodName == "Refrigerante de cola, molho da casa")
    }

    @Test("Gravações seguintes são silenciosas: after 3 hearts seen, the 4th is silent", .tags(.acceptance))
    func fourthIsSilent() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()

        for index in 0..<4 {
            let meal = rig.lunch(minutesLater: Double(index))
            _ = try await rig.confirm(meal, with: coordinator)
            let outcome = await coordinator.undoWindowClosed(for: meal)
            if outcome == .inHealth { coordinator.healthConfirmationShown() }
            #expect(outcome == (index < 3 ? .inHealth : .silent))
        }
        #expect(rig.preferences.confirmationsShown == 3)
    }

    @Test("A heart that was never seen does not count (design gap 6)")
    func unseenHeartDoesNotCount() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()

        for index in 0..<4 {
            let meal = rig.lunch(minutesLater: Double(index))
            _ = try await rig.confirm(meal, with: coordinator)
            #expect(await coordinator.undoWindowClosed(for: meal) == .inHealth)
        }
    }

    @Test("Desfazer não grava nada", .tags(.acceptance))
    func undoWritesNothing() async throws {
        // Dado
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: coordinator)

        // Quando
        try rig.repository.delete(id: lunch.id)
        coordinator.mealUndone(id: lunch.id)
        let outcome = await coordinator.undoWindowClosed(for: lunch)

        // Então
        #expect(outcome == .silent)
        #expect(rig.store.saveCalls.isEmpty)
        #expect(rig.store.meals.isEmpty)
    }

    @Test("Permissão negada não bloqueia: no new request, Health-off line once, meal skipped", .tags(.acceptance))
    func deniedDoesNotBlock() async throws {
        // Dado
        let rig = HealthTestRig(access: .denied)
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()

        // Quando
        let start = try await rig.confirm(lunch, with: coordinator)
        let outcome = await coordinator.undoWindowClosed(for: lunch)

        // Então
        #expect(start == .ready(.healthOff))
        #expect(outcome == .silent)
        #expect(rig.store.requestCount == 0)
        #expect(rig.store.saveCalls.isEmpty)
        #expect(try rig.repository.healthSync(for: lunch.id) == .skipped)
        #expect(try await rig.confirm(rig.lunch(minutesLater: 60), with: coordinator) == .ready(.none))
    }

    @Test("Denying in the sheet: saved locally, no reminder now, session counts as warned")
    func justDenied() async throws {
        let rig = HealthTestRig(access: .notDetermined, afterRequest: .denied)
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        #expect(try await rig.confirm(lunch, with: coordinator) == .needsPermission)

        #expect(await coordinator.requestPermission() == .localOnly)
        #expect(await coordinator.undoWindowClosed(for: lunch) == .silent)

        #expect(try rig.repository.healthSync(for: lunch.id) == .skipped)
        #expect(rig.preferences.counters.denied == 1)
        #expect(try await rig.confirm(rig.lunch(minutesLater: 60), with: coordinator) == .ready(.none))
        #expect(rig.store.requestCount == 1)
    }

    @Test("Saúde indisponível: no request and no warning", .tags(.acceptance))
    func unavailable() async throws {
        let rig = HealthTestRig(access: .unavailable)
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()

        #expect(try await rig.confirm(lunch, with: coordinator) == .ready(.none))
        #expect(await coordinator.undoWindowClosed(for: lunch) == .silent)

        #expect(rig.store.requestCount == 0)
        #expect(rig.store.saveCalls.isEmpty)
        #expect(try rig.repository.healthSync(for: lunch.id) == .skipped)
    }

    @Test("Falha ao gravar com permissão: the meal stays pending, failure shown once", .tags(.acceptance))
    func writeFailure() async throws {
        // Dado
        let rig = HealthTestRig()
        rig.store.saveError = .failed
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: coordinator)

        // Quando
        let outcome = await coordinator.undoWindowClosed(for: lunch)

        // Então
        #expect(outcome == .writeFailed)
        #expect(try rig.repository.healthSync(for: lunch.id) == .pending)
        #expect(rig.preferences.counters.writeFailed == 1)
        let dinner = rig.lunch(minutesLater: 60)
        _ = try await rig.confirm(dinner, with: coordinator)
        #expect(await coordinator.undoWindowClosed(for: dinner) == .silent)
    }

    @Test("Partial access writes only the allowed types (H3)")
    func partialAccess() async throws {
        let rig = HealthTestRig(access: .authorized([.energy, .carbs]))
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: coordinator)

        #expect(await coordinator.undoWindowClosed(for: lunch) == .inHealth)

        #expect(rig.store.meals[lunch.id]?.nutrients == [.energy, .carbs])
    }

    @Test("Never asked when the window closes (app closed with the sheet open): stays pending")
    func notDeterminedKeepsPending() async throws {
        let rig = HealthTestRig(access: .notDetermined)
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: coordinator)

        #expect(await coordinator.undoWindowClosed(for: lunch) == .silent)

        #expect(try rig.repository.healthSync(for: lunch.id) == .pending)
        #expect(rig.store.requestCount == 0)
    }

    @Test("Deleting the meal while it is being written also deletes it from Apple Health")
    func deleteWhileWriting() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: coordinator)
        rig.store.onSave = { [repository = rig.repository] in try? repository.delete(id: lunch.id) }

        _ = await coordinator.undoWindowClosed(for: lunch)

        #expect(rig.store.deleteCalls == [lunch.id])
        #expect(rig.store.meals.isEmpty)
    }

    @Test("The meal is in flight from confirm until the window closes")
    func inFlight() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()

        _ = try await rig.confirm(lunch, with: coordinator)
        #expect(coordinator.isInFlight(lunch.id))

        _ = await coordinator.undoWindowClosed(for: lunch)
        #expect(!coordinator.isInFlight(lunch.id))
    }

    @Test("The last known access follows confirm and the sheet answer")
    func lastAccess() async throws {
        let rig = HealthTestRig(access: .notDetermined, afterRequest: .denied)
        let coordinator = rig.makeCoordinator()
        #expect(coordinator.lastAccess == nil)

        _ = try await rig.confirm(rig.lunch(), with: coordinator)
        #expect(coordinator.lastAccess == .notDetermined)

        _ = await coordinator.requestPermission()
        #expect(coordinator.lastAccess == .denied)
    }

    @Test("Leaving the app during the countdown ends the window: the meal stays pending for the next try (H9)")
    func windowInterrupted() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: coordinator)

        coordinator.undoWindowInterrupted(mealID: lunch.id)

        #expect(!coordinator.isInFlight(lunch.id))
        #expect(try rig.repository.healthSync(for: lunch.id) == .pending)
        #expect(rig.store.saveCalls.isEmpty)
    }
}
