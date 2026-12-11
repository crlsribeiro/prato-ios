import Foundation

/// Color of a toast symbol, always a palette token. Icons only, never text.
public enum ToastTint: Sendable, CaseIterable {
    case accent
    case healthHeart
    case warning
    case textSecondary

    public var hex: UInt32 {
        switch self {
        case .accent: PratoPalette.accent
        case .healthHeart: PratoPalette.healthHeart
        case .warning: PratoPalette.warning
        case .textSecondary: PratoPalette.textSecondary
        }
    }
}

/// Motion of a toast symbol.
public enum ToastSymbolEffect: Sendable, Equatable {
    case none
    /// "Gravando": the heart outline pulses.
    case pulse
    /// "No Apple Saúde": the filled heart bounces once.
    case bounce

    /// Reduce Motion: no pulse, no bounce (design, "Reduce Motion").
    public func applied(reduceMotion: Bool) -> ToastSymbolEffect {
        reduceMotion ? .none : self
    }
}

/// Left side of the save toast. The app picks it for each phase (slice 2a, design "Fases do toast").
/// Hidden from VoiceOver: the toast text already says everything.
public enum ToastLeading: Sendable, Equatable {
    /// Full ring that does not count yet: the Apple Health sheet is on top (RN7).
    case waiting(duration: TimeInterval = 5)
    /// Ring emptying with the seconds left inside.
    case countdown(UndoCountdown)
    /// An SF Symbol such as `heart.fill` or `arrow.clockwise.heart`.
    case symbol(name: String, tint: ToastTint, effect: ToastSymbolEffect)

    public var showsRing: Bool {
        switch self {
        case .waiting, .countdown: true
        case .symbol: false
        }
    }

    /// From 1 (full) to 0; `nil` for a symbol.
    public func ringProgress(at now: Date) -> Double? {
        switch self {
        case .waiting: 1
        case let .countdown(countdown): countdown.progress(at: now)
        case .symbol: nil
        }
    }

    /// Number inside the ring; `nil` for a symbol.
    public func secondsShown(at now: Date) -> Int? {
        switch self {
        case let .waiting(duration): Int(duration.rounded(.up))
        case let .countdown(countdown): countdown.secondsLeft(at: now)
        case .symbol: nil
        }
    }
}
