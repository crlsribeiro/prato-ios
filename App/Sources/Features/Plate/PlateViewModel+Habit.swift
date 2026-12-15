import Core
import Foundation

/// Slice 3c: after 3 photo-only meals in a row, phase B puts the estimate first (RN8).
extension PlateViewModel {
    enum WeightPrompt: Equatable {
        /// Default: "Informar peso" is the capsule, "Pular peso" the text.
        case weightFirst
        /// Habit: "Ver estimativa" is the capsule, "Informar peso" the text (never hidden).
        case estimateFirst
    }

    struct HabitStart: Equatable {
        let prompt: WeightPrompt
        let showsNote: Bool
    }

    /// Decided once when the plate opens and kept for the whole plate.
    /// The note shows on the first plate of each inversion; a weighed meal resets it, silently.
    static func habitStart(environment: PlateEnvironment) -> HabitStart {
        let weightFirst = HabitStart(prompt: .weightFirst, showsNote: false)
        guard environment.skipWeightEnabled, let store = environment.weightHabit,
              let latest = try? environment.repository.latestMeals(limit: WeightHabit.streak)
        else { return weightFirst }
        guard WeightHabit.prefersEstimate(latest: latest.map(\.confidence)) else {
            store.noteShown = false
            return weightFirst
        }
        let showsNote = !store.noteShown
        store.noteShown = true
        return HabitStart(prompt: .estimateFirst, showsNote: showsNote)
    }

    /// Phase B with the habit: "Ver estimativa" is the capsule and "Informar peso" the text.
    var estimateGoesFirst: Bool {
        canSkipWeight && weightPrompt == .estimateFirst
    }

    /// The note goes away when any phase B button is used.
    func habitNoteSeen() {
        showsHabitNote = false
    }
}
