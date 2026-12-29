import Core
import Foundation

/// The day on screen, as it was read.
struct HomeDay {
    let title: DayTitle
    /// `nil` when they could not be read.
    let meals: [MealRecord]?
    /// `nil` without a goal, with the `dailyGoal` flag off, or when the file does not open.
    let target: GoalPeriod?
    let now: Date
    let calendar: Calendar
    /// Just saved: the home appears without it, and then it arrives.
    var arrivingMealID: UUID?
}

/// Everything the home says about a day, decided here and only drawn by the screen.
struct HomeContent: Equatable {
    /// The sentence on top.
    enum Top: Equatable {
        /// "Para hoje, você precisa de"
        case need(DayGreeting)
        /// "Para hoje, ainda faltam 580 kcal"
        case left(Int, isApproximate: Bool)
        case near
        case above
        case greeting(DayGreeting)
        /// "Fotografe sua primeira refeição de hoje."
        case firstMeal(DayGreeting)
        case past(DayTitle)
    }

    /// Inside the ring.
    enum Center: Equatable {
        case need(Int)
        case total(Int, isApproximate: Bool, goal: Int?, isToday: Bool, meals: Int)
        case cutlery
        /// An empty past day.
        case outline
    }

    struct Macros: Equatable {
        let protein: Int
        let carbs: Int
        let fat: Int
        let isApproximate: Bool
    }

    /// The ring with the meal that is arriving, to know where its photo goes.
    struct Arriving: Equatable {
        /// Among the meals of the day, oldest first.
        let position: Int
        let kcal: [Int]
        let goal: Int?
    }

    let top: Top
    /// `nil` when the meals could not be read: no ring at all.
    let center: Center?
    /// Calories of each meal, oldest first.
    let ringKcal: [Int]
    /// `nil` when no meal is arriving on this day.
    let arriving: Arriving?
    /// The goal the ring fills; `nil` is only an outline.
    let goal: Int?
    /// Only on the empty day, while glasses cannot be counted.
    let water: WaterTarget?
    let invite: MealMoment?
    /// Newest first.
    let meals: [HomeMeal]
    let macros: Macros?

    /// The meals of the ring, in the order of `ringKcal`.
    var ringMeals: [HomeMeal] { meals.reversed() }

    var isPast: Bool {
        if case .past = top { true } else { false }
    }

    init(_ day: HomeDay, foodNames: ([FoodID]) -> [String]) {
        // By time and, at the same time, always in the same order, so nothing swaps places on reload.
        let withArriving = (day.meals ?? [])
            .sorted { ($0.takenAt, $0.id.uuidString) < ($1.takenAt, $1.id.uuidString) }
        let oldestFirst = withArriving.filter { $0.id != day.arrivingMealID }
        let summary = DaySummary(meals: oldestFirst)
        let isEmpty = oldestFirst.isEmpty
        let isToday = day.title == .today
        let couldRead = day.meals != nil
        let goal = couldRead && (isToday || !isEmpty) ? day.target?.kcal : nil
        let greeting = DayGreeting(at: day.now, calendar: day.calendar)
        let invites = isToday && isEmpty && goal != nil

        self.goal = goal
        arriving = withArriving.firstIndex { $0.id == day.arrivingMealID }.map { position in
            Arriving(position: position, kcal: withArriving.map { MealNumbers($0).kcal }, goal: day.target?.kcal)
        }
        ringKcal = oldestFirst.map { MealNumbers($0).kcal }
        meals = oldestFirst.reversed().map { HomeMeal($0, foodNames: foodNames) }
        water = invites ? day.target?.waterMl.map(WaterTarget.init(milliliters:)) : nil
        invite = invites ? MealMoment(at: day.now, calendar: day.calendar) : nil
        macros = isEmpty ? nil : Macros(
            protein: summary.protein, carbs: summary.carbs, fat: summary.fat, isApproximate: summary.includesEstimates
        )

        if !isToday {
            top = .past(day.title)
        } else if !couldRead {
            top = .greeting(greeting)
        } else if isEmpty {
            top = goal == nil ? .firstMeal(greeting) : .need(greeting)
        } else {
            top = goal.map { Self.top(goal: $0, summary: summary) } ?? .greeting(greeting)
        }

        if !couldRead {
            center = nil
        } else if isEmpty {
            center = goal.map(Center.need) ?? (isToday ? .cutlery : .outline)
        } else {
            center = .total(
                summary.kcal, isApproximate: summary.includesEstimates, goal: goal, isToday: isToday,
                meals: oldestFirst.count
            )
        }
    }

    private static func top(goal: Int, summary: DaySummary) -> Top {
        switch DayBalance(goal: goal, eaten: summary.kcal) {
        case let .left(kcal): .left(kcal, isApproximate: summary.includesEstimates)
        case .near: .near
        case .above: .above
        }
    }
}

/// A meal of the list: its foods, the time and the calories.
struct HomeMeal: Identifiable, Equatable {
    enum Title: Equatable {
        /// Up to three, ready to join in a sentence.
        case foods([String])
        /// "Arroz, feijão" and how many more.
        case more(String, Int)
        /// No food the catalog still knows.
        case unnamed

        /// "Arroz, feijão e frango grelhado"; empty when there is nothing to join.
        func joined(locale: Locale) -> String {
            guard case let .foods(names) = self else { return "" }
            return names.formatted(.list(type: .and).locale(locale))
        }
    }

    let record: MealRecord
    let numbers: MealNumbers
    let title: Title

    var id: UUID { record.id }

    init(_ record: MealRecord, foodNames: ([FoodID]) -> [String]) {
        self.record = record
        numbers = MealNumbers(record)
        let names = HealthFoodName.parts(from: foodNames(record.items.map(\.foodID)))
        title = switch names.count {
        case 0: .unnamed
        case 1 ... 3: .foods(names)
        default: .more(names.prefix(2).joined(separator: ", "), names.count - 2)
        }
    }
}

extension DayGreeting {
    /// The one with a name adds ".named %@".
    var homeKey: String { "home.greeting.\(rawValue)" }
}

extension MealMoment {
    var inviteKey: String { "home.invite.\(rawValue)" }
}
