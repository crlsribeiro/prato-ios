import Core
import CoreGraphics
import Foundation
import Testing
@testable import Prato

/// The ring closes and becomes the shutter (login, PR 1k).
@MainActor
@Suite("Login · Motion")
struct LoginMotionTests {
    private let ring = CGRect(x: 83, y: 150, width: 236, height: 236)
    private let shutter = CGRect(x: 163, y: 740, width: 76, height: 76)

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

    // MARK: From the ring to the shutter

    @Test("With Reduce Motion, or without a place, there is only a fade")
    func reduceMotion() {
        #expect(PlateHandoff(ring: ring, reduceMotion: true) == nil)
        #expect(PlateHandoff(ring: nil, reduceMotion: false) == nil)
        #expect(PlateHandoff(ring: .zero, reduceMotion: false) == nil)
        #expect(PlateHandoff(ring: ring, reduceMotion: false) != nil)
    }

    @Test("It starts exactly on the ring and lands on the green of the shutter")
    func places() throws {
        var handoff = try #require(PlateHandoff(ring: ring, reduceMotion: false))
        #expect(handoff.scale == 1)
        #expect(handoff.progress == 0.8)
        #expect(PlateHandoff(ring: ring, isClosed: true, reduceMotion: false)?.progress == 1)
        #expect(handoff.center == CGPoint(x: 201, y: 268))

        handoff.shutter = shutter

        #expect(abs(handoff.scale * ring.width - 64) < 0.001)
        #expect(handoff.center == CGPoint(x: 201, y: 778))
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
