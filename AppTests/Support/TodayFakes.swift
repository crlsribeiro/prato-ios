import Core
import Foundation
@testable import Prato

struct Macros {
    let protein: Double
    let carbs: Double
    let fat: Double
}

/// A clock the test moves by hand.
@MainActor
final class TestClock {
    var now: Date

    init(_ now: Date) {
        self.now = now
    }

    func advance(by seconds: TimeInterval) {
        now = now.addingTimeInterval(seconds)
    }
}

/// Everything a Today test needs: São Paulo calendar, a clock, an in-memory repository.
@MainActor
final class TodayTestRig {
    let repository = InMemoryMealRepository()
    /// Changes when the person travels.
    var calendar: Calendar
    /// Saturday, 5 Dec 2026, 13:00 in São Paulo.
    let clock: TestClock

    init() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? .gmt
        self.calendar = calendar
        let start = calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 13)) ?? .distantPast
        clock = TestClock(start)
    }

    func makeViewModel(storageIsTemporary: Bool = false) -> TodayViewModel {
        let clock = clock
        return TodayViewModel(
            repository: repository,
            storageIsTemporary: storageIsTemporary,
            now: { clock.now },
            calendar: { self.calendar },
            sleep: { _ in }
        )
    }

    func date(day: Int, hour: Int, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)) ?? .distantPast
    }

    func meal(
        at date: Date,
        confidence: Confidence = .weighed,
        kcal: Double = 588,
        range: ClosedRange<Double>? = nil,
        macros: Macros = Macros(protein: 60.4, carbs: 70.6, fat: 4.6),
        foods: [FoodID] = ["rice"]
    ) -> MealRecord {
        let kcalRange = range ?? (kcal * 0.85)...(kcal * 1.15)
        return MealRecord(
            id: UUID(),
            takenAt: date,
            confidence: confidence,
            weighedGrams: confidence == .weighed ? 482 : nil,
            kcal: kcal,
            kcalLow: kcalRange.lowerBound,
            kcalHigh: kcalRange.upperBound,
            protein: macros.protein,
            carbs: macros.carbs,
            fat: macros.fat,
            items: foods.map { .init(foodID: $0, portion: .normal, grams: 482) },
            catalogVersion: "test",
            thumbnailJPEG: nil
        )
    }
}
