import Core
import CryptoKit
import Foundation

/// The requests to `server/`. The rules are in `docs/features/so-a-foto/servidor.md`.
struct PlateServer: Sendable {
    /// What proves that a photo comes from this iPhone.
    struct Proof {
        let keyID: String
        let challenge: String
        let assertion: Data

        var headers: [String: String] {
            [
                "X-Attest-Key": keyID,
                "X-Attest-Challenge": challenge,
                "X-Attest-Assertion": assertion.base64EncodedString()
            ]
        }
    }

    let address: URL
    private let session: URLSession

    /// `nil` when `host` is not just the name of a server. The connection is always HTTPS.
    init?(host: String, session: URLSession = privateSession) {
        let host = host.trimmingCharacters(in: .whitespacesAndNewlines)
        guard host.wholeMatch(of: /[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+/) != nil,
              let address = URL(string: "https://\(host)")
        else { return nil }
        self.address = address
        self.session = session
    }

    /// The server of this build (`PLATE_SERVER_HOST` in the xcconfig), if there is one.
    static func configured(infoDictionary: [String: Any]? = Bundle.main.infoDictionary) -> PlateServer? {
        (infoDictionary?["PlateServerHost"] as? String).flatMap { PlateServer(host: $0) }
    }

    /// Keeps nothing: no cache, no cookies, nothing on disk.
    static let privateSession: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.urlCredentialStorage = nil
        configuration.timeoutIntervalForRequest = 20
        return URLSession(configuration: configuration)
    }()

    // MARK: Requests

    func newChallenge() async throws(PlateAnalysisError) -> String {
        let answer = try await post("challenge", body: Data())
        guard let challenge = (try? JSONDecoder().decode([String: String].self, from: answer))?["challenge"] else {
            throw .invalidResponse
        }
        return challenge
    }

    func register(keyID: String, challenge: String, attestation: Data) async throws(PlateAnalysisError) {
        let fields = [
            "keyID": keyID, "challenge": challenge, "attestation": attestation.base64EncodedString()
        ]
        _ = try await post("device", body: Self.json(fields))
    }

    func analyze(_ body: Data, proof: Proof) async throws(PlateAnalysisError) -> Data {
        try await post("plate", body: body, headers: proof.headers)
    }

    static func photoBody(_ photo: UploadPhoto, language: FoodLanguage) throws(PlateAnalysisError) -> Data {
        try json(["image": photo.jpeg.base64EncodedString(), "locale": language.rawValue])
    }

    /// What App Attest signs: the text of the challenge followed by the exact bytes of the body.
    static func clientDataHash(_ challenge: String, _ body: Data = Data()) -> Data {
        Data(SHA256.hash(data: Data(challenge.utf8) + body))
    }

    private static func json(_ fields: [String: String]) throws(PlateAnalysisError) -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        do { return try encoder.encode(fields) } catch { throw .badImage }
    }

    private func post(
        _ path: String,
        body: Data,
        headers: [String: String] = [:]
    ) async throws(PlateAnalysisError) -> Data {
        var request = URLRequest(url: address.appending(path: "v1/\(path)"))
        request.httpMethod = "POST"
        request.allHTTPHeaderFields = headers
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        // A stream can be sent only once, so the system never repeats a photo that may have been charged.
        request.httpBodyStream = InputStream(data: body)
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request, delegate: SendOnce())
        } catch {
            throw Self.failure(error)
        }
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw PlateAnalysisError(serverResponse: data)
        }
        return data
    }

    private static func failure(_ error: any Error) -> PlateAnalysisError {
        switch (error as? URLError)?.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff: .offline
        case .timedOut: .timeout
        case .cancelled: .cancelled
        default: error is CancellationError ? .cancelled : .providerFailed
        }
    }
}

/// The photo goes once, and only to our server.
private final class SendOnce: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest
    ) async -> URLRequest? {
        nil
    }

    func urlSession(_ session: URLSession, needNewBodyStreamForTask task: URLSessionTask) async -> InputStream? {
        nil
    }
}
