import Core
import Foundation
@testable import Prato

/// Counts what would leave the iPhone and answers what the test wants.
actor SpyAnalyzer: PlateAnalyzing {
    nonisolated let isExample: Bool
    private var answers: [Result<PlateAnalysis, PlateAnalysisError>]
    private(set) var sent: [UploadPhoto] = []

    /// One answer per photo. Without any left, it only stops when canceled.
    init(_ answers: [Result<PlateAnalysis, PlateAnalysisError>], isExample: Bool = false) {
        self.answers = answers
        self.isExample = isExample
    }

    func analyze(_ photo: UploadPhoto) async throws(PlateAnalysisError) -> PlateAnalysis {
        sent.append(photo)
        guard answers.isEmpty else { return try answers.removeFirst().get() }
        try? await Task.sleep(for: .seconds(600))
        throw .cancelled
    }
}

/// Everything a test of the photo screen needs, on top of the fakes of the plate.
@MainActor
final class PhotoTestRig {
    let plate = PlateTestRig()
    let consent = PhotoConsent(defaults: TestDefaults.make())
    let table: FoodTable
    /// Far away, unless the test wants one of them.
    var timing = PhotoTiming(searching: .seconds(600), slow: .seconds(600), limit: .seconds(600))
    var upload: UploadPhoto? = UploadPhoto(jpeg: Data([0xFF, 0xD8, 0xFF]))

    init(allowed: Bool = true) throws {
        table = try FoodTable.load()
        consent.isAllowed = allowed
    }

    func makeViewModel(_ analyzer: any PlateAnalyzing) -> PhotoPlateViewModel {
        PhotoPlateViewModel(
            photo: PlatePhoto(thumbnailJPEG: plate.photo.thumbnailJPEG, takenAt: plate.photo.takenAt, upload: upload),
            environment: PhotoPlateEnvironment(
                sender: PhotoSender(analyzer: analyzer, consent: consent),
                table: table,
                language: .english,
                plate: plate.environment(catalog: PlateTestCatalog.make()),
                timing: timing
            )
        )
    }

    /// The ready answer of the app, as if it came from the real service.
    func answer(_ scenario: FakePlateAnalyzer.Scenario) async throws -> PlateAnalysis {
        let fake = FakePlateAnalyzer(scenario: scenario, delay: .zero, table: table, language: .english)
        return try await fake.analyze(UploadPhoto(jpeg: Data()))
    }

    /// The photo screen after the answer.
    func makeResult(
        _ scenario: FakePlateAnalyzer.Scenario = .several,
        isExample: Bool = false
    ) async throws -> PhotoPlateViewModel {
        let analyzer = SpyAnalyzer([.success(try await answer(scenario))], isExample: isExample)
        let viewModel = makeViewModel(analyzer)
        viewModel.start()
        await viewModel.untilNotWaiting()
        return viewModel
    }
}

extension PhotoPlateViewModel {
    /// Up to 10 s, so a slow machine does not fail.
    func until(_ isDone: (Phase) -> Bool) async {
        for _ in 0 ..< 2000 where !isDone(phase) {
            try? await Task.sleep(for: .milliseconds(5))
        }
    }

    func untilNotWaiting() async {
        await until { if case .waiting = $0 { false } else { true } }
    }
}
