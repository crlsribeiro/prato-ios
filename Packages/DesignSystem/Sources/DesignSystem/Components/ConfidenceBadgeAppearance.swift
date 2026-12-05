/// Size of the confidence badge.
public enum ConfidenceBadgeSize: Sendable {
    /// Capsule under the ring on the plate screen.
    case regular
    /// Icon and short text in the day list.
    case compact
}

/// Visual rules of the badge: filled for real weight, outlined for photo, different icons.
struct ConfidenceBadgeAppearance: Equatable {
    let systemImage: String
    let titleKey: String
    let hasCapsule: Bool
    let isFilled: Bool
    let foregroundHex: UInt32
    let iconHex: UInt32

    init(level: ConfidenceLevel, size: ConfidenceBadgeSize) {
        let isWeighed = level == .weighed
        let baseKey = isWeighed ? "confidence.weighed" : "confidence.photo"
        systemImage = isWeighed ? "scalemass.fill" : "camera.viewfinder"

        switch size {
        case .regular:
            titleKey = baseKey
            hasCapsule = true
            isFilled = isWeighed
            foregroundHex = isWeighed ? PratoPalette.onAccent : PratoPalette.textSecondary
            iconHex = foregroundHex
        case .compact:
            titleKey = baseKey + ".short"
            hasCapsule = false
            isFilled = false
            foregroundHex = PratoPalette.textSecondary
            iconHex = isWeighed ? PratoPalette.accent : PratoPalette.textSecondary
        }
    }
}
