import Testing
@testable import Core

@Suite("WeightInput (RN6)")
struct WeightInputTests {
    @Test(
        "Given a weight in grams, then it is read as grams",
        arguments: [
            ("482", 482),
            ("50", 50),
            ("2000", 2_000),
            ("482,4", 482),
            ("482.6", 483)
        ]
    )
    func gramsAreReadAsGrams(text: String, grams: Int) {
        #expect(WeightInput.parse(text) == .valid(grams: grams))
    }

    @Test(
        "Given a value below 10, then it is read as kilos",
        arguments: [
            ("0,482", 482),
            ("0.482", 482),
            ("1,240", 1_240),
            ("1.240", 1_240),
            ("2", 2_000),
            ("0,05", 50)
        ]
    )
    func smallValuesAreReadAsKilos(text: String, grams: Int) {
        #expect(WeightInput.parse(text) == .valid(grams: grams))
    }

    @Test(
        "Given a unit at the end or extra spaces, then the unit decides",
        arguments: [
            (" 482 ", 482),
            ("482 g", 482),
            ("482g", 482),
            ("482 G", 482),
            ("0,482 kg", 482),
            ("0,482kg", 482),
            ("1,2 KG", 1_200),
            ("\t1.240\n", 1_240)
        ]
    )
    func unitsAndSpacesAreAccepted(text: String, grams: Int) {
        #expect(WeightInput.parse(text) == .valid(grams: grams))
    }

    @Test("Given a thousands separator, then the number is read in grams")
    func thousandsSeparatorIsReadAsGrams() {
        #expect(WeightInput.parse("1.240,5") == .valid(grams: 1_241))
        #expect(WeightInput.parse("10.500") == .outOfRange(grams: 10_500))
    }

    @Test(
        "Given a weight outside 50 g to 2 kg, then it is out of range",
        arguments: [
            ("5000", 5_000),
            ("49", 49),
            ("2001", 2_001),
            ("5", 5_000),
            ("0,02", 20),
            ("12,5", 13)
        ]
    )
    func weightOutsideRangeIsRejected(text: String, grams: Int) {
        #expect(WeightInput.parse(text) == .outOfRange(grams: grams))
    }

    @Test(
        "Given nothing typed, then the input is empty",
        arguments: ["", "   ", "\n"]
    )
    func blankInputIsEmpty(text: String) {
        #expect(WeightInput.parse(text) == .empty)
    }

    @Test(
        "Given text that is not a weight, then it is unreadable",
        arguments: ["abc", "0", "0,000", "-482", "4 8 2", "1.2.3", "1,2,3", ",", "g", "kg", "482 lb", "1.240.000"]
    )
    func garbageIsUnreadable(text: String) {
        #expect(WeightInput.parse(text) == .unreadable)
    }

    @Test("Given a huge number, then it is out of range without crashing")
    func hugeNumberIsOutOfRange() {
        let result = WeightInput.parse("99999999999999999999999")

        guard case let .outOfRange(grams) = result else {
            Issue.record("Expected outOfRange, got \(result)")
            return
        }
        #expect(grams > WeightInput.validRange.upperBound)
    }

    @Test("The valid range is 50 g to 2 kg")
    func validRangeMatchesRule() {
        #expect(WeightInput.validRange == 50 ... 2_000)
    }
}
