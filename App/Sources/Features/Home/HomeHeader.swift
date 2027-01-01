import Core
import DesignSystem
import SwiftUI

/// The sentence of the day and, on the right, the person: opens "Minha conta".
struct HomeHeader: View {
    let top: HomeContent.Top
    /// First name, when Apple gave it.
    let name: String?
    let onSettings: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 16))
        layout {
            sentence.frame(maxWidth: .infinity, alignment: .leading)
            avatar
        }
    }

    private var sentence: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let small {
                small
                    .font(.subheadline)
                    .foregroundStyle(PratoColor.textSecondary)
            }
            title
                .font(.title.bold())
                .foregroundStyle(PratoColor.textPrimary)
                .contentTransition(reduceMotion ? .opacity : .numericText())
            if top == .above {
                Text("home.above.body")
                    .font(.subheadline)
                    .foregroundStyle(PratoColor.textSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: spokenSentence == nil ? .combine : .ignore)
        .accessibilityLabel(spokenSentence ?? Text(verbatim: ""), isEnabled: spokenSentence != nil)
        .accessibilityAddTraits(.isHeader)
    }

    private var small: Text? {
        switch top {
        case let .need(greeting), let .firstMeal(greeting): greetingText(greeting)
        case .left: Text("home.left")
        case .near, .above, .greeting, .past: nil
        }
    }

    private var title: Text {
        switch top {
        case .need: Text("home.need")
        case let .left(kcal, isApproximate): HomeText.kcal(kcal, isApproximate: isApproximate, locale: locale)
        case .near: Text("home.near")
        case .above: Text("home.above")
        case let .greeting(greeting): greetingText(greeting)
        case .firstMeal: Text("home.empty.noGoal")
        case let .past(day): day.text
        }
    }

    /// "~" is read as "cerca de".
    private var spokenSentence: Text? {
        guard case let .left(kcal, isApproximate) = top else { return nil }
        return isApproximate ? Text("home.a11y.left.approx \(kcal)") : Text("home.a11y.left \(kcal)")
    }

    private func greetingText(_ greeting: DayGreeting) -> Text {
        guard let name else { return Text(LocalizedStringKey(greeting.homeKey)) }
        return switch greeting {
        case .morning: Text("home.greeting.morning.named \(name)")
        case .afternoon: Text("home.greeting.afternoon.named \(name)")
        case .evening: Text("home.greeting.evening.named \(name)")
        }
    }

    private var avatar: some View {
        Button(action: onSettings) {
            PlateMark(diameter: 48, progress: PlateMarkGeometry.closedProgress, glows: false) {
                Group {
                    if let initial = name?.first {
                        Text(verbatim: String(initial).uppercased())
                    } else {
                        Image(systemName: "person.fill")
                    }
                }
                // Fixed, like the ring around it: it is a drawing, and the label says it in words.
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(PratoColor.textPrimary)
            }
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("account.screen.title"))
    }
}

enum HomeText {
    static func kcal(_ value: Int, isApproximate: Bool, locale: Locale) -> Text {
        let number = number(value, locale: locale)
        return isApproximate ? Text("home.kcal.approx \(number)") : Text("home.kcal \(number)")
    }

    static func number(_ value: Int, locale: Locale) -> String {
        value.formatted(.number.locale(locale))
    }

    static func number(_ value: Int, isApproximate: Bool, locale: Locale) -> String {
        (isApproximate ? "~" : "") + number(value, locale: locale)
    }
}
