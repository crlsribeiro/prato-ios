import XCTest

/// Walks the main flow in Portuguese and saves a screenshot of each step: camera (unavailable in the
/// simulator) → library → plate → today. Not part of CI: run with the `Prato-UITests` scheme and
/// `TEST_RUNNER_SCREENSHOT_DIR=<folder>`. Needs at least one photo in the simulator library.
@MainActor
final class MainFlowScreenshots: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app.launchArguments += ["-AppleLanguages", "(pt-BR)", "-AppleLocale", "pt_BR"]
        // Read as `UserDefaults`: the entry was already decided. To photograph it, use "NO".
        app.launchArguments += ["-account.entryDecided", "YES"]
        app.launch()
        // The questionnaire, only for who did not answer yet.
        let skip = app.buttons["Pular perguntas"]
        if skip.waitForExistence(timeout: 5) { skip.tap() }
        let camera = app.buttons["Fotografar prato"]
        XCTAssertTrue(camera.waitForExistence(timeout: 5))
        camera.tap()
    }

    func testCameraToPlateToToday() throws {
        let library = app.buttons["Escolher da galeria"].firstMatch
        XCTAssertTrue(library.waitForExistence(timeout: 10))
        save("01-camera-indisponivel")

        library.tap()
        // The picker runs out of process: wait for its grid, then tap the newest photo (first cell, under the privacy banner).
        sleep(25)
        save("02-galeria")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.17, dy: 0.42)).tap()

        XCTAssertTrue(app.staticTexts["O que tem no prato?"].waitForExistence(timeout: 10))
        for food in ["Arroz", "Feijão", "Frango grelhado"] {
            app.buttons[food].firstMatch.tap()
        }
        app.buttons["Informar peso"].firstMatch.tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("482")
        app.buttons["Calcular"].firstMatch.tap()

        let confirm = app.buttons["Confirmar"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        sleep(2)
        save("03-prato-resultado")

        confirm.tap()
        XCTAssertTrue(app.staticTexts["Refeição salva."].waitForExistence(timeout: 5))
        save("04-hoje-desfazer")
    }

    private func save(_ name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        guard let folder = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] else { return }
        let url = URL(fileURLWithPath: folder).appendingPathComponent("\(name).png")
        try? screenshot.pngRepresentation.write(to: url)
    }
}
