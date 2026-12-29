import Testing
@testable import DesignSystem

@Suite("Shutter button")
struct ShutterButtonTests {
    @Test("Same button, two sizes: 76 in the camera and 88, with the icon, in the home", arguments: [
        (ShutterAppearance.Style.takesPhoto, 76.0, 64.0, false),
        (.opensCamera, 88, 70, true)
    ])
    func sizes(style: ShutterAppearance.Style, diameter: Double, green: Double, hasIcon: Bool) {
        let appearance = ShutterAppearance(style)

        #expect(appearance.diameter == diameter)
        #expect(appearance.fillDiameter == green)
        #expect((appearance.systemImage != nil) == hasIcon)
        #expect(appearance.diameter >= 44)
    }
}
