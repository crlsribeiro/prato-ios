import Core
import Foundation
import Testing
@testable import Prato

/// Midnight, another time zone or another clock with the day on screen (RN23).
@MainActor
@Suite("Today view model · Day change")
struct DayChangeTests {
    private let rig = TodayTestRig()

    private func zone(_ name: String) throws -> TimeZone {
        try #require(TimeZone(identifier: name))
    }

    @Test("O dia virou: volta para hoje, vazio, e fecha o diálogo de apagar", .tags(.acceptance))
    func newDay() throws {
        let dinner = rig.meal(at: rig.date(day: 5, hour: 20))
        try rig.repository.save(dinner)
        let viewModel = rig.makeViewModel()
        viewModel.load()
        viewModel.askToDelete(dinner)

        rig.clock.now = rig.date(day: 6, hour: 0)
        viewModel.dayMayHaveChanged()

        #expect(viewModel.day == rig.date(day: 6, hour: 0))
        #expect(viewModel.state == .empty)
        #expect(viewModel.title == .today)
        #expect(viewModel.mealPendingDeletion == nil)
        #expect(rig.repository.saved.count == 1)
    }

    @Test("The same day keeps the day and the dialog that were on screen")
    func sameDay() throws {
        let lunch = rig.meal(at: rig.date(day: 4, hour: 12))
        try rig.repository.save(lunch)
        let viewModel = rig.makeViewModel()
        viewModel.showPreviousDay()
        viewModel.askToDelete(lunch)

        rig.clock.now = rig.date(day: 5, hour: 23, minute: 59)
        viewModel.dayMayHaveChanged()

        #expect(viewModel.title == .yesterday)
        #expect(viewModel.mealPendingDeletion == lunch)
    }

    @Test("A past day on screen also goes to the new today")
    func newDayFromThePast() {
        let viewModel = rig.makeViewModel()
        viewModel.showPreviousDay()
        viewModel.showPreviousDay()

        rig.clock.now = rig.date(day: 6, hour: 8)
        viewModel.dayMayHaveChanged()

        #expect(viewModel.title == .today)
        #expect(!viewModel.canGoForward)
    }

    @Test("Another time zone on the same date: the same day, now with its own midnight", arguments: [
        ("America/Manaus", 0), ("America/Noronha", 0), ("America/Manaus", 1), ("America/Noronha", 1)
    ])
    func travelOnTheSameDate(name: String, daysBack: Int) throws {
        let viewModel = rig.makeViewModel()
        for _ in 0 ..< daysBack { viewModel.showPreviousDay() }
        let title = viewModel.title

        rig.calendar.timeZone = try zone(name)
        viewModel.dayMayHaveChanged()

        #expect(viewModel.title == title)
        #expect(viewModel.day == rig.date(day: 5 - daysBack, hour: 0))
    }

    @Test("A time zone where it is already tomorrow opens that today")
    func travelToTomorrow() throws {
        let viewModel = rig.makeViewModel()
        viewModel.showPreviousDay()

        // 13:00 in São Paulo is 1:00 of the next day in Tokyo.
        rig.calendar.timeZone = try zone("Asia/Tokyo")
        viewModel.dayMayHaveChanged()

        #expect(viewModel.day == rig.date(day: 6, hour: 0))
        #expect(viewModel.title == .today)
    }

    @Test("The clock set back a day also shows today")
    func clockSetBack() {
        let viewModel = rig.makeViewModel()

        rig.clock.now = rig.date(day: 4, hour: 9)
        viewModel.dayMayHaveChanged()

        #expect(viewModel.day == rig.date(day: 4, hour: 0))
    }

    // MARK: The meal that arrives

    @Test("The meal just saved waits for the screen before it counts")
    func arrival() throws {
        let lunch = rig.meal(at: rig.clock.now)
        try rig.repository.save(lunch)
        let viewModel = rig.makeViewModel()
        #expect(viewModel.arrivingMealID == nil)

        viewModel.mealSaved(lunch)
        #expect(viewModel.arrivingMealID == lunch.id)
        #expect(viewModel.arrivedCount == 0)

        viewModel.mealArrived()
        #expect(viewModel.arrivingMealID == nil)
        #expect(viewModel.undo?.meal.id == lunch.id)
        // One haptic, however many times the screen says it.
        viewModel.mealArrived()
        #expect(viewModel.arrivedCount == 1)
    }

    @Test("Undone or deleted before it arrives, it never arrives", arguments: [true, false])
    func goneBeforeArriving(isUndone: Bool) throws {
        let lunch = rig.meal(at: rig.clock.now)
        try rig.repository.save(lunch)
        let viewModel = rig.makeViewModel()
        viewModel.mealSaved(lunch)

        if isUndone {
            viewModel.undoSave()
        } else {
            viewModel.askToDelete(lunch)
            viewModel.confirmDelete()
        }
        #expect(viewModel.arrivingMealID == nil)
        viewModel.mealArrived()

        #expect(viewModel.arrivedCount == 0)
        #expect(viewModel.state == .empty)
    }
}
