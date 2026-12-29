/// Visual rules of a choice card. Selected differs in border and checkmark, never only in color.
struct ChoiceCardAppearance: Equatable {
    let borderWidth: Double
    let showsCheckmark: Bool
    /// The icon is decorative: at accessibility sizes its room goes to the text.
    let showsIcon: Bool
    let minimumHeight: Double

    init(isSelected: Bool, hasMessage: Bool, isAccessibilitySize: Bool) {
        borderWidth = isSelected ? 2.5 : 0
        showsCheckmark = isSelected
        showsIcon = !isAccessibilitySize
        minimumHeight = hasMessage ? 92 : 64
    }
}
