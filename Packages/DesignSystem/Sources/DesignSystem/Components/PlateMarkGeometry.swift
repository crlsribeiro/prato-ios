/// Proportions of the app icon (1024 × 1024): a plate ring almost closed, with the cutlery inside.
/// Everything is relative to the outer diameter of the ring, so the mark looks the same at any size.
public enum PlateMarkGeometry {
    private static let iconSide = 1024.0
    private static let iconRingDiameter = 772.0
    private static let iconRingWidth = 60.0

    /// The part of the ring drawn in the icon. The missing part is the person.
    public static let openProgress = 0.8
    public static let closedProgress = 1.0
    static let trackOpacity = 0.22

    public static func lineWidth(diameter: Double) -> Double {
        diameter * iconRingWidth / iconRingDiameter
    }

    /// Side of the icon canvas when its ring has this diameter: the cutlery is drawn on it.
    static func canvasSide(diameter: Double) -> Double {
        diameter * iconSide / iconRingDiameter
    }

    static func glowRadius(diameter: Double) -> Double {
        diameter * 0.08
    }

    /// Outside 0...1 the arc would be drawn wrong or disappear.
    static func clamped(_ progress: Double) -> Double {
        min(max(progress, 0), 1)
    }
}
