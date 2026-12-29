import Core
import Foundation
import Testing
@testable import Prato

/// The times of the entry (login, PR 1k). Where the ring goes is in `RingHandoffTests`.
@MainActor
@Suite("Login · Motion")
struct LoginMotionTests {
    // MARK: Times

    @Test("The welcome takes 0.45 s to close and 0.9 s still; about 1.7 s to the camera")
    func welcome() {
        #expect(LoginTiming.closing == .milliseconds(450))
        #expect(LoginTiming.greeting(voiceOver: false) == .milliseconds(900))
        #expect(LoginTiming.closing + LoginTiming.greeting + LoginTiming.handoff == .milliseconds(1_700))
    }

    @Test("With VoiceOver the camera waits for the announcement")
    func voiceOver() {
        #expect(LoginTiming.greeting(voiceOver: true) == .seconds(5))
    }

    @Test("Continuar sem conta: a câmera aparece e começa em menos de 1 segundo", .tags(.acceptance))
    func continueWithoutAccountIsFast() {
        #expect(LoginTiming.oneFrame + LoginTiming.handoff < .seconds(1))
        #expect(LoginTiming.oneFrame + LoginTiming.cameraStartDelay < .seconds(1))
    }

    @Test("The camera request waits for the whole transition")
    func cameraRequestDoesNotCoverTheTransition() {
        #expect(LoginTiming.cameraStartDelay >= LoginTiming.handoff + LoginTiming.fade)
    }

    @Test("Durations become seconds for the animations")
    func seconds() {
        #expect(abs(LoginTiming.handoff.seconds - 0.35) < 0.0001)
        #expect(Duration.seconds(2).seconds == 2)
    }

    // MARK: Camera start

    @Test("Only the camera right after the entry waits")
    func startDelay() {
        let plate = PlateTestRig()
        let router = AppRouter(
            camera: CameraViewModel(camera: FakeCamera()),
            today: TodayTestRig().makeViewModel(),
            account: AccountTestRig().makeSession(),
            makePlate: { _ in plate.makeViewModel() }
        )
        #expect(router.cameraStartDelay == .zero)

        router.loginFinished()
        #expect(router.cameraStartDelay == LoginTiming.cameraStartDelay)

        router.openToday()
        router.openCamera()
        #expect(router.cameraStartDelay == .zero)
    }
}
