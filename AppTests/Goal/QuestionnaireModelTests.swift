import Core
import Testing
@testable import Prato

/// Every way through the questionnaire, with the real file. Nothing is written before "Começar".
@MainActor
@Suite("Goal · Questionnaire")
struct QuestionnaireModelTests {
    private let rig: QuestionnaireTestRig

    init() throws {
        rig = try QuestionnaireTestRig()
    }

    // MARK: Whole path

    @Test("Up to the result nothing is written; Começar writes everything at once", .tags(.acceptance))
    func answered() {
        let book = rig.goal.makeBook()
        let model = rig.makeModel(book)
        #expect(model.path.isEmpty)

        model.choose(.lose)
        model.continueFromObjective()
        #expect(model.path == [.consent])
        model.acceptConsent()
        #expect(model.path == [.measures])
        rig.fillMeasures(model)
        #expect(model.continueFromMeasures() == nil)
        #expect(model.path == [.measures, .routine])
        model.choose(ActivityLevel.light)
        model.continueFromRoutine()
        #expect(model.path == [.measures, .routine, .health])
        model.choose(HealthAnswer.noneOfThem)
        model.continueFromHealth()
        #expect(model.path.last == .result)
        #expect(model.outcome == .answered(.ana))

        #expect(!rig.goal.fileExists)
        #expect(rig.goal.disk.writes == 0)
        #expect(book.state == .undecided)
        #expect(rig.endings == 0)

        model.start()

        #expect(rig.goal.makeBook().savedAnswers == .ana)
        #expect(rig.endings == 1)
        model.start()
        #expect(rig.endings == 1)
        #expect(rig.goal.disk.writes == 1)
    }

    @Test("Without a choice, Continuar goes nowhere")
    func needsChoice() {
        let model = rig.makeModel(rig.goal.makeBook())
        model.continueFromObjective()
        #expect(model.path.isEmpty)

        rig.goToHealth(model)
        model.continueFromHealth()
        #expect(model.path.last == .health)
        #expect(model.outcome == nil)
        model.start()
        #expect(rig.endings == 0)
        #expect(!rig.goal.fileExists)
    }

    @Test("Medida inválida: não segue adiante", .tags(.acceptance))
    func invalidMeasures() {
        let model = rig.makeModel(rig.goal.makeBook())
        model.choose(.keep)
        model.continueFromObjective()
        model.acceptConsent()
        rig.fillMeasures(model)
        model.form.type("700", in: .weight)

        #expect(model.continueFromMeasures() == .weight)
        #expect(model.path == [.measures])
    }

    // MARK: Ways out

    @Test("Acompanhar o que como: termina ali, sem medidas nem consentimento", .tags(.acceptance))
    func tracking() throws {
        let book = rig.goal.makeBook()
        let model = rig.makeModel(book)
        model.choose(.track)

        model.continueFromObjective()

        #expect(model.path.isEmpty)
        #expect(rig.endings == 1)
        #expect(book.targets(on: rig.goal.clock.now)?.kcal == nil)
        #expect(try rig.savedRecord().status == .tracking)
        #expect(try rig.savedRecord().consentedOn == nil)
    }

    @Test("Pular em qualquer tela: nenhuma resposta salva, e não volta sozinho", .tags(.acceptance), arguments: [
        0, 1, 2, 3
    ])
    func skip(steps: Int) throws {
        let book = rig.goal.makeBook()
        let model = rig.makeModel(book)
        if steps > 0 { rig.goToHealth(model) }
        model.path = Array([.measures, .routine, .health].prefix(steps))

        model.skip()

        #expect(rig.endings == 1)
        #expect(try rig.savedRecord().status == .skipped)
        #expect(!book.holdsAnswers)
        #expect(!rig.goal.makeBook().needsQuestionnaire)
    }

    @Test("Agora não vale como pular", .tags(.acceptance))
    func decline() throws {
        let model = rig.makeModel(rig.goal.makeBook())
        model.choose(.lose)
        model.continueFromObjective()

        model.declineConsent()

        #expect(rig.endings == 1)
        #expect(try rig.savedRecord().status == .skipped)
        #expect(try rig.savedRecord().consentedOn == nil)
    }

    @Test("Pular ou Acompanhar sem conseguir gravar: segue, e a pergunta volta na próxima abertura",
          arguments: [true, false])
    func cannotSaveTheWayOut(skips: Bool) {
        let book = rig.goal.makeBook()
        rig.goal.disk.failsToWrite = true
        let model = rig.makeModel(book)
        model.choose(.track)

        if skips { model.skip() } else { model.continueFromObjective() }

        #expect(rig.endings == 1)
        #expect(!book.needsQuestionnaire)
        #expect(rig.goal.makeBook().needsQuestionnaire)
    }

    @Test("Falha ao guardar em Começar: não termina, avisa e pode tentar de novo", .tags(.acceptance))
    func cannotSave() {
        let model = rig.makeModel(rig.goal.makeBook())
        rig.goToHealth(model)
        model.choose(HealthAnswer.noneOfThem)
        model.continueFromHealth()
        rig.goal.disk.failsToWrite = true

        model.start()
        #expect(model.didFailToSave)
        #expect(rig.endings == 0)
        #expect(!rig.goal.fileExists)

        rig.goal.disk.failsToWrite = false
        model.start()
        #expect(!model.didFailToSave)
        #expect(rig.endings == 1)
        #expect(rig.goal.makeBook().savedAnswers == .ana)
    }

