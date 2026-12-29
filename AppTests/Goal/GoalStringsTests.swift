import Foundation
import Testing

/// Texts of the questionnaire, the result, the BMI, "How we calculate" and the account with answers.
/// They all arrive before the screens (G10), so a missing one fails here and not on a screen.
@Suite("Goal · Texts")
struct GoalStringsTests {
    private static let keys = [
        "goal.measures.cleared",
        "action.continue", "action.next", "action.done", "action.back", "goal.skip", "goal.a11y.skip",
        "goal.a11y.step %lld %lld", "goal.start", "goal.objective.title", "goal.objective.title.named %@",
        "goal.objective.body", "goal.objective.mealsStay", "goal.objective.lose", "goal.objective.lose.body",
        "goal.objective.track", "goal.objective.track.body", "goal.objective.keep", "goal.objective.keep.body",
        "goal.consent.title", "goal.consent.body", "goal.consent.local", "goal.consent.optional",
        "goal.consent.accept", "goal.consent.decline", "goal.measures.title", "goal.measures.body",
        "goal.measures.privacy", "goal.measures.minor", "goal.age", "goal.age.unit", "goal.height",
        "goal.height.unit", "goal.weight", "goal.weight.unit", "goal.sex", "goal.sex.choose", "goal.sex.female",
        "goal.sex.male", "goal.sex.undisclosed", "goal.sex.help", "goal.error.age", "goal.error.height",
        "goal.error.weight", "goal.error.sex", "goal.routine.title", "goal.routine.body", "goal.routine.help",
        "goal.routine.none", "goal.routine.none.body", "goal.routine.light", "goal.routine.light.body",
        "goal.routine.moderate", "goal.routine.moderate.body", "goal.routine.high", "goal.routine.high.body",
        "goal.health.title", "goal.health.body", "goal.health.none", "goal.health.none.body",
        "goal.health.pregnancy", "goal.health.condition", "goal.health.condition.body", "goal.health.undisclosed",
        "goal.health.footer", "goal.health.cta", "goal.result.title", "goal.result.title.named %@", "goal.about",
        "goal.result.perDay", "goal.result.resting", "goal.result.routine", "goal.result.water",
        "goal.result.water.value %@ %lld", "goal.result.estimate", "goal.result.noCut", "goal.result.noCut60",
        "goal.result.lowBMI", "goal.result.highBMI", "goal.result.health", "goal.result.healthWater",
        "goal.result.minor", "goal.saveFailed", "goal.continueWithout", "bmi.title", "bmi.value %@ %@", "bmi.low",
        "bmi.adequate", "bmi.over", "bmi.obesity", "bmi.scale60", "bmi.range.below %@ %@",
        "bmi.range.fromBelow %@ %@ %@", "bmi.range.through %@ %@ %@", "bmi.range.from %@ %@",
        "bmi.range.above %@ %@", "bmi.a11y %@ %@", "goal.settings.title", "goal.settings.perDay",
        "goal.settings.value %@ %@", "goal.settings.waterOnly %@", "goal.settings.none", "goal.settings.calculate",
        "goal.settings.redo", "goal.delete", "goal.delete.title", "goal.delete.message", "goal.delete.failed.title",
        "goal.delete.failed.body", "how.title", "how.intro", "how.resting.title", "how.resting.body",
        "how.routine.title", "how.routine.body", "how.goal.title", "how.goal.body", "how.noGoal.title",
        "how.noGoal.body", "how.bmi.title", "how.bmi.body", "how.water.title", "how.water.body", "how.margin.title",
        "how.margin.body", "how.sources.title", "account.unfinished.title", "account.unfinished.account",
        "account.unfinished.account.goal", "account.unfinished.accountAndMeals",
        "account.unfinished.accountAndMeals.goal", "account.unfinished.health",
        "account.unfinished.finish", "account.unfinished.keep", "account.delete.message.goal",
        "account.signOut.message.goal", "account.deleted.mealsStay.goal", "account.delete.withMeals.message.goal",
        "account.delete.withMeals.message.healthStays.goal", "account.delete.withMeals.message.onlyPrato.goal",
        "goal.delete.stillHere", "settings.diagnostics.goal.seen", "settings.diagnostics.goal.completed",
        "settings.diagnostics.goal.skipped", "goal.result.a11y.perDay %lld", "how.source.mifflin",
        "how.source.frankenfield", "how.source.wahrlich", "how.source.efsa", "how.source.cdc",
        "how.source.lipschitz"
    ]

    @Test("Every key of the two slices exists in both languages", arguments: ["pt-BR", "en"])
    func everyKeyExists(language: String) throws {
        #expect(Set(Self.keys).count == 151)
        for key in Self.keys {
            #expect(try CatalogText.value(key, language: language) != key, "\(key) is missing in \(language)")
        }
    }

