import Core
import Foundation
@testable import Prato

/// Records what the plate screen asked the voice to do.
@MainActor
final class FakeSpeaker: SpeechSpeaking {
    struct Utterance: Equatable {
        let text: String
        let language: String
        let policy: AudioPolicy
    }

    var isSpeaking = false
    var spokenRange: Range<String.Index>?
    private(set) var utterances: [Utterance] = []
    private(set) var announcements: [String] = []
    private(set) var stopCalls = 0

    func speak(_ text: String, language: String, policy: AudioPolicy) {
        utterances.append(Utterance(text: text, language: language, policy: policy))
    }

    func announce(_ text: String) {
        announcements.append(text)
    }

    func stop() {
        stopCalls += 1
        isSpeaking = false
    }
}

@MainActor
final class FakeAudioContext: AudioContextProviding {
    var headphonesConnected = false
    var voiceOverRunning = false
    var inCall = false
}

@MainActor
final class InMemoryMealRepository: MealRepository, HealthSyncLedger {
    var failsToSave = false
    var failsToLoad = false
    var failsToDelete = false
    var failsToReadLedger = false
    private(set) var saved: [MealRecord] = []
    /// Apple Health sync state by meal id, removed with the meal (like the SwiftData ledger).
    private(set) var healthStates: [UUID: HealthSyncedState] = [:]

    struct HealthSyncedState: Equatable {
        let state: HealthSyncState
        let changedAt: Date
    }

    func save(_ meal: MealRecord) throws {
        if failsToSave { throw AppError.storageFailed }
        saved.append(meal)
    }

    func delete(id: UUID) throws {
        if failsToDelete { throw AppError.storageFailed }
        saved.removeAll { $0.id == id }
        healthStates[id] = nil
    }

    /// All or nothing, like the SwiftData repository.
    func deleteAll() throws {
        if failsToDelete { throw AppError.storageFailed }
        saved = []
        healthStates = [:]
    }

    func healthSync(for mealID: UUID) throws -> HealthSyncState? {
        if failsToReadLedger { throw AppError.storageFailed }
        guard saved.contains(where: { $0.id == mealID }) else { return nil }
        return healthStates[mealID]?.state ?? .skipped
    }

    func setHealthSync(_ state: HealthSyncState, for mealID: UUID, at date: Date) throws {
        guard saved.contains(where: { $0.id == mealID }) else { return }
        healthStates[mealID] = HealthSyncedState(state: state, changedAt: date)
    }

    func meals(withHealthSync state: HealthSyncState) throws -> [HealthSyncedMeal] {
        saved
            .compactMap { meal in
                guard let stored = healthStates[meal.id], stored.state == state else { return nil }
                return HealthSyncedMeal(meal: meal, changedAt: stored.changedAt)
            }
            .sorted { $0.changedAt < $1.changedAt }
    }

    func mealIDs(withHealthSync state: HealthSyncState) throws -> [UUID] {
        if failsToReadLedger { throw AppError.storageFailed }
        return try meals(withHealthSync: state).map(\.meal.id)
    }

    /// Same contract as the SwiftData repository: newest `takenAt` first, at most `limit`.
    func latestMeals(limit: Int) throws -> [MealRecord] {
        if failsToLoad { throw AppError.storageFailed }
        return Array(saved.sorted { $0.takenAt > $1.takenAt }.prefix(limit))
    }

    /// Same contract as the SwiftData repository: half-open interval, oldest first.
    func meals(in interval: DateInterval) throws -> [MealRecord] {
        if failsToLoad { throw AppError.storageFailed }
        return saved
            .filter { $0.takenAt >= interval.start && $0.takenAt < interval.end }
            .sorted { $0.takenAt < $1.takenAt }
    }
}

/// Catalog with the TACO values of the bundled JSON for the foods the scenarios use.
enum PlateTestCatalog {
    static let version = "test-catalog-1"

