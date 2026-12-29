import CoreGraphics
import Foundation
import Testing
@testable import Prato

/// The ring that goes from one screen to the next.
@MainActor
@Suite("Navigation · Ring")
struct RingHandoffTests {
    private let ring = CGRect(x: 83, y: 150, width: 236, height: 236)
    private let shutter = CGRect(x: 163, y: 740, width: 76, height: 76)
    private let bars = CGRect(x: 111, y: 80, width: 180, height: 5)

    private func close(_ value: CGFloat, _ expected: CGFloat) -> Bool {
        abs(value - expected) < 0.01
    }

    @Test("With Reduce Motion, without a place or scrolled out of the screen, there is only a fade")
    func onlyFade() {
        let place = RingPlace(mark: ring, progress: 0.8)
        let scrolledOut = RingPlace(mark: ring.offsetBy(dx: 0, dy: -200), progress: 1)

        #expect(RingHandoff(from: place, reduceMotion: true) == nil)
        #expect(RingHandoff(from: nil, reduceMotion: false) == nil)
        #expect(RingHandoff(from: RingPlace(mark: .zero, progress: 1), reduceMotion: false) == nil)
        #expect(RingHandoff(from: scrolledOut, reduceMotion: false) == nil)
        #expect(RingHandoff(from: place, reduceMotion: false) != nil)
    }

    @Test("It starts exactly on the ring of the screen, open or closed")
    func origin() throws {
        let handoff = try #require(RingHandoff(from: RingPlace(mark: ring, progress: 0.8), reduceMotion: false))

        #expect(!handoff.isLanding)
        #expect(handoff.place.frame == ring)
        #expect(handoff.place.progress == 0.8)
        #expect(handoff.place.fill == 0)
        // 7.8% of the diameter, as in the icon.
        #expect(close(handoff.place.lineWidth, 18.34))
    }

    @Test("In the camera it lands on the green of the shutter, closed and full")
    func toTheShutter() throws {
        var handoff = try #require(RingHandoff(from: RingPlace(mark: ring, progress: 0.8), reduceMotion: false))

        handoff.destination = .shutter(shutter)

        #expect(handoff.isLanding)
        #expect(close(handoff.place.frame.width, 64))
        #expect(close(handoff.place.frame.midX, 201))
        #expect(close(handoff.place.frame.midY, 778))
        #expect(handoff.place.progress == 1)
        #expect(handoff.place.fill == 1)
    }

    @Test("In the questionnaire it shrinks to the start of the first bar, without filling")
    func toTheFirstBar() {
        let place = RingPlace.firstBar(of: bars)

        #expect(place.frame.minX == bars.minX)
        #expect(place.frame.midY == bars.midY)
        #expect(place.frame.width < 20)
        #expect(place.fill == 0)
    }

    @Test("In the home it becomes the ring of the day: the total of today or, without a goal, only an outline")
    func toTheDay() {
        let frame = CGRect(x: 53, y: 160, width: 296, height: 296)

        #expect(RingPlace.day(frame, lineWidth: 16, progress: 0.65)
            == RingPlace(frame: frame, lineWidth: 16, progress: 0.65, fill: 0))
        // The outline is in the middle of the line.
        #expect(RingPlace.day(frame, lineWidth: 16, progress: nil)
            == RingPlace(frame: frame.insetBy(dx: 7, dy: 7), lineWidth: 2, progress: 1, fill: 0))
    }

    @Test("The thickness is not tied to the diameter: the ring of the day will be thinner")
    func thickness() {
        let day = RingPlace(frame: CGRect(x: 0, y: 0, width: 296, height: 296), lineWidth: 16, progress: 0.65, fill: 0)

        #expect(day.lineWidth == 16)
        #expect(day.lineWidth < RingPlace(mark: day.frame, progress: 1).lineWidth)
    }
}
