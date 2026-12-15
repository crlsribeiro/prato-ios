#if DEBUG
import Core
import Foundation
import SwiftUI

/// Plate view models in each state of the design table, with the bundled TACO catalog.
@MainActor
enum PlatePreviewFactory {
    enum Stage {
        case choosing
        case needsWeight
        case weighed
        case calculationError
        /// "Skip weight" tapped (flag on): the photo-only range.
        case photoOnly
        case photoOnlyError
        /// 3b: "Add weight" after the range (482 g).
        case photoThenWeighed
    }

    static func make(_ stage: Stage, skipWeightEnabled: Bool = false) -> PlateViewModel {
        let catalog = (try? BundledFoodCatalog.load()) ?? BundledFoodCatalog(source: "", version: "", foods: [])
        let breaks = stage == .calculationError || stage == .photoOnlyError
        let usable: any FoodCatalog = breaks ? WithoutChicken(base: catalog) : catalog
        let isPhoto = [.photoOnly, .photoOnlyError, .photoThenWeighed].contains(stage)
        let viewModel = PlateViewModel(
            photo: PlatePhoto(thumbnailJPEG: nil, takenAt: .now),
            environment: PlateEnvironment(
                catalog: usable,
                repository: PreviewMealRepository(),
                speech: SilentSpeechService(),
                audioContext: StaticAudioContext(),
                speakSetting: { true },
                skipWeightEnabled: skipWeightEnabled || isPhoto
            )
        )
        guard stage != .choosing else { return viewModel }
        viewModel.toggle("rice")
        viewModel.toggle("beans-carioca")
        viewModel.toggle("chicken-grilled")
        if isPhoto {
            viewModel.skipWeight()
            if stage == .photoThenWeighed { viewModel.submitWeight("482") }
        } else if stage != .needsWeight {
            viewModel.submitWeight("482")
        }
        return viewModel
    }

    /// Catalog that "forgets" a food, to show the calculation error.
    private struct WithoutChicken: FoodCatalog {
        let base: BundledFoodCatalog
        var version: String { base.version }
        var foods: [Food] { base.foods }
        var quickPicks: [Food] { base.quickPicks }

        func food(_ id: FoodID) -> Food? {
            id == "chicken-grilled" ? nil : base.food(id)
        }
    }
}

@MainActor
final class PreviewMealRepository: MealRepository {
    func save(_ meal: MealRecord) throws {}
    func delete(id: UUID) throws {}
    func meals(in interval: DateInterval) throws -> [MealRecord] { [] }
    func latestMeals(limit: Int) throws -> [MealRecord] { [] }
}

#Preview("A: choose foods") {
    PlateScreen(viewModel: PlatePreviewFactory.make(.choosing), onCancel: {}, onSaved: { _ in })
}

#Preview("B: needs weight") {
    PlateScreen(viewModel: PlatePreviewFactory.make(.needsWeight), onCancel: {}, onSaved: { _ in })
}

#Preview("B: skip weight (flag on)") {
    PlateScreen(
        viewModel: PlatePreviewFactory.make(.needsWeight, skipWeightEnabled: true),
        onCancel: {},
        onSaved: { _ in }
    )
}

#Preview("B: skip weight · AX3") {
    PlateScreen(
        viewModel: PlatePreviewFactory.make(.needsWeight, skipWeightEnabled: true),
        onCancel: {},
        onSaved: { _ in }
    )
    .dynamicTypeSize(.accessibility3)
}

#Preview("C: with real weight") {
    PlateScreen(viewModel: PlatePreviewFactory.make(.weighed), onCancel: {}, onSaved: { _ in })
}

#Preview("C: photo-only range") {
    PlateScreen(viewModel: PlatePreviewFactory.make(.photoOnly), onCancel: {}, onSaved: { _ in })
}

#Preview("C: photo-only · AX3") {
    PlateScreen(viewModel: PlatePreviewFactory.make(.photoOnly), onCancel: {}, onSaved: { _ in })
        .dynamicTypeSize(.accessibility3)
}

#Preview("C: after Add weight (3b)") {
    PlateScreen(viewModel: PlatePreviewFactory.make(.photoThenWeighed), onCancel: {}, onSaved: { _ in })
}

#Preview("C: photo-only · calculation error") {
    PlateScreen(viewModel: PlatePreviewFactory.make(.photoOnlyError), onCancel: {}, onSaved: { _ in })
}

#Preview("Calculation error") {
    PlateScreen(viewModel: PlatePreviewFactory.make(.calculationError), onCancel: {}, onSaved: { _ in })
}

#Preview("C: accessibility XXXL") {
    PlateScreen(viewModel: PlatePreviewFactory.make(.weighed), onCancel: {}, onSaved: { _ in })
        .dynamicTypeSize(.accessibility3)
}

#Preview("Weight: kilos") {
    Color.black.sheet(isPresented: .constant(true)) {
        WeightSheet(initialGrams: nil) { _ in }
    }
}
#endif
