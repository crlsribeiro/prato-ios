import Core
import Foundation
import Testing
@testable import Prato

private let everything = HealthAccess.authorized(Set(HealthNutrient.allCases))

/// One row of the design table: what the section shows for an access.
struct ExpectedHealthStatus: Sendable, CustomTestStringConvertible {
    let access: HealthAccess
    let status: HealthStatus
    let icon: String
    let statusKey: String
    let footerKey: String
    let action: HealthStatus.Action

    var testDescription: String { "\(status)" }
}

/// The "Apple Saúde" section of Settings (slice 2b, RN17): five states, the button of each and the texts.
@MainActor
@Suite("Settings · Apple Health status")
struct HealthStatusSectionTests {
    // MARK: State by access

    @Test("Each access has its icon, status, footer and button", arguments: [
        ExpectedHealthStatus(
            access: everything, status: .on, icon: "heart.fill",
            statusKey: "settings.health.on", footerKey: "settings.health.onFooter", action: .none
        ),
        ExpectedHealthStatus(
            access: .authorized([.energy, .fat]), status: .partial, icon: "heart.fill",
            statusKey: "settings.health.partial", footerKey: "settings.health.partialFooter", action: .openSettings
        ),
        ExpectedHealthStatus(
            access: .denied, status: .off, icon: "heart.slash",
            statusKey: "settings.health.off", footerKey: "settings.health.offFooter", action: .openSettings
        ),
        ExpectedHealthStatus(
            access: .notDetermined, status: .notAsked, icon: "heart",
            statusKey: "settings.health.off", footerKey: "settings.health.notAskedFooter", action: .turnOn
        ),
        ExpectedHealthStatus(
            access: .unavailable, status: .unavailable, icon: "heart.slash",
            statusKey: "settings.health.unavailable", footerKey: "settings.health.unavailableBody", action: .none
        )
    ])
    func stateByAccess(expected: ExpectedHealthStatus) {
        let model = HealthStatusModel(access: expected.access, pendingCount: 0)

        #expect(model.status == expected.status)
        #expect(model.iconName == expected.icon)
        #expect(model.statusKey == expected.statusKey)
        #expect(model.footerKey == expected.footerKey)
        #expect(model.action == expected.action)
    }

    @Test("Only on (or partly on) shows the heart in pink and the status in accent")
    func colors() {
        #expect(HealthStatusModel(access: everything, pendingCount: 0).iconIsHealth)
        #expect(HealthStatusModel(access: everything, pendingCount: 0).statusIsAccent)
        #expect(HealthStatusModel(access: .authorized([.energy]), pendingCount: 0).iconIsHealth)
        #expect(!HealthStatusModel(access: .authorized([.energy]), pendingCount: 0).statusIsAccent)
        for access in [HealthAccess.denied, .notDetermined, .unavailable] {
            #expect(!HealthStatusModel(access: access, pendingCount: 0).iconIsHealth)
            #expect(!HealthStatusModel(access: access, pendingCount: 0).statusIsAccent)
        }
    }

    @Test("On with meals waiting adds the pending line; off never does", arguments: [
        (everything, 2, 2),
        (everything, 0, nil),
        (.authorized([.energy]), 1, 1),
        (.denied, 3, nil),
        (.notDetermined, 1, nil)
    ])
    func pendingLine(access: HealthAccess, pending: Int, shown: Int?) {
        #expect(HealthStatusModel(access: access, pendingCount: pending).pendingLine == shown)
    }

    @Test("Status em Ajustes: denied shows \"Desligado\" and \"Abrir Ajustes do iPhone\"", .tags(.acceptance))
    func deniedInSettings() async throws {
        // Dado
        let rig = HealthTestRig(access: .denied)
        let coordinator = rig.makeCoordinator()

        // Quando
        let model = await coordinator.settingsStatus()

        // Então
        #expect(model.status == .off)
        #expect(model.action == .openSettings)
        #expect(try portuguese(model.statusKey) == "Desligado")
        #expect(try portuguese("settings.health.openSettings") == "Abrir Ajustes do iPhone")
    }

    @Test("The status counts the meals waiting right now")
    func statusCountsPending() async throws {
        let rig = HealthTestRig()
        let lunch = rig.lunch()
        try rig.repository.save(lunch)
        try rig.repository.setHealthSync(.pending, for: lunch.id, at: rig.clock.now)

        let model = await rig.makeCoordinator().settingsStatus()

        #expect(model.status == .on)
        #expect(model.pendingLine == 1)
    }

