import XCTest

/// The questionnaire that opens by itself, in the real app. Local only, like `MainFlowScreenshots`: run with the
/// `Prato-UITests` scheme, one test at a time, each one right after installing the app
/// (`xcrun simctl uninstall <device> <bundle>`): every test starts from who never opened it.
@MainActor
final class QuestionnaireScreenshots: XCTestCase {
    private let estimate = EstimateRobot()
    private var app: XCUIApplication { estimate.app }

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testFromTheEntryToTheHome() {
        open()
        leaveEntry()
        estimate.check("O que você busca?")
        XCTAssertFalse(app.staticTexts["Suas refeições continuam aqui."].exists)
        sleep(1)
        estimate.save("01-pergunta-depois-da-entrada")

        estimate.answer(objective: "Perder peso", age: "30")
        estimate.check("Cerca de 1.650 calorias por dia.")
        estimate.save("02-resultado")
        estimate.tap("Começar")
        waitForHome()
        estimate.save("03-home-depois-de-comecar")

        open()
        waitForHome()
        XCTAssertFalse(app.staticTexts["O que você busca?"].exists)
        estimate.openSettingsFromHome()
        estimate.show("Refazer respostas")
        estimate.check("cerca de 1.650 kcal e 1,6 L")
        estimate.openPreferences()
        checkCounters(seen: 1, completed: 1, skipped: 0)
        estimate.save("04-diagnostico")
    }

    func testSkipNeverComesBack() {
        open()
        leaveEntry()
        estimate.check("O que você busca?")
        app.buttons["Pular perguntas"].tap()
        waitForHome()
        estimate.save("05-home-depois-de-pular")

        open()
        waitForHome()
        XCTAssertFalse(app.staticTexts["O que você busca?"].exists)
        estimate.openSettingsFromHome()
        estimate.show("Calcular minha estimativa")
        estimate.openPreferences()
        checkCounters(seen: 1, completed: 0, skipped: 1)
    }

    func testClosedInTheMiddleAsksAgainEmpty() {
        open()
        leaveEntry()
        estimate.tap("Perder peso")
        estimate.tap("Continuar")
        estimate.tap("Aceito")
        estimate.type("30", in: "Idade")
        estimate.type("165", in: "Altura")
        estimate.save("06-fechado-no-meio")

        open()
        estimate.check("O que você busca?")
        XCTAssertFalse(app.buttons["Continuar"].firstMatch.isEnabled)
        estimate.save("07-reaberto-vazio")
        estimate.tap("Perder peso")
        estimate.tap("Continuar")
        estimate.tap("Aceito")
        XCTAssertNotEqual(app.textFields["Idade"].value as? String, "30 anos")

        // Refusing is the same as skipping.
        open()
        estimate.tap("Manter minha dieta")
        estimate.tap("Continuar")
        estimate.tap("Agora não")
        waitForHome()
        open()
        waitForHome()
    }

    /// Needs a meal saved by a version without the questionnaire.
    func testWhoAlreadyUsedTheApp() {
        open()
        // `MainFlowScreenshots`, which saves the meal, does not go through the entry.
        if app.buttons["Continuar sem conta"].waitForExistence(timeout: 3) { leaveEntry() }
        estimate.check("O que você busca?")
        estimate.check("Suas refeições continuam aqui.")
        estimate.save("08-ja-usava-o-app")
        estimate.tap("Acompanhar o que como")
        estimate.tap("Começar")
        waitForHome()
        // The day of the meal is the day of the photo, which in the simulator is years ago: the count shows it.
        estimate.openSettingsFromHome()
        estimate.openPreferences()
        checkRow("Refeições com peso", 1)
        estimate.save("09-refeicoes-continuam")
    }

    private func open() {
        app.terminate()
        app.launchArguments = ["-AppleLanguages", "(pt-BR)", "-AppleLocale", "pt_BR"]
        app.launch()
    }

    private func leaveEntry() {
        let button = app.buttons["Continuar sem conta"]
        XCTAssertTrue(button.waitForExistence(timeout: 15))
        button.tap()
    }

    private func waitForHome() {
        XCTAssertTrue(app.buttons["Fotografar prato"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["O que você busca?"].waitForNonExistence(timeout: 2))
        sleep(1)
    }

    private func checkCounters(seen: Int, completed: Int, skipped: Int) {
        let counters = [
            ("Questionário visto", seen), ("Questionário concluído", completed), ("Questionário pulado", skipped)
        ]
        for (title, count) in counters { checkRow(title, count) }
    }

    private func checkRow(_ title: String, _ count: Int) {
        let row = app.cells.containing(.staticText, identifier: title).staticTexts["\(count)"]
        for _ in 0 ..< 12 where !row.exists { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(row.exists, "\(title) should be \(count)")
    }
}
