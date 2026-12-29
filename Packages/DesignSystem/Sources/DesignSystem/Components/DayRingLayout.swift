import Foundation

/// Where each meal goes in the ring of the day: plain numbers, tested without UI.
/// Angles in degrees, clockwise from the top. Meals are positions in the list given, oldest first.
public struct DayRingLayout: Equatable, Sendable {
    /// The part of the ring of one meal.
    struct Arc: Equatable, Sendable {
        let meal: Int
        let start: Double
        let end: Double
    }

    /// One photo on the ring. Meals too close to each other share it.
    struct Photo: Equatable, Sendable {
        /// Oldest first, never empty.
        fileprivate(set) var meals: [Int]
        let angle: Double

        /// The one whose photo shows.
        var newest: Int { meals.last ?? 0 }
    }

    /// Between two parts, in points.
    static let arcGap = 3.0
    /// Without a goal, more than this and the oldest ones share a photo.
    static let maximumPhotosWithoutGoal = 8

    /// Where the part of each meal ends. Empty without a goal.
    let ends: [Double]
    let arcs: [Arc]
    let photos: [Photo]
    /// How much of the ring is full, from 0 to 1. Always 0 without a goal.
    public let progress: Double

    /// - Parameters:
    ///   - kcal: the meals of the day, oldest first, with the same rounding as the list.
    ///   - goal: `nil` spreads the photos evenly, so the ring cannot be read as progress.
    public init(kcal: [Int], goal: Int?, size: DayRingSize) {
        guard let goal else {
            ends = []
            arcs = []
            photos = Self.evenPhotos(count: kcal.count)
            progress = 0
            return
        }
        let total = kcal.reduce(0, +)
        // Above the goal, the parts share the total and the ring is closed. Never zero, to divide by it.
        let base = Double(max(goal, total, 1))
        var eaten = 0
        let ends = kcal.map { meal in
            eaten += meal
            return 360 * Double(eaten) / base
        }
        self.ends = ends
        arcs = Self.arcs(ends: ends, gap: size.degrees(points: Self.arcGap))
        photos = Self.photos(ends: ends, minimumDistance: size.minimumDistance)
        progress = Double(total) / base
    }

    /// Where the photo of a meal is, for a ring without the space of the photos around it. `nil` when the group shows
    /// another photo.
    public func photoFrame(of meal: Int, in ring: CGRect, size: DayRingSize) -> CGRect? {
        guard let photo = photos.first(where: { $0.newest == meal }) else { return nil }
        let radians = photo.angle * .pi / 180
        return CGRect(
            x: ring.midX + size.radius * sin(radians) - size.photoDiameter / 2,
            y: ring.midY - size.radius * cos(radians) - size.photoDiameter / 2,
            width: size.photoDiameter,
            height: size.photoDiameter
        )
    }

    private static func arcs(ends: [Double], gap: Double) -> [Arc] {
        ends.enumerated().compactMap { meal, end in
            let previous = meal == 0 ? 0 : ends[meal - 1]
            guard end - previous > gap else { return nil }
            return Arc(meal: meal, start: previous == 0 ? 0 : previous + gap, end: end)
        }
    }

    /// From the newest, which is always exactly at the end of its part, to the oldest.
    private static func photos(ends: [Double], minimumDistance: Double) -> [Photo] {
        var groups: [Photo] = []
        for (meal, end) in ends.enumerated().reversed() {
            if let last = groups.indices.last, groups[last].angle - end < minimumDistance {
                groups[last].meals.insert(meal, at: 0)
            } else {
                groups.append(Photo(meals: [meal], angle: end))
            }
        }
        groups.reverse()
        // Through the top, the oldest one may touch the newest: it joins the next one.
        while groups.count > 1, groups[0].angle + 360 - groups[groups.count - 1].angle < minimumDistance {
            let first = groups.removeFirst()
            groups[0].meals = first.meals + groups[0].meals
        }
        return groups
    }

    private static func evenPhotos(count: Int) -> [Photo] {
        let shown = min(count, maximumPhotosWithoutGoal)
        return (0 ..< shown).map { position in
            let newest = count - shown + position
            return Photo(
                meals: position == 0 ? Array(0 ... newest) : [newest],
                angle: 360 * Double(position) / Double(shown)
            )
        }
    }
}
