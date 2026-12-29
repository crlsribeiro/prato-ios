import XCTest

/// The entry of the login (RN2, RN3) as a person finds it. Local only, like `MainFlowScreenshots`.
/// Never taps the Apple button: that would open the system sheet.
@MainActor
final class EntryScreenshots: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testEveryPartIsReachableInOrder() {
        launch(textSize: nil)
        checkOrder()
        XCTAssertTrue(app.staticTexts["Entrar não envia suas refeições para lugar nenhum."].isHittable)
        save("entrada")
    }

    func testEveryPartIsReachableWithTheLargestText() {
        launch(textSize: "UICTContentSizeCategoryAccessibilityXXXL")
        checkOrder()
        save("entrada-texto-grande")
    }

    func testContinueWithoutAccountOpensTheCamera() {
        launch(textSize: nil)

        app.buttons["Continuar sem conta"].tap()
        // Only for who did not answer yet.
        let skip = app.buttons["Pular perguntas"]
        if skip.waitForExistence(timeout: 3) { skip.tap() }

        XCTAssertTrue(app.buttons["Tirar foto do prato"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Continuar sem conta"].exists)
    }

    private func launch(textSize: String?) {
        app.launchArguments = ["-AppleLanguages", "(pt-BR)", "-AppleLocale", "pt_BR", "-account.entryDecided", "NO"]
        if let textSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", textSize] }
        app.launch()
        XCTAssertTrue(app.buttons["Continuar sem conta"].waitForExistence(timeout: 10))
    }

    /// The sentence, the Apple button and "Continuar sem conta", from top to bottom; both buttons on screen.
    private func checkOrder() {
        let headline = app.staticTexts["Fotografe o prato e eu falo as calorias."]
        let apple = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Apple'")).firstMatch
        let skip = app.buttons["Continuar sem conta"]
        XCTAssertTrue(headline.isHittable)
        XCTAssertTrue(apple.isHittable)
        XCTAssertTrue(skip.isHittable)
        XCTAssertLessThan(headline.frame.minY, apple.frame.minY)
        XCTAssertLessThan(apple.frame.minY, skip.frame.minY)
    }

    private func save(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
