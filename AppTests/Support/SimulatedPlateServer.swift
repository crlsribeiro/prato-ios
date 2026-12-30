import CryptoKit
import Foundation
@testable import Prato

/// Behaves like `server/`: single use challenges, registered keys and signatures over the challenge and the body.
/// Each instance has its own host, so tests can run at the same time.
final class SimulatedPlateServer: @unchecked Sendable {
    enum Reply: Sendable {
        case json(Int, String)
        case redirect(String)
        case failure(URLError.Code)
        /// Never answers.
        case silence
    }

    static let emptyPlate = #"{ "status": "not_food", "tableVersion": "1", "items": [] }"#

    let host = "\(UUID().uuidString.lowercased()).example"
    private let lock = NSLock()
    private var issued: Set<String> = []
    private var keys: Set<String> = []
    private var received: [URLRequest] = []
    private var plateReply = Reply.json(200, emptyPlate)
    private var acceptsKeys = true

    init() {
        PlateServerProtocol.servers.withLock { $0[host] = self }
    }

    var client: PlateServer? {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [PlateServerProtocol.self]
        return PlateServer(host: host, session: URLSession(configuration: configuration))
    }

    var requests: [URLRequest] {
        lock.withLock { received }
    }

    /// Last part of the address of each request: `challenge`, `device` or `plate`.
    var paths: [String] {
        requests.map { $0.url?.lastPathComponent ?? "" }
    }

    func answerPhotos(with reply: Reply) {
        lock.withLock { plateReply = reply }
    }

    func refuseNewKeys() {
        lock.withLock { acceptsKeys = false }
    }

    func forgetKeys() {
        lock.withLock { keys = [] }
    }

    func reply(to request: URLRequest) -> Reply {
        lock.withLock {
            received.append(request)
            guard request.httpMethod == "POST", request.url?.scheme == "https",
                  request.url?.pathComponents.dropFirst().first == "v1"
            else { return .json(404, "{}") }
            switch request.url?.lastPathComponent {
            case "challenge":
                let challenge = Data(UUID().uuidString.utf8).base64EncodedString()
                issued.insert(challenge)
                return .json(200, #"{"challenge":"\#(challenge)"}"#)
            case "device": return register(request)
            case "plate": return isSigned(request) ? plateReply : Self.notAttested
            default: return .json(404, "{}")
            }
        }
    }

    private static let notAttested = Reply.json(401, #"{"error":"not_attested"}"#)

    private func register(_ request: URLRequest) -> Reply {
        let body = (try? JSONDecoder().decode([String: String].self, from: request.httpBody ?? Data())) ?? [:]
        guard acceptsKeys, let keyID = body["keyID"], let challenge = body["challenge"],
              issued.remove(challenge) != nil,
              body["attestation"] == FakeAppAttest.proof("attest", keyID, over: Data(challenge.utf8))
        else { return Self.notAttested }
        keys.insert(keyID)
        return .json(200, #"{"status":"ok"}"#)
    }

    private func isSigned(_ request: URLRequest) -> Bool {
        guard let keyID = request.value(forHTTPHeaderField: "X-Attest-Key"), keys.contains(keyID),
              let challenge = request.value(forHTTPHeaderField: "X-Attest-Challenge"), let body = request.httpBody,
              issued.remove(challenge) != nil
        else { return false }
        return request.value(forHTTPHeaderField: "X-Attest-Assertion")
            == FakeAppAttest.proof("assert", keyID, over: Data(challenge.utf8) + body)
    }
}

/// Hands the requests of a test session to its simulated server, without the network.
final class PlateServerProtocol: URLProtocol, @unchecked Sendable {
    static let servers = Locked<[String: SimulatedPlateServer]>([:])

    override static func canInit(with _: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {
        // Nothing to stop: the answer is immediate or never comes.
    }

    override func startLoading() {
        guard let url = request.url, let server = Self.servers.withLock({ $0[url.host() ?? ""] }) else {
            client?.urlProtocol(self, didFailWithError: URLError(.cannotFindHost))
            return
        }
        var received = request
        received.httpBody = request.httpBody ?? request.httpBodyStream.map(Self.read)
        switch server.reply(to: received) {
        case let .json(status, text): finish(url, status, Data(text.utf8))
        case let .failure(code): client?.urlProtocol(self, didFailWithError: URLError(code))
        case .silence: break
        case let .redirect(address):
            guard let target = URL(string: address), let response = Self.response(url, 307) else { return }
            client?.urlProtocol(self, wasRedirectedTo: URLRequest(url: target), redirectResponse: response)
            finish(url, 307, Data())
        }
    }

    private func finish(_ url: URL, _ status: Int, _ data: Data) {
        guard let response = Self.response(url, status) else { return }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    private static func response(_ url: URL, _ status: Int) -> HTTPURLResponse? {
        HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
    }

    private static func read(_ stream: InputStream) -> Data {
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while case let count = stream.read(&buffer, maxLength: buffer.count), count > 0 {
            data.append(contentsOf: buffer[..<count])
        }
        return data
    }
}

/// App Attest without an iPhone. The proof is readable: what was signed, by which key.
actor FakeAppAttest: AppAttesting {
    nonisolated let isSupported = true
    private(set) var generated = 0
    private(set) var hashes: [Data] = []
    private var lost: Set<String> = []
    private var attestFailure: AppAttestFailure?

    static func proof(_ kind: String, _ keyID: String, over clientData: Data) -> String {
        proof(kind, keyID, hash: Data(SHA256.hash(data: clientData))).base64EncodedString()
    }

    private static func proof(_ kind: String, _ keyID: String, hash: Data) -> Data {
        Data("\(kind) \(keyID) \(hash.base64EncodedString())".utf8)
    }

    func failAttest(with failure: AppAttestFailure?) {
        attestFailure = failure
    }

    /// What happens to the keys when the app is installed again.
    func lose(_ keyID: String) {
        lost.insert(keyID)
    }

    func generateKey() -> String {
        generated += 1
        return "key-\(generated)"
    }

    func attest(_ keyID: String, clientDataHash: Data) throws(AppAttestFailure) -> Data {
        if let attestFailure { throw attestFailure }
        return try prove("attest", keyID, clientDataHash)
    }

    func assert(_ keyID: String, clientDataHash: Data) throws(AppAttestFailure) -> Data {
        try prove("assert", keyID, clientDataHash)
    }

    private func prove(_ kind: String, _ keyID: String, _ hash: Data) throws(AppAttestFailure) -> Data {
        guard !lost.contains(keyID) else { throw .invalidKey }
        hashes.append(hash)
        return Self.proof(kind, keyID, hash: hash)
    }
}

actor MemoryDeviceKeyStore: DeviceKeyStoring {
    private(set) var key: DeviceKey?
    private let isReadable: Bool

    init(key: DeviceKey? = nil, isReadable: Bool = true) {
        self.key = key
        self.isReadable = isReadable
    }

    func load() throws -> DeviceKey? {
        guard isReadable else { throw KeychainError(status: errSecNotAvailable) }
        return key
    }

    func save(_ key: DeviceKey) { self.key = key }
    func delete() { key = nil }
}

/// A value behind a lock.
final class Locked<Value>: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Value

    init(_ value: Value) { self.value = value }

    func withLock<Result>(_ body: (inout Value) -> Result) -> Result {
        lock.withLock { body(&value) }
    }
}
