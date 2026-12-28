import DesignSystem
import SwiftUI

/// How long each part of the entry takes (design: "Tempos do caminho feliz"). Plain values, tested without UI.
enum LoginTiming {
    /// The ring draws itself from 0 to 80%. The buttons already work.
    static let arrival: Duration = .milliseconds(700)
    /// Shorter waits show nothing, so a fast answer does not blink.
    static let loadingDelay: Duration = .milliseconds(300)
    /// One slow turn of the ring while Apple answers.
    static let turn: Duration = .milliseconds(2_400)
    /// The ring closes around the name; the haptic comes with the closed ring.
    static let closing: Duration = .milliseconds(450)
    /// "Olá, Ana" stays still.
    static let greeting: Duration = .milliseconds(900)
    /// The ring shrinks into the shutter while the camera appears.
    static let handoff: Duration = .milliseconds(350)
    static let oneFrame: Duration = .milliseconds(17)
    /// Reduce Motion: fades instead of movement.
    static let fade: Duration = .milliseconds(200)
    /// iOS asks for the camera only after this, so the alert never covers the way to the camera.
    static let cameraStartDelay: Duration = .milliseconds(600)

    /// With VoiceOver the camera waits for the end of the announcement; this is only the limit.
    static func greeting(voiceOver: Bool) -> Duration {
        voiceOver ? .seconds(5) : greeting
    }
}

extension Duration {
    /// For SwiftUI animations, which take seconds.
    var seconds: Double {
        let parts = components
        return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
    }
}

/// The ring on its way from the entry to the shutter, above both screens. Frames in global coordinates.
struct PlateHandoff: Equatable {
    /// The button of the camera (see `CameraScreen`): the green inside its white border.
    static let shutterFillRatio: CGFloat = 64.0 / 76.0

    let ring: CGRect
    /// Closed after signing in; open, as in the icon, without an account.
    let progress: Double
    /// Known when the camera is on screen.
    var shutter: CGRect?

    /// `nil`: only a fade, with Reduce Motion or before the ring has a place.
    init?(ring: CGRect?, isClosed: Bool = false, reduceMotion: Bool) {
        guard let ring, ring.width > 0, !reduceMotion else { return nil }
        self.ring = ring
        progress = isClosed ? PlateMarkGeometry.closedProgress : PlateMarkGeometry.openProgress
    }

    var center: CGPoint {
        let place = shutter ?? ring
        return CGPoint(x: place.midX, y: place.midY)
    }

    var scale: CGFloat {
        guard let shutter else { return 1 }
        return shutter.width * Self.shutterFillRatio / ring.width
    }
}

/// Draws the handoff: the ring closes, fills with green and lands on the shutter.
struct PlateHandoffView: View {
    let handoff: PlateHandoff
    let onDone: () -> Void

    private var isLanding: Bool { handoff.shutter != nil }

    var body: some View {
        GeometryReader { proxy in
            let origin = proxy.frame(in: .global).origin
            PlateMark(
                diameter: handoff.ring.width,
                progress: isLanding ? PlateMarkGeometry.closedProgress : handoff.progress
            ) {
                Circle()
                    .fill(PratoColor.accent)
                    .opacity(isLanding ? 1 : 0)
            }
            .scaleEffect(handoff.scale)
            .position(x: handoff.center.x - origin.x, y: handoff.center.y - origin.y)
            .animation(.easeInOut(duration: LoginTiming.handoff.seconds), value: isLanding)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: isLanding) {
            // Without a shutter to land on, it must not stay over the camera.
            do {
                try await Task.sleep(for: isLanding ? LoginTiming.handoff : LoginTiming.cameraStartDelay)
                onDone()
            } catch {
                // The shutter appeared: the next task finishes it.
            }
        }
    }
}
