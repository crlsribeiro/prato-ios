import Core
import Foundation
import Testing
@testable import Prato

/// RN6 (login): the first automatic speech of the day starts with the name.
@MainActor
@Suite("Plate view model · Speech with the name")
struct PlateNamedSpeechTests {
    private let rig = PlateTestRig()

    /// The sentence without a name, as every other plate says it.
    private func plainText(of viewModel: PlateViewModel) throws -> String {
        SpokenText.make(try #require(viewModel.state.value).summary)
    }

    private func namedText(of viewModel: PlateViewModel, _ name: String = "Ana") throws -> String {
        SpokenText.make(try #require(viewModel.state.value).summary, name: name)
    }

    @Test("Ouvir o resultado com o nome: só o primeiro do dia", .tags(.acceptance))
    func onlyTheFirstOfTheDay() async throws {
        let account = AccountTestRig()
        let session = await account.makeSignedInSession()
        rig.takeName = { session.takeNameForAutomaticSpeech() }

        let first = rig.makeRiceBeansChicken()
        first.submitWeight("482")
        let second = rig.makeRiceBeansChicken()
        second.submitWeight("482")

        #expect(rig.speaker.utterances.map(\.text) == [try namedText(of: first), try plainText(of: second)])
        #expect(first.state.value?.spokenText == rig.speaker.utterances.first?.text)
        #expect(second.state.value?.spokenText == rig.speaker.utterances.last?.text)
    }

    @Test("The photo-only range also starts with the name")
    func photoOnly() throws {
        rig.skipWeightEnabled = true
        rig.takeName = { "Ana" }
        let viewModel = rig.makeRiceBeansChicken()

        viewModel.skipWeight()

        #expect(rig.speaker.utterances.map(\.text) == [try namedText(of: viewModel)])
        #expect(try namedText(of: viewModel).hasPrefix("Ana, "))
    }

    @Test("Listen again repeats the same sentence and does not ask for the name")
    func replayRepeats() throws {
        rig.takeName = { "Ana" }
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.submitWeight("482")

        viewModel.replay()

        #expect(rig.speaker.utterances.map(\.text) == [try namedText(of: viewModel), try namedText(of: viewModel)])
        #expect(rig.takeNameCalls == 1)
    }

    @Test("Recalculating makes a sentence without the name")
    func recalculated() throws {
        rig.takeName = { "Ana" }
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.submitWeight("482")

        viewModel.setPortion(.large, for: "rice")

        #expect(viewModel.state.value?.spokenText == (try plainText(of: viewModel)))
        #expect(rig.takeNameCalls == 1)
    }

    @Test("Closing the photo range with a weight does not speak and does not use the name")
    func addingWeight() throws {
        rig.skipWeightEnabled = true
        rig.takeName = { "Ana" }
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.skipWeight()

        viewModel.submitWeight("482")

        #expect(viewModel.state.value?.spokenText == (try plainText(of: viewModel)))
        #expect(rig.takeNameCalls == 1)
    }

    @Test("With \"Speak result\" off nothing is spoken: no name and the day is not used")
    func speakSettingOff() throws {
        rig.speakSetting = false
        rig.takeName = { "Ana" }
        let viewModel = rig.makeRiceBeansChicken()

        viewModel.submitWeight("482")

        #expect(rig.takeNameCalls == 0)
        #expect(viewModel.state.value?.spokenText == (try plainText(of: viewModel)))
    }

    @Test("During a call nothing is spoken: no name and the day is not used")
    func inCall() {
        rig.audio.inCall = true
        rig.takeName = { "Ana" }

        rig.makeRiceBeansChicken().submitWeight("482")

        #expect(rig.takeNameCalls == 0)
    }

    @Test("VoiceOver announces the sentence with the name")
    func voiceOver() throws {
        rig.audio.voiceOverRunning = true
        rig.takeName = { "Ana" }
        let viewModel = rig.makeRiceBeansChicken()

        viewModel.submitWeight("482")

        #expect(rig.speaker.announcements == [try namedText(of: viewModel)])
        #expect(rig.speaker.utterances.isEmpty)
    }

    @Test("Without an account or without a name, the speech is the one of today")
    func withoutName() throws {
        let viewModel = rig.makeRiceBeansChicken()

        viewModel.submitWeight("482")

        #expect(rig.takeNameCalls == 1)
        #expect(rig.speaker.utterances.map(\.text) == [try plainText(of: viewModel)])
        #expect(viewModel.successCount == 1)
    }

    @Test("A calculation error does not use the name of the day")
    func calculationError() {
        rig.takeName = { "Ana" }
        let viewModel = rig.makeViewModel(catalog: PlateTestCatalog.make(without: ["rice"]))
        viewModel.toggle("rice")

        viewModel.submitWeight("482")

        #expect(rig.takeNameCalls == 0)
    }
}
