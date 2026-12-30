import Core
import Foundation
import Testing
@testable import Prato

@MainActor
@Suite("Camera view model")
struct CameraViewModelTests {
    nonisolated private static let now = Date(timeIntervalSince1970: 1_796_000_000)
    private let saoPaulo = TimeZone(identifier: "America/Sao_Paulo") ?? .gmt

    private func makeViewModel(_ camera: FakeCamera) -> CameraViewModel {
        CameraViewModel(camera: camera, now: { Self.now }, timeZone: saoPaulo)
    }

    // MARK: Permission and start

    @Test("Given camera access was granted, when the screen appears, then the camera is ready")
    func startsWhenAuthorized() async {
        let camera = FakeCamera(status: .authorized)
        let viewModel = makeViewModel(camera)

        await viewModel.start()

        #expect(viewModel.state == .loaded(.ready))
        #expect(await camera.startCalls == 1)
        #expect(await camera.requestAccessCalls == 0)
    }

    @Test(
        "Câmera negada: dado acesso negado, quando abro o app, então vejo Abrir Ajustes e posso usar a galeria",
        .tags(.acceptance)
    )
    func cameraDenied() async throws {
        // Dado
        let camera = FakeCamera(status: .denied)
        let viewModel = makeViewModel(camera)

        // Quando
        await viewModel.start()

        // Então
        #expect(viewModel.state == .failed(.cameraDenied))
        #expect(await camera.startCalls == 0)
        let libraryPhoto = try JPEGFixture.make(width: 800, height: 600)
        await viewModel.pickedFromLibrary(libraryPhoto)
        #expect(viewModel.photo != nil)
    }

    @Test("Given camera access is restricted, then it shows the same no-permission state")
    func restrictedIsDenied() async {
        let viewModel = makeViewModel(FakeCamera(status: .restricted))

        await viewModel.start()

        #expect(viewModel.state == .failed(.cameraDenied))
    }

    @Test("Given permission was never asked, when the user allows it, then the camera starts")
    func asksAndStarts() async {
        let camera = FakeCamera(status: .notDetermined, grantsAccess: true)
        let viewModel = makeViewModel(camera)

        await viewModel.start()

        #expect(await camera.requestAccessCalls == 1)
        #expect(viewModel.state == .loaded(.ready))
    }

    @Test("Given permission was never asked, when the user refuses, then it shows the no-permission state")
    func asksAndIsRefused() async {
        let camera = FakeCamera(status: .notDetermined, grantsAccess: false)
        let viewModel = makeViewModel(camera)

        await viewModel.start()

        #expect(viewModel.state == .failed(.cameraDenied))
        #expect(await camera.startCalls == 0)
    }

    @Test("Given a device without camera (simulator), then it shows unavailable and never asks permission")
    func noCameraOnDevice() async {
        let camera = FakeCamera(available: false, status: .notDetermined)
        let viewModel = makeViewModel(camera)

        await viewModel.start()

        #expect(viewModel.state == .failed(.cameraUnavailable))
        #expect(await camera.requestAccessCalls == 0)
        #expect(await camera.startCalls == 0)
    }

    @Test("Given the session fails to start, when the user tries again and it works, then the camera is ready")
    func retryAfterStartFailure() async {
        let camera = FakeCamera(startError: .cameraUnavailable)
        let viewModel = makeViewModel(camera)

        await viewModel.start()
        #expect(viewModel.state == .failed(.cameraUnavailable))

        await camera.setStartError(nil)
        await viewModel.start()
        #expect(viewModel.state == .loaded(.ready))
    }

    @Test("When the screen goes away, then the session stops")
    func stops() async {
        let camera = FakeCamera()
        let viewModel = makeViewModel(camera)

        let visit = viewModel.newVisit()
        await viewModel.start(visit: visit)
        await viewModel.stop(visit: visit)

        #expect(await camera.stopCalls == 1)
    }

    // MARK: Capture

