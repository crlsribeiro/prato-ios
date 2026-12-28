import Core
import Foundation
import Testing
@testable import Prato

/// The entry comes before the camera only once (RN2). Session, router and screen model together.
@MainActor
@Suite("Login · First screen")
struct LoginEntryTests {
    private let rig = AccountTestRig()
    private let plate = PlateTestRig()
    private let day = TodayTestRig()

    private func makeRouter(_ account: AccountSession?) -> AppRouter {
        let plate = plate
        return AppRouter(
            camera: CameraViewModel(camera: FakeCamera()),
            today: day.makeViewModel(),
            account: account,
            makePlate: { _ in plate.makeViewModel() }
        )
    }

    @Test("Entrar na primeira abertura: entrada, câmera e o nome em Ajustes", .tags(.acceptance))
    func signIn() async {
        let session = rig.makeSession()
        let router = makeRouter(session)
        #expect(router.screen == .login)

        await session.signIn()
        #expect(LoginScreenModel(state: session.state).phase == .welcome(name: "Ana"))
        router.loginFinished()

        #expect(router.screen == .camera)
        #expect(AccountSectionModel(state: session.state).content == .signedIn(name: "Ana"))
    }

    @Test("Continuar sem conta: câmera agora e nas próximas aberturas", .tags(.acceptance))
    func continueWithoutAccount() {
        let session = rig.makeSession()
        let router = makeRouter(session)

        session.continueWithoutAccount()
        router.loginFinished()

        #expect(router.screen == .camera)
        #expect(makeRouter(rig.makeSession()).screen == .camera)
        #expect(rig.authorizer.signInCalls == 0)
    }

    @Test("Fechar o app sem decidir: a entrada volta", .tags(.acceptance))
    func closeWithoutDeciding() async {
        let session = rig.makeSession()
        #expect(makeRouter(session).screen == .login)
        await session.start()

        #expect(makeRouter(rig.makeSession()).screen == .login)
    }

    @Test("O nome não vem: entra do mesmo jeito, sem nome", .tags(.acceptance))
    func noName() async {
        rig.authorizer.outcome = .authorized(userID: AccountTestRig.userID, givenName: nil)
        let session = rig.makeSession()

        await session.signIn()

        #expect(LoginScreenModel(state: session.state).phase == .welcome(name: nil))
        #expect(AccountSectionModel(state: session.state).content == .signedIn(name: nil))
        #expect(session.takeNameForAutomaticSpeech() == nil)
    }

    @Test("Cancelar volta à entrada, sem mensagem e com os botões prontos", .tags(.acceptance))
    func cancel() async {
        rig.authorizer.outcome = .canceled
        let session = rig.makeSession()

        await session.signIn()

        let model = LoginScreenModel(state: session.state)
        #expect(model.phase == .ready)
        #expect(model.failure == nil)
        #expect(model.acceptsSignIn)
        #expect(session.needsEntry)
    }

    @Test("Sem internet ao entrar: mensagem, tentar de novo ou continuar sem conta", .tags(.acceptance))
    func offline() async {
        rig.authorizer.outcome = .failed
        rig.online = false
        let session = rig.makeSession()
        let router = makeRouter(session)

        await session.signIn()

        let model = LoginScreenModel(state: session.state)
        #expect(model.failure == .offline)
        #expect(model.acceptsSignIn)
        #expect(router.screen == .login)

        session.continueWithoutAccount()
        router.loginFinished()
        #expect(router.screen == .camera)
    }

    @Test("Reinstalar o app: a entrada aparece, sem sessão", .tags(.acceptance))
    func reinstall() async {
        rig.store.item = StoredAccount(userID: AccountTestRig.userID, name: "Ana", installID: UUID())
        let session = rig.makeSession()
        let router = makeRouter(session)

        await session.start()

        #expect(router.screen == .login)
        #expect(LoginScreenModel(state: session.state).phase == .ready)
    }

    @Test("Flag desligada: direto para a câmera", .tags(.acceptance))
    func flagOff() {
        #expect(makeRouter(nil).screen == .camera)
    }

    @Test("Finishing the login twice does not take the person out of another screen")
    func finishTwice() {
        let router = makeRouter(rig.makeSession())
        router.loginFinished()
        router.openToday()

        router.loginFinished()

        #expect(router.screen == .today)
    }

    @Test("Each time the entry is on screen counts")
    func countsSeen() {
        let session = rig.makeSession()

        session.entryShown()
        session.entryShown()

        #expect(rig.preferences.counters == LoginCounters(seen: 2))
    }
}
