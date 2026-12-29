import Foundation

/// The measures of the day ring, in points: one set for each place where it shows.
public struct DayRingSize: Equatable, Sendable {
    public let diameter: Double
    public let lineWidth: Double
    public let photoDiameter: Double
    /// Empty space around a photo, where it cuts the ring.
    let photoGap: Double
    /// Size of the number in the middle. With accessibility sizes it is outside the ring, and the text style rules.
    public let numberSize: Double

    /// 296, or less in a narrow iPhone: the margins and the photos need 94.
    public static func standard(availableWidth: Double) -> Self {
        Self(
            diameter: max(min(296, availableWidth - 94), compact.diameter),
            lineWidth: 16, photoDiameter: 54, photoGap: 7, numberSize: 62
        )
    }

    /// For less than 560 pt of height.
    public static let compact = Self(diameter: 220, lineWidth: 12, photoDiameter: 44, photoGap: 7, numberSize: 40)
    /// For accessibility text sizes.
    public static let accessibility = Self(diameter: 160, lineWidth: 10, photoDiameter: 32, photoGap: 4, numberSize: 0)

    /// From the center to the middle of the line, where the photos are.
    var radius: Double { (diameter - lineWidth) / 2 }

    /// How much a photo goes over the edge of the ring.
    public var overflow: Double { (photoDiameter - lineWidth) / 2 }

    /// In degrees, between the centers of two photos with 4 pt between them.
    var minimumDistance: Double {
        2 * asin((photoDiameter + 4) / (2 * radius)) * 180 / .pi
    }

    /// In degrees, the length of a piece of the line.
    func degrees(points: Double) -> Double {
        points / radius * 180 / .pi
    }
}
