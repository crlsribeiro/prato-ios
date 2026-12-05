import Core
import Foundation
@testable import Prato

/// Camera without AVFoundation: each test sets what the device "does".
actor FakeCamera: CameraControlling {
    private var available: Bool
    private var status: CameraAuthorization
    private let grantsAccess: Bool
    private var startError: AppError?
    private var captureResult: Result<CapturedPhoto, AppError>

    private(set) var requestAccessCalls = 0
    private(set) var startCalls = 0
    private(set) var stopCalls = 0
    private(set) var captureCalls = 0

    init(
        available: Bool = true,
        status: CameraAuthorization = .authorized,
        grantsAccess: Bool = true,
        startError: AppError? = nil,
        captureResult: Result<CapturedPhoto, AppError> = .failure(.cameraUnavailable)
    ) {
        self.available = available
        self.status = status
        self.grantsAccess = grantsAccess
        self.startError = startError
        self.captureResult = captureResult
    }

    func setStartError(_ error: AppError?) {
        startError = error
    }

    func isAvailable() -> Bool {
        available
    }

    func authorization() -> CameraAuthorization {
        status
    }

    func requestAccess() -> Bool {
        requestAccessCalls += 1
        status = grantsAccess ? .authorized : .denied
        return grantsAccess
    }

    func start() throws(AppError) {
        startCalls += 1
        if let startError { throw startError }
    }

    func stop() {
        stopCalls += 1
    }

    func capture() throws(AppError) -> CapturedPhoto {
        captureCalls += 1
        return try captureResult.get()
    }
}
