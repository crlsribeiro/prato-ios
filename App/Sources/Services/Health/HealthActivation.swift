import SwiftUI

/// When the "app became active" routine runs (2a-10, race 1 of the architecture).
enum HealthActivation {
    /// Only a real return from the background. The Apple Health sheet moves the scene
    /// `.active → .inactive → .active`, and that must not write a meal still in its undo window.
    /// The launch is handled separately (once, from `RootView.task`).
    static func shouldRun(from old: ScenePhase, to new: ScenePhase) -> Bool {
        old == .background && new == .active
    }
}
