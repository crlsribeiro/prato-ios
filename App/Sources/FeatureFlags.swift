import Foundation

/// Build-time feature flags (D14): `FF_*` in each `.xcconfig` → Info.plist (via `project.yml`) → here.
/// A missing or unknown value means off, so a misconfigured build never shows unfinished work.
/// Each flag is removed when its slice ships to production.
struct FeatureFlags: Equatable, Sendable {
    /// Slice 1b: the photo suggests the food chips.
    var plateRecognition: Bool
    /// Slice 2: save meals to Apple Health.
    var healthKitSync: Bool
    /// Slice 3: "Skip weight" button.
    var skipWeight: Bool
    /// Slice 4: read the scale display from a photo.
    var scaleScan: Bool
    /// Login: optional account with Sign in with Apple, only on this iPhone.
    var login: Bool
    /// Home: the app opens on the day instead of the camera.
    var home: Bool
    /// Daily goal: questionnaire, result and BMI. Independent from `home`.
    var dailyGoal: Bool
    /// Só a foto: the photo alone gives the calories. When on, it replaces `plateRecognition`, `skipWeight`
    /// and `scaleScan`.
    var photoAnalysis = false

    /// Info.plist entries that hold the flags.
    enum InfoEntry: String, CaseIterable {
        case plateRecognition = "FFPlateRecognition"
        case healthKitSync = "FFHealthKitSync"
        case skipWeight = "FFSkipWeight"
        case scaleScan = "FFScaleScan"
        case login = "FFLogin"
        case home = "FFHome"
        case dailyGoal = "FFDailyGoal"
        case photoAnalysis = "FFPhotoAnalysis"
    }

    static var current: FeatureFlags {
        from(infoDictionary: Bundle.main.infoDictionary)
    }

    static func from(infoDictionary: [String: Any]?) -> FeatureFlags {
        func isOn(_ entry: InfoEntry) -> Bool {
            switch infoDictionary?[entry.rawValue] {
            case let text as String: text.uppercased() == "YES"
            case let flag as Bool: flag
            default: false
            }
        }
        return FeatureFlags(
            plateRecognition: isOn(.plateRecognition),
            healthKitSync: isOn(.healthKitSync),
            skipWeight: isOn(.skipWeight),
            scaleScan: isOn(.scaleScan),
            login: isOn(.login),
            home: isOn(.home),
            dailyGoal: isOn(.dailyGoal),
            photoAnalysis: isOn(.photoAnalysis)
        )
    }
}