    @Test("Consent, limits and deletion say exactly what the design says", arguments: [
        ("goal.consent.local", "Ficam só neste iPhone.", "They stay only on this iPhone."),
        (
            "goal.consent.optional",
            "Se preferir não, você registra suas refeições do mesmo jeito, sem estimativa.",
            "If you'd rather not, you can still log your meals, without an estimate."
        ),
        (
            "goal.measures.cleared",
            "As medidas desta tela foram apagadas. Para eu calcular, preencha de novo.",
            "The measurements on this screen were cleared. For me to calculate, fill them in again."
        ),
        (
            "goal.result.estimate",
            "É uma estimativa e não substitui um médico ou nutricionista.",
            "This is an estimate and doesn't replace a doctor or dietitian."
        ),
        (
            "goal.result.noCut",
            "Com essas medidas, não sugiro comer menos. A estimativa é para manter seu peso.",
            "With these measurements, I don't suggest eating less. The estimate is for keeping your weight."
        ),
        (
            "goal.result.lowBMI",
            "Pelos dados informados, não vamos sugerir comer menos. Vale conversar com um nutricionista ou médico.",
            "Based on what you entered, we won't suggest eating less. It's worth talking to a dietitian or doctor."
        ),
        (
            "goal.saveFailed",
            "Não consegui guardar suas respostas neste iPhone. Nada foi salvo.",
            "I couldn't save your answers on this iPhone. Nothing was saved."
        ),
        (
            "goal.delete.message",
            "Suas respostas e sua meta saem deste iPhone. Suas refeições continuam aqui.",
            "Your answers and your goal leave this iPhone. Your meals stay here."
        ),
        (
            "goal.delete.stillHere",
            "Não consegui apagar suas respostas. Elas continuam neste iPhone.",
            "I couldn't delete your answers. They're still on this iPhone."
        ),
        (
            "account.signOut.message.goal",
            "Suas refeições, suas respostas e sua meta continuam neste iPhone.",
            "Your meals, answers and goal stay on this iPhone."
        ),
        (
            "account.deleted.mealsStay.goal",
            "Suas refeições continuam neste iPhone. Suas respostas e sua meta foram apagadas.",
            "Your meals stay on this iPhone. Your answers and goal were deleted."
        ),
        ("account.unfinished.title", "A exclusão não terminou.", "The deletion didn't finish."),
        ("account.unfinished.finish", "Terminar de apagar", "Finish Deleting"),
        ("account.unfinished.keep", "Manter o que ficou", "Keep What's Left")
    ])
    func texts(key: String, portuguese: String, english: String) throws {
        #expect(try CatalogText.value(key, language: "pt-BR") == portuguese)
        #expect(try CatalogText.value(key, language: "en") == english)
    }

    @Test("Quando não damos meta: também com gasto estimado abaixo de 800 kcal")
    func noGoalBelowMinimum() throws {
        let key = "how.noGoal.body"
        #expect(try CatalogText.value(key, language: "pt-BR").contains(
            "quando o gasto estimado com a sua rotina é menor que 800 kcal por dia"
        ))
        #expect(try CatalogText.value(key, language: "en").contains(
            "when your estimated use with your routine is less than 800 kcal a day"
        ))
    }

    @Test("With answers, the confirmation adds them and changes nothing else", arguments: [
        "account.delete.withMeals.message",
        "account.delete.withMeals.message.healthStays",
        "account.delete.withMeals.message.onlyPrato"
    ])
    func confirmationWithAnswers(key: String) throws {
        let portuguese = try CatalogText.value(key, language: "pt-BR").replacingOccurrences(
            of: "tira o nome e o identificador", with: "tira o nome, o identificador, suas respostas e sua meta"
        )
        let english = try CatalogText.value(key, language: "en").replacingOccurrences(
            of: "removes your name and identifier", with: "removes your name, identifier, answers and goal"
        )

        #expect(try CatalogText.value("\(key).goal", language: "pt-BR") == portuguese)
        #expect(try CatalogText.value("\(key).goal", language: "en") == english)
        #expect(portuguese.contains("sua meta"))
        #expect(english.contains("answers and goal"))
    }

    @Test("Texts with values put each one in its place")
    func placeholders() throws {
        let step = try CatalogText.value("goal.a11y.step %lld %lld", language: "pt-BR")
        let range = try CatalogText.value("bmi.range.fromBelow %@ %@ %@", language: "pt-BR")
        let water = try CatalogText.value("goal.result.water.value %@ %lld", language: "en")

        #expect(String(format: step, 2, 4) == "Passo 2 de 4")
        #expect(String(format: range, "Adequado", "18,5", "25") == "Adequado: de 18,5 até menos de 25")
        #expect(String(format: water, "1.6", 6) == "1.6 L, 6 glasses")
    }
}
