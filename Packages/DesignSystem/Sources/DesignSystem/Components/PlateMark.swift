#if canImport(SwiftUI)
import SwiftUI

/// The plate of the app icon: a green ring, open at 80% or closed, with anything in the middle.
/// `progress` and `rotation` animate with `withAnimation`; the caller decides what to do with Reduce Motion.
/// Decorative: VoiceOver skips it, and the screen says the same thing in words.
public struct PlateMark<Center: View>: View {
    private let diameter: CGFloat
    private let lineWidth: CGFloat
    private let progress: Double
    private let rotation: Angle
    private let glows: Bool
    private let center: Center

    /// - Parameter lineWidth: `nil` keeps the proportion of the icon.
    public init(
        diameter: CGFloat,
        lineWidth: CGFloat? = nil,
        progress: Double = PlateMarkGeometry.openProgress,
        rotation: Angle = .zero,
        glows: Bool = true,
        @ViewBuilder center: () -> Center
    ) {
        self.diameter = diameter
        self.lineWidth = lineWidth ?? PlateMarkGeometry.lineWidth(diameter: diameter)
        self.progress = progress
        self.rotation = rotation
        self.glows = glows
        self.center = center()
    }

    public var body: some View {
        ZStack {
            Circle()
                .inset(by: lineWidth / 2)
                .stroke(PratoColor.accent.opacity(PlateMarkGeometry.trackOpacity), lineWidth: lineWidth)
            Circle()
                .inset(by: lineWidth / 2)
                .trim(from: 0, to: PlateMarkGeometry.clamped(progress))
                .stroke(PratoColor.accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                // Starts at the top, as in the icon.
                .rotationEffect(.degrees(-90) + rotation)
                .shadow(
                    color: glows ? PratoColor.accent.opacity(0.45) : .clear,
                    radius: PlateMarkGeometry.glowRadius(diameter: diameter)
                )
            center
        }
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
    }
}

/// The cutlery of the icon, in the size and place it has inside a ring of this diameter.
public struct PlateCutlery: View {
    private let diameter: CGFloat

    public init(diameter: CGFloat) {
        self.diameter = diameter
    }

    public var body: some View {
        let side = PlateMarkGeometry.canvasSide(diameter: diameter)
        CutleryShape()
            .fill(PratoColor.textPrimary)
            .frame(width: side, height: side)
            // The canvas is larger than the ring; the layout only sees the ring.
            .frame(width: diameter, height: diameter)
    }
}

#Preview("Icon, glyph and closed") {
    VStack(spacing: 32) {
        PlateMark(diameter: 236) { PlateCutlery(diameter: 236) }
        PlateMark(diameter: 56, glows: false) { PlateCutlery(diameter: 56) }
        PlateMark(diameter: 44, progress: 1, glows: false) { Text(verbatim: "A") }
    }
    .padding()
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}

#Preview("Closing") {
    @Previewable @State var isClosed = false
    VStack(spacing: 32) {
        PlateMark(diameter: 236, progress: isClosed ? 1 : 0.8) {
            PlateCutlery(diameter: 236).opacity(isClosed ? 0 : 1)
        }
        Button("Close") { withAnimation(.easeOut(duration: 0.45)) { isClosed.toggle() } }
    }
    .padding()
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}

/// Reduce Motion: the open and the closed ring cross-fade; nothing turns or grows.
#Preview("Closing, Reduce Motion") {
    @Previewable @State var isClosed = false
    VStack(spacing: 32) {
        ZStack {
            PlateMark(diameter: 236) { PlateCutlery(diameter: 236) }.opacity(isClosed ? 0 : 1)
            PlateMark(diameter: 236, progress: 1) { EmptyView() }.opacity(isClosed ? 1 : 0)
        }
        Button("Close") { withAnimation(.easeInOut(duration: 0.2)) { isClosed.toggle() } }
    }
    .padding()
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}
#endif
