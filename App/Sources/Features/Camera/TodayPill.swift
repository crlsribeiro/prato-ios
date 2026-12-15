import DesignSystem
import SwiftUI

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
                .frame(minHeight: 44)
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
