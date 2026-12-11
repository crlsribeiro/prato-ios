import Core
import Foundation

/// Apple Health phases of the save toast (slice 2a, design "Fases do toast").
/// Without the coordinator only `closeUndoWindowIfExpired` runs, and it just hides the toast (slice 1a).
extension TodayViewModel {
    /// "Desfazer" becomes "Ajustes" for 3 s after the window when Apple Health is off (RN18).
    static let healthOffSettingsSeconds: TimeInterval = 3
    /// The UI stops waiting for the write after 1 s; the result is then silent.
    static let writingLimitSeconds: TimeInterval = 1
    static let inHealthSeconds: TimeInterval = 1.5
    static let failureSeconds: TimeInterval = 4
    /// Pause between the meal landing and the system sheet (design, 600 ms).
    static let beforeSheet: Duration = .milliseconds(600)

    /// Confirm → pending → (first time) "Pedindo acesso…" + sheet → countdown with the right text.
    func runHealthSave(_ meal: MealRecord, health: HealthSyncCoordinator) async {
        let start = await health.mealConfirmed(meal)
        guard !Task.isCancelled else { return }
        switch start {
        case let .ready(detail):
            startCountdown(for: meal, detail: detail)
        case .needsPermission:
            toast = SaveToast(meal: meal, phase: .waitingForPermission(duration: undoDuration))
            do {
                try await sleep(Self.beforeSheet)
            } catch {
                return
            }
            guard toast?.meal.id == meal.id else { return }
            let detail = await health.requestPermission()
            guard toast?.meal.id == meal.id else { return }
            startCountdown(for: meal, detail: detail)
        }
    }

    /// The countdown reached zero with the app active: hide (slice 1a) or hand over to Apple Health.
    func closeUndoWindowIfExpired() async {
        guard let current = toast, case let .counting(countdown, detail) = current.phase,
              countdown.isExpired(at: now()) else { return }
        undoTimer = nil
        guard let health else {
            dismissToast()
            return
        }
        if detail == .healthOff {
            toast?.phase = .healthOffSettings
            scheduleDismissal(after: Self.healthOffSettingsSeconds)
        } else if health.lastAccess?.writableNutrients.isEmpty == false {
            toast?.phase = .writing
            scheduleDismissal(after: Self.writingLimitSeconds)
        } else {
            dismissToast()
        }
        let outcome = await health.undoWindowClosed(for: current.meal)
        show(outcome, for: current.meal, health: health)
    }

    /// The app went to the background during the countdown: the window ends, nothing is written now (H9).
    /// The meal stays pending and goes to Apple Health the next time the app is active.
    func appMovedToBackground() {
        guard let health, let current = toast, case .counting = current.phase else { return }
        health.undoWindowInterrupted(mealID: current.meal.id)
        dismissToast()
    }

    /// A new meal replaces the toast; a meal still in its window waits for the next activation.
    func replaceToast() {
        if let current = toast, current.phase.allowsUndo {
            saveFlow?.cancel()
            health?.undoWindowInterrupted(mealID: current.meal.id)
        }
        dismissToast()
    }

    /// Hides the toast if its time is up; uses the injected clock, so tests decide when.
    func dismissToastIfDue() {
        guard let due = toastDueAt, now() >= due else { return }
        dismissToast()
    }

    /// Failure and "kept in Apple Health" do not hide by themselves with VoiceOver: a tap closes them.
    func toastTapped() {
        guard let phase = toast?.phase, !phase.allowsUndo else { return }
        dismissToast()
    }

    /// "Apagada no Prato. No Apple Saúde ela continua; apague por lá." for 4 s (tap closes it with VoiceOver).
    func showKeptInHealth(_ meal: MealRecord) {
        dismissToast()
        toast = SaveToast(meal: meal, phase: .deletedHealthKept)
        if !voiceOverRunning() { scheduleDismissal(after: Self.failureSeconds) }
    }

    // MARK: Private

    private func show(_ outcome: HealthToastPolicy.Outcome, for meal: MealRecord, health: HealthSyncCoordinator) {
        guard toast?.meal.id == meal.id, toast?.phase == .writing else { return }
        switch outcome {
        case .silent:
            dismissToast()
        case .inHealth:
            toast?.phase = .inHealth
            healthSavedCount += 1
            health.healthConfirmationShown()
            scheduleDismissal(after: Self.inHealthSeconds)
        case .writeFailed:
            toast?.phase = .writeFailed
            dismissTimer?.cancel()
            toastDueAt = nil
            if !voiceOverRunning() { scheduleDismissal(after: Self.failureSeconds) }
        }
    }

    func scheduleDismissal(after seconds: TimeInterval) {
        toastDueAt = now().addingTimeInterval(seconds)
        dismissTimer?.cancel()
        dismissTimer = Task { [weak self, sleep] in
            do {
                try await sleep(.seconds(seconds))
            } catch {
                return
            }
            self?.dismissToastIfDue()
        }
    }
}
