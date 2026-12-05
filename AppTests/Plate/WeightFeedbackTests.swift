import Testing
@testable import Prato

/// What the weight sheet shows under the field while the user types (RN6).
@Suite("Weight feedback")
struct WeightFeedbackTests {
    @Test("Empty or unreadable shows the hint and cannot calculate", arguments: ["", "abc", "0"])
    func hint(text: String) {
        let feedback = WeightFeedback(text)

        #expect(feedback == .hint)
        #expect(feedback.canCalculate == false)
    }

    @Test("Grams and kilos both show the grams before calculating", arguments: [
        ("482", 482), ("0,482", 482), ("0.482", 482), ("1,24", 1_240)
    ])
    func conversion(text: String, grams: Int) {
        let feedback = WeightFeedback(text)

        #expect(feedback == .conversion(grams: grams))
        #expect(feedback.canCalculate)
        #expect(feedback.isOutOfRange == false)
    }

    @Test("Too much says the value looks too high")
    func tooHigh() {
        let feedback = WeightFeedback("5000")

        #expect(feedback == .outOfRange(grams: 5_000, tooHigh: true))
        #expect(feedback.canCalculate == false)
        #expect(feedback.isOutOfRange)
    }

    @Test("Too little asks to check the weight")
    func tooLow() {
        #expect(WeightFeedback("49") == .outOfRange(grams: 49, tooHigh: false))
    }
}
