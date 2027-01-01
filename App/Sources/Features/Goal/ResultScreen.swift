import Core
import DesignSystem
import SwiftUI

extension GoalResult {
    /// What is said under the ring. The reason never says which health situation it was (RN8).
    var explanationKeys: [String] {
        switch note {
        case nil: []
        case .noCut: ["goal.result.noCut"]
        case .noCut60: ["goal.result.noCut60"]
        case .lowBMI: ["goal.result.lowBMI"]
        case .highBMI: ["goal.result.highBMI"]
        case .health: ["goal.result.health", "goal.result.healthWater"]
        case .minor: ["goal.result.minor"]
        }
    }

    /// Without any, there is no estimate to explain.
    var hasNumbers: Bool {
        calories != nil || water != nil || bmi != nil
    }
}

/// "Seu ponto de partida": how much the person needs and where it comes from. The numbers come ready from
/// `GoalCalculator`; nothing is saved before "Começar".
struct ResultScreen: View {
    let model: QuestionnaireModel
    let result: GoalResult
    let name: String?

    @State private var showsHow = false
    @State private var pageHeight = 0.0
    @AccessibilityFocusState private var focus: FocusTarget?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum FocusTarget {
        case title
        case failure
    }

    /// Shorter than this (iPhone SE), the ring is smaller.
    private static let compactHeight = 640.0

    var body: some View {
        ScrollViewReader { scroll in
            QuestionnaireScroll {
                VStack(alignment: isLargeText ? .leading : .center, spacing: isLargeText ? 24 : 18) {
                    title
                    GoalRing(goal: result.calories?.goal, isCompact: pageHeight > 0 && pageHeight < Self.compactHeight)
                    if !result.explanationKeys.isEmpty { explanation }
                    if result.hasNumbers {
                        VStack(spacing: 14) {
                            if let bmi = result.bmi { BMICard(bmi: bmi) }
                            ResultValues(result: result)
                        }
                    }
                    if model.didFailToSave {
                        ResultFailureNotice(model: model)
                            .accessibilityFocused($focus, equals: .failure)
                            // Scrolling to it stops above the fade of the button.
                            .padding(.bottom, 20)
                            .id(FocusTarget.failure)
                    } else {
                        footer
                    }
                }
                .frame(maxWidth: .infinity, alignment: isLargeText ? .leading : .center)
                // The bar above already gives this room: with it, everything fits in 390 × 844.
                .padding(.top, -12)
                .padding(.bottom, -8)
            } actions: {
                PrimaryActionButton(model.didFailToSave ? "action.tryAgain" : "goal.start", action: model.start)
            }
            .onChange(of: model.failedSaves) {
                withAnimation(reduceMotion ? nil : .default) { scroll.scrollTo(FocusTarget.failure, anchor: .bottom) }
                focus = .failure
            }
        }
        .onGeometryChange(for: Double.self) { $0.size.height } action: { pageHeight = $0 }
        .sensoryFeedback(.error, trigger: model.failedSaves)
        .sheet(isPresented: $showsHow) { HowSheet() }
        .onAppear { focus = .title }
    }

    private var isLargeText: Bool { dynamicTypeSize.isAccessibilitySize }

    private var title: some View {
        (name.map { Text("goal.result.title.named \($0)") } ?? Text("goal.result.title"))
            .font(.title.bold())
            .foregroundStyle(PratoColor.textPrimary)
            .multilineTextAlignment(isLargeText ? .leading : .center)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
            .accessibilityFocused($focus, equals: .title)
    }

    /// Without a goal, this is the answer: it is the size of a normal text.
    private var explanation: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(result.explanationKeys, id: \.self) { Text(LocalizedStringKey($0)) }
        }
        .font(result.calories == nil ? .body : .subheadline)
        .foregroundStyle(result.calories == nil ? PratoColor.textPrimary : PratoColor.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var footer: some View {
        VStack(alignment: isLargeText ? .leading : .center, spacing: 0) {
            if result.hasNumbers {
                Text("goal.result.estimate")
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button { showsHow = true } label: {
                Text("how.title")
                    .font(.subheadline.weight(.semibold))
                    .underline()
                    .foregroundStyle(PratoColor.accent)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .multilineTextAlignment(isLargeText ? .leading : .center)
    }
}

/// What the body uses and the water. A number that does not exist has no row.
private struct ResultValues: View {
    let result: GoalResult

    @Environment(\.locale) private var locale

    var body: some View {
        if let water = result.water {
            VStack(spacing: 12) {
                if let calories = result.calories {
                    row("goal.result.resting", value: kcal(calories.resting))
                    separator
                    row("goal.result.routine", value: kcal(calories.routine))
                    separator
                }
                row("goal.result.water", value: Text(
                    "goal.result.water.value \(GoalFormat.liters(water.milliliters, locale: locale)) \(water.glasses)"
                ))
            }
            .resultCard()
        }
    }

    /// On screen, the estimate sentence is worth for all of them; for who listens, each one says it.
    private func row(_ title: LocalizedStringKey, value: Text) -> some View {
        ValueRow(title: Text(title), value: value, spokenValue: Text("goal.about") + Text(verbatim: " ") + value)
    }

    private func kcal(_ value: Int) -> Text {
        Text("today.meal.kcal \(value.formatted(.number.locale(locale)))")
    }

    private var separator: some View {
        Rectangle()
            .fill(PratoColor.textSecondary.opacity(0.2))
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}

enum GoalFormat {
    /// "1,6": always with one decimal.
    static func liters(_ milliliters: Int, locale: Locale) -> String {
        (Double(milliliters) / 1000).formatted(.number.precision(.fractionLength(1)).locale(locale))
    }

    /// Always with one decimal: "25,0".
    static func bmi(_ bmi: BodyMassIndex, locale: Locale) -> String {
        (Double(bmi.tenths) / 10).formatted(.number.precision(.fractionLength(1)).locale(locale))
    }

    /// As the person types it: "68" or "68,1".
    static func weight(tenths: Int, locale: Locale) -> String {
        (Double(tenths) / 10).formatted(.number.precision(.fractionLength(0 ... 1)).locale(locale))
    }
}

/// Nothing was saved: try again, or go on without the new goal.
private struct ResultFailureNotice: View {
    let model: QuestionnaireModel

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label {
                Text("goal.saveFailed")
                    .foregroundStyle(PratoColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "exclamationmark.triangle").foregroundStyle(PratoColor.warning)
            }
            .font(.subheadline)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 24) { buttons }
                VStack(alignment: .leading, spacing: 0) { buttons }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pratoGlass(in: RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private var buttons: some View {
        button("action.tryAgain", action: model.start)
        // With a goal already saved, leaving keeps it: "without a goal" would not be true.
        button(model.keepsSavedGoal ? "action.cancel" : "goal.continueWithout", action: model.leaveWithoutSaving)
    }

    private func button(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(PratoColor.accent)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
