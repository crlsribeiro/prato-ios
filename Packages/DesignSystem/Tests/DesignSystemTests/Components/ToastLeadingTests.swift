import Foundation
import Testing
@testable import DesignSystem

@Suite("Toast leading")
struct ToastLeadingTests {
    private let start = Date(timeIntervalSinceReferenceDate: 1_000)

    @Test("Waiting for the permission: full ring, not counting (RN7)")
    func waitingIsFullAndStill() {
        let leading = ToastLeading.waiting(duration: 5)

        #expect(leading.ringProgress(at: start) == 1)
        #expect(leading.ringProgress(at: start.addingTimeInterval(60)) == 1)
        #expect(leading.secondsShown(at: start.addingTimeInterval(60)) == 5)
        #expect(leading.showsRing)
    }

    @Test("With VoiceOver the still ring shows the longer window")
    func waitingWithLongerWindow() {
        #expect(ToastLeading.waiting(duration: 10).secondsShown(at: start) == 10)
    }

    @Test("Counting follows the undo countdown")
    func countingFollowsCountdown() {
        let leading = ToastLeading.countdown(UndoCountdown(startedAt: start))

        #expect(leading.ringProgress(at: start.addingTimeInterval(2.5)) == 0.5)
        #expect(leading.secondsShown(at: start.addingTimeInterval(1)) == 4)
        #expect(leading.showsRing)
    }

    @Test("A symbol has no ring and no seconds")
    func symbolHasNoRing() {
        let leading = ToastLeading.symbol(name: "heart.fill", tint: .healthHeart, effect: .bounce)

        #expect(leading.ringProgress(at: start) == nil)
        #expect(leading.secondsShown(at: start) == nil)
        #expect(!leading.showsRing)
    }

    @Test("Reduce Motion turns pulse and bounce off", arguments: [
        (ToastSymbolEffect.pulse, false, ToastSymbolEffect.pulse),
        (.bounce, false, .bounce),
        (.pulse, true, .none),
        (.bounce, true, .none),
        (.none, false, .none)
    ])
    func effectWithReduceMotion(effect: ToastSymbolEffect, reduceMotion: Bool, expected: ToastSymbolEffect) {
        #expect(effect.applied(reduceMotion: reduceMotion) == expected)
    }

    @Test("Each tint is a palette token", arguments: [
        (ToastTint.accent, PratoPalette.accent),
        (.healthHeart, PratoPalette.healthHeart),
        (.warning, PratoPalette.warning),
        (.textSecondary, PratoPalette.textSecondary)
    ])
    func tintTokens(tint: ToastTint, hex: UInt32) {
        #expect(tint.hex == hex)
    }

    @Test("Every symbol tint is visible on the toast (non-text contrast ≥ 3:1)", arguments: ToastTint.allCases)
    func tintContrast(tint: ToastTint) {
        let ratio = RGB(hex: tint.hex).contrastRatio(with: RGB(hex: PratoPalette.surfaceRaised))

        #expect(ratio >= 3)
    }
}
