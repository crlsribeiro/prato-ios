import Core
import Foundation

enum CameraAuthorization: Equatable, Sendable {
    case notDetermined
    case authorized
    case denied
    case restricted
}

/// A photo straight from the camera. It only lives until the thumbnail is made (D11).
struct CapturedPhoto: Equatable, Sendable {
    let jpeg: Data
    let takenAt: Date
}

/// The camera as the screens see it. `CameraService` wraps `AVCaptureSession`;
/// tests and previews use fakes, so nothing here needs a real camera.
protocol CameraControlling: Sendable {
    /// `false` when the device has no back camera (the simulator, for example).
    func isAvailable() async -> Bool
    func authorization() async -> CameraAuthorization
    /// Shows the system prompt. Returns whether access was granted.
    func requestAccess() async -> Bool
    func start() async throws(AppError)
    func stop() async
    func capture() async throws(AppError) -> CapturedPhoto
}
