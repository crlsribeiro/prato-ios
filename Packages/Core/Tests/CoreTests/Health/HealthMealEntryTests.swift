import Foundation
import Testing
@testable import Core

@Suite("HealthMealEntry")
struct HealthMealEntryTests {
    /// 12:47 in São Paulo on 2026-12-12.
    private let takenAt = Date(timeIntervalSince1970: 1_797_090_420)
    private let id = UUID(uuidString: "6F1C2E1A-0000-4000-8000-000000000002") ?? UUID()

    @Test("Values are the saved snapshot, the date is the photo time (RN8, D7, D12)", .tags(.acceptance))
    func valuesAreSnapshot() {
        let meal = makeMeal(confidence: .weighed)

        let entry = HealthMealEntry(meal: meal, foodNames: ["Arroz", "Feijão carioca", "Frango grelhado"])

        #expect(entry.id == id)
        #expect(entry.date == takenAt)
        #expect(entry.foodName == "Arroz, feijão carioca, frango grelhado")
        #expect(entry.values == [.energy: 640, .protein: 38, .carbs: 72, .fat: 21])
    }

    @Test("A photo-only meal sends the central kcal, not the range ends (RN8)")
    func photoUsesCentralKcal() {
        let meal = makeMeal(confidence: .photo)

        let entry = HealthMealEntry(meal: meal, foodNames: ["Arroz"])

        #expect(entry.values[.energy] == 640)
        #expect(entry.values[.energy] != meal.kcalLow)
        #expect(entry.values[.energy] != meal.kcalHigh)
    }

    @Test("Every nutrient has a value")
    func allNutrientsPresent() {
        let entry = HealthMealEntry(meal: makeMeal(confidence: .weighed), foodNames: [])

        #expect(Set(entry.values.keys) == Set(HealthNutrient.allCases))
        #expect(entry.foodName.isEmpty)
    }

    @Test(
        "Confirmar refeição só foto: valores centrais exatos, confiança photo e a faixa sem arredondar (RN9)",
        .tags(.acceptance)
    )
    func photoMealCarriesConfidenceAndRange() {
        let meal = MealRecord(
            id: id,
            takenAt: takenAt,
            confidence: .photo,
            weighedGrams: nil,
            kcal: 641.3,
            kcalLow: 448.91,
            kcalHigh: 833.69,
            protein: 38,
            carbs: 72,
            fat: 21,
            items: [MealRecord.Item(foodID: "rice", portion: .large, grams: 180)],
            catalogVersion: "v1"
        )

        let entry = HealthMealEntry(meal: meal, foodNames: ["Arroz"])

        #expect(entry.values == [.energy: 641.3, .protein: 38, .carbs: 72, .fat: 21])
        #expect(entry.confidence == .photo)
        #expect(entry.kcalRange == 448.91...833.69)
        #expect(entry.foodName == "Arroz")
    }

    @Test("A weighed meal says so and has no range")
    func weighedMealHasNoRange() {
        let entry = HealthMealEntry(meal: makeMeal(confidence: .weighed), foodNames: [])

        #expect(entry.confidence == .weighed)
        #expect(entry.kcalRange == nil)
    }

    @Test("The memberwise init defaults to weighed without a range")
    func memberwiseDefaults() {
        let entry = HealthMealEntry(id: id, date: takenAt, foodName: "", values: [:])

        #expect(entry.confidence == .weighed)
        #expect(entry.kcalRange == nil)
    }

    private func makeMeal(confidence: Confidence) -> MealRecord {
        MealRecord(
            id: id,
            takenAt: takenAt,
            confidence: confidence,
            weighedGrams: confidence == .weighed ? 482 : nil,
            kcal: 640,
            kcalLow: 448,
            kcalHigh: 832,
            protein: 38,
            carbs: 72,
            fat: 21,
            items: [MealRecord.Item(foodID: "rice", portion: .normal, grams: 200)],
            catalogVersion: "v1"
        )
    }
}
