import Core
import Foundation
import Testing
@testable import Prato

/// Where the app opens and where each screen leads, by flag (design: "Destino conforme as flags").
@MainActor
@Suite("Home · Route")
struct HomeRouteTests {
    private let goal: GoalTestRig
    private let day = TodayTestRig()
    private let plate = PlateTestRig()
    private let camera = FakeCamera(status: .notDetermined)
    private let counters = HomeCounters(defaults: TestDefaults.make())

    init() throws {
        goal = try GoalTestRig()
        // The same moment for the meals and for the goal.
        goal.clock.now = day.clock.now
    }

    private func launch(home: Bool = true, dailyGoal: Bool = true, account: AccountSession? = nil) -> AppRouter {
        let plate = plate
        return AppRouter(
            camera: CameraViewModel(camera: camera),
            today: day.makeViewModel(),
            account: account,
            goal: dailyGoal ? goal.makeBook() : nil,
            homeCounters: home ? counters : nil,
            makePlate: { _ in plate.makeViewModel() }
        )
    }

    private func save(kcal: Double, day number: Int = 5) throws -> MealRecord {
        let meal = day.meal(at: day.date(day: number, hour: 12), kcal: kcal)
        try day.repository.save(meal)
        return meal
    }

    private func content(_ router: AppRouter, _ book: GoalBook?) throws -> HomeContent {
        let shown = try #require(router.today.homeDay(target: book?.targets(on: router.today.day)))
        return HomeContent(shown, foodNames: { _ in [] })
    }

    // MARK: Flags

    @Test("Flags desligadas: abre na câmera; cada combinação das três tem o seu caminho", .tags(.acceptance),
          arguments: [false, true], [(false, false), (false, true), (true, false), (true, true)])
    func eightCombinations(login: Bool, flags: (home: Bool, dailyGoal: Bool)) throws {
        let session = login ? AccountTestRig().makeSession() : nil
        let router = launch(home: flags.home, dailyGoal: flags.dailyGoal, account: session)
        if login {
            #expect(router.screen == .login)
            session?.continueWithoutAccount()
            router.loginFinished()
        }
        if flags.dailyGoal {
            #expect(router.screen == .goal)
            router.questionnaire?.skip()
            router.questionnaireFinished()
        }

        #expect(router.screen == (flags.home ? .today : .camera))
        #expect(router.showsHome == flags.home)

        // Whatever the flags, a saved meal opens its day.
        router.openCamera()
        router.photoTaken(PlatePhoto(thumbnailJPEG: nil, takenAt: day.clock.now))
        router.mealSaved(try save(kcal: 480))
        #expect(router.screen == .today)
    }

    @Test("Who already decided, or has a file that does not open, goes straight to the home", arguments: [true, false])
    func straightToTheHome(isReadable: Bool) throws {
        if isReadable { try goal.makeBook().save(.answered(.ana)) } else { try goal.putInFile("{") }

        let router = launch()

        #expect(router.screen == .today)
        #expect(router.today.state == .empty)
    }

    // MARK: Camera

    @Test("Abrir na home não liga a câmera nem pede permissão", .tags(.acceptance))
    func homeNeverTouchesTheCamera() async {
        let router = launch(dailyGoal: false)
        router.homeShown()
        router.today.showPreviousDay()
        router.dayMayHaveChanged()
        await Task.yield()

        #expect(router.camera.state == .idle)
        #expect(await camera.requestAccessCalls == 0)
        #expect(await camera.startCalls == 0)
    }

    @Test("Fotografar em um toque, de qualquer estado da home", .tags(.acceptance), arguments: [
        "today", "past", "failed"
    ])
    func oneTap(state: String) {
        let router = launch(dailyGoal: false)
        if state == "past" { router.today.showPreviousDay() }
        if state == "failed" {
            day.repository.failsToLoad = true
            router.today.load()
        }

        router.openCameraFromHome()

        #expect(router.screen == .camera)
        // The camera starts with the tap, not after the transition.
        #expect(router.cameraStartDelay == .zero)
        #expect(counters.count(.camera) == 1)
    }

    @Test("The pill of the camera goes back to the home, on today")
    func backFromTheCamera() {
        let router = launch(dailyGoal: false)
        router.today.showPreviousDay()
        router.openCameraFromHome()

        router.openToday()

        #expect(router.screen == .today)
        #expect(router.today.isToday)
    }

