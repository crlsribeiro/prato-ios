#if DEBUG
import Core
import Foundation
import SwiftUI

/// Repository with a lunch (weighed) and a dinner (photo) today, for previews.
@MainActor
final class PreviewDayRepository: MealRepository {
    private var meals: [MealRecord]
    var failsToLoad = false

    init(meals: [MealRecord] = PreviewDayRepository.sampleDay) {
        self.meals = meals
    }

    func save(_ meal: MealRecord) throws { meals.append(meal) }

    func delete(id: UUID) throws { meals.removeAll { $0.id == id } }

    func deleteAll() throws { meals = [] }

    func meals(in interval: DateInterval) throws -> [MealRecord] {
        if failsToLoad { throw AppError.storageFailed }
        return meals.filter { $0.takenAt >= interval.start && $0.takenAt < interval.end }
    }

    func latestMeals(limit: Int) throws -> [MealRecord] {
        Array(meals.sorted { $0.takenAt > $1.takenAt }.prefix(limit))
    }

    static let sampleDay: [MealRecord] = [
        sample(hour: 12, confidence: .weighed, kcal: 588),
        sample(hour: 19, confidence: .photo, kcal: 640)
    ]

    private static func sample(hour: Int, confidence: Confidence, kcal: Double) -> MealRecord {
        let date = Calendar.current.date(bySettingHour: hour, minute: 47, second: 0, of: .now) ?? .now
        return MealRecord(
            id: UUID(),
            takenAt: date,
            confidence: confidence,
            weighedGrams: confidence == .weighed ? 482 : nil,
            kcal: kcal,
            kcalLow: kcal * 0.7,
            kcalHigh: kcal * 1.3,
            protein: 38,
            carbs: 72,
            fat: 21,
            items: [],
            catalogVersion: "preview"
        )
    }
}

#Preview("Day with meals") {
    TodayScreen(viewModel: TodayViewModel(repository: PreviewDayRepository()), settings: .preview) {}
}

#Preview("Empty today") {
    TodayScreen(viewModel: TodayViewModel(repository: PreviewDayRepository(meals: [])), settings: .preview) {}
}

#Preview("Temporary storage") {
    TodayScreen(
        viewModel: TodayViewModel(repository: PreviewDayRepository(), storageIsTemporary: true),
        settings: .preview
    ) {}
}

#Preview("Load error") {
    let repository = PreviewDayRepository()
    repository.failsToLoad = true
    return TodayScreen(viewModel: TodayViewModel(repository: repository), settings: .preview) {}
}

extension SettingsInfo {
    static var preview: SettingsInfo {
        SettingsInfo(catalogVersion: "TACO")
    }
}
#endif
