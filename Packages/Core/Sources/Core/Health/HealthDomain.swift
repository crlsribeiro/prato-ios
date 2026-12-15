import Foundation

/// The four values the app writes to Apple Health (RN4).
/// The app target maps each case to a HealthKit quantity type.
public enum HealthNutrient: String, Sendable, CaseIterable, Hashable {
    case energy
    case protein
    case carbs
    case fat
}

/// Write permission for one nutrient, as the system reports it.
public enum HealthWriteStatus: Sendable, Equatable {
    case notDetermined
    case denied
    case authorized
}

/// What the app may write to Apple Health right now.
public enum HealthAccess: Sendable, Equatable, Hashable {
    /// Apple Health is not available on this iPhone (RN6).
    case unavailable
    /// The user was never asked (RN2).
    case notDetermined
    /// No nutrient may be written.
    case denied
    /// At least one nutrient may be written. Never empty (see `make`).
    case authorized(Set<HealthNutrient>)

    /// Builds the access from the per-type write status (H3).
    /// All not determined → `notDetermined`; none authorized → `denied`; otherwise the authorized subset.
    public static func make(isAvailable: Bool, statuses: [HealthNutrient: HealthWriteStatus]) -> HealthAccess {
        guard isAvailable else { return .unavailable }
        let all = HealthNutrient.allCases.map { statuses[$0] ?? .notDetermined }
        let authorized = Set(HealthNutrient.allCases.filter { statuses[$0] == .authorized })
        if !authorized.isEmpty { return .authorized(authorized) }
        if all.allSatisfy({ $0 == .notDetermined }) { return .notDetermined }
        return .denied
    }

    /// Nutrients the app may write; empty unless authorized.
    public var writableNutrients: Set<HealthNutrient> {
        if case let .authorized(nutrients) = self { return nutrients }
        return []
    }

    /// The user turned on only some of the four types.
    public var isPartial: Bool {
        if case let .authorized(nutrients) = self { return nutrients.count < HealthNutrient.allCases.count }
        return false
    }
}

/// Where a meal is in its trip to Apple Health (RN10). The raw value is stored with the meal.
public enum HealthSyncState: String, Sendable, CaseIterable {
    /// Waiting for the undo window or for a new try.
    case pending
    /// Written to Apple Health.
    case synced
    /// Not written (denied, unavailable, older than slice 2 or abandoned).
    case skipped

    /// Reads a stored value. `nil` (meal from before slice 2) or an unknown value is `skipped`:
    /// nothing is written to Apple Health without a decision.
    public init(storedValue: String?) {
        self = storedValue.flatMap(HealthSyncState.init(rawValue:)) ?? .skipped
    }
}

/// What goes to Apple Health for one meal (RN8).
public struct HealthMealEntry: Equatable, Sendable {
    public var id: UUID
    /// Start and end of the samples: the photo time (D12).
    public var date: Date
    /// Food names joined for `HKMetadataKeyFoodType`.
    public var foodName: String
    public var values: [HealthNutrient: Double]
    /// Written as app metadata so a future reader knows the meal was an estimate (RN9, S6).
    public var confidence: Confidence
    /// Photo-only meals: the kcal range, not rounded. `nil` for weighed meals.
    public var kcalRange: ClosedRange<Double>?

    public init(
        id: UUID,
        date: Date,
        foodName: String,
        values: [HealthNutrient: Double],
        confidence: Confidence = .weighed,
        kcalRange: ClosedRange<Double>? = nil
    ) {
        self.id = id
        self.date = date
        self.foodName = foodName
        self.values = values
        self.confidence = confidence
        self.kcalRange = kcalRange
    }

    /// Uses the saved snapshot (D7). `kcal` is already the central value for photo-only meals.
    /// - Parameter foodNames: localized names of the meal items, in order.
    public init(meal: MealRecord, foodNames: [String]) {
        self.init(
            id: meal.id,
            date: meal.takenAt,
            foodName: HealthFoodName.make(from: foodNames),
            values: [.energy: meal.kcal, .protein: meal.protein, .carbs: meal.carbs, .fat: meal.fat],
            confidence: meal.confidence,
            kcalRange: meal.confidence == .photo ? meal.kcalLow...meal.kcalHigh : nil
        )
    }
}

/// Errors from the Apple Health adapter, without HealthKit types.
public enum HealthStoreError: Error, Sendable, Equatable {
    /// Denied or not determined for what was asked.
    case notAuthorized
    /// Apple Health is unavailable or restricted.
    case unavailable
    /// Anything else, including a locked iPhone. Worth trying again later.
    case failed
}

/// Local counters for the Diagnostics section (RN19). Never sent anywhere.
public struct HealthCounters: Equatable, Sendable, Codable {
    public var granted: Int
    public var denied: Int
    public var written: Int
    public var writeFailed: Int
    public var deleted: Int
    public var backfilled: Int

    public init(granted: Int = 0, denied: Int = 0, written: Int = 0, writeFailed: Int = 0, deleted: Int = 0,
                backfilled: Int = 0) {
        self.granted = granted
        self.denied = denied
        self.written = written
        self.writeFailed = writeFailed
        self.deleted = deleted
        self.backfilled = backfilled
    }
}
