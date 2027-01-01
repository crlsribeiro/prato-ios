import XCTest

/// Walks the photo flow in Portuguese and saves a screenshot of each state, with the ready-made answers of the Dev
/// build. Not part of CI: run with the `Prato-UITests` scheme and `TEST_RUNNER_SCREENSHOT_DIR=<folder>`. Needs at
/// least one photo in the simulator library.
@MainActor
final class MainFlowScreenshots: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testPhotoToHome() {
        openPhoto(answer: "several", allowed: false)
        XCTAssertTrue(app.buttons["Enviar foto"].waitForExistence(timeout: 10))
        save("01-permissao")
        app.buttons["Enviar foto"].tap()
        XCTAssertTrue(app.staticTexts["Olhando seu prato…"].waitForExistence(timeout: 3))
        save("02-analisando")
        XCTAssertTrue(app.buttons["Confirmar"].waitForExistence(timeout: 10))
        sleep(2)
        save("03-resultado")
        app.swipeUp()
        sleep(1)
        save("04-resultado-fim")
        app.swipeDown()
        app.buttons["Confirmar"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Fotografar prato"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Desfazer"].exists)
        sleep(1)
        save("05-home-sem-refeicao")
    }

    /// The only meal that the Dev build saves without the real service.
    func testListToHome() {
        openPhoto(answer: "several", allowed: false)
        app.buttons["Agora não"].tap()
        XCTAssertTrue(app.buttons["Escolher da lista"].waitForExistence(timeout: 5))
        sleep(1)
        save("10-envio-negado")
        app.buttons["Escolher da lista"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("cafe")
        sleep(1)
        save("11-lista")
        app.collectionViews.buttons.firstMatch.tap()
        let confirm = app.buttons["Confirmar"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        sleep(2)
        save("12-resultado-da-lista")
        app.swipeUp()
        app.swipeUp()
        sleep(1)
        save("13-resultado-da-lista-fim")
        app.swipeDown()
        app.swipeDown()
        confirm.tap()
        // The first meal asks for Apple Health; the sheet is of the system.
        let refuse = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'não permitir'")).firstMatch
        if refuse.waitForExistence(timeout: 10) { refuse.tap() }
        let understood = app.buttons["OK"]
        if understood.waitForExistence(timeout: 5) { understood.tap() }
        let meal = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH[c] 'Café'"))
        XCTAssertTrue(meal.firstMatch.waitForExistence(timeout: 5))
        sleep(2)
        save("14-home-com-refeicao")
    }

    func testSettings() {
        openHome(["-photo.sendToGoogle", "YES"])
        app.buttons.matching(NSPredicate(format: "label == 'Minha conta'")).firstMatch.tap()
        EstimateRobot().openPreferences()
        let toggle = app.switches["Enviar fotos para análise"]
        for _ in 0 ..< 4 where !(toggle.exists && toggle.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(toggle.exists)
        save("15-ajustes")
    }

    func testDoubt() { result("uncertain", as: "06-duvida") }
    func testDrink() { result("drink", as: "07-bebida") }
    func testNotFood() { problem("notFood", as: "08-nao-e-comida", title: "Não vi comida nem bebida nesta foto.") }
    func testOffline() { problem("offline", as: "09-sem-internet", title: "Sem internet.") }

    private func result(_ answer: String, as name: String) {
        openPhoto(answer: answer, allowed: true)
        XCTAssertTrue(app.buttons["Confirmar"].waitForExistence(timeout: 15))
        sleep(2)
        save(name)
        app.swipeUp()
        sleep(1)
        save("\(name)-fim")
    }

    private func problem(_ answer: String, as name: String, title: String) {
        openPhoto(answer: answer, allowed: true)
        XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 15))
        sleep(1)
        save(name)
    }

    /// The launch arguments are read as `UserDefaults`: the entry was already decided, and the answer of the service.
    private func openPhoto(answer: String, allowed: Bool) {
        openHome(["-fakePlate", answer] + (allowed ? ["-photo.sendToGoogle", "YES"] : []))
        app.buttons["Fotografar prato"].tap()
        let library = app.buttons["Escolher da galeria"].firstMatch
        XCTAssertTrue(library.waitForExistence(timeout: 10))
        sleep(1)
        library.tap()
        // The picker runs out of process, and ignores a tap that comes too early.
        // With large text, the notice of the system covers the grid.
        let notice = app.buttons["Fechar"].firstMatch
        if notice.waitForExistence(timeout: 15) { notice.tap() }
        let photo = app.images["PXGGridLayout-Info"].firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 30))
        for _ in 0 ..< 3 where photo.exists {
            sleep(3)
            photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            _ = photo.waitForNonExistence(timeout: 5)
        }
    }

    private func openHome(_ arguments: [String]) {
        app.launchArguments = [
            "-AppleLanguages", "(pt-BR)", "-AppleLocale", "pt_BR", "-account.entryDecided", "YES"
        ] + arguments
        app.launch()
        // The questionnaire, only for who did not answer yet.
        let skip = app.buttons["Pular perguntas"]
        if skip.waitForExistence(timeout: 5) { skip.tap() }
        XCTAssertTrue(app.buttons["Fotografar prato"].waitForExistence(timeout: 5))
    }

    private func save(_ name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        let environment = ProcessInfo.processInfo.environment
        guard let folder = environment["SCREENSHOT_DIR"] else { return }
        let file = "\(environment["SCREENSHOT_PREFIX"] ?? "")\(name).png"
        try? screenshot.pngRepresentation.write(to: URL(fileURLWithPath: folder).appendingPathComponent(file))
    }
}
