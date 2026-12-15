import Core
import Foundation

/// The numbers a meal row shows: the same rounding as the plate screen and the voice (RN9).
struct MealNumbers: Equatable {
    /// Calories to the nearest ten (the center of the range for photo estimates).
    let kcal: Int
    /// Only for photo estimates.
    let kcalRange: ClosedRange<Int>?
    let protein: Int
    let carbs: Int
    let fat: Int

    init(_ meal: MealRecord) {
        kcal = Self.nearestTen(meal.kcal)
        kcalRange = meal.confidence == .photo
            ? Self.nearestTen(meal.kcalLow)...Self.nearestTen(meal.kcalHigh)
            : nil
        protein = Int(meal.protein.rounded())
        carbs = Int(meal.carbs.rounded())
        fat = Int(meal.fat.rounded())
    }

    static func nearestTen(_ value: Double) -> Int {
        Int((value / 10).rounded()) * 10
    }
}

/// One day of the list: meals newest first and totals that add up what the rows show.
struct DaySummary: Equatable, Sendable {
    let meals: [MealRecord]
    let kcal: Int
    let protein: Int
    let carbs: Int
    let fat: Int
    /// Any photo-only meal makes the total an estimate ("~" and "inclui estimativas pela foto").
    let includesEstimates: Bool

    init(meals: [MealRecord]) {
        self.meals = meals.sorted { $0.takenAt > $1.takenAt }
        let numbers = meals.map(MealNumbers.init)
        kcal = numbers.reduce(0) { $0 + $1.kcal }
        protein = numbers.reduce(0) { $0 + $1.protein }
        carbs = numbers.reduce(0) { $0 + $1.carbs }
        fat = numbers.reduce(0) { $0 + $1.fat }
        includesEstimates = meals.contains { $0.confidence == .photo }
    }
}

/// Today's total for the camera pill: "Hoje · 1.280 kcal" or "Hoje · ~1.280 kcal".
struct DayTotal: Equatable, Sendable {
    let kcal: Int
    /// At least one photo-only meal today.
    let isApproximate: Bool
}

/// Title of the day bar: "Hoje", "Ontem" or the date.
enum DayTitle: Equatable {
    case today
    case yesterday
    case date(Date)

    init(day: Date, today: Date, calendar: Calendar) {
        if calendar.isDate(day, inSameDayAs: today) {
            self = .today
        } else if let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
                  calendar.isDate(day, inSameDayAs: yesterday) {
            self = .yesterday
        } else {
            self = .date(calendar.startOfDay(for: day))
        }
    }
}
