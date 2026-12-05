/// A food the user picked for the plate, with its relative portion.
public struct PlateItem: Hashable, Sendable, Codable {
    public var foodID: FoodID
    public var portion: Portion

    public init(foodID: FoodID, portion: Portion = .normal) {
        self.foodID = foodID
        self.portion = portion
    }
}
