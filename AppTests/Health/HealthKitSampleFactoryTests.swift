import Core
import Foundation
import HealthKit
import Testing
@testable import Prato

/// Building HealthKit objects needs no entitlement and no permission, so this runs in CI (2a-03).
@Suite("HealthKitSampleFactory")
struct HealthKitSampleFactoryTests {
    private let mealID = UUID(uuidString: "6F1C2E1A-0000-4000-8000-000000000003") ?? UUID()
    /// 12:47 in São Paulo on 2026-12-12.
    private let takenAt = Date(timeIntervalSince1970: 1_797_090_420)
    private let version: Int64 = 1_797_090_425_000

    private var entry: HealthMealEntry {
        HealthMealEntry(
            id: mealID,
            date: takenAt,
            foodName: "Arroz, feijão carioca, frango grelhado",
            values: [.energy: 640, .protein: 38, .carbs: 72, .fat: 21]
        )
    }

    @Test("A food correlation with the four values at the photo time (RN8)", .tags(.acceptance))
    func fullCorrelation() throws {
        let correlation = try #require(
            HealthKitSampleFactory.correlation(for: entry, nutrients: Set(HealthNutrient.allCases), version: version)
        )

        #expect(correlation.correlationType == HKCorrelationType(.food))
        #expect(correlation.startDate == takenAt)
        #expect(correlation.endDate == takenAt)
        #expect(correlation.objects.count == 4)
        #expect(value(of: .dietaryEnergyConsumed, in: correlation, unit: .kilocalorie()) == 640)
        #expect(value(of: .dietaryProtein, in: correlation, unit: .gram()) == 38)
        #expect(value(of: .dietaryCarbohydrates, in: correlation, unit: .gram()) == 72)
        #expect(value(of: .dietaryFatTotal, in: correlation, unit: .gram()) == 21)
        for sample in correlation.objects {
            #expect(sample.startDate == takenAt)
            #expect(sample.endDate == takenAt)
        }
    }

    @Test("Partial access writes only the allowed types (H3)")
    func partialCorrelation() throws {
        let correlation = try #require(
            HealthKitSampleFactory.correlation(for: entry, nutrients: [.energy, .carbs], version: version)
        )

        let types = Set(correlation.objects.map(\.sampleType))
        #expect(types == [HKQuantityType(.dietaryEnergyConsumed), HKQuantityType(.dietaryCarbohydrates)])
    }

    @Test("No allowed type means nothing to write")
    func emptyNutrients() {
        #expect(HealthKitSampleFactory.correlation(for: entry, nutrients: [], version: version) == nil)
    }

    @Test("The correlation and every sample carry id, sync id, version and food name (RN8, RN10)")
    func metadataOnEveryObject() throws {
        let correlation = try #require(
            HealthKitSampleFactory.correlation(for: entry, nutrients: Set(HealthNutrient.allCases), version: version)
        )

        let objects: [HKObject] = [correlation] + Array(correlation.objects)
        for object in objects {
            let metadata = object.metadata ?? [:]
            #expect(metadata[HKMetadataKeyExternalUUID] as? String == mealID.uuidString)
            #expect((metadata[HKMetadataKeySyncVersion] as? NSNumber)?.int64Value == version)
            #expect(metadata[HKMetadataKeyFoodType] as? String == "Arroz, feijão carioca, frango grelhado")
            #expect(metadata[HKMetadataKeySyncIdentifier] is String)
        }
    }

    @Test(
        "Refeição só foto: confiança photo e a faixa em todos os objetos, como texto e número (RN9, S6)",
        .tags(.acceptance)
    )
    func photoMetadataOnEveryObject() throws {
        var photoEntry = entry
        photoEntry.values = [.energy: 641.3, .protein: 38, .carbs: 72, .fat: 21]
        photoEntry.confidence = .photo
        photoEntry.kcalRange = 448.91...833.69

        let nutrients = Set(HealthNutrient.allCases)
        let correlation = try #require(
            HealthKitSampleFactory.correlation(for: photoEntry, nutrients: nutrients, version: version)
        )

        let objects: [HKObject] = [correlation] + Array(correlation.objects)
        #expect(objects.count == 5)
        #expect(value(of: .dietaryEnergyConsumed, in: correlation, unit: .kilocalorie()) == 641.3)
        for object in objects {
            let metadata = object.metadata ?? [:]
            #expect(metadata[HealthKitSampleFactory.MetadataKey.confidence] as? NSString == "photo")
            #expect((metadata[HealthKitSampleFactory.MetadataKey.kcalLow] as? NSNumber)?.doubleValue == 448.91)
            #expect((metadata[HealthKitSampleFactory.MetadataKey.kcalHigh] as? NSNumber)?.doubleValue == 833.69)
        }
    }

    @Test("Refeição pesada: confiança weighed, sem as chaves da faixa (S6)")
    func weighedMetadataHasNoRange() throws {
        let correlation = try #require(
            HealthKitSampleFactory.correlation(for: entry, nutrients: Set(HealthNutrient.allCases), version: version)
        )

        let objects: [HKObject] = [correlation] + Array(correlation.objects)
        for object in objects {
            let metadata = object.metadata ?? [:]
            #expect(metadata[HealthKitSampleFactory.MetadataKey.confidence] as? NSString == "weighed")
            #expect(metadata[HealthKitSampleFactory.MetadataKey.kcalLow] == nil)
            #expect(metadata[HealthKitSampleFactory.MetadataKey.kcalHigh] == nil)
        }
    }

    @Test("Only the official keys start with HK (HealthKit reserves the prefix)")
    func ownKeysAreNotReserved() throws {
        var photoEntry = entry
        photoEntry.confidence = .photo
        photoEntry.kcalRange = 448...832
        let official: Set<String> = [
            HKMetadataKeyExternalUUID, HKMetadataKeySyncIdentifier, HKMetadataKeySyncVersion, HKMetadataKeyFoodType
        ]

        let correlation = try #require(
            HealthKitSampleFactory.correlation(for: photoEntry, nutrients: [.energy], version: version)
        )

        let keys = Set(correlation.metadata?.keys.map { $0 } ?? [])
        #expect(keys.subtracting(official) == [
            HealthKitSampleFactory.MetadataKey.confidence,
            HealthKitSampleFactory.MetadataKey.kcalLow,
            HealthKitSampleFactory.MetadataKey.kcalHigh
        ])
        #expect(keys.subtracting(official).allSatisfy { !$0.hasPrefix("HK") })
    }

    @Test("Each object has its own stable sync id, so a new try replaces it (H4)")
    func distinctSyncIdentifiers() throws {
        let correlation = try #require(
            HealthKitSampleFactory.correlation(for: entry, nutrients: Set(HealthNutrient.allCases), version: version)
        )

        let objects: [HKObject] = [correlation] + Array(correlation.objects)
        let ids = objects.compactMap { $0.metadata?[HKMetadataKeySyncIdentifier] as? String }
        #expect(Set(ids).count == 5)
        #expect(ids.contains("prato.meal.\(mealID.uuidString)"))
        #expect(ids.contains("prato.meal.\(mealID.uuidString).energy"))

        let all = Set(HealthNutrient.allCases)
        let retry = try #require(HealthKitSampleFactory.correlation(for: entry, nutrients: all, version: version + 1))
        let retryObjects: [HKObject] = [retry] + Array(retry.objects)
        let retryIDs = retryObjects.compactMap { $0.metadata?[HKMetadataKeySyncIdentifier] as? String }
        #expect(Set(retryIDs) == Set(ids))
    }

    @Test("An empty food name is left out of the metadata")
    func emptyFoodName() throws {
        var unnamed = entry
        unnamed.foodName = ""

        let correlation = try #require(
            HealthKitSampleFactory.correlation(for: unnamed, nutrients: [.energy], version: version)
        )

        #expect(correlation.metadata?[HKMetadataKeyFoodType] == nil)
    }

    @Test("Deleting filters by the meal id in the external UUID (H5)")
    func deletionPredicate() {
        let another = UUID()
        let predicate = HealthKitSampleFactory.deletionPredicate(mealIDs: [mealID, another])

        #expect(predicate.predicateFormat.contains(HKMetadataKeyExternalUUID))
        #expect(predicate.predicateFormat.contains(mealID.uuidString))
        #expect(predicate.predicateFormat.contains(another.uuidString))
    }

    @Test("Each nutrient maps to its HealthKit type and unit", arguments: [
        (HealthNutrient.energy, HKQuantityTypeIdentifier.dietaryEnergyConsumed),
        (.protein, .dietaryProtein),
        (.carbs, .dietaryCarbohydrates),
        (.fat, .dietaryFatTotal)
    ])
    func quantityTypes(nutrient: HealthNutrient, identifier: HKQuantityTypeIdentifier) {
        #expect(HealthKitSampleFactory.quantityType(for: nutrient) == HKQuantityType(identifier))
        #expect(HealthKitSampleFactory.unit(for: nutrient) == (nutrient == .energy ? .kilocalorie() : .gram()))
    }

    @Test("HealthKit errors become store errors", arguments: [
        (HKError.Code.errorAuthorizationDenied, HealthStoreError.notAuthorized),
        (.errorAuthorizationNotDetermined, .notAuthorized),
        (.errorHealthDataUnavailable, .unavailable),
        (.errorHealthDataRestricted, .unavailable),
        (.errorDatabaseInaccessible, .failed),
        (.errorInvalidArgument, .failed)
    ])
    func errorMapping(code: HKError.Code, expected: HealthStoreError) {
        #expect(HealthKitSampleFactory.storeError(from: HKError(code)) == expected)
    }

    @Test("Any other error is a temporary failure")
    func unknownError() {
        #expect(HealthKitSampleFactory.storeError(from: CocoaError(.fileNoSuchFile)) == .failed)
    }

    @Test("Write status maps to the Core status")
    func writeStatus() {
        #expect(HealthKitSampleFactory.writeStatus(.notDetermined) == .notDetermined)
        #expect(HealthKitSampleFactory.writeStatus(.sharingDenied) == .denied)
        #expect(HealthKitSampleFactory.writeStatus(.sharingAuthorized) == .authorized)
    }

    private func value(
        of identifier: HKQuantityTypeIdentifier,
        in correlation: HKCorrelation,
        unit: HKUnit
    ) -> Double? {
        let samples = correlation.objects(for: HKQuantityType(identifier)).compactMap { $0 as? HKQuantitySample }
        return samples.first?.quantity.doubleValue(for: unit)
    }
}
