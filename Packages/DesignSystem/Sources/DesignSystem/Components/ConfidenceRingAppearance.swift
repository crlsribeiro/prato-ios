import Foundation

/// What the confidence ring shows.
public enum ConfidenceRingState: Equatable, Sendable {
    /// No result yet: dashed ring with "?".
    case awaiting
    /// The plate could not be calculated: dashed warning ring, no number.
    case failed
    /// Estimate without weight: dashed ring with a range.
    case photo(low: Int, high: Int)
    /// Real weight: solid ring with a single number.
    case weighed(kcal: Int, marginPercent: Int)

    /// The number inside the ring ("640", "520–760"), or `nil` when there is none.
    public func numberText(locale: Locale) -> String? {
        switch self {
        case .awaiting, .failed:
            nil
        case let .photo(low, high):
            "\(NumberText.integer(low, locale: locale))–\(NumberText.integer(high, locale: locale))"
        case let .weighed(kcal, _):
            NumberText.integer(kcal, locale: locale)
        }
    }

    var level: ConfidenceLevel? {
        switch self {
        case .awaiting, .failed: nil
        case .photo: .photo
        case .weighed: .weighed
        }
    }
}

/// Visual rules of the ring. Confidence is told by shape (dashed or solid), not only by color.
struct ConfidenceRingAppearance: Equatable {
    static let lineWidth = 6.0
    static let diameter = 160.0
    /// The number grows with Dynamic Type up to this factor; above it the ring gives way to inline text.
    static let maximumScale = 1.6

    let dash: [Double]
    let strokeHex: UInt32
    let glows: Bool
    let numberBaseSize: Double
    /// Text shown instead of a number ("?").
    let symbol: String?
    /// SF Symbol shown instead of a number.
    let systemImage: String?

    var isDashed: Bool { dash != [1, 0] }

    init(_ state: ConfidenceRingState) {
        switch state {
        case .awaiting:
            self.init(dash: [4, 8], strokeHex: PratoPalette.textSecondary, glows: false,
                      numberBaseSize: 48, symbol: "?", systemImage: nil)
        case .failed:
            self.init(dash: [4, 8], strokeHex: PratoPalette.warning, glows: false,
                      numberBaseSize: 48, symbol: nil, systemImage: "exclamationmark.triangle")
        case .photo:
            self.init(dash: [4, 8], strokeHex: PratoPalette.textSecondary, glows: false,
                      numberBaseSize: 40, symbol: nil, systemImage: nil)
        case .weighed:
            // [1, 0] instead of [] so the dash can animate from dashed to solid.
            self.init(dash: [1, 0], strokeHex: PratoPalette.accent, glows: true,
                      numberBaseSize: 56, symbol: nil, systemImage: nil)
        }
    }

    private init(dash: [Double], strokeHex: UInt32, glows: Bool, numberBaseSize: Double,
                 symbol: String?, systemImage: String?) {
        self.dash = dash
        self.strokeHex = strokeHex
        self.glows = glows
        self.numberBaseSize = numberBaseSize
        self.symbol = symbol
        self.systemImage = systemImage
    }

    /// Size after Dynamic Type, capped so the number still fits inside the ring.
    static func scaledSize(_ base: Double, by scale: Double) -> Double {
        base * min(scale, maximumScale)
    }
}
