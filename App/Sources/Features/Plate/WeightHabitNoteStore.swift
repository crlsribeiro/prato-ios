import Foundation

/// Remembers that "Deixei a estimativa na frente…" was shown for the current inversion (3c, RN8).
/// The habit itself is derived from the saved meals (S7); only this flag lives in `UserDefaults`.
@MainActor
final class WeightHabitNoteStore {
    static let noteShownKey = "plate.habit.noteShown"

    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    var noteShown: Bool {
        get { defaults.bool(forKey: Self.noteShownKey) }
        set { defaults.set(newValue, forKey: Self.noteShownKey) }
    }
}
