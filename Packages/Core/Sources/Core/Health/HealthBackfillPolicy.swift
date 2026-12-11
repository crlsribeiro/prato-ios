import Foundation

/// "Religou? Completei a semana" (slice 2c, RN16). Pure, tested on Linux (H10).
public enum HealthBackfillPolicy {
    /// How many calendar days, today included, are completed when Apple Health is turned back on.
    public static let days = 7

    /// The user had said no and now some nutrient may be written.
    /// Unknown, never asked, unavailable or already on do not complete anything:
    /// only a denied → on change means meals were skipped because of the user's choice.
    public static func shouldBackfill(lastKnown: HealthAccess?, current: HealthAccess) -> Bool {
        lastKnown == .denied && !current.writableNutrients.isEmpty
    }

    /// Local midnight `days - 1` days before today.
    public static func windowStart(now: Date, calendar: Calendar) -> Date {
        let today = calendar.startOfDay(for: now)
        return calendar.date(byAdding: .day, value: -(days - 1), to: today) ?? today
    }

    /// Skipped meals with the photo inside the week, oldest photo first.
    public static func candidates(skipped: [MealRecord], now: Date, calendar: Calendar) -> [MealRecord] {
        let start = windowStart(now: now, calendar: calendar)
        return skipped
            .filter { $0.takenAt >= start }
            .sorted { $0.takenAt < $1.takenAt }
    }
}

public extension HealthAccess {
    /// Stable text kept between launches to notice the denied → on change (2c).
    var storedValue: String {
        switch self {
        case .unavailable: "unavailable"
        case .notDetermined: "notDetermined"
        case .denied: "denied"
        case let .authorized(nutrients): "authorized:" + nutrients.map(\.rawValue).sorted().joined(separator: ",")
        }
    }

    /// `nil` when nothing was stored or the value is unknown.
    init?(storedValue: String?) {
        switch storedValue {
        case "unavailable": self = .unavailable
        case "notDetermined": self = .notDetermined
        case "denied": self = .denied
        case let value? where value.hasPrefix("authorized:"):
            let names = value.dropFirst("authorized:".count).split(separator: ",")
            let nutrients = names.compactMap { HealthNutrient(rawValue: String($0)) }
            guard !nutrients.isEmpty, nutrients.count == names.count else { return nil }
            self = .authorized(Set(nutrients))
        default: return nil
        }
    }
}
