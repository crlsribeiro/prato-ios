import Core
import Foundation
import Testing
@testable import Prato

/// Flag, environment and catalog wiring of the Apple Health slice (RN1, RN19, 2a-10).
@MainActor
@Suite("Apple Health wiring")
struct HealthWiringTests {
    @Test("Flag desligada: no coordinator, so nothing is asked, written or deleted", .tags(.acceptance))
    func flagOffHasNoCoordinator() {
        let coordinator = AppComposition.makeHealthCoordinator(
            enabled: false,
            ledger: InMemoryMealRepository(),
            defaults: TestDefaults.make(),
            catalog: PlateTestCatalog.make()
        )

        #expect(coordinator == nil)
    }

    @Test("Flag on: the coordinator exists")
    func flagOnHasCoordinator() {
        let coordinator = AppComposition.makeHealthCoordinator(
            enabled: true,
            ledger: InMemoryMealRepository(),
            defaults: TestDefaults.make(),
            catalog: PlateTestCatalog.make()
        )

        #expect(coordinator != nil)
    }

    @Test("Diagnostics only in Dev and QA, and only with Apple Health on (RN19)", arguments: [
        (AppEnvironment.dev, true, true),
        (.qa, true, true),
        (.prod, true, false),
        (.dev, false, false)
    ])
    func diagnosticsVisibility(environment: AppEnvironment, healthOn: Bool, visible: Bool) {
        #expect(DiagnosticsSection.isVisible(environment: environment, healthEnabled: healthOn) == visible)
    }

    @Test("Food names for Apple Health come from the String Catalog, in order, unknown ids skipped")
    func foodNames() throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        let names = AppComposition.foodNames(
            for: ["rice", "beans-carioca", "unknown"],
            catalog: try BundledFoodCatalog.load(),
            bundle: bundle
        )

        // As the chips show them (design, microcopy): "Feijão", not the TACO description.
        #expect(names == ["Arroz", "Feijão"])
    }

    @Test("Diagnostics texts match the design in Portuguese", arguments: [
        ("settings.diagnostics", "Diagnóstico"),
        ("settings.diagnostics.granted", "Permissão concedida"),
        ("settings.diagnostics.denied", "Permissão negada"),
        ("settings.diagnostics.written", "Gravações ok"),
        ("settings.diagnostics.writeFailed", "Gravações com falha"),
        ("settings.diagnostics.deleted", "Apagadas no Apple Saúde"),
        ("settings.diagnostics.backfilled", "Completadas ao religar"),
        ("settings.diagnostics.pending", "Pendentes agora"),
        ("settings.diagnostics.footer", "Os contadores são só deste iPhone e não são enviados.")
    ])
    func diagnosticsStrings(key: String, expected: String) throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        #expect(bundle.localizedString(forKey: key, value: nil, table: "Localizable") == expected)
    }
}
