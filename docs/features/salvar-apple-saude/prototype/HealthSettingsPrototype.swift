// Prototype only: "Apple Saúde" section and "Diagnóstico" in Settings (slice 2b, RN17, RN19).
import DesignSystem
import SwiftUI

struct ProtoHealthSettings: View {
    var access: ProtoHealthAccess
    var pendingCount = 0
    var showsDiagnostics = false
    /// Flag `healthKitSync` off: the section does not exist (RN1).
    var flagOn = true

    @State private var speakResult = true

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: $speakResult) { Text(verbatim: "Falar resultado") }
                        .tint(PratoColor.accent)
                } footer: {
                    Text(verbatim: "No modo silencioso o Prato não fala, a não ser que você use fones. "
                        + "Você sempre pode tocar em Ouvir de novo.")
                }
                if flagOn { healthSection }
                Section {
                    Text(verbatim: "Estimativas para referência, calculadas com a Tabela TACO (versão 4). "
                        + "O Prato não é um app médico.")
                        .font(.footnote)
                        .foregroundStyle(PratoColor.textSecondary)
                }
                if flagOn, showsDiagnostics { diagnosticsSection }
            }
            .navigationTitle(Text(verbatim: "Ajustes"))
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }

    private var healthSection: some View {
        Section {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundStyle(iconColor)
                    .accessibilityHidden(true)
                Text(verbatim: "Apple Saúde")
                Spacer()
                Text(verbatim: status)
                    .foregroundStyle(access == .authorized ? PratoColor.accent : PratoColor.textSecondary)
            }
            .accessibilityElement(children: .combine)
            if let action {
                Button {} label: { Text(verbatim: action).foregroundStyle(PratoColor.accent) }
                    .accessibilityHint(Text(verbatim: "Abre os Ajustes do iPhone."))
            }
        } footer: {
            Text(verbatim: footer)
        }
    }

    private var diagnosticsSection: some View {
        Section {
            ForEach(ProtoHealthData.counters, id: \.0) { name, value in
                LabeledContent {
                    Text(verbatim: "\(value)").monospacedDigit()
                } label: {
                    Text(verbatim: name)
                }
            }
        } header: {
            Text(verbatim: "Diagnóstico")
        } footer: {
            Text(verbatim: "Contadores só deste iPhone. Nada é enviado.")
        }
    }

    private var icon: String {
        switch access {
        case .authorized, .partial: "heart.fill"
        case .notDetermined: "heart"
        case .denied, .unavailable: "heart.slash"
        }
    }

    private var iconColor: Color {
        access == .authorized || access == .partial ? ProtoHealthColor.heart : PratoColor.textSecondary
    }

    private var status: String {
        switch access {
        case .authorized: "Ligado"
        case .partial: "Ligado em parte"
        case .denied, .notDetermined: "Desligado"
        case .unavailable: "Não disponível"
        }
    }

    private var action: String? {
        switch access {
        case .denied, .partial: "Abrir Ajustes do iPhone"
        case .notDetermined: "Ligar Apple Saúde"
        case .authorized, .unavailable: nil
        }
    }

    private var footer: String {
        switch access {
        case .authorized:
            let base = "O Prato grava calorias, proteína, carboidratos e gordura de cada refeição, "
                + "5 segundos depois de você confirmar."
            guard pendingCount > 0 else { return base }
            let pending = pendingCount == 1
                ? "1 refeição esperando para ir ao Apple Saúde."
                : "\(pendingCount) refeições esperando para ir ao Apple Saúde."
            return base + " " + pending
        case .partial:
            return "Só alguns itens estão ligados. Para mandar tudo, ligue os 4 em "
                + "Ajustes do iPhone > Privacidade e Segurança > Saúde > Prato."
        case .denied:
            return "Para ligar: Ajustes do iPhone > Privacidade e Segurança > Saúde > Prato. "
                + "O que já foi gravado continua no Apple Saúde."
        case .notDetermined:
            return "O Prato pede acesso quando você salvar a primeira refeição."
        case .unavailable:
            return "O Apple Saúde não está disponível neste iPhone."
        }
    }
}

#Preview("Ajustes: Ligado") { ProtoHealthSettings(access: .authorized) }

#Preview("Ajustes: Ligado com pendentes") { ProtoHealthSettings(access: .authorized, pendingCount: 2) }

#Preview("Ajustes: Ligado em parte") { ProtoHealthSettings(access: .partial) }

#Preview("Ajustes: Desligado") { ProtoHealthSettings(access: .denied) }

#Preview("Ajustes: Ainda não pedido") { ProtoHealthSettings(access: .notDetermined) }

#Preview("Ajustes: Não disponível") { ProtoHealthSettings(access: .unavailable) }

#Preview("Ajustes: Diagnóstico (Dev/QA)") { ProtoHealthSettings(access: .authorized, showsDiagnostics: true) }

#Preview("Ajustes: flag desligada") { ProtoHealthSettings(access: .authorized, flagOn: false) }

#Preview("Ajustes: Desligado, XXXL") {
    ProtoHealthSettings(access: .denied).dynamicTypeSize(.accessibility3)
}
