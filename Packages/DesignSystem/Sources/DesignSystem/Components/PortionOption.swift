/// How much of a food is on the plate, as the design system draws it.
/// Mirrors `Core.Portion` so the design system does not depend on the domain package.
public enum PortionOption: Sendable, CaseIterable, Hashable {
    case small
    case normal
    case large

    /// VoiceOver adjustable: swipe up. Stops at `large`.
    public var more: PortionOption {
        switch self {
        case .small: .normal
        case .normal, .large: .large
        }
    }

    /// VoiceOver adjustable: swipe down. Stops at `small`.
    public var less: PortionOption {
        switch self {
        case .large: .normal
        case .normal, .small: .small
        }
    }

    /// String Catalog key in the app bundle.
    public var titleKey: String {
        switch self {
        case .small: "plate.portion.small"
        case .normal: "plate.portion.normal"
        case .large: "plate.portion.large"
        }
    }
}

/// Visual rules of one segment of the portion selector.
/// Selected = accent pill and semibold text; color is never the only cue.
struct PortionSelectorAppearance: Equatable {
    /// Segment height before Dynamic Type scaling.
    static let segmentHeight = 36.0
    /// Margin between the glass track and the segments: 36 + 2 × 4 = 44 pt target.
    static let trackPadding = 4.0
    static let hintKey = "plate.portion.a11y.hint"

    let isFilled: Bool
    let isSemibold: Bool
    let foregroundHex: UInt32

    init(isSelected: Bool) {
        isFilled = isSelected
        isSemibold = isSelected
        foregroundHex = isSelected ? PratoPalette.onAccent : PratoPalette.textPrimary
    }
}
