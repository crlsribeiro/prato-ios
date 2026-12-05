import Testing
@testable import Core

@Suite("Portion")
struct PortionTests {
    @Test(
        "Each portion has its factor",
        arguments: [(Portion.small, 0.5), (.normal, 1.0), (.large, 1.5)]
    )
    func portionFactor(portion: Portion, factor: Double) {
        #expect(portion.factor == factor)
    }

    @Test("A plate item starts with a normal portion")
    func plateItemDefaultsToNormal() {
        let item = PlateItem(foodID: "rice")

        #expect(item.portion == .normal)
        #expect(item.foodID == FoodID(rawValue: "rice"))
    }

    @Test("Portion keeps a stable raw value for storage")
    func portionRawValues() {
        #expect(Portion.allCases.map(\.rawValue) == ["small", "normal", "large"])
    }
}
