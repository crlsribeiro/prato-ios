/// The option used by the formula (RN6). `undisclosed` uses the constant halfway between the other two.
public enum BiologicalSex: String, Codable, Sendable, CaseIterable {
    case female
    case male
    case undisclosed
}

/// Weight in tenths of a kilo and height in centimeters: every goal rule is exact in integers.
public struct BodyMeasures: Equatable, Sendable {
    public var age: Int
    public var heightCm: Int
    public var weightTenths: Int
    public var sex: BiologicalSex

    public init(age: Int, heightCm: Int, weightTenths: Int, sex: BiologicalSex) {
        self.age = age
        self.heightCm = heightCm
        self.weightTenths = weightTenths
        self.sex = sex
    }
}
