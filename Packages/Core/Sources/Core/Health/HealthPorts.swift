import Foundation

/// Apple Health, seen from the rules. The HealthKit adapter lives in the app target (H1),
/// because Core must build on Linux.
public protocol HealthStore: Sendable {
    /// Current write status; never shows any UI.
    func access() async -> HealthAccess
    /// Shows the system sheet if the user never answered, then returns the status. Never throws.
    func requestAccess() async -> HealthAccess
    /// Writes the meal with only `nutrients` (the authorized subset).
    /// A later call with the same meal id and a greater `version` replaces the earlier one (H4).
    func save(_ entry: HealthMealEntry, nutrients: Set<HealthNutrient>, version: Int64) async throws(HealthStoreError)
    /// Deletes the meals and their values with these ids, and nothing else. Deleting what does not exist
    /// is not an error. If it throws, some may be gone: asking again is safe.
    func deleteMeals(ids: [UUID]) async throws(HealthStoreError)
}

extension HealthStore {
    public func deleteMeal(id: UUID) async throws(HealthStoreError) {
        try await deleteMeals(ids: [id])
    }
}

/// A meal waiting in a given sync state, with the moment it entered that state.
public struct HealthSyncedMeal: Equatable, Sendable {
    public var meal: MealRecord
    public var changedAt: Date

    public init(meal: MealRecord, changedAt: Date) {
        self.meal = meal
        self.changedAt = changedAt
    }
}

/// Where the sync state of each meal is kept (H6). Implemented by the SwiftData repository.
@MainActor
public protocol HealthSyncLedger: AnyObject {
    /// `nil` when the meal does not exist.
    func healthSync(for mealID: UUID) throws -> HealthSyncState?
    func setHealthSync(_ state: HealthSyncState, for mealID: UUID, at date: Date) throws
    /// Meals in `state`, oldest change first.
    func meals(withHealthSync state: HealthSyncState) throws -> [HealthSyncedMeal]
    /// Only the ids of the meals in `state`, without loading foods and thumbnails.
    func mealIDs(withHealthSync state: HealthSyncState) throws -> [UUID]
}
