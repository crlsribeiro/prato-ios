import Core
import Foundation
import Observation
import OSLog

/// Takes confirmed meals to Apple Health (H8). Exists only with the `healthKitSync` flag on:
/// without it, the day list behaves exactly like slice 1a (RN1).
/// The rules live in Core (`HealthSyncPolicy`, `HealthToastPolicy`); this type only orders the steps.
@MainActor
@Observable
final class HealthSyncCoordinator {
    /// What the save toast does right after "Confirmar".
    enum SaveStart: Equatable {
        /// Permission already answered (or unavailable): start the undo countdown with this text.
        case ready(HealthToastPolicy.Detail)
        /// Never asked: show "Pedindo acesso…", then call `requestPermission()` (RN2, RN7).
        case needsPermission
    }

    /// What happened in Apple Health after a delete in Prato (RN14).
    enum DeleteOutcome: Equatable {
        /// Deleted, nothing to delete, or queued for the next activation (temporary failure).
        case done
        /// No permission to delete: it stays in Apple Health ("Apagada no Prato…").
        case keptInHealth
    }

    @ObservationIgnored private let store: any HealthStore
    @ObservationIgnored private let ledger: any HealthSyncLedger
    @ObservationIgnored private let preferences: HealthSyncPreferences
    @ObservationIgnored private let foodNames: ([FoodID]) -> [String]
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let logger = Logger(subsystem: "app.prato", category: "health")

    /// What Apple Health answered last; `nil` before the first meal of the session.
    private(set) var lastAccess: HealthAccess?
    /// "Mandei suas N refeições desta semana…" (2c), until the user closes it.
    private(set) var backfillNotice: HealthBackfillNotice?
    /// Settings shows the notice itself while it is open (the sheet covers the root screen).
    var isSettingsOpen = false
    /// Meals inside the undo window or being written. Retries never touch them.
    private var inFlight: Set<UUID> = []
    /// Serializes `appBecameActive`.
    private var isActivating = false
    // Session state (not persisted).
    private var healthOffShownThisSession = false
    private var writeFailureShownThisSession = false

    init(
        store: any HealthStore,
        ledger: any HealthSyncLedger,
        preferences: HealthSyncPreferences,
        foodNames: @escaping ([FoodID]) -> [String],
        now: @escaping () -> Date,
        calendar: Calendar = .current
    ) {
        self.store = store
        self.ledger = ledger
        self.preferences = preferences
        self.foodNames = foodNames
        self.now = now
        self.calendar = calendar
    }

    func isInFlight(_ mealID: UUID) -> Bool {
        inFlight.contains(mealID)
    }

    // MARK: Save

    /// Right after the meal was saved in the repository: mark it pending (RN5: the meal never waits).
    func mealConfirmed(_ meal: MealRecord) async -> SaveStart {
        inFlight.insert(meal.id)
        setState(.pending, for: meal.id)
        let access = await store.access()
        remember(access)
        if access == .notDetermined { return .needsPermission }
        let detail = toastPolicy(justDenied: false).detailOnSave(access: access)
        if detail == .healthOff { healthOffShownThisSession = true }
        return .ready(detail)
    }

    /// Shows the system sheet (only reached when never asked). Never asks again after an answer (RN3).
    /// - Returns: `.localOnly` when the user just said no; the session then counts as warned.
    func requestPermission() async -> HealthToastPolicy.Detail {
        let access = await store.requestAccess()
        remember(access)
        switch access {
        case .authorized:
            preferences.increment(\.granted)
            return .none
        case .denied:
            preferences.increment(\.denied)
            healthOffShownThisSession = true
            return toastPolicy(justDenied: true).detailOnSave(access: access)
        case .notDetermined, .unavailable:
            return .none
        }
    }

    /// The user undid the save inside the window: nothing goes to Apple Health (RN12).
    func mealUndone(id: UUID) {
        inFlight.remove(id)
    }

    /// The app went to the background during the countdown: the window ends without writing (H9).
    /// The meal stays pending and is written the next time the app becomes active.
    func undoWindowInterrupted(mealID: UUID) {
        inFlight.remove(mealID)
    }

    /// The undo window closed with the app active (RN7): write, skip or keep pending.
    func undoWindowClosed(for meal: MealRecord) async -> HealthToastPolicy.Outcome {
        defer { inFlight.remove(meal.id) }
        guard exists(meal.id) else { return .silent }
        let access = await store.access()
        remember(access)
        switch HealthSyncPolicy.afterUndoWindow(access: access) {
        case .keepPending:
            return .silent
        case .skip:
            setState(.skipped, for: meal.id)
            return .silent
        case let .write(nutrients):
            let succeeded = await write(meal, nutrients: nutrients)
            let outcome = toastPolicy(justDenied: false).outcome(writeSucceeded: succeeded)
            if outcome == .writeFailed { writeFailureShownThisSession = true }
            return outcome
        }
    }

    /// The toast actually showed "No Apple Saúde" (only seen hearts count, design gap 6).
    func healthConfirmationShown() {
        preferences.confirmationShown()
    }

    // MARK: App becomes active

    /// Launch or return from the background: retry pending meals (≤ 7 days, never the ones
    /// in their undo window), abandon older ones and drain the deletion queue. Silent (RN11, RN14).
    /// If Apple Health was turned back on after a "no", completes the week and shows the notice (RN16).
    /// Never asks for permission (RN2).
    func appBecameActive() async {
        guard !isActivating else { return }
        isActivating = true
        defer { isActivating = false }
        let access = await store.access()
        remember(access)
        await retryPending(access: access)
        if preferences.backfillDue, !access.writableNutrients.isEmpty {
            await completeTheWeek(nutrients: access.writableNutrients)
        }
        await drainDeletions()
    }

