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
    }

    /// The hidden text gives the field the width of the number, so the unit stays next to it.
    private var number: some View {
        Text(verbatim: text.isEmpty ? "0" : text)
            .hidden()
            // The field needs room for the cursor: without it, the system shrinks the number.
            .overlay(alignment: .leading) { input.padding(.trailing, -Self.cursorRoom) }
            .font(.system(size: numberSize, weight: .bold, design: .rounded))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }

    private var input: some View {
        TextField(text: $text, prompt: Text(verbatim: "0").foregroundStyle(PratoColor.textSecondary.opacity(0.6))) {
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
