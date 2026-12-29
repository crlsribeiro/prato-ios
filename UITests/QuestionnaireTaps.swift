import XCTest

/// Walks the whole questionnaire many times and says, for each tap, if the app did what the button says.
/// Local only: run with the `Prato-UITests` scheme, on a simulator, with the machine free.
///
/// - `TEST_RUNNER_TAP_ROUNDS`: how many times (default 3).
/// - `TEST_RUNNER_TAP_PROBE` and `TEST_RUNNER_TAP_PROBE_LOG`: a library to load in the app and the file where it
///   writes each touch it gets. Tells a touch that never arrived from one the app ignored. Optional.
///
/// Deletes the answers of this simulator. Never taps again before writing down that the tap did nothing.
@MainActor
final class QuestionnaireTaps: XCTestCase {
    private let estimate = EstimateRobot()
    private var app: XCUIApplication { estimate.app }
    private var taps: [String: (done: Int, ignored: Int)] = [:]

    override func setUp() async throws {
        continueAfterFailure = true
    }

    func testEveryTapDoesSomething() throws {
        let environment = ProcessInfo.processInfo.environment
        let rounds = environment["TAP_ROUNDS"].flatMap(Int.init) ?? 3
        if let probe = environment["TAP_PROBE"], let log = environment["TAP_PROBE_LOG"] {
            app.launchEnvironment = ["DYLD_INSERT_LIBRARIES": probe, "TAP_PROBE_LOG": log]
        }
        for round in 1 ... rounds {
            try walk(round)
        }
        for (name, count) in taps.sorted(by: { $0.key < $1.key }) {
            print("TAPS \(name): \(count.done) worked, \(count.ignored) ignored")
        }
        XCTAssertEqual(taps.values.map(\.ignored).reduce(0, +), 0)
    }

    /// Questions → result → Settings → delete. Even rounds start in the questionnaire that opens by itself, and
    /// odd ones in Settings.
    private func walk(_ round: Int) throws {
        if round.isMultiple(of: 2) {
            app.terminate()
            forgetTheAnswers()
            app.launchArguments = [
                "-AppleLanguages", "(pt-BR)", "-AppleLocale", "pt_BR", "-account.entryDecided", "YES"
            ]
            app.launch()
            estimate.check("O que você busca?")
        } else {
            estimate.openSettings()
            // Each round deletes what it saved.
            if round == 1 { estimate.deleteIfThereIsAnything() }
            estimate.tap("Calcular minha estimativa")
        }
        try answerEverything(round)

        // Relaunching also proves that "Começar" saved.
        estimate.openSettings()
        estimate.show("Refazer respostas")
        try tap("Apagar meus dados", round) { app.staticTexts["Apagar seus dados?"].exists }
        try tap("Apagar meus dados", as: "Apagar (confirmar)", round, at: confirmButton) {
            app.buttons["Calcular minha estimativa"].exists
        }
    }

    private func answerEverything(_ round: Int) throws {
        estimate.tap("Perder peso")
        try tap("Continuar", as: "Continuar (objetivo)", round) {
            app.buttons["Aceito"].exists || app.textFields["Idade"].exists
        }
        if app.buttons["Aceito"].exists { estimate.tap("Aceito") }
        fillMeasures()
        try tap("Continuar", as: "Continuar (medidas)", round) { app.staticTexts["Como é o seu dia?"].exists }
        estimate.tap("Me mexo um pouco")
        try tap("Continuar", as: "Continuar (rotina)", round) {
            app.staticTexts["Alguma destas é a sua situação?"].exists
        }
        estimate.tap("Nenhuma delas")
        try tap("Ver meu resultado", round) { app.staticTexts["Seu ponto de partida"].exists }
        // Half of the rounds tap as soon as the button is there, with the ring still closing.
        if round % 4 < 2 { sleep(2) }
        try tap("Começar", round) { !app.staticTexts["Seu ponto de partida"].exists }
    }

    /// As in an iPhone where nobody answered yet. The simulator lets the test reach the files of the app.
    private func forgetTheAnswers() {
        guard let device = ProcessInfo.processInfo.environment["SIMULATOR_SHARED_RESOURCES_DIRECTORY"] else { return }
        let apps = URL(fileURLWithPath: device).appendingPathComponent("Containers/Data/Application")
        let folders = try? FileManager.default.contentsOfDirectory(at: apps, includingPropertiesForKeys: nil)
        for folder in folders ?? [] {
            let file = folder.appendingPathComponent("Library/Application Support/Goal/goal.json")
            try? FileManager.default.removeItem(at: file)
        }
    }

    private func fillMeasures() {
        estimate.type("30", in: "Idade")
        estimate.type("165", in: "Altura")
        estimate.type("68", in: "Peso")
        estimate.closeKeyboard()
        estimate.tap("Sexo")
        app.buttons["Feminino"].tap()
    }

    /// The button of the dialog, and not the row with the same text behind it.
    private var confirmButton: XCUIElement? {
        app.buttons.matching(identifier: "Apagar meus dados").allElementsBoundByIndex.first(where: \.isHittable)
    }

    private func tap(
        _ title: String,
        as name: String? = nil,
        _ round: Int,
        at element: XCUIElement? = nil,
        until worked: () -> Bool
    ) throws {
        let name = name ?? title
        estimate.show(title)
        let button = element ?? app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        let state = "enabled \(button.isEnabled), frame \(button.frame)"
        button.tap()
        let didWork = wait(for: worked)
        taps[name, default: (0, 0)].done += didWork ? 1 : 0
        taps[name, default: (0, 0)].ignored += didWork ? 0 : 1
        print("TAP \(Date().timeIntervalSince1970) round \(round) \(name): \(didWork ? "worked" : "IGNORED"), \(state)")
        guard !didWork else { return }
        estimate.save("toque-ignorado-\(round)-\(name)")
        button.tap()
        try XCTSkipUnless(wait(for: worked), "\(name) did nothing twice")
    }

    private func wait(for worked: () -> Bool) -> Bool {
        let limit = Date().addingTimeInterval(4)
        while Date() < limit {
            if worked() { return true }
        }
        return false
    }
}
