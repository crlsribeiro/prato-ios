#if canImport(SwiftUI)
import SwiftUI

/// The day as a plate: each meal fills its part of the goal, with its photo at the end. Without a goal it is only
/// an outline that never fills. Always one color, also above the goal (RN25).
/// The photos go over the edge: leave `size.overflow` around it, which this view already takes in its frame.
/// Parts and photos move with `withAnimation`, and new ones enter by themselves. With Reduce Motion the caller gives
/// each day another `id`, so nothing is new and the whole ring fades.
/// Ring and photos are decorative: the screen describes the ring as one element, and the list has every meal.
public struct DayRing<Photo: View, Center: View>: View {
    private let hasGoal: Bool
    private let size: DayRingSize
    private let layout: DayRingLayout
    private let ids: [AnyHashable]
    private let landed: AnyHashable?
    private let photo: (Int) -> Photo
    private let center: Center

    /// What enters after this is new: it grows or fades in. What was already there does not.
    @State private var hasAppeared = false

    /// - Parameters:
    ///   - kcal: the meals of the day, oldest first, with the same rounding as the list.
    ///   - goal: `nil` when there is none.
    ///   - ids: who each meal is, so parts and photos move with their meal when another one enters before it.
    ///   - landed: the photo of this meal is already drawn in its place: it appears without a fade.
    ///   - photo: the picture of the meal in that position; it is cut to a circle.
    public init(
        kcal: [Int],
        goal: Int?,
        size: DayRingSize,
        ids: [AnyHashable] = [],
        landed: AnyHashable? = nil,
        @ViewBuilder photo: @escaping (Int) -> Photo,
        @ViewBuilder center: () -> Center
    ) {
        hasGoal = goal != nil
        self.size = size
        layout = DayRingLayout(kcal: kcal, goal: goal, size: size)
        self.ids = ids
        self.landed = landed
        self.photo = photo
        self.center = center()
    }

    public var body: some View {
        ZStack {
            ZStack {
                line
                ForEach(photos) { place in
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
            ForEach(photos) { place in
                Entering(isNew: hasAppeared && place.id != landed) { amount in
                    DayRingPhoto(size: size, count: place.count) { photo(place.meal) }
                        .opacity(amount)
                }
                .modifier(OnRing(angle: place.angle, radius: size.radius))
            }
            .accessibilityHidden(true)
        }
        .frame(width: size.diameter, height: size.diameter)
        .padding(size.overflow)
        .onAppear { hasAppeared = true }
    }

    private var photos: [PlacedPhoto] {
        layout.photos.map { photo in
            PlacedPhoto(id: id(of: photo.newest), meal: photo.newest, count: photo.meals.count, angle: photo.angle)
        }
    }

    private func id(of meal: Int) -> AnyHashable {
        ids.indices.contains(meal) ? ids[meal] : AnyHashable(meal)
    }

    private var cutDiameter: Double { size.photoDiameter + 2 * size.photoGap }

    @ViewBuilder
    private var line: some View {
        if hasGoal {
            Circle()
                .inset(by: size.lineWidth / 2)
                .stroke(PratoColor.accent.opacity(PlateMarkGeometry.trackOpacity), lineWidth: size.lineWidth)
            ForEach(layout.arcs.map { PlacedArc(id: id(of: $0.meal), arc: $0) }) { place in
                Entering(isNew: hasAppeared) { amount in
                    part(from: place.arc.start, to: place.arc.end)
                        .clipShape(Slice(arc: place.arc, amount: amount))
                }
                .transition(Growing(arc: place.arc))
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

private struct PlacedPhoto: Identifiable {
    let id: AnyHashable
    let meal: Int
    let count: Int
    let angle: Double
}

private struct PlacedArc: Identifiable {
    let id: AnyHashable
    let arc: DayRingLayout.Arc
}

/// Draws the content with an amount that goes from 0 to 1 when it is new. In a row of a list, SwiftUI animates what
/// leaves but not what enters, so a transition is not enough.
private struct Entering<Content: View>: View {
    private let content: (Double) -> Content
    @State private var amount: Double

    init(isNew: Bool, @ViewBuilder content: @escaping (Double) -> Content) {
        self.content = content
        _amount = State(initialValue: isNew ? 0 : 1)
    }

    var body: some View {
        content(amount)
            .onAppear {
                guard amount < 1 else { return }
                withAnimation(.easeOut(duration: 0.5)) { amount = 1 }
            }
    }
}

/// A part shrinks back to where the last one ended when it leaves.
private struct Growing: Transition {
    let arc: DayRingLayout.Arc

    func body(content: Content, phase: TransitionPhase) -> some View {
        // Not `mask`: SwiftUI runs this outside of the main actor too, and its closure would stop the app.
        content.clipShape(Slice(arc: arc, amount: phase.isIdentity ? 1 : 0))
    }
}

/// The beginning of a part. As big as the whole ring: only the angle matters.
private struct Slice: Shape {
    let arc: DayRingLayout.Arc
    var amount: Double

    var animatableData: Double {
        get { amount }
        set { amount = newValue }
    }

    func path(in rect: CGRect) -> Path {
        // Grown, it hides nothing: the part may still move when the goal is passed.
        guard amount < 1 else { return Path(rect) }
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let start = arc.start - 90
        var path = Path()
        path.move(to: center)
        path.addArc(
            center: center,
            radius: max(rect.width, rect.height),
            startAngle: .degrees(start),
            endAngle: .degrees(start + (arc.end - arc.start) * amount),
            clockwise: false
        )
        path.closeSubpath()
        return path
    }
}

/// Puts the content on the ring, always upright. Moves along the circle, not through the middle.
private struct OnRing: GeometryEffect {
    var angle: Double
    let radius: Double

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let radians = angle * .pi / 180
        return ProjectionTransform(CGAffineTransform(
            translationX: radius * sin(radians), y: -radius * cos(radians)
        ))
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
