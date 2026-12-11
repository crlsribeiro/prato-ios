import Foundation
import Testing
@testable import Core

private let allNutrients = Set(HealthNutrient.allCases)

@Suite("HealthSyncPolicy (RN7, RN11)")
struct HealthSyncPolicyTests {
    private let now = Date(timeIntervalSince1970: 1_797_090_420)
    private let day: TimeInterval = 24 * 60 * 60

    @Test("End of the undo window: what to do for each access", arguments: [
        (HealthAccess.authorized(allNutrients), HealthSyncPolicy.AfterUndo.write(allNutrients)),
        (.authorized([.energy, .fat]), .write([.energy, .fat])),
        (.denied, .skip),
        (.unavailable, .skip),
        (.notDetermined, .keepPending)
    ])
    func afterUndoWindow(access: HealthAccess, expected: HealthSyncPolicy.AfterUndo) {
        #expect(HealthSyncPolicy.afterUndoWindow(access: access) == expected)
    }

    @Test("Pending meals younger than 7 days are tried again, older ones are abandoned (RN11)")
    func retryPlanSplitsByAge() {
        let fresh = pending(ageInDays: 1)
        let almost = pending(age: 7 * day - 3_600)
        let exactly = pending(age: 7 * day)
        let old = pending(ageInDays: 8)

        let plan = HealthSyncPolicy.retryPlan(pending: [old, exactly, almost, fresh], now: now)

        #expect(plan.retry.map(\.id) == [almost.meal.id, fresh.meal.id])
        #expect(plan.abandon == [old.meal.id, exactly.meal.id])
    }

    @Test("The default limit is 7 days and can be changed")
    func customMaxAge() {
        let meal = pending(ageInDays: 2)

        #expect(HealthSyncPolicy.maxPendingAge == 7 * day)
        #expect(HealthSyncPolicy.retryPlan(pending: [meal], now: now, maxAge: day).abandon == [meal.meal.id])
    }

    @Test("Nothing pending gives an empty plan")
    func emptyPlan() {
        let plan = HealthSyncPolicy.retryPlan(pending: [], now: now)

        #expect(plan.retry.isEmpty)
        #expect(plan.abandon.isEmpty)
    }

    @Test("A change in the future (clock moved back) is tried again, not abandoned")
    func futureChange() {
        let meal = pending(age: -day)

        #expect(HealthSyncPolicy.retryPlan(pending: [meal], now: now).retry.map(\.id) == [meal.meal.id])
    }

    private func pending(ageInDays days: Double) -> HealthSyncedMeal {
        pending(age: days * day)
    }

    private func pending(age: TimeInterval) -> HealthSyncedMeal {
        let meal = MealRecord(
            id: UUID(),
            takenAt: now.addingTimeInterval(-age),
            confidence: .weighed,
            weighedGrams: 482,
            kcal: 640,
            kcalLow: 544,
            kcalHigh: 736,
            protein: 38,
            carbs: 72,
            fat: 21,
            items: [],
            catalogVersion: "v1"
        )
        return HealthSyncedMeal(meal: meal, changedAt: now.addingTimeInterval(-age))
    }
}
