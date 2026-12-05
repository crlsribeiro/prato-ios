import Foundation
import Testing
@testable import DesignSystem

@Suite("Confidence ring")
struct ConfidenceRingTests {
    @Test("Weighed result draws a solid accent ring with a glow")
    func weighedIsSolidAccent() {
        let appearance = ConfidenceRingAppearance(.weighed(kcal: 640, marginPercent: 15))

        #expect(appearance.isDashed == false)
        #expect(appearance.dash == [1, 0])
        #expect(appearance.strokeHex == PratoPalette.accent)
        #expect(appearance.glows)
        #expect(appearance.numberBaseSize == 56)
    }

    @Test("Photo estimate draws a dashed secondary ring with a smaller number")
    func photoIsDashedSecondary() {
        let appearance = ConfidenceRingAppearance(.photo(low: 520, high: 760))

        #expect(appearance.isDashed)
        #expect(appearance.dash == [4, 8])
        #expect(appearance.strokeHex == PratoPalette.textSecondary)
        #expect(appearance.glows == false)
        #expect(appearance.numberBaseSize == 40)
    }

    @Test("Before a result the ring is dashed and shows a question mark")
    func awaitingIsDashedWithQuestionMark() {
        let appearance = ConfidenceRingAppearance(.awaiting)

        #expect(appearance.isDashed)
        #expect(appearance.strokeHex == PratoPalette.textSecondary)
        #expect(appearance.symbol == "?")
    }

    @Test("A failed calculation is dashed in the warning color and shows no number")
    func failedIsDashedWarning() {
        let appearance = ConfidenceRingAppearance(.failed)

        #expect(appearance.isDashed)
        #expect(appearance.strokeHex == PratoPalette.warning)
        #expect(appearance.symbol == nil)
        #expect(appearance.systemImage == "exclamationmark.triangle")
    }

    @Test("Confidence is never told by color alone: weighed and photo differ in shape")
    func confidenceDiffersInShape() {
        let weighed = ConfidenceRingAppearance(.weighed(kcal: 640, marginPercent: 15))
        let photo = ConfidenceRingAppearance(.photo(low: 520, high: 760))

        #expect(weighed.isDashed != photo.isDashed)
    }

    @Test(
        "The number follows the locale",
        arguments: [
            (ConfidenceRingState.weighed(kcal: 640, marginPercent: 15), "pt_BR", String?("640")),
            (.weighed(kcal: 1_240, marginPercent: 15), "pt_BR", "1.240"),
            (.weighed(kcal: 1_240, marginPercent: 15), "en_US", "1,240"),
            (.photo(low: 520, high: 760), "pt_BR", "520–760"),
            (.photo(low: 1_040, high: 1_560), "pt_BR", "1.040–1.560"),
            (.awaiting, "pt_BR", nil),
            (.failed, "pt_BR", nil)
        ]
    )
    func formatsNumber(state: ConfidenceRingState, locale: String, expected: String?) {
        #expect(state.numberText(locale: Locale(identifier: locale)) == expected)
    }

    @Test(
        "The number grows with Dynamic Type up to 1.6 times",
        arguments: [(1.0, 56.0), (1.3, 72.8), (1.6, 89.6), (2.5, 89.6), (0.8, 44.8)]
    )
    func numberSizeIsCapped(scale: Double, expected: Double) {
        let size = ConfidenceRingAppearance.scaledSize(56, by: scale)

        #expect(abs(size - expected) < 0.001)
    }
}
