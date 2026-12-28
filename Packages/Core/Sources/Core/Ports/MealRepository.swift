import Foundation

/// Where confirmed meals live. The SwiftData implementation stays in the app target,
/// because Core must build on Linux.
@MainActor
public protocol MealRepository: AnyObject {
    func save(_ meal: MealRecord) throws
    func delete(id: UUID) throws
    /// Deletes every meal, with its foods and thumbnail, in one step: if it throws, nothing was deleted.
    func deleteAll() throws
    /// Meals whose `takenAt` falls inside `interval`, oldest first.
    func meals(in interval: DateInterval) throws -> [MealRecord]
    /// The `limit` most recent meals by `takenAt`, newest first (weight habit, 3c).
    func latestMeals(limit: Int) throws -> [MealRecord]
}
