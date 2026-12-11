// Prototype only: navigable first save (02-design.md, "Validação da premissa RN7").
// Confirm → meal lands → 600 ms → fake system sheet → closes → 5 s undo → writing → heart.
import DesignSystem
import SwiftUI

struct ProtoFirstSaveFlow: View {
    @State private var meals: [String] = ["08:10 · 320 kcal"]
    @State private var phase: ProtoToastPhase?
    @State private var access: ProtoHealthAccess = .notDetermined
    @State private var showsSystemSheet = false
    @State private var healthOffShownThisSession = false
    @State private var showsHealthOffLine = false
    @State private var successfulWrites = 0
    @State private var flow: Task<Void, Never>?
    @State private var mealToDelete: String?

    var body: some View {
        ZStack(alignment: .bottom) {
            PratoColor.background.ignoresSafeArea()
            List {
                ForEach(meals, id: \.self) { meal in
                    Text(verbatim: meal)
                        .listRowBackground(Color.clear)
                        .swipeActions {
                            Button(role: .destructive) { mealToDelete = meal } label: { Text(verbatim: "Apagar") }
                        }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)

            VStack(spacing: 12) {
                if let phase {
                    ProtoHealthSaveToast(
                        phase: phase,
                        showsHealthOff: showsHealthOffLine,
                        onUndo: undo
                    )
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                Button(action: confirm) {
                    Label { Text(verbatim: "Confirmar (simular)") } icon: { Image(systemName: "checkmark") }
                }
                .buttonStyle(PrimaryActionButtonStyle())
                Picker(selection: $access) {
                    ForEach(ProtoHealthAccess.allCases) { Text(verbatim: $0.rawValue).tag($0) }
                } label: { Text(verbatim: "Permissão") }
                .pickerStyle(.segmented)
            }
            .padding(20)
        }
        .foregroundStyle(PratoColor.textPrimary)
        .animation(.spring(duration: 0.4), value: phase)
        .animation(.spring(duration: 0.4), value: meals)
        .sensoryFeedback(.success, trigger: meals.count)
        .sensoryFeedback(.impact(weight: .light), trigger: phase == .inHealth)
        .fullScreenCover(isPresented: $showsSystemSheet) {
            ProtoSystemHealthSheet { allowed in
                access = allowed ? .authorized : .denied
                healthOffShownThisSession = !allowed
                showsSystemSheet = false
            }
        }
        .confirmationDialog(
            Text(verbatim: "Apagar esta refeição?"),
            isPresented: Binding(get: { mealToDelete != nil }, set: { if !$0 { mealToDelete = nil } }),
            titleVisibility: .visible
        ) {
            Button(role: .destructive) {
                meals.removeAll { $0 == mealToDelete }
            } label: { Text(verbatim: "Apagar") }
        } message: {
            if access == .authorized { Text(verbatim: "Ela também sai do Apple Saúde.") }
        }
        .preferredColorScheme(.dark)
    }

    private func confirm() {
        flow?.cancel()
        meals.insert("12:47 · 640 kcal · #\(meals.count)", at: 0)
        flow = Task { await runFlow() }
    }

    private func runFlow() async {
        let firstTime = access == .notDetermined
        showsHealthOffLine = false
        if firstTime {
            try? await Task.sleep(for: .milliseconds(400))
            phase = .waitingForPermission
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled, phase != nil else { return }
            showsSystemSheet = true
            while showsSystemSheet { try? await Task.sleep(for: .milliseconds(100)) }
        } else if access == .denied, !healthOffShownThisSession {
            showsHealthOffLine = true
            healthOffShownThisSession = true
        }
        // The countdown only starts now: toast visible, app active, sheet closed.
        phase = .counting(UndoCountdown(startedAt: .now))
        try? await Task.sleep(for: .seconds(5))
        guard !Task.isCancelled else { return }
        guard access == .authorized || access == .partial else { phase = nil; return }
        phase = .writing
        try? await Task.sleep(for: .milliseconds(400))
        successfulWrites += 1
        if successfulWrites <= 3 {
            phase = .inHealth
            try? await Task.sleep(for: .seconds(1.5))
        }
        phase = nil
    }

    private func undo() {
        flow?.cancel()
        phase = nil
        if !meals.isEmpty { meals.removeFirst() }
    }
}

/// Stand-in for the iOS Health authorization sheet (the real one cannot be styled).
struct ProtoSystemHealthSheet: View {
    let onFinish: (Bool) -> Void
    @State private var allOn = false

    private let types = ["Carboidratos", "Energia Ingerida", "Gordura Total", "Proteína"]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(verbatim: "Para gravar no Apple Saúde as calorias, proteína, carboidratos e gordura "
                        + "das refeições que você confirmar, com o horário da foto.")
                        .font(.footnote)
                }
                Section {
                    Button { allOn.toggle() } label: { Text(verbatim: allOn ? "Desativar Tudo" : "Ativar Tudo") }
                } header: {
                    Text(verbatim: "Permitir que “Prato” grave dados:")
                }
                Section {
                    ForEach(types, id: \.self) { type in
                        Toggle(isOn: .constant(allOn)) { Text(verbatim: type) }
                    }
                }
            }
            .navigationTitle(Text(verbatim: "Acesso ao Saúde"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { onFinish(false) } label: { Text(verbatim: "Não Permitir") }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { onFinish(allOn) } label: { Text(verbatim: "Permitir") }
                }
            }
        }
    }
}

#Preview("Primeiro salvamento (navegável)") { ProtoFirstSaveFlow() }

#Preview("Sheet do sistema (simulado)") { ProtoSystemHealthSheet { _ in } }
