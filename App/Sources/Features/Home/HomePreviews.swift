#if DEBUG
import Core
import SwiftUI

@MainActor
private struct HomePreview: View {
    var kcal: [Double] = []
    var goal: Int? = 1650
    var yesterday = false
    var fails = false

    var body: some View {
        HomeScreen(viewModel: viewModel, settings: settings, name: "Ana", links: HomeLinks(
            foodNames: { _ in ["Arroz", "Feijão", "Frango grelhado"] }, onOpenCamera: stay
        ))
        .environment(\.locale, Locale(identifier: "pt-BR"))
    }

    private func stay() {
        // There is no camera in a preview.
    }

    private var viewModel: TodayViewModel {
        let day = Calendar.current.startOfDay(for: .now).addingTimeInterval(yesterday ? -86_400 : 0)
        let repository = PreviewDayRepository(meals: kcal.enumerated().map { index, value in
            MealRecord(
                id: UUID(), takenAt: day.addingTimeInterval(Double(index) * 60), confidence: .weighed,
                weighedGrams: 300, kcal: value, kcalLow: value, kcalHigh: value, protein: 20, carbs: 40, fat: 10,
                items: [], catalogVersion: "preview"
            )
        })
        repository.failsToLoad = fails
        let viewModel = TodayViewModel(repository: repository)
        if yesterday { viewModel.showPreviousDay() } else { viewModel.load() }
        return viewModel
    }

    private var settings: SettingsInfo {
        guard goal != nil else { return .preview }
        let book = GoalBook(store: PreviewGoalStore(), now: { .now.addingTimeInterval(-3 * 86_400) })
        try? book.save(.answered(QuestionnaireAnswers(
            objective: .lose,
            body: BodyMeasures(age: 30, heightCm: 165, weightTenths: 680, sex: .female),
            activity: .light
        )))
        return SettingsInfo(catalogVersion: "TACO", goal: book)
    }
}

/// Keeps nothing.
private struct PreviewGoalStore: GoalStoring {
    func load() throws -> GoalRecord? { nil }
    func save(_ record: GoalRecord) throws {
        // Only the book keeps it.
    }
    func erase() throws {
        // Nothing to erase.
    }
}

#Preview("Empty day") { HomePreview() }
#Preview("During the day") { HomePreview(kcal: [320, 610, 140]) }
#Preview("Near") { HomePreview(kcal: [1650]) }
#Preview("Above") { HomePreview(kcal: [900, 1200]) }
#Preview("Without a goal") { HomePreview(kcal: [320, 610, 140], goal: nil) }
#Preview("Empty, without a goal") { HomePreview(goal: nil) }
#Preview("Yesterday") { HomePreview(kcal: [320, 610], yesterday: true) }
#Preview("Empty yesterday") { HomePreview(yesterday: true) }
#Preview("Load error") { HomePreview(fails: true) }
#Preview("During the day, AX5") {
    HomePreview(kcal: [320, 610, 140]).dynamicTypeSize(.accessibility5)
}
#endif
