import Core
import SwiftUI
import TipKit

/// Shown once, the first time a result is spoken without headphones: with the silent switch on
/// the voice makes no sound, and the app cannot know (no public API). The tip explains the way out.
struct SilentModeTip: Tip {
    var title: Text {
        Text("speech.silentTip")
    }

    var image: Image? {
        Image(systemName: "speaker.slash")
    }

    var options: [Option] {
        MaxDisplayCount(1)
    }

    /// Only after a result spoken with `.ambient`, the one that goes quiet in silent mode.
    static func applies(after action: SpeechAction) -> Bool {
        action == .speak(.respectSilentSwitch)
    }
}
