import Core
import Foundation

/// Sends the photo to our server, signed by this iPhone with App Attest.
/// One photo at a time: the server refuses signatures that arrive out of order.
actor RemotePlateAnalyzer: PlateAnalyzing {
    private typealias Outcome = Result<PlateAnalysis, PlateAnalysisError>

    private let server: PlateServer
    private let attest: any AppAttesting
    private let store: any DeviceKeyStoring
    private let table: FoodTable
    private let language: FoodLanguage
    private let timeLimit: Duration
    private var key: DeviceKey?
    private var last: Task<Outcome, Never>?

    init(
        server: PlateServer,
        attest: any AppAttesting,
        store: any DeviceKeyStoring,
        table: FoodTable,
        language: FoodLanguage,
        timeLimit: Duration = .seconds(20)
    ) {
        self.server = server
        self.attest = attest
        self.store = store
        self.table = table
        self.language = language
        self.timeLimit = timeLimit
    }

    /// Answers by the time limit, or right away when cancelled, even if App Attest is still busy.
    func analyze(_ photo: UploadPhoto) async throws(PlateAnalysisError) -> PlateAnalysis {
        let previous = last
        let work = Task { () -> Outcome in
            _ = await previous?.value
            do throws(PlateAnalysisError) {
                return .success(try await send(photo))
            } catch {
                return .failure(error)
            }
        }
        last = work
        let (outcomes, first) = AsyncStream.makeStream(of: Outcome.self)
        Task { first.yield(await work.value) }
        let timer = Task { [timeLimit] in
            try await Task.sleep(for: timeLimit)
            first.yield(.failure(.timeout))
        }
        defer {
            work.cancel()
            timer.cancel()
        }
        // The stream ends without an outcome when who asked was cancelled.
        for await outcome in outcomes { return try outcome.get() }
        throw .cancelled
    }

    /// `not_attested` comes before any charge, so only then the photo goes once more, with a new key.
    private func send(_ photo: UploadPhoto) async throws(PlateAnalysisError) -> PlateAnalysis {
        let body = try PlateServer.photoBody(photo, language: language)
        let keyID = try await registeredKey()
        do {
            return try await send(body, keyID: keyID)
        } catch .notAttested {
            await forgetKey()
            return try await send(body, keyID: try await registeredKey())
        }
    }

    private func send(_ body: Data, keyID: String) async throws(PlateAnalysisError) -> PlateAnalysis {
        try checkCancellation()
        let challenge = try await server.newChallenge()
        let assertion: Data
        do {
            assertion = try await attest.assert(keyID, clientDataHash: PlateServer.clientDataHash(challenge, body))
        } catch {
            throw error == .invalidKey ? .notAttested : .providerFailed
        }
        try checkCancellation()
        let answer = try await server.analyze(
            body, proof: PlateServer.Proof(keyID: keyID, challenge: challenge, assertion: assertion)
        )
        return try PlateAnalysis.decode(answer, table: table, language: language)
    }

    // MARK: Key of this iPhone

    private func registeredKey() async throws(PlateAnalysisError) -> String {
        try checkCancellation()
        guard let stored = try await storedKey() else { return try await register(try await newKey()) }
        if stored.isRegistered { return stored.id }
        do {
            return try await register(stored)
        } catch .notAttested {
            // It was left halfway: Apple certifies each key only once.
            return try await register(try await newKey())
        }
    }

    private func storedKey() async throws(PlateAnalysisError) -> DeviceKey? {
        if key == nil {
            do { key = try await store.load() } catch { throw .notAttested }
        }
        return key
    }

    private func newKey() async throws(PlateAnalysisError) -> DeviceKey {
        let keyID: String
        do { keyID = try await attest.generateKey() } catch { throw .notAttested }
        let key = DeviceKey(id: keyID, isRegistered: false)
        await keep(key)
        return key
    }

    private func register(_ key: DeviceKey) async throws(PlateAnalysisError) -> String {
        let challenge = try await server.newChallenge()
        do {
            let attestation = try await attestation(of: key.id, challenge: challenge)
            try await server.register(keyID: key.id, challenge: challenge, attestation: attestation)
        } catch .notAttested {
            await forgetKey()
            throw .notAttested
        }
        await keep(DeviceKey(id: key.id, isRegistered: true))
        return key.id
    }

    private func attestation(of keyID: String, challenge: String) async throws(PlateAnalysisError) -> Data {
        do {
            return try await attest.attest(keyID, clientDataHash: PlateServer.clientDataHash(challenge))
        } catch {
            throw error == .unavailable ? .providerFailed : .notAttested
        }
    }

    /// If the Keychain fails, the key still works until the app closes.
    private func keep(_ key: DeviceKey) async {
        self.key = key
        try? await store.save(key)
    }

    private func forgetKey() async {
        key = nil
        try? await store.delete()
    }

    private func checkCancellation() throws(PlateAnalysisError) {
        if Task.isCancelled { throw .cancelled }
    }
}
