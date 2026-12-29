import Foundation

/// The name of a meal by its time (RN29).
public enum MealMoment: String, CaseIterable, Sendable {
    case breakfast
    case lunch
    case snack
    case dinner
    /// Outside those times it is only "refeição".
    case meal

    public init(at date: Date, calendar: Calendar) {
        switch calendar.component(.hour, from: date) {
        case 5 ..< 11: self = .breakfast
        case 11 ..< 15: self = .lunch
        case 15 ..< 18: self = .snack
        case 18 ..< 24: self = .dinner
        default: self = .meal
        }
    }
}
