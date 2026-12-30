import Core
import Foundation
import SwiftData
import Testing
@testable import Prato

/// Stores written by older versions open with schema 3.0.0 and keep every meal (2a-05, B1, so-a-foto).
@MainActor
@Suite("Schema migration to V3", .serialized)
struct SchemaMigrationTests {
    @Test("A V1 meal with 2 items survives the migration and reads as skipped")
    func migratesV1Store() throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("prato-migration-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("meals.store")
        let mealID = UUID()
        let takenAt = Date(timeIntervalSince1970: 1_797_090_420)

        try writeV1Meal(id: mealID, takenAt: takenAt, at: url)

        let container = try PersistenceController.makeContainer(url: url)
        let repository = SwiftDataMealRepository(context: container.mainContext)
        let interval = DateInterval(start: takenAt.addingTimeInterval(-60), duration: 120)
        let meal = try #require(try repository.meals(in: interval).first)
        #expect(meal.id == mealID)
        #expect(meal.kcal == 640)
        #expect(meal.items.map(\.foodID) == ["rice", "beans-carioca"])
        #expect(meal.thumbnailJPEG == Data([0xFF, 0xD8, 0xFF]))
        #expect(try repository.healthSync(for: mealID) == .skipped)
        let entity = try #require(try container.mainContext.fetch(FetchDescriptor<MealEntity>()).first)
        #expect(entity.healthSyncRaw == nil)
        #expect(entity.healthSyncChangedAt == nil)
    }

    @Test("V2 meals keep every number, with and without weight, and their Apple Health state")
    func migratesV2Store() throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("prato-migration-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("meals.store")
        let takenAt = Date(timeIntervalSince1970: 1_797_090_420)
        let weighed = Self.meal(at: takenAt, weighedGrams: 482)
        let photo = Self.meal(at: takenAt.addingTimeInterval(60), weighedGrams: nil)

        try writeV2Meals([weighed, photo], syncedAt: takenAt, at: url)

        let container = try PersistenceController.makeContainer(url: url)
        let repository = SwiftDataMealRepository(context: container.mainContext)
        let meals = try repository.meals(in: DateInterval(start: takenAt, duration: 120))
        #expect(meals == [weighed, photo])
        #expect(meals.flatMap(\.items).allSatisfy { $0.name == nil && $0.per100g == nil && $0.source == nil })
        #expect(try repository.healthSync(for: weighed.id) == .synced)
        #expect(try repository.meals(withHealthSync: .synced).map(\.changedAt) == [takenAt, takenAt])

        // An old meal can be saved again, and new meals live next to the old ones.
        try repository.save(weighed)
        #expect(try repository.meals(in: DateInterval(start: takenAt, duration: 120)) == [weighed, photo])
    }

    @Test("The plan goes from 1.0.0 to 3.0.0 with lightweight stages")
    func planShape() {
        #expect(PratoMigrationPlan.schemas.map { $0.versionIdentifier } == [
            Schema.Version(1, 0, 0), Schema.Version(2, 0, 0), Schema.Version(3, 0, 0)
        ])
        #expect(PratoMigrationPlan.stages.count == 2)
    }

    private static func meal(at takenAt: Date, weighedGrams: Int?) -> MealRecord {
        MealRecord(
            id: UUID(),
            takenAt: takenAt,
            confidence: weighedGrams == nil ? .photo : .weighed,
            weighedGrams: weighedGrams,
            kcal: 640.25,
            kcalLow: 544,
            kcalHigh: 736,
            protein: 38,
            carbs: 72,
            fat: 21,
            items: [
                .init(foodID: "rice", portion: .large, grams: 200),
                .init(foodID: "beans-carioca", portion: .small, grams: 282)
            ],
            catalogVersion: "TACO-4-2011+prato-1",
            thumbnailJPEG: Data([0xFF, 0xD8, 0xFF])
        )
    }

    /// Writes the meals with schema V2 only, as the app did before so-a-foto.
    private func writeV2Meals(_ meals: [MealRecord], syncedAt: Date, at url: URL) throws {
        let schema = Schema(versionedSchema: SchemaV2.self)
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        let context = ModelContext(try ModelContainer(for: schema, configurations: configuration))
        for meal in meals {
            let entity = SchemaV2.MealEntity(
                id: meal.id,
                takenAt: meal.takenAt,
                confidenceRaw: meal.confidence.rawValue,
                weighedGrams: meal.weighedGrams,
                kcal: meal.kcal,
                kcalLow: meal.kcalLow,
                kcalHigh: meal.kcalHigh,
                protein: meal.protein,
                carbs: meal.carbs,
                fat: meal.fat,
                catalogVersion: meal.catalogVersion,
                thumbnailJPEG: meal.thumbnailJPEG
            )
            entity.healthSyncRaw = HealthSyncState.synced.rawValue
            entity.healthSyncChangedAt = syncedAt
            context.insert(entity)
            entity.items = meal.items.enumerated().map { position, item in
                SchemaV2.MealItemEntity(
                    position: position,
                    foodID: item.foodID.rawValue,
                    portionRaw: item.portion.rawValue,
                    grams: item.grams
                )
            }
        }
        try context.save()
    }

    /// Writes one meal exactly as slice 1a did, with schema V1 only.
    private func writeV1Meal(id: UUID, takenAt: Date, at url: URL) throws {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: configuration)
        let context = ModelContext(container)
        let meal = SchemaV1.MealEntity(
            id: id,
            takenAt: takenAt,
            confidenceRaw: "weighed",
            weighedGrams: 482,
            kcal: 640,
            kcalLow: 544,
            kcalHigh: 736,
            protein: 38,
            carbs: 72,
            fat: 21,
            catalogVersion: "TACO-4-2011+prato-1",
            thumbnailJPEG: Data([0xFF, 0xD8, 0xFF])
        )
        context.insert(meal)
        meal.items = [
            SchemaV1.MealItemEntity(position: 0, foodID: "rice", portionRaw: "normal", grams: 200),
            SchemaV1.MealItemEntity(position: 1, foodID: "beans-carioca", portionRaw: "normal", grams: 282)
        ]
        try context.save()
    }
}
