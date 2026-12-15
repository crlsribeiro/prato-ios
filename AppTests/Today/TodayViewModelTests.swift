import Core
import Foundation
import Testing
@testable import Prato

/// Slice 1a scenarios of the day list (Dado/Quando/Então), with an in-memory repository and a test clock.
@MainActor
@Suite("Today view model · Scenarios")
struct TodayViewModelTests {
    private let rig = TodayTestRig()

    @Test(
        "Confirmar e salvar: dado um prato confirmado, então ele entra no topo da lista com o toast Desfazer",
        .tags(.acceptance)
    )
    func confirmAndSave() throws {
        // Dado
        let earlier = rig.meal(at: rig.date(day: 5, hour: 8))
        let lunch = rig.meal(at: rig.date(day: 5, hour: 12, minute: 47))
        try rig.repository.save(earlier)
        try rig.repository.save(lunch)
        let viewModel = rig.makeViewModel()

        // Quando
        viewModel.mealSaved(lunch)

        // Então
        let summary = try #require(viewModel.state.value)
        #expect(summary.meals.first?.id == lunch.id)
        #expect(viewModel.title == .today)
        #expect(viewModel.undo?.meal.id == lunch.id)
        #expect(viewModel.undo?.countdown.startedAt == rig.clock.now)
        #expect(viewModel.savedCount == 1)
    }

    @Test(
        "Desfazer: dado o toast, quando toco em Desfazer antes de 5 s, então a refeição some da lista",
        .tags(.acceptance)
    )
    func undoWithinFiveSeconds() throws {
        // Dado
        let lunch = rig.meal(at: rig.date(day: 5, hour: 12, minute: 47))
        try rig.repository.save(lunch)
        let viewModel = rig.makeViewModel()
        viewModel.mealSaved(lunch)

        // Quando
        rig.clock.advance(by: 4.5)
        viewModel.undoSave()

        // Então
        #expect(rig.repository.saved.isEmpty)
        #expect(viewModel.state == .empty)
        #expect(viewModel.undo == nil)
    }

    @Test("Desfazer depois de 5 s não apaga: o toast já sumiu", .tags(.acceptance))
    func undoTooLate() throws {
        let lunch = rig.meal(at: rig.date(day: 5, hour: 12))
        try rig.repository.save(lunch)
        let viewModel = rig.makeViewModel()
        viewModel.mealSaved(lunch)

        rig.clock.advance(by: 5.1)
        viewModel.undoSave()

        #expect(rig.repository.saved.count == 1)
        #expect(viewModel.undo == nil)
    }

    @Test("The toast hides by itself after 5 seconds")
    func toastExpires() async throws {
        let lunch = rig.meal(at: rig.date(day: 5, hour: 12))
        try rig.repository.save(lunch)
        let viewModel = rig.makeViewModel()
        viewModel.mealSaved(lunch)

        rig.clock.advance(by: 5)
        await viewModel.undoTimer?.value

        #expect(viewModel.undo == nil)
        #expect(rig.repository.saved.count == 1)
    }

    @Test(
        "Dia vazio: dado um dia sem refeições, então vejo o convite para fotografar",
        .tags(.acceptance)
    )
    func emptyDay() {
        let viewModel = rig.makeViewModel()

        viewModel.load()

        #expect(viewModel.state == .empty)
        #expect(viewModel.isToday)
    }

    @Test("A storage error shows the load error state")
    func loadError() {
        rig.repository.failsToLoad = true
        let viewModel = rig.makeViewModel()

        viewModel.load()

        #expect(viewModel.state == .failed(.storageFailed))
    }

    @Test("Undo that fails to delete keeps the meal and shows the storage error")
    func undoFails() throws {
        let lunch = rig.meal(at: rig.date(day: 5, hour: 12))
        try rig.repository.save(lunch)
        let viewModel = rig.makeViewModel()
        viewModel.mealSaved(lunch)
        rig.repository.failsToDelete = true

        viewModel.undoSave()

        #expect(rig.repository.saved.count == 1)
        #expect(viewModel.actionError == .storageFailed)
    }

    @Test("A library photo from yesterday saves to yesterday and the list opens there (RN16)")
    func savedToYesterday() throws {
        let yesterday = rig.meal(at: rig.date(day: 4, hour: 12))
        try rig.repository.save(yesterday)
        let viewModel = rig.makeViewModel()

        viewModel.mealSaved(yesterday)

        #expect(viewModel.title == .yesterday)
        #expect(viewModel.state.value?.meals.map(\.id) == [yesterday.id])
    }

    @Test("When the store opened in memory, the screen says so instead of hiding it")
    func temporaryStorage() {
        #expect(rig.makeViewModel(storageIsTemporary: true).storageIsTemporary)
        #expect(!rig.makeViewModel().storageIsTemporary)
    }
}

