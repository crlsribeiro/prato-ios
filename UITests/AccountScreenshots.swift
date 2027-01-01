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
    }
}
