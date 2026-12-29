import Core
import DesignSystem
import Foundation
import Observation

/// The day list: total, meals, empty day, other days, delete and the 5-second undo (RN17).
/// With the Apple Health coordinator (flag `healthKitSync`), the save toast also walks through
/// the Apple Health phases (see `TodayViewModel+HealthToast.swift`).
@MainActor
@Observable
final class TodayViewModel {
    /// The meal just saved and the time left to undo it.
    struct PendingUndo: Equatable {
        let meal: MealRecord
        let countdown: UndoCountdown
    }

    /// The toast at the bottom and the meal it talks about.
    struct SaveToast: Equatable {
        let meal: MealRecord
        var phase: SaveToastPhase
    }

    private(set) var state: ViewState<DaySummary> = .idle
    /// Start of the day on screen.
    private(set) var day: Date
    /// The same day by its date, which does not move when the time zone changes.
    @ObservationIgnored private var dayOnScreen: LocalDay
    @ObservationIgnored private var lastToday: LocalDay
    /// Just saved, and not yet in the numbers of the home: it arrives with an animation.
    private(set) var arrivingMealID: UUID?
    var toast: SaveToast?
    /// Bumped when a meal arrives from the plate screen; drives the success haptic.
    private(set) var savedCount = 0
    /// Bumped when it is in its place in the home; drives the haptic there.
    private(set) var arrivedCount = 0
    /// Bumped when "No Apple Saúde" appears; drives the light haptic (RN9).
    var healthSavedCount = 0
    /// Waits for the undo window to close (and then for Apple Health). Exposed for tests.
    @ObservationIgnored var undoTimer: Task<Void, Never>?
    /// From "Confirmar" to the start of the countdown (permission included). Exposed for tests.
    @ObservationIgnored var saveFlow: Task<Void, Never>?
    /// Hides a toast that is not counting. Exposed for tests.
    @ObservationIgnored var dismissTimer: Task<Void, Never>?
    /// Deletes the meal in Apple Health after it left the list. Exposed for tests.
    @ObservationIgnored private(set) var deleteFlow: Task<Void, Never>?
    @ObservationIgnored var toastDueAt: Date?
    var mealPendingDeletion: MealRecord?
    var actionError: AppError?
    /// The store could not open on disk: what is saved now is lost when the app closes.
    let storageIsTemporary: Bool

    let repository: any MealRepository
    /// `nil` with the flag off: the toast is exactly slice 1a (RN1).
    let health: HealthSyncCoordinator?
    let now: () -> Date
    private let currentCalendar: () -> Calendar
    var calendar: Calendar { currentCalendar() }
    let sleep: @Sendable (Duration) async throws -> Void
    let voiceOverRunning: () -> Bool

    init(
        repository: any MealRepository,
        health: HealthSyncCoordinator? = nil,
        storageIsTemporary: Bool = false,
        now: @escaping () -> Date = Date.init,
        calendar: @escaping () -> Calendar = { [value = Calendar.current] in value },
        sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
        voiceOverRunning: @escaping () -> Bool = { false }
    ) {
        self.repository = repository
        self.health = health
        self.storageIsTemporary = storageIsTemporary
        self.now = now
        currentCalendar = calendar
        self.sleep = sleep
        self.voiceOverRunning = voiceOverRunning
        let today = calendar().startOfDay(for: now())
        day = today
        dayOnScreen = LocalDay(today, in: calendar().timeZone)
        lastToday = dayOnScreen
    }

    /// The undo toast while it counts (slice 1a shape).
    var undo: PendingUndo? {
        guard let toast, case let .counting(countdown, _) = toast.phase else { return nil }
        return PendingUndo(meal: toast.meal, countdown: countdown)
    }

    var title: DayTitle {
        DayTitle(day: day, today: now(), calendar: calendar)
    }

    var isToday: Bool {
        calendar.isDate(day, inSameDayAs: now())
    }

    /// There is no tomorrow to look at.
    var canGoForward: Bool {
        day < calendar.startOfDay(for: now())
    }

    // MARK: Loading and days

    func load() {
        state = .loading
        do {
            let meals = try meals(on: day)
            state = meals.isEmpty ? .empty : .loaded(DaySummary(meals: meals))
        } catch {
            state = .failed(.storageFailed)
        }
    }

    func showPreviousDay() {
        show(dayOffset: -1)
    }

    func showNextDay() {
        guard canGoForward else { return }
        show(dayOffset: 1)
    }

    func showToday() {
        lastToday = LocalDay(now(), in: calendar.timeZone)
        show(now())
    }

    /// At midnight, on return, and with another time zone or clock (RN23). On a new day, shows today. On the same
    /// one, keeps the day on screen, which in another time zone starts at another time.
    func dayMayHaveChanged() {
        guard LocalDay(now(), in: calendar.timeZone) == lastToday else {
            mealPendingDeletion = nil
            showToday()
            return
        }
        guard LocalDay(day, in: calendar.timeZone) != dayOnScreen || calendar.startOfDay(for: day) != day,
              let sameDay = dayOnScreen.start(in: calendar.timeZone) else { return }
        show(sameDay)
    }

