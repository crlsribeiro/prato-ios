#if canImport(SwiftUI)
import SwiftUI

/// Fork and knife of the app icon. Drawn on the whole icon canvas (1024 × 1024), so it lands in the same
/// place inside the ring. `fork.knife` from SF Symbols is another drawing.
public struct CutleryShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let origin = CGPoint(x: rect.midX - side / 2, y: rect.midY - side / 2)
        return Self.fork.union(Self.knife).applying(
            CGAffineTransform(translationX: origin.x, y: origin.y).scaledBy(x: side / 1024, y: side / 1024)
        )
    }

    private static var fork: Path {
        var tines = Path()
        for x in [346.0, 406, 467] {
            tines.addRoundedRect(
                in: CGRect(x: x, y: 275, width: 36, height: 175),
                cornerSize: CGSize(width: 18, height: 18)
            )
        }
        var head = Path()
        head.move(to: CGPoint(x: 346, y: 425))
        head.addLine(to: CGPoint(x: 503, y: 425))
        head.addCurve(
            to: CGPoint(x: 450, y: 551),
            control1: CGPoint(x: 503, y: 485),
            control2: CGPoint(x: 484, y: 527)
        )
        head.addLine(to: CGPoint(x: 398, y: 551))
        head.addCurve(
            to: CGPoint(x: 346, y: 425),
            control1: CGPoint(x: 364, y: 527),
            control2: CGPoint(x: 346, y: 485)
        )
        head.closeSubpath()
        let handle = Path(roundedRect: CGRect(x: 398, y: 500, width: 52, height: 249), cornerRadius: 26)
        return tines.union(head).union(handle)
    }

    private static var knife: Path {
        var blade = Path()
        blade.move(to: CGPoint(x: 678, y: 275))
        blade.addCurve(
            to: CGPoint(x: 600, y: 485),
            control1: CGPoint(x: 625, y: 290),
            control2: CGPoint(x: 600, y: 390)
        )
        blade.addCurve(
            to: CGPoint(x: 607, y: 585),
            control1: CGPoint(x: 600, y: 525),
            control2: CGPoint(x: 603, y: 560)
        )
        blade.addQuadCurve(to: CGPoint(x: 627, y: 611), control: CGPoint(x: 611, y: 611))
        blade.addLine(to: CGPoint(x: 678, y: 611))
        blade.closeSubpath()
        let handle = Path(roundedRect: CGRect(x: 627, y: 540, width: 51, height: 209), cornerRadius: 25.5)
        return blade.union(handle)
    }
}
#endif
