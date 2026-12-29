import Testing
@testable import DesignSystem

@Suite("Choice card")
struct ChoiceCardTests {
    @Test("Selected: accent border and a checkmark, never only the color")
    func selected() {
        let appearance = ChoiceCardAppearance(isSelected: true, hasMessage: true, isAccessibilitySize: false)

        #expect(appearance.borderWidth == 2.5)
        #expect(appearance.showsCheckmark)
    }

    @Test("Not selected: no border and no checkmark")
    func notSelected() {
        let appearance = ChoiceCardAppearance(isSelected: false, hasMessage: true, isAccessibilitySize: false)

        #expect(appearance.borderWidth == 0)
        #expect(!appearance.showsCheckmark)
    }

    @Test("At least 92 points tall, or 64 without a supporting text", arguments: [(true, 92.0), (false, 64.0)])
    func minimumHeight(hasMessage: Bool, expected: Double) {
        let appearance = ChoiceCardAppearance(isSelected: false, hasMessage: hasMessage, isAccessibilitySize: false)

        #expect(appearance.minimumHeight == expected)
    }

    @Test("At accessibility sizes the icon leaves and the checkmark stays")
    func accessibilitySizes() {
        let appearance = ChoiceCardAppearance(isSelected: true, hasMessage: true, isAccessibilitySize: true)

        #expect(!appearance.showsIcon)
        #expect(appearance.showsCheckmark)
        #expect(ChoiceCardAppearance(isSelected: true, hasMessage: true, isAccessibilitySize: false).showsIcon)
    }
}
