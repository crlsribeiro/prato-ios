import Core
import DesignSystem
import SwiftUI

/// 1. "O que você busca?"
struct ObjectiveStep: View {
    let model: QuestionnaireModel
    let name: String?
    let hasMeals: Bool

    var body: some View {
        QuestionnairePage(step: 1, title: title, message: Text("goal.objective.body")) {
            ChoiceList(ObjectiveChoice.allCases, selected: model.objective, choose: model.choose)
            if hasMeals {
                QuestionnaireFootnote(text: Text("goal.objective.mealsStay")).padding(.top, 16)
            }
        } actions: {
            // Tracking ends here: there is nothing else to ask.
            PrimaryActionButton(
                model.objective == .track ? "goal.start" : "action.continue",
                action: model.continueFromObjective
            )
            .disabled(model.objective == nil)
        }
        .alert(Text("goal.saveFailed"), isPresented: didFailHere) {
            Button("action.tryAgain", action: model.start)
            Button("action.cancel", role: .cancel) {}
        }
    }

    /// The result has its own warning, and this screen stays behind it.
    private var didFailHere: Binding<Bool> {
        Binding { model.didFailToSave && model.path.isEmpty } set: { if !$0 { model.didFailToSave = false } }
    }

    private var title: Text {
        name.map { Text("goal.objective.title.named \($0)") } ?? Text("goal.objective.title")
    }
}

/// 3. "Como é o seu dia?"
struct RoutineStep: View {
    let model: QuestionnaireModel

    var body: some View {
        QuestionnairePage(step: 3, title: Text("goal.routine.title"), message: Text("goal.routine.body")) {
            ChoiceList(ActivityLevel.allCases, selected: model.activity, choose: model.choose)
            QuestionnaireFootnote(text: Text("goal.routine.help")).padding(.top, 16)
        } actions: {
            PrimaryActionButton("action.continue", action: model.continueFromRoutine)
                .disabled(model.activity == nil)
        }
    }
}

/// 4. "Alguma destas é a sua situação?"
struct HealthStep: View {
    let model: QuestionnaireModel

    var body: some View {
        QuestionnairePage(step: 4, title: Text("goal.health.title"), message: Text("goal.health.body")) {
            ChoiceList(HealthAnswer.allCases, selected: model.health, choose: model.choose)
            QuestionnaireFootnote(text: Text("goal.health.footer")).padding(.top, 16)
        } actions: {
            PrimaryActionButton("goal.health.cta", action: model.continueFromHealth)
                .disabled(model.health == nil)
        }
    }
}

/// How one answer looks on its card.
protocol QuestionnaireOption: Hashable {
    var systemImage: String { get }
    var titleKey: String { get }
    var hasMessage: Bool { get }
}

extension QuestionnaireOption {
    var hasMessage: Bool { true }
}

private struct ChoiceList<Option: QuestionnaireOption>: View {
    private let options: [Option]
    private let selected: Option?
    private let choose: (Option) -> Void

    init(_ options: [Option], selected: Option?, choose: @escaping (Option) -> Void) {
        self.options = options
        self.selected = selected
        self.choose = choose
    }

    var body: some View {
        VStack(spacing: 14) {
            ForEach(options, id: \.self) { option in
                ChoiceCard(
                    systemImage: option.systemImage,
                    title: Text(LocalizedStringKey(option.titleKey)),
                    message: option.hasMessage ? Text(LocalizedStringKey(option.titleKey + ".body")) : nil,
                    isSelected: option == selected,
                    action: { choose(option) }
                )
            }
        }
    }
}

extension ObjectiveChoice: QuestionnaireOption {
    var titleKey: String { "goal.objective.\(rawValue)" }

    var systemImage: String {
        switch self {
        case .lose: "chart.line.downtrend.xyaxis"
        case .track: "clock"
        case .keep: "checkmark"
        }
    }
}

extension ActivityLevel: QuestionnaireOption {
    var titleKey: String { "goal.routine.\(rawValue)" }

    var systemImage: String {
        switch self {
        case .none: "chair"
        case .light: "figure.walk"
        case .moderate: "bicycle"
        case .high: "bolt"
        }
    }
}

extension HealthAnswer: QuestionnaireOption {
    var titleKey: String { self == .noneOfThem ? "goal.health.none" : "goal.health.\(rawValue)" }
    var hasMessage: Bool { self == .noneOfThem || self == .condition }

    var systemImage: String {
        switch self {
        case .noneOfThem: "checkmark"
        case .pregnancy: "stroller"
        case .condition: "heart"
        case .undisclosed: "hand.raised"
        }
    }
}
