import DesignSystem
import SwiftUI

/// Where the notice cards go on top of a screen: below the "Hoje" pill of the camera, with the
/// same 12 pt that separates the parts of a card. The pill grows with the text size.
enum NoticePlacement {
    static let gap: CGFloat = 12
    static let pillTop: CGFloat = 8
    static let pillMinHeight: CGFloat = 44
    /// Line height of the pill text (`.subheadline`) at the default size.
    static let pillLineHeight: CGFloat = 20

    /// - Parameter header: the end of the top of the home, which is there instead of the pill.
    static func top(pillLineHeight: CGFloat, below header: CGFloat? = nil) -> CGFloat {
        if let header { return header + gap }
        return pillTop + max(pillMinHeight, pillLineHeight) + gap
    }
}

/// Glass pill on top of the camera: "Hoje · 1.240 kcal" (or "Hoje" on an empty day). Opens the day list.
/// With a photo estimate today it says "Hoje · ~1.280 kcal", like the day summary.
struct TodayPill: View {
    let total: DayTotal?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            label
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(PratoColor.textPrimary)
                .shadow(color: .black.opacity(0.5), radius: 3)
                .padding(.horizontal, 16)
                .frame(minHeight: NoticePlacement.pillMinHeight)
                .pratoGlass()
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }

    private var label: Text {
        guard let total else { return Text("camera.todayPill.empty") }
        let kcal = total.kcal.formatted()
        return total.isApproximate ? Text("camera.todayPill.approx \(kcal)") : Text("camera.todayPill \(kcal)")
    }

    private var accessibilityLabel: Text {
        guard let total else { return Text("camera.a11y.todayPill.empty") }
        return total.isApproximate
            ? Text("camera.a11y.todayPill.approx \(total.kcal)")
            : Text("camera.a11y.todayPill \(total.kcal)")
    }
}
