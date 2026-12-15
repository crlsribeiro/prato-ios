import Core
import Foundation
import Testing
@testable import Prato

/// Numbers of the day list: the same rounding the plate screen and the voice use (RN9).
@MainActor
@Suite("Day summary")
struct DaySummaryTests {
    private let rig = TodayTestRig()

    @Test("A weighed meal shows its calories to the nearest ten, like the plate screen")
    func weighedMealNumbers() {
        let numbers = MealNumbers(rig.meal(at: rig.date(day: 5, hour: 12), kcal: 588))

        #expect(numbers.kcal == 590)
        #expect(numbers.kcalRange == nil)
    }

    @Test("A photo meal shows its range")
    func photoMealNumbers() {
        let meal = rig.meal(at: rig.date(day: 5, hour: 12), confidence: .photo, kcal: 640, range: 518...763)

        let numbers = MealNumbers(meal)

        #expect(numbers.kcal == 640)
        #expect(numbers.kcalRange == 520...760)
    }

    @Test("The total adds the numbers shown in the rows, newest meal first")
    func totals() {
        let lunchMacros = Macros(protein: 60.4, carbs: 70.6, fat: 4.6)
        let dinnerMacros = Macros(protein: 30.2, carbs: 80.4, fat: 20.5)
        let lunch = rig.meal(at: rig.date(day: 5, hour: 12), kcal: 588, macros: lunchMacros)
        let dinner = rig.meal(at: rig.date(day: 5, hour: 20), kcal: 644, macros: dinnerMacros)

        let summary = DaySummary(meals: [lunch, dinner])

        #expect(summary.meals.map(\.id) == [dinner.id, lunch.id])
        #expect(summary.kcal == 1_230)
        #expect(summary.protein == 90)
        #expect(summary.carbs == 151)
        #expect(summary.fat == 26)
        #expect(!summary.includesEstimates)
    }

    @Test("A photo meal makes the total an estimate (~)")
    func totalWithEstimate() {
        let weighed = rig.meal(at: rig.date(day: 5, hour: 12))
        let photo = rig.meal(at: rig.date(day: 5, hour: 19), confidence: .photo, kcal: 640)

        #expect(DaySummary(meals: [weighed, photo]).includesEstimates)
    }

    @Test(
        "Total do dia com estimativa: almoço com peso 640 + jantar pela foto 450–830 dá ~1.280 kcal",
        .tags(.acceptance)
    )
    func dayTotalWithPhotoEstimate() {
        // Dado
        let lunch = rig.meal(at: rig.date(day: 5, hour: 12), kcal: 640)
        let dinner = rig.meal(at: rig.date(day: 5, hour: 20), confidence: .photo, kcal: 641.3, range: 448.91...833.69)

        // Quando
        let summary = DaySummary(meals: [lunch, dinner])

        // Então
        #expect(MealNumbers(dinner).kcalRange == 450...830)
        #expect(summary.kcal == 1_280)
        #expect(summary.includesEstimates)
    }

    @Test("Day titles: today, yesterday, or the date")
    func titles() {
        let today = rig.date(day: 5, hour: 13)

        #expect(DayTitle(day: rig.date(day: 5, hour: 0), today: today, calendar: rig.calendar) == .today)
        #expect(DayTitle(day: rig.date(day: 4, hour: 0), today: today, calendar: rig.calendar) == .yesterday)
        let firstOfMonth = DayTitle(day: rig.date(day: 1, hour: 9), today: today, calendar: rig.calendar)
        #expect(firstOfMonth == .date(rig.date(day: 1, hour: 0)))
    }
}
