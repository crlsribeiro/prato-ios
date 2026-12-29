import XCTest

/// "Minha estimativa" in the real app: calculate in Settings, see the result, start, open the app again,
/// answer again and delete. Local only, like `MainFlowScreenshots`: run with the `Prato-UITests` scheme.
/// Deletes the answers of this simulator.
@MainActor
final class EstimateScreenshots: XCTestCase {
    private let estimate = EstimateRobot()

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testCalculateReopenRedoAndDelete() {
        estimate.openSettings()
        estimate.deleteIfThereIsAnything()
        estimate.show("Calcular minha estimativa")
        estimate.save("ajustes-sem-respostas")

        estimate.tap("Calcular minha estimativa")
        estimate.answer(objective: "Perder peso", age: "30")
        estimate.check("Cerca de 1.650 calorias por dia.")
        estimate.check("Seu IMC é 24,9, Adequado.")
        estimate.save("perder")
        estimate.tap("Como calculamos")
        estimate.check("Seu corpo parado")
        estimate.save("como-calculamos")
        estimate.tap("OK")
        estimate.tap("Começar")
        estimate.show("Refazer respostas")
        estimate.save("ajustes-com-meta")

        // Closed and opened again: the goal is still there.
        estimate.openSettings()
        estimate.show("Refazer respostas")
        estimate.check("cerca de 1.650 kcal e 1,6 L")

        // Answering again comes filled in, and canceling keeps the goal.
        estimate.tap("Refazer respostas")
        estimate.tap("Continuar")
        XCTAssertEqual(estimate.app.textFields["Idade"].value as? String, "30 anos")
        estimate.save("refazer-preenchido")
        estimate.tap("Cancelar")
        estimate.check("cerca de 1.650 kcal e 1,6 L")

        estimate.tap("Apagar meus dados")
        estimate.check("Apagar seus dados?")
        estimate.save("apagar-confirmacao")
        estimate.confirmDelete()
        estimate.show("Calcular minha estimativa")
        XCTAssertFalse(estimate.app.buttons["Refazer respostas"].exists)
    }
}

/// Finds things by what is written, scrolling to them.
@MainActor
struct EstimateRobot {
    let app = XCUIApplication()

    /// Launches the app and goes to Settings. Who did not answer yet skips the questionnaire first.
    func openSettings(arguments: [String] = ["-AppleLanguages", "(pt-BR)", "-AppleLocale", "pt_BR"]) {
        app.terminate()
        app.launchArguments = arguments + ["-account.entryDecided", "YES"]
        app.launch()
        let skip = app.buttons.matching(
            NSPredicate(format: "label IN {'Pular perguntas', 'Skip questions'}")
        ).firstMatch
        if skip.waitForExistence(timeout: 3) { skip.tap() }
        openSettingsFromCamera()
    }

    func openSettingsFromCamera() {
        let pill = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Hoje' OR label BEGINSWITH 'Today'"))
        XCTAssertTrue(pill.firstMatch.waitForExistence(timeout: 15))
        pill.firstMatch.tap()
        let settings = app.buttons.matching(NSPredicate(format: "label IN {'Ajustes', 'Settings'}")).firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()
        XCTAssertTrue(app.navigationBars.buttons["OK"].waitForExistence(timeout: 5))
    }

    func deleteIfThereIsAnything() {
        guard element("Apagar meus dados", in: app.buttons, swipes: 5).exists else { return }
        tap("Apagar meus dados")
        confirmDelete()
        XCTAssertTrue(element("Calcular minha estimativa", in: app.buttons).exists)
    }

    /// The button of the dialog, and not the row with the same text behind it.
    func confirmDelete() {
        XCTAssertTrue(app.staticTexts["Apagar seus dados?"].waitForExistence(timeout: 5))
        let buttons = app.buttons.matching(identifier: "Apagar meus dados").allElementsBoundByIndex
        buttons.first(where: \.isHittable)?.tap()
    }

    /// From the objective to the result.
    func answer(
        objective: String, age: String, height: String = "165", weight: String = "68", health: String = "Nenhuma delas"
    ) {
        tap(objective)
        tap("Continuar")
        if app.buttons["Aceito"].waitForExistence(timeout: 2) { tap("Aceito") }
        type(age, in: "Idade")
        if Int(age) ?? 0 >= 18 {
            type(height, in: "Altura")
            type(weight, in: "Peso")
            closeKeyboard()
            tap("Sexo")
            app.buttons["Feminino"].tap()
            tap("Continuar")
            tap("Me mexo um pouco")
            tap("Continuar")
            tap(health)
            tap("Ver meu resultado")
        } else {
            closeKeyboard()
            tap("Continuar")
        }
        XCTAssertTrue(app.staticTexts["Seu ponto de partida"].waitForExistence(timeout: 5))
        // The ring closes.
        sleep(2)
    }

    func type(_ text: String, in title: String) {
        let field = element(title, in: app.textFields)
        field.tap()
        field.typeText(text)
    }

    func closeKeyboard() {
        for title in ["Próximo", "Pronto"] where app.buttons[title].exists && app.buttons[title].isHittable {
            app.buttons[title].tap()
        }
        if app.keyboards.firstMatch.exists { app.swipeDown() }
    }

    func tap(_ title: String) {
        let button = element(title, in: app.buttons)
        XCTAssertTrue(button.exists, "\(title) is missing")
        button.tap()
    }

    func show(_ title: String) {
        XCTAssertTrue(element(title, in: app.buttons).isHittable, "\(title) is not reachable")
    }

    /// Something written or read by VoiceOver.
    func check(_ text: String) {
        let predicate = NSPredicate(format: "label == %@ OR value == %@", text, text)
        let match = app.descendants(matching: .any).matching(predicate).firstMatch
        XCTAssertTrue(match.waitForExistence(timeout: 5), "\(text) is missing")
    }

    /// Scrolls until it can be tapped: down first, then back up.
    private func element(_ title: String, in query: XCUIElementQuery, swipes: Int = 12) -> XCUIElement {
        let match = query.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        _ = match.waitForExistence(timeout: 2)
        for swipe in 0 ..< swipes * 2 where !(match.exists && match.isHittable) {
            if swipe < swipes { app.swipeUp(velocity: .slow) } else { app.swipeDown(velocity: .slow) }
        }
        return match
    }

    /// `TEST_RUNNER_SCREENSHOT_DIR=<folder>` also writes the file, with `TEST_RUNNER_SCREENSHOT_PREFIX` in the name.
    func save(_ name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let environment = ProcessInfo.processInfo.environment
        guard let folder = environment["SCREENSHOT_DIR"] else { return }
        let file = "\(environment["SCREENSHOT_PREFIX"] ?? "")\(name).png"
        try? screenshot.pngRepresentation.write(to: URL(fileURLWithPath: folder).appendingPathComponent(file))
    }
}
