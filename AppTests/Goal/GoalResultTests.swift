import Core
import Foundation
import Testing
@testable import Prato

/// What the result screen shows in each row of the table of the design, coming from the questionnaire.
@MainActor
@Suite("Goal · Result")
struct GoalResultTests {
    private let rig: QuestionnaireTestRig

    init() throws {
        rig = try QuestionnaireTestRig()
    }

    struct Person: Sendable, CustomTestStringConvertible {
        let testDescription: String
        var objective = ObjectiveChoice.lose
        var age = "30"
        var height = "165"
        var weight = "68"
        var sex = BiologicalSex.female
        var activity = ActivityLevel.light
        var health = HealthAnswer.noneOfThem
    }

    struct Numbers: Sendable {
        let goal: Int
        let resting: Int
        let routine: Int
        var keys: [String] = []
    }

    // MARK: With a goal

    @Test("Com meta: anel, gastos, água e IMC saem do GoalCalculator", .tags(.acceptance), arguments: [
        (Person(testDescription: "Perder, com redução"), Numbers(goal: 1650, resting: 1400, routine: 1930)),
        (Person(testDescription: "Manter", objective: .keep), Numbers(goal: 1950, resting: 1400, routine: 1950)),
        (
            Person(testDescription: "Perder, IMC de 18,5 a menos de 20", weight: "53"),
            Numbers(goal: 1700, resting: 1250, routine: 1700, keys: ["goal.result.noCut"])
        ),
        (
            Person(testDescription: "Perder, 60 anos ou mais", age: "65", height: "160", weight: "70", activity: .none),
            Numbers(goal: 1450, resting: 1210, routine: 1450, keys: ["goal.result.noCut60"])
        )
    ])
    func withGoal(person: Person, numbers: Numbers) throws {
        let result = try #require(finish(person).result)

        #expect(result.calories?.goal == numbers.goal)
        #expect(result.calories?.resting == numbers.resting)
        #expect(result.calories?.routine == numbers.routine)
        #expect(result.explanationKeys == numbers.keys)
        #expect(result.water?.milliliters == 1600)
        #expect(result.water?.glasses == 6)
        #expect(result.bmi?.scale == (person.age == "65" ? .sixtyPlus : .adult))
        #expect(result.hasNumbers)
    }

    // MARK: Without a goal

    @Test("Sem meta por IMC: nenhuma caloria, com IMC e água", .tags(.acceptance), arguments: [
        (
            Person(testDescription: "IMC baixo", age: "25", height: "160", weight: "47"),
            183, "goal.result.lowBMI"
        ),
        (
            Person(testDescription: "IMC igual a 40", age: "40", height: "170", weight: "115,6", sex: .male),
            400, "goal.result.highBMI"
        )
    ])
    func withoutGoalByIndex(person: Person, tenths: Int, key: String) throws {
        let result = try #require(finish(person).result)

        #expect(result.calories == nil)
        #expect(result.bmi?.tenths == tenths)
        #expect(result.water != nil)
        #expect(result.explanationKeys == [key])
    }

    @Test("Sem meta por saúde: nenhum número, e as três respostas mostram a mesma coisa", .tags(.acceptance), arguments: [
        HealthAnswer.pregnancy, .condition, .undisclosed
    ])
    func withoutGoalByHealth(answer: HealthAnswer) throws {
        let result = try #require(finish(Person(testDescription: "Saúde", health: answer)).result)

        #expect(result == GoalCalculator.health)
        #expect(!result.hasNumbers)
        #expect(result.explanationKeys == ["goal.result.health", "goal.result.healthWater"])
    }

    @Test("Menor de 18: nenhum número", .tags(.acceptance))
    func minor() throws {
        let result = try #require(finish(Person(testDescription: "17 anos", age: "17")).result)

        #expect(result == GoalCalculator.minor)
        #expect(!result.hasNumbers)
        #expect(result.explanationKeys == ["goal.result.minor"])
    }