    // MARK: "Ligar Apple Saúde"

    @Test("\"Ligar Apple Saúde\" asks once; a second tap does not ask again (RN3)")
    func turnOnAsksOnce() async {
        let rig = HealthTestRig(access: .notDetermined, afterRequest: everything)
        let coordinator = rig.makeCoordinator()

        let first = await coordinator.turnOnFromSettings()
        let second = await coordinator.turnOnFromSettings()

        #expect(rig.store.requestCount == 1)
        #expect(first.status == .on)
        #expect(second.status == .on)
        #expect(rig.preferences.counters.granted == 1)
    }

    @Test("Turned on from Settings: a meal left pending (app closed with the sheet open) goes now")
    func turnOnWritesPending() async throws {
        let rig = HealthTestRig(access: .notDetermined, afterRequest: everything)
        let lunch = rig.lunch()
        try rig.repository.save(lunch)
        try rig.repository.setHealthSync(.pending, for: lunch.id, at: rig.clock.now)

        let model = await rig.makeCoordinator().turnOnFromSettings()

        #expect(rig.store.meals[lunch.id] != nil)
        #expect(model.pendingLine == nil)
    }

    @Test("Said no in the sheet from Settings: off, counted as denied, never asked again")
    func turnOnDenied() async {
        let rig = HealthTestRig(access: .notDetermined, afterRequest: .denied)
        let coordinator = rig.makeCoordinator()

        let model = await coordinator.turnOnFromSettings()
        _ = await coordinator.turnOnFromSettings()

        #expect(model.status == .off)
        #expect(model.action == .openSettings)
        #expect(rig.store.requestCount == 1)
        #expect(rig.preferences.counters.denied == 1)
    }

    @Test("Already answered or unavailable: the button never shows the system sheet", arguments: [
        everything, HealthAccess.denied, .unavailable, .authorized([.protein])
    ])
    func turnOnNeverAsksWhenAnswered(access: HealthAccess) async {
        let rig = HealthTestRig(access: access)

        _ = await rig.makeCoordinator().turnOnFromSettings()

        #expect(rig.store.requestCount == 0)
    }

    @Test("Flag desligada: Settings has no Apple Health section", .tags(.acceptance))
    func flagOff() {
        #expect(!HealthStatusSection.isVisible(health: nil))
        #expect(HealthStatusSection.isVisible(health: HealthTestRig().makeCoordinator()))
    }

    // MARK: Texts

    @Test("Portuguese texts match the design", arguments: [
        ("settings.health", "Apple Saúde"),
        ("settings.health.on", "Ligado"),
        ("settings.health.partial", "Ligado em parte"),
        ("settings.health.off", "Desligado"),
        ("settings.health.unavailable", "Não disponível"),
        (
            "settings.health.onFooter",
            "O Prato grava calorias, proteína, carboidratos e gordura de cada refeição, "
                + "5 segundos depois de você confirmar."
        ),
        (
            "settings.health.partialFooter",
            "Só alguns itens estão ligados. Para mandar tudo, ligue os 4 em Ajustes do iPhone > "
                + "Privacidade e Segurança > Saúde > Prato."
        ),
        (
            "settings.health.offFooter",
            "Para ligar: Ajustes do iPhone > Privacidade e Segurança > Saúde > Prato. "
                + "O que já foi gravado continua no Apple Saúde."
        ),
        ("settings.health.notAskedFooter", "O Prato pede acesso quando você salvar a primeira refeição."),
        ("settings.health.unavailableBody", "O Apple Saúde não está disponível neste iPhone."),
        ("settings.health.openSettings", "Abrir Ajustes do iPhone"),
        ("settings.health.openSettings.hint", "Abre os Ajustes do iPhone."),
        ("settings.health.turnOn", "Ligar Apple Saúde")
    ])
    func portugueseTexts(key: String, expected: String) throws {
        #expect(try portuguese(key) == expected)
    }

    @Test("Pending line in Portuguese, singular and plural", arguments: [
        (1, "1 refeição esperando para ir ao Apple Saúde."),
        (3, "3 refeições esperando para ir ao Apple Saúde.")
    ])
    func pendingText(count: Int, expected: String) throws {
        let format = try portuguese("settings.health.pending %lld")

        #expect(String(format: format, locale: Locale(identifier: "pt_BR"), count) == expected)
    }

    private func portuguese(_ key: String) throws -> String {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        return bundle.localizedString(forKey: key, value: nil, table: "Localizable")
    }
}
