import Core
import DesignSystem
import SwiftUI

/// What "Minha estimativa" shows. Plain values, tested without UI.
enum EstimateContent: Equatable {
    case goal(kcal: Int, waterMl: Int)
    /// Without a calorie goal because of the BMI.
    case waterOnly(waterMl: Int)
    /// Under 18 or a health answer: never which one.
    case withheld
    /// Skipped, refused, only tracks or was never asked.
    case notAnswered
    /// It may be there, but does not open now.
    case unreadable

    enum Action: Hashable {
        case calculate
        case tryAgain
        case redo
        case how
        case delete
    }

    init(state: GoalBook.State, today: GoalPeriod?) {
        switch state {
        case .undecided: self = .notAnswered
        case .unreadable: self = .unreadable
        case let .decided(record):
            switch record.status {
            case .skipped, .tracking: self = .notAnswered
            case .withheld: self = .withheld
            case .answered:
                if let waterMl = today?.waterMl {
                    self = today?.kcal.map { .goal(kcal: $0, waterMl: waterMl) } ?? .waterOnly(waterMl: waterMl)
                } else {
                    self = .withheld
                }
            }
        }
    }

    var actions: [Action] {
        switch self {
        case .goal, .waterOnly: [.redo, .how, .delete]
        case .withheld: [.redo, .delete]
        case .notAnswered: [.calculate, .how]
        case .unreadable: [.tryAgain, .redo, .delete]
        }
    }
}

/// What is open over Settings because of the section.
@MainActor
@Observable
final class EstimateSettings {
    var questionnaire: QuestionnaireModel?
    var showsHow = false
    var isConfirmingDelete = false
    var didFailToDelete = false

    /// Filled in with what is saved. "Cancelar" keeps it.
    func answer(_ book: GoalBook) {
        questionnaire = QuestionnaireModel(book: book, purpose: .redo) { [weak self] in self?.questionnaire = nil }
    }

    func delete(_ book: GoalBook) {
        do {
            try book.erase()
        } catch {
            didFailToDelete = true
        }
    }
}

extension QuestionnaireModel: Identifiable {}

/// "Minha estimativa", only with the `dailyGoal` flag on. In "Minha conta", also the answers behind it.
struct EstimateSection: View {
    let book: GoalBook
    @Bindable var estimate: EstimateSettings
    var showsAnswers = false

    @Environment(\.locale) private var locale

    private var content: EstimateContent {
        EstimateContent(state: book.state, today: book.targets(on: .now))
    }

    var answers: QuestionnaireAnswers? { showsAnswers ? book.savedAnswers : nil }

    var body: some View {
        let answers = answers
        Section {
            if let answers {
                row("account.objective", Text(LocalizedStringKey(answers.objective.titleKey)))
            }
            summary
            if let answers { bmiRow(BodyMassIndex(body: answers.body)) }
            ForEach(content.actions.filter { $0 != .delete || answers == nil }, id: \.self, content: button)
        } header: {
            Text("goal.settings.title")
        } footer: {
            if answers != nil { Text("goal.result.estimate") }
        }
        if let answers { answersSection(answers) }
    }

    /// With the age of today. Deleting is next to what it deletes.
    private func answersSection(_ answers: QuestionnaireAnswers) -> some View {
        Section {
            row("goal.weight", Text(
                "account.data.weight \(GoalFormat.weight(tenths: answers.body.weightTenths, locale: locale))"
            ))
            row("goal.height", Text("account.data.height \(answers.body.heightCm)"))
            row("goal.age", Text("account.data.age \(answers.body.age)"))
            row("goal.sex", Text(LocalizedStringKey(answers.body.sex.titleKey)))
            row("account.routine", Text(LocalizedStringKey(answers.activity.titleKey)))
            deleteButton
        } header: {
            Text("account.data.title")
        } footer: {
            Text("account.data.footer")
        }
    }

    private func bmiRow(_ bmi: BodyMassIndex) -> some View {
        row("bmi.title", Text("bmi.value \(GoalFormat.bmi(bmi, locale: locale)) \(bmi.category.name)"))
    }

    private func row(_ title: LocalizedStringKey, _ value: Text) -> some View {
        ValueRow(title: Text(title), value: value)
    }

    @ViewBuilder
    private var summary: some View {
        switch content {
        case let .goal(kcal, waterMl):
            perDay(Text("goal.settings.value \(kcal.formatted(.number.locale(locale))) \(liters(waterMl))"))
        case let .waterOnly(waterMl):
            perDay(Text("goal.settings.waterOnly \(liters(waterMl))"))
        case .withheld:
            Text("goal.settings.none")
        case .notAnswered:
            EmptyView()
        case .unreadable:
            Label {
                Text("home.goalError")
            } icon: {
                Image(systemName: "exclamationmark.triangle").foregroundStyle(PratoColor.warning)
            }
        }
    }

    private func perDay(_ value: Text) -> some View {
        ValueRow(title: Text("goal.settings.perDay"), value: value)
    }

    private func liters(_ milliliters: Int) -> String {
        GoalFormat.liters(milliliters, locale: locale)
    }

    @ViewBuilder
    private func button(_ action: EstimateContent.Action) -> some View {
        switch action {
        case .calculate: button("goal.settings.calculate") { estimate.answer(book) }
        case .tryAgain: button("action.tryAgain", action: book.refresh)
        case .redo: button("goal.settings.redo") { estimate.answer(book) }
        case .how: button("how.title") { estimate.showsHow = true }
        case .delete: deleteButton
        }
    }

    private func button(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(title).foregroundStyle(PratoColor.accent) }
    }

    private var deleteButton: some View {
        Button { estimate.isConfirmingDelete = true } label: {
            Text("goal.delete").foregroundStyle(PratoColor.destructive)
        }
        .confirmationDialog(
            Text("goal.delete.title"),
            isPresented: $estimate.isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button("goal.delete", role: .destructive, action: delete)
            Button("action.cancel", role: .cancel) {}
        } message: {
            Text("goal.delete.message")
        }
        .alert(Text("goal.delete.failed.title"), isPresented: $estimate.didFailToDelete) {
            Button("action.tryAgain", action: delete)
            Button("action.cancel", role: .cancel) {}
        } message: {
            Text("goal.delete.failed.body")
        }
    }

    /// After the dialog closes, so that a new failure opens the alert again.
    private func delete() {
        Task { estimate.delete(book) }
    }
}

/// The same names as in the questionnaire.
extension GoalObjective {
    var titleKey: String { "goal.objective.\(rawValue)" }
}

extension BiologicalSex {
    var titleKey: String { "goal.sex.\(rawValue)" }
}

extension View {
    /// The questionnaire and "Como calculamos", over the whole Settings: the rows of the section change under them.
    func estimateScreens(_ estimate: EstimateSettings, name: String?) -> some View {
        @Bindable var estimate = estimate
        return fullScreenCover(item: $estimate.questionnaire) { QuestionnaireScreen(model: $0, name: name) }
            .sheet(isPresented: $estimate.showsHow) { HowSheet() }
    }
}