@MainActor
@Suite("Today view model · Days and delete")
struct TodayNavigationTests {
    private let rig = TodayTestRig()

    @Test("Going back shows yesterday's meals; tomorrow is never reachable")
    func navigatesDays() throws {
        let lateYesterday = rig.meal(at: rig.date(day: 4, hour: 23, minute: 59))
        let earlyToday = rig.meal(at: rig.date(day: 5, hour: 0, minute: 1))
        try rig.repository.save(lateYesterday)
        try rig.repository.save(earlyToday)
        let viewModel = rig.makeViewModel()
        viewModel.load()
        #expect(!viewModel.canGoForward)

        viewModel.showPreviousDay()

        #expect(viewModel.title == .yesterday)
        #expect(viewModel.state.value?.meals.map(\.id) == [lateYesterday.id])
        #expect(viewModel.canGoForward)

        viewModel.showNextDay()
        viewModel.showNextDay()

        #expect(viewModel.isToday)
        #expect(viewModel.state.value?.meals.map(\.id) == [earlyToday.id])
    }

    @Test("An empty past day offers to go back to today")
    func emptyPastDay() {
        let viewModel = rig.makeViewModel()
        viewModel.showPreviousDay()
        viewModel.showPreviousDay()

        #expect(viewModel.state == .empty)
        #expect(!viewModel.isToday)

        viewModel.showToday()

        #expect(viewModel.isToday)
    }

    @Test("Delete asks first, then removes the meal (RN17)")
    func deleteAfterConfirmation() throws {
        let lunch = rig.meal(at: rig.date(day: 5, hour: 12))
        try rig.repository.save(lunch)
        let viewModel = rig.makeViewModel()
        viewModel.load()

        viewModel.askToDelete(lunch)
        #expect(viewModel.mealPendingDeletion == lunch)
        #expect(rig.repository.saved.count == 1)

        viewModel.confirmDelete()

        #expect(rig.repository.saved.isEmpty)
        #expect(viewModel.mealPendingDeletion == nil)
        #expect(viewModel.state == .empty)
    }

    @Test("Cancelling the confirmation keeps the meal")
    func cancelDelete() throws {
        let lunch = rig.meal(at: rig.date(day: 5, hour: 12))
        try rig.repository.save(lunch)
        let viewModel = rig.makeViewModel()
        viewModel.load()

        viewModel.askToDelete(lunch)
        viewModel.mealPendingDeletion = nil
        viewModel.confirmDelete()

        #expect(rig.repository.saved.count == 1)
    }

    @Test("A delete that fails keeps the meal and shows the storage error")
    func deleteFails() throws {
        let lunch = rig.meal(at: rig.date(day: 5, hour: 12))
        try rig.repository.save(lunch)
        rig.repository.failsToDelete = true
        let viewModel = rig.makeViewModel()
        viewModel.load()

        viewModel.askToDelete(lunch)
        viewModel.confirmDelete()

        #expect(rig.repository.saved.count == 1)
        #expect(viewModel.actionError == .storageFailed)
    }

    @Test("Today's total for the camera pill, whatever day the list shows")
    func todayTotal() throws {
        try rig.repository.save(rig.meal(at: rig.date(day: 5, hour: 12), kcal: 588))
        try rig.repository.save(rig.meal(at: rig.date(day: 4, hour: 12), kcal: 900))
        let viewModel = rig.makeViewModel()
        viewModel.showPreviousDay()

        #expect(viewModel.todayTotal() == DayTotal(kcal: 590, isApproximate: false))
    }

    @Test("A photo meal today makes the pill total approximate (~)")
    func todayTotalApproximate() throws {
        try rig.repository.save(rig.meal(at: rig.date(day: 5, hour: 12), kcal: 640))
        try rig.repository.save(
            rig.meal(at: rig.date(day: 5, hour: 20), confidence: .photo, kcal: 641.3, range: 448.91...833.69)
        )

        #expect(rig.makeViewModel().todayTotal() == DayTotal(kcal: 1_280, isApproximate: true))
    }

    @Test("A photo meal on another day does not make today's pill approximate")
    func photoMealYesterdayKeepsTodayExact() throws {
        try rig.repository.save(rig.meal(at: rig.date(day: 5, hour: 12), kcal: 640))
        try rig.repository.save(rig.meal(at: rig.date(day: 4, hour: 20), confidence: .photo, kcal: 641.3))

        #expect(rig.makeViewModel().todayTotal() == DayTotal(kcal: 640, isApproximate: false))
    }

    @Test("No meals today: the pill has no number")
    func todayTotalEmpty() {
        #expect(rig.makeViewModel().todayTotal() == nil)
    }
}
