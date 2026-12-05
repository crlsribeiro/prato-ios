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

    private let camera: any CameraControlling
    private let now: @Sendable () -> Date
    private let timeZone: TimeZone

    init(
        camera: any CameraControlling,
        now: @escaping @Sendable () -> Date = Date.init,
        timeZone: TimeZone = .current
    ) {
        self.camera = camera
        self.now = now
        self.timeZone = timeZone
    }

    /// Checks the camera and the permission, then starts the preview.
    /// No camera on the device (simulator) means "unavailable" without asking for permission.
    func start() async {
        state = .loading
        guard await camera.isAvailable() else {
            state = .failed(.cameraUnavailable)
            return
        }
        guard await hasPermission() else {
            state = .failed(.cameraDenied)
            return
        }
        do throws(AppError) {
            try await camera.start()
            state = .loaded(.ready)
        } catch {
            state = .failed(error)
        }
    }

    func stop() async {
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
            photo = PlatePhoto(thumbnailJPEG: processed.thumbnailJPEG, takenAt: captured.takenAt)
        } catch {
            state = .failed(error)
        }
    }

    /// Works in every state, even without camera permission. The meal date is the photo date (D12).
    func pickedFromLibrary(_ imageData: Data) async {
        let processed = await ThumbnailMaker.make(from: imageData, timeZone: timeZone)
        guard let thumbnail = processed.thumbnailJPEG else { return }
        photo = PlatePhoto(thumbnailJPEG: thumbnail, takenAt: processed.takenAt ?? now())
    }

    func photoWasShown() {
        photo = nil
    }

    private func hasPermission() async -> Bool {
        switch await camera.authorization() {
        case .authorized: true
        case .denied, .restricted: false
        case .notDetermined: await camera.requestAccess()
        }
    }
}
