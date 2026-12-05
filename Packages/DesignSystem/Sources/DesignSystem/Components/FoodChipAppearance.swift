/// State of a food chip on the plate screen.
public enum FoodChipState: Sendable, CaseIterable {
    /// Not on the plate.
    case unselected
    /// On the plate, chosen by the user.
    case selected
    /// On the plate, pre-selected by the photo (slice 1b).
    case suggested
    /// On the plate, but it broke the calculation (for example, no value in the table).
    case problem
}

/// Visual rules of a chip. Each state differs in icon or fill, never only in color.
struct FoodChipAppearance: Equatable {
    static let minimumHeight = 44.0

    let systemImage: String?
    let isFilled: Bool
    let foregroundHex: UInt32
    let borderHex: UInt32?
    let isSelected: Bool
    /// Extra VoiceOver value ("suggested by the photo").
    let voiceOverValue: String?
    let voiceOverHint: String

    init(_ state: FoodChipState) {
        switch state {
        case .unselected:
            systemImage = nil
            isFilled = false
            foregroundHex = PratoPalette.textPrimary
            borderHex = nil
            voiceOverValue = nil
        case .selected:
            systemImage = "checkmark"
            isFilled = true
            foregroundHex = PratoPalette.onAccent
            borderHex = nil
            voiceOverValue = nil
        case .suggested:
            systemImage = "sparkles"
            isFilled = true
            foregroundHex = PratoPalette.onAccent
            borderHex = nil
            voiceOverValue = "chip.a11y.suggested"
        case .problem:
            systemImage = "exclamationmark.triangle"
            isFilled = false
            foregroundHex = PratoPalette.textPrimary
            borderHex = PratoPalette.warning
            voiceOverValue = "chip.a11y.problem"
        }
        isSelected = state != .unselected
        voiceOverHint = isSelected ? "chip.a11y.hint.remove" : "chip.a11y.hint.add"
    }
}
