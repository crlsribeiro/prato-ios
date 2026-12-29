/// Visual rules of a measure cell.
struct MeasureCellAppearance: Equatable {
    static let borderWidth = 2.0
    static let minimumHeight = 97.0

    let borderHex: UInt32?

    /// An invalid value keeps its border while it is being fixed.
    init(isFocused: Bool, isInvalid: Bool) {
        if isInvalid {
            borderHex = PratoPalette.warning
        } else {
            borderHex = isFocused ? PratoPalette.accent : nil
        }
    }
}
