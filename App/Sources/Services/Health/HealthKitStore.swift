import Core
import Foundation
import HealthKit
import OSLog

/// `HealthStore` on HealthKit. The only place with an `HKHealthStore` (H1).
/// HealthKit objects are created and used here; only Core types cross the boundary.
///
/// `@unchecked Sendable`: the type has no mutable state, and `HKHealthStore` is documented as
/// thread-safe, but it is not marked `Sendable` in every SDK the CI builds with (Xcode 16.4).
final class HealthKitStore: HealthStore, @unchecked Sendable {
    private let store = HKHealthStore()
    private let logger = Logger(subsystem: "app.prato", category: "health")

    private var nutrientTypes: Set<HKSampleType> {
        Set(HealthNutrient.allCases.map(HealthKitSampleFactory.quantityType(for:)))
    }

    func access() async -> HealthAccess {
        let statuses = Dictionary(uniqueKeysWithValues: HealthNutrient.allCases.map { nutrient in
            let status = store.authorizationStatus(for: HealthKitSampleFactory.quantityType(for: nutrient))
            return (nutrient, HealthKitSampleFactory.writeStatus(status))
        })
        return HealthAccess.make(isAvailable: HKHealthStore.isHealthDataAvailable(), statuses: statuses)
    }

    /// Write only (RN4). Never asks for the correlation type: HealthKit authorizes the contained types.
    func requestAccess() async -> HealthAccess {
        guard HKHealthStore.isHealthDataAvailable() else { return .unavailable }
        do {
            try await store.requestAuthorization(toShare: nutrientTypes, read: [])
        } catch {
            logger.error("Apple Health request failed: \(error.localizedDescription, privacy: .public)")
        }
        return await access()
    }

    func save(_ entry: HealthMealEntry, nutrients: Set<HealthNutrient>, version: Int64) async throws(HealthStoreError) {
        guard let correlation = HealthKitSampleFactory.correlation(for: entry, nutrients: nutrients, version: version)
        else { throw .notAuthorized }
        do {
            try await store.save(correlation)
        } catch {
            logger.error("Apple Health save failed: \(error.localizedDescription, privacy: .public)")
            throw HealthKitSampleFactory.storeError(from: error)
        }
    }

    /// Correlations first, then each allowed type, so no sample is left behind (H5).
    func deleteMeals(ids: [UUID]) async throws(HealthStoreError) {
        guard !ids.isEmpty else { return }
        let current = await access()
        switch current {
        case .unavailable: throw .unavailable
        case .notDetermined, .denied: throw .notAuthorized
        case .authorized: break
        }
        // The correlation type cannot be authorized on its own; if HealthKit refuses it,
        // the samples below are still deleted by type (checklist item A1).
        do {
            try await delete(HKCorrelationType(.food), mealIDs: ids)
        } catch {
            logger.error("Apple Health correlation delete failed: \(error.localizedDescription, privacy: .public)")
        }
        for nutrient in HealthNutrient.allCases where current.writableNutrients.contains(nutrient) {
            do {
                try await delete(HealthKitSampleFactory.quantityType(for: nutrient), mealIDs: ids)
            } catch {
                logger.error("Apple Health delete failed: \(error.localizedDescription, privacy: .public)")
                throw HealthKitSampleFactory.storeError(from: error)
            }
        }
    }

    private func delete(_ type: HKObjectType, mealIDs: [UUID]) async throws {
        let predicate = HealthKitSampleFactory.deletionPredicate(mealIDs: mealIDs)
        _ = try await store.deleteObjects(of: type, predicate: predicate)
    }
}
