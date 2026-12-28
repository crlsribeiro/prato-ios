import Core
import Foundation
import Testing
@testable import Prato

/// Launch, return from the background, reinstall and access removed by Apple.
@MainActor
@Suite("Account session · Launch")
struct AccountSessionLaunchTests {
    private let rig = AccountTestRig()

    @Test("Sem internet já com conta: a sessão continua", .tags(.acceptance))
    func offlineKeepsSession() async {
        rig.online = false
        rig.authorizer.status = .unverifiable

        let session = await rig.makeSignedInSession()

        #expect(session.state == .signedIn(as: "Ana"))
        #expect(!session.showsEndedNotice)
        #expect(rig.store.item != nil)
    }

    @Test("Before reading the Keychain the state is loading, but the entry is already decided")
    func entryIsSynchronous() {
        #expect(rig.makeSession().state == .loading)
        #expect(rig.makeSession().needsEntry)

        rig.preferences.entryDecided = true

        #expect(!rig.makeSession().needsEntry)
    }

    @Test("Reinstalar o app: o item antigo do Keychain não vira sessão e é apagado", .tags(.acceptance))
    func reinstall() async {
        rig.store.item = StoredAccount(userID: AccountTestRig.userID, name: "Ana", installID: UUID())
        let session = rig.makeSession()

        await session.start()
        await session.cleanup?.value

        #expect(session.state == .signedOut)
        #expect(session.needsEntry)
        #expect(rig.store.item == nil)
        #expect(!session.showsEndedNotice)
        #expect(rig.authorizer.checkedUserIDs.isEmpty)
    }

    @Test("A sign in right after a reinstall is not deleted by the cleanup")
    func reinstallThenSignIn() async {
        rig.store.item = StoredAccount(userID: "000.old", name: "Bruno", installID: UUID())
        let session = rig.makeSession()

        await session.start()
        await session.signIn()

        #expect(session.state == .signedIn(as: "Ana"))
        #expect(rig.store.item?.userID == AccountTestRig.userID)
    }

    @Test("A Keychain that cannot be read is not \"signed out\": it tries again on the next activation")
    func unreadableKeychain() async {
        rig.store.item = StoredAccount(
            userID: AccountTestRig.userID, name: "Ana", installID: rig.preferences.installID
        )
        rig.store.failsToLoad = true
        let session = rig.makeSession()

        await session.start()
        #expect(session.state == .loading)
        #expect(rig.store.deleteCalls == 0)

        rig.store.failsToLoad = false
        await session.appBecameActive()
        #expect(session.state == .signedIn(as: "Ana"))
    }

    @Test("Signing in while the Keychain is being read: the late read is dropped")
    func signInWhileLoading() async {
        rig.store.item = StoredAccount(userID: "000.old", name: "Bruno", installID: rig.preferences.installID)
        let session = rig.makeSession()
        rig.store.onLoad = { await session.signIn() }

        await session.start()

        #expect(session.state == .signedIn(as: "Ana"))
        #expect(rig.store.item?.userID == AccountTestRig.userID)
    }

    // MARK: Access removed in the Apple Account (RN13)

    @Test("Revoked at launch: the session ends once, with a notice, and the item goes away")
    func revokedAtLaunch() async {
        rig.authorizer.status = .revoked

        let session = await rig.makeSignedInSession()
        await session.cleanup?.value

        #expect(session.state == .signedOut)
        #expect(session.showsEndedNotice)
        #expect(rig.store.item == nil)
        #expect(!session.needsEntry)

        session.dismissEndedNotice()
        #expect(!session.showsEndedNotice)
    }

    @Test("Revoked on return from the background")
    func revokedOnReturn() async {
        let session = await rig.makeSignedInSession()
        rig.authorizer.status = .revoked

        await session.appBecameActive()

        #expect(session.state == .signedOut)
        #expect(rig.authorizer.checkedUserIDs == [AccountTestRig.userID, AccountTestRig.userID])
    }

    @Test("Not found or without an answer: the session stays", arguments: [
        AppleCredentialStatus.notFound, .unverifiable, .authorized
    ])
    func notSureKeepsSession(status: AppleCredentialStatus) async {
        rig.authorizer.status = status

        let session = await rig.makeSignedInSession()

        #expect(session.state == .signedIn(as: "Ana"))
        #expect(!session.showsEndedNotice)
    }

    @Test("Revoked but the Keychain does not delete: the old item never becomes a session again")
    func revokedWithFailedDeletion() async {
        rig.authorizer.status = .revoked
        rig.store.failsToDelete = true
        let session = await rig.makeSignedInSession()
        await session.cleanup?.value
        #expect(session.state == .signedOut)
        #expect(rig.store.item != nil)

        rig.store.failsToDelete = false
        let nextLaunch = rig.makeSession()
        await nextLaunch.start()
        await nextLaunch.cleanup?.value

        #expect(nextLaunch.state == .signedOut)
        #expect(rig.store.item == nil)
    }

    @Test("The answer about an old account does not end the new session")
    func checkForOldAccount() async {
        let session = await rig.makeSignedInSession()
        rig.authorizer.status = .revoked
        rig.authorizer.outcome = .authorized(userID: "002.bruno", givenName: "Bruno")
        rig.authorizer.onStatus = {
            _ = await session.signOut()
            await session.signIn()
        }

        await session.appBecameActive()

        #expect(session.state == .signedIn(as: "Bruno"))
        #expect(!session.showsEndedNotice)
    }
}
