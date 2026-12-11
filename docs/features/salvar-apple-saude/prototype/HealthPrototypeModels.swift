// Prototype only: fake states for the Apple Health slice (see 02-design.md). No HealthKit here.
import DesignSystem
import SwiftUI

/// What the iPhone answered about writing to Apple Health.
enum ProtoHealthAccess: String, CaseIterable, Identifiable {
    case notDetermined, authorized, partial, denied, unavailable
    var id: String { rawValue }
}

/// Phases of the save toast, in time order.
enum ProtoToastPhase: Equatable {
    /// First save only: the meal is in the list, the system sheet is on top, the countdown has not started.
    case waitingForPermission
    /// Undo window open.
    case counting(UndoCountdown)
    /// Undo window closed, writing to Apple Health.
    case writing
    /// Written (first 3 times only): heart + "No Apple Saúde".
    case inHealth
    /// First failure of the session.
    case writeFailed
    /// Deleted in Prato, but Apple Health kept it (no permission).
    case deletedHealthKept
}

enum ProtoHealthColor {
    /// Proposed token `healthHeart` (0xFF375F). Icons only, never text.
    static let heart = Color(hex: 0xFF375F)
}

struct ProtoBackfillMeal: Identifiable {
    let id = UUID()
    let tint: Color
}

enum ProtoHealthData {
    static let weekMeals: [ProtoBackfillMeal] = [
        .init(tint: .orange), .init(tint: .brown), .init(tint: .green),
        .init(tint: .yellow), .init(tint: .red), .init(tint: .mint), .init(tint: .teal)
    ]

    static let counters: [(String, Int)] = [
        ("Permissão concedida", 1),
        ("Permissão negada", 0),
        ("Gravações ok", 12),
        ("Gravações com falha", 1),
        ("Apagadas no Apple Saúde", 2),
        ("Completadas ao religar", 5),
        ("Pendentes agora", 0)
    ]
}
