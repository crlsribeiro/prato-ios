/// Which bars are lit: the steps done and the current one.
struct StepBarAppearance: Equatable {
    static let height = 5.0
    static let spacing = 8.0

    let litBars: [Bool]

    /// - Parameter step: starts at 1.
    init(step: Int, count: Int) {
        litBars = (0 ..< max(count, 0)).map { $0 < step }
    }
}
