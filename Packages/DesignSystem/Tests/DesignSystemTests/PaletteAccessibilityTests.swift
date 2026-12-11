import Testing
@testable import DesignSystem

/// WCAG 2.2: normal text needs at least 4.5:1 against its background.
@Suite("Palette accessibility")
struct PaletteAccessibilityTests {
    static let textTokens: [(name: String, hex: UInt32)] = [
        ("textPrimary", PratoPalette.textPrimary),
        ("textSecondary", PratoPalette.textSecondary),
        ("accent", PratoPalette.accent),
        ("warning", PratoPalette.warning)
    ]

    static let backgrounds: [UInt32] = [
        PratoPalette.background,
        PratoPalette.surface,
        PratoPalette.surfaceRaised
    ]

    @Test(
        "Every text color passes WCAG AA on every dark surface",
        arguments: textTokens, backgrounds
    )
    func textPassesContrast(token: (name: String, hex: UInt32), background: UInt32) {
        let ratio = RGB(hex: token.hex).contrastRatio(with: RGB(hex: background))

        #expect(ratio >= 4.5, "\(token.name) has \(ratio):1")
    }

    @Test(
        "The Apple Health heart is visible on every dark surface (icon, non-text ≥ 3:1)",
        arguments: backgrounds
    )
    func healthHeartPassesIconContrast(background: UInt32) {
        let ratio = RGB(hex: PratoPalette.healthHeart).contrastRatio(with: RGB(hex: background))

        #expect(ratio >= 3, "healthHeart has \(ratio):1")
    }

    @Test("Text on the accent button passes WCAG AA")
    func textOnAccentButtonPassesContrast() {
        let ratio = RGB(hex: PratoPalette.onAccent).contrastRatio(with: RGB(hex: PratoPalette.accent))

        #expect(ratio >= 4.5)
    }
}
