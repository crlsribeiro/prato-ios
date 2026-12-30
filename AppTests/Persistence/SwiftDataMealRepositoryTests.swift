import Core
import Foundation
import SwiftData
import Testing
@testable import Prato

@MainActor
@Suite("SwiftData meal repository")
struct SwiftDataMealRepositoryTests {
    private let container: ModelContainer
    private let repository: SwiftDataMealRepository
    private let calendar: Calendar

    init() throws {
        container = try PersistenceController.makeContainer(inMemory: true)
        repository = SwiftDataMealRepository(context: container.mainContext)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Sao_Paulo"))
        self.calendar = calendar
    }

    // MARK: Saving and reading

    @Test("Given a weighed meal, when it is saved, then the day returns the same record")
    func weighedRoundTrip() throws {
        let meal = try makeMeal(at: date(day: 5, hour: 12, minute: 47))

        try repository.save(meal)

        #expect(try repository.meals(in: day(5)) == [meal])
    }

    @Test("Given a photo-only meal, then it comes back without a weight")
    func photoRoundTrip() throws {
        let meal = try makeMeal(at: date(day: 5, hour: 13, minute: 0), confidence: .photo, weighedGrams: nil)

        try repository.save(meal)

        let stored = try #require(try repository.meals(in: day(5)).first)
        #expect(stored.confidence == .photo)
        #expect(stored.weighedGrams == nil)
    }

    @Test("The name, the values and the origin of an analyzed food are saved with the meal")
    func analyzedItemRoundTrip() throws {
        let items: [MealRecord.Item] = [
            .init(
                foodID: .outsideTable, portion: .large, grams: 30, name: "House sauce",
                per100g: .init(kcal: 420, protein: 1, carbs: 9, fat: 42), source: .estimated
            ),
            .init(foodID: "rice", portion: .normal, grams: 180)
        ]
        let meal = try makeMeal(at: date(day: 5, hour: 12, minute: 0), items: items)

        try repository.save(meal)

        #expect(try repository.meals(in: day(5)).first?.items == items)
    }

    @Test("Items come back in the order the user chose")
    func keepsItemOrder() throws {
        let items: [MealRecord.Item] = [
            .init(foodID: "farofa", portion: .small, grams: 40),
            .init(foodID: "rice", portion: .normal, grams: 180),
            .init(foodID: "beans-carioca", portion: .large, grams: 150),
            .init(foodID: "chicken-grilled", portion: .normal, grams: 112)
        ]
        let meal = try makeMeal(at: date(day: 5, hour: 12, minute: 0), items: items)

        try repository.save(meal)

        #expect(try repository.meals(in: day(5)).first?.items == items)
    }

    @Test("Meals of a day come oldest first")
    func sortedByTime() throws {
        let dinner = try makeMeal(at: date(day: 5, hour: 20, minute: 0))
        let lunch = try makeMeal(at: date(day: 5, hour: 12, minute: 0))
        try repository.save(dinner)
        try repository.save(lunch)

        #expect(try repository.meals(in: day(5)).map(\.id) == [lunch.id, dinner.id])
    }

    // MARK: Day boundaries (local time zone, RN16)

    @Test("A meal at 23:59 and one at 00:01 belong to different days")
    func dayBoundary() throws {
        let lateNight = try makeMeal(at: date(day: 5, hour: 23, minute: 59))
        let afterMidnight = try makeMeal(at: date(day: 6, hour: 0, minute: 1))
        try repository.save(lateNight)
        try repository.save(afterMidnight)

        #expect(try repository.meals(in: day(5)).map(\.id) == [lateNight.id])
        #expect(try repository.meals(in: day(6)).map(\.id) == [afterMidnight.id])
    }

    @Test("A meal at exactly midnight belongs to the new day")
    func midnightIsNextDay() throws {
        let midnight = try makeMeal(at: date(day: 6, hour: 0, minute: 0))
        try repository.save(midnight)

        #expect(try repository.meals(in: day(5)).isEmpty)
        #expect(try repository.meals(in: day(6)).map(\.id) == [midnight.id])
    }

    @Test("An empty day returns no meals")
    func emptyDay() throws {
        #expect(try repository.meals(in: day(5)).isEmpty)
    }

    // MARK: Deleting and replacing

    @Test("Deleting a meal also deletes its items")
    func deleteCascades() throws {
        let meal = try makeMeal(at: date(day: 5, hour: 12, minute: 0))
        try repository.save(meal)

        try repository.delete(id: meal.id)

        #expect(try repository.meals(in: day(5)).isEmpty)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<MealItemEntity>()) == 0)
    }

    @Test("Deleting an unknown meal does nothing")
    func deleteUnknown() throws {
        let meal = try makeMeal(at: date(day: 5, hour: 12, minute: 0))
        try repository.save(meal)

        try repository.delete(id: UUID())

        #expect(try repository.meals(in: day(5)) == [meal])
    }

