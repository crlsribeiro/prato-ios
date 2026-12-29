/// Color of a range of the BMI scale. None is red: the scale does not judge the body.
public enum BMIScaleTone: Sendable, CaseIterable {
    case low
    case adequate
    case overweight
    case obesity

    var hex: UInt32 {
        switch self {
        case .low: PratoPalette.scaleLow
        case .adequate: PratoPalette.accent
        case .overweight: PratoPalette.warning
        case .obesity: PratoPalette.scaleHigh
        }
    }
}

/// Where each part of the BMI scale is drawn. Only for drawing: the classification comes ready.
struct BMIScaleLayout: Equatable {
    struct Segment: Equatable {
        let start: Double
        let width: Double
    }

    static let range = 15.0 ... 40.0
    static let gap = 2.0
    static let barHeight = 8.0
    static let markerSize = 14.0
    static let markerOutline = 3.0

    /// Where one range ends and the next one starts, in order.
    let limits: [Double]

    /// From 0 to 1. Outside the range it stops at the end.
    static func fraction(of value: Double) -> Double {
        let position = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
        return min(max(position, 0), 1)
    }

    /// Keeps the whole marker, with its outline, inside the scale.
    static func markerCenter(of value: Double, width: Double) -> Double {
        let radius = markerSize / 2 + markerOutline
        return max(radius, min(fraction(of: value) * width, width - radius))
    }

    func segments(width: Double) -> [Segment] {
        let edges = [0] + limits.map { Self.fraction(of: $0) * width } + [width]
        return edges.indices.dropLast().map { index in
            let start = edges[index] + (index == 0 ? 0 : Self.gap / 2)
            let end = edges[index + 1] - (index == limits.count ? 0 : Self.gap / 2)
            return Segment(start: start, width: max(0, end - start))
        }
    }
}
