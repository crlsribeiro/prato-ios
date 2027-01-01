import XCTest

/// "Minha conta" and "Ajustes" in the real app, without an account. Local only, like `MainFlowScreenshots`.
/// Deletes the answers of this simulator.
@MainActor
final class AccountScreenshots: XCTestCase {
    private let estimate = EstimateRobot()

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testAnswersAndPreferences() {
        estimate.openSettings()
        estimate.deleteIfThereIsAnything()
        estimate.save("conta-sem-respostas")
        estimate.tap("Calcular minha estimativa")
        estimate.answer(objective: "Perder peso", age: "30")
        estimate.tap("Começar")
        estimate.show("Refazer respostas")
        estimate.save("conta-com-respostas")
        estimate.show("Apagar meus dados")
        estimate.save("conta-meus-dados")
        XCTAssertFalse(estimate.app.buttons["Sair"].exists)
        XCTAssertFalse(estimate.app.buttons["Apagar conta"].exists)

        estimate.openPreferences()
        estimate.save("ajustes")
        estimate.app.navigationBars.buttons.firstMatch.tap()
        estimate.tap("Sobre")
        estimate.check("Versão 1.0.0 (1)")
        estimate.save("sobre")
        estimate.app.swipeUp()
        estimate.save("sobre-fim")
        XCTAssertFalse(estimate.app.buttons["Política de privacidade"].exists)
        XCTAssertFalse(estimate.app.buttons["Falar com o Prato"].exists)
    }
}
