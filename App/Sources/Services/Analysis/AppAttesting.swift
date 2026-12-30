import DeviceCheck

enum AppAttestFailure: Error, Equatable {
    /// The key is gone or was refused: only a new one helps.
    case invalidKey
    /// Apple did not answer: try later with the same key.
    case unavailable
    case other
}

/// Proves to the server that a request comes from this app on a real iPhone.
protocol AppAttesting: Sendable {
    /// `false` in the simulator.
    var isSupported: Bool { get }
    func generateKey() async throws(AppAttestFailure) -> String
    func attest(_ keyID: String, clientDataHash: Data) async throws(AppAttestFailure) -> Data
    func assert(_ keyID: String, clientDataHash: Data) async throws(AppAttestFailure) -> Data
}

struct SystemAppAttest: AppAttesting {
    var isSupported: Bool {
        DCAppAttestService.shared.isSupported
    }

    func generateKey() async throws(AppAttestFailure) -> String {
        do { return try await DCAppAttestService.shared.generateKey() } catch { throw Self.failure(error) }
    }

    func attest(_ keyID: String, clientDataHash: Data) async throws(AppAttestFailure) -> Data {
        do {
            return try await DCAppAttestService.shared.attestKey(keyID, clientDataHash: clientDataHash)
        } catch {
            throw Self.failure(error)
        }
    }

    func assert(_ keyID: String, clientDataHash: Data) async throws(AppAttestFailure) -> Data {
        do {
            return try await DCAppAttestService.shared.generateAssertion(keyID, clientDataHash: clientDataHash)
        } catch {
            throw Self.failure(error)
        }
    }

    static func failure(_ error: any Error) -> AppAttestFailure {
        switch (error as? DCError)?.code {
        // `invalidInput` is what a key of an older installation gives.
        case .invalidKey, .invalidInput: .invalidKey
        case .serverUnavailable: .unavailable
        default: .other
        }
    }
}
