import Testing
@testable import DesignSystem

@Suite("Food chip")
struct FoodChipTests {
    @Test("Unselected chip is glass with primary text and no icon")
    func unselected() {
        let appearance = FoodChipAppearance(.unselected)

        #expect(appearance.isFilled == false)
        #expect(appearance.systemImage == nil)
        #expect(appearance.foregroundHex == PratoPalette.textPrimary)
        #expect(appearance.isSelected == false)
        #expect(appearance.voiceOverHint == "chip.a11y.hint.add")
    }

    @Test("Selected chip is accent with a checkmark")
    func selected() {
        let appearance = FoodChipAppearance(.selected)

        #expect(appearance.isFilled)
        #expect(appearance.systemImage == "checkmark")
        #expect(appearance.foregroundHex == PratoPalette.onAccent)
        #expect(appearance.isSelected)
        #expect(appearance.voiceOverHint == "chip.a11y.hint.remove")
        #expect(appearance.voiceOverValue == nil)
    }

    @Test("Suggested chip is selected, shows sparkles and says so to VoiceOver")
    func suggested() {
        let appearance = FoodChipAppearance(.suggested)

        #expect(appearance.isFilled)
        #expect(appearance.systemImage == "sparkles")
        #expect(appearance.isSelected)
        #expect(appearance.voiceOverValue == "chip.a11y.suggested")
    }

    @Test("Chip with a problem keeps its place, with a warning outline and icon")
    func problem() {
        let appearance = FoodChipAppearance(.problem)

        #expect(appearance.isFilled == false)
        #expect(appearance.borderHex == PratoPalette.warning)
        #expect(appearance.systemImage == "exclamationmark.triangle")
        #expect(appearance.isSelected)
        #expect(appearance.voiceOverValue == "chip.a11y.problem")
    }

    @Test("Every state has a different icon or fill, so color is never the only cue")
    func statesDifferBeyondColor() {
        let cues = FoodChipState.allCases.map { state in
            let appearance = FoodChipAppearance(state)
            return "\(appearance.systemImage ?? "-")|\(appearance.isFilled)"
        }

        #expect(Set(cues).count == FoodChipState.allCases.count)
    }

    @Test("Chips are at least 44 points tall")
    func touchTarget() {
        #expect(FoodChipAppearance.minimumHeight >= 44)
    }
}
