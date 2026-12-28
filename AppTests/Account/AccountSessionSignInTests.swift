import Core
import Foundation
import Testing
@testable import Prato

/// Entering: what the session does with each answer of Apple and of the Keychain.
@MainActor
@Suite("Account session · Sign in")
struct AccountSessionSignInTests {
    private let rig = AccountTestRig()

    @Test("Entrar com o nome: a sessão fica ativa e guardada neste iPhone", .tags(.acceptance))
    func signInWithName() async {
        let session = rig.makeSession()
        await session.start()
        #expect(session.state == .signedOut)
        #expect(session.needsEntry)

        await session.signIn()

        #expect(session.state == .signedIn(as: "Ana"))
        #expect(!session.needsEntry)
        #expect(rig.store.item == StoredAccount(
            userID: AccountTestRig.userID, name: "Ana", installID: rig.preferences.installID
        ))
        #expect(rig.preferences.counters == LoginCounters(signedIn: 1))
    }

    @Test("O nome não vem: o login vale do mesmo jeito, sem nome", .tags(.acceptance), arguments: [nil, "", "  "])
    func signInWithoutName(givenName: String?) async {
        rig.authorizer.outcome = .authorized(userID: AccountTestRig.userID, givenName: givenName)
        let session = rig.makeSession()
        await session.start()

        await session.signIn()

        #expect(session.state == .signedIn(as: nil))
        #expect(rig.store.item?.name == nil)
    }

    @Test("Cancelar volta ao começo, sem erro e sem decidir", .tags(.acceptance))
    func cancelIsNotAnError() async {
        rig.authorizer.outcome = .canceled
        let session = rig.makeSession()
        await session.start()

        await session.signIn()

        #expect(session.state == .signedOut)
        #expect(session.needsEntry)
        #expect(rig.preferences.counters == LoginCounters(canceled: 1))
    }

    @Test("Sem internet ao entrar: erro próprio, e tentar de novo funciona", .tags(.acceptance))
    func offline() async {
        rig.online = false
        rig.authorizer.outcome = .failed
        let session = rig.makeSession()
        await session.start()

        await session.signIn()
        #expect(session.state == .failed(.offline))
        #expect(rig.preferences.counters == LoginCounters(failed: 1))

        rig.authorizer.outcome = .authorized(userID: AccountTestRig.userID, givenName: "Ana")
        await session.signIn()
        #expect(session.state == .signedIn(as: "Ana"))
    }

    @Test("With internet, a failure points to the Apple Account")
    func appleFailure() async {
        rig.authorizer.outcome = .failed
        let session = rig.makeSession()
        await session.start()

        await session.signIn()

        #expect(session.state == .failed(.apple))
    }

    @Test("While Apple answers the state is signing in, and a second tap does not ask again")
    func signingIn() async {
        let session = rig.makeSession()
        await session.start()
        var stateMeanwhile: AccountState?
        rig.authorizer.onSignIn = {
            stateMeanwhile = session.state
            await session.signIn()
        }

        await session.signIn()

        #expect(stateMeanwhile == .signingIn)
        #expect(rig.authorizer.signInCalls == 1)
        #expect(session.state == .signedIn(as: "Ana"))
    }

    @Test("Already signed in: asking again does nothing")
    func alreadySignedIn() async {
        let session = await rig.makeSignedInSession()

        await session.signIn()

        #expect(rig.authorizer.signInCalls == 0)
    }

    // MARK: The name only comes once (L8)

    @Test("Not saved: trying again only saves, without going back to Apple")
    func notSavedKeepsCredential() async {
        rig.store.failsToSave = true
        let session = rig.makeSession()
        await session.start()

        await session.signIn()
        #expect(session.state == .failed(.notSaved))
        #expect(session.needsEntry)

        rig.store.failsToSave = false
        await session.signIn()

        #expect(session.state == .signedIn(as: "Ana"))
        #expect(rig.authorizer.signInCalls == 1)
        #expect(rig.store.saveCalls == 2)
        #expect(rig.preferences.counters == LoginCounters(signedIn: 1, failed: 1))
    }

    @Test("Not saved, then without an account: the credential is dropped")
    func notSavedThenSkip() async {
        rig.store.failsToSave = true
        let session = rig.makeSession()
        await session.start()
        await session.signIn()

        session.continueWithoutAccount()
        #expect(session.state == .signedOut)

        rig.store.failsToSave = false
        await session.signIn()
        #expect(rig.authorizer.signInCalls == 2)
    }

    // MARK: Continue without an account

    @Test("Continuar sem conta decide e não volta a perguntar", .tags(.acceptance))
    func continueWithoutAccount() async {
        let session = rig.makeSession()
        await session.start()

        session.continueWithoutAccount()

        #expect(session.state == .signedOut)
        #expect(!session.needsEntry)
        #expect(!rig.makeSession().needsEntry)
        #expect(rig.preferences.counters == LoginCounters(skipped: 1))
    }

    @Test("Continuing without an account while Apple answers cancels; the late answer is ignored")
    func skipWhileSigningIn() async {
        let session = rig.makeSession()
        await session.start()
        rig.authorizer.onSignIn = { session.continueWithoutAccount() }

        await session.signIn()

        #expect(rig.authorizer.cancelCalls == 1)
        #expect(session.state == .signedOut)
        #expect(rig.store.item == nil)
        #expect(rig.preferences.counters == LoginCounters(skipped: 1))
    }

    @Test("Continuing without an account while the account is being saved leaves nothing behind")
    func skipWhileSaving() async {
        let session = rig.makeSession()
        await session.start()
        rig.store.onSave = { session.continueWithoutAccount() }

        await session.signIn()
        await session.cleanup?.value

        #expect(session.state == .signedOut)
        #expect(rig.store.item == nil)
    }
}