    @Test("Fechar no meio: recomeça vazio", .tags(.acceptance))
    func closed() {
        rig.goToHealth(rig.makeModel(rig.goal.makeBook()))

        let next = rig.makeModel(rig.goal.makeBook())

        #expect(!rig.goal.fileExists)
        #expect(next.objective == nil && next.activity == nil && next.health == nil)
        #expect(next.form == MeasuresForm())
    }

    // MARK: Going back

    @Test("Voltar mantém as respostas, e o consentimento aceito não é pedido de novo")
    func back() {
        let model = rig.makeModel(rig.goal.makeBook())
        rig.goToHealth(model)
        let form = model.form

        model.path = []

        #expect(model.objective == .lose)
        #expect(model.form == form)
        #expect(model.activity == .light)
        model.continueFromObjective()
        #expect(model.path == [.measures])
    }

    // MARK: Under 18

    @Test("Menor de 18: vai direto ao fim, sem medidas nem na memória", .tags(.acceptance))
    func minor() throws {
        let model = rig.makeModel(rig.goal.makeBook())
        model.choose(.lose)
        model.continueFromObjective()
        model.acceptConsent()
        rig.fillMeasures(model, age: "17")

        #expect(model.continueFromMeasures() == nil)

        #expect(model.path == [.measures, .result])
        #expect(model.outcome == .withheld)
        #expect(model.form.height.isEmpty && model.form.weight.isEmpty && model.form.sex == nil)
        model.start()
        #expect(try rig.savedRecord().status == .withheld)
        #expect(try !rig.goal.fileText().contains("heightCm"))
    }

    // MARK: Health

    @Test("Situação de saúde marcada descarta as medidas na hora", .tags(.acceptance), arguments: [
        HealthAnswer.pregnancy, .condition, .undisclosed
    ])
    func health(answer: HealthAnswer) throws {
        let model = rig.makeModel(rig.goal.makeBook())
        rig.goToHealth(model)

        model.choose(answer)

        #expect(model.form == MeasuresForm(), "Before going on")
        #expect(model.outcome == .withheld)
        model.continueFromHealth()
        #expect(model.path.last == .result)
        model.start()
        #expect(try rig.savedRecord().status == .withheld)
        let text = try rig.goal.fileText()
        #expect(!text.contains(answer.rawValue) && !text.contains("heightCm"))
    }

    @Test("Marked by mistake: with none of them, it goes back to ask the measures again")
    func healthMistake() {
        let model = rig.makeModel(rig.goal.makeBook())
        rig.goToHealth(model)
        model.choose(HealthAnswer.condition)

        model.choose(HealthAnswer.noneOfThem)
        #expect(model.outcome == nil)
        model.continueFromHealth()

        #expect(model.path == [.measures])
        rig.fillMeasures(model)
        _ = model.continueFromMeasures()
        model.continueFromRoutine()
        model.continueFromHealth()
        #expect(model.outcome == .answered(.ana))
        #expect(model.path.last == .result)
    }

    // MARK: Measures cleared

    @Test("Voltar para Nenhuma delas: diz que as medidas foram apagadas até a pessoa preencher", arguments: [
        HealthAnswer.pregnancy, .condition, .undisclosed
    ])
    func clearedMeasures(answer: HealthAnswer) {
        let model = rig.makeModel(rig.goal.makeBook())
        rig.goToHealth(model)
        #expect(!model.measuresWereCleared)
        model.choose(answer)
        model.choose(HealthAnswer.noneOfThem)
        model.continueFromHealth()

        #expect(model.path == [.measures])
        #expect(model.measuresWereCleared)
        // "Continuar" with nothing filled does not count as filling.
        #expect(model.continueFromMeasures() == .age)
        #expect(model.measuresWereCleared)

        model.form.type("3", in: .age)
        #expect(!model.measuresWereCleared)
        model.form.type("", in: .age)
        #expect(!model.measuresWereCleared, "It does not come back for who already saw it")
    }

    @Test("Choosing the sex first also counts as filling")
    func clearedMeasuresStartingWithSex() {
        let model = rig.makeModel(rig.goal.makeBook())
        rig.goToHealth(model)
        model.choose(HealthAnswer.condition)
        #expect(model.measuresWereCleared)

        model.form.choose(.female)

        #expect(!model.measuresWereCleared)
    }

    @Test("Without measures cleared by an answer, nothing is said")
    func nothingCleared() {
        let model = rig.makeModel(rig.goal.makeBook())
        #expect(!model.measuresWereCleared)
        rig.goToHealth(model)
        model.choose(HealthAnswer.noneOfThem)
        model.continueFromHealth()

        #expect(!model.measuresWereCleared)
    }

    @Test("O aviso é só da tela: nada sobre ele vai para o arquivo")
    func clearedMeasuresAreNotSaved() throws {
        let model = rig.makeModel(rig.goal.makeBook())
        rig.goToHealth(model)
        model.choose(HealthAnswer.condition)
        model.choose(HealthAnswer.noneOfThem)
        #expect(!rig.goal.fileExists)
        rig.fillMeasures(model)
        model.start()

        let direct = try QuestionnaireTestRig()
        try direct.goal.makeBook().save(.answered(.ana))
        #expect(try rig.goal.makeStore().load() == direct.goal.makeStore().load())
    }
}
