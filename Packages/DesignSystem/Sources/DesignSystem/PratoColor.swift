#if canImport(SwiftUI)
import SwiftUI

public extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let rgb = RGB(hex: hex)
        self.init(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: opacity)
    }
}

/// SwiftUI colors for the brand tokens in `PratoPalette`.
public enum PratoColor {
    public static let background = Color(hex: PratoPalette.background)
    public static let surface = Color(hex: PratoPalette.surface)
    public static let surfaceRaised = Color(hex: PratoPalette.surfaceRaised)
    public static let accent = Color(hex: PratoPalette.accent)
    public static let onAccent = Color(hex: PratoPalette.onAccent)
    public static let textPrimary = Color(hex: PratoPalette.textPrimary)
    public static let textSecondary = Color(hex: PratoPalette.textSecondary)
    public static let warning = Color(hex: PratoPalette.warning)
    public static let destructive = Color(hex: PratoPalette.destructive)
    public static let scaleLow = Color(hex: PratoPalette.scaleLow)
    public static let scaleHigh = Color(hex: PratoPalette.scaleHigh)
    public static let healthHeart = Color(hex: PratoPalette.healthHeart)
}
#endif
