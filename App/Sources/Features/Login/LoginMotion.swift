import Foundation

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
    /// The ring goes to its place in the next screen while it appears.
    static let handoff: Duration = .milliseconds(350)
    /// The ring of the result empties to become the day.
    static let resultToHome: Duration = .milliseconds(600)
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
