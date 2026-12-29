import Core
import Foundation
import Testing
@testable import Prato

/// Slice 3a scenarios that cross Plate → Today → Apple Health with fakes (so-foto-sem-peso, 3a-08).
/// Reference plate with the test catalog: rice + carioca beans + grilled chicken, Normal portions,
/// 388.6 kcal (range 272.0...505.2, shown as 270–510).
@MainActor
@Suite("Photo-only meal · Plate to Today to Apple Health")
struct PhotoOnlyMealAcceptanceTests {
    private let rig = HealthTestRig()

    @Test(
        "Confirmar refeição só foto com Saúde autorizado: lista com a faixa e o Saúde com o valor central",
        .tags(.acceptance)
    )
    func confirmPhotoOnlyMeal() async throws {
        // Dado
        let plate = makePlate()
        plate.toggle("rice")
        plate.toggle("beans-carioca")
        plate.toggle("chicken-grilled")
        plate.skipWeight()
        let today = makeToday()

        // Quando
        plate.confirm()
        let meal = try #require(plate.savedMeal)
        today.mealSaved(meal)
        await today.saveFlow?.value
        rig.clock.advance(by: 5)
        await today.closeUndoWindowIfExpired()

        // Então: a lista de hoje mostra a faixa e o selo "Pela foto"
        let day = try #require(today.state.value)
        let row = try #require(day.meals.first)
        #expect(row.confidence == .photo)
        #expect(MealNumbers(row).kcalRange == 270...510)
        #expect(day.includesEstimates)

        // E o Apple Saúde recebe os valores centrais no horário da foto, com confiança e faixa
        let call = try #require(rig.store.saveCalls.first)
        #expect(rig.store.saveCalls.count == 1)
        #expect(call.entry.id == meal.id)
        #expect(call.entry.date == takenAt)
        #expect(call.entry.foodName == "Arroz, feijão carioca, frango grelhado")
        #expect(call.entry.values == [.energy: meal.kcal, .protein: meal.protein, .carbs: meal.carbs, .fat: meal.fat])
        #expect(abs((call.entry.values[.energy] ?? 0) - 388.6) < 0.001)
        #expect(call.entry.confidence == .photo)
        #expect(call.entry.kcalRange == meal.kcalLow...meal.kcalHigh)
        #expect(try rig.repository.healthSync(for: meal.id) == .synced)
    }

    @Test(
        "Desfazer refeição só foto: sai da lista e nada é gravado no Apple Saúde",
        .tags(.acceptance)
    )
    func undoPhotoOnlyMeal() async throws {
        // Dado
        let plate = makePlate()
        plate.toggle("rice")
        plate.skipWeight()
        plate.confirm()
        let meal = try #require(plate.savedMeal)
        let today = makeToday()
        today.mealSaved(meal)
        await today.saveFlow?.value

        // Quando
        today.undoSave()
        await today.saveFlow?.value
        rig.clock.advance(by: 5)
        await today.closeUndoWindowIfExpired()

        // Então
        #expect(rig.repository.saved.isEmpty)
        #expect(today.state.value?.meals.isEmpty ?? true)
        #expect(rig.store.saveCalls.isEmpty)
    }

    // MARK: Helpers

    /// 12:47 in São Paulo on 2026-12-12, 30 s before the rig clock.
    private let takenAt = Date(timeIntervalSince1970: 1_797_090_420)

    private func makePlate() -> PlateViewModel {
        PlateViewModel(
            photo: PlatePhoto(thumbnailJPEG: nil, takenAt: takenAt),
            environment: PlateEnvironment(
                catalog: PlateTestCatalog.make(),
                repository: rig.repository,
                speech: FakeSpeaker(),
                audioContext: FakeAudioContext(),
                speakSetting: { false },
                skipWeightEnabled: true
            )
        )
    }

    private func makeToday() -> TodayViewModel {
        let clock = rig.clock
        return TodayViewModel(
            repository: rig.repository,
            health: rig.makeCoordinator(),
            now: { clock.now },
            calendar: { [value = rig.calendar] in value },
            sleep: { _ in },
            voiceOverRunning: { false }
        )
    }
}
