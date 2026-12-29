#if DEBUG
import Core
import SwiftUI

/// Keeps nothing: previews never touch the real file.
@MainActor
private struct PreviewGoalStore: GoalStoring {
    struct Failure: Error {}
    var failsToSave = false

    func load() throws -> GoalRecord? { nil }
    func save(_ record: GoalRecord) throws { if failsToSave { throw Failure() } }
    func erase() throws {}
}

/// The questionnaire open on one screen, with the answers up to there.
struct QuestionnairePreview: View {
    @State private var model: QuestionnaireModel

    init(_ path: [QuestionnaireModel.Step] = [], age: String = "30", cleared: Bool = false) {
        let model = QuestionnaireModel(book: GoalBook(store: PreviewGoalStore())) {}
        if !path.isEmpty {
            model.choose(.lose)
            model.form.type(age, in: .age)
            model.form.leave(.age)
            model.form.type("165", in: .height)
            model.form.type("68", in: .weight)
            model.form.choose(.undisclosed)
        }
        if cleared {
            model.choose(HealthAnswer.condition)
            model.choose(HealthAnswer.noneOfThem)
        }
        model.path = path
        _model = State(initialValue: model)
    }

    var body: some View {
        QuestionnaireScreen(model: model, name: "Ana", hasMeals: true)
            .environment(\.locale, Locale(identifier: "pt_BR"))
    }
}

#Preview("Objective") { QuestionnairePreview() }
#Preview("Consent") { QuestionnairePreview([.consent]) }
#Preview("Measures") { QuestionnairePreview([.measures]) }
#Preview("Measures, under 18") { QuestionnairePreview([.measures], age: "17") }
#Preview("Measures, cleared") { QuestionnairePreview([.measures], cleared: true) }
#Preview("Routine") { QuestionnairePreview([.routine]) }
#Preview("Health") { QuestionnairePreview([.health]) }
#Preview("Measures, SE") { QuestionnairePreview([.measures]).frame(width: 375, height: 667) }
#Preview("Health, SE") { QuestionnairePreview([.health]).frame(width: 375, height: 667) }
#Preview("Objective, AX5") { QuestionnairePreview().dynamicTypeSize(.accessibility5) }
#Preview("Consent, AX5") { QuestionnairePreview([.consent]).dynamicTypeSize(.accessibility5) }
#Preview("Measures, AX5") { QuestionnairePreview([.measures]).dynamicTypeSize(.accessibility5) }
#Preview("Health, AX5") { QuestionnairePreview([.health]).dynamicTypeSize(.accessibility5) }

/// The result of someone, opened directly.
struct ResultPreview: View {
    @State private var model: QuestionnaireModel

    init(
        _ objective: ObjectiveChoice = .lose, age: String = "30", weight: String = "68",
        health: HealthAnswer = .noneOfThem, failsToSave: Bool = false
    ) {
        let model = QuestionnaireModel(book: GoalBook(store: PreviewGoalStore(failsToSave: failsToSave))) {}
        model.choose(objective)
        model.form.type(age, in: .age)
        model.form.leave(.age)
        model.form.type("165", in: .height)
        model.form.type(weight, in: .weight)
        model.form.choose(.female)
        model.choose(ActivityLevel.light)
        model.choose(health)
        model.path = [.result]
        if failsToSave { model.start() }
        _model = State(initialValue: model)
    }

    var body: some View {
        QuestionnaireScreen(model: model, name: "Ana")
            .environment(\.locale, Locale(identifier: "pt_BR"))
    }
}

#Preview("Result, lose") { ResultPreview() }
#Preview("Result, keep") { ResultPreview(.keep) }
#Preview("Result, 60 or older") { ResultPreview(age: "65") }
#Preview("Result, low BMI") { ResultPreview(weight: "47") }
#Preview("Result, health") { ResultPreview(health: .undisclosed) }
#Preview("Result, under 18") { ResultPreview(age: "17") }
#Preview("Result, not saved") { ResultPreview(failsToSave: true) }
#Preview("Result, SE") { ResultPreview().frame(width: 375, height: 667) }
#Preview("Result, AX5") { ResultPreview().dynamicTypeSize(.accessibility5) }
#endif
