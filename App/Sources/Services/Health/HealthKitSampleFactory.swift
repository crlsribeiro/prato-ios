import Core
import Foundation
import HealthKit

/// Builds HealthKit objects for a meal without touching the store (2a-03).
/// Pure on purpose: it needs no entitlement or permission, so CI tests it.
enum HealthKitSampleFactory {
    /// Prefix of every sync id the app writes: `prato.meal.<uuid>` and `prato.meal.<uuid>.<nutrient>`.
    static let syncIdentifierPrefix = "prato.meal."

    /// App metadata keys (S6). Never `HK*`: HealthKit reserves that prefix.
    enum MetadataKey {
        /// `"photo"` or `"weighed"` on every meal written from slice 3 on.
        static let confidence = "PratoConfidence"
        /// Photo-only meals: range ends in kcal, not rounded.
        static let kcalLow = "PratoKcalLow"
        static let kcalHigh = "PratoKcalHigh"
    }

    static func quantityType(for nutrient: HealthNutrient) -> HKQuantityType {
        switch nutrient {
        case .energy: HKQuantityType(.dietaryEnergyConsumed)
        case .protein: HKQuantityType(.dietaryProtein)
        case .carbs: HKQuantityType(.dietaryCarbohydrates)
        case .fat: HKQuantityType(.dietaryFatTotal)
        }
    }

    static func unit(for nutrient: HealthNutrient) -> HKUnit {
        nutrient == .energy ? .kilocalorie() : .gram()
    }

    /// A food correlation with one sample per allowed nutrient, all at the photo time (RN8).
    /// The same metadata goes on the correlation and on each sample (H2), so apps that ignore
    /// correlations still see the name and the id. `nil` when no nutrient is allowed.
    static func correlation(
        for entry: HealthMealEntry,
        nutrients: Set<HealthNutrient>,
        version: Int64
    ) -> HKCorrelation? {
        let samples: [HKSample] = HealthNutrient.allCases
            .filter { nutrients.contains($0) }
            .compactMap { nutrient in
                guard let value = entry.values[nutrient] else { return nil }
                return HKQuantitySample(
                    type: quantityType(for: nutrient),
                    quantity: HKQuantity(unit: unit(for: nutrient), doubleValue: max(value, 0)),
                    start: entry.date,
                    end: entry.date,
                    metadata: metadata(for: entry, syncIdentifier: syncIdentifier(mealID: entry.id, nutrient: nutrient),
                                       version: version)
                )
            }
        guard !samples.isEmpty else { return nil }
        return HKCorrelation(
            type: HKCorrelationType(.food),
            start: entry.date,
            end: entry.date,
            objects: Set(samples),
            metadata: metadata(for: entry, syncIdentifier: syncIdentifier(mealID: entry.id, nutrient: nil),
                               version: version)
        )
    }

    /// Matches the correlations and the samples of these meals, with write access only (H5).
    /// Never an open filter: only what Prato wrote with the id of one of its meals.
    static func deletionPredicate(mealIDs: [UUID]) -> NSPredicate {
        HKQuery.predicateForObjects(
            withMetadataKey: HKMetadataKeyExternalUUID,
            allowedValues: mealIDs.map(\.uuidString)
        )
    }

    static func syncIdentifier(mealID: UUID, nutrient: HealthNutrient?) -> String {
        let base = syncIdentifierPrefix + mealID.uuidString
        guard let nutrient else { return base }
        return base + "." + nutrient.rawValue
    }

    static func writeStatus(_ status: HKAuthorizationStatus) -> HealthWriteStatus {
        switch status {
        case .sharingAuthorized: .authorized
        case .sharingDenied: .denied
        case .notDetermined: .notDetermined
        @unknown default: .notDetermined
        }
    }

    /// Translates HealthKit errors for the rules (no HealthKit types leave the adapter).
    static func storeError(from error: any Error) -> HealthStoreError {
        guard let healthError = error as? HKError else { return .failed }
        switch healthError.code {
        case .errorAuthorizationDenied, .errorAuthorizationNotDetermined:
            return .notAuthorized
        case .errorHealthDataUnavailable, .errorHealthDataRestricted:
            return .unavailable
        default:
            return .failed
        }
    }

    private static func metadata(for entry: HealthMealEntry, syncIdentifier: String, version: Int64) -> [String: Any] {
        var metadata: [String: Any] = [
            HKMetadataKeyExternalUUID: entry.id.uuidString,
            HKMetadataKeySyncIdentifier: syncIdentifier,
            HKMetadataKeySyncVersion: NSNumber(value: version)
        ]
        if !entry.foodName.isEmpty {
            metadata[HKMetadataKeyFoodType] = entry.foodName
        }
        metadata[MetadataKey.confidence] = entry.confidence.rawValue as NSString
        if entry.confidence == .photo, let range = entry.kcalRange {
            metadata[MetadataKey.kcalLow] = NSNumber(value: range.lowerBound)
            metadata[MetadataKey.kcalHigh] = NSNumber(value: range.upperBound)
        }
        return metadata
    }
}
