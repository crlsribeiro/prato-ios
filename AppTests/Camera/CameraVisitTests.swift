import Core
import Foundation
import Testing
@testable import Prato

/// Camera that writes down what it was told, and can hold the answer to the permission.
private actor SlowCamera: CameraControlling {
    private(set) var log: [String] = []
    private var status: CameraAuthorization
    private var answer: CheckedContinuation<Bool, Never>?
    private var asked: CheckedContinuation<Void, Never>?

    init(status: CameraAuthorization = .authorized) {
        self.status = status
    }

    func isAvailable() -> Bool { true }
    func authorization() -> CameraAuthorization { status }

    func requestAccess() async -> Bool {
        await withCheckedContinuation { continuation in
            answer = continuation
            asked?.resume()
            asked = nil
        }
    }

    func waitUntilAsked() async {
        guard answer == nil else { return }
        await withCheckedContinuation { asked = $0 }
    }

    func allow() {
        status = .authorized
        answer?.resume(returning: true)
    }

    func start() throws(AppError) { log.append("start") }
    func stop() { log.append("stop") }
    func capture() throws(AppError) -> CapturedPhoto { throw .cameraUnavailable }
}

/// Going in and out of the camera quickly: the old screen only leaves at the end of the transition, after the
/// new one is already there.
@MainActor
@Suite("Camera · Visits")
struct CameraVisitTests {
    @Test("A late stop of the old screen does not freeze the new one", .tags(.regression))
    func lateStop() async {
        let camera = SlowCamera()
        let viewModel = CameraViewModel(camera: camera)
        let old = viewModel.newVisit()
        await viewModel.start(visit: old)

        let new = viewModel.newVisit()
        await viewModel.start(visit: new)
        await viewModel.stop(visit: old)

        #expect(await camera.log == ["start", "start"])
        #expect(viewModel.state == .loaded(.ready))

        await viewModel.stop(visit: new)
        #expect(await camera.log == ["start", "start", "stop"])
    }

    @Test("Leaving while iOS asks for the permission never turns the camera on", .tags(.regression))
    func abandonedWhileAsking() async {
        let camera = SlowCamera(status: .notDetermined)
        let viewModel = CameraViewModel(camera: camera)
        let visit = viewModel.newVisit()
        let start = Task { await viewModel.start(visit: visit) }
        await camera.waitUntilAsked()

        await viewModel.stop(visit: visit)
        await camera.allow()
        await start.value

        #expect(await camera.log == ["stop"])
        #expect(viewModel.state != .loaded(.ready))
    }

    @Test("An abandoned start does not change what the new screen shows")
    func abandonedStartIsSilent() async {
        let camera = SlowCamera(status: .notDetermined)
        let viewModel = CameraViewModel(camera: camera)
        let old = viewModel.newVisit()
        let start = Task { await viewModel.start(visit: old) }
        await camera.waitUntilAsked()

        _ = viewModel.newVisit()
        await camera.allow()
        await start.value

        #expect(await camera.log.isEmpty)
        #expect(viewModel.state == .loading)
    }
}
