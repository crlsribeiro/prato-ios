import Testing
@testable import Core

@Suite("SpokenSummary (RN9)")
struct SpokenSummaryTests {
    @Test(
        "Calories are rounded to the nearest ten",
        arguments: [(635.0, 640), (634.9, 630), (634.0, 630), (645.0, 650), (4.0, 0), (5.0, 10)]
    )
    func caloriesRoundToTens(kcal: Double, spoken: Int) {
        let summary = SpokenSummary(estimate(kcal: kcal))

        #expect(summary.kcal == spoken)
    }

    @Test("Macros are rounded to whole grams")
    func macrosRoundToWholeGrams() {
        let summary = SpokenSummary(estimate(kcal: 585.3, protein: 37.5, carbs: 71.49, fat: 20.51))

        #expect(summary.protein == 38)
        #expect(summary.carbs == 71)
        #expect(summary.fat == 21)
    }

    @Test("The range ends are rounded to tens too")
    func rangeRoundsToTens() {
        let summary = SpokenSummary(estimate(kcal: 640, low: 517.4, high: 764.6, confidence: .photo))

        #expect(summary.kcalLow == 520)
        #expect(summary.kcalHigh == 760)
        #expect(summary.confidence == .photo)
    }

    @Test("A weighed plate keeps its confidence level")
    func keepsConfidence() {
        #expect(SpokenSummary(estimate(kcal: 640)).confidence == .weighed)
    }

    private func estimate(
        kcal: Double,
        protein: Double = 0,
        carbs: Double = 0,
        fat: Double = 0,
        low: Double? = nil,
        high: Double? = nil,
        confidence: Confidence = .weighed
    ) -> PlateEstimate {
        PlateEstimate(
            confidence: confidence,
            totalGrams: 482,
            itemGrams: [:],
            kcal: kcal,
            kcalRange: (low ?? kcal) ... (high ?? kcal),
            protein: protein,
            carbs: carbs,
            fat: fat,
            marginPercent: 15
        )
    }
}
