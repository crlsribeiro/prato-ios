import Testing
@testable import DesignSystem

@Suite("Portion selector")
struct PortionSelectorTests {
    @Test("Swiping up gives more and stops at A lot", arguments: [
        (PortionOption.small, PortionOption.normal),
        (.normal, .large),
        (.large, .large)
    ])
    func more(from option: PortionOption, expected: PortionOption) {
        #expect(option.more == expected)
    }

    @Test("Swiping down gives less and stops at A little", arguments: [
        (PortionOption.large, PortionOption.normal),
        (.normal, .small),
        (.small, .small)
    ])
    func less(from option: PortionOption, expected: PortionOption) {
        #expect(option.less == expected)
    }

    @Test("Options read in order: A little, Normal, A lot")
    func order() {
        #expect(PortionOption.allCases == [.small, .normal, .large])
    }

    @Test("Titles come from the app String Catalog")
    func titleKeys() {
        #expect(PortionOption.allCases.map(\.titleKey) == [
            "plate.portion.small",
            "plate.portion.normal",
            "plate.portion.large"
        ])
        for key in PortionOption.allCases.map(\.titleKey) {
            #expect(DesignSystemStrings.allKeys.contains(key))
        }
        #expect(DesignSystemStrings.allKeys.contains(PortionSelectorAppearance.hintKey))
    }

    @Test("The selected segment differs by fill and font weight, never only by color")
    func selectedDiffersBeyondColor() {
        let selected = PortionSelectorAppearance(isSelected: true)
        let unselected = PortionSelectorAppearance(isSelected: false)

        #expect(selected.isFilled)
        #expect(selected.isSemibold)
        #expect(selected.foregroundHex == PratoPalette.onAccent)
        #expect(unselected.isFilled == false)
        #expect(unselected.isSemibold == false)
        #expect(unselected.foregroundHex == PratoPalette.textPrimary)
    }

    @Test("Each segment plus the track margin is a 44 point target")
    func touchTarget() {
        #expect(PortionSelectorAppearance.segmentHeight + 2 * PortionSelectorAppearance.trackPadding >= 44)
    }
}
