import Core
import Foundation
import Testing
@testable import Prato

@Suite("Fake plate analyzer")
struct FakePlateAnalyzerTests {
    private let table: FoodTable
    private let photo = UploadPhoto(jpeg: Data([0xFF, 0xD8, 0xFF]))

    init() throws {
        table = try FoodTable.load()
    }

    private func answer(_ scenario: FakePlateAnalyzer.Scenario) async throws -> PlateAnalysis {
        try await FakePlateAnalyzer(scenario: scenario, delay: .zero, table: table, language: .english).analyze(photo)
    }

    private func items(_ scenario: FakePlateAnalyzer.Scenario) async throws -> [AnalyzedItem] {
        guard case let .plate(plate) = try await answer(scenario) else { return [] }
        return plate.items
    }

    @Test("There is a ready answer for food, drink and several items")
    func plates() async throws {
        #expect(try await items(.food).map(\.kind) == [.food])
        #expect(try await items(.drink).map(\.kind) == [.drink])
        let several = try await items(.several)
        #expect(several.count == 4)
        #expect(Set(several.map(\.kind)) == [.food, .drink])
        #expect(several.contains { $0.food.source == .estimated })
    }

    @Test("The uncertain answer has a doubt with two alternatives")
    func uncertain() async throws {
        let item = try #require(try await items(.uncertain).first)

        #expect(item.certainty == .low)
        #expect(item.alternatives.count == 2)
    }

    @Test("It says that its answers are examples")
    func isExample() {
        #expect(FakePlateAnalyzer(table: table, language: .english).isExample)
    }

    @Test("No food and a bad photo are answers, not errors")
    func noPlate() async throws {
        #expect(try await answer(.notFood) == .notFood)
        #expect(try await answer(.unclear) == .unclear)
    }

    @Test("Every error can be shown", arguments: PlateAnalysisError.allCases)
    func errors(error: PlateAnalysisError) async {
        await #expect(throws: error) { try await answer(.failure(error)) }
    }

    @Test("It waits the chosen time before answering, and leaving the screen cancels the wait")
    func delay() async throws {
        let analyzer = FakePlateAnalyzer(scenario: .food, delay: .seconds(600), table: table, language: .english)
        let photo = photo
        let task = Task { try await analyzer.analyze(photo) }

        task.cancel()

        await #expect(throws: PlateAnalysisError.cancelled) { try await task.value }

        let clock = ContinuousClock()
        let quick = FakePlateAnalyzer(scenario: .food, delay: .milliseconds(50), table: table, language: .english)
        let elapsed = try await clock.measure { _ = try await quick.analyze(photo) }
        #expect(elapsed >= .milliseconds(50))
    }
}

/// The fake answers must never reach who uses the real app.
@Suite("Plate analyzer by environment")
struct PlateAnalyzerFactoryTests {
    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    private func analyzer(
        _ environment: AppEnvironment, enabled: Bool = true, server: PlateServer? = nil, attest: any AppAttesting
    ) throws -> (any PlateAnalyzing)? {
        PlateAnalyzerFactory.make(
            enabled: enabled, environment: environment, table: try FoodTable.load(), language: .english,
            server: server, attest: attest
        )
    }

    @Test("Without an address only Dev has an analyzer, with example answers", arguments: AppEnvironment.allCases)
    func withoutAddress(environment: AppEnvironment) throws {
        let analyzer = try analyzer(environment, attest: FakeAppAttest())

        #expect(analyzer?.isExample == (environment == .dev ? true : nil))
    }

    @Test("With an address every environment gets real answers", arguments: AppEnvironment.allCases)
    func withAddress(environment: AppEnvironment) throws {
        let analyzer = try analyzer(environment, server: PlateServer(host: "prato.example"), attest: FakeAppAttest())

        #expect(analyzer is RemotePlateAnalyzer)
        #expect(analyzer?.isExample == false)
    }

    @Test("Without App Attest, as in the simulator, Dev keeps the examples", arguments: AppEnvironment.allCases)
    func withoutAppAttest(environment: AppEnvironment) throws {
        #expect(!SystemAppAttest().isSupported)
        let analyzer = try analyzer(environment, server: PlateServer(host: "prato.example"), attest: SystemAppAttest())

        #expect(analyzer?.isExample == (environment == .dev ? true : nil))
    }

    @Test("With the flag off nobody gets an analyzer", arguments: AppEnvironment.allCases)
    func flagOff(environment: AppEnvironment) throws {
        let server = PlateServer(host: "prato.example")

        #expect(try analyzer(environment, enabled: false, server: server, attest: FakeAppAttest()) == nil)
    }

    @Test("The fake is compiled only in debug, and QA and Prod are release builds")
    func notCompiledInRelease() throws {
        let path = "App/Sources/Services/Analysis/FakePlateAnalyzer.swift"
        let source = try String(contentsOf: Self.root.appendingPathComponent(path), encoding: .utf8)
        let lines = source.split(separator: "\n")
        #expect(lines.first == "#if DEBUG")
        #expect(lines.last == "#endif")
        #expect(lines.count { $0.hasPrefix("#") } == 2)

        let project = try String(contentsOf: Self.root.appendingPathComponent("project.yml"), encoding: .utf8)
        #expect(project.contains("\n  QA: release\n  Prod: release\n"))
    }
}
