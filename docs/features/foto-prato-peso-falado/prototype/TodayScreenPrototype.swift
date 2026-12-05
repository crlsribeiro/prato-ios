// Prototype only: "Hoje" list, empty state and undo toast, with fake data.
import DesignSystem
import SwiftUI

struct ProtoTodayScreen: View {
    var meals: [ProtoMeal] = ProtoData.sampleMeals
    var showsUndo = false
    var healthDenied = false
    var onCamera: () -> Void = {}

    var body: some View {
        ZStack(alignment: .bottom) {
            PratoColor.background.ignoresSafeArea()
            if meals.isEmpty {
                emptyState
            } else {
                list
            }
            VStack(spacing: 12) {
                if showsUndo { undoToast }
                if !meals.isEmpty { cameraButton }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
        .foregroundStyle(PratoColor.textPrimary)
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack {
            Image(systemName: "chevron.left").accessibilityLabel(Text(verbatim: "Dia anterior"))
            Spacer()
            Text(verbatim: "Hoje").font(.headline)
            Spacer()
            Image(systemName: "gearshape").accessibilityLabel(Text(verbatim: "Ajustes"))
        }
        .padding(.vertical, 8)
    }

    private var summary: some View {
        let total = meals.reduce(0) { $0 + $1.result.kcal }
        let hasEstimate = meals.contains { $0.result.confidence == .photo }
        return VStack(spacing: 4) {
            Text(verbatim: "\(hasEstimate ? "~" : "")\(total) kcal")
                .font(.system(size: 44, weight: .bold, design: .rounded))
            if hasEstimate {
                Text(verbatim: "inclui estimativas pela foto")
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    private var list: some View {
        ScrollView {
            VStack(spacing: 12) {
                header
                summary
                ForEach(meals) { meal in row(meal) }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 140)
        }
    }

    private func row(_ meal: ProtoMeal) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(LinearGradient(colors: [.orange, .brown], startPoint: .top, endPoint: .bottom))
                .frame(width: 44, height: 44)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: meal.time).font(.subheadline).foregroundStyle(PratoColor.textSecondary)
                Text(verbatim: meal.result.confidence == .weighed
                    ? "\(meal.result.kcal) kcal"
                    : "\(meal.result.kcalLow)–\(meal.result.kcalHigh) kcal")
                    .font(.headline)
            }
            Spacer()
            ProtoConfidenceBadge(confidence: meal.result.confidence, compact: true)
        }
        .padding(12)
        .background(PratoColor.surface, in: RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "fork.knife.circle")
                .font(.system(size: 64, weight: .thin))
                .foregroundStyle(PratoColor.accent)
                .accessibilityHidden(true)
            Text(verbatim: "Nada registrado hoje.").font(.title3.weight(.semibold))
            Text(verbatim: "Fotografe seu prato e ouça as calorias em segundos.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(PratoColor.textSecondary)
            cameraButton.padding(.top, 8)
        }
        .padding(32)
        .frame(maxHeight: .infinity)
    }

    private var cameraButton: some View {
        ProtoPrimaryButton(title: "Fotografar prato", action: onCamera)
    }

    private var undoToast: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: healthDenied ? "Refeição salva no Prato." : "Refeição salva.")
                    .font(.subheadline.weight(.semibold))
                if healthDenied {
                    Text(verbatim: "O Apple Saúde está desligado para o Prato.")
                        .font(.footnote)
                        .foregroundStyle(PratoColor.textSecondary)
                }
            }
            Spacer()
            if healthDenied {
                Button(action: {}, label: { Text(verbatim: "Ajustes") })
            }
            Button(action: {}, label: { Text(verbatim: "Desfazer").bold() })
                .foregroundStyle(PratoColor.accent)
        }
        .padding(14)
        .pratoGlass(in: RoundedRectangle(cornerRadius: 18))
    }
}

#Preview("Hoje com refeições") {
    ProtoTodayScreen()
}

#Preview("Dia vazio") {
    ProtoTodayScreen(meals: [])
}

#Preview("Acabou de salvar") {
    ProtoTodayScreen(showsUndo: true)
}

#Preview("Saúde negado") {
    ProtoTodayScreen(showsUndo: true, healthDenied: true)
}
