import Core
import Foundation
import Testing
@testable import Prato

@MainActor
@Suite("Photo · Permission, wait and problems")
struct PhotoPlateWaitTests {
    // MARK: Permission

    @Test("A primeira foto pede permissão; “Agora não” não envia nada", .tags(.acceptance))
    func refuses() async throws {
        let rig = try PhotoTestRig(allowed: false)
        let analyzer = SpyAnalyzer([])
        let viewModel = rig.makeViewModel(analyzer)

        viewModel.start()
        #expect(viewModel.phase == .asking)

        viewModel.refuseSending()
        #expect(viewModel.phase == .problem(.notAllowed))
        #expect(!rig.consent.isAllowed)
        #expect(await analyzer.sent.isEmpty)
    }

    @Test("Depois de permitir, esta foto e as próximas vão direto", .tags(.acceptance))
    func allows() async throws {
        let rig = try PhotoTestRig(allowed: false)
        let answer = try await rig.answer(.food)
        let analyzer = SpyAnalyzer([.success(answer), .success(answer)])
        let first = rig.makeViewModel(analyzer)

        first.start()
        first.allowSending()
        await first.untilNotWaiting()
        #expect(first.phase == .result)

        let second = rig.makeViewModel(analyzer)
        #expect(second.phase == .waiting(.looking))
        second.start()
        await second.untilNotWaiting()
        #expect(second.phase == .result)
        #expect(await analyzer.sent.count == 2)
    }

    @Test("The screen appearing twice sends the photo once")
    func startsOnce() async throws {
        let rig = try PhotoTestRig()
        let analyzer = SpyAnalyzer([.success(try await rig.answer(.food))])
        let viewModel = rig.makeViewModel(analyzer)

        viewModel.start()
        viewModel.start()
        await viewModel.untilNotWaiting()
        viewModel.start()

        #expect(viewModel.phase == .result)
        #expect(await analyzer.sent.count == 1)
    }

    // MARK: Wait

    @Test("The text changes with the time")
    func waitTexts() async throws {
        let rig = try PhotoTestRig()
        rig.timing.searching = .milliseconds(5)
        let viewModel = rig.makeViewModel(SpyAnalyzer([]))
        #expect(viewModel.phase == .waiting(.looking))
        viewModel.start()
        await viewModel.until { $0 == .waiting(.searching) }
        #expect(viewModel.phase == .waiting(.searching))
        viewModel.cancel()

        rig.timing.slow = .milliseconds(10)
        let slow = rig.makeViewModel(SpyAnalyzer([]))
        slow.start()
        await slow.until { $0 == .waiting(.slow) }
        #expect(slow.phase == .waiting(.slow))
        slow.cancel()
    }

    @Test("The times are the ones of the design")
    func times() {
        #expect(PhotoTiming() == PhotoTiming(searching: .seconds(4), slow: .seconds(8), limit: .seconds(20)))
    }

    @Test("Demorou demais: vira erro, a foto fica e “Tentar de novo” envia outra vez", .tags(.acceptance))
    func tooSlow() async throws {
        let rig = try PhotoTestRig()
        rig.timing = PhotoTiming(searching: .milliseconds(1), slow: .milliseconds(2), limit: .milliseconds(5))
        let analyzer = SpyAnalyzer([])
        let viewModel = rig.makeViewModel(analyzer)

        viewModel.start()
        await viewModel.untilNotWaiting()
        #expect(viewModel.phase == .problem(.slow))

        viewModel.tryAgain()
        #expect(viewModel.phase == .waiting(.looking))
        await viewModel.untilNotWaiting()
        #expect(await analyzer.sent.count == 2)
    }

    @Test("O X cancela: a resposta que chegar depois não muda nada", .tags(.acceptance))
    func cancels() async throws {
        let rig = try PhotoTestRig()
        let viewModel = rig.makeViewModel(SpyAnalyzer([.success(try await rig.answer(.food))]))

        viewModel.start()
        viewModel.cancel()
        try await Task.sleep(for: .milliseconds(100))

        #expect(viewModel.phase == .waiting(.looking))
        #expect(viewModel.foods.isEmpty)
        #expect(rig.plate.repository.saved.isEmpty)
    }

