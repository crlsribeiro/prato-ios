/// Brand color tokens as hex values (dark theme).
/// Contrast between these tokens is enforced by `PaletteAccessibilityTests`.
public enum PratoPalette {
    public static let background: UInt32 = 0x0B0B0B
    public static let surface: UInt32 = 0x141414
    public static let surfaceRaised: UInt32 = 0x1C1C1C
    public static let accent: UInt32 = 0x9BE15D
    public static let onAccent: UInt32 = 0x0B0B0B
    public static let textPrimary: UInt32 = 0xF5F1E8
    public static let textSecondary: UInt32 = 0xA8A29A
    /// Amber for "check this" states (weight out of range, failed calculation). Never the only cue.
    public static let warning: UInt32 = 0xE8B04B
    /// Actions that delete. Lighter than the system red, which is too dark on the grouped cells.
    public static let destructive: UInt32 = 0xFF6961
    /// Blue of the lowest range of the BMI scale. Graphics only, never text.
    public static let scaleLow: UInt32 = 0x6CB8F0
    /// Orange of the highest range of the BMI scale: away from red on purpose. Graphics only, never text.
    public static let scaleHigh: UInt32 = 0xE07B4F
    /// Pink of the Apple Health heart (dark mode). Icons only, never text.
    public static let healthHeart: UInt32 = 0xFF375F
}
