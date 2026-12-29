import Testing
@testable import DesignSystem

/// WCAG 2.2: normal text needs at least 4.5:1 against its background.
@Suite("Palette accessibility")
struct PaletteAccessibilityTests {
    static let textTokens: [(name: String, hex: UInt32)] = [
        ("textPrimary", PratoPalette.textPrimary),
        ("textSecondary", PratoPalette.textSecondary),
        ("accent", PratoPalette.accent),
        ("warning", PratoPalette.warning),
        ("destructive", PratoPalette.destructive)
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

    @Test(
        "The colors of the BMI scale are visible on every dark surface (graphics, non-text ≥ 3:1)",
        arguments: BMIScaleTone.allCases, backgrounds
    )
    func scalePassesGraphicContrast(tone: BMIScaleTone, background: UInt32) {
        let ratio = RGB(hex: tone.hex).contrastRatio(with: RGB(hex: background))

        #expect(ratio >= 3, "\(tone) has \(ratio):1")
    }

    @Test("Account actions pass WCAG AA on a cell of a sheet (#2C2C2E)", arguments: [
        PratoPalette.accent, PratoPalette.destructive
    ])
    func actionsPassOnSheetCells(hex: UInt32) {
        let ratio = RGB(hex: hex).contrastRatio(with: RGB(hex: 0x2C2C2E))

        #expect(ratio >= 4.5, "\(ratio):1")
    }

    @Test("Text on the accent button passes WCAG AA")
    func textOnAccentButtonPassesContrast() {
        let ratio = RGB(hex: PratoPalette.onAccent).contrastRatio(with: RGB(hex: PratoPalette.accent))

        #expect(ratio >= 4.5)
    }
}
