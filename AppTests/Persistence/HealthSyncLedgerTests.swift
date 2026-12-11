import Core
import Foundation
import SwiftData
import Testing
@testable import Prato

/// The sync state of each meal, kept next to the meal in SwiftData (H6, 2a-05).
@MainActor
@Suite("SwiftData health sync ledger")
struct HealthSyncLedgerTests {
    private let container: ModelContainer
    private let repository: SwiftDataMealRepository
    private let base = Date(timeIntervalSince1970: 1_797_090_420)

    init() throws {
        container = try PersistenceController.makeContainer(inMemory: true)
        repository = SwiftDataMealRepository(context: container.mainContext)
    }

    @Test("A state set on a meal is read back")
    func roundTrip() throws {
        let meal = makeMeal(minutes: 0)
        try repository.save(meal)

        try repository.setHealthSync(.pending, for: meal.id, at: base)
        #expect(try repository.healthSync(for: meal.id) == .pending)

        try repository.setHealthSync(.synced, for: meal.id, at: base.addingTimeInterval(5))
        #expect(try repository.healthSync(for: meal.id) == .synced)
    }

    @Test("A saved meal with no state yet reads as skipped")
    func noStateIsSkipped() throws {
        let meal = makeMeal(minutes: 0)
        try repository.save(meal)

        #expect(try repository.healthSync(for: meal.id) == .skipped)
    }

    @Test("An unknown meal has no state")
    func unknownMeal() throws {
        #expect(try repository.healthSync(for: UUID()) == nil)
        try repository.setHealthSync(.synced, for: UUID(), at: base)
    }

    @Test("Meals in a state come with the moment of the change, oldest change first")
    func mealsInState() throws {
        let first = makeMeal(minutes: 0)
        let second = makeMeal(minutes: 10)
        let synced = makeMeal(minutes: 20)
        for meal in [first, second, synced] {
            try repository.save(meal)
        }
        try repository.setHealthSync(.pending, for: second.id, at: base.addingTimeInterval(100))
        try repository.setHealthSync(.pending, for: first.id, at: base.addingTimeInterval(200))
        try repository.setHealthSync(.synced, for: synced.id, at: base)

        let pending = try repository.meals(withHealthSync: .pending)

        #expect(pending.map(\.meal.id) == [second.id, first.id])
        #expect(pending.map(\.changedAt) == [base.addingTimeInterval(100), base.addingTimeInterval(200)])
        #expect(try repository.meals(withHealthSync: .synced).map(\.meal) == [synced])
    }

    @Test("Skipped lists only meals explicitly marked, not slice 1a meals (open question 2)")
    func skippedIsExplicit() throws {
        let old = makeMeal(minutes: 0)
        let denied = makeMeal(minutes: 5)
        try repository.save(old)
        try repository.save(denied)
        try repository.setHealthSync(.skipped, for: denied.id, at: base)

        #expect(try repository.meals(withHealthSync: .skipped).map(\.meal.id) == [denied.id])
    }

    @Test("Saving the meal again keeps its sync state")
    func saveKeepsState() throws {
        let meal = makeMeal(minutes: 0)
        try repository.save(meal)
        try repository.setHealthSync(.synced, for: meal.id, at: base)

        try repository.save(meal)

        #expect(try repository.healthSync(for: meal.id) == .synced)
    }

    @Test("Deleting the meal deletes its state")
    func deleteRemovesState() throws {
        let meal = makeMeal(minutes: 0)
        try repository.save(meal)
        try repository.setHealthSync(.pending, for: meal.id, at: base)

        try repository.delete(id: meal.id)

        #expect(try repository.healthSync(for: meal.id) == nil)
        #expect(try repository.meals(withHealthSync: .pending).isEmpty)
    }

    private func makeMeal(minutes: Double) -> MealRecord {
        MealRecord(
            id: UUID(),
            takenAt: base.addingTimeInterval(minutes * 60),
            confidence: .weighed,
            weighedGrams: 482,
            kcal: 640,
            kcalLow: 544,
            kcalHigh: 736,
            protein: 38,
            carbs: 72,
            fat: 21,
            items: [.init(foodID: "rice", portion: .normal, grams: 482)],
            catalogVersion: "test"
        )
    }
}
