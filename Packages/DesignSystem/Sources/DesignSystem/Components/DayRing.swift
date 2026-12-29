#if canImport(SwiftUI)
import SwiftUI

/// The day as a plate: each meal fills its part of the goal, with its photo at the end. Without a goal it is only
/// an outline that never fills. Always one color, also above the goal (RN25).
/// The photos go over the edge: leave `size.overflow` around it, which this view already takes in its frame.
/// Parts and photos animate with `withAnimation`; the caller decides what to do with Reduce Motion.
/// Ring and photos are decorative: the screen describes the ring as one element, and the list has every meal.
public struct DayRing<Photo: View, Center: View>: View {
    private let hasGoal: Bool
    private let size: DayRingSize
    private let layout: DayRingLayout
    private var showsPhotos = true
    private let photo: (Int) -> Photo
    private let center: Center

    /// - Parameters:
    ///   - kcal: the meals of the day, oldest first, with the same rounding as the list.
    ///   - goal: `nil` when there is none.
    ///   - photo: the picture of the meal in that position; it is cut to a circle.
    public init(
        kcal: [Int],
        goal: Int?,
        size: DayRingSize,
        @ViewBuilder photo: @escaping (Int) -> Photo,
        @ViewBuilder center: () -> Center
    ) {
        hasGoal = goal != nil
        self.size = size
        layout = DayRingLayout(kcal: kcal, goal: goal, size: size)
        self.photo = photo
        self.center = center()
    }

    public var body: some View {
        ZStack {
            ZStack {
                line
                ForEach(photos, id: \.newest) { place in
                    Circle()
                        .frame(width: cutDiameter, height: cutDiameter)
                        .modifier(OnRing(angle: place.angle, radius: size.radius))
                        .blendMode(.destinationOut)
                }
            }
            // The photos cut the ring, whatever is behind it.
            .compositingGroup()
            .accessibilityHidden(true)
            center
            ForEach(photos, id: \.newest) { place in
                DayRingPhoto(size: size, count: place.meals.count) { photo(place.newest) }
                    .modifier(OnRing(angle: place.angle, radius: size.radius))
            }
            .accessibilityHidden(true)
        }
        .frame(width: size.diameter, height: size.diameter)
        .padding(size.overflow)
    }

    private var photos: [DayRingLayout.Photo] { showsPhotos ? layout.photos : [] }
    private var cutDiameter: Double { size.photoDiameter + 2 * size.photoGap }

    @ViewBuilder
    private var line: some View {
        if hasGoal {
            Circle()
                .inset(by: size.lineWidth / 2)
                .stroke(PratoColor.accent.opacity(PlateMarkGeometry.trackOpacity), lineWidth: size.lineWidth)
            ForEach(layout.arcs, id: \.meal) { arc in
                part(from: arc.start, to: arc.end)
                    .transition(.modifier(
                        active: GrowingPart(arc: arc, amount: 0),
                        identity: GrowingPart(arc: arc, amount: 1)
                    ))
            }
            if layout.arcs.first?.start == 0 {
                // Round start, as in the icon.
                Circle()
                    .fill(PratoColor.accent)
                    .frame(width: size.lineWidth, height: size.lineWidth)
                    .modifier(OnRing(angle: 0, radius: size.radius))
            }
        } else {
            // In the middle of the line, where the photos are.
            Circle()
                .inset(by: size.lineWidth / 2)
                .stroke(PratoColor.textSecondary.opacity(0.4), lineWidth: 2)
        }
    }

    private func part(from start: Double, to end: Double) -> some View {
        Circle()
            .inset(by: size.lineWidth / 2)
            .trim(from: start / 360, to: end / 360)
            .stroke(PratoColor.accent, lineWidth: size.lineWidth)
            // Zero is the top, as in the icon.
            .rotationEffect(.degrees(-90))
    }
}

public extension DayRing where Photo == EmptyView {
    /// Only the parts of the meals, without cutting the ring for the photos.
    init(kcal: [Int], goal: Int?, size: DayRingSize, @ViewBuilder center: () -> Center) {
        self.init(kcal: kcal, goal: goal, size: size, photo: { _ in EmptyView() }, center: center)
        showsPhotos = false
    }
}

/// A new part grows from where the last one ended, and shrinks back when it leaves.
private struct GrowingPart: ViewModifier, Animatable {
    let arc: DayRingLayout.Arc
    var amount: Double

    nonisolated var animatableData: Double {
        get { amount }
        set { amount = newValue }
    }

    func body(content: Content) -> some View {
        content.mask {
            // As wide as the whole ring: only the angle matters.
            GeometryReader { proxy in
                let width = min(proxy.size.width, proxy.size.height) / 2
                // Grown, it hides nothing: the part may still move when the goal is passed.
                let isGrown = amount >= 1
                Circle()
                    .inset(by: width / 2)
                    .trim(
                        from: isGrown ? 0 : arc.start / 360,
                        to: isGrown ? 1 : (arc.start + (arc.end - arc.start) * amount) / 360
                    )
                    .stroke(lineWidth: width)
                    .rotationEffect(.degrees(-90))
            }
        }
    }
}

/// Puts the content on the ring, always upright. Moves along the circle, not through the middle.
private struct OnRing: ViewModifier, Animatable {
    var angle: Double
    let radius: Double

    nonisolated var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func body(content: Content) -> some View {
        let radians = angle * .pi / 180
        content.offset(x: radius * sin(radians), y: -radius * cos(radians))
    }
}

/// The newest photo of the group and, with more than one meal, how many.
private struct DayRingPhoto<Photo: View>: View {
    let size: DayRingSize
    let count: Int
    @ViewBuilder let photo: Photo

    @Environment(\.locale) private var locale

    var body: some View {
        photo
            .frame(width: size.photoDiameter, height: size.photoDiameter)
            .clipShape(Circle())
            .overlay(alignment: .bottomTrailing) {
                if count > 1 {
                    Text(verbatim: NumberText.integer(count, locale: locale))
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(PratoColor.onAccent)
                        .padding(.horizontal, 6)
                        .frame(minWidth: 20)
                        .frame(height: 20)
                        .background(PratoColor.textPrimary, in: Capsule())
                }
            }
    }
}
#endif
