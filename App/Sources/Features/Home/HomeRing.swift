import Core
import DesignSystem
import SwiftUI

/// The ring of the day with its numbers inside. With accessibility sizes the numbers go below it.
struct HomeRing: View {
    let content: HomeContent
    let center: HomeContent.Center
    let size: DayRingSize
    /// Another ring, on its way from the last screen, is still above this one.
    let isHidden: Bool
    /// Another day is another ring: it fades, instead of moving the parts from one to the other.
    let day: Date
    /// What can be seen above the bar.
    let visibleArea: CGRect
    let flights: HomeFlights
    let onPlace: (RingPlace) -> Void
    let onOpenCamera: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .largeTitle) private var largeNumberSize = 40.0

    private var isLargeText: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        VStack(alignment: isLargeText ? .leading : .center, spacing: 16) {
            ring
            if isLargeText { numbers(size: largeNumberSize, alignment: .leading) }
        }
        .frame(maxWidth: .infinity, alignment: isLargeText ? .leading : .center)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken ?? Text(verbatim: ""))
        // The camera is one step away here too, and not only after the whole list.
        .accessibilityAction(named: Text("today.cta.camera"), onOpenCamera)
        .accessibilityHidden(spoken == nil)
    }

    private var ring: some View {
        dayRing
            .id(identity)
            .opacity(isHidden ? 0 : 1)
            .animation(nil, value: isHidden)
            .overlay {
                if center == .cutlery {
                    PlateCutlery(diameter: size.diameter)
                } else if !isLargeText {
                    numbers(size: size.numberSize, alignment: .center)
                        // Between the photos of both sides.
                        .frame(maxWidth: (size.diameter - 2 * size.lineWidth) * 0.74)
                }
            }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                let progress = DayRingLayout(kcal: content.ringKcal, goal: content.goal, size: size).progress
                onPlace(.day(
                    frame.insetBy(dx: size.overflow, dy: size.overflow),
                    lineWidth: size.lineWidth,
                    progress: content.goal == nil ? nil : progress
                ))
            }
            .onGeometryChange(for: CGRect?.self) { [size, arriving = content.arriving, visibleArea] proxy in
                let ring = proxy.frame(in: .global).insetBy(dx: size.overflow, dy: size.overflow)
                return Self.arrivingPhoto(arriving, ring: ring, size: size, visibleArea: visibleArea)
            } action: { place in
                if content.arriving != nil { flights.photoPlaceFound(place) }
            }
    }

    private var dayRing: some View {
        let meals = content.ringMeals
        return DayRing(
            kcal: content.ringKcal,
            goal: content.goal,
            size: size,
            ids: meals.map(\.id),
            landed: flights.landedMealID
        ) { position in
            HomeMealPhoto(meal: meals[position], diameter: size.photoDiameter)
        } center: {
            EmptyView()
        }
    }

    /// With Reduce Motion nothing grows or moves: a new meal is also another ring, that fades in.
    private var identity: [AnyHashable] {
        [day] + (reduceMotion ? content.meals.map { AnyHashable($0.id) } : [])
    }

    /// Where the photo of the new meal goes; `nil` when it does not show, or not all of it.
    nonisolated static func arrivingPhoto(
        _ arriving: HomeContent.Arriving?,
        ring: CGRect,
        size: DayRingSize,
        visibleArea: CGRect
    ) -> CGRect? {
        guard let arriving else { return nil }
        let place = DayRingLayout(kcal: arriving.kcal, goal: arriving.goal, size: size)
            .photoFrame(of: arriving.position, in: ring, size: size)
        return place.flatMap { visibleArea.contains($0) ? $0 : nil }
    }

    @ViewBuilder
    private func numbers(size: Double, alignment: HorizontalAlignment) -> some View {
        switch center {
        case let .need(goal):
            stack(alignment, above: Text("goal.about"), below: Text(verbatim: "kcal")) {
                number(goal, isApproximate: false, size: size)
            }
        case let .total(kcal, isApproximate, goal, isToday, _):
            stack(
                alignment,
                above: isToday ? Text("today.title") : Text("home.total"),
                below: goal.map { Text("home.ofGoal \(HomeText.number($0, locale: locale))") } ?? Text(verbatim: "kcal")
            ) {
                number(kcal, isApproximate: isApproximate, size: size)
            }
        case .cutlery, .outline:
            EmptyView()
        }
    }

    private func stack(
        _ alignment: HorizontalAlignment,
        above: Text,
        below: Text,
        @ViewBuilder number: () -> some View
    ) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            above
            number()
            below
        }
        .font(isLargeText ? .title3 : .subheadline)
        .foregroundStyle(PratoColor.textSecondary)
        .multilineTextAlignment(isLargeText ? .leading : .center)
    }

    private func number(_ value: Int, isApproximate: Bool, size: Double) -> some View {
        Text(verbatim: HomeText.number(value, isApproximate: isApproximate, locale: locale))
            .font(.system(size: size, weight: .bold, design: .rounded))
            .foregroundStyle(PratoColor.textPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .contentTransition(reduceMotion ? .opacity : .numericText(value: Double(value)))
    }

    /// The whole ring in one sentence; `nil` when it is only a drawing.
    private var spoken: Text? {
        switch center {
        case let .need(goal):
            return Text("home.a11y.ring.need \(goal)")
        case let .total(kcal, isApproximate, goal?, _, meals):
            return isApproximate
                ? Text("home.a11y.ring.goal.approx \(kcal) \(goal) \(meals)")
                : Text("home.a11y.ring.goal \(kcal) \(goal) \(meals)")
        case let .total(kcal, isApproximate, nil, true, meals):
            return isApproximate
                ? Text("home.a11y.ring.noGoal.approx \(kcal) \(meals)")
                : Text("home.a11y.ring.noGoal \(kcal) \(meals)")
        case let .total(kcal, isApproximate, nil, false, meals):
            return isApproximate
                ? Text("home.a11y.ring.past.approx \(kcal) \(meals)")
                : Text("home.a11y.ring.past \(kcal) \(meals)")
        case .cutlery, .outline:
            return nil
        }
    }
}
