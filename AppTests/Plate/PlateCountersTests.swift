import Foundation
import Testing
@testable import Prato

/// Local counter of "Add weight" (metric 3 of so-foto-sem-peso). Never sent anywhere.
@MainActor
@Suite("Plate counters")
struct PlateCountersTests {
    @Test("Each use adds one, starting at zero")
    func addWeightUsed() {
        let defaults = TestDefaults.make()
        let counters = PlateCounters(defaults: defaults)
        #expect(counters.addWeightUsed == 0)

        counters.recordAddWeightUsed()
        counters.recordAddWeightUsed()

        #expect(counters.addWeightUsed == 2)
        #expect(defaults.integer(forKey: PlateCounters.addWeightUsedKey) == 2)
        #expect(PlateCounters.addWeightUsedKey == "plate.counters.addWeightUsed")
    }
}
