import Testing
@testable import Core

/// Truth table from `03-arquitetura.md` (RN10, RN11). `nil` means "any value".
/// The first matching row wins, in the same order as the document.
private struct Row {
    let trigger: SpeechTrigger
    let voiceOver: Bool?
    let speakSetting: Bool?
    let headphones: Bool?
    let inCall: Bool?
    let action: SpeechAction

    func matches(_ trigger: SpeechTrigger, _ context: SpeechContext) -> Bool {
        trigger == self.trigger
            && voiceOver.map { $0 == context.voiceOverRunning } ?? true
            && speakSetting.map { $0 == context.speakSetting } ?? true
            && headphones.map { $0 == context.headphonesConnected } ?? true
            && inCall.map { $0 == context.inCall } ?? true
    }
}

private let truthTable: [Row] = [
    Row(trigger: .resultAppeared, voiceOver: true, speakSetting: nil, headphones: nil, inCall: nil,
        action: .announceWithVoiceOver),
    Row(trigger: .resultAppeared, voiceOver: false, speakSetting: false, headphones: nil, inCall: nil,
        action: .none),
    Row(trigger: .resultAppeared, voiceOver: false, speakSetting: true, headphones: nil, inCall: true,
        action: .none),
    Row(trigger: .resultAppeared, voiceOver: false, speakSetting: true, headphones: true, inCall: false,
        action: .speak(.playEvenIfSilent)),
    Row(trigger: .resultAppeared, voiceOver: false, speakSetting: true, headphones: false, inCall: false,
        action: .speak(.respectSilentSwitch)),
    Row(trigger: .recalculated, voiceOver: nil, speakSetting: nil, headphones: nil, inCall: nil,
        action: .none),
    Row(trigger: .replayTapped, voiceOver: true, speakSetting: nil, headphones: nil, inCall: nil,
        action: .announceWithVoiceOver),
    Row(trigger: .replayTapped, voiceOver: false, speakSetting: nil, headphones: nil, inCall: true,
        action: .none),
    Row(trigger: .replayTapped, voiceOver: false, speakSetting: nil, headphones: nil, inCall: false,
        action: .speak(.playEvenIfSilent))
]

private let allContexts: [SpeechContext] = [false, true].flatMap { setting in
    [false, true].flatMap { voiceOver in
        [false, true].flatMap { headphones in
            [false, true].map { call in
                SpeechContext(
                    speakSetting: setting,
                    voiceOverRunning: voiceOver,
                    headphonesConnected: headphones,
                    inCall: call
                )
            }
        }
    }
}

private let allTriggers: [SpeechTrigger] = [.resultAppeared, .recalculated, .replayTapped]

@Suite("SpeechPolicy (RN10, RN11)")
struct SpeechPolicyTests {
    @Test("Every trigger and context follows the truth table", arguments: allTriggers, allContexts)
    func followsTruthTable(trigger: SpeechTrigger, context: SpeechContext) throws {
        let row = try #require(truthTable.first { $0.matches(trigger, context) })

        #expect(SpeechPolicy.action(for: trigger, in: context) == row.action)
    }

    @Test("Modo silencioso sem fone: the result speaks with the silent switch respected", .tags(.acceptance))
    func silentModeWithoutHeadphones() {
        let context = makeContext(speakSetting: true)

        #expect(SpeechPolicy.action(for: .resultAppeared, in: context) == .speak(.respectSilentSwitch))
    }

    @Test("VoiceOver ativo: only the VoiceOver announcement, never the voice", .tags(.acceptance))
    func voiceOverOnlyAnnounces() {
        for context in allContexts where context.voiceOverRunning {
            #expect(SpeechPolicy.action(for: .resultAppeared, in: context) == .announceWithVoiceOver)
            #expect(SpeechPolicy.action(for: .replayTapped, in: context) == .announceWithVoiceOver)
        }
    }

    @Test("Corrigir alimentos: recalculating never speaks by itself", .tags(.acceptance))
    func recalculationIsSilent() {
        for context in allContexts {
            #expect(SpeechPolicy.action(for: .recalculated, in: context) == SpeechAction.none)
        }
    }

    @Test("Listen again plays even in silent mode and ignores the speak setting")
    func replayIgnoresSetting() {
        let context = makeContext(speakSetting: false)

        #expect(SpeechPolicy.action(for: .replayTapped, in: context) == .speak(.playEvenIfSilent))
    }

    /// No VoiceOver, no headphones, no call.
    private func makeContext(speakSetting: Bool) -> SpeechContext {
        SpeechContext(speakSetting: speakSetting, voiceOverRunning: false, headphonesConnected: false, inCall: false)
    }
}
