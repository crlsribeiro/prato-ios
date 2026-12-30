import Core
import DesignSystem
import SwiftUI

/// "Cerca de 640 kcal", large, with the range small below. The number rolls from zero when it appears.
struct PhotoNumber: View {
    let summary: SpokenSummary

    @State private var shownKcal = 0
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var size = 60.0

    private var hasRange: Bool { summary.kcalLow < summary.kcalHigh }

    var body: some View {
        VStack(spacing: 2) {
            Text("photo.number.about")
                .font(.headline)
                .foregroundStyle(PratoColor.textSecondary)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(verbatim: shownKcal.formatted(.number.locale(locale)))
                    .font(.system(size: size, weight: .bold, design: .rounded))
                    .contentTransition(reduceMotion ? .opacity : .numericText(value: Double(shownKcal)))
                Text("plate.kcal")
                    .font(.title3)
                    .foregroundStyle(PratoColor.textSecondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            if hasRange {
                Text("photo.number.range \(formatted(summary.kcalLow)) \(formatted(summary.kcalHigh))")
                    .font(.subheadline)
                    .foregroundStyle(PratoColor.textSecondary)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            hasRange
                ? Text("photo.a11y.number \(summary.kcal) \(summary.kcalLow) \(summary.kcalHigh)")
                : Text("photo.a11y.number.only \(summary.kcal)")
        )
        .accessibilityAddTraits(.updatesFrequently)
        .onAppear { roll(.spring(duration: 0.9)) }
        .onChange(of: summary.kcal) { roll(.snappy) }
    }

    private func roll(_ animation: Animation) {
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : animation) { shownKcal = summary.kcal }
    }

    private func formatted(_ kcal: Int) -> String { kcal.formatted(.number.locale(locale)) }
}

/// The answer did not come from the photo. Gone as soon as the real service answers.
struct PhotoExampleNote: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("photo.example.title", systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
                .foregroundStyle(PratoColor.warning)
            Text("photo.example.body")
                .font(.subheadline)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(PratoColor.surface, in: RoundedRectangle(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(PratoColor.warning, lineWidth: 1) }
        .accessibilityElement(children: .combine)
    }
}

/// "No prato": the foods, with the doubts first, and "Faltou algo".
struct PhotoFoods: View {
    let viewModel: PhotoPlateViewModel
    let onMissing: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasEntered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("plate.foods.title")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            if viewModel.foods.isEmpty {
                Text("photo.foods.empty")
                    .font(.subheadline)
                    .foregroundStyle(PratoColor.textSecondary)
            }
            ForEach(Array(viewModel.foods.enumerated()), id: \.element.id) { index, item in
                PhotoFoodRow(item: item, viewModel: viewModel)
                    .opacity(hasEntered ? 1 : 0)
                    .offset(y: hasEntered || reduceMotion ? 0 : 24)
                    // One by one, only when the result appears.
                    .animation(.spring(duration: 0.5).delay(0.25 + Double(index) * 0.12), value: hasEntered)
            }
            Button(action: onMissing) {
                Label("photo.foods.missing", systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PratoColor.accent)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { hasEntered = true }
    }
}

/// One food: its name opens the other options and "Tirar"; in doubt, they are already in sight.
private struct PhotoFoodRow: View {
    let item: AnalyzedItem
    let viewModel: PhotoPlateViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            nameMenu
            if item.certainty == .low {
                Text("photo.food.doubt")
                    .font(.subheadline)
                    .foregroundStyle(PratoColor.warning)
                FoodChipGrid {
                    alternatives
                    removeButton
                }
                .buttonStyle(PhotoOptionStyle())
            }
            if item.food.source == .estimated {
                Text("photo.food.estimated")
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
            }
            PortionSelector(selection: portion, accessibilityLabel: Text("plate.portion.a11y.label \(item.food.name)"))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.top, 4)
        .padding(.bottom, 12)
        .background(PratoColor.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    private var nameMenu: some View {
        Menu {
            alternatives
            removeButton
        } label: {
            HStack(spacing: 8) {
                Text(verbatim: item.food.name)
                    .font(.body.weight(.semibold))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(PratoColor.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .accessibilityHint(Text("photo.a11y.food.hint"))
    }

    private var alternatives: some View {
        ForEach(Array(item.alternatives.enumerated()), id: \.offset) { index, food in
            Button { viewModel.chooseAlternative(at: index, for: item.id) } label: { Text(verbatim: food.name) }
        }
    }

    private var removeButton: some View {
        Button("photo.food.remove", role: .destructive) { viewModel.remove(item.id) }
    }

    private var portion: Binding<PortionOption> {
        Binding(get: { item.portion.option }, set: { viewModel.setPortion(Portion($0), for: item.id) })
    }
}

/// An answer to "É isto mesmo?".
private struct PhotoOptionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(configuration.role == .destructive ? PratoColor.textPrimary : PratoColor.accent)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(minHeight: 44)
            .background(PratoColor.surfaceRaised, in: RoundedRectangle(cornerRadius: 22))
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
