import Foundation

/// Only the first automatic speech of the local day starts with the name (RN6).
public enum NamedSpeechPolicy {
    public static func isFirst(lastSpokenAt: Date?, now: Date, calendar: Calendar) -> Bool {
        guard let lastSpokenAt else { return true }
        return !calendar.isDate(lastSpokenAt, inSameDayAs: now)
    }
}
