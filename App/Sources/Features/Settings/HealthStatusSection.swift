import Core
import DesignSystem
import SwiftUI

/// The five states of the "Apple Saúde" row in Settings (slice 2b, RN17 + design gap 7).
enum HealthStatus: Equatable, Sendable {
    case on
    case partial
    case off
    /// Never asked: "Desligado" with "Ligar Apple Saúde".
    case notAsked
    case unavailable

    /// The button under the row.
    enum Action: Equatable, Sendable {
        case none
        /// "Abrir Ajustes do iPhone" (only the iPhone can turn Apple Health on again, RN3).
        case openSettings
        /// "Ligar Apple Saúde": the system sheet, started by the user (RN2 still holds: never on launch).
        case turnOn
    }

    init(access: HealthAccess) {
        switch access {
        case .authorized: self = access.isPartial ? .partial : .on
        case .denied: self = .off
        case .notDetermined: self = .notAsked
        case .unavailable: self = .unavailable
        }
    }
}

/// What the section shows. Plain values, tested without UI.
struct HealthStatusModel: Equatable {
    let status: HealthStatus
    let pendingCount: Int

    init(access: HealthAccess, pendingCount: Int) {
        status = HealthStatus(access: access)
        self.pendingCount = pendingCount
    }

    var iconName: String {
        switch status {
        case .on, .partial: "heart.fill"
        case .notAsked: "heart"
        case .off, .unavailable: "heart.slash"
        }
    }

    /// Pink heart only when something goes to Apple Health; the state is never color only (icon + text).
    var iconIsHealth: Bool { status == .on || status == .partial }

    var statusIsAccent: Bool { status == .on }

    var statusKey: String {
        switch status {
        case .on: "settings.health.on"
        case .partial: "settings.health.partial"
        case .off, .notAsked: "settings.health.off"
        case .unavailable: "settings.health.unavailable"
        }
    }

    var footerKey: String {
        switch status {
        case .on: "settings.health.onFooter"
        case .partial: "settings.health.partialFooter"
        case .off: "settings.health.offFooter"
        case .notAsked: "settings.health.notAskedFooter"
        case .unavailable: "settings.health.unavailableBody"
        }
    }

    var action: HealthStatus.Action {
        switch status {
        case .partial, .off: .openSettings
        case .notAsked: .turnOn
        case .on, .unavailable: .none
        }
    }

    /// "N refeições esperando para ir ao Apple Saúde." while something goes to Apple Health.
    var pendingLine: Int? {
        iconIsHealth && pendingCount > 0 ? pendingCount : nil
    }
}

/// "Apple Saúde" in Settings: status, the button of the state and the footer. Read again each time
/// Settings opens and when the app comes back from the iPhone Settings.
struct HealthStatusSection: View {
    let health: HealthSyncCoordinator

    @State private var model: HealthStatusModel?
    @State private var isTurningOn = false
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    /// Flag off: the section does not exist (RN1).
    static func isVisible(health: HealthSyncCoordinator?) -> Bool {
        health != nil
    }

    var body: some View {
        HealthStatusContent(
            model: model,
            isTurningOn: isTurningOn,
            onOpenSettings: openIPhoneSettings,
            onTurnOn: turnOn
        )
        .task { model = await health.settingsStatus() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { model = await health.settingsStatus() }
        }
    }

    private func openIPhoneSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }

    private func turnOn() {
        isTurningOn = true
        Task {
            model = await health.turnOnFromSettings()
            isTurningOn = false
        }
    }
}

/// The section itself, from a model (`nil` = still reading: skeleton).
struct HealthStatusContent: View {
    let model: HealthStatusModel?
    var isTurningOn = false
    let onOpenSettings: () -> Void
    let onTurnOn: () -> Void

    var body: some View {
        Section {
            statusRow
            if let model {
                actionButton(model.action)
            }
        } footer: {
            footer
        }
    }

    private var statusRow: some View {
        HStack(spacing: 12) {
            Image(systemName: model?.iconName ?? "heart")
                .foregroundStyle(model?.iconIsHealth == true ? PratoColor.healthHeart : PratoColor.textSecondary)
                .accessibilityHidden(true)
            Text("settings.health")
            Spacer()
            Text(LocalizedStringKey(model?.statusKey ?? "settings.health.off"))
                .foregroundStyle(model?.statusIsAccent == true ? PratoColor.accent : PratoColor.textSecondary)
                .skeleton(isActive: model == nil)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func actionButton(_ action: HealthStatus.Action) -> some View {
        switch action {
        case .none:
            EmptyView()
        case .openSettings:
            Button(action: onOpenSettings) {
                Text("settings.health.openSettings").foregroundStyle(PratoColor.accent)
            }
            .accessibilityHint(Text("settings.health.openSettings.hint"))
        case .turnOn:
            Button(action: onTurnOn) {
                Text("settings.health.turnOn").foregroundStyle(PratoColor.accent)
            }
            .disabled(isTurningOn)
        }
    }

    @ViewBuilder
    private var footer: some View {
        if let model {
            VStack(alignment: .leading, spacing: 4) {
                Text(LocalizedStringKey(model.footerKey))
                if let pending = model.pendingLine {
                    Text("settings.health.pending \(pending)")
                }
            }
        }
    }
}

#if DEBUG
/// Previews have nowhere to go.
private func stayInPreview() {
    // Nothing to open in a preview.
}

@MainActor
private func previewForm(_ model: HealthStatusModel?) -> some View {
    NavigationStack {
        Form {
            HealthStatusContent(model: model, onOpenSettings: stayInPreview, onTurnOn: stayInPreview)
        }
        .navigationTitle(Text("settings.title"))
        .navigationBarTitleDisplayMode(.inline)
    }
    .preferredColorScheme(.dark)
}

#Preview("Ajustes: Ligado") {
    previewForm(HealthStatusModel(access: .authorized(Set(HealthNutrient.allCases)), pendingCount: 0))
}

#Preview("Ajustes: Ligado com pendentes") {
    previewForm(HealthStatusModel(access: .authorized(Set(HealthNutrient.allCases)), pendingCount: 2))
}

#Preview("Ajustes: Ligado em parte") { previewForm(HealthStatusModel(access: .authorized([.energy]), pendingCount: 0)) }

#Preview("Ajustes: Desligado") { previewForm(HealthStatusModel(access: .denied, pendingCount: 0)) }

#Preview("Ajustes: Ainda não pedido") { previewForm(HealthStatusModel(access: .notDetermined, pendingCount: 0)) }

#Preview("Ajustes: Não disponível") { previewForm(HealthStatusModel(access: .unavailable, pendingCount: 0)) }

#Preview("Ajustes: Carregando") { previewForm(nil) }

#Preview("Ajustes: Desligado, XXXL") {
    previewForm(HealthStatusModel(access: .denied, pendingCount: 0)).dynamicTypeSize(.accessibility3)
}
#endif
