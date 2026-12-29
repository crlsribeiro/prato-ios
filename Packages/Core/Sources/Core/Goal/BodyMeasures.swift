/// The option used by the formula (RN6). `undisclosed` uses the constant halfway between the other two.
public enum BiologicalSex: String, Codable, Sendable, CaseIterable {
    case female
    case male
    case undisclosed
}

/// Weight in tenths of a kilo and height in centimeters: every goal rule is exact in integers.
public struct BodyMeasures: Equatable, Codable, Sendable {
    /// What the questionnaire accepts (RN5). [PREMISSA]
    public static let ageRange = 1 ... 120
    public static let heightRange = 120 ... 230
    public static let weightRange = 300 ... 3000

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

public extension BodyMeasures {
    /// A damaged file is an error, never a wrong goal.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        func number(_ key: CodingKeys, in range: ClosedRange<Int>) throws -> Int {
            let value = try container.decode(Int.self, forKey: key)
            guard range.contains(value) else {
                throw DecodingError.dataCorruptedError(forKey: key, in: container, debugDescription: "Out of range")
            }
            return value
        }

        try self.init(
            age: number(.age, in: Self.ageRange),
            heightCm: number(.heightCm, in: Self.heightRange),
            weightTenths: number(.weightTenths, in: Self.weightRange),
            sex: container.decode(BiologicalSex.self, forKey: .sex)
        )
    }
}
