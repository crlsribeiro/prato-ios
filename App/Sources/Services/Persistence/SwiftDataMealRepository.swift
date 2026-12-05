import Core
import Foundation
import SwiftData

/// `MealRepository` on SwiftData. Runs on the main actor with the container's main context:
/// a day has only a few meals, so reads and writes take microseconds.
/// Every failure becomes `AppError.storageFailed`, which the screens know how to show.
@MainActor
final class SwiftDataMealRepository: MealRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    /// Saves a new meal, or replaces the one with the same id.
    func save(_ meal: MealRecord) throws {
        try perform {
            let entity: MealEntity
            if let existing = try findMeal(id: meal.id) {
                existing.update(from: meal)
                existing.items.forEach(context.delete)
                existing.items = []
                entity = existing
            } else {
                entity = MealEntity(meal)
                context.insert(entity)
            }
            entity.items = meal.items.enumerated().map { position, item in
                MealItemEntity(
                    position: position,
                    foodID: item.foodID.rawValue,
                    portionRaw: item.portion.rawValue,
                    grams: item.grams
                )
            }
        }
    }

    /// Deletes the meal and its items. Deleting an unknown id does nothing.
    func delete(id: UUID) throws {
        try perform {
            if let entity = try findMeal(id: id) {
                context.delete(entity)
            }
        }
    }

    func meals(in interval: DateInterval) throws -> [MealRecord] {
        let start = interval.start
        let end = interval.end
        // Half-open interval: a meal at exactly midnight belongs to the next day.
        let descriptor = FetchDescriptor<MealEntity>(
            predicate: #Predicate { $0.takenAt >= start && $0.takenAt < end },
            sortBy: [SortDescriptor(\.takenAt)]
        )
        do {
            return try context.fetch(descriptor).map(\.record)
        } catch {
            throw AppError.storageFailed
        }
    }

    private func findMeal(id: UUID) throws -> MealEntity? {
        var descriptor = FetchDescriptor<MealEntity>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    /// Runs a change and saves it; on any error, undoes the pending changes.
    private func perform(_ change: () throws -> Void) throws {
        do {
            try change()
            try context.save()
        } catch {
            context.rollback()
            throw AppError.storageFailed
        }
    }
}
