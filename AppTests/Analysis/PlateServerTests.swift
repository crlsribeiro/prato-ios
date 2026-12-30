import Core
import CryptoKit
import Foundation
import Security
import Testing
@testable import Prato

@Suite("Plate server address and requests")
struct PlateServerTests {
    /// The file the tests of `server/` also read.
    private struct SharedRequest: Decodable {
        let keyID: String
        let challenge: String
        let registrationHash: String
        let image: String
        let language: String
        let body: String
        let photoHash: String
        let assertion: String
    }

    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    @Test("The request is byte by byte the one the server accepts in its tests")
    func sameBytesAsTheServer() throws {
        let file = Self.root.appendingPathComponent("server/test/app-request.json")
        let shared = try JSONDecoder().decode(SharedRequest.self, from: Data(contentsOf: file))
        let photo = UploadPhoto(jpeg: try #require(Data(base64Encoded: shared.image)))
        let language = try #require(FoodLanguage(rawValue: shared.language))

        let body = try PlateServer.photoBody(photo, language: language)
        let proof = PlateServer.Proof(
            keyID: shared.keyID, challenge: shared.challenge,
            assertion: try #require(Data(base64Encoded: shared.assertion))
        )

        #expect(String(bytes: body, encoding: .utf8) == shared.body)
        #expect(PlateServer.clientDataHash(shared.challenge).base64EncodedString() == shared.registrationHash)
        #expect(PlateServer.clientDataHash(shared.challenge, body).base64EncodedString() == shared.photoHash)
        #expect(proof.headers == [
            "X-Attest-Key": shared.keyID,
            "X-Attest-Challenge": shared.challenge,
            "X-Attest-Assertion": shared.assertion
        ])
    }

    @Test("Only the name of a server is an address, always with HTTPS", arguments: [
        ("prato-server.someone.workers.dev", "prato-server.someone.workers.dev"),
        (" prato.example \n", "prato.example"),
        ("", nil),
        ("https:", nil),
        ("http://prato.example", nil),
        ("prato.example/v1", nil),
        ("prato.example:8080", nil),
        ("user@prato.example", nil),
        ("localhost", nil),
        ("$(PLATE_SERVER_HOST)", nil)
    ])
    func address(host: String, expected: String?) {
        let address = PlateServer(host: host)?.address

        #expect(address?.absoluteString == expected.map { "https://\($0)" })
    }

    @Test("Info.plist brings the address")
    func configuration() {
        #expect(PlateServer.configured(infoDictionary: ["PlateServerHost": "prato.example"]) != nil)
        #expect(PlateServer.configured(infoDictionary: ["PlateServerHost": ""]) == nil)
        #expect(PlateServer.configured(infoDictionary: [:]) == nil)
        #expect(Bundle.main.infoDictionary?["PlateServerHost"] is String)
    }

    @Test("No address goes to the repository")
    func emptyByDefault() throws {
        for name in ["Base", "Dev", "QA", "Prod"] {
            let file = Self.root.appendingPathComponent("Config/\(name).xcconfig")
            let lines = try String(contentsOf: file, encoding: .utf8).split(separator: "\n")
            let values = lines.filter { $0.hasPrefix("PLATE_SERVER_HOST") }
            #expect(values == (name == "Base" ? ["PLATE_SERVER_HOST ="] : []))
        }
    }

    @Test("Nothing of a photo stays in a cache or cookie")
    func nothingStored() {
        let configuration = PlateServer.privateSession.configuration

        #expect(configuration.urlCache == nil)
        #expect(configuration.httpCookieStorage == nil)
        #expect(configuration.urlCredentialStorage == nil)
    }
}

/// How the key goes to the Keychain. The real one needs a signed build: see `DeviceKeyIntegrationTests`.
@Suite("Device key store")
struct DeviceKeyStoreTests {
    @Test("The item is not the one of the account, so deleting the account keeps it")
    func apartFromAccount() {
        #expect(KeychainDeviceKeyStore.defaultService == "app.prato.device")
    }

    @Test("A found item becomes the key, and an unreadable one counts as no key")
    func readsItem() throws {
        let key = DeviceKey(id: "abc=", isRegistered: true)

        #expect(try KeychainDeviceKeyStore.key(status: errSecSuccess, data: JSONEncoder().encode(key)) == key)
        #expect(try KeychainDeviceKeyStore.key(status: errSecSuccess, data: Data([0xFF])) == nil)
        #expect(try KeychainDeviceKeyStore.key(status: errSecItemNotFound, data: nil) == nil)
        #expect(throws: KeychainError(status: errSecInteractionNotAllowed)) {
            try KeychainDeviceKeyStore.key(status: errSecInteractionNotAllowed, data: nil)
        }
    }
}

/// Talks to the real Keychain, like `KeychainIntegrationTests`: local only, with `TEST_RUNNER_PRATO_KEYCHAIN_IT=1`.
@Suite(
    "Device key integration (local)",
    .enabled(if: ProcessInfo.processInfo.environment["PRATO_KEYCHAIN_IT"] == "1")
)
struct DeviceKeyIntegrationTests {
    @Test("Save, save again, read and delete")
    func fullCycle() async throws {
        let store = KeychainDeviceKeyStore(service: "app.prato.device.tests")
        try await store.delete()
        #expect(try await store.load() == nil)

        for key in [DeviceKey(id: "one", isRegistered: false), DeviceKey(id: "one", isRegistered: true)] {
            try await store.save(key)
            #expect(try await store.load() == key)
        }

        try await store.delete()
        #expect(try await store.load() == nil)
    }
}
