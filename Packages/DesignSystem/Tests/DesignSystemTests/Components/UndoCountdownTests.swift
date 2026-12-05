import Foundation
import Testing
@testable import DesignSystem

@Suite("Undo countdown")
struct UndoCountdownTests {
    private let start = Date(timeIntervalSinceReferenceDate: 1_000)

    @Test(
        "Progress goes from full to empty in 5 seconds",
        arguments: [(0.0, 1.0), (1.0, 0.8), (2.5, 0.5), (5.0, 0.0), (9.0, 0.0), (-1.0, 1.0)]
    )
    func progress(elapsed: TimeInterval, expected: Double) {
        let countdown = UndoCountdown(startedAt: start)

        #expect(abs(countdown.progress(at: start.addingTimeInterval(elapsed)) - expected) < 0.000_1)
    }

    @Test(
        "Seconds left round up, so the circle never shows 0 while undo still works",
        arguments: [(0.0, 5), (0.1, 5), (1.0, 4), (4.9, 1), (5.0, 0), (7.0, 0)]
    )
    func secondsLeft(elapsed: TimeInterval, expected: Int) {
        let countdown = UndoCountdown(startedAt: start)

        #expect(countdown.secondsLeft(at: start.addingTimeInterval(elapsed)) == expected)
    }

    @Test("It expires exactly at the end of the duration")
    func expires() {
        let countdown = UndoCountdown(startedAt: start)

        #expect(countdown.isExpired(at: start.addingTimeInterval(4.999)) == false)
        #expect(countdown.isExpired(at: start.addingTimeInterval(5)))
    }

    @Test("The default duration is 5 seconds (RN17) and can be changed")
    func duration() {
        #expect(UndoCountdown(startedAt: start).duration == 5)
        #expect(UndoCountdown(startedAt: start, duration: 8).secondsLeft(at: start) == 8)
    }
}
