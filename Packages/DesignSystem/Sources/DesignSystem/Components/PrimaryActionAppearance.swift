/// Visual rules of the main action button at the bottom of a screen.
struct PrimaryActionAppearance: Equatable {
    static let minimumHeight = 56.0

    let backgroundHex: UInt32
    let foregroundHex: UInt32

    init(isEnabled: Bool) {
        backgroundHex = isEnabled ? PratoPalette.accent : PratoPalette.surfaceRaised
        foregroundHex = isEnabled ? PratoPalette.onAccent : PratoPalette.textSecondary
    }

    /// A small press-in, skipped with Reduce Motion.
    static func scale(isPressed: Bool, reduceMotion: Bool) -> Double {
        isPressed && !reduceMotion ? 0.97 : 1
    }
}
