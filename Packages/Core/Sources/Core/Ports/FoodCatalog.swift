/// The list of foods the user can put on the plate, with their nutrients.
public protocol FoodCatalog: Sendable {
    /// Recorded with each meal so old meals keep the values they were saved with (RN5).
    var version: String { get }
    var foods: [Food] { get }
    /// Foods shown in the first grid of chips, ordered by `quickPickRank`.
    var quickPicks: [Food] { get }
    func food(_ id: FoodID) -> Food?
}
