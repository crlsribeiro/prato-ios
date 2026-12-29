import Testing
@testable import Core

@Suite("WaterTarget (RN17)")
struct WaterTargetTests {
    @Test("Female: 1.6 L in 6 glasses; male: 2.0 L in 8; undisclosed: 1.8 L in 7")
    func targets() {
        #expect(WaterTarget(sex: .female).milliliters == 1600)
        #expect(WaterTarget(sex: .female).glasses == 6)
        #expect(WaterTarget(sex: .male).milliliters == 2000)
        #expect(WaterTarget(sex: .male).glasses == 8)
        #expect(WaterTarget(sex: .undisclosed).milliliters == 1800)
        #expect(WaterTarget(sex: .undisclosed).glasses == 7)
    }

    @Test("The amount kept in the record gives the same glasses", arguments: BiologicalSex.allCases)
    func fromTheRecord(sex: BiologicalSex) {
        let target = WaterTarget(sex: sex)

        #expect(WaterTarget(milliliters: target.milliliters) == target)
        #expect(WaterTarget(milliliters: target.milliliters).glasses == target.glasses)
    }

    @Test("Never suggests more than 3 L", arguments: BiologicalSex.allCases)
    func upperLimit(sex: BiologicalSex) {
        #expect(WaterTarget(sex: sex).milliliters <= 3000)
    }
}
