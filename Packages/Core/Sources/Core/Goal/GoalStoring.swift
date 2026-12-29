/// Where the answers are kept: a file outside the backup, in the app.
/// Synchronous on purpose: it is a small file, and the first screen depends on it.
@MainActor
public protocol GoalStoring {
    /// `nil` = nothing decided yet. Throws when the file exists but cannot be read
    /// (never treat that as "not decided").
    func load() throws -> GoalRecord?
    func save(_ record: GoalRecord) throws
    /// Throws only when the old answers are still there.
    func erase() throws
}
