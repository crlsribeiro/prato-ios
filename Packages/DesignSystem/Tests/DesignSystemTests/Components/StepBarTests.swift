import Testing
@testable import DesignSystem

@Suite("Step bar")
struct StepBarTests {
    @Test("The steps done and the current one are lit", arguments: [
        (1, [1.0, 0, 0, 0]),
        (2, [1.0, 1, 0, 0]),
        (4, [1.0, 1, 1, 1])
    ])
    func litBars(step: Int, expected: [Double]) {
        #expect(StepBarAppearance(step: step, count: 4).litAmounts == expected)
    }

    @Test("While the ring arrives, only the current bar waits to light", arguments: [
        (0.0, 0.0), (0.4, 0.4), (-1, 0), (3, 1)
    ])
    func currentBar(fill: Double, expected: Double) {
        #expect(StepBarAppearance(step: 2, count: 4, currentFill: fill).litAmounts == [1, expected, 0, 0])
    }

    @Test("A step outside the count never breaks the bar", arguments: [(0, 0.0), (-1, 0), (9, 4)])
    func outside(step: Int, lit: Double) {
        let bars = StepBarAppearance(step: step, count: 4).litAmounts

        #expect(bars.count == 4)
        #expect(bars.reduce(0, +) == lit)
    }

    @Test("Without steps there is no bar", arguments: [0, -2])
    func noSteps(count: Int) {
        #expect(StepBarAppearance(step: 1, count: count).litAmounts.isEmpty)
    }
}
