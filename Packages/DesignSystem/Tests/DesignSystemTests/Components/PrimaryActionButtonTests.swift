import Testing
@testable import DesignSystem

@Suite("Primary action button")
struct PrimaryActionButtonTests {
    @Test("Enabled button is accent with dark text")
    func enabledColors() {
        let appearance = PrimaryActionAppearance(isEnabled: true)

        #expect(appearance.backgroundHex == PratoPalette.accent)
        #expect(appearance.foregroundHex == PratoPalette.onAccent)
    }

    @Test("Disabled button is a raised surface with secondary text")
    func disabledColors() {
        let appearance = PrimaryActionAppearance(isEnabled: false)

        #expect(appearance.backgroundHex == PratoPalette.surfaceRaised)
        #expect(appearance.foregroundHex == PratoPalette.textSecondary)
    }

    @Test("Text passes WCAG AA in both states", arguments: [true, false])
    func textPassesContrast(isEnabled: Bool) {
        let appearance = PrimaryActionAppearance(isEnabled: isEnabled)
        let ratio = RGB(hex: appearance.foregroundHex).contrastRatio(with: RGB(hex: appearance.backgroundHex))

        #expect(ratio >= 4.5)
    }

    @Test("The button is at least 56 points tall")
    func minimumHeight() {
        #expect(PrimaryActionAppearance.minimumHeight == 56)
    }

    @Test("Pressing shrinks the button, except with Reduce Motion", arguments: [
        (false, false, 1.0), (true, false, 0.97), (true, true, 1.0)
    ])
    func pressedScale(isPressed: Bool, reduceMotion: Bool, expected: Double) {
        #expect(PrimaryActionAppearance.scale(isPressed: isPressed, reduceMotion: reduceMotion) == expected)
    }
}
