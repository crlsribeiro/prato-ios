import Core
import Foundation
import SwiftData
import Testing
@testable import Prato

/// `deleteAll` on a real store on disk (login, PR 2a): items, thumbnails, a failed save and many meals.
@MainActor
@Suite("SwiftData · Delete every meal")
final class DeleteAllMealsTests {
    private let folder: URL
    private var storeURL: URL { folder.appendingPathComponent("prato.store") }

    init() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("prato-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: folder)
    }

    @Test("As refeições, os alimentos e as miniaturas saem do disco", .tags(.acceptance))
    func leavesNothingOnDisk() throws {
        try fill(count: 3, thumbnail: largeThumbnail)
        #expect(try externalFiles().count == 3)

        try withStore { try SwiftDataMealRepository(context: $0).deleteAll() }

        try withStore { context in
            let meals = try context.fetchCount(FetchDescriptor<MealEntity>())
            let items = try context.fetchCount(FetchDescriptor<MealItemEntity>())
            #expect(meals == 0)
            #expect(items == 0)
        }
        #expect(try externalFiles().isEmpty)
    }

    @Test("When the save fails, every meal is still there")
    func allOrNothing() throws {
        try fill(count: 3, thumbnail: nil)
        let schema = Schema(versionedSchema: SchemaV2.self)
        let readOnly = ModelConfiguration(schema: schema, url: storeURL, allowsSave: false, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: readOnly)
        let repository = SwiftDataMealRepository(context: container.mainContext)

        #expect(throws: AppError.storageFailed) { try repository.deleteAll() }

        // The very first read after the failure: that is what the day list would show.
        #expect(try repository.latestMeals(limit: 10).map(\.items.count) == [2, 2, 2])
    }

    @Test("Meals already on screen are gone from the next read, and a new one can be saved")
    func readAgainAfterDeleting() throws {
        try fill(count: 3, thumbnail: nil)
        let container = try open()
        let repository = SwiftDataMealRepository(context: container.mainContext)
        let shown = try repository.latestMeals(limit: 10)
        #expect(shown.count == 3)

        try repository.deleteAll()

        #expect(try repository.latestMeals(limit: 10).isEmpty)
        #expect(try repository.healthSync(for: shown[0].id) == nil)
        #expect(try repository.mealCounts() == MealCounts(weighed: 0, photo: 0))
        let meal = makeMeal(9, thumbnail: nil)
        try repository.save(meal)
        #expect(try repository.latestMeals(limit: 10) == [meal])
    }

    @Test("Without meals it does nothing, and a new meal can be saved after")
    func emptyThenSave() throws {
        let container = try open()
        let repository = SwiftDataMealRepository(context: container.mainContext)
        try repository.deleteAll()

        let meal = makeMeal(0, thumbnail: nil)
        try repository.save(meal)

        #expect(try repository.latestMeals(limit: 10) == [meal])
    }

    @Test("2.000 meals leave in one go, in a reasonable time")
    func manyMeals() throws {
        try fill(count: 2_000, thumbnail: Data(repeating: 7, count: 8_000))
        let container = try open()
        let repository = SwiftDataMealRepository(context: container.mainContext)
        #expect(try repository.mealIDs(withHealthSync: .synced).count == 2_000)

        let elapsed = try ContinuousClock().measure { try repository.deleteAll() }

        #expect(try repository.latestMeals(limit: 1).isEmpty)
        // Generous for a slow CI machine; the point is to notice if it ever becomes minutes.
        #expect(elapsed < .seconds(30))
    }

    @Test("The ids by state do not include meals without a state")
    func idsByState() throws {
        let container = try open()
        let repository = SwiftDataMealRepository(context: container.mainContext)
        let synced = makeMeal(0, thumbnail: nil)
        let old = makeMeal(1, thumbnail: nil)
        try repository.save(synced)
        try repository.save(old)
        try repository.setHealthSync(.synced, for: synced.id, at: synced.takenAt)

        #expect(try repository.mealIDs(withHealthSync: .synced) == [synced.id])
        #expect(try repository.mealIDs(withHealthSync: .skipped).isEmpty)
    }

    // MARK: Store

    /// Big enough for the store to keep it in its own file.
    private var largeThumbnail: Data { Data((0..<400_000).map { UInt8(truncatingIfNeeded: $0 &* 31) }) }

    private func open() throws -> ModelContainer {
        try PersistenceController.makeContainer(url: storeURL)
    }

    /// Opens the store, as a launch does, and closes it at the end.
    private func withStore(_ body: (ModelContext) throws -> Void) throws {
        try autoreleasepool {
            let container = try open()
            try body(container.mainContext)
        }
    }

    private func fill(count: Int, thumbnail: Data?) throws {
        try withStore { context in
            for index in 0..<count {
                let meal = makeMeal(index, thumbnail: thumbnail)
                let entity = MealEntity(meal)
                entity.healthSyncRaw = HealthSyncState.synced.rawValue
                context.insert(entity)
                entity.items = meal.items.enumerated().map { position, item in
                    MealItemEntity(
                        position: position,
                        foodID: item.foodID.rawValue,
                        portionRaw: item.portion.rawValue,
                        grams: item.grams
                    )
                }
            }
            try context.save()
        }
    }

    /// Files that the store keeps beside the database (`.prato_SUPPORT/_EXTERNAL_DATA`).
    private func externalFiles() throws -> [String] {
        try FileManager.default.subpathsOfDirectory(atPath: folder.path)
            .filter { $0.contains("_EXTERNAL_DATA/") }
    }

    private func makeMeal(_ index: Int, thumbnail: Data?) -> MealRecord {
        MealRecord(
            id: UUID(),
            takenAt: Date(timeIntervalSince1970: 1_797_090_420 + Double(index) * 60),
            confidence: .weighed,
            weighedGrams: 482,
            kcal: 640,
            kcalLow: 544,
            kcalHigh: 736,
            protein: 38,
            carbs: 72,
            fat: 21,
            items: [
                .init(foodID: "rice", portion: .normal, grams: 300),
                .init(foodID: "beans-carioca", portion: .normal, grams: 182)
            ],
            catalogVersion: "test",
            thumbnailJPEG: thumbnail
        )
    }
}
