// Prototype only: camera screen (fake viewfinder), permission denied state and the navigable flow.
import DesignSystem
import SwiftUI

struct ProtoCameraScreen: View {
    var isDenied = false
    var onShutter: () -> Void = {}
    var onToday: () -> Void = {}

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(white: 0.18), Color(white: 0.05)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            if isDenied {
                deniedCard
            } else {
                Circle()
                    .strokeBorder(PratoColor.textPrimary.opacity(0.3), lineWidth: 1)
                    .frame(width: 280, height: 280)
                    .overlay { Text(verbatim: "Enquadre o prato").foregroundStyle(PratoColor.textPrimary) }
            }
            VStack {
                topBar
                Spacer()
                bottomBar
            }
            .padding(.horizontal, 20)
        }
        .preferredColorScheme(.dark)
    }

    private var topBar: some View {
        HStack {
            Button(action: onToday) {
                Text(verbatim: "Hoje · 1.020 kcal")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .pratoGlass()
            }
            Spacer()
            Image(systemName: "bolt.slash")
                .frame(width: 44, height: 44)
                .pratoGlass(in: Circle())
                .accessibilityLabel(Text(verbatim: "Flash desligado"))
        }
        .foregroundStyle(PratoColor.textPrimary)
    }

    private var bottomBar: some View {
        HStack {
            Image(systemName: "photo.on.rectangle")
                .frame(width: 48, height: 48)
                .accessibilityLabel(Text(verbatim: "Escolher da galeria"))
            Spacer()
            Button(action: onShutter) {
                Circle()
                    .fill(PratoColor.accent)
                    .padding(6)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 4))
                    .frame(width: 76, height: 76)
            }
            .disabled(isDenied)
            .accessibilityLabel(Text(verbatim: "Tirar foto do prato"))
            Spacer()
            Color.clear.frame(width: 48, height: 48)
        }
        .padding(16)
        .foregroundStyle(PratoColor.textPrimary)
        .pratoGlass(in: RoundedRectangle(cornerRadius: 32))
    }

    private var deniedCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "camera.fill")
                .font(.largeTitle)
                .foregroundStyle(PratoColor.textSecondary)
                .accessibilityHidden(true)
            Text(verbatim: "O Prato precisa da câmera para ver seu prato.")
                .font(.headline)
                .multilineTextAlignment(.center)
            Text(verbatim: "A foto fica só no seu iPhone.")
                .font(.subheadline)
                .foregroundStyle(PratoColor.textSecondary)
            ProtoPrimaryButton(title: "Abrir Ajustes") {}
            Button(action: {}, label: { Text(verbatim: "Escolher da galeria") })
                .foregroundStyle(PratoColor.accent)
                .frame(minHeight: 44)
        }
        .foregroundStyle(PratoColor.textPrimary)
        .padding(24)
        .pratoGlass(in: RoundedRectangle(cornerRadius: 28))
        .padding(24)
    }
}

/// Navigable flow: Câmera → Prato → Hoje, all with fake data.
struct ProtoFlow: View {
    private enum Step { case camera, plate, today }

    @State private var step: Step = .camera
    @State private var meals = ProtoData.sampleMeals
    @State private var showsUndo = false

    var body: some View {
        switch step {
        case .camera:
            ProtoCameraScreen(onShutter: { go(.plate) }, onToday: { go(.today) })
        case .plate:
            ProtoPlateScreen(onCancel: { go(.camera) }, onConfirm: confirm)
        case .today:
            ProtoTodayScreen(meals: meals, showsUndo: showsUndo, onCamera: { go(.camera) })
        }
    }

    private func go(_ next: Step) {
        withAnimation(.snappy) { step = next }
    }

    private func confirm(_ result: ProtoResult) {
        meals.insert(ProtoMeal(time: "12:47", result: result), at: 0)
        showsUndo = true
        go(.today)
    }
}

#Preview("Fluxo navegável") {
    ProtoFlow()
}

#Preview("Câmera") {
    ProtoCameraScreen()
}

#Preview("Câmera negada") {
    ProtoCameraScreen(isDenied: true)
}
