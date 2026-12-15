import Foundation

/// Local counters of the plate for Diagnostics (S9). Live only on this iPhone, never sent anywhere.
@MainActor
final class PlateCounters {
    static let addWeightUsedKey = "plate.counters.addWeightUsed"

    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    /// Times "Add weight" turned a photo-only range into a real weight (metric 3).
    var addWeightUsed: Int {
        defaults.integer(forKey: Self.addWeightUsedKey)
    }

    func recordAddWeightUsed() {
        defaults.set(addWeightUsed + 1, forKey: Self.addWeightUsedKey)
    }
}
