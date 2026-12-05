/// What made the result change.
public enum SpeechTrigger: Sendable {
    /// The result appeared for the first time (phase C).
    case resultAppeared
    /// The user changed foods, portions or weight.
    case recalculated
    /// The user tapped "Listen again".
    case replayTapped
}

/// What the device is doing right now, read by the app before speaking.
public struct SpeechContext: Equatable, Sendable {
    /// The "Speak result" setting.
    public var speakSetting: Bool
    public var voiceOverRunning: Bool
    public var headphonesConnected: Bool
    public var inCall: Bool

    public init(speakSetting: Bool, voiceOverRunning: Bool, headphonesConnected: Bool, inCall: Bool) {
        self.speakSetting = speakSetting
        self.voiceOverRunning = voiceOverRunning
        self.headphonesConnected = headphonesConnected
        self.inCall = inCall
    }
}

/// How the audio session should behave while speaking (D8).
public enum AudioPolicy: Equatable, Sendable {
    /// `.ambient`: silent switch on means no sound.
    case respectSilentSwitch
    /// `.playback` + `.spokenAudio`: plays even with the silent switch on.
    case playEvenIfSilent
}

public enum SpeechAction: Equatable, Sendable {
    case none
    /// VoiceOver reads the text; the app never speaks on top of it (RN10).
    case announceWithVoiceOver
    case speak(AudioPolicy)
}

/// Decides whether and how the result is spoken (RN10, RN11).
public enum SpeechPolicy {
    public static func action(for trigger: SpeechTrigger, in context: SpeechContext) -> SpeechAction {
        switch trigger {
        case .recalculated:
            .none
        case .resultAppeared:
            automaticAction(in: context)
        case .replayTapped:
            replayAction(in: context)
        }
    }

    private static func automaticAction(in context: SpeechContext) -> SpeechAction {
        if context.voiceOverRunning { return .announceWithVoiceOver }
        guard context.speakSetting, !context.inCall else { return .none }
        return .speak(context.headphonesConnected ? .playEvenIfSilent : .respectSilentSwitch)
    }

    /// An explicit tap always plays, except during a call.
    private static func replayAction(in context: SpeechContext) -> SpeechAction {
        if context.voiceOverRunning { return .announceWithVoiceOver }
        return context.inCall ? .none : .speak(.playEvenIfSilent)
    }
}
