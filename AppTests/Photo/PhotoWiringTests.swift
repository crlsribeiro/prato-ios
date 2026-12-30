import Core
import Foundation
import Testing
@testable import Prato

/// The flag decides which screen comes after the photo, and where each way out leads.
@MainActor
@Suite("Photo · Way through the app")
struct PhotoRouteTests {
    private let day = TodayTestRig()

    private func makeRouter(_ rig: PhotoTestRig, analyzer: any PlateAnalyzing) -> AppRouter {
        AppRouter(
            camera: CameraViewModel(camera: FakeCamera()),
            today: day.makeViewModel(),
            makePlate: { _ in rig.plate.makeViewModel() },
            makePhotoPlate: { _ in rig.makeViewModel(analyzer) }
        )
    }

    private var photo: PlatePhoto { PlatePhoto(thumbnailJPEG: nil, takenAt: day.clock.now) }

    @Test("Com a flag, a foto vai para a análise, e não para a escolha de alimentos", .tags(.acceptance))
    func photoTaken() throws {
        let router = makeRouter(try PhotoTestRig(), analyzer: SpyAnalyzer([]))

        router.photoTaken(photo)

        #expect(router.screen == .plate)
        #expect(router.photoPlate != nil)
        #expect(router.plateViewModel == nil)

        router.plateCancelled()
        #expect(router.screen == .camera)
        #expect(router.photoPlate == nil)
    }

    @Test("Exemplo confirmado: volta à home, sem refeição, sem “Desfazer” e sem Apple Saúde", .tags(.acceptance))
    func exampleEnds() async throws {
        let rig = try PhotoTestRig()
        let analyzer = SpyAnalyzer([.success(try await rig.answer(.food))], isExample: true)
        let router = makeRouter(rig, analyzer: analyzer)
        router.photoTaken(photo)
        let viewModel = try #require(router.photoPlate)
        viewModel.start()
        await viewModel.untilNotWaiting()

        viewModel.confirm()
        #expect(viewModel.exampleEnded)
        router.plateClosed()

        #expect(router.screen == .today)
        #expect(router.photoPlate == nil)
        #expect(router.today.toast == nil)
        #expect(router.today.state == .empty)
        #expect(rig.plate.repository.saved.isEmpty)
    }

    @Test("A confirmed meal goes to its day, with the time to undo")
    func confirms() async throws {
        let rig = try PhotoTestRig()
        let router = makeRouter(rig, analyzer: SpyAnalyzer([.success(try await rig.answer(.food))]))
        router.photoTaken(photo)
        let viewModel = try #require(router.photoPlate)
        viewModel.start()
        await viewModel.untilNotWaiting()
        viewModel.confirm()

        router.mealSaved(try #require(viewModel.savedMeal))

        #expect(router.screen == .today)
        #expect(router.photoPlate == nil)
        #expect(router.today.undo != nil)
    }

    @Test("Signing out in the middle of the wait leaves nothing behind")
    func signsOut() async throws {
        let account = AccountTestRig()
        let session = await account.makeSignedInSession()
        let rig = try PhotoTestRig()
        let answer = try await rig.answer(.food)
        let router = AppRouter(
            camera: CameraViewModel(camera: FakeCamera()), today: day.makeViewModel(), account: session,
            makePlate: { _ in rig.plate.makeViewModel() },
            makePhotoPlate: { _ in rig.makeViewModel(SpyAnalyzer([.success(answer)])) }
        )
        router.photoTaken(photo)
        let viewModel = try #require(router.photoPlate)
        viewModel.start()

        _ = await session.signOut()
        router.openEntryIfNeeded()

        #expect(router.screen == .login)
        #expect(router.photoPlate == nil)
    }
}

@MainActor
@Suite("Photo · Wiring and texts")
struct PhotoWiringTests {
    private func environment(flag: Bool, _ environment: AppEnvironment = .dev) -> PhotoPlateEnvironment? {
        AppComposition.makePhotoEnvironment(
            enabled: flag,
            environment: environment,
            plate: PlateTestRig().environment(catalog: PlateTestCatalog.make()),
            defaults: TestDefaults.make()
        )
    }

