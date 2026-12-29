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

/// "Minha estimativa" in Settings, only with the `dailyGoal` flag on.
struct EstimateSection: View {
    let book: GoalBook
    @Bindable var estimate: EstimateSettings

    @Environment(\.locale) private var locale

    private var content: EstimateContent {
        EstimateContent(state: book.state, today: book.targets(on: .now))
    }

    var body: some View {
        Section {
            summary
            ForEach(content.actions, id: \.self, content: button)
        } header: {
            Text("goal.settings.title")
        }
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

extension View {
    /// The questionnaire and "Como calculamos", over the whole Settings: the rows of the section change under them.
    func estimateScreens(_ estimate: EstimateSettings, name: String?) -> some View {
        @Bindable var estimate = estimate
        return fullScreenCover(item: $estimate.questionnaire) { QuestionnaireScreen(model: $0, name: name) }
            .sheet(isPresented: $estimate.showsHow) { HowSheet() }
    }
}
