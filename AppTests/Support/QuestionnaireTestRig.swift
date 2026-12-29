import Core
import Testing
@testable import Prato

/// The questionnaire over the real file, with the answers of the first example of the PRD.
@MainActor
final class QuestionnaireTestRig {
    let goal: GoalTestRig
    /// How many times it asked to close.
    private(set) var endings = 0

    init() throws {
        goal = try GoalTestRig()
    }

    func makeModel(_ book: GoalBook, purpose: QuestionnaireModel.Purpose = .first) -> QuestionnaireModel {
        QuestionnaireModel(book: book, purpose: purpose, decimalSeparator: ",") { self.endings += 1 }
    }

    func fillMeasures(_ model: QuestionnaireModel, age: String = "30") {
        model.form.type(age, in: .age)
        model.form.type("1,65", in: .height)
        model.form.type("68", in: .weight)
        model.form.choose(.female)
    }

    /// Up to the health question.
    func goToHealth(_ model: QuestionnaireModel) {
        model.choose(.lose)
        model.continueFromObjective()
        model.acceptConsent()
        fillMeasures(model)
        _ = model.continueFromMeasures()
        model.choose(ActivityLevel.light)
        model.continueFromRoutine()
    }

    func savedRecord() throws -> GoalRecord {
        try #require(try goal.makeStore().load())
    }
}
