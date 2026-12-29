#if canImport(SwiftUI)
import SwiftUI

/// A measure to type: label, large number and unit. The whole cell opens the keyboard.
/// Choose the keyboard where the cell is used, with `.keyboardType(_:)`.
public struct MeasureCell<Field: Hashable>: View {
    private let title: Text
    private let unit: Text
    @Binding private var text: String
    private let spokenValue: Text?
    private let isInvalid: Bool
    private let field: Field
    private let focus: FocusState<Field?>.Binding

    @ScaledMetric(relativeTo: .title) private var numberSize = 32.0
    /// What the field shows. When the screen refuses a character, the system field would keep it on screen.
    @State private var draft: String
    /// What was typed, fading out while the converted value fades in.
    @State private var replaced = ""
    @State private var replacedOpacity = 0.0

    private static var cursorRoom: Double { 16 }

    /// - Parameters:
    ///   - spokenValue: the number with the whole unit ("165 centímetros"), for VoiceOver.
    ///   - focus: the focus of the screen, so it can go from one cell to the next.
    public init(
        title: Text,
        unit: Text,
        text: Binding<String>,
        spokenValue: Text?,
        isInvalid: Bool = false,
        field: Field,
        focus: FocusState<Field?>.Binding
    ) {
        self.title = title
        self.unit = unit
        _text = text
        _draft = State(initialValue: text.wrappedValue)
        self.spokenValue = spokenValue
        self.isInvalid = isInvalid
        self.field = field
        self.focus = focus
    }

    private var isFocused: Bool {
        focus.wrappedValue == field
    }

    public var body: some View {
        MeasureCellSurface(title: title, isFocused: isFocused, isInvalid: isInvalid) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                number
                unit
                    .font(.headline)
                    .foregroundStyle(PratoColor.textSecondary)
                    .lineLimit(1)
                    .layoutPriority(1)
                    .accessibilityHidden(true)
            }
        }
        .onTapGesture { focus.wrappedValue = field }
        // A refused character leaves the field too.
        .onChange(of: draft) { if draft != text { draft = text } }
        .onChange(of: text) { old, new in
            guard !isFocused else { return }
            draft = new
            fadeReplacedValue(from: old, to: new)
        }
        .onChange(of: isFocused) { if !isFocused { draft = text } }
    }

    /// The screen changed the value after the person left the field ("1,65" to "165"). Only opacity, nothing
    /// moves, so it is the same with Reduce Motion.
    private func fadeReplacedValue(from old: String, to new: String) {
        guard !old.isEmpty, !new.isEmpty else { return }
        replaced = old
        replacedOpacity = 1
        withAnimation(.easeInOut(duration: MeasureCellAppearance.replacementDuration)) { replacedOpacity = 0 }
    }

    /// The hidden text gives the field the width of the number, so the unit stays next to it.
    private var number: some View {
        Text(verbatim: draft.isEmpty ? "0" : draft)
            .hidden()
            // The field needs room for the cursor: without it, the system shrinks the number.
            .overlay(alignment: .leading) { input.padding(.trailing, -Self.cursorRoom).opacity(1 - replacedOpacity) }
            .overlay(alignment: .leading) {
                Text(verbatim: replaced)
                    .foregroundStyle(PratoColor.textPrimary)
                    .fixedSize()
                    .opacity(replacedOpacity)
                    .accessibilityHidden(true)
            }
            .font(.system(size: numberSize, weight: .bold, design: .rounded))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }

    /// Each key goes to the screen right away, so fast typing is never checked in bulk.
    private var typing: Binding<String> {
        Binding { draft } set: {
            draft = $0
            text = $0
        }
    }

    private var input: some View {
        TextField(text: typing, prompt: Text(verbatim: "0").foregroundStyle(PratoColor.textSecondary.opacity(0.6))) {
            title
        }
        .textFieldStyle(.plain)
        .foregroundStyle(PratoColor.textPrimary)
        .tint(PratoColor.accent)
        .focused(focus, equals: field)
        .accessibilityLabel(title)
        .accessibilityValue(isFocused ? Text(verbatim: text) : spokenValue ?? Text(verbatim: text))
    }
}

/// A measure to choose from a menu. Without a value it shows the placeholder in accent.
public struct MeasureMenuCell<Options: View>: View {
    private let title: Text
    private let value: Text?
    private let placeholder: Text
    private let isInvalid: Bool
    private let options: Options

    public init(
        title: Text,
        value: Text?,
        placeholder: Text,
        isInvalid: Bool = false,
        @ViewBuilder options: () -> Options
    ) {
        self.title = title
        self.value = value
        self.placeholder = placeholder
        self.isInvalid = isInvalid
        self.options = options()
    }

    public var body: some View {
        Menu {
            options
        } label: {
            MeasureCellSurface(title: title, isFocused: false, isInvalid: isInvalid) {
                (value ?? placeholder)
                    .font(.title3.bold())
                    .foregroundStyle(value == nil ? PratoColor.accent : PratoColor.textPrimary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(value ?? placeholder)
    }
}

private struct MeasureCellSurface<Content: View>: View {
    let title: Text
    let isFocused: Bool
    let isInvalid: Bool
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            title
                .font(.subheadline)
                .foregroundStyle(PratoColor.textSecondary)
                .accessibilityHidden(true)
            content
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity, minHeight: MeasureCellAppearance.minimumHeight, alignment: .topLeading)
        .background(PratoColor.surfaceRaised, in: shape)
        .overlay { border }
        .contentShape(shape)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 24)
    }

    @ViewBuilder
    private var border: some View {
        if let hex = MeasureCellAppearance(isFocused: isFocused, isInvalid: isInvalid).borderHex {
            shape.strokeBorder(Color(hex: hex), lineWidth: MeasureCellAppearance.borderWidth)
        }
    }
}
#endif
