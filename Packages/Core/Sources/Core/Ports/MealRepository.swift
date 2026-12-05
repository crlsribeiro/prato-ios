import Foundation

/// Where confirmed meals live. The SwiftData implementation stays in the app target,
/// because Core must build on Linux.
@MainActor
public protocol MealRepository: AnyObject {
    func save(_ meal: MealRecord) throws
    func delete(id: UUID) throws
    /// Meals whose `takenAt` falls inside `interval`, oldest first.
    func meals(in interval: DateInterval) throws -> [MealRecord]
}
