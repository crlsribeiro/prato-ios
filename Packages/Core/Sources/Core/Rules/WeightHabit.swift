/// RN8 (slice 3c): after a streak of photo-only meals, phase B puts the estimate first.
/// Derived from the saved meals, so undone meals never count and the first weighed meal
/// turns it back (S7).
public enum WeightHabit {
    /// Photo-only meals in a row that flip the order of the phase B actions. [PREMISSA] 3.
    public static let streak = 3

    /// - Parameter latest: confidences of the most recent meals, newest first.
    public static func prefersEstimate(latest: [Confidence]) -> Bool {
        let recent = latest.prefix(streak)
        return recent.count == streak && recent.allSatisfy { $0 == .photo }
    }
}
