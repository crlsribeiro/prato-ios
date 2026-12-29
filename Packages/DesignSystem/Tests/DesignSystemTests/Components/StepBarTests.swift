import Testing
@testable import DesignSystem

@Suite("Step bar")
struct StepBarTests {
    @Test("The steps done and the current one are lit", arguments: [
        (1, [true, false, false, false]),
        (2, [true, true, false, false]),
        (4, [true, true, true, true])
    ])
    func litBars(step: Int, expected: [Bool]) {
        #expect(StepBarAppearance(step: step, count: 4).litBars == expected)
    }

    @Test("A step outside the count never breaks the bar", arguments: [(0, 0), (-1, 0), (9, 4)])
    func outside(step: Int, lit: Int) {
        let bars = StepBarAppearance(step: step, count: 4).litBars

        #expect(bars.count == 4)
        #expect(bars.count(where: { $0 }) == lit)
    }
}
