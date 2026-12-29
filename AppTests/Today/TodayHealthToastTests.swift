import Core
import DesignSystem
import Foundation
import Testing
@testable import Prato

/// Slice 2a scenarios of the save toast (Dado/Quando/Então): the day list with the Apple Health
/// coordinator over fakes, a test clock and an instant sleep (2a-08).
@MainActor
@Suite("Today view model · Apple Health toast")
struct TodayHealthToastTests {
    @Test(
        "Primeiro salvamento pede a permissão: the countdown does not exist while the sheet is open",
        .tags(.acceptance)
    )
    func countdownStartsAfterSheet() async throws {
        // Dado
        let rig = HealthTestRig(access: .notDetermined, afterRequest: .authorized(Set(HealthNutrient.allCases)))
        let viewModel = makeViewModel(rig)
        var phaseWhileAsking: SaveToastPhase?
        rig.store.onRequest = {
            phaseWhileAsking = viewModel.toast?.phase
            rig.clock.advance(by: 8)
        }
        let lunch = rig.lunch()
        try rig.repository.save(lunch)

        // Quando
        viewModel.mealSaved(lunch)
        await viewModel.saveFlow?.value

        // Então
        #expect(viewModel.state.value?.meals.map(\.id) == [lunch.id])
        #expect(phaseWhileAsking == .waitingForPermission(duration: 5))
        #expect(rig.store.requestCount == 1)
        let started = try #require(countdown(of: viewModel))
        #expect(started.startedAt == rig.clock.now)
        #expect(started.duration == 5)
    }

    @Test("Gravação depois do Desfazer: heart, light haptic, then the toast goes away", .tags(.acceptance))
    func heartAfterWindow() async throws {
        // Dado
        let rig = HealthTestRig()
        let viewModel = makeViewModel(rig)
        let lunch = try saved(rig.lunch(), in: rig)

        // Quando
        viewModel.mealSaved(lunch)
        await viewModel.saveFlow?.value
        rig.clock.advance(by: 5)
        await viewModel.closeUndoWindowIfExpired()

        // Então
        #expect(viewModel.toast?.phase == .inHealth)
        #expect(viewModel.healthSavedCount == 1)
        #expect(rig.preferences.confirmationsShown == 1)
        #expect(rig.store.meals[lunch.id] != nil)
        rig.clock.advance(by: 1.4)
        viewModel.dismissToastIfDue()
        #expect(viewModel.toast?.phase == .inHealth)
        rig.clock.advance(by: 0.1)
        viewModel.dismissToastIfDue()
        #expect(viewModel.toast == nil)
    }

    @Test("Gravações seguintes são silenciosas: no heart and no haptic on the 4th", .tags(.acceptance))
    func fourthIsSilent() async throws {
        let rig = HealthTestRig()
        for _ in 0..<3 {
            rig.preferences.confirmationShown()
        }
        let viewModel = makeViewModel(rig)
        let lunch = try saved(rig.lunch(), in: rig)

        viewModel.mealSaved(lunch)
        await viewModel.saveFlow?.value
        rig.clock.advance(by: 5)
        await viewModel.closeUndoWindowIfExpired()

        #expect(viewModel.toast == nil)
        #expect(viewModel.healthSavedCount == 0)
        #expect(rig.store.meals[lunch.id] != nil)
    }

    @Test(
        "Permissão negada não bloqueia / segundo salvamento negado: Health off once, then the normal toast",
        .tags(.acceptance)
    )
    func deniedOncePerSession() async throws {
        // Dado
        let rig = HealthTestRig(access: .denied)
        let viewModel = makeViewModel(rig)
        let first = try saved(rig.lunch(), in: rig)

        // Quando
        viewModel.mealSaved(first)
        await viewModel.saveFlow?.value

        // Então
        #expect(detail(of: viewModel) == .healthOff)
        #expect(SaveToastContent(phase: try #require(viewModel.toast?.phase)).showsSettings)
        rig.clock.advance(by: 5)
        await viewModel.closeUndoWindowIfExpired()
        #expect(viewModel.toast?.phase == .healthOffSettings)
        #expect(try rig.repository.healthSync(for: first.id) == .skipped)

        let second = try saved(rig.lunch(minutesLater: 60), in: rig)
        viewModel.mealSaved(second)
        await viewModel.saveFlow?.value
        #expect(detail(of: viewModel) == HealthToastPolicy.Detail.none)
        #expect(rig.store.requestCount == 0)
    }

    @Test("Falha ao gravar com permissão: the failure toast, the meal stays in the list", .tags(.acceptance))
    func writeFailure() async throws {
        let rig = HealthTestRig()
        rig.store.saveError = .failed
        let viewModel = makeViewModel(rig)
        let lunch = try saved(rig.lunch(), in: rig)

        viewModel.mealSaved(lunch)
        await viewModel.saveFlow?.value
        rig.clock.advance(by: 5)
        await viewModel.closeUndoWindowIfExpired()

        #expect(viewModel.toast?.phase == .writeFailed)
        #expect(viewModel.state.value?.meals.map(\.id) == [lunch.id])
        #expect(try rig.repository.healthSync(for: lunch.id) == .pending)
    }

