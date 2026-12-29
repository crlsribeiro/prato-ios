import Core
import DesignSystem
import SwiftUI

/// 2b. "Sobre você": age, height, weight and sex. The rules are in `MeasuresForm`.
struct MeasuresStep: View {
    @Bindable var model: QuestionnaireModel

    @FocusState private var focus: MeasuresForm.Field?
    @AccessibilityFocusState private var spokenFocus: SpokenFocus?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    private enum SpokenFocus {
        case error
        case action
    }

    private var form: MeasuresForm { model.form }

    var body: some View {
        ScrollViewReader { scroll in
            QuestionnairePage(step: 2, title: Text("goal.measures.title"), message: Text("goal.measures.body")) {
                VStack(alignment: .leading, spacing: 16) {
                    if model.measuresWereCleared { clearedNote }
                    grid
                    if form.isMinor {
                        minorNote
                    } else {
                        errorMessage
                        QuestionnaireFootnote(text: Text("goal.sex.help"))
                    }
                    QuestionnaireFootnote(text: Text("goal.measures.privacy"), systemImage: "lock")
                }
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: form.isMinor)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: form.error)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: model.measuresWereCleared)
            } actions: {
                PrimaryActionButton(actionKey, action: act)
                    .accessibilityFocused($spokenFocus, equals: .action)
            }
            .onChange(of: focus) { old, new in
                if let old { leave(old) }
                show(new, in: scroll)
            }
            // Only now the free height is known: with large text, the first cell would stay behind the button.
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in
                show(focus, in: scroll)
            }
            .onChange(of: form.warnings) {
                if focus == nil { show(form.error, in: scroll) }
            }
        }
        .sensoryFeedback(.warning, trigger: form.warnings)
        .onChange(of: form.warnings) { if voiceOver { spokenFocus = .error } }
    }

    // MARK: Fields

    private var grid: some View {
        // Aligned to the top: with large text, "Prefiro não dizer" makes its cell taller.
        LazyVGrid(columns: columns, spacing: 14) {
            numberCell(.age, title: "goal.age", unit: "goal.age.unit", text: \.age, spoken: spokenAge)
                .keyboardType(.numberPad)
            if !form.isMinor {
                numberCell(.height, title: "goal.height", unit: "goal.height.unit", text: \.height,
                           spoken: spokenHeight)
                    .keyboardType(.decimalPad)
                numberCell(.weight, title: "goal.weight", unit: "goal.weight.unit", text: \.weight,
                           spoken: spokenWeight)
                    .keyboardType(.decimalPad)
                sexCell
            }
        }
    }

    private var columns: [GridItem] {
        let column = GridItem(.flexible(), spacing: 14, alignment: .top)
        return dynamicTypeSize.isAccessibilitySize ? [column] : [column, column]
    }

    private func numberCell(
        _ field: MeasuresForm.Field,
        title: LocalizedStringKey,
        unit: LocalizedStringKey,
        text: KeyPath<MeasuresForm, String>,
        spoken: String?
    ) -> some View {
        MeasureCell(
            title: Text(title),
            unit: Text(unit),
            text: Binding { model.form[keyPath: text] } set: { model.form.type($0, in: field) },
            spokenValue: spoken.map { Text(verbatim: $0) },
            isInvalid: form.isInvalid(field),
            field: field,
            focus: $focus
        )
        .id(field)
    }

    private var sexCell: some View {
        MeasureMenuCell(
            title: Text("goal.sex"),
            value: form.sex.map { Text(LocalizedStringKey("goal.sex.\($0.rawValue)" as String)) },
            placeholder: Text("goal.sex.choose"),
            isInvalid: form.isInvalid(.sex)
        ) {
            ForEach(BiologicalSex.allCases, id: \.self) { sex in
                Button {
                    focus = nil
                    model.form.choose(sex)
                } label: {
                    Text(LocalizedStringKey("goal.sex.\(sex.rawValue)" as String))
                }
            }
            // Otherwise the number keyboard turns into letters behind the menu.
            .onAppear { focus = nil }
        }
        .id(MeasuresForm.Field.sex)
    }

    // MARK: Messages

    @ViewBuilder
    private var errorMessage: some View {
        if let error = form.error {
            Label {
                Text(LocalizedStringKey("goal.error.\(error)" as String))
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "exclamationmark.triangle")
            }
            .font(.subheadline)
            .foregroundStyle(PratoColor.warning)
            .accessibilityElement(children: .combine)
            .accessibilityFocused($spokenFocus, equals: .error)
        }
    }

    /// Neutral on purpose: it is not a mistake, and it never says what emptied the fields.
    private var clearedNote: some View {
        Label {
            Text("goal.measures.cleared").fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "info.circle").accessibilityHidden(true)
        }
        .font(.subheadline)
        .foregroundStyle(PratoColor.textPrimary)
    }

    private var minorNote: some View {
        Text("goal.measures.minor")
            .font(.body)
            .foregroundStyle(PratoColor.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func show(_ field: MeasuresForm.Field?, in scroll: ScrollViewProxy) {
        guard let field else { return }
        withAnimation(reduceMotion ? nil : .default) { scroll.scrollTo(field, anchor: .center) }
    }

    // MARK: Action

    private var actionKey: LocalizedStringKey {
        switch focus {
        case .age, .height: "action.next"
        case .weight: "action.done"
        case .sex, nil: "action.continue"
        }
    }

    private func act() {
        if let current = focus {
            leave(current)
            focus = form.field(after: current)
        } else if let wrong = model.continueFromMeasures(), wrong != .sex, !voiceOver {
            // With VoiceOver the focus goes to the message instead.
            focus = wrong
        }
    }

    private func leave(_ field: MeasuresForm.Field) {
        let before = form
        model.form.leave(field)
        if form.isMinor, !before.isMinor {
            focus = nil
            announce(String(localized: "goal.measures.minor"))
            spokenFocus = .action
        } else if form.height != before.height, let spokenHeight {
            announce(spokenHeight)
        }
    }

    private func announce(_ text: String) {
        AccessibilityNotification.Announcement(text).post()
    }

    // MARK: VoiceOver

    private var spokenAge: String? {
        MeasureInput.age(form.age).map { "\($0) \(String(localized: "goal.age.unit"))" }
    }

    private var spokenHeight: String? {
        MeasureInput.heightCm(form.height).map {
            spoken(Measurement(value: Double($0), unit: UnitLength.centimeters))
        }
    }

    private var spokenWeight: String? {
        MeasureInput.weightTenths(form.weight).map {
            spoken(Measurement(value: Double($0) / 10, unit: UnitMass.kilograms))
        }
    }

    /// "165 centímetros", never converted to other units.
    private func spoken<Unit: Dimension>(_ measurement: Measurement<Unit>) -> String {
        measurement.formatted(.measurement(width: .wide, usage: .asProvided).locale(locale))
    }
}
