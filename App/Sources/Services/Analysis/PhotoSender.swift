import Core
import Foundation

/// The permission to send meal photos to Google (Gemini). Another company needs another entry: the person
/// agreed to this one. Shared with `@AppStorage` in Settings.
@MainActor
struct PhotoConsent {
    static let entry = "photo.sendToGoogle"

    let defaults: UserDefaults

    var isAllowed: Bool {
        get { defaults.bool(forKey: Self.entry) }
        nonmutating set { defaults.set(newValue, forKey: Self.entry) }
    }
}

/// Why there is no plate, as the person reads it.
enum PhotoProblem: String, CaseIterable {
    case offline
    case slow
    case down
    case notFood
    case unclear
    case dayLimit
    case notAllowed
}

enum PhotoAnswer: Equatable {
    case plate(AnalyzedPlate, isExample: Bool)
    case problem(PhotoProblem)
}

/// The only place that calls `PlateAnalyzing`: without permission, no photo leaves the iPhone.
@MainActor
struct PhotoSender {
    let analyzer: any PlateAnalyzing
    let consent: PhotoConsent

    func send(_ photo: UploadPhoto) async -> PhotoAnswer {
        guard consent.isAllowed else { return .problem(.notAllowed) }
        do {
            return switch try await analyzer.analyze(photo) {
            case let .plate(plate): .plate(plate, isExample: analyzer.isExample)
            case .notFood: .problem(.notFood)
            case .unclear: .problem(.unclear)
            }
        } catch {
            return .problem(PhotoProblem(error))
        }
    }
}

extension PhotoProblem {
    init(_ error: PlateAnalysisError) {
        self = switch error {
        case .offline: .offline
        case .timeout: .slow
        case .deviceLimit: .dayLimit
        case .badImage: .unclear
        // The budget of everyone is not the limit of this person.
        case .dailyBudget, .providerFailed, .notAttested, .invalidResponse, .cancelled: .down
        }
    }
}
