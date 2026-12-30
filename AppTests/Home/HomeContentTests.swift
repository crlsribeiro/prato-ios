import Core
import Foundation
import Testing
@testable import Prato

/// Every row of the tables of the home (design: "Estados de hoje", "Hoje, sem meta", "Demais estados").
@MainActor
@Suite("Home · Content")
struct HomeContentTests {
    private let rig = TodayTestRig()
    nonisolated private static let goal = GoalPeriod(from: day, kcal: 1650, waterMl: 1600)
    nonisolated private static let day = LocalDay(Date(timeIntervalSince1970: 0), in: .gmt)

    private func content(
        _ meals: [MealRecord]?,
        title: DayTitle = .today,
        target: GoalPeriod? = Self.goal,
        hour: Int = 13,
        arriving: UUID? = nil
    ) -> HomeContent {
        HomeContent(
            HomeDay(
                title: title, meals: meals, target: target, now: rig.date(day: 5, hour: hour),
                calendar: rig.calendar, arrivingMealID: arriving
            ),
            foodNames: { ids in ids.compactMap { Self.names[$0.rawValue] } }
        )
    }

    private static let names = [
        "rice": "Arroz", "beans": "Feijão", "chicken": "Frango grelhado", "salad": "Salada verde", "egg": "Ovo"
    ]

    /// One meal per value, from 8:00 on.
    private func meals(_ kcal: [Double], photoAt: Int? = nil) -> [MealRecord] {
        kcal.enumerated().map { index, value in
            rig.meal(
                at: rig.date(day: 5, hour: 8 + index),
                confidence: index == photoAt ? .photo : .weighed,
                kcal: value,
                range: 450 ... 830
            )
        }
    }

    @Test("A meal from the photo shows the names it was saved with, next to the ones of the old list")
    func namesFromThePhoto() {
        var meal = rig.meal(at: rig.date(day: 5, hour: 12), confidence: .photo)
        meal.items = [
            .init(foodID: "cheeseburger", portion: .normal, grams: 220, name: "Cheeseburger"),
            .init(foodID: .outsideTable, portion: .normal, grams: 30, name: "Molho da casa"),
            .init(foodID: "rice", portion: .normal, grams: 100)
        ]

        #expect(content([meal]).meals.first?.title == .foods(["Cheeseburger", "molho da casa", "arroz"]))
    }

    // MARK: Today, with a goal

    @Test("Manhã com meta: de quanto preciso, em kcal e em litros, com o anel vazio", .tags(.acceptance))
    func morning() {
        let home = content([], hour: 8)

        #expect(home.top == .need(.morning))
        #expect(home.center == .need(1650))
        #expect(home.water == WaterTarget(sex: .female))
        #expect(home.invite == .breakfast)
        #expect(home.ringKcal.isEmpty)
        #expect(home.goal == 1650)
        #expect(home.meals.isEmpty)
        #expect(home.macros == nil)
    }

    @Test("Durante o dia: 1.070 de cerca de 1.650, e faltam 580", .tags(.acceptance))
    func duringTheDay() {
        let home = content(meals([320, 610, 140]))

        #expect(home.top == .left(580, isApproximate: false))
        #expect(home.center == .total(1070, isApproximate: false, goal: 1650, isToday: true, meals: 3))
        #expect(home.ringKcal == [320, 610, 140])
        #expect(home.water == nil)
        #expect(home.invite == nil)
    }

    @Test("The total is the same as in the camera pill")
    func sameAsThePill() throws {
        let day = meals([588, 641.3], photoAt: 1)
        for meal in day { try rig.repository.save(meal) }
        let pill = try #require(rig.makeViewModel().todayTotal())

        guard case let .total(kcal, isApproximate, _, _, _) = content(day).center else {
            Issue.record("There is no total")
            return
        }
        #expect(DayTotal(kcal: kcal, isApproximate: isApproximate) == pill)
    }

    @Test("Perto e acima da meta", .tags(.acceptance), arguments: [
        (1590.0, HomeContent.Top.left(60, isApproximate: false)),
        (1600, .near), (1700, .near), (1710, .above)
    ])
    func nearAndAbove(total: Double, expected: HomeContent.Top) {
        let home = content(meals([total]))

        #expect(home.top == expected)
        #expect(home.goal == 1650)
    }

    @Test("Total com estimativa pela foto: o total e o que falta com \"~\"", .tags(.acceptance))
    func withEstimate() {
        let home = content(meals([430, 640], photoAt: 1))

        #expect(home.top == .left(580, isApproximate: true))
        #expect(home.center == .total(1070, isApproximate: true, goal: 1650, isToday: true, meals: 2))
    }

    // MARK: Today, without a goal

    @Test("Sem meta: o total no centro, sem nada que falte", .tags(.acceptance), arguments: [
        nil, GoalPeriod(from: day, kcal: nil, waterMl: nil), GoalPeriod(from: day, kcal: nil, waterMl: 1600)
    ])
    func withoutGoal(target: GoalPeriod?) {
        let home = content(meals([320, 610, 140]), target: target)
        #expect(home.top == .greeting(.afternoon))
        #expect(home.center == .total(1070, isApproximate: false, goal: nil, isToday: true, meals: 3))
        #expect(home.goal == nil)

        let empty = content([], target: target, hour: 19)
        #expect(empty.top == .firstMeal(.evening))
        #expect(empty.center == .cutlery)
        #expect(empty.water == nil)
        #expect(empty.invite == nil)
    }

