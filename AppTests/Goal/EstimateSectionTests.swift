import Core
import Foundation
import Testing
@testable import Prato

/// "Minha estimativa" in Settings: each state of the section, answering again and deleting.
@MainActor
@Suite("Goal · Settings")
struct EstimateSectionTests {
    private let rig: GoalTestRig
    private let book: GoalBook

    init() throws {
        rig = try GoalTestRig()
        book = rig.makeBook()
    }

    private func content(_ book: GoalBook) -> EstimateContent {
        EstimateContent(state: book.state, today: book.targets(on: rig.clock.now))
    }

    // MARK: States

    @Test("Com meta: calorias e água, com refazer, como calculamos e apagar", .tags(.acceptance))
    func goal() throws {
        try book.save(.answered(.ana))

        #expect(content(book) == .goal(kcal: 1650, waterMl: 1600))
        #expect(content(book).actions == [.redo, .how, .delete])
    }

    @Test("Sem meta por IMC: só a água, com as mesmas ações")
    func waterOnly() throws {
        try book.save(.answered(.ana.with(weightTenths: 470)))

        #expect(content(book) == .waterOnly(waterMl: 1600))
        #expect(content(book).actions == [.redo, .how, .delete])
    }

    @Test("Sem meta por idade ou saúde: nenhum número, também depois de ter tido meta")
    func withheld() throws {
        try book.save(.answered(.ana))
        rig.days(3)
        try book.save(.withheld)

        #expect(content(book) == .withheld)
        #expect(content(book).actions == [.redo, .delete])
    }

    @Test("Pulou, só acompanha ou nada decidido: calcular e como calculamos", arguments: [
        nil, QuestionnaireOutcome.skipped, .tracking
    ])
    func notAnswered(outcome: QuestionnaireOutcome?) throws {
        if let outcome { try book.save(outcome) }

        #expect(content(book) == .notAnswered)
        #expect(content(book).actions == [.calculate, .how])
    }

    @Test("Arquivo ilegível: tentar de novo, refazer e apagar, sem afirmar que não há meta")
    func unreadable() throws {
        try rig.putInFile("damaged")
        let book = rig.makeBook()

        #expect(content(book) == .unreadable)
        #expect(content(book).actions == [.tryAgain, .redo, .delete])
        #expect(try rig.fileText() == "damaged", "Showing the section never writes over it")
    }

    // MARK: Answering

    @Test("Calcular por Ajustes: a seção muda só depois de Começar", .tags(.acceptance))
    func calculate() throws {
        let estimate = EstimateSettings()
        estimate.answer(book)
        let model = try #require(estimate.questionnaire)
        fill(model, age: "30")
        #expect(model.path.last == .result)
        #expect(content(book) == .notAnswered)
        #expect(!rig.fileExists)

        model.start()

        #expect(estimate.questionnaire == nil)
        #expect(content(book) == .goal(kcal: 1650, waterMl: 1600))
        #expect(content(rig.makeBook()) == content(book), "The same after opening the app again")
    }

    @Test("Refazer abre preenchido; cancelar mantém o que havia", .tags(.acceptance))
    func redoAndCancel() throws {
        try book.save(.answered(.ana))
        let estimate = EstimateSettings()
        estimate.answer(book)
        let model = try #require(estimate.questionnaire)
        #expect(model.form.age == "30")
        #expect(model.health == nil)

        model.skip()

        #expect(estimate.questionnaire == nil)
        #expect(content(book) == .goal(kcal: 1650, waterMl: 1600))
    }

    @Test("Cancelar sem nunca ter respondido não conta como pular")
    func cancelTheFirstTime() throws {
        let estimate = EstimateSettings()
        estimate.answer(book)

        try #require(estimate.questionnaire).skip()

        #expect(!rig.fileExists)
        #expect(rig.makeBook().needsQuestionnaire)
    }

    @Test("Arquivo ilegível: refazer grava por cima; cancelar não toca nele")
    func redoUnreadable() throws {
        try rig.putInFile("damaged")
        let book = rig.makeBook()
        let estimate = EstimateSettings()
        estimate.answer(book)
        try #require(estimate.questionnaire).skip()
        #expect(try rig.fileText() == "damaged")

        estimate.answer(book)
        let model = try #require(estimate.questionnaire)
        fill(model, age: "30")
        model.start()

        #expect(content(rig.makeBook()) == .goal(kcal: 1650, waterMl: 1600))
    }

    // MARK: Deleting

    @Test("Apagar meus dados: volta a oferecer o cálculo, e o questionário não volta sozinho", .tags(.acceptance))
    func delete() throws {
        try book.save(.answered(.ana))
        let estimate = EstimateSettings()

        estimate.delete(book)

        #expect(!estimate.didFailToDelete)
        #expect(content(book) == .notAnswered)
        #expect(try !rig.fileText().contains("heightCm"))
        #expect(!rig.makeBook().needsQuestionnaire)
    }

    @Test("Falha ao apagar: avisa, a seção continua como estava, e tentar de novo funciona", .tags(.acceptance))
    func cannotDelete() throws {
        try book.save(.answered(.ana))
        rig.disk.failsToWrite = true
        rig.disk.failsToRemove = true
        let estimate = EstimateSettings()

        estimate.delete(book)
        #expect(estimate.didFailToDelete)
        #expect(content(book) == .goal(kcal: 1650, waterMl: 1600))

        rig.disk.failsToWrite = false
        estimate.didFailToDelete = false
        estimate.delete(book)
        #expect(!estimate.didFailToDelete)
        #expect(content(book) == .notAnswered)
    }

    @Test("Apagar um arquivo ilegível também funciona")
    func deleteUnreadable() throws {
        try rig.putInFile("damaged")
        let book = rig.makeBook()

        EstimateSettings().delete(book)

        #expect(content(book) == .notAnswered)
        #expect(content(rig.makeBook()) == .notAnswered)
    }

    // MARK: Texts

    @Test("The texts of the unreadable file", arguments: [
        ("pt-BR", "Não consegui abrir sua meta."), ("en", "I couldn't open your goal.")
    ])
    func unreadableText(language: String, text: String) throws {
        #expect(try CatalogText.value("home.goalError", language: language) == text)
    }

    private func fill(_ model: QuestionnaireModel, age: String) {
        model.choose(.lose)
        model.continueFromObjective()
        model.acceptConsent()
        model.form.type(age, in: .age)
        model.form.type("165", in: .height)
        model.form.type("68", in: .weight)
        model.form.choose(.female)
        _ = model.continueFromMeasures()
        model.choose(ActivityLevel.light)
        model.continueFromRoutine()
        model.choose(HealthAnswer.noneOfThem)
        model.continueFromHealth()
    }
}
