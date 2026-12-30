import Core
import Foundation
import Testing
@testable import Prato

/// Nothing leaves the iPhone without permission (decision: "Permissão").
@MainActor
@Suite("Photo · Sending")
struct PhotoSenderTests {
    private let photo = UploadPhoto(jpeg: Data([1, 2, 3]))

    @Test("Sem permissão, nenhuma foto sai do iPhone", .tags(.acceptance))
    func notAllowed() async throws {
        let rig = try PhotoTestRig(allowed: false)
        let analyzer = SpyAnalyzer([.success(.notFood)])

        let answer = await PhotoSender(analyzer: analyzer, consent: rig.consent).send(photo)

        #expect(answer == .problem(.notAllowed))
        #expect(await analyzer.sent.isEmpty)
    }

    @Test("The permission is read each time: taking it back in Settings stops the next photo")
    func takenBack() async throws {
        let rig = try PhotoTestRig(allowed: true)
        let analyzer = SpyAnalyzer([.success(.notFood), .success(.notFood)])
        let sender = PhotoSender(analyzer: analyzer, consent: rig.consent)

        #expect(await sender.send(photo) == .problem(.notFood))
        rig.consent.isAllowed = false

        #expect(await sender.send(photo) == .problem(.notAllowed))
        #expect(await analyzer.sent == [photo])
    }

    @Test("The permission is off until the person gives it, and stays after closing the app")
    func stored() {
        let defaults = TestDefaults.make()
        #expect(!PhotoConsent(defaults: defaults).isAllowed)

        PhotoConsent(defaults: defaults).isAllowed = true

        #expect(PhotoConsent(defaults: defaults).isAllowed)
    }

    @Test("Each answer without a plate has its card", arguments: [
        (Result<PlateAnalysis, PlateAnalysisError>.success(.notFood), PhotoProblem.notFood),
        (.success(.unclear), .unclear),
        (.failure(.badImage), .unclear),
        (.failure(.offline), .offline),
        (.failure(.timeout), .slow),
        (.failure(.deviceLimit), .dayLimit),
        (.failure(.dailyBudget), .down),
        (.failure(.providerFailed), .down),
        (.failure(.notAttested), .down),
        (.failure(.invalidResponse), .down),
        (.failure(.cancelled), .down)
    ])
    func problems(answer: Result<PlateAnalysis, PlateAnalysisError>, problem: PhotoProblem) async throws {
        let sender = PhotoSender(analyzer: SpyAnalyzer([answer]), consent: try PhotoTestRig().consent)

        #expect(await sender.send(photo) == .problem(problem))
    }

    @Test("There is one way out: the sender asks for the permission, and only the client behind it talks to the server",
          arguments: [
              (".analyze(", ["PhotoSender.swift", "RemotePlateAnalyzer.swift"]),
              ("RemotePlateAnalyzer(", ["PlateAnalyzerFactory.swift"]),
              ("URLSession", ["PlateServer.swift"])
          ])
    func oneWayOut(code: String, allowed: [String]) throws {
        let sources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("App/Sources")
        let files = try #require(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
        let users = try files.compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" }
            .filter { try String(contentsOf: $0, encoding: .utf8).contains(code) }
            .map(\.lastPathComponent)

        #expect(users.sorted() == allowed)
    }
}
