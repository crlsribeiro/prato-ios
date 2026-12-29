import Core

extension TodayViewModel {
    /// The day on screen for the home; `nil` while it loads.
    func homeDay(target: GoalPeriod?) -> HomeDay? {
        let meals: [MealRecord]?
        switch state {
        case .idle, .loading: return nil
        case let .loaded(summary): meals = summary.meals
        case .empty: meals = []
        case .failed: meals = nil
        }
        return HomeDay(
            title: title, meals: meals, target: target, now: now(), calendar: calendar, arrivingMealID: arrivingMealID
        )
    }
}
