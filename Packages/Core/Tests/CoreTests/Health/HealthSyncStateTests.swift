import Testing
@testable import Core

@Suite("HealthSyncState and HealthAccess")
struct HealthSyncStateTests {
    @Test("Known stored values round-trip", arguments: HealthSyncState.allCases)
    func knownValues(state: HealthSyncState) {
        #expect(HealthSyncState(storedValue: state.rawValue) == state)
    }

    @Test(
        "A meal from before slice 2 (nil) or an unknown value is read as skipped",
        arguments: [nil, "", "done", "SYNCED"]
    )
    func unknownIsSkipped(stored: String?) {
        #expect(HealthSyncState(storedValue: stored) == .skipped)
    }

    @Test("Stored raw values are stable")
    func rawValuesAreStable() {
        #expect(HealthSyncState.pending.rawValue == "pending")
        #expect(HealthSyncState.synced.rawValue == "synced")
        #expect(HealthSyncState.skipped.rawValue == "skipped")
    }

    @Test("Health unavailable wins over any status (RN6)")
    func unavailable() {
        let access = HealthAccess.make(isAvailable: false, statuses: allStatuses(.authorized))

        #expect(access == .unavailable)
    }

    @Test("All four not determined means not determined (RN2)")
    func allNotDetermined() {
        #expect(HealthAccess.make(isAvailable: true, statuses: allStatuses(.notDetermined)) == .notDetermined)
    }

    @Test("No type authorized means denied, even if some are not determined")
    func noneAuthorizedIsDenied() {
        let statuses: [HealthNutrient: HealthWriteStatus] = [
            .energy: .denied, .protein: .notDetermined, .carbs: .denied, .fat: .notDetermined
        ]

        #expect(HealthAccess.make(isAvailable: true, statuses: statuses) == .denied)
        #expect(HealthAccess.make(isAvailable: true, statuses: allStatuses(.denied)) == .denied)
    }

    @Test("Only the authorized types are writable; fewer than four is partial (H3)")
    func partialAuthorization() {
        let statuses: [HealthNutrient: HealthWriteStatus] = [
            .energy: .authorized, .protein: .denied, .carbs: .authorized, .fat: .notDetermined
        ]

        let access = HealthAccess.make(isAvailable: true, statuses: statuses)

        #expect(access == .authorized([.energy, .carbs]))
        #expect(access.isPartial)
        #expect(access.writableNutrients == [.energy, .carbs])
    }

    @Test("All four authorized is not partial")
    func fullAuthorization() {
        let access = HealthAccess.make(isAvailable: true, statuses: allStatuses(.authorized))

        #expect(access == .authorized(Set(HealthNutrient.allCases)))
        #expect(!access.isPartial)
    }

    @Test("A missing status counts as not determined")
    func missingStatus() {
        #expect(HealthAccess.make(isAvailable: true, statuses: [:]) == .notDetermined)
    }

    @Test("Nothing is writable unless authorized", arguments: [HealthAccess.unavailable, .notDetermined, .denied])
    func nothingWritable(access: HealthAccess) {
        #expect(access.writableNutrients.isEmpty)
        #expect(!access.isPartial)
    }

    @Test("Counters start at zero")
    func countersStartAtZero() {
        let counters = HealthCounters()

        let zero = HealthCounters(granted: 0, denied: 0, written: 0, writeFailed: 0, deleted: 0, backfilled: 0)
        #expect(counters == zero)
    }

    private func allStatuses(_ status: HealthWriteStatus) -> [HealthNutrient: HealthWriteStatus] {
        Dictionary(uniqueKeysWithValues: HealthNutrient.allCases.map { ($0, status) })
    }
}