    @Test("When the shutter is tapped, then the plate gets a thumbnail and the capture time")
    func captureHandsPhotoToPlate() async throws {
        let capturedAt = Date(timeIntervalSince1970: 1_795_000_000)
        let jpeg = try JPEGFixture.make(width: 4032, height: 3024, dateTimeOriginal: "2020:01:01 08:00:00")
        let camera = FakeCamera(captureResult: .success(CapturedPhoto(jpeg: jpeg, takenAt: capturedAt)))
        let viewModel = makeViewModel(camera)
        await viewModel.start()

        await viewModel.capture()

        let photo = try #require(viewModel.photo)
        #expect(photo.takenAt == capturedAt)
        let thumbnail = try #require(photo.thumbnailJPEG)
        #expect(JPEGFixture.pixelSize(of: thumbnail) == .init(width: 256, height: 192))
        #expect(viewModel.shutterCount == 1)
        #expect(viewModel.isCapturing == false)
    }

    @Test("When the capture fails, then it shows the camera as unavailable")
    func captureFails() async {
        let camera = FakeCamera(captureResult: .failure(.cameraUnavailable))
        let viewModel = makeViewModel(camera)
        await viewModel.start()

        await viewModel.capture()

        #expect(viewModel.photo == nil)
        #expect(viewModel.state == .failed(.cameraUnavailable))
    }

    @Test("Before the camera is ready, the shutter does nothing")
    func shutterNeedsReadyCamera() async {
        let camera = FakeCamera(status: .denied)
        let viewModel = makeViewModel(camera)
        await viewModel.start()

        await viewModel.capture()

        #expect(await camera.captureCalls == 0)
        #expect(viewModel.shutterCount == 0)
    }

    @Test("With the photo analysis, the photo also comes in the size that can be sent, from both sources")
    func uploadPhoto() async throws {
        let jpeg = try JPEGFixture.make(width: 4032, height: 3024)
        let camera = FakeCamera(captureResult: .success(CapturedPhoto(jpeg: jpeg, takenAt: Self.now)))
        let viewModel = CameraViewModel(camera: camera, now: { Self.now }, timeZone: saoPaulo, makesUpload: true)
        await viewModel.start()

        await viewModel.capture()
        let captured = try #require(viewModel.photo?.upload)
        #expect(JPEGFixture.pixelSize(of: captured.jpeg) == .init(width: 1024, height: 768))

        viewModel.photoWasShown()
        await viewModel.pickedFromLibrary(jpeg)
        #expect(viewModel.photo?.upload != nil)
    }

    @Test("Without the photo analysis there is no larger photo")
    func noUploadPhoto() async throws {
        let viewModel = makeViewModel(FakeCamera())

        await viewModel.pickedFromLibrary(try JPEGFixture.make(width: 2000, height: 1000))

        #expect(viewModel.photo != nil)
        #expect(viewModel.photo?.upload == nil)
    }

    // MARK: Library

    @Test("Given a library photo taken yesterday, then the meal keeps the photo's date (RN16)")
    func libraryPhotoKeepsItsDate() async throws {
        let viewModel = makeViewModel(FakeCamera())
        let photo = try JPEGFixture.make(width: 800, height: 600, dateTimeOriginal: "2026:12:04 12:47:00")

        await viewModel.pickedFromLibrary(photo)

        let picked = try #require(viewModel.photo)
        // 12:47 in São Paulo is 15:47 UTC.
        #expect(picked.takenAt == Date(timeIntervalSince1970: 1_796_399_220))
        #expect(picked.thumbnailJPEG != nil)
    }

    @Test("Given a library photo without date, then the meal is now")
    func libraryPhotoWithoutDate() async throws {
        let viewModel = makeViewModel(FakeCamera())

        await viewModel.pickedFromLibrary(try JPEGFixture.make(width: 800, height: 600))

        #expect(viewModel.photo?.takenAt == Self.now)
    }

    @Test("Given library data that is not an image, then nothing happens")
    func libraryDataIsNotAnImage() async {
        let viewModel = makeViewModel(FakeCamera())

        await viewModel.pickedFromLibrary(Data("nope".utf8))

        #expect(viewModel.photo == nil)
    }

    @Test("After the plate screen takes the photo, it is cleared so the next one can come")
    func photoIsConsumed() async throws {
        let viewModel = makeViewModel(FakeCamera())
        await viewModel.pickedFromLibrary(try JPEGFixture.make(width: 800, height: 600))

        viewModel.photoWasShown()

        #expect(viewModel.photo == nil)
    }
}
