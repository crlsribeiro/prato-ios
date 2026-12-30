import Foundation

/// The answer about a photo.
public enum PlateAnalysis: Equatable, Sendable {
    case plate(AnalyzedPlate)
    /// There is no food or drink on the photo.
    case notFood
    /// The photo is too dark or blurred.
    case unclear
}

/// Why there is no answer.
public enum PlateAnalysisError: Error, Equatable, Sendable, CaseIterable {
    case offline
    case timeout
    case providerFailed
    /// This iPhone used all the photos of the day.
    case deviceLimit
    /// Everyone together used the budget of the day.
    case dailyBudget
    case badImage
    case notAttested
    /// The answer breaks the contract.
    case invalidResponse
    case cancelled

    /// Reads `{ "error": "..." }`. An unknown error is a failure of the service.
    public init(serverResponse: Data) {
        let code = (try? JSONDecoder().decode([String: String].self, from: serverResponse))?["error"]
        self = switch code {
        case "bad_image": .badImage
        case "not_attested": .notAttested
        case "device_limit": .deviceLimit
        case "daily_budget": .dailyBudget
        case "timeout": .timeout
        default: .providerFailed
        }
    }
}

/// The photo as it leaves the iPhone: small, and with no place, date or device. Only in memory, never saved.
public struct UploadPhoto: Equatable, Sendable {
    public static let maxPixelSize = 1024
    public static let jpegQuality = 0.7

    public let jpeg: Data

    public init(jpeg: Data) {
        self.jpeg = jpeg
    }
}

/// Says what is on a photo. Each call may cost money: repeat only when the user asks.
public protocol PlateAnalyzing: Sendable {
    /// `true` when the answers are ready-made and have nothing to do with the photo. Say so, and do not save the meal.
    var isExample: Bool { get }

    func analyze(_ photo: UploadPhoto) async throws(PlateAnalysisError) -> PlateAnalysis
}

public extension PlateAnalyzing {
    var isExample: Bool { false }
}
