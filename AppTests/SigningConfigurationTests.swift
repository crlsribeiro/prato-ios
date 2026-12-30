import Foundation
import Testing

/// Which entitlements each build uses (login, L11). Reads the source files of the repository, because the
/// CI build is not signed. The login entitlement needs a capability in the App ID: with it in the wrong
/// build, the app stops signing.
@Suite("Signing configuration")
struct SigningConfigurationTests {
    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
    private static let baseFile = "App/Prato.entitlements"
    private static let signInFile = "App/PratoSignIn.entitlements"
    private static let signInEntry = "com.apple.developer.applesignin"

    /// The values of an `.xcconfig` over `Base.xcconfig`. The personal `Local.xcconfig` is left out.
    private static func settings(of environment: String) throws -> [String: String] {
        var values: [String: String] = [:]
        for file in ["Base", environment] {
            let text = try String(contentsOf: root.appendingPathComponent("Config/\(file).xcconfig"), encoding: .utf8)
            for line in text.split(separator: "\n") where !line.hasPrefix("//") && !line.hasPrefix("#") {
                guard let separator = line.range(of: " = ") else { continue }
                values[String(line[..<separator.lowerBound])] = String(line[separator.upperBound...])
            }
        }
        return values
    }

    private static func entitlements(at path: String) throws -> [String: Any] {
        let data = try Data(contentsOf: root.appendingPathComponent(path))
        let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
        return try #require(plist as? [String: Any])
    }

    @Test("On an iPhone every environment signs with Apple Health only, as before", arguments: ["Dev", "QA", "Prod"])
    func deviceEntitlements(environment: String) throws {
        #expect(try Self.settings(of: environment)["APP_ENTITLEMENTS"] == Self.baseFile)
    }

    @Test("Only the Dev simulator build uses the login entitlement by default")
    func simulatorEntitlements() throws {
        let simulator = "APP_ENTITLEMENTS[sdk=iphonesimulator*]"

        #expect(try Self.settings(of: "Dev")[simulator] == Self.signInFile)
        #expect(try Self.settings(of: "QA")[simulator] == nil)
        #expect(try Self.settings(of: "Prod")[simulator] == nil)
    }

    @Test("The login flag is on only in Dev", arguments: [("Dev", "YES"), ("QA", "NO"), ("Prod", "NO")])
    func loginFlag(environment: String, expected: String) throws {
        #expect(try Self.settings(of: environment)["FF_LOGIN"] == expected)
    }

    @Test("The home and daily goal flags are on only in Dev", arguments: [("Dev", "YES"), ("QA", "NO"), ("Prod", "NO")])
    func homeAndGoalFlags(environment: String, expected: String) throws {
        let settings = try Self.settings(of: environment)

        #expect(settings["FF_HOME"] == expected)
        #expect(settings["FF_DAILY_GOAL"] == expected)
    }

    @Test("The photo analysis flag is on only in Dev", arguments: [("Dev", "YES"), ("QA", "NO"), ("Prod", "NO")])
    func photoAnalysisFlag(environment: String, expected: String) throws {
        #expect(try Self.settings(of: environment)["FF_PHOTO_ANALYSIS"] == expected)
    }

    @Test("The login flag in QA or Prod needs the login entitlement in the same change", arguments: ["QA", "Prod"])
    func flagNeedsEntitlement(environment: String) throws {
        let settings = try Self.settings(of: environment)
        guard settings["FF_LOGIN"] == "YES" else { return }

        #expect(settings["APP_ENTITLEMENTS"] == Self.signInFile)
    }

    @Test("Both files keep Apple Health; only one has Sign in with Apple")
    func entitlementContents() throws {
        let base = try Self.entitlements(at: Self.baseFile)
        let signIn = try Self.entitlements(at: Self.signInFile)

        #expect(base["com.apple.developer.healthkit"] as? Bool == true)
        #expect(base[Self.signInEntry] == nil)
        #expect(signIn["com.apple.developer.healthkit"] as? Bool == true)
        #expect(signIn[Self.signInEntry] as? [String] == ["Default"])
        #expect(Set(signIn.keys).subtracting(base.keys) == [Self.signInEntry])
    }

    /// Without the entry a development build already uses the test servers of Apple.
    @Test("App Attest is in no build by default: its file is only an option for Local.xcconfig")
    func appAttestIsOptional() throws {
        let entry = "com.apple.developer.devicecheck.appattest-environment"
        let signIn = try Self.entitlements(at: Self.signInFile)
        let option = try Self.entitlements(at: "App/PratoAppAttest.entitlements")

        #expect(try Self.entitlements(at: Self.baseFile)[entry] == nil)
        #expect(signIn[entry] == nil)
        #expect(option[entry] as? String == "development")
        #expect(Set(option.keys).subtracting(signIn.keys) == [entry])
        #expect(Set(signIn.keys).isSubset(of: option.keys))
    }

    @Test("project.yml takes the file from the variable, without a fixed entitlements block")
    func projectUsesVariable() throws {
        let project = try String(contentsOf: Self.root.appendingPathComponent("project.yml"), encoding: .utf8)

        #expect(project.contains("CODE_SIGN_ENTITLEMENTS: $(APP_ENTITLEMENTS)"))
        #expect(!project.contains("\n    entitlements:"))
    }
}