    @Test("Leaving the app during the countdown ends the window without writing (H9)")
    func backgroundEndsWindow() async throws {
        let rig = HealthTestRig()
        let coordinator = rig.makeCoordinator()
        let viewModel = makeViewModel(rig, coordinator: coordinator)
        let lunch = try saved(rig.lunch(), in: rig)
        viewModel.mealSaved(lunch)
        await viewModel.saveFlow?.value

        viewModel.appMovedToBackground()
        rig.clock.advance(by: 5)
        await viewModel.closeUndoWindowIfExpired()

        #expect(viewModel.toast == nil)
        #expect(rig.store.saveCalls.isEmpty)
        #expect(try rig.repository.healthSync(for: lunch.id) == .pending)
        #expect(!coordinator.isInFlight(lunch.id))
    }

    @Test("Undo before the sheet shows up cancels the request (design, 600 ms)")
    func undoBeforeSheet() async throws {
        let rig = HealthTestRig(access: .notDetermined)
        let viewModel = makeViewModel(rig) { duration in
            if duration == .milliseconds(600) { try await Task.sleep(for: .seconds(30)) }
        }
        let lunch = try saved(rig.lunch(), in: rig)
        viewModel.mealSaved(lunch)
        for _ in 0..<100 where viewModel.toast == nil {
            await Task.yield()
        }
        #expect(viewModel.toast?.phase == .waitingForPermission(duration: 5))

        viewModel.undoSave()
        await viewModel.saveFlow?.value

        #expect(rig.store.requestCount == 0)
        #expect(rig.repository.saved.isEmpty)
        #expect(viewModel.toast == nil)
    }

    @Test("With VoiceOver the undo window lasts 10 seconds")
    func voiceOverWindow() async throws {
        let rig = HealthTestRig()
        let viewModel = makeViewModel(rig, voiceOver: true)
        let lunch = try saved(rig.lunch(), in: rig)

        viewModel.mealSaved(lunch)
        await viewModel.saveFlow?.value
        rig.clock.advance(by: 5)
        await viewModel.closeUndoWindowIfExpired()

        #expect(countdown(of: viewModel)?.duration == 10)
        #expect(rig.store.saveCalls.isEmpty)
    }

    @Test("Flag desligada: without the coordinator the toast is exactly slice 1a", .tags(.acceptance))
    func flagOff() async throws {
        let rig = HealthTestRig()
        let viewModel = makeViewModel(rig, coordinator: nil)
        let lunch = try saved(rig.lunch(), in: rig)

        viewModel.mealSaved(lunch)

        let phase = try #require(viewModel.toast?.phase)
        #expect(SaveToastContent(phase: phase).titleKey == "today.saved")
        #expect(SaveToastContent(phase: phase).detailKey == nil)
        #expect(!SaveToastContent(phase: phase).showsSettings)
        rig.clock.advance(by: 5)
        await viewModel.closeUndoWindowIfExpired()
        #expect(viewModel.toast == nil)
        #expect(rig.store.requestCount == 0)
        #expect(rig.store.saveCalls.isEmpty)
        #expect(try rig.repository.healthSync(for: lunch.id) == .skipped)
    }

    // MARK: Helpers

    /// Tests move the injected clock themselves, so waiting returns at once.
    @Sendable
    private static func instantSleep(_: Duration) async throws {
        // Intentionally empty: no real waiting in unit tests.
    }

    private func makeViewModel(
        _ rig: HealthTestRig,
        voiceOver: Bool = false,
        sleep: @escaping @Sendable (Duration) async throws -> Void = instantSleep
    ) -> TodayViewModel {
        makeViewModel(rig, coordinator: rig.makeCoordinator(), voiceOver: voiceOver, sleep: sleep)
    }

    private func makeViewModel(
        _ rig: HealthTestRig,
        coordinator: HealthSyncCoordinator?,
        voiceOver: Bool = false,
        sleep: @escaping @Sendable (Duration) async throws -> Void = instantSleep
    ) -> TodayViewModel {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? .gmt
        let clock = rig.clock
        return TodayViewModel(
            repository: rig.repository,
            health: coordinator,
            now: { clock.now },
            calendar: { [value = calendar] in value },
            sleep: sleep,
            voiceOverRunning: { voiceOver }
        )
    }

    private func saved(_ meal: MealRecord, in rig: HealthTestRig) throws -> MealRecord {
        try rig.repository.save(meal)
        return meal
    }

    private func countdown(of viewModel: TodayViewModel) -> UndoCountdown? {
        guard case let .counting(countdown, _) = viewModel.toast?.phase else { return nil }
        return countdown
    }

    private func detail(of viewModel: TodayViewModel) -> HealthToastPolicy.Detail? {
        guard case let .counting(_, detail) = viewModel.toast?.phase else { return nil }
        return detail
    }
}
