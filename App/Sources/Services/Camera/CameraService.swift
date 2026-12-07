import AVFoundation
import Core
import Foundation

/// The real camera. `AVCaptureSession` lives inside this actor, so `startRunning()`
/// (which blocks for a moment) never runs on the main thread.
actor CameraService: CameraControlling {
    /// Read by `CameraPreview` only. `AVCaptureSession` is not `Sendable`; the preview layer just
    /// attaches to it. This is the single accepted `nonisolated(unsafe)` of the app (see 03-arquitetura.md).
    nonisolated(unsafe) let session = AVCaptureSession()

    /// The session for `CameraPreview`, handed out from inside the actor type: Swift 6.1 does not let a
    /// non-`Sendable` value leave a `nonisolated(unsafe)` property when another actor reads it directly.
    nonisolated func previewSession() -> AVCaptureSession {
        session
    }

    private let photoOutput = AVCapturePhotoOutput()
    private let now: @Sendable () -> Date
    private var isConfigured = false
    /// Kept alive until the photo arrives (the output holds its delegate weakly).
    private var pendingCapture: PhotoCaptureDelegate?

    init(now: @escaping @Sendable () -> Date = Date.init) {
        self.now = now
    }

    func isAvailable() -> Bool {
        Self.backCamera() != nil
    }

    func authorization() -> CameraAuthorization {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .notDetermined: .notDetermined
        case .authorized: .authorized
        case .restricted: .restricted
        case .denied: .denied
        @unknown default: .denied
        }
    }

    func requestAccess() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .video)
    }

    func start() throws(AppError) {
        try configureIfNeeded()
        guard !session.isRunning else { return }
        session.startRunning()
        guard session.isRunning else { throw .cameraUnavailable }
    }

    func stop() {
        guard session.isRunning else { return }
        session.stopRunning()
    }

    func capture() async throws(AppError) -> CapturedPhoto {
        guard session.isRunning, pendingCapture == nil else { throw .cameraUnavailable }
        defer { pendingCapture = nil }
        do {
            let jpeg = try await withCheckedThrowingContinuation { continuation in
                let delegate = PhotoCaptureDelegate(continuation: continuation)
                pendingCapture = delegate
                let settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
                photoOutput.capturePhoto(with: settings, delegate: delegate)
            }
            return CapturedPhoto(jpeg: jpeg, takenAt: now())
        } catch {
            throw .cameraUnavailable
        }
    }

    private func configureIfNeeded() throws(AppError) {
        guard !isConfigured else { return }
        guard let device = Self.backCamera(), let input = try? AVCaptureDeviceInput(device: device) else {
            throw .cameraUnavailable
        }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .photo
        guard session.canAddInput(input), session.canAddOutput(photoOutput) else { throw .cameraUnavailable }
        session.addInput(input)
        session.addOutput(photoOutput)
        isConfigured = true
    }

    private static func backCamera() -> AVCaptureDevice? {
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
    }
}

/// Turns the delegate callback into the `async` result of `capture()`.
private final class PhotoCaptureDelegate: NSObject, AVCapturePhotoCaptureDelegate, Sendable {
    private struct NoPhotoData: Error {}

    private let continuation: CheckedContinuation<Data, any Error>

    init(continuation: CheckedContinuation<Data, any Error>) {
        self.continuation = continuation
    }

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: (any Error)?
    ) {
        if let error {
            continuation.resume(throwing: error)
        } else if let data = photo.fileDataRepresentation() {
            continuation.resume(returning: data)
        } else {
            continuation.resume(throwing: NoPhotoData())
        }
    }
}
