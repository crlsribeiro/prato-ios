import Core
import DesignSystem
import Foundation
import Observation

/// The day list: total, meals, empty day, other days, delete and the 5-second undo (RN17).
@MainActor
@Observable
final class TodayViewModel {
    /// The meal just saved and the time left to undo it.
    struct PendingUndo: Equatable {
        let meal: MealRecord
        let countdown: UndoCountdown
    }

    private(set) var state: ViewState<DaySummary> = .idle
    /// Start of the day on screen.
    private(set) var day: Date
    private(set) var undo: PendingUndo?
    /// Bumped when a meal arrives from the plate screen; drives the success haptic.
    private(set) var savedCount = 0
    /// Waits for the undo window to close. Exposed for tests.
    @ObservationIgnored private(set) var undoTimer: Task<Void, Never>?
    var mealPendingDeletion: MealRecord?
    var actionError: AppError?
    /// The store could not open on disk: what is saved now is lost when the app closes.
    let storageIsTemporary: Bool

    private let repository: any MealRepository
    private let now: () -> Date
    private let calendar: Calendar
    private let sleep: @Sendable (Duration) async throws -> Void

    init(
        repository: any MealRepository,
        storageIsTemporary: Bool = false,
        now: @escaping () -> Date = Date.init,
        calendar: Calendar = .current,
        sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    ) {
        self.repository = repository
        self.storageIsTemporary = storageIsTemporary
        self.now = now
        self.calendar = calendar
        self.sleep = sleep
        day = calendar.startOfDay(for: now())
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
        day = calendar.startOfDay(for: now())
        load()
    }

    /// Total of today for the camera pill, whatever day the list shows. `nil` when nothing was logged.
    func todayKcal() -> Int? {
        guard let meals = try? meals(on: now()), !meals.isEmpty else { return nil }
        return DaySummary(meals: meals).kcal
    }

    // MARK: Saved and undo

    /// A meal was confirmed on the plate screen: open its day (RN16) and offer undo for 5 s.
    func mealSaved(_ meal: MealRecord) {
        day = calendar.startOfDay(for: meal.takenAt)
        load()
        savedCount += 1
        let countdown = UndoCountdown(startedAt: now())
        undo = PendingUndo(meal: meal, countdown: countdown)
        undoTimer?.cancel()
        undoTimer = Task { [weak self, sleep] in
            do {
                try await sleep(.seconds(countdown.duration))
            } catch {
                return
            }
            self?.expireUndoIfNeeded()
        }
    }

    /// Removes the meal just saved, only while the 5 seconds last.
    func undoSave() {
        guard let pending = undo else { return }
        guard !pending.countdown.isExpired(at: now()) else {
            dismissUndo()
            return
        }
        do {
            try repository.delete(id: pending.meal.id)
            dismissUndo()
            load()
        } catch {
            actionError = .storageFailed
        }
    }

    func expireUndoIfNeeded() {
        guard let pending = undo, pending.countdown.isExpired(at: now()) else { return }
        dismissUndo()
    }

    // MARK: Delete

    func askToDelete(_ meal: MealRecord) {
        mealPendingDeletion = meal
    }

    func confirmDelete() {
        guard let meal = mealPendingDeletion else { return }
        mealPendingDeletion = nil
        do {
            try repository.delete(id: meal.id)
            if undo?.meal.id == meal.id { dismissUndo() }
            load()
        } catch {
            actionError = .storageFailed
        }
    }

    // MARK: Private

    private func show(dayOffset: Int) {
        guard let target = calendar.date(byAdding: .day, value: dayOffset, to: day) else { return }
        day = calendar.startOfDay(for: target)
        load()
    }

    private func meals(on date: Date) throws -> [MealRecord] {
        guard let interval = calendar.dateInterval(of: .day, for: date) else { return [] }
        return try repository.meals(in: interval)
    }

    private func dismissUndo() {
        undoTimer?.cancel()
        undoTimer = nil
        undo = nil
    }
}
