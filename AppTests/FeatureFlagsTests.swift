import Testing
@testable import Prato

@Suite("Feature flags")
struct FeatureFlagsTests {
    @Test("Given no Info.plist values, then every flag is off")
    func missingIsOff() {
        #expect(FeatureFlags.from(infoDictionary: nil) == .allOff)
        #expect(FeatureFlags.from(infoDictionary: [:]) == .allOff)
    }

    @Test(
        "Only YES (any case) or a true boolean turns a flag on",
        arguments: [
            ("YES", true), ("yes", true), ("NO", false), ("", false),
            ("$(FF_PLATE_RECOGNITION)", false), ("1", false), ("true", false)
        ]
    )
    func readsText(raw: String, expected: Bool) {
        let flags = FeatureFlags.from(infoDictionary: ["FFPlateRecognition": raw])

        #expect(flags.plateRecognition == expected)
    }

    @Test("A boolean value is read as is")
    func readsBoolean() {
        let flags = FeatureFlags.from(infoDictionary: ["FFSkipWeight": true, "FFScaleScan": false])

        #expect(flags.skipWeight)
        #expect(flags.scaleScan == false)
    }

    @Test("Each flag reads its own Info.plist entry")
    func eachFlagHasItsEntry() {
        let flags = FeatureFlags.from(infoDictionary: [
            "FFPlateRecognition": "YES",
            "FFHealthKitSync": "NO",
            "FFSkipWeight": "YES",
            "FFScaleScan": "NO",
            "FFLogin": "YES",
            "FFHome": "NO",
            "FFDailyGoal": "YES",
            "FFPhotoAnalysis": "NO"
        ])

        #expect(flags == FeatureFlags(
            plateRecognition: true, healthKitSync: false, skipWeight: true, scaleScan: false, login: true,
            home: false, dailyGoal: true, photoAnalysis: false
        ))
    }

    @Test("Home and daily goal do not depend on each other")
    func homeAndGoalAreIndependent() {
        #expect(FeatureFlags.from(infoDictionary: ["FFHome": "YES"]).home)
        #expect(!FeatureFlags.from(infoDictionary: ["FFHome": "YES"]).dailyGoal)
        #expect(FeatureFlags.from(infoDictionary: ["FFDailyGoal": "YES"]).dailyGoal)
        #expect(!FeatureFlags.from(infoDictionary: ["FFDailyGoal": "YES"]).home)
    }

    @Test("The Dev build turns every flag on")
    func devBuildHasEveryFlagOn() {
        #expect(FeatureFlags.current == FeatureFlags(
            plateRecognition: true, healthKitSync: true, skipWeight: true, scaleScan: true, login: true,
            home: true, dailyGoal: true, photoAnalysis: true
        ))
    }
}

private extension FeatureFlags {
    static let allOff = FeatureFlags(
        plateRecognition: false, healthKitSync: false, skipWeight: false, scaleScan: false, login: false,
        home: false, dailyGoal: false, photoAnalysis: false
    )
}
