import Foundation

/// What the person asked to delete.
enum DeletionScope: String {
    /// The account and the answers. The meals stay.
    case account
    case accountAndMeals
}

/// A deletion that started and did not finish, kept between launches in `UserDefaults`.
/// Only what was asked: nothing about the person.
@MainActor
final class DeletionMarker {
    static let entry = "account.deletionInProgress"

    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    var scope: DeletionScope? {
        get { defaults.string(forKey: Self.entry).flatMap(DeletionScope.init) }
        set { defaults.set(newValue?.rawValue, forKey: Self.entry) }
    }
}
