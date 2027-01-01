import Core
import Foundation
import SwiftUI
import Testing
@testable import Prato

/// "Minha conta" (slice 5): the answers and the estimate behind the person in the home.
@MainActor
@Suite("Settings · My Account")
struct AccountScreenTests {
    private let rig: GoalTestRig
    private let book: GoalBook

    init() throws {
        rig = try GoalTestRig()
        book = rig.makeBook()
    }

    private func section(showsAnswers: Bool = true) -> EstimateSection {
        EstimateSection(book: book, estimate: EstimateSettings(), showsAnswers: showsAnswers)
    }

    private var kcal: Int? { book.targets(on: rig.clock.now)?.kcal }

    @Test("Ver meus dados: as respostas guardadas, com a idade de hoje", .tags(.acceptance))
    func answers() throws {
        try book.save(.answered(.ana))
        rig.days(366)

        #expect(section().answers == .ana.with(age: 31))
        #expect(section(showsAnswers: false).answers == nil, "The old Settings stays as it was")
    }

    @Test("Mudar o peso de 68 para 68,1 kg: a meta passa a 1.550 kcal a partir de hoje", .tags(.acceptance))
    func changeWeight() throws {
        try book.save(.answered(.ana))
        #expect(kcal == 1650)
        let yesterday = rig.clock.now
        rig.days(1)
        let estimate = EstimateSettings()
        estimate.answer(book)
        let model = try #require(estimate.questionnaire)
        model.continueFromObjective()
        model.form.type("68,1", in: .weight)
        _ = model.continueFromMeasures()
        model.continueFromRoutine()
        model.choose(HealthAnswer.noneOfThem)
        model.continueFromHealth()
        model.start()

        #expect(section().answers?.body.weightTenths == 681)
        #expect(kcal == 1550)
        #expect(book.targets(on: yesterday)?.kcal == 1650, "The past keeps its goal")
    }

    @Test("Sem meta: nenhuma resposta nem campo vazio", .tags(.acceptance), arguments: [
        nil, QuestionnaireOutcome.skipped, .tracking, .withheld
    ])
    func noAnswers(outcome: QuestionnaireOutcome?) throws {
        if let outcome { try book.save(outcome) }

        #expect(section().answers == nil)
    }

    @Test("Apagar meus dados: as respostas somem da tela", .tags(.acceptance))
    func delete() throws {
        try book.save(.answered(.ana))

        EstimateSettings().delete(book)

        #expect(section().answers == nil)
        #expect(kcal == nil)
    }

    @Test("Sair: só fecha a tela depois de sair de verdade", .tags(.acceptance))
    func signOut() async {
        let account = AccountTestRig()
        let session = account.makeSession()
        await session.signIn()
        var closed = 0

        account.store.failsToDelete = true
        #expect(await session.signOut { closed += 1 } == false)
        #expect(closed == 0)
        #expect(session.state.isSignedIn)

        account.store.failsToDelete = false
        #expect(await session.signOut { closed += 1 })
        #expect(closed == 1)
        #expect(!session.state.isSignedIn)
    }

    @Test("Com a home ligada abre Minha conta; sem ela, os Ajustes de antes")
    func homeFlag() throws {
        let defaults = try #require(UserDefaults(suiteName: "account-screen-\(UUID().uuidString)"))

        #expect(SettingsInfo(catalogVersion: "test", homeCounters: HomeCounters(defaults: defaults)).hasHome)
        #expect(!SettingsInfo(catalogVersion: "test").hasHome)
    }

    @Test("O peso e o IMC no idioma do app", arguments: [("pt-BR", "68", "68,1", "24,9"), ("en", "68", "68.1", "24.9")])
    func numbers(language: String, whole: String, tenth: String, bmi: String) {
        let locale = Locale(identifier: language)

        #expect(GoalFormat.weight(tenths: 680, locale: locale) == whole)
        #expect(GoalFormat.weight(tenths: 681, locale: locale) == tenth)
        #expect(GoalFormat.bmi(BodyMassIndex(body: QuestionnaireAnswers.ana.body), locale: locale) == bmi)
    }

    @Test("Cada resposta aparece com o nome do questionário, e não com a chave", arguments: ["pt-BR", "en"])
    func answerNames(language: String) throws {
        let keys = GoalObjective.allCases.map(\.titleKey) + BiologicalSex.allCases.map(\.titleKey)
            + ActivityLevel.allCases.map(\.titleKey)
        for key in keys {
            #expect(try CatalogText.value(key, language: language) != key, "\(key)")
        }
        #expect(try CatalogText.value(GoalObjective.lose.titleKey, language: "pt-BR") == "Perder peso")
        #expect(try CatalogText.value(BiologicalSex.female.titleKey, language: "pt-BR") == "Feminino")
    }

    @Test("Textos nos dois idiomas", arguments: [
        ("account.screen.title", "Minha conta", "My Account"),
        ("account.objective", "Objetivo", "Goal"),
        ("account.routine", "Rotina", "Routine"),
        ("account.data.title", "Meus dados", "My Data")
    ])
    func texts(key: String, portuguese: String, english: String) throws {
        #expect(try CatalogText.value(key, language: "pt-BR") == portuguese)
        #expect(try CatalogText.value(key, language: "en") == english)
    }
}
