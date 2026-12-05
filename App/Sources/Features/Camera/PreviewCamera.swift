#if DEBUG
import Core
import Foundation

/// Camera for SwiftUI previews: no AVFoundation, fixed answers.
struct PreviewCamera: CameraControlling {
    var available = true
    var status: CameraAuthorization = .authorized
    var startError: AppError?

    func isAvailable() async -> Bool {
        available
    }

    func authorization() async -> CameraAuthorization {
        status
    }

    func requestAccess() async -> Bool {
        false
    }

    func start() async throws(AppError) {
        if let startError { throw startError }
    }

    func stop() async {}

    func capture() async throws(AppError) -> CapturedPhoto {
        throw .cameraUnavailable
    }
}
#endif
