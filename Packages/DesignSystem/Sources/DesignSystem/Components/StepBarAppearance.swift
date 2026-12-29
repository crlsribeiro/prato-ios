/// How much of each bar is lit: the steps done, the current one and the ones ahead.
struct StepBarAppearance: Equatable {
    static let height = 5.0
    static let spacing = 8.0

    /// From 0 to 1, for each bar.
    let litAmounts: [Double]

    /// - Parameters:
    ///   - step: starts at 1.
    ///   - currentFill: how much of the current bar is lit.
    init(step: Int, count: Int, currentFill: Double = 1) {
        litAmounts = (1 ... max(count, 1)).prefix(max(count, 0)).map { bar in
            if bar == step { return min(max(currentFill, 0), 1) }
            return bar < step ? 1 : 0
        }
    }
}
