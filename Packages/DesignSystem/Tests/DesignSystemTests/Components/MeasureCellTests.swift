import Testing
@testable import DesignSystem

@Suite("Measure cell")
struct MeasureCellTests {
    @Test("Border: none at rest, accent in focus, amber when invalid")
    func border() {
        #expect(MeasureCellAppearance(isFocused: false, isInvalid: false).borderHex == nil)
        #expect(MeasureCellAppearance(isFocused: true, isInvalid: false).borderHex == PratoPalette.accent)
        #expect(MeasureCellAppearance(isFocused: false, isInvalid: true).borderHex == PratoPalette.warning)
    }

    @Test("Going back to fix a value keeps the amber border until it is valid")
    func invalidWins() {
        #expect(MeasureCellAppearance(isFocused: true, isInvalid: true).borderHex == PratoPalette.warning)
    }

    @Test("Sizes from the design")
    func sizes() {
        #expect(MeasureCellAppearance.borderWidth == 2)
        #expect(MeasureCellAppearance.minimumHeight == 97)
    }
}
