import Core
import Foundation
import SwiftData

/// `MealRepository` on SwiftData. Runs on the main actor with the container's main context:
/// a day has only a few meals, so reads and writes take microseconds.
/// Every failure becomes `AppError.storageFailed`, which the screens know how to show.
/// It also keeps the Apple Health sync state of each meal (`HealthSyncLedger`, H6).
/// Saved meals by confidence, for the Diagnostics section (metric 2 of so-foto-sem-peso).
struct MealCounts: Equatable, Sendable {
    let weighed: Int
    let photo: Int
}

@MainActor
final class SwiftDataMealRepository: MealRepository, HealthSyncLedger {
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

    /// In a context of its own, with a single save. If it fails, that context is thrown away and the main one
    /// never saw the change: after a `rollback()` its first fetch comes back empty, as if the meals were gone.
    /// One by one because a batch delete (`delete(model:)`) does not follow the cascade to the items.
    func deleteAll() throws {
        let work = ModelContext(context.container)
        work.autosaveEnabled = false
        do {
            try work.fetch(FetchDescriptor<MealEntity>()).forEach(work.delete)
            try work.save()
        } catch {
            throw AppError.storageFailed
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

    /// Newest photo time first; uses the `takenAt` index and reads at most `limit` rows.
    func latestMeals(limit: Int) throws -> [MealRecord] {
        var descriptor = FetchDescriptor<MealEntity>(sortBy: [SortDescriptor(\.takenAt, order: .reverse)])
        descriptor.fetchLimit = limit
        do {
            return try context.fetch(descriptor).map(\.record)
        } catch {
            throw AppError.storageFailed
        }
    }

    /// Diagnostics (S9): meals saved now, by confidence. Undone or deleted meals are gone, so they do not count.
    func mealCounts() throws -> MealCounts {
        let weighed = Confidence.weighed.rawValue
        let photo = Confidence.photo.rawValue
        do {
            return MealCounts(
                weighed: try context.fetchCount(FetchDescriptor<MealEntity>(
                    predicate: #Predicate { $0.confidenceRaw == weighed }
                )),
                photo: try context.fetchCount(FetchDescriptor<MealEntity>(
                    predicate: #Predicate { $0.confidenceRaw == photo }
                ))
            )
        } catch {
            throw AppError.storageFailed
        }
    }

    // MARK: HealthSyncLedger

    func healthSync(for mealID: UUID) throws -> HealthSyncState? {
        do {
            return try findMeal(id: mealID).map { HealthSyncState(storedValue: $0.healthSyncRaw) }
        } catch {
            throw AppError.storageFailed
        }
    }

    /// Setting the state of a meal that no longer exists does nothing.
    func setHealthSync(_ state: HealthSyncState, for mealID: UUID, at date: Date) throws {
        try perform {
            guard let entity = try findMeal(id: mealID) else { return }
            entity.healthSyncRaw = state.rawValue
            entity.healthSyncChangedAt = date
        }
    }

    /// Only meals explicitly in `state`: slice 1a meals (`nil`) are never listed, not even as skipped.
    func meals(withHealthSync state: HealthSyncState) throws -> [HealthSyncedMeal] {
        let raw: String? = state.rawValue
        let descriptor = FetchDescriptor<MealEntity>(predicate: #Predicate { $0.healthSyncRaw == raw })
        do {
            return try context.fetch(descriptor)
                .map { HealthSyncedMeal(meal: $0.record, changedAt: $0.healthSyncChangedAt ?? $0.takenAt) }
                .sorted { $0.changedAt < $1.changedAt }
        } catch {
            throw AppError.storageFailed
        }
    }

    func mealIDs(withHealthSync state: HealthSyncState) throws -> [UUID] {
        let raw: String? = state.rawValue
        var descriptor = FetchDescriptor<MealEntity>(predicate: #Predicate { $0.healthSyncRaw == raw })
        descriptor.propertiesToFetch = [\.id]
        do {
            return try context.fetch(descriptor).map(\.id)
        } catch {
            throw AppError.storageFailed
        }
    }

    // MARK: Private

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
