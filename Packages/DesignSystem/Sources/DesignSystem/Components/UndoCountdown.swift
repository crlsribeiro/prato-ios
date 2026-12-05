import Foundation

/// Time left to undo a save (RN17). The caller passes the current time, so it is testable.
public struct UndoCountdown: Equatable, Sendable {
    public let startedAt: Date
    public let duration: TimeInterval

    public init(startedAt: Date, duration: TimeInterval = 5) {
        self.startedAt = startedAt
        self.duration = duration
    }

    /// From 1 (just started) to 0 (expired).
    public func progress(at now: Date) -> Double {
        guard duration > 0 else { return 0 }
        return remaining(at: now) / duration
    }

    /// Whole seconds left, rounded up: shows 1 until the very end.
    public func secondsLeft(at now: Date) -> Int {
        Int(remaining(at: now).rounded(.up))
    }

    public func isExpired(at now: Date) -> Bool {
        remaining(at: now) <= 0
    }

    private func remaining(at now: Date) -> TimeInterval {
        let elapsed = now.timeIntervalSince(startedAt)
        return min(max(duration - elapsed, 0), duration)
    }
}
