import Foundation

/// "Bom dia", "Boa tarde" or "Boa noite", by the time of the iPhone.
public enum DayGreeting: String, CaseIterable, Sendable {
    case morning
    case afternoon
    case evening

    public init(at date: Date, calendar: Calendar) {
        switch calendar.component(.hour, from: date) {
        case 5 ..< 12: self = .morning
        case 12 ..< 18: self = .afternoon
        default: self = .evening
        }
    }
}