    @Test("Sem internet: tenta de novo com um toque e chega ao resultado", .tags(.acceptance))
    func offline() async throws {
        let rig = try PhotoTestRig()
        let analyzer = SpyAnalyzer([.failure(.offline), .success(try await rig.answer(.food))])
        let viewModel = rig.makeViewModel(analyzer)

        viewModel.start()
        await viewModel.untilNotWaiting()
        #expect(viewModel.phase == .problem(.offline))

        viewModel.tryAgain()
        await viewModel.untilNotWaiting()
        #expect(viewModel.phase == .result)
    }

    @Test("A photo that cannot be read asks for another one, without sending")
    func unreadable() async throws {
        let rig = try PhotoTestRig()
        rig.upload = nil
        let analyzer = SpyAnalyzer([])
        let viewModel = rig.makeViewModel(analyzer)

        viewModel.start()

        #expect(viewModel.phase == .problem(.unclear))
        #expect(await analyzer.sent.isEmpty)
    }

    @Test("VoiceOver hears that the photo is being analyzed, that it is slow and what went wrong")
    func voiceOver() async throws {
        let rig = try PhotoTestRig()
        rig.plate.audio.voiceOverRunning = true
        rig.timing = PhotoTiming(searching: .milliseconds(1), slow: .milliseconds(2), limit: .milliseconds(5))
        let viewModel = rig.makeViewModel(SpyAnalyzer([]))

        viewModel.start()
        await viewModel.untilNotWaiting()

        let expected = ["photo.a11y.waiting", "photo.waiting.slow", "photo.problem.slow.title"]
        #expect(rig.plate.speaker.announcements == expected.map {
            Bundle.main.localizedString(forKey: $0, value: nil, table: nil)
        })
    }
}

@MainActor
@Suite("Photo · Result")
struct PhotoPlateResultTests {
    @Test("O resultado mostra um número, a faixa e os alimentos, sem perguntar nada", .tags(.acceptance))
    func result() async throws {
        let rig = try PhotoTestRig()
        let viewModel = try await rig.makeResult(.food)

        #expect(viewModel.foods.map(\.food.name) == ["Cheeseburger"])
        #expect(viewModel.summary.kcalLow < viewModel.summary.kcal)
        #expect(viewModel.summary.kcal < viewModel.summary.kcalHigh)
        #expect(viewModel.successCount == 1)
    }

    @Test("A dúvida vem primeiro e não troca de lugar quando é resolvida", .tags(.acceptance))
    func doubtsFirst() async throws {
        let rig = try PhotoTestRig()
        let viewModel = try await rig.makeResult(.several)
        #expect(viewModel.foods.map(\.food.name) == ["House sauce", "Cheeseburger", "French fries", "Cola"])

        let doubt = try await rig.makeResult(.uncertain)
        doubt.chooseAlternative(at: 0, for: 0)
        #expect(doubt.foods.map(\.food.name) == ["Fish sandwich", "French fries"])
        #expect(doubt.foods.first?.certainty == .high)
    }

