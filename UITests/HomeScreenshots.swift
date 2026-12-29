import XCTest

/// The home in the real app, from a clean install. Local only, like `MainFlowScreenshots`: run with the
/// `Prato-UITests` scheme, one test at a time, uninstalling the app before each one. The newest photo of the
/// simulator needs to have no date, so the meal is of today.
@MainActor
final class HomeScreenshots: XCTestCase {
    private static let emptyDay = "Você precisa de cerca de 1.650 calorias hoje. Nada registrado ainda."
    private let estimate = EstimateRobot()
    private var app: XCUIApplication { estimate.app }

    override func setUp() async throws {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(pt-BR)", "-AppleLocale", "pt_BR"]
        app.launch()
        app.buttons["Continuar sem conta"].tap()
    }

    func testMorningCameraMealAndUndo() {
        estimate.check("O que você busca?")
        estimate.answer(objective: "Perder peso", age: "30")
        estimate.tap("Começar")
        estimate.check(Self.emptyDay)
        sleep(1)
        estimate.save("01-home-vazia")
        checkWater()

        openCamera()
        estimate.save("02-camera-pela-home")
        app.buttons["Hoje. Abre a lista do dia."].tap()
        estimate.check(Self.emptyDay)

        saveMeal()
        XCTAssertTrue(app.staticTexts["Refeição salva."].waitForExistence(timeout: 5))
        usleep(1_500_000)
        estimate.save("03-refeicao-salva")
        XCTAssertFalse(app.descendants(matching: .any)[Self.emptyDay].exists)
        app.buttons["Desfazer"].tap()
        estimate.check(Self.emptyDay)

        saveMeal()
        XCTAssertTrue(app.staticTexts["Refeição salva."].waitForNonExistence(timeout: 20))
        estimate.save("04-uma-refeicao")

        app.buttons["Dia anterior"].tap()
        estimate.check("Nada registrado neste dia.")
        estimate.save("05-dia-anterior-vazio")
        app.buttons["Próximo dia"].tap()
        XCTAssertTrue(app.buttons["Próximo dia"].waitForNonExistence(timeout: 3))
    }

    func testWithoutAGoal() {
        app.buttons["Pular perguntas"].tap()
        estimate.check("Fotografe sua primeira refeição de hoje.")
        sleep(1)
        estimate.save("06-sem-meta-vazia")
        openCamera()
    }

    /// With large text, the water is below what fits.
    private func checkWater() {
        let water = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS '1,6 L de água' AND label CONTAINS 'cerca de 6 copos'"))
            .firstMatch
        for _ in 0 ..< 4 where !(water.exists && water.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(water.exists)
    }

    private func openCamera() {
        app.buttons["Fotografar prato"].tap()
        // The simulator has no camera, so the screen says it.
        XCTAssertTrue(app.buttons["Escolher da galeria"].firstMatch.waitForExistence(timeout: 5))
        sleep(1)
    }

    private func saveMeal() {
        openCamera()
        app.buttons["Escolher da galeria"].firstMatch.tap()
        // The picker runs out of process: wait for its grid, then tap the newest photo.
        sleep(12)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.17, dy: 0.42)).tap()
        XCTAssertTrue(app.staticTexts["O que tem no prato?"].waitForExistence(timeout: 10))
        for food in ["Arroz", "Feijão", "Frango grelhado"] { estimate.tap(food) }
        estimate.tap("Informar peso")
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("400")
        app.buttons["Calcular"].firstMatch.tap()
        let confirm = app.buttons["Confirmar"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        sleep(2)
        confirm.tap()
    }
}
