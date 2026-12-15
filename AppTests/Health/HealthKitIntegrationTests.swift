import Core
import Foundation
import Testing
@testable import Prato

/// Talks to the real Apple Health. Local only, never in CI (the CI build is not signed).
///
/// How to run (simulator or iPhone, signed Dev build):
/// 1. Open the app once and allow the four types in the Apple Health sheet.
/// 2. `xcodebuild test -scheme Prato-Dev -only-testing:PratoTests/HealthKitIntegrationTests`
///    with `TEST_RUNNER_PRATO_HEALTHKIT_IT=1` in the environment.
/// 3. Check the Health app: the test meal (12:47, "Arroz, feijão carioca") appears once and is gone at the end.
@Suite(
    "HealthKit integration (local)",
    .enabled(if: ProcessInfo.processInfo.environment["PRATO_HEALTHKIT_IT"] == "1"),
    .serialized
)
struct HealthKitIntegrationTests {
    private let store = HealthKitStore()

    @Test("Saving, saving again with a greater version and deleting work with write access only")
    func saveRetryDelete() async throws {
        let access = await store.access()
        let nutrients = access.writableNutrients
        try #require(!nutrients.isEmpty, "Allow Apple Health for the app before running this suite.")
        let entry = HealthMealEntry(
            id: UUID(),
            date: Date().addingTimeInterval(-60),
            foodName: "Arroz, feijão carioca",
            values: [.energy: 640, .protein: 38, .carbs: 72, .fat: 21]
        )
        let version = Int64(Date().timeIntervalSince1970 * 1000)

        try await store.save(entry, nutrients: nutrients, version: version)
        try await store.save(entry, nutrients: nutrients, version: version + 1)
        try await store.deleteMeal(id: entry.id)
    }

    @Test("A photo-only meal with the confidence and range metadata is accepted (so-foto-sem-peso, S6)")
    func savePhotoOnlyWithMetadata() async throws {
        let nutrients = await store.access().writableNutrients
        try #require(!nutrients.isEmpty, "Allow Apple Health for the app before running this suite.")
        let entry = HealthMealEntry(
            id: UUID(),
            date: Date().addingTimeInterval(-60),
            foodName: "Arroz, feijão carioca",
            values: [.energy: 641.3, .protein: 38, .carbs: 72, .fat: 21],
            confidence: .photo,
            kcalRange: 448.91...833.69
        )

        try await store.save(entry, nutrients: nutrients, version: Int64(Date().timeIntervalSince1970 * 1000))
        try await store.deleteMeal(id: entry.id)
    }

    @Test("Deleting a meal that was never saved is not an error")
    func deleteUnknown() async throws {
        try #require(!(await store.access()).writableNutrients.isEmpty)

        try await store.deleteMeal(id: UUID())
    }
}
