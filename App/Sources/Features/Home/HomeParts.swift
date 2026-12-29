import Core
import DesignSystem
import SwiftUI

/// How much water for today, in liters and in glasses. Without a button until glasses can be counted (RN26).
struct HomeWaterCard: View {
    let water: WaterTarget

    @Environment(\.locale) private var locale

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "drop.fill")
                .font(.title2)
                .foregroundStyle(PratoColor.scaleLow)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("home.water.need \(GoalFormat.liters(water.milliliters, locale: locale))")
                    .font(.title3.bold())
                    .foregroundStyle(PratoColor.textPrimary)
                Text("home.water.glasses \(water.glasses)")
                    .font(.subheadline)
                    .foregroundStyle(PratoColor.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(20)
        .background(PratoColor.surfaceRaised, in: RoundedRectangle(cornerRadius: 24))
        .accessibilityElement(children: .combine)
    }
}

/// The photo of a meal in the list and in the ring or, without one, the drawing of a plate.
struct HomeMealPhoto: View {
    let meal: HomeMeal
    let diameter: Double

    var body: some View {
        MealThumbnail(jpeg: meal.record.thumbnailJPEG, isOutlined: true)
            .frame(width: diameter, height: diameter)
            // The drawing stays inside its circle, whatever the text size.
            .font(.system(size: diameter * 0.39))
    }
}

/// A meal by its foods, with the time and the calories. A photo estimate also has its range.
struct HomeMealRow: View {
    let meal: HomeMeal

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale

    var body: some View {
        HStack(alignment: typeSize.isAccessibilitySize ? .top : .center, spacing: 12) {
            HomeMealPhoto(meal: meal, diameter: 44)
            VStack(alignment: .leading, spacing: 2) {
                title
                    .font(.headline)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                if typeSize.isAccessibilitySize { calories }
                timeLine
                    .font(.subheadline)
                    .foregroundStyle(PratoColor.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !typeSize.isAccessibilitySize { calories }
        }
        .foregroundStyle(PratoColor.textPrimary)
        .padding(.vertical, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    private var title: Text {
        switch meal.title {
        case .foods: Text(verbatim: meal.title.joined(locale: locale))
        case let .more(names, count): Text("home.meal.more \(names) \(count)")
        case .unnamed: Text("home.meal.unnamed")
        }
    }

    private var calories: some View {
        HomeText.kcal(meal.numbers.kcal, isApproximate: meal.numbers.kcalRange != nil, locale: locale)
            .font(.headline)
    }

    private var time: String {
        meal.record.takenAt.formatted(date: .omitted, time: .shortened)
    }

    private var timeLine: Text {
        guard let range = meal.numbers.kcalRange else { return Text(verbatim: time) }
        let low = HomeText.number(range.lowerBound, locale: locale)
        return Text("home.meal.range \(time) \(low) \(HomeText.number(range.upperBound, locale: locale))")
    }

    private var spoken: Text {
        guard let range = meal.numbers.kcalRange else {
            return Text("home.a11y.meal \(title) \(time) \(meal.numbers.kcal)")
        }
        return Text("home.a11y.meal.photo \(title) \(time) \(range.lowerBound) \(range.upperBound)")
    }
}

/// "Proteína 52 g · Carboidrato 120 g · Gordura 38 g"
struct HomeMacrosLine: View {
    let macros: HomeContent.Macros

    @Environment(\.locale) private var locale

    var body: some View {
        Text("home.macros \(grams(macros.protein)) \(grams(macros.carbs)) \(grams(macros.fat))")
            .font(.footnote)
            .foregroundStyle(PratoColor.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func grams(_ value: Int) -> String {
        HomeText.number(value, isApproximate: macros.isApproximate, locale: locale) + " g"
    }
}

/// The camera in the middle; the day before on the left and, in a past day, the next one on the right.
struct HomeBar: View {
    static let height = 104.0

    let canGoForward: Bool
    let glows: Bool
    /// The button is on its way to the camera, drawn above.
    let isButtonAway: Bool
    let onButtonFrame: (CGRect) -> Void
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onOpenCamera: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ShutterButton(opensCamera: true, glows: glows, action: onOpenCamera)
            .accessibilityLabel(Text("today.cta.camera"))
            .accessibilitySortPriority(1)
            .opacity(isButtonAway ? 0 : 1)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { onButtonFrame($0) }
            .frame(maxWidth: .infinity)
            .overlay(alignment: .leading) {
                side("chevron.left", "home.previous", spoken: "today.a11y.previousDay", action: onPrevious)
            }
            .overlay(alignment: .trailing) {
                if canGoForward {
                    side("chevron.right", "home.next", spoken: "today.a11y.nextDay", action: onNext)
                }
            }
            .frame(height: Self.height)
            .accessibilityElement(children: .contain)
    }

    private func side(
        _ systemImage: String,
        _ title: LocalizedStringKey,
        spoken: LocalizedStringKey,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(PratoColor.textPrimary)
                if !typeSize.isAccessibilitySize {
                    Text(title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(PratoColor.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .frame(minWidth: 72, maxWidth: 96, minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(spoken))
        // Voice Control also answers to what is written.
        .accessibilityInputLabels([Text(title), Text(spoken)])
        .accessibilityShowsLargeContentViewer { Label(title, systemImage: systemImage) }
    }
}

/// The shape of the home while the day loads. A quick read never shows it.
struct HomeSkeleton: View {
    let size: DayRingSize

    @State private var isLate = false

    var body: some View {
        VStack(spacing: 24) {
            DayRing(kcal: [], goal: 1, size: size) { _ in EmptyView() } center: { EmptyView() }
            ForEach(0 ..< 3, id: \.self) { _ in
                HomeMealRow(meal: HomeMeal(.placeholder, foodNames: { _ in [] }))
            }
        }
        .skeleton(isActive: true)
        .opacity(isLate ? 1 : 0)
        .task {
            try? await Task.sleep(for: LoginTiming.loadingDelay)
            isLate = true
        }
    }
}
