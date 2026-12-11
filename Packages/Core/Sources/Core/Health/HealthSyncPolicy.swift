import Foundation

/// When a confirmed meal goes to Apple Health (RN7, RN11). Pure, tested on Linux (H10).
public enum HealthSyncPolicy {
    /// What to do when the undo window closes.
    public enum AfterUndo: Equatable, Sendable {
        /// Write only these nutrients (the authorized subset).
        case write(Set<HealthNutrient>)
        /// Denied or unavailable: the meal is marked `skipped`.
        case skip
        /// Never asked: the meal stays `pending` until the next "Confirmar" asks (RN2).
        case keepPending
    }

    /// Which pending meals to try now and which to give up on.
    public struct RetryPlan: Equatable, Sendable {
        /// Oldest first.
        public var retry: [MealRecord]
        public var abandon: [UUID]

        public init(retry: [MealRecord], abandon: [UUID]) {
            self.retry = retry
            self.abandon = abandon
        }
    }

    /// Pending meals older than this become `skipped` (RN11, 7 days).
    public static let maxPendingAge: TimeInterval = 7 * 24 * 60 * 60

    public static func afterUndoWindow(access: HealthAccess) -> AfterUndo {
        switch access {
        case let .authorized(nutrients): .write(nutrients)
        case .denied, .unavailable: .skip
        case .notDetermined: .keepPending
        }
    }

    /// Age counts from when the meal became pending, not from the photo: an old photo
    /// confirmed today is not abandoned tomorrow. Exactly `maxAge` is abandoned.
    public static func retryPlan(
        pending: [HealthSyncedMeal],
        now: Date,
        maxAge: TimeInterval = maxPendingAge
    ) -> RetryPlan {
        var plan = RetryPlan(retry: [], abandon: [])
        for item in pending {
            if now.timeIntervalSince(item.changedAt) >= maxAge {
                plan.abandon.append(item.meal.id)
            } else {
                plan.retry.append(item.meal)
            }
        }
        return plan
    }
}
