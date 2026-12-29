import Core
import Foundation
import Testing
@testable import Prato

/// Deleting from the day list with Apple Health on (RN13, RN14), at the view model level (2a-09).
@MainActor
@Suite("Today view model · Apple Health delete")
struct TodayHealthDeleteTests {
    @Test("Apagar uma refeição sincronizada: the dialog says it also leaves Apple Health", .tags(.acceptance))
    func deleteSynced() async throws {
        // Dado
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let viewModel = makeViewModel(rig, coordinator: coordinator)
        let lunch = try await written(rig.lunch(), rig: rig, coordinator: coordinator)
        viewModel.load()

        // Quando
        viewModel.askToDelete(lunch)

        // Então
        #expect(viewModel.deletionMentionsHealth)
        viewModel.confirmDelete()
        await viewModel.deleteFlow?.value
        #expect(viewModel.state == .empty)
        #expect(rig.store.deleteCalls == [lunch.id])
        #expect(viewModel.toast == nil)
    }

    @Test("Apagar uma refeição que não foi para o Saúde: only the title", .tags(.acceptance))
    func deleteSkipped() async throws {
        let rig = HealthTestRig(access: .denied)
        let coordinator = rig.makeCoordinator()
        let viewModel = makeViewModel(rig, coordinator: coordinator)
        let lunch = rig.lunch()
        _ = try await rig.confirm(lunch, with: coordinator)
        _ = await coordinator.undoWindowClosed(for: lunch)
        viewModel.load()

        viewModel.askToDelete(lunch)

        #expect(!viewModel.deletionMentionsHealth)
        viewModel.confirmDelete()
        await viewModel.deleteFlow?.value
        #expect(rig.store.deleteCalls.isEmpty)
    }

    @Test(
        "Apagar depois de desligar o Saúde: gone from the list, toast says it stays in Apple Health",
        .tags(.acceptance)
    )
    func deleteWithoutPermission() async throws {
        // Dado
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let viewModel = makeViewModel(rig, coordinator: coordinator)
        let lunch = try await written(rig.lunch(), rig: rig, coordinator: coordinator)
        rig.store.deleteError = .notAuthorized
        viewModel.load()

        // Quando
        viewModel.askToDelete(lunch)
        viewModel.confirmDelete()
        await viewModel.deleteFlow?.value

        // Então
        #expect(viewModel.state == .empty)
        #expect(viewModel.toast?.phase == .deletedHealthKept)
        let content = SaveToastContent(phase: .deletedHealthKept)
        #expect(content.titleKey == "today.deleted.healthKept.title")
        #expect(content.detailKey == "today.deleted.healthKept.body")
        #expect(!content.showsUndo)
        rig.clock.advance(by: 4)
        viewModel.dismissToastIfDue()
        #expect(viewModel.toast == nil)
    }

    @Test("Flag desligada: the delete dialog never mentions Apple Health", .tags(.acceptance))
    func flagOff() throws {
        let rig = HealthTestRig()
        let viewModel = makeViewModel(rig, coordinator: nil)
        let lunch = rig.lunch()
        try rig.repository.save(lunch)
        try rig.repository.setHealthSync(.synced, for: lunch.id, at: rig.clock.now)
        viewModel.load()

        viewModel.askToDelete(lunch)

        #expect(!viewModel.deletionMentionsHealth)
        viewModel.confirmDelete()
        #expect(viewModel.deleteFlow == nil)
        #expect(rig.store.deleteCalls.isEmpty)
    }

    /// Tests move the injected clock themselves, so waiting returns at once.
    @Sendable
    private static func instantSleep(_: Duration) async throws {
        // Intentionally empty: no real waiting in unit tests.
    }

    private func makeViewModel(_ rig: HealthTestRig, coordinator: HealthSyncCoordinator?) -> TodayViewModel {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? .gmt
        let clock = rig.clock
        return TodayViewModel(
            repository: rig.repository,
            health: coordinator,
            now: { clock.now },
            calendar: { [value = calendar] in value },
            sleep: Self.instantSleep
        )
    }

    private func written(
        _ meal: MealRecord,
        rig: HealthTestRig,
        coordinator: HealthSyncCoordinator
    ) async throws -> MealRecord {
        _ = try await rig.confirm(meal, with: coordinator)
        _ = await coordinator.undoWindowClosed(for: meal)
        return meal
    }
}
