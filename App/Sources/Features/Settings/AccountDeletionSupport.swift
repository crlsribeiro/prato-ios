import Core

/// The answers of the questionnaire, as the deletion of the account sees them.
@MainActor
struct StoredAnswers {
    enum Erasure: Equatable {
        case nothingThere
        case erased
        /// It failed: they are still on this iPhone.
        case stillThere
    }

    /// Unreadable counts as yes: there may be answers in it.
    var areThere: () -> Bool = { false }
    var erase: () -> Erasure = { .nothingThere }
}

extension StoredAnswers {
    /// Without a book (`dailyGoal` flag off), the file left from when the flag was on is removed.
    init(book: GoalBook?, file: GoalFileStore) {
        if let book {
            self.init(book: book)
        } else {
            self.init(file: file)
        }
    }

    private init(book: GoalBook) {
        areThere = { book.holdsAnswers }
        erase = {
            guard book.holdsAnswers else { return .nothingThere }
            return (try? book.erase()) != nil ? .erased : .stillThere
        }
    }

    private init(file: GoalFileStore) {
        let areThere: () -> Bool = {
            do {
                return try file.load()?.holdsAnswers ?? false
            } catch {
                return true
            }
        }
        self.areThere = areThere
        erase = {
            let wereThere = areThere()
            let isGone = (try? file.remove()) != nil
            guard wereThere else { return .nothingThere }
            return isGone ? .erased : .stillThere
        }
    }
}

/// What the deletion of the account needs besides the account and the meals.
@MainActor
struct AccountDeletionSupport {
    var answers: StoredAnswers
    let marker: DeletionMarker
    /// The `dailyGoal` flag. Without it, only who has answers gets the mark: for the others nothing changes.
    let alwaysMarks: Bool

    /// Before the first step. Returns the mark that was there, to put back if nothing is deleted.
    func begin(_ scope: DeletionScope) -> DeletionScope? {
        let previous = marker.scope
        if alwaysMarks || answers.areThere() { marker.scope = scope }
        return previous
    }
}
