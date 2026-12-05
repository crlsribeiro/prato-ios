/// How much of a food is on the plate, relative to its typical portion.
/// The raw value is what gets stored.
public enum Portion: String, Sendable, Codable, CaseIterable {
    case small
    case normal
    case large

    /// Multiplier over the typical portion. [PREMISSA] 0.5 / 1.0 / 1.5.
    public var factor: Double {
        switch self {
        case .small: 0.5
        case .normal: 1.0
        case .large: 1.5
        }
    }
}
