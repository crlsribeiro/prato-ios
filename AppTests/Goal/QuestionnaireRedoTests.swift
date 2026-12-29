import Core
import Testing
@testable import Prato

/// Answering again, opened by the person: filled in, and leaving keeps what was there.
@MainActor
@Suite("Goal · Questionnaire, again")
struct QuestionnaireRedoTests {
    private let rig: QuestionnaireTestRig

    init() throws {
        rig = try QuestionnaireTestRig()
    }

    @Test("Refazer abre preenchido, com a saúde em branco e sem pedir o consentimento", .tags(.acceptance))
    func redo() throws {
        let book = rig.goal.makeBook()
        try book.save(.answered(.ana.with(weightTenths: 681)))

        let model = rig.makeModel(book, purpose: .redo)

        #expect(model.objective == .lose)
        #expect(model.form.age == "30" && model.form.height == "165" && model.form.weight == "68,1")
        #expect(model.form.sex == .female)
        #expect(model.activity == .light)
        #expect(model.health == nil)
        model.continueFromObjective()
        #expect(model.path == [.measures])
    }

    @Test("Cancelar ao refazer mantém as respostas antigas, mesmo depois de marcar uma situação de saúde")
    func cancel() throws {
        let book = rig.goal.makeBook()
        try book.save(.answered(.ana))
        let model = rig.makeModel(book, purpose: .redo)
        rig.goToHealth(model)
        model.choose(HealthAnswer.condition)
        let writes = rig.goal.disk.writes

        model.skip()

        #expect(rig.endings == 1)
        #expect(rig.goal.disk.writes == writes)
        #expect(rig.goal.makeBook().savedAnswers == .ana)
    }

    @Test("Without consent, it is asked again; refusing keeps what was there")
    func redoWithoutConsent() throws {
        let book = rig.goal.makeBook()
        try book.save(.tracking)
        let model = rig.makeModel(book, purpose: .redo)
        #expect(model.objective == .track)
        model.choose(.lose)
        model.continueFromObjective()
        #expect(model.path == [.consent])

        model.declineConsent()

        #expect(rig.endings == 1)
        #expect(try rig.savedRecord().status == .tracking)
    }

    @Test("Refazer e escolher Acompanhar sem conseguir gravar: avisa e as antigas continuam")
    func redoCannotSave() throws {
        let book = rig.goal.makeBook()
        try book.save(.answered(.ana))
        rig.goal.disk.failsToWrite = true
        let model = rig.makeModel(book, purpose: .redo)
        model.choose(.track)

        model.continueFromObjective()

        #expect(model.didFailToSave)
        #expect(rig.endings == 0)
        #expect(book.savedAnswers == .ana)
    }
}