    /// "OK", swipe up or the 6 s timer closed the notice. It never comes back for the same change.
    func dismissBackfillNotice() {
        backfillNotice = nil
    }

    // MARK: Settings (2b)

    /// The "Apple Saúde" row in Settings, read now (never shows UI).
    func settingsStatus() async -> HealthStatusModel {
        let access = await store.access()
        remember(access)
        return HealthStatusModel(access: access, pendingCount: pendingCount())
    }

    /// "Ligar Apple Saúde" in Settings: the system sheet only if never answered (RN2, RN3).
    /// Turned on, meals left pending (app closed with the sheet open) go right away.
    func turnOnFromSettings() async -> HealthStatusModel {
        if await store.access() == .notDetermined {
            _ = await requestPermission()
            if lastAccess?.writableNutrients.isEmpty == false {
                await appBecameActive()
            }
        }
        return await settingsStatus()
    }

    /// Numbers for the Diagnostics section (Dev and QA only, RN19).
    func diagnostics() -> HealthDiagnostics {
        HealthDiagnostics(counters: preferences.counters, pendingNow: pendingCount())
    }

    private func pendingCount() -> Int {
        (try? ledger.meals(withHealthSync: .pending).count) ?? 0
    }

    // MARK: Delete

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

    // MARK: Private

    private func retryPending(access: HealthAccess) async {
        let pending = ((try? ledger.meals(withHealthSync: .pending)) ?? []).filter { !inFlight.contains($0.meal.id) }
        let plan = HealthSyncPolicy.retryPlan(pending: pending, now: now())
        plan.abandon.forEach { setState(.skipped, for: $0) }
        switch HealthSyncPolicy.afterUndoWindow(access: access) {
        case let .write(nutrients):
            for meal in plan.retry where !inFlight.contains(meal.id) {
                inFlight.insert(meal.id)
                _ = await write(meal, nutrients: nutrients)
                inFlight.remove(meal.id)
            }
        case .skip:
            plan.retry.forEach { setState(.skipped, for: $0.id) }
        case .keepPending:
            break
        }
    }

    /// Keeps what Apple Health answered and notices a denied → on change, even when a save sees it first.
    private func remember(_ access: HealthAccess) {
        lastAccess = access
        if HealthBackfillPolicy.shouldBackfill(lastKnown: preferences.lastKnownAccess, current: access) {
            preferences.backfillDue = true
        }
        preferences.lastKnownAccess = access
    }

    /// Writes the skipped meals of the week one by one. Only the ones that arrived are counted
    /// and shown; the others become pending and follow RN11 silently.
    private func completeTheWeek(nutrients: Set<HealthNutrient>) async {
        preferences.backfillDue = false
        let skipped = ((try? ledger.meals(withHealthSync: .skipped)) ?? []).map(\.meal)
        let candidates = HealthBackfillPolicy.candidates(skipped: skipped, now: now(), calendar: calendar)
        var sent: [MealRecord] = []
        for meal in candidates where !inFlight.contains(meal.id) {
            inFlight.insert(meal.id)
            if await write(meal, nutrients: nutrients) {
                sent.append(meal)
                preferences.increment(\.backfilled)
            } else {
                setState(.pending, for: meal.id)
            }
            inFlight.remove(meal.id)
        }
        guard !sent.isEmpty else { return }
        backfillNotice = HealthBackfillNotice(meals: sent.reversed())
    }

    /// Deleted or refused (no permission, unavailable) leave the queue; temporary failures stay.
    private func drainDeletions() async {
        for id in preferences.pendingDeletions {
            do {
                try await store.deleteMeal(id: id)
                preferences.increment(\.deleted)
                preferences.removeDeletion(id)
            } catch .failed {
                continue
            } catch {
                preferences.removeDeletion(id)
            }
        }
    }

    /// Writes with a fresh version (H4), so a retry replaces an earlier copy instead of duplicating it.
    private func write(_ meal: MealRecord, nutrients: Set<HealthNutrient>) async -> Bool {
        let entry = HealthMealEntry(meal: meal, foodNames: foodNames(meal.items.map(\.foodID)))
        let version = Int64((now().timeIntervalSince1970 * 1000).rounded())
        do {
            try await store.save(entry, nutrients: nutrients, version: version)
        } catch {
            preferences.increment(\.writeFailed)
            return false
        }
        preferences.increment(\.written)
        if exists(meal.id) {
            setState(.synced, for: meal.id)
        } else {
            // Deleted while writing: take it back out so nothing is left behind.
            try? await store.deleteMeal(id: meal.id)
        }
        return true
    }

    private func exists(_ mealID: UUID) -> Bool {
        (try? ledger.healthSync(for: mealID)) != nil
    }

    private func setState(_ state: HealthSyncState, for mealID: UUID) {
        do {
            try ledger.setHealthSync(state, for: mealID, at: now())
        } catch {
            logger.error("Could not store the Apple Health state: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func toastPolicy(justDenied: Bool) -> HealthToastPolicy {
        HealthToastPolicy(
            confirmationsShown: preferences.confirmationsShown,
            healthOffShownThisSession: healthOffShownThisSession,
            writeFailureShownThisSession: writeFailureShownThisSession,
            justDenied: justDenied
        )
    }
}

/// The meals sent to Apple Health when it was turned back on (2c), newest photo first.
struct HealthBackfillNotice: Equatable, Identifiable {
    let id = UUID()
    let meals: [MealRecord]

    var count: Int { meals.count }
}

/// What the Diagnostics section shows.
struct HealthDiagnostics: Equatable {
    let counters: HealthCounters
    let pendingNow: Int
}