    @Test("Flag desligada: nada da análise existe, e o app é o de antes", .tags(.acceptance))
    func flagOff() {
        #expect(environment(flag: false) == nil)
    }

    @Test("Flag on in Dev: ready to ask for the permission, with the whole table")
    func flagOn() throws {
        let photo = try #require(environment(flag: true))

        #expect(!photo.sender.consent.isAllowed)
        #expect(photo.table.foods.count == 276)
        #expect(photo.timing == PhotoTiming())
    }

    @Test("Each problem has the ways out of the design", arguments: [
        (PhotoProblem.offline, PhotoProblem.WayOut.tryAgain, PhotoProblem.WayOut.list),
        (.slow, .tryAgain, .list),
        (.down, .tryAgain, .list),
        (.notFood, .anotherPhoto, .list),
        (.unclear, .anotherPhoto, .list),
        (.dayLimit, .list, .close),
        (.notAllowed, .allow, .list)
    ])
    func waysOut(problem: PhotoProblem, main: PhotoProblem.WayOut, other: PhotoProblem.WayOut) {
        #expect(problem.waysOut.main == main)
        #expect(problem.waysOut.other == other)
    }

    @Test("Every problem and its ways out have text in both languages", arguments: ["en", "pt-BR"])
    func problemTexts(language: String) throws {
        for problem in PhotoProblem.allCases {
            let keys = [problem.titleKey, problem.bodyKey, problem.waysOut.main.titleKey, problem.waysOut.other.titleKey]
            for key in keys {
                #expect(try CatalogText.value(key, language: language) != key, "\(key) has no \(language) text")
            }
        }
    }

    @Test("A permissão diz quem recebe, o que não vai junto e por quanto tempo pode ficar", .tags(.acceptance))
    func permissionText() throws {
        let portuguese = try CatalogText.value("photo.permission.body", language: "pt-BR")
        for part in ["internet", "Google (Gemini)", "Seu nome e suas medidas não vão junto", "local", "55 dias", "abuso"] {
            #expect(portuguese.contains(part), "\(part)")
        }
        let english = try CatalogText.value("photo.permission.body", language: "en")
        for part in ["internet", "Google (Gemini)", "Your name and measurements are not included", "location", "55 days"] {
            #expect(english.contains(part), "\(part)")
        }
    }

    @Test("Nenhum texto do caminho da foto fala de peso, balança ou gramas", .tags(.acceptance),
          arguments: ["en", "pt-BR"])
    func noWeight(language: String) throws {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let file = URL(fileURLWithPath: path).appendingPathComponent("Localizable.strings")
        let strings = try #require(NSDictionary(contentsOf: file) as? [String: Any])
        let texts = strings.filter { key, _ in
            key.hasPrefix("photo.") || (key.hasPrefix("camera.") && key.hasSuffix(".photo"))
                || key == "settings.about.analysis"
        }
        #expect(texts.count > 30)
        for (key, value) in texts {
            let text = "\(value)".lowercased()
            for word in ["peso", "balança", "grama", "weigh", "scale", "gram"] {
                #expect(!text.contains(word), "\(key)")
            }
        }
    }
}

@Suite("Photo · Search in the list")
struct FoodSearchTests {
    private let foods: [TableFood]

    init() throws {
        foods = try FoodTable.load().foods
    }

    @Test("Without a search, the whole list in alphabetical order")
    func everything() {
        let names = FoodSearch.results("  ", in: foods, language: .portuguese).map { $0.name(in: .portuguese) }

        #expect(names.count == 276)
        #expect(names == names.sorted { $0.localizedStandardCompare($1) == .orderedAscending })
    }

    @Test("Accents, capital letters and the order of the words do not matter", arguments: ["cafe preto", "PRETO Café"])
    func words(query: String) {
        let found = FoodSearch.results(query, in: foods, language: .portuguese)

        #expect(found.map(\.id).contains("coffee-black"))
        #expect(found.count < 10)
    }

    @Test("Nothing found is an empty list")
    func nothing() {
        #expect(FoodSearch.results("xyzw", in: foods, language: .english).isEmpty)
    }
}
