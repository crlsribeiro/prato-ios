import Core

/// "Apagar conta e refeições" in Settings (login, PR 2b): the part of the meals.
extension TodayViewModel {
    /// What the confirmation may promise now.
    var deletionOffer: MealsDeletionOffer {
        // In the temporary store, the meals on disk cannot be reached: saying "deleted" would be false.
        guard !storageIsTemporary else { return .none }
        // If the store cannot be read, the option stays: deleting then fails and says so.
        if let latest = try? repository.latestMeals(limit: 1), latest.isEmpty { return .none }
        guard let health, health.mayHoldMeals else { return .onlyPrato }
        return health.canDeleteEverything ? .pratoAndHealth : .healthMayStay
    }

    /// All or nothing. After it, the undo toast is gone, the list is empty and so is the camera pill.
    func deleteAllMeals() throws {
        guard !storageIsTemporary else { throw AppError.storageFailed }
        if let health {
            try health.deleteAllMeals(in: repository)
        } else {
            try repository.deleteAll()
        }
        saveFlow?.cancel()
        dismissToast()
        mealPendingDeletion = nil
        load()
    }

    /// Then Apple Health, which may take longer or fail.
    func finishDeletingAllMeals() async -> HealthSyncCoordinator.DeleteAllOutcome {
        await health?.finishDeletingAllMeals() ?? .nothingThere
    }
}