    @Test("Diagnostics counts each time the home opens and each camera opened from it")
    func counting() {
        let router = launch(dailyGoal: false)
        router.homeShown()
        router.openCameraFromHome()
        router.openToday()
        router.homeShown()

        #expect(HomeCounters.Event.allCases.map(counters.count) == [2, 1])
        #expect(HomeCounters.Event.allCases.map(\.entry) == ["home.counters.opened", "home.counters.camera"])
    }

    // MARK: Saving and undoing

    @Test("Salvar e desfazer: o que falta diminui 480 e volta", .tags(.acceptance))
    func saveAndUndo() throws {
        let book = goal.makeBook()
        try book.save(.answered(.ana))
        let router = launch()
        #expect(try content(router, book).top == .need(.afternoon))

        router.mealSaved(try save(kcal: 480))
        // It appears as it was, and then the meal arrives.
        #expect(try content(router, book).top == .need(.afternoon))
        router.today.mealArrived()
        #expect(try content(router, book).top == .left(1170, isApproximate: false))

        router.today.undoSave()
        #expect(try content(router, book).top == .need(.afternoon))
    }

    // MARK: Day

    @Test("O dia virou: hoje vazio, com a meta normal, sem saldo de ontem", .tags(.acceptance))
    func newDay() throws {
        let book = goal.makeBook()
        try book.save(.answered(.ana))
        _ = try save(kcal: 1350)
        let router = launch()
        #expect(try content(router, book).top == .left(300, isApproximate: false))

        midnight()
        router.dayMayHaveChanged()

        #expect(router.screen == .today)
        #expect(try content(router, book).top == .need(.evening))
        #expect(try content(router, book).center == .need(1650))
    }

    @Test("Câmera e prato em andamento não são interrompidos, e a pílula já é a de hoje", arguments: [true, false])
    func newDayInTheMiddle(onPlate: Bool) throws {
        _ = try save(kcal: 600)
        let router = launch(dailyGoal: false)
        router.openCameraFromHome()
        if onPlate { router.photoTaken(PlatePhoto(thumbnailJPEG: nil, takenAt: day.clock.now)) }
        #expect(router.todayTotal != nil)

        midnight()
        router.dayMayHaveChanged()

        #expect(router.screen == (onPlate ? .plate : .camera))
        #expect((router.plateViewModel != nil) == onPlate)
        #expect(router.todayTotal == nil)
        #expect(router.today.isToday)
    }

    @Test("With `home` off the day on screen stays, as before")
    func newDayWithoutHome() {
        let router = launch(home: false, dailyGoal: false)
        router.openToday()
        let shown = router.today.day

        midnight()
        router.dayMayHaveChanged()

        #expect(router.today.day == shown)
    }

    @Test("A birthday in the night already changes the goal, whatever the screen")
    func goalOfTheNewDay() throws {
        try goal.makeBook().save(.answered(.ana.with(age: 59)))
        let router = launch(home: false)
        #expect(router.goal?.savedAnswers?.body.age == 59)

        goal.clock.now = day.date(day: 5, hour: 12).addingTimeInterval(366 * 86_400)
        router.dayMayHaveChanged()

        #expect(try goal.makeStore().load()?.periods.count == 2)
    }

    @Test("Meta mudou: ontem continua com a meta de ontem", .tags(.acceptance))
    func yesterdaysGoal() throws {
        let book = goal.makeBook()
        goal.clock.now = day.date(day: 4, hour: 9)
        try book.save(.answered(.ana))
        goal.clock.now = day.clock.now
        try book.save(.answered(.ana.with(weightTenths: 600)))
        _ = try save(kcal: 1070, day: 4)
        let router = launch()
        let today = try content(router, book).goal
        #expect(today != nil)
        #expect(today != 1650)

        router.today.showPreviousDay()
        #expect(try content(router, book).goal == 1650)
        #expect(try content(router, book).top == .past(.yesterday))
    }

    @Test("Before the first goal, a day has none")
    func beforeTheGoal() throws {
        let book = goal.makeBook()
        try book.save(.answered(.ana))
        _ = try save(kcal: 500, day: 4)
        let router = launch()
        router.today.showPreviousDay()

        #expect(try content(router, book).goal == nil)
    }

    @Test("Falha ao ler: tenta de novo e volta", .tags(.acceptance))
    func readError() throws {
        _ = try save(kcal: 500)
        day.repository.failsToLoad = true
        let router = launch(dailyGoal: false)
        #expect(try content(router, nil).center == nil)

        day.repository.failsToLoad = false
        router.today.load()
        #expect(try content(router, nil).center != nil)
    }

    private func midnight() {
        day.clock.now = day.date(day: 6, hour: 0)
        goal.clock.now = day.clock.now
    }
}
