import Testing
@testable import DesignSystem

@Suite("Confidence badge")
struct ConfidenceBadgeTests {
    @Test("Weighed badge is a filled capsule with the scale icon")
    func weighedIsFilled() {
        let appearance = ConfidenceBadgeAppearance(level: .weighed, size: .regular)

        #expect(appearance.isFilled)
        #expect(appearance.hasCapsule)
        #expect(appearance.systemImage == "scalemass.fill")
        #expect(appearance.titleKey == "confidence.weighed")
        #expect(appearance.foregroundHex == PratoPalette.onAccent)
    }

    @Test("Photo badge is an outlined capsule with the viewfinder icon")
    func photoIsOutlined() {
        let appearance = ConfidenceBadgeAppearance(level: .photo, size: .regular)

        #expect(appearance.isFilled == false)
        #expect(appearance.hasCapsule)
        #expect(appearance.systemImage == "camera.viewfinder")
        #expect(appearance.titleKey == "confidence.photo")
        #expect(appearance.foregroundHex == PratoPalette.textSecondary)
    }

    @Test(
        "Compact badge uses the short title and only a colored icon",
        arguments: [
            (ConfidenceLevel.weighed, "confidence.weighed.short", PratoPalette.accent),
            (.photo, "confidence.photo.short", PratoPalette.textSecondary)
        ]
    )
    func compactUsesShortTitle(level: ConfidenceLevel, key: String, iconHex: UInt32) {
        let appearance = ConfidenceBadgeAppearance(level: level, size: .compact)

        #expect(appearance.titleKey == key)
        #expect(appearance.hasCapsule == false)
        #expect(appearance.iconHex == iconHex)
    }

    @Test("Each level has its own icon, so color is never the only cue")
    func levelsHaveDifferentIcons() {
        let icons = Set(ConfidenceLevel.allCases.map { level in
            ConfidenceBadgeAppearance(level: level, size: .regular).systemImage
        })

        #expect(icons.count == ConfidenceLevel.allCases.count)
    }
}
