import Testing
@testable import DesignSystem

@Suite("RGB")
struct RGBTests {
    @Test("Given a hex value, then each channel is split from 0 to 1")
    func splitsHexIntoChannels() {
        let accent = RGB(hex: 0x9BE15D)

        #expect(accent.red == 155.0 / 255.0)
        #expect(accent.green == 225.0 / 255.0)
        #expect(accent.blue == 93.0 / 255.0)
    }

    @Test("Black on white has the maximum contrast ratio of 21:1")
    func blackOnWhiteIsMaximumContrast() {
        let ratio = RGB(hex: 0x000000).contrastRatio(with: RGB(hex: 0xFFFFFF))

        #expect(abs(ratio - 21) < 0.01)
    }

    @Test("Contrast ratio does not depend on the order of the colors")
    func contrastIsSymmetric() {
        let accent = RGB(hex: 0x9BE15D)
        let black = RGB(hex: 0x0B0B0B)

        #expect(accent.contrastRatio(with: black) == black.contrastRatio(with: accent))
    }
}
