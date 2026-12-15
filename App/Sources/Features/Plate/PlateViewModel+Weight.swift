import Core
import Foundation

/// Phase B actions: give the weight or skip it.
extension PlateViewModel {
    /// "Skip weight" shows only with the `skipWeight` flag, in phase B (RN1, RN2).
    var canSkipWeight: Bool {
        environment.skipWeightEnabled && phase == .needsWeight
    }

    /// The photo-only result shows "How much of each" (design decision 3).
    var showsPortionSection: Bool {
        state.value?.estimate.confidence == .photo
    }

    /// Only a valid weight changes the plate (RN6): nothing is calculated or spoken otherwise.
    @discardableResult
    func submitWeight(_ text: String) -> WeightParseResult {
        let parsed = WeightInput.parse(text)
        if case let .valid(grams) = parsed {
            weighedGrams = grams
            recalculate()
        }
        return parsed
    }

    /// "Skip weight": the photo-only range, spoken like a new result (RN4, RN5).
    func skipWeight() {
        guard canSkipWeight else { return }
        skippedWeight = true
        recalculate()
    }

    func retry() {
        recalculate()
    }
}
