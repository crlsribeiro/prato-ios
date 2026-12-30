import Core
import Foundation
import Testing
@testable import Prato

/// The network client against a simulated server that follows the rules of `server/`.
@Suite("Remote plate analyzer")
struct RemotePlateAnalyzerTests {
    private let server = SimulatedPlateServer()
    private let attest = FakeAppAttest()
    private let store = MemoryDeviceKeyStore()
    private let table: FoodTable
    private let photo = UploadPhoto(jpeg: Data([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]))

    init() throws {
        table = try FoodTable.load()
    }

    private func analyzer(
        store: MemoryDeviceKeyStore? = nil,
        timeLimit: Duration = .seconds(20)
    ) throws -> RemotePlateAnalyzer {
        RemotePlateAnalyzer(
            server: try #require(server.client), attest: attest, store: store ?? self.store,
            table: table, language: .english, timeLimit: timeLimit
        )
    }

    private var photosSent: Int {
        server.paths.count { $0 == "/v1/plate" }
    }

    @Test("The first photo registers this iPhone, and the next ones only ask for a challenge")
    func registersOnce() async throws {
        let analyzer = try analyzer()

        #expect(try await analyzer.analyze(photo) == .notFood)
        #expect(server.paths == ["/v1/challenge", "/v1/device", "/v1/challenge", "/v1/plate"])
        #expect(await store.key == DeviceKey(id: "key-1", isRegistered: true))

        #expect(try await analyzer.analyze(photo) == .notFood)
        #expect(server.paths.suffix(2) == ["/v1/challenge", "/v1/plate"])
        #expect(server.paths.count == 6)

        #expect(try await self.analyzer().analyze(photo) == .notFood)
        #expect(await attest.generated == 1)
    }

