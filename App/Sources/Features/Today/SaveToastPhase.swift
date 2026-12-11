import Core
import DesignSystem
import Foundation

/// Phases of the save toast in time order (slice 2a, design "Fases do toast").
/// Without the Apple Health flag only `counting(_, .none)` is used, exactly like slice 1a.
enum SaveToastPhase: Equatable {
    /// First save only: the system sheet is on top and the countdown has not started (RN7).
    case waitingForPermission(duration: TimeInterval)
    /// Undo window open.
    case counting(UndoCountdown, detail: HealthToastPolicy.Detail)
    /// Denied, first meal of the session: after the window, "Ajustes" stays for 3 s.
    case healthOffSettings
    /// Writing to Apple Health (up to 1 s).
    case writing
    /// Written, first 3 times only (RN9).
    case inHealth
    /// First failure of the session (RN11).
    case writeFailed
    /// Deleted in Prato, kept in Apple Health: no permission to delete (RN14).
    case deletedHealthKept

    /// The meal can still be undone.
    var allowsUndo: Bool {
        switch self {
        case .waitingForPermission, .counting: true
        default: false
        }
    }
}

/// What the toast shows for a phase: texts from the String Catalog, the leading ring or symbol and the actions.
struct SaveToastContent: Equatable {
    let titleKey: String
    let detailKey: String?
    let leading: ToastLeading
    let showsUndo: Bool
    let showsSettings: Bool

    init(phase: SaveToastPhase) {
        switch phase {
        case let .waitingForPermission(duration):
            self.init("today.saved", "today.health.asking", .waiting(duration: duration), undo: true)
        case let .counting(countdown, detail):
            self.init(counting: countdown, detail: detail)
        case .healthOffSettings:
            self.init(
                "today.savedLocalOnly", "today.healthOff",
                .symbol(name: "heart.slash", tint: .textSecondary, effect: .none), settings: true
            )
        case .writing:
            self.init("today.saved", nil, .symbol(name: "heart", tint: .textSecondary, effect: .pulse))
        case .inHealth:
            self.init("today.health.saved", nil, .symbol(name: "heart.fill", tint: .healthHeart, effect: .bounce))
        case .writeFailed:
            self.init(
                "today.savedLocalOnly", "today.healthWriteFailed",
                .symbol(name: "arrow.clockwise.heart", tint: .warning, effect: .none)
            )
        case .deletedHealthKept:
            self.init(
                "today.deleted.healthKept.title", "today.deleted.healthKept.body",
                .symbol(name: "heart.slash", tint: .textSecondary, effect: .none)
            )
        }
    }

    private init(counting countdown: UndoCountdown, detail: HealthToastPolicy.Detail) {
        switch detail {
        case .none:
            self.init("today.saved", nil, .countdown(countdown), undo: true)
        case .healthOff:
            self.init("today.savedLocalOnly", "today.healthOff", .countdown(countdown), undo: true, settings: true)
        case .localOnly:
            self.init("today.savedLocalOnly", nil, .countdown(countdown), undo: true)
        }
    }

    private init(
        _ titleKey: String,
        _ detailKey: String?,
        _ leading: ToastLeading,
        undo: Bool = false,
        settings: Bool = false
    ) {
        self.titleKey = titleKey
        self.detailKey = detailKey
        self.leading = leading
        showsUndo = undo
        showsSettings = settings
    }
}