    static func make(without missing: Set<FoodID> = []) -> BundledFoodCatalog {
        let foods = [
            food("rice", .base, kcal: 128, protein: 2.5, carbs: 28.1, fat: 0.2, portion: 120, rank: 1),
            food("beans-carioca", .base, kcal: 76, protein: 4.8, carbs: 13.6, fat: 0.5, portion: 100, rank: 2),
            food("chicken-grilled", .meat, kcal: 159, protein: 32, carbs: 0, fat: 2.5, portion: 100, rank: 3),
            food("pasta", .base, kcal: 120, protein: 4.9, carbs: 22.5, fat: 0.9, portion: 120, rank: 4),
            food("potato", .sides, kcal: 52, protein: 1.2, carbs: 11.9, fat: 0, portion: 100, rank: 5),
            food("tomato", .salads, kcal: 15, protein: 1.1, carbs: 3.1, fat: 0.2, portion: 50, rank: nil)
        ]
        return BundledFoodCatalog(
            source: "TACO test subset",
            version: version,
            foods: foods.filter { !missing.contains($0.id) }
        )
    }

    // swiftlint:disable:next function_parameter_count
    private static func food(
        _ id: FoodID,
        _ group: FoodGroup,
        kcal: Double,
        protein: Double,
        carbs: Double,
        fat: Double,
        portion: Double,
        rank: Int?
    ) -> Food {
        Food(
            id: id,
            nameKey: "food.\(id.rawValue)",
            group: group,
            tacoNumber: 1,
            tacoDescription: id.rawValue,
            per100g: NutrientsPer100g(kcal: kcal, protein: protein, carbs: carbs, fat: fat),
            typicalPortionGrams: portion,
            quickPickRank: rank
        )
    }
}

/// Everything a plate test needs: fakes plus a factory for the view model.
@MainActor
final class PlateTestRig {
    let speaker = FakeSpeaker()
    let audio = FakeAudioContext()
    let repository = InMemoryMealRepository()
    let mealID = UUID()
    let photo = PlatePhoto(thumbnailJPEG: Data([0xFF, 0xD8]), takenAt: Date(timeIntervalSince1970: 1_796_399_220))
    /// The "Speak result" setting.
    var speakSetting = true
    /// The `skipWeight` flag (RN2).
    var skipWeightEnabled = false
    /// Times "Add weight" turned a range into a real weight (3b, Diagnostics).
    private(set) var addWeightUsedCount = 0
    /// Where the habit note remembers it was shown (3c); shared by every plate of the test.
    let habitDefaults = TestDefaults.make()
    /// The name for the first automatic speech of the day (login, RN6); `nil` = no account.
    var takeName: () -> String? = { nil }
    private(set) var takeNameCalls = 0

    func makeViewModel(catalog: BundledFoodCatalog = PlateTestCatalog.make()) -> PlateViewModel {
        PlateViewModel(photo: photo, environment: environment(catalog: catalog))
    }

    func environment(catalog: BundledFoodCatalog) -> PlateEnvironment {
        let mealID = mealID
        return PlateEnvironment(
            catalog: catalog,
            repository: repository,
            speech: speaker,
            audioContext: audio,
            speakSetting: { [weak self] in self?.speakSetting ?? true },
            makeID: { mealID },
            skipWeightEnabled: skipWeightEnabled,
            addWeightUsed: { [weak self] in self?.addWeightUsedCount += 1 },
            weightHabit: WeightHabitNoteStore(defaults: habitDefaults),
            takeNameForAutomaticSpeech: { [weak self] in
                self?.takeNameCalls += 1
                return self?.takeName()
            }
        )
    }

    /// A confirmed meal, `minutesAgo` before the photo of the plate (habit, 3c).
    func saveMeal(_ confidence: Confidence, minutesAgo: Double) throws {
        try repository.save(MealRecord(
            id: UUID(),
            takenAt: photo.takenAt.addingTimeInterval(-minutesAgo * 60),
            confidence: confidence,
            weighedGrams: confidence == .weighed ? 482 : nil,
            kcal: 640,
            kcalLow: 448,
            kcalHigh: 832,
            protein: 38,
            carbs: 72,
            fat: 21,
            items: [.init(foodID: "rice", portion: .normal, grams: 120)],
            catalogVersion: PlateTestCatalog.version
        ))
    }

    /// Rice, carioca beans and grilled chicken: the plate of the happy path.
    func makeRiceBeansChicken() -> PlateViewModel {
        let viewModel = makeViewModel()
        viewModel.toggle("rice")
        viewModel.toggle("beans-carioca")
        viewModel.toggle("chicken-grilled")
        return viewModel
    }
}
