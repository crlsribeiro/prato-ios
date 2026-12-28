import Core
import Foundation

/// Deleting in Prato also deletes from Apple Health what Prato wrote there: one meal (RN13, RN14)
/// or all of them (login, PR 2a). What cannot go now waits in the queue of `HealthSyncPreferences`.
extension HealthSyncCoordinator {
    /// What happened in Apple Health after every meal left Prato.
    enum DeleteAllOutcome: Equatable {
        /// No meal of Prato was there.
        case nothingThere
        case deleted
        /// Temporary failure: tried again each time the app becomes active.
        case queued
        /// Without permission for everything, what Prato wrote may still be there, and nothing tries again.
        case mayStay
    }

    /// Meals per request to Apple Health, so years of meals do not become thousands of requests.
    static let deletionBatchSize = 100

    // MARK: One meal

    /// Sync state before deleting; read it before the meal leaves the repository.
    func healthState(of mealID: UUID) -> HealthSyncState? {
        try? ledger.healthSync(for: mealID)
    }

    /// The delete dialog adds "Ela também sai do Apple Saúde." for synced or pending meals (RN13).
    func deletionMentionsHealth(mealID: UUID) -> Bool {
        let state = healthState(of: mealID)
        return state == .synced || state == .pending
    }

    /// After the meal left the repository. A pending meal inside its window never reached Apple Health;
    /// a pending meal outside it may have (written, then the app closed before marking it), so it is deleted too.
    func mealDeleted(id: UUID, previousState: HealthSyncState?) async -> DeleteOutcome {
        let wasInWindow = inFlight.remove(id) != nil
        switch previousState {
        case .synced: break
        case .pending where !wasInWindow: break
        default: return .done
        }
        do {
            try await store.deleteMeal(id: id)
            preferences.increment(\.deleted)
            return .done
        } catch .failed {
            preferences.enqueueDeletion(id)
            return .done
        } catch {
            return .keptInHealth
        }
    }

    // MARK: Every meal

    /// Some meal of Prato may be in Apple Health. Unknown counts as yes.
    var mayHoldMeals: Bool {
        (try? mealsThatMayBeInHealth().isEmpty) != true
    }

    /// What Apple Health answered last. Never asked or not known yet does not count as refused.
    var canDeleteEverything: Bool {
        switch lastAccess {
        case .denied, .unavailable: false
        case let access?: !access.isPartial
        case nil: true
        }
    }

    /// Every meal leaves Prato, or none does. The ids go to the queue first: if the app closes right after,
    /// the next activation still takes them out of Apple Health.
    func deleteAllMeals(in repository: any MealRepository) throws {
        let ids = try mealsThatMayBeInHealth()
        preferences.enqueueDeletions(ids)
        do {
            try repository.deleteAll()
        } catch {
            preferences.removeDeletions(ids)
            throw error
        }
        inFlight.removeAll()
        dismissBackfillNotice()
    }

    /// After `deleteAllMeals`: empties the queue now, as far as Apple Health allows.
    func finishDeletingAllMeals() async -> DeleteAllOutcome {
        guard !preferences.pendingDeletions.isEmpty else { return .nothingThere }
        let access = await store.access()
        let refused = await drainDeletions()
        // With only some types allowed, the values of the others cannot be deleted.
        if refused || access.isPartial { return .mayStay }
        return preferences.pendingDeletions.isEmpty ? .deleted : .queued
    }

    /// Synced, being written, or pending (maybe written just before the app closed). Never the skipped ones,
    /// the one still in its undo window, nor pending ones when Apple Health was never asked.
    private func mealsThatMayBeInHealth() throws -> [UUID] {
        let synced = try ledger.mealIDs(withHealthSync: .synced)
        guard lastAccess != .notDetermined else { return synced }
        let pending = try ledger.mealIDs(withHealthSync: .pending).filter { !inFlight.contains($0) }
        return synced + pending + writing
    }

    // MARK: Queue

    /// Deleted or refused (no permission, unavailable) leave the queue; temporary failures stay.
    /// - Returns: `true` if Apple Health refused something.
    func drainDeletions() async -> Bool {
        // A meal being written is taken out when the write ends.
        let ids = preferences.pendingDeletions.filter { !writing.contains($0) }
        var refused = false
        for start in stride(from: 0, to: ids.count, by: Self.deletionBatchSize) {
            let batch = Array(ids[start..<min(start + Self.deletionBatchSize, ids.count)])
            if await deleteFromHealth(batch) == .keptInHealth { refused = true }
        }
        return refused
    }

    /// One request for ids that are already in the queue.
    @discardableResult
    func deleteFromHealth(_ queued: [UUID]) async -> DeleteOutcome {
        let ids = queued.filter(leftPrato)
        guard !ids.isEmpty else { return .done }
        do {
            try await store.deleteMeals(ids: ids)
            preferences.increment(\.deleted, by: ids.count)
            preferences.removeDeletions(ids)
            return .done
        } catch .failed {
            return .done
        } catch {
            preferences.removeDeletions(ids)
            return .keptInHealth
        }
    }

    /// The app may have closed after queueing and before deleting: a meal that is still in Prato stays in
    /// Apple Health too, and leaves the queue. If the store cannot be read, it waits.
    private func leftPrato(_ mealID: UUID) -> Bool {
        do {
            guard try ledger.healthSync(for: mealID) != nil else { return true }
            preferences.removeDeletions([mealID])
            return false
        } catch {
            return false
        }
    }
}