    @Test("Porção, troca, tirar e incluir mudam o número na hora, sem novo envio", .tags(.acceptance))
    func corrections() async throws {
        let rig = try PhotoTestRig()
        let analyzer = SpyAnalyzer([.success(try await rig.answer(.food))])
        let viewModel = rig.makeViewModel(analyzer)
        viewModel.start()
        await viewModel.untilNotWaiting()
        let before = viewModel.summary.kcal

        viewModel.setPortion(.large, for: 0)
        #expect(viewModel.summary.kcal == viewModel.summary.kcalHigh)
        #expect(viewModel.summary.kcal > before)
        #expect(viewModel.hasUnheardResult)

        viewModel.add(try #require(rig.table.food("cola")))
        #expect(viewModel.foods.map(\.food.name) == ["Cheeseburger", "Cola"])

        viewModel.remove(0)
        #expect(viewModel.foods.map(\.food.name) == ["Cola"])
        #expect(await analyzer.sent.count == 1)
    }

    @Test("Confirmar salva a refeição com os nomes, sem peso", .tags(.acceptance))
    func confirms() async throws {
        let rig = try PhotoTestRig()
        let viewModel = try await rig.makeResult(.drink)

        viewModel.confirm()
        viewModel.confirm()

        let meal = try #require(rig.plate.repository.saved.first)
        #expect(rig.plate.repository.saved.count == 1)
        #expect(viewModel.savedMeal == meal)
        #expect(meal.id == rig.plate.mealID)
        #expect(meal.takenAt == rig.plate.photo.takenAt)
        #expect(meal.thumbnailJPEG == rig.plate.photo.thumbnailJPEG)
        #expect(meal.items.map(\.name) == ["Cola"])
        #expect(meal.weighedGrams == nil)
        #expect(meal.catalogVersion == rig.table.version)
    }

    @Test("Without any food there is nothing to confirm")
    func empty() async throws {
        let rig = try PhotoTestRig()
        let viewModel = try await rig.makeResult(.food)

        viewModel.remove(0)
        viewModel.confirm()

        #expect(!viewModel.canConfirm)
        #expect(rig.plate.repository.saved.isEmpty)
    }

    @Test("A failure to save is said, and it can be tried again")
    func saveFails() async throws {
        let rig = try PhotoTestRig()
        let viewModel = try await rig.makeResult(.food)
        rig.plate.repository.failsToSave = true

        viewModel.confirm()
        #expect(viewModel.saveError == .storageFailed)
        #expect(viewModel.savedMeal == nil)

        rig.plate.repository.failsToSave = false
        viewModel.confirm()
        #expect(viewModel.savedMeal != nil)
    }

    @Test("“Escolher da lista” monta o prato sem foto enviada e sem peso", .tags(.acceptance))
    func fromTheList() async throws {
        let rig = try PhotoTestRig(allowed: false)
        let analyzer = SpyAnalyzer([], isExample: true)
        let viewModel = rig.makeViewModel(analyzer)
        viewModel.start()
        viewModel.refuseSending()

        viewModel.add(try #require(rig.table.food("cola")))

        #expect(viewModel.phase == .result)
        #expect(!viewModel.isExample)
        viewModel.confirm()
        #expect(rig.plate.repository.saved.first?.items.map(\.name) == ["Cola"])
        #expect(await analyzer.sent.isEmpty)
    }

    // MARK: Example

    @Test("Exemplo do serviço falso: Confirmar não grava nada", .tags(.acceptance))
    func example() async throws {
        let rig = try PhotoTestRig()
        let viewModel = try await rig.makeResult(.several, isExample: true)
        #expect(viewModel.isExample)
        #expect(viewModel.lastSpeechAction == .none)

        viewModel.add(try #require(rig.table.food("cola")))
        viewModel.confirm()

        #expect(viewModel.exampleEnded)
        #expect(viewModel.savedMeal == nil)
        #expect(rig.plate.repository.saved.isEmpty)
    }

    @Test("Com o serviço de verdade, não há aviso de exemplo")
    func notAnExample() async throws {
        let viewModel = try await PhotoTestRig().makeResult(.several)

        #expect(!viewModel.isExample)
        #expect(!viewModel.spokenText.contains("Example"))
    }

    // MARK: Voice

    @Test("The result is spoken once with the name, and an edit only invites to listen again")
    func speaks() async throws {
        let rig = try PhotoTestRig()
        rig.plate.takeName = { "Ana" }
        let viewModel = try await rig.makeResult(.food)

        let spoken = try #require(rig.plate.speaker.utterances.first)
        #expect(spoken.text.hasPrefix("Ana"))
        #expect(spoken.text == viewModel.spokenText)

        viewModel.setPortion(.small, for: 0)
        #expect(rig.plate.speaker.utterances.count == 1)
        #expect(!viewModel.spokenText.contains("Ana"))

        viewModel.replay()
        #expect(rig.plate.speaker.utterances.count == 2)
        #expect(!viewModel.hasUnheardResult)
    }

    @Test("With VoiceOver the focus reads the number, so nothing else is announced")
    func voiceOver() async throws {
        let rig = try PhotoTestRig()
        rig.plate.audio.voiceOverRunning = true
        let viewModel = try await rig.makeResult(.food)

        #expect(rig.plate.speaker.utterances.isEmpty)
        #expect(rig.plate.speaker.announcements.count == 1)
        viewModel.replay()
        #expect(rig.plate.speaker.announcements.last == viewModel.spokenText)
    }
}