    @Test("What is said without a goal never names a situation", arguments: ["pt-BR", "en"])
    func neutralTexts(language: String) throws {
        for key in GoalCalculator.health.explanationKeys {
            let text = try CatalogText.value(key, language: language).lowercased()
            for word in ["gesta", "amament", "diabet", "transtorno", "condi", "pregn", "breast", "disorder"] {
                #expect(!text.contains(word), "\(key) says \(word)")
            }
        }
    }

    @Test("Without the answers there is no result")
    func incomplete() {
        #expect(rig.makeModel(rig.goal.makeBook()).result == nil)
    }

    // MARK: Failure to save

    @Test("Seguir sem meta: nada fica guardado, e a pergunta volta na próxima abertura", .tags(.acceptance))
    func continueWithoutGoal() {
        rig.goal.disk.failsToWrite = true
        let model = finish(Person(testDescription: "Ana"))
        model.start()
        #expect(model.didFailToSave)
        #expect(!model.keepsSavedGoal)

        model.leaveWithoutSaving()

        #expect(rig.endings == 1)
        #expect(!rig.goal.fileExists)
        #expect(rig.goal.makeBook().needsQuestionnaire)
        model.start()
        #expect(rig.endings == 1)
    }

    @Test("Refazer sem conseguir gravar: sair mantém a meta de antes, e o app não diz que ela sumiu")
    func leaveKeepingTheOldGoal() throws {
        let book = rig.goal.makeBook()
        try book.save(.answered(.ana))
        rig.goal.disk.failsToWrite = true
        let model = finish(Person(testDescription: "Outro peso", weight: "80"), book: book, purpose: .redo)
        model.start()

        #expect(model.keepsSavedGoal)
        model.leaveWithoutSaving()

        #expect(rig.endings == 1)
        #expect(rig.goal.makeBook().savedAnswers == .ana)
    }

    @Test("Each failed try is noticed, and going back clears the warning")
    func failures() {
        rig.goal.disk.failsToWrite = true
        let model = finish(Person(testDescription: "Ana"))
        model.start()
        model.start()
        #expect(model.failedSaves == 2)

        model.path.removeLast()

        #expect(!model.didFailToSave)
    }

    // MARK: How we calculate

    @Test("Como calculamos: fórmula, margem de erro, fontes e o lembrete, sem internet", .tags(.acceptance),
          arguments: ["pt-BR", "en"])
    func how(language: String) throws {
        #expect(HowSheet.sections == ["resting", "routine", "goal", "noGoal", "bmi", "water", "margin"])
        let keys = ["how.title", "how.intro", "how.sources.title"]
            + HowSheet.sections.flatMap { ["how.\($0).title", "how.\($0).body"] }
            + HowSheet.sources.map { "how.source.\($0.0)" }
        for key in keys {
            #expect(try CatalogText.value(key, language: language) != key)
        }
        #expect(HowSheet.sources.count == 6)
        #expect(HowSheet.sources.allSatisfy { URL(string: $0.1)?.scheme == "https" })
    }

    // MARK: Helpers

    /// Answers everything, up to the result.
    private func finish(
        _ person: Person,
        book: GoalBook? = nil,
        purpose: QuestionnaireModel.Purpose = .first
    ) -> QuestionnaireModel {
        let model = rig.makeModel(book ?? rig.goal.makeBook(), purpose: purpose)
        model.choose(person.objective)
        model.continueFromObjective()
        model.acceptConsent()
        model.form.type(person.age, in: .age)
        model.form.type(person.height, in: .height)
        model.form.type(person.weight, in: .weight)
        model.form.choose(person.sex)
        #expect(model.continueFromMeasures() == nil)
        guard !model.form.isMinor else { return model }
        model.choose(person.activity)
        model.continueFromRoutine()
        model.choose(person.health)
        model.continueFromHealth()
        #expect(model.path.last == .result)
        return model
    }
}
