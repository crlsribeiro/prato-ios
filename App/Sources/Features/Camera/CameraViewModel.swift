import Core
import Foundation
import Observation

@MainActor
@Observable
final class CameraViewModel {
    /// The only loaded content of the camera screen: the live preview is running.
    enum Content: Equatable, Sendable {
        case ready
    }

    private(set) var state: ViewState<Content> = .idle
    private(set) var isCapturing = false
    /// Bumped on every shutter tap; drives the light haptic.
    private(set) var shutterCount = 0
    /// Set when a photo is ready for the plate screen. Cleared by `photoWasShown()`.
    private(set) var photo: PlatePhoto?

    /// The last time the camera screen opened. What an older one asks for no longer counts.
    private var currentVisit = 0
    private let camera: any CameraControlling
    private let now: @Sendable () -> Date
    private let timeZone: TimeZone
    /// The `photoAnalysis` flag: the photo also comes in the size that can be sent.
    private let makesUpload: Bool

    init(
        camera: any CameraControlling,
        now: @escaping @Sendable () -> Date = Date.init,
        timeZone: TimeZone = .current,
        makesUpload: Bool = false
    ) {
        self.camera = camera
        self.now = now
        self.timeZone = timeZone
        self.makesUpload = makesUpload
    }

    /// Checks the camera and the permission, then starts the preview.
    /// No camera on the device (simulator) means "unavailable" without asking for permission.
    /// Stops halfway, in silence, when the screen is gone or another one opened.
    func start(visit: Int? = nil) async {
        let visit = visit ?? newVisit()
        guard visit == currentVisit else { return }
        state = .loading
        let isAvailable = await camera.isAvailable()
        guard visit == currentVisit else { return }
        guard isAvailable else {
            state = .failed(.cameraUnavailable)
            return
        }
        let isAllowed = await hasPermission()
        guard visit == currentVisit else { return }
        guard isAllowed else {
            state = .failed(.cameraDenied)
            return
        }
        let result: ViewState<Content>
        do throws(AppError) {
            try await camera.start()
            result = .loaded(.ready)
        } catch {
            result = .failed(error)
        }
        if visit == currentVisit { state = result }
    }

    /// Each time the camera screen opens gets a number: the old screen only leaves at the end of the
    /// transition, and its `stop` would freeze the image of the new one.
    func newVisit() -> Int {
        currentVisit += 1
        return currentVisit
    }

    func stop(visit: Int) async {
        guard visit == currentVisit else { return }
        currentVisit += 1
        await camera.stop()
    }

    func capture() async {
        guard state.value == .ready, !isCapturing else { return }
        isCapturing = true
        shutterCount += 1
        defer { isCapturing = false }
        do throws(AppError) {
            let captured = try await camera.capture()
            let processed = await ThumbnailMaker.make(from: captured.jpeg, timeZone: timeZone)
            let upload = await uploadPhoto(from: captured.jpeg)
            photo = PlatePhoto(thumbnailJPEG: processed.thumbnailJPEG, takenAt: captured.takenAt, upload: upload)
        } catch {
            state = .failed(error)
        }
    }

    /// Works in every state, even without camera permission. The meal date is the photo date (D12).
    func pickedFromLibrary(_ imageData: Data) async {
        let processed = await ThumbnailMaker.make(from: imageData, timeZone: timeZone)
        guard let thumbnail = processed.thumbnailJPEG else { return }
        let upload = await uploadPhoto(from: imageData)
        photo = PlatePhoto(thumbnailJPEG: thumbnail, takenAt: processed.takenAt ?? now(), upload: upload)
    }

    func photoWasShown() {
        photo = nil
    }

    private func uploadPhoto(from imageData: Data) async -> UploadPhoto? {
        makesUpload ? await UploadPhotoMaker.make(from: imageData) : nil
    }

    private func hasPermission() async -> Bool {
        switch await camera.authorization() {
        case .authorized: true
        case .denied, .restricted: false
        case .notDetermined: await camera.requestAccess()
        }
    }
}