    @Test("The photo goes as JSON, and the answer is read with the table")
    func requestAndAnswer() async throws {
        server.answerPhotos(with: .json(200, """
        { "status": "ok", "items": [{ "foodID": "cola", "kind": "drink", "certainty": "high",
          "grams": { "low": 250, "mid": 355, "high": 470 }, "alternatives": [] }] }
        """))

        guard case let .plate(plate) = try await analyzer().analyze(photo) else {
            Issue.record("Expected a plate")
            return
        }

        #expect(plate.items.map(\.food.name) == ["Cola"])
        let request = try #require(server.requests.last)
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        let body = try JSONDecoder().decode([String: String].self, from: try #require(request.httpBody))
        #expect(body == ["image": photo.jpeg.base64EncodedString(), "locale": "en"])
    }

    @Test("It is a real answer, not an example")
    func isNotExample() throws {
        #expect(try !analyzer().isExample)
    }

    // MARK: Refused iPhone

    @Test("A key the server forgot is replaced, and the photo goes once more")
    func forgottenKey() async throws {
        let analyzer = try analyzer()
        _ = try await analyzer.analyze(photo)
        server.forgetKeys()

        #expect(try await analyzer.analyze(photo) == .notFood)
        #expect(await store.key == DeviceKey(id: "key-2", isRegistered: true))
        #expect(photosSent == 3)
    }

    @Test("A key lost with a new installation is replaced")
    func lostKey() async throws {
        await attest.lose("old")
        let store = MemoryDeviceKeyStore(key: DeviceKey(id: "old", isRegistered: true))

        #expect(try await analyzer(store: store).analyze(photo) == .notFood)
        #expect(await store.key == DeviceKey(id: "key-1", isRegistered: true))
        #expect(photosSent == 1)
    }

    @Test("A photo refused twice is not sent a third time")
    func refusedTwice() async {
        server.answerPhotos(with: .json(401, #"{"error":"not_attested"}"#))

        await #expect(throws: PlateAnalysisError.notAttested) { try await analyzer().analyze(photo) }
        #expect(photosSent == 2)
        #expect(await attest.generated == 2)
    }

    @Test("Without registration no photo leaves the iPhone, and the refused key is thrown away")
    func refusedRegistration() async {
        server.refuseNewKeys()

        await #expect(throws: PlateAnalysisError.notAttested) { try await analyzer().analyze(photo) }
        #expect(photosSent == 0)
        #expect(await attest.generated == 1)
        #expect(await store.key == nil)
    }

    @Test("When Apple does not answer, the same key is used in the next try")
    func appleUnavailable() async throws {
        let analyzer = try analyzer()
        await attest.failAttest(with: .unavailable)
        await #expect(throws: PlateAnalysisError.providerFailed) { try await analyzer.analyze(photo) }

        await attest.failAttest(with: nil)
        #expect(try await analyzer.analyze(photo) == .notFood)
        #expect(await attest.generated == 1)
    }

    @Test("A key that was left halfway and is no longer valid is replaced")
    func halfwayKey() async throws {
        await attest.lose("half")
        let store = MemoryDeviceKeyStore(key: DeviceKey(id: "half", isRegistered: false))

        #expect(try await analyzer(store: store).analyze(photo) == .notFood)
        #expect(await store.key == DeviceKey(id: "key-1", isRegistered: true))
    }

    @Test("A Keychain that cannot be read stops the analysis, without making a new key")
    func unreadableKeychain() async {
        let store = MemoryDeviceKeyStore(isReadable: false)

        await #expect(throws: PlateAnalysisError.notAttested) { try await analyzer(store: store).analyze(photo) }
        #expect(await attest.generated == 0)
        #expect(server.paths.isEmpty)
    }

    // MARK: Errors. A photo that may have been charged is never sent again.

    @Test("Each error of the contract arrives, and the photo is sent only once", arguments: [
        (400, #"{"error":"bad_image"}"#, PlateAnalysisError.badImage),
        (429, #"{"error":"device_limit"}"#, .deviceLimit),
        (503, #"{"error":"daily_budget"}"#, .dailyBudget),
        (502, #"{"error":"provider_failed"}"#, .providerFailed),
        (504, #"{"error":"timeout"}"#, .timeout),
        (500, "<html>", .providerFailed),
        (200, "<html>", .invalidResponse)
    ])
    func serverErrors(status: Int, text: String, expected: PlateAnalysisError) async {
        server.answerPhotos(with: .json(status, text))

        await #expect(throws: expected) { try await analyzer().analyze(photo) }
        #expect(photosSent == 1)
    }

    @Test("A connection problem is told apart, and the photo is sent only once", arguments: [
        (URLError.Code.notConnectedToInternet, PlateAnalysisError.offline),
        (.networkConnectionLost, .offline),
        (.dataNotAllowed, .offline),
        (.timedOut, .timeout),
        (.secureConnectionFailed, .providerFailed)
    ])
    func connectionErrors(code: URLError.Code, expected: PlateAnalysisError) async {
        server.answerPhotos(with: .failure(code))

        await #expect(throws: expected) { try await analyzer().analyze(photo) }
        #expect(photosSent == 1)
    }

    @Test("The photo never follows a redirect to another address")
    func redirect() async {
        let other = SimulatedPlateServer()
        server.answerPhotos(with: .redirect("https://\(other.host)/v1/plate"))

        await #expect(throws: PlateAnalysisError.providerFailed) { try await analyzer().analyze(photo) }
        #expect(other.requests.isEmpty)
    }

    // MARK: Time

    @Test("Without an answer it gives up at the time limit")
    func timeLimit() async {
        server.answerPhotos(with: .silence)

        await #expect(throws: PlateAnalysisError.timeout) {
            try await analyzer(timeLimit: .milliseconds(300)).analyze(photo)
        }
        #expect(photosSent <= 1)
    }

    @Test("Leaving the screen ends the analysis right away")
    func cancel() async throws {
        server.answerPhotos(with: .silence)
        let analyzer = try analyzer()
        let photo = photo
        let task = Task { try await analyzer.analyze(photo) }
        while photosSent == 0 { try await Task.sleep(for: .milliseconds(5)) }

        task.cancel()

        await #expect(throws: PlateAnalysisError.cancelled) { try await task.value }

        server.answerPhotos(with: .json(200, SimulatedPlateServer.emptyPlate))
        #expect(try await analyzer.analyze(photo) == .notFood)
    }

    @Test("Who leaves before the start sends nothing")
    func cancelledBefore() async throws {
        let analyzer = try analyzer()
        let photo = photo
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await analyzer.analyze(photo)
        }

        await #expect(throws: PlateAnalysisError.cancelled) { try await task.value }
        #expect(photosSent == 0)
    }

    @Test("Two photos at the same time go one after the other")
    func oneAtATime() async throws {
        let analyzer = try analyzer()

        async let first = analyzer.analyze(photo)
        async let second = analyzer.analyze(photo)

        #expect(try await [first, second] == [.notFood, .notFood])
        #expect(server.paths == [
            "/v1/challenge", "/v1/device", "/v1/challenge", "/v1/plate", "/v1/challenge", "/v1/plate"
        ])
    }
}
