import Core
import Foundation
@testable import Prato

/// Apple Health in memory, with programmable answers and a record of every call.
/// It models the HealthKit replacement by sync id (H4): a save with the same meal id and a
/// greater version replaces the earlier one, so "no duplicates" can be checked.
@MainActor
final class FakeHealthStore: HealthStore {
    struct SaveCall: Equatable {
        let entry: HealthMealEntry
        let nutrients: Set<HealthNutrient>
        let version: Int64
    }

    struct StoredMeal: Equatable {
        let entry: HealthMealEntry
        let nutrients: Set<HealthNutrient>
        let version: Int64
    }

    var currentAccess: HealthAccess
    /// What the system sheet answers.
    var accessAfterRequest: HealthAccess
    var saveError: HealthStoreError?
    /// Meals whose save or delete fails with `.failed` (partial errors).
    var failingMealIDs: Set<UUID> = []
    var deleteError: HealthStoreError?
    /// Runs inside `save`, before it returns (for "delete while writing").
    var onSave: (() -> Void)?
    /// Runs while the system sheet is "open" (for what the screen shows meanwhile).
    var onRequest: (() -> Void)?

    private(set) var requestCount = 0
    private(set) var saveCalls: [SaveCall] = []
    private(set) var deleteCalls: [UUID] = []
    private(set) var deleteRequests = 0
    /// What Apple Health holds now, by meal id.
    private(set) var meals: [UUID: StoredMeal] = [:]

    init(access: HealthAccess = .authorized(Set(HealthNutrient.allCases)), afterRequest: HealthAccess? = nil) {
        currentAccess = access
        accessAfterRequest = afterRequest ?? access
    }

    func access() async -> HealthAccess {
        currentAccess
    }

    func requestAccess() async -> HealthAccess {
        requestCount += 1
        onRequest?()
        if currentAccess == .notDetermined {
            currentAccess = accessAfterRequest
        }
        return currentAccess
    }

    func save(_ entry: HealthMealEntry, nutrients: Set<HealthNutrient>, version: Int64) async throws(HealthStoreError) {
        saveCalls.append(SaveCall(entry: entry, nutrients: nutrients, version: version))
        onSave?()
        if let saveError { throw saveError }
        if failingMealIDs.contains(entry.id) { throw .failed }
        if let existing = meals[entry.id], existing.version >= version { return }
        meals[entry.id] = StoredMeal(entry: entry, nutrients: nutrients, version: version)
    }

    func deleteMeals(ids: [UUID]) async throws(HealthStoreError) {
        deleteRequests += 1
        deleteCalls += ids
        if let deleteError { throw deleteError }
        if ids.contains(where: failingMealIDs.contains) { throw .failed }
        for id in ids { meals[id] = nil }
    }
}

/// UserDefaults that start empty for each test.
enum TestDefaults {
    static func make() -> UserDefaults {
        let name = "prato-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name) ?? .standard
        defaults.removePersistentDomain(forName: name)
        return defaults
    }
}

/// Coordinator + fake Apple Health + in-memory repository (also the ledger) + test clock.
@MainActor
final class HealthTestRig {
    let store: FakeHealthStore
    let repository = InMemoryMealRepository()
    let defaults = TestDefaults.make()
    let preferences: HealthSyncPreferences
    /// Saturday, 12 Dec 2026, 12:47:30 in São Paulo.
    let clock = TestClock(Date(timeIntervalSince1970: 1_797_090_450))
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? .gmt
        return calendar
    }()

    init(access: HealthAccess = .authorized(Set(HealthNutrient.allCases)), afterRequest: HealthAccess? = nil) {
        store = FakeHealthStore(access: access, afterRequest: afterRequest)
        preferences = HealthSyncPreferences(defaults: defaults)
    }

    func makeCoordinator() -> HealthSyncCoordinator {
        let clock = clock
        return HealthSyncCoordinator(
            store: store,
            ledger: repository,
            preferences: preferences,
            foodNames: { ids in ids.map { HealthTestRig.names[$0] ?? $0.rawValue } },
            now: { clock.now },
            calendar: calendar
        )
    }

    /// The meal of the scenarios: 640 kcal, 38 g protein, 72 g carbs, 21 g fat, photo at 12:47.
    func lunch(minutesLater minutes: Double = 0) -> MealRecord {
        MealRecord(
            id: UUID(),
            takenAt: Date(timeIntervalSince1970: 1_797_090_420 + minutes * 60),
            confidence: .weighed,
            weighedGrams: 482,
            kcal: 640,
            kcalLow: 544,
            kcalHigh: 736,
            protein: 38,
            carbs: 72,
            fat: 21,
            items: [
                .init(foodID: "rice", portion: .normal, grams: 180),
                .init(foodID: "beans-carioca", portion: .normal, grams: 150),
                .init(foodID: "chicken-grilled", portion: .normal, grams: 152)
            ],
            catalogVersion: "test"
        )
    }

    /// A meal saved while Apple Health was off (`skipped`), with the photo `days` before now.
    func skippedMeal(daysAgo days: Double, thumbnail: Data? = nil) throws -> MealRecord {
        var meal = lunch()
        meal.takenAt = clock.now.addingTimeInterval(-days * 24 * 60 * 60)
        meal.thumbnailJPEG = thumbnail
        try repository.save(meal)
        try repository.setHealthSync(.skipped, for: meal.id, at: meal.takenAt)
        return meal
    }

    /// Saves the meal like the plate screen does, then tells the coordinator.
    func confirm(
        _ meal: MealRecord,
        with coordinator: HealthSyncCoordinator
    ) async throws -> HealthSyncCoordinator.SaveStart {
        try repository.save(meal)
        return await coordinator.mealConfirmed(meal)
    }

    static let names: [FoodID: String] = [
        "rice": "Arroz",
        "beans-carioca": "Feijão carioca",
        "chicken-grilled": "Frango grelhado"
    ]
}