    // MARK: Past days

    @Test("A past day has the total and its goal, never what was missing", arguments: [
        [300.0], [1650], [2400]
    ])
    func past(kcal: [Double]) {
        let home = content(meals(kcal), title: .yesterday)

        #expect(home.top == .past(.yesterday))
        #expect(home.center == .total(Int(kcal[0]), isApproximate: false, goal: 1650, isToday: false, meals: 1))
        #expect(home.isPast)
    }

    @Test("An empty past day is only the outline, even with a goal")
    func emptyPast() {
        let home = content([], title: .yesterday)

        #expect(home.top == .past(.yesterday))
        #expect(home.center == .outline)
        #expect(home.goal == nil)
        #expect(home.water == nil)
        #expect(home.invite == nil)
    }

    // MARK: Error

    @Test("Falha ao ler as refeições: só a saudação, sem total nem quanto falta", .tags(.acceptance))
    func failed() {
        let today = content(nil)
        #expect(today.top == .greeting(.afternoon))
        #expect(today.center == nil)
        #expect(today.water == nil)
        #expect(content(nil, title: .yesterday).top == .past(.yesterday))
    }

    // MARK: Saving and undoing

    @Test("Salvar: a home surge com o total anterior e depois diminui o que falta", .tags(.acceptance))
    func arriving() throws {
        let day = meals([320, 480])
        let new = try #require(day.last)

        let before = content(day, arriving: new.id)
        #expect(before.top == .left(1330, isApproximate: false))
        #expect(before.ringKcal == [320])
        #expect(before.meals.count == 1)

        let after = content(day)
        #expect(after.top == .left(850, isApproximate: false))
        #expect(after.ringKcal == [320, 480])
    }

    @Test("The first meal of the day arrives over the empty day")
    func firstMealArrives() throws {
        let day = meals([480])

        #expect(content(day, arriving: day.first?.id).top == .need(.afternoon))
    }

    @Test("The ring of the day with the new meal says where its photo goes, before the numbers change")
    func arrivingPlace() throws {
        let day = meals([320, 480])
        let new = try #require(day.last)

        #expect(content(day, arriving: new.id).arriving == .init(position: 1, kcal: [320, 480], goal: 1650))
        #expect(content(day).arriving == nil)
        // Not on this day.
        #expect(content(day, arriving: UUID()).arriving == nil)
        // A photo of the library may be of an earlier hour.
        #expect(content(day, arriving: day[0].id).arriving?.position == 0)
    }

    @Test("The first meal of a past day arrives with the goal of that day")
    func arrivingInThePast() {
        let day = meals([480])
        let home = content(day, title: .yesterday, arriving: day[0].id)

        #expect(home.goal == nil)
        #expect(home.arriving == .init(position: 0, kcal: [480], goal: 1650))
    }

    // MARK: Meals

    @Test("Cada prato no anel: a foto de cada trecho é a da própria refeição", .tags(.acceptance))
    func ringMeals() {
        let home = content(meals([320, 0, 140]))

        #expect(home.ringMeals.map(\.numbers.kcal) == home.ringKcal)
        #expect(home.ringMeals.map(\.id) == home.meals.reversed().map(\.id))
    }

    @Test("Refeições na lista: a mais recente primeiro; no anel, a mais antiga", .tags(.acceptance))
    func order() {
        let day = meals([320, 610, 140])
        let home = content([day[1], day[2], day[0]])

        #expect(home.meals.map(\.numbers.kcal) == [140, 610, 320])
        #expect(home.ringKcal == [320, 610, 140])
    }

    @Test("Meals at the same time never swap places between two loads")
    func sameTime() {
        let day = [100.0, 200, 300].map { rig.meal(at: rig.date(day: 5, hour: 12), kcal: $0) }

        #expect(content(day).ringKcal == content(day.reversed()).ringKcal)
        #expect(content(day).meals.map(\.id) == content(day.reversed()).meals.map(\.id))
    }

    @Test("The name has the foods in the order they were chosen", arguments: [
        (["rice"], HomeMeal.Title.foods(["Arroz"])),
        (["rice", "beans", "chicken"], .foods(["Arroz", "feijão", "frango grelhado"])),
        (["rice", "beans", "chicken", "salad"], .more("Arroz, feijão", 2)),
        (["rice", "beans", "chicken", "salad", "egg"], .more("Arroz, feijão", 3)),
        (["gone", "beans"], .foods(["Feijão"])),
        (["gone"], .unnamed),
        ([], .unnamed)
    ])
    func mealTitle(foods: [String], expected: HomeMeal.Title) {
        let meal = rig.meal(at: rig.clock.now, foods: foods.map { FoodID(rawValue: $0) })

        #expect(content([meal]).meals.first?.title == expected)
    }

    @Test("The name is written as a sentence")
    func mealTitleText() {
        let portuguese = Locale(identifier: "pt_BR")
        let title = HomeMeal.Title.foods(["Arroz", "feijão", "frango grelhado"])

        #expect(title.joined(locale: portuguese) == "Arroz, feijão e frango grelhado")
        #expect(HomeMeal.Title.foods(["Arroz"]).joined(locale: portuguese) == "Arroz")
    }

    @Test("The macros of the day, approximate with a photo estimate")
    func macros() {
        #expect(content(meals([320])).macros == .init(protein: 60, carbs: 71, fat: 5, isApproximate: false))
        #expect(content(meals([320], photoAt: 0)).macros?.isApproximate == true)
    }
}
