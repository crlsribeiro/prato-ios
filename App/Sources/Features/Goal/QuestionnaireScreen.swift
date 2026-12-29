import Core
import DesignSystem
import SwiftUI

/// The questionnaire, from the objective to the health question. What comes after the last answer is
/// `result`, which calls `start()` in "Começar".
struct QuestionnaireScreen<ResultContent: View>: View {
    @Bindable var model: QuestionnaireModel
    /// The name as it was when it opened: the title does not change under the eyes.
    @State private var name: String?
    /// For who already used the app before the questionnaire existed.
    let hasMeals: Bool
    private let result: ResultContent

    init(
        model: QuestionnaireModel,
        name: String? = nil,
        hasMeals: Bool = false,
        @ViewBuilder result: () -> ResultContent
    ) {
        self.model = model
        _name = State(initialValue: name)
        self.hasMeals = hasMeals
        self.result = result()
    }

    var body: some View {
        NavigationStack(path: $model.path) {
            ObjectiveStep(model: model, name: name, hasMeals: hasMeals)
                .toolbar { skipButton }
                .navigationDestination(for: QuestionnaireModel.Step.self) { step in
                    screen(for: step)
                        // Only the arrow, without the title of the previous screen.
                        .toolbarRole(.editor)
                }
        }
        .tint(PratoColor.accent)
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private func screen(for step: QuestionnaireModel.Step) -> some View {
        switch step {
        // "Agora não" already is the way out: two buttons with the same effect would confuse.
        case .consent: ConsentStep(model: model)
        case .measures: MeasuresStep(model: model).toolbar { skipButton }
        case .routine: RoutineStep(model: model).toolbar { skipButton }
        case .health: HealthStep(model: model).toolbar { skipButton }
        case .result: result
        }
    }

    private var skipButton: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            switch model.purpose {
            case .first:
                Button("goal.skip", action: model.skip)
                    .accessibilityLabel(Text("goal.a11y.skip"))
            case .redo:
                Button("action.cancel", action: model.skip)
            }
        }
    }
}
