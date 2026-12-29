import DesignSystem
import SwiftUI

/// A ring on the screen, in global coordinates.
struct RingPlace: Equatable {
    var frame: CGRect
    var lineWidth: CGFloat
    /// The part of the circle that is drawn, from 0 to 1.
    var progress: Double
    /// 1 on the shutter, which is all green, and 0 elsewhere.
    var fill: Double
}

extension RingPlace {
    /// A `PlateMark`, with the proportions of the icon.
    init(mark frame: CGRect, progress: Double, fill: Double = 0) {
        self.init(
            frame: frame,
            lineWidth: PlateMarkGeometry.lineWidth(diameter: frame.width),
            progress: progress,
            fill: fill
        )
    }

    /// The green inside the white border of the button (see `CameraScreen`).
    static func shutter(_ button: CGRect) -> Self {
        let inset = button.width * (1 - 64.0 / 76.0) / 2
        return Self(mark: button.insetBy(dx: inset, dy: inset), progress: PlateMarkGeometry.closedProgress, fill: 1)
    }

    /// The ring of the day: the part already eaten or, without a goal, only an outline.
    static func day(_ frame: CGRect, lineWidth: CGFloat, progress: Double?) -> Self {
        guard let progress else {
            let inset = (lineWidth - 2) / 2
            return Self(frame: frame.insetBy(dx: inset, dy: inset), lineWidth: 2, progress: 1, fill: 0)
        }
        return Self(frame: frame, lineWidth: lineWidth, progress: progress, fill: 0)
    }

    /// The left end of the progress of the questionnaire, from where the first bar lights.
    static func firstBar(of bars: CGRect) -> Self {
        let diameter = 12.0
        return Self(
            mark: CGRect(x: bars.minX, y: bars.midY - diameter / 2, width: diameter, height: diameter),
            progress: PlateMarkGeometry.closedProgress
        )
    }
}

/// The ring on its way from one screen to the next, above both.
struct RingHandoff: Equatable {
    let origin: RingPlace
    /// Known when the next screen is there and says where its ring is.
    var destination: RingPlace?
    /// How long it takes to land.
    var duration = LoginTiming.handoff

    /// `nil`: only a fade, with Reduce Motion or when the ring is not on screen.
    init?(from origin: RingPlace?, reduceMotion: Bool) {
        guard let origin, origin.frame.width > 0, origin.frame.minY >= 0, !reduceMotion else { return nil }
        self.origin = origin
    }

    var isLanding: Bool { destination != nil }
    var place: RingPlace { destination ?? origin }
}

/// Draws the handoff until it lands.
struct RingHandoffView: View {
    let handoff: RingHandoff
    let onDone: () -> Void

    var body: some View {
        let place = handoff.place
        GeometryReader { proxy in
            let origin = proxy.frame(in: .global).origin
            PlateMark(diameter: place.frame.width, lineWidth: place.lineWidth, progress: place.progress) {
                Circle()
                    .fill(PratoColor.accent)
                    .opacity(place.fill)
            }
            .position(x: place.frame.midX - origin.x, y: place.frame.midY - origin.y)
            .animation(.easeInOut(duration: handoff.duration.seconds), value: handoff.isLanding)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: handoff.isLanding) {
            // Without a place to land on, it must not stay over the next screen.
            do {
                try await Task.sleep(for: handoff.isLanding ? handoff.duration : LoginTiming.cameraStartDelay)
                onDone()
            } catch {
                // The place appeared: the next task finishes it.
            }
        }
    }
}

/// What the questionnaire knows about the ring that comes from the entry and goes to the home or to the camera.
/// Travels in the environment: the first bar is deep in the bar of the system.
struct QuestionnaireRing {
    /// Still on its way: the first bar lights when it lands.
    var isArriving = false
    /// The ring of the result is already on its way, drawn above it.
    var hasLeft = false
    var onBars: @MainActor (CGRect) -> Void = { _ in }
    var onResult: @MainActor (CGRect) -> Void = { _ in }
}

extension EnvironmentValues {
    @Entry var questionnaireRing = QuestionnaireRing()
}
