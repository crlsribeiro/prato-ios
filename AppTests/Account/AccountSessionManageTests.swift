import Core
import Foundation
import Testing
@testable import Prato

/// With an account: sign out, delete, choose the name and the first speech of the day.
@MainActor
@Suite("Account session · Manage")
struct AccountSessionManageTests {
    private let rig = AccountTestRig()

    // MARK: Leaving

    @Test("Sair remove nome e identificador; a entrada volta", .tags(.acceptance))
    func signOut() async {
        let session = await rig.makeSignedInSession()

        #expect(await session.signOut())

        #expect(session.state == .signedOut)
        #expect(rig.store.item == nil)
        #expect(session.needsEntry)
        #expect(!rig.preferences.entryDecided)
        #expect(!session.showsEndedNotice)
        #expect(rig.preferences.counters == LoginCounters(signedOut: 1))
    }

    @Test("Apagar só a conta funciona sem internet", .tags(.acceptance))
    func deleteAccount() async {
        rig.online = false
        let session = await rig.makeSignedInSession()

        #expect(await session.deleteAccount())

        #expect(session.state == .signedOut)
        #expect(rig.store.item == nil)
        #expect(rig.preferences.counters == LoginCounters(deleted: 1))
    }

    @Test("When the Keychain does not delete, nothing changes and it can be tried again")
    func failedRemoval() async {
        let session = await rig.makeSignedInSession()
        rig.store.failsToDelete = true

        #expect(await session.signOut() == false)
        #expect(await session.deleteAccount() == false)

        #expect(session.state == .signedIn(as: "Ana"))
        #expect(rig.store.item != nil)
        #expect(rig.preferences.counters == LoginCounters())

        rig.store.failsToDelete = false
        #expect(await session.signOut())
    }

    @Test("After signing out, a new launch has no session")
    func signOutSurvivesRelaunch() async {
        let session = await rig.makeSignedInSession()
        _ = await session.signOut()

        let nextLaunch = rig.makeSession()
        await nextLaunch.start()

        #expect(nextLaunch.state == .signedOut)
    }

    @Test("Another person can sign in on the same iPhone")
    func anotherPerson() async {
        let session = await rig.makeSignedInSession()
        _ = await session.signOut()
        rig.authorizer.outcome = .authorized(userID: "002.bruno", givenName: "Bruno")

        await session.signIn()

        #expect(session.state == .signedIn(as: "Bruno"))
        #expect(rig.store.item?.userID == "002.bruno")
    }

    // MARK: Name (RN17)

    @Test("The new name is cleaned and saved", arguments: [("  Aninha ", "Aninha"), ("", nil), ("   ", nil)])
    func rename(raw: String, expected: String?) async {
        let session = await rig.makeSignedInSession()

        #expect(await session.rename(to: raw))

        #expect(session.state == .signedIn(as: expected))
        #expect(rig.store.item?.name == expected)
        #expect(rig.store.item?.userID == AccountTestRig.userID)
        #expect(rig.store.item?.installID == rig.preferences.installID)
    }

    @Test("When the new name cannot be saved, the old one stays")
    func renameFails() async {
        let session = await rig.makeSignedInSession()
        rig.store.failsToSave = true

        #expect(await session.rename(to: "Aninha") == false)

        #expect(session.state == .signedIn(as: "Ana"))
        #expect(rig.store.item?.name == "Ana")
    }

    @Test("Without a session there is no name to change")
    func renameWithoutSession() async {
        let session = rig.makeSession()
        await session.start()

        #expect(await session.rename(to: "Ana") == false)
        #expect(rig.store.saveCalls == 0)
    }

    // MARK: First speech of the day (RN6)

    @Test("Só a primeira fala automática do dia leva o nome", .tags(.acceptance))
    func nameOncePerDay() async {
        let session = await rig.makeSignedInSession()

        #expect(session.takeNameForAutomaticSpeech() == "Ana")
        #expect(session.takeNameForAutomaticSpeech() == nil)

        rig.clock.advance(by: 24 * 60 * 60)
        #expect(session.takeNameForAutomaticSpeech() == "Ana")
    }

    @Test("A speech without an account also uses the day (L10)")
    func speechWithoutSessionUsesTheDay() async {
        let session = rig.makeSession()
        await session.start()
        #expect(session.takeNameForAutomaticSpeech() == nil)

        await session.signIn()

        #expect(session.takeNameForAutomaticSpeech() == nil)
    }

    @Test("Without a name the speech stays as today")
    func noNameToSpeak() async {
        let session = await rig.makeSignedInSession(name: nil)

        #expect(session.takeNameForAutomaticSpeech() == nil)
    }
}
