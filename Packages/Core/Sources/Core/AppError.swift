/// Errors that a screen can show to the user.
/// The text for each case lives in the String Catalog under `localizationKey`.
public enum AppError: Error, Equatable, Sendable, CaseIterable {
    case network
    case unauthorized
    case notFound
    case unknown
    /// The user denied camera access.
    case cameraDenied
    /// The camera session did not start.
    case cameraUnavailable
    /// The typed weight is outside the accepted range (RN6).
    case weightOutOfRange
    /// A food has no value in the catalog, or the math failed.
    case calculationFailed
    /// Meals could not be saved or loaded.
    case storageFailed

    public var localizationKey: String {
        switch self {
        case .network: "error.network"
        case .unauthorized: "error.unauthorized"
        case .notFound: "error.notFound"
        case .unknown: "error.unknown"
        case .cameraDenied: "error.cameraDenied"
        case .cameraUnavailable: "error.cameraUnavailable"
        case .weightOutOfRange: "error.weightOutOfRange"
        case .calculationFailed: "error.calculationFailed"
        case .storageFailed: "error.storageFailed"
        }
    }
}