    @Test("Saving the same meal again replaces it, with no leftover items")
    func saveReplaces() throws {
        let original = try makeMeal(at: date(day: 5, hour: 12, minute: 0))
        try repository.save(original)
        var edited = original
        edited.kcal = 700
        edited.items = [.init(foodID: "rice", portion: .large, grams: 482)]

        try repository.save(edited)

        #expect(try repository.meals(in: day(5)) == [edited])
        #expect(try container.mainContext.fetchCount(FetchDescriptor<MealItemEntity>()) == 1)
    }

    // MARK: Mapping

    @Test("Unknown stored values fall back to an estimate and a normal portion")
    func unknownRawValues() throws {
        let entity = try MealEntity(makeMeal(at: date(day: 5, hour: 12, minute: 0)))
        entity.confidenceRaw = "future-value"
        container.mainContext.insert(entity)
        entity.items = [MealItemEntity(position: 0, foodID: "rice", portionRaw: "huge", grams: 100)]
        try container.mainContext.save()

        let stored = try #require(try repository.meals(in: day(5)).first)

        #expect(stored.confidence == .photo)
        #expect(stored.items.first?.portion == .normal)
    }

    @Test("The store runs on schema version 3.0.0 (so-a-foto); the older ones stay for the migration")
    func schemaVersion() {
        #expect(SchemaV1.versionIdentifier == Schema.Version(1, 0, 0))
        #expect(SchemaV2.versionIdentifier == Schema.Version(2, 0, 0))
        #expect(SchemaV3.versionIdentifier == Schema.Version(3, 0, 0))
        #expect(SchemaV3.models.count == 2)
    }

    // MARK: Latest meals (so-foto-sem-peso, 3c)

    @Test("Latest meals come newest photo time first, limited, and a deleted meal is gone")
    func latestMeals() throws {
        let oldest = makeMeal(at: try date(day: 3, hour: 12, minute: 0))
        let middle = makeMeal(at: try date(day: 4, hour: 20, minute: 0), confidence: .photo, weighedGrams: nil)
        let newest = makeMeal(at: try date(day: 5, hour: 12, minute: 0))
        let undone = makeMeal(at: try date(day: 5, hour: 21, minute: 0), confidence: .photo, weighedGrams: nil)
        for meal in [middle, oldest, undone, newest] {
            try repository.save(meal)
        }
        try repository.delete(id: undone.id)

        #expect(try repository.latestMeals(limit: 2).map(\.id) == [newest.id, middle.id])
        #expect(try repository.latestMeals(limit: 10).map(\.id) == [newest.id, middle.id, oldest.id])
    }

    @Test("No meals: the latest list is empty")
    func latestMealsEmpty() throws {
        #expect(try repository.latestMeals(limit: 3).isEmpty)
    }

    // MARK: Diagnostics (so-foto-sem-peso, metric 2)

    @Test("Meals are counted by confidence; a deleted (undone) meal does not count")
    func countsByConfidence() throws {
        let photo = makeMeal(at: try date(day: 5, hour: 20, minute: 0), confidence: .photo, weighedGrams: nil)
        try repository.save(makeMeal(at: try date(day: 5, hour: 12, minute: 0)))
        try repository.save(makeMeal(at: try date(day: 4, hour: 12, minute: 0)))
        try repository.save(photo)
        try repository.save(makeMeal(at: try date(day: 6, hour: 20, minute: 0), confidence: .photo, weighedGrams: nil))

        try repository.delete(id: photo.id)

        #expect(try repository.mealCounts() == MealCounts(weighed: 2, photo: 1))
    }

    @Test("No meals: both counters are zero")
    func countsEmpty() throws {
        #expect(try repository.mealCounts() == MealCounts(weighed: 0, photo: 0))
    }

    // MARK: Helpers

    private func date(day: Int, hour: Int, minute: Int) throws -> Date {
        let components = DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)
        return try #require(calendar.date(from: components))
    }

    private func day(_ day: Int) throws -> DateInterval {
        try #require(calendar.dateInterval(of: .day, for: date(day: day, hour: 12, minute: 0)))
    }

    private func makeMeal(
        at takenAt: Date,
        confidence: Confidence = .weighed,
        weighedGrams: Int? = 482,
        items: [MealRecord.Item]? = nil
    ) -> MealRecord {
        MealRecord(
            id: UUID(),
            takenAt: takenAt,
            confidence: confidence,
            weighedGrams: weighedGrams,
            kcal: 585.33,
            kcalLow: 497.53,
            kcalHigh: 673.13,
            protein: 59.95,
            carbs: 71.28,
            fat: 4.88,
            items: items ?? [
                .init(foodID: "rice", portion: .normal, grams: 180.75),
                .init(foodID: "beans-carioca", portion: .normal, grams: 150.625)
            ],
            catalogVersion: "TACO-4-2011+prato-1",
            thumbnailJPEG: Data([0xFF, 0xD8, 0xFF])
        )
    }
}