    /// Total of today for the camera pill, whatever day the list shows. `nil` when nothing was logged.
    /// Same numbers as the day summary: central values rounded, "~" with any photo meal (S10).
    func todayTotal() -> DayTotal? {
        guard let meals = try? meals(on: now()), !meals.isEmpty else { return nil }
        let summary = DaySummary(meals: meals)
        return DayTotal(kcal: summary.kcal, isApproximate: summary.includesEstimates)
    }

    /// Any day. `false` also when the meals cannot be read: nothing is said about them then.
    var hasMeals: Bool {
        (try? repository.latestMeals(limit: 1))?.isEmpty == false
    }

    // MARK: Saved and undo

    /// A meal was confirmed on the plate screen: open its day (RN16) and offer undo for 5 s.
    func mealSaved(_ meal: MealRecord) {
        arrivingMealID = meal.id
        show(meal.takenAt)
        savedCount += 1
        replaceToast()
        guard let health else {
            startCountdown(for: meal, detail: .none)
            return
        }
        saveFlow = Task { [weak self] in
            await self?.runHealthSave(meal, health: health)
        }
    }

    /// The home already showed the day without it.
    func mealArrived() {
        guard arrivingMealID != nil else { return }
        arrivingMealID = nil
        arrivedCount += 1
    }

    /// It left before it arrived.
    private func forgetArrival(of meal: MealRecord) {
        if arrivingMealID == meal.id { arrivingMealID = nil }
    }

    /// Removes the meal just saved, only while the window is open.
    func undoSave() {
        guard let current = toast, current.phase.allowsUndo else { return }
        if case let .counting(countdown, _) = current.phase, countdown.isExpired(at: now()) {
            // Too late to undo: the window is over (the timer is about to close it).
            if health == nil { dismissToast() }
            return
        }
        do {
            try repository.delete(id: current.meal.id)
            saveFlow?.cancel()
            health?.mealUndone(id: current.meal.id)
            forgetArrival(of: current.meal)
            dismissToast()
            load()
        } catch {
            actionError = .storageFailed
        }
    }

    /// Starts the undo countdown now: 5 s, or 10 s with VoiceOver (design, accessibility; premise to validate).
    func startCountdown(for meal: MealRecord, detail: HealthToastPolicy.Detail) {
        let countdown = UndoCountdown(startedAt: now(), duration: undoDuration)
        toast = SaveToast(meal: meal, phase: .counting(countdown, detail: detail))
        undoTimer?.cancel()
        undoTimer = Task { [weak self, sleep] in
            do {
                try await sleep(.seconds(countdown.duration))
            } catch {
                return
            }
            await self?.closeUndoWindowIfExpired()
        }
    }

    /// 10 s with VoiceOver only with Apple Health on: with the flag off the toast stays exactly slice 1a (RN1).
    var undoDuration: TimeInterval {
        health != nil && voiceOverRunning() ? 10 : 5
    }

    func dismissToast() {
        undoTimer?.cancel()
        undoTimer = nil
        dismissTimer?.cancel()
        dismissTimer = nil
        toastDueAt = nil
        toast = nil
    }

    // MARK: Delete

    func askToDelete(_ meal: MealRecord) {
        mealPendingDeletion = meal
    }

    /// The dialog adds "Ela também sai do Apple Saúde." only when it is true (RN13); never with the flag off.
    var deletionMentionsHealth: Bool {
        guard let health, let meal = mealPendingDeletion else { return false }
        return health.deletionMentionsHealth(mealID: meal.id)
    }

    /// The meal always leaves Prato, whatever Apple Health answers (RN14).
    func confirmDelete() {
        guard let meal = mealPendingDeletion else { return }
        mealPendingDeletion = nil
        let previousState = health?.healthState(of: meal.id)
        do {
            try repository.delete(id: meal.id)
            forgetArrival(of: meal)
            if toast?.meal.id == meal.id {
                saveFlow?.cancel()
                dismissToast()
            }
            load()
        } catch {
            actionError = .storageFailed
            return
        }
        guard let health else { return }
        deleteFlow = Task { [weak self] in
            let outcome = await health.mealDeleted(id: meal.id, previousState: previousState)
            if outcome == .keptInHealth { self?.showKeptInHealth(meal) }
        }
    }

    // MARK: Private

    private func show(dayOffset: Int) {
        guard let target = calendar.date(byAdding: .day, value: dayOffset, to: day) else { return }
        show(target)
    }

    private func show(_ date: Date) {
        day = calendar.startOfDay(for: date)
        dayOnScreen = LocalDay(day, in: calendar.timeZone)
        load()
    }

    private func meals(on date: Date) throws -> [MealRecord] {
        guard let interval = calendar.dateInterval(of: .day, for: date) else { return [] }
        return try repository.meals(in: interval)
    }
}
