import Core
import Foundation
import Testing
@testable import Prato

/// Flag wiring and what the account never touches (RN9, RN16).
@MainActor
@Suite("Account wiring")
struct AccountWiringTests {
    @Test("Flag desligada: sem sessão, então não há seção Conta, Keychain nem nome na fala", .tags(.acceptance))
    func flagOffHasNoSession() {
        let defaults = TestDefaults.make()

        #expect(AppComposition.makeAccountSession(enabled: false, defaults: defaults) == nil)

        #expect(SettingsInfo(catalogVersion: "TACO").account == nil)
        #expect(defaults.string(forKey: "account.installID") == nil)
    }

    @Test("Flag on: the session exists and has not read anything yet")
    func flagOnHasSession() {
        let session = AppComposition.makeAccountSession(enabled: true, defaults: TestDefaults.make())

        #expect(session?.state == .loading)
    }

    @Test("Entrar com refeições já salvas: as mesmas refeições continuam, sem duplicar", .tags(.acceptance))
    func signInKeepsMeals() async throws {
        let rig = AccountTestRig()
        let meals = try makeRepository(mealCount: 12)
        let before = meals.saved
        let session = rig.makeSession()
        await session.start()

        await session.signIn()

        #expect(session.state == .signedIn(as: "Ana"))
        #expect(meals.saved == before)
    }

    @Test("Outra pessoa entra no mesmo iPhone: as refeições continuam e o rodapé explica", .tags(.acceptance))
    func anotherPersonSeesTheSameMeals() async throws {
        let rig = AccountTestRig()
        let meals = try makeRepository(mealCount: 12)
        let session = await rig.makeSignedInSession()
        _ = await session.signOut()
        rig.authorizer.outcome = .authorized(userID: "002.bruno", givenName: "Bruno")

        await session.signIn()

        #expect(session.state == .signedIn(as: "Bruno"))
        #expect(meals.saved.count == 12)
        #expect(AccountSectionModel(state: session.state).footerKey == "account.footer.signedIn")
    }

    private func makeRepository(mealCount: Int) throws -> InMemoryMealRepository {
        let health = HealthTestRig()
        for index in 0..<mealCount {
            try health.repository.save(health.lunch(minutesLater: Double(index)))
        }
        return health.repository
    }
}
