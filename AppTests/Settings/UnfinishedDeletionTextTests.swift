import Core
import Foundation
import Testing
@testable import Prato

/// The question at launch says what "Terminar de apagar" deletes, and nothing that may be false.
@MainActor
@Suite("Settings · Unfinished deletion, texts")
struct UnfinishedDeletionTextTests {
    private let rig: DeletionTestRig

    init() throws {
        rig = try DeletionTestRig()
    }

    private func question(dailyGoal: Bool = true) async throws -> (portuguese: String, english: String) {
        let keys = await rig.relaunch(dailyGoal: dailyGoal).unfinished.messageKeys
        #expect(!keys.isEmpty)
        return (
            try keys.map { try CatalogText.value($0, language: "pt-BR") }.joined(separator: " "),
            try keys.map { try CatalogText.value($0, language: "en") }.joined(separator: " ")
        )
    }

    @Test("Only the account: the account and the answers leave, the meals stay", .tags(.acceptance, .regression))
    func onlyAccount() async throws {
        try await rig.closeApp(after: .markedOnly, asking: .account)

        let text = try await question()

        #expect(text.portuguese == "“Terminar de apagar” tira deste iPhone sua conta e suas respostas. "
            + "Suas refeições ficam.")
        #expect(text.english == "“Finish Deleting” removes your account and answers from this iPhone. "
            + "Your meals stay.")
    }

    @Test("The meals failed, the person signed in again and saved others: they are in the question",
          .tags(.acceptance, .regression))
    func mealsSavedAfterwards() async throws {
        try await rig.closeApp(after: .accountGone, asking: .accountAndMeals)
        rig.account.store.item = StoredAccount(
            userID: AccountTestRig.userID, name: "Ana", installID: rig.account.preferences.installID
        )
        try await rig.saveMeals(1)

        let text = try await question()

        #expect(text.portuguese == "“Terminar de apagar” tira deste iPhone sua conta, suas respostas e todas as "
            + "suas refeições, inclusive as salvas depois da primeira tentativa. Não dá para desfazer. "
            + "O Prato também apaga o que gravou no Apple Saúde, se tiver permissão.")
        #expect(text.english == "“Finish Deleting” removes your account, your answers and all your meals from this "
            + "iPhone, including any saved after the first try. This can't be undone. "
            + "Prato also deletes what it saved to Apple Health, if it has permission.")
    }

    @Test("Without permission in Apple Health, the condition is in the text")
    func healthNeedsPermission() async throws {
        try await rig.closeApp(after: .accountGone, asking: .accountAndMeals)
        rig.health.store.currentAccess = .denied

        #expect(await rig.relaunch().unfinished.messageKeys == [
            "account.unfinished.accountAndMeals.goal", "account.unfinished.health"
        ])
        #expect(try CatalogText.value("account.unfinished.health", language: "pt-BR").contains("se tiver permissão"))
        #expect(try CatalogText.value("account.unfinished.health", language: "en").contains("if it has permission"))
    }

    @Test("Apple Health is only in the question when meals are there to leave it")
    func withoutMealsInHealth() async throws {
        try await rig.closeApp(after: .mealsGone, asking: .accountAndMeals)

        #expect(await rig.relaunch().unfinished.messageKeys == ["account.unfinished.accountAndMeals.goal"])
    }

    @Test("Without answers, it does not mention them", arguments: [
        (DeletionScope.account, "account.unfinished.account"),
        (.accountAndMeals, "account.unfinished.accountAndMeals")
    ])
    func withoutAnswers(scope: DeletionScope, key: String) async throws {
        rig.marker.scope = scope

        for dailyGoal in [true, false] {
            #expect(await rig.relaunch(dailyGoal: dailyGoal).unfinished.messageKeys == [key])
        }
        #expect(try !CatalogText.value(key, language: "pt-BR").contains("respostas"))
        #expect(try !CatalogText.value(key, language: "en").contains("answers"))
    }

    @Test("Flag off, with answers from when it was on: they leave too, so they are in the question")
    func oldAnswers() async throws {
        try await rig.closeApp(after: .markedOnly, asking: .account)

        #expect(await rig.relaunch(dailyGoal: false).unfinished.messageKeys == ["account.unfinished.account.goal"])
    }

    @Test("The app may not have closed: no text says that it did", arguments: ["pt-BR", "en"])
    func neverSaysItClosed(language: String) throws {
        for key in ["title", "account", "account.goal", "accountAndMeals", "accountAndMeals.goal"] {
            let text = try CatalogText.value("account.unfinished.\(key)", language: language)
            #expect(!text.contains("fechou") && !text.contains("closed"))
        }
    }
}
