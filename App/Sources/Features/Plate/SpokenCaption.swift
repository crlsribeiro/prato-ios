import Core
import DesignSystem
import SwiftUI

/// Icon and emphasis of the caption, from what happened with the voice.
enum SpokenCaptionStyle: Equatable {
    /// Talking now: animated wave, current word highlighted.
    case speaking
    /// Numbers changed after the last time they were spoken (RN11).
    case updated
    /// The app did not speak (setting off, call): muted speaker.
    case silent
    /// Spoken (or announced by VoiceOver) and finished.
    case spoken

    init(isSpeaking: Bool, hasUnheardResult: Bool, lastSpeechAction: SpeechAction) {
        if isSpeaking {
            self = .speaking
        } else if hasUnheardResult {
            self = .updated
        } else if lastSpeechAction == .none {
            self = .silent
        } else {
            self = .spoken
        }
    }

    var systemImage: String {
        switch self {
        case .speaking: "waveform"
        case .updated: "arrow.clockwise"
        case .silent: "speaker.slash"
        case .spoken: "speaker.wave.2"
        }
    }

    var highlightsWords: Bool {
        self == .speaking
    }
}

/// What the app says, written on screen. Everyone gets the same information, with or without sound.
/// Hidden from VoiceOver: the announcement and the ring already carry it.
struct SpokenCaption: View {
    let text: String
    let style: SpokenCaptionStyle
    var spokenRange: Range<String.Index>?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: style.systemImage)
                .foregroundStyle(style == .speaking ? PratoColor.accent : PratoColor.textSecondary)
                .symbolEffect(.variableColor.iterative, isActive: style == .speaking && !reduceMotion)
                .frame(width: 24)
            Text(highlightedText)
                .font(.callout)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .pratoGlass(in: RoundedRectangle(cornerRadius: 18))
        .accessibilityHidden(true)
    }

    private var highlightedText: AttributedString {
        var attributed = AttributedString(text)
        attributed.foregroundColor = PratoColor.textSecondary
        guard style.highlightsWords else { return attributed }
        guard let spokenRange, let range = Range(spokenRange, in: attributed) else {
            attributed.foregroundColor = PratoColor.textPrimary
            return attributed
        }
        attributed[range].foregroundColor = PratoColor.textPrimary
        return attributed
    }
}

#if DEBUG
#Preview("Styles") {
    let text = "Cerca de 590 calorias. 60 gramas de proteína, 71 de carboidrato e 5 de gordura."
    VStack(spacing: 12) {
        SpokenCaption(text: text, style: .speaking, spokenRange: text.range(of: "590 calorias"))
        SpokenCaption(text: text, style: .updated)
        SpokenCaption(text: text, style: .silent)
        SpokenCaption(text: text, style: .spoken)
    }
    .padding()
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}
#endif
