#if DEBUG && canImport(SwiftUI)
import SwiftUI

// The questionnaire and result components together, with the texts of the design.
// Only for previews: the real screens and the String Catalog live in the app.

struct ChoicePreview: View {
    struct Choice {
        let icon: String
        let title: String
        var message: String?
    }

    let step: Int
    let choices: [Choice]

    @State private var selected = 0

    var body: some View {
        PreviewPage {
            StepBar(step: step, label: Text(verbatim: "Passo \(step) de 4"))
            ForEach(choices.indices, id: \.self) { index in
                ChoiceCard(
                    systemImage: choices[index].icon,
                    title: Text(verbatim: choices[index].title),
                    message: choices[index].message.map { Text(verbatim: $0) },
                    isSelected: selected == index,
                    action: { selected = index }
                )
            }
        }
    }

    static let routine = Self(step: 3, choices: [
        Choice(icon: "chair", title: "Quase não me mexo", message: "Nenhum dia de exercício"),
        Choice(icon: "figure.walk", title: "Me mexo um pouco", message: "1 ou 2 dias de exercício"),
        Choice(icon: "bicycle", title: "Me mexo bem", message: "3 a 5 dias de exercício"),
        Choice(icon: "bolt", title: "Me mexo muito", message: "6 ou 7 dias de exercício")
    ])

    static let health = Self(step: 4, choices: [
        Choice(icon: "checkmark", title: "Nenhuma delas", message: "Pode calcular minha meta"),
        Choice(icon: "stroller", title: "Gestante ou amamentando"),
        Choice(
            icon: "heart",
            title: "Condição de saúde",
            message: "Diabetes, rim, coração, fígado, câncer, transtorno alimentar atual ou passado, "
                + "cirurgia bariátrica, remédio para emagrecer, diurético ou limite de líquidos indicado por médico"
        ),
        Choice(icon: "hand.raised", title: "Prefiro não responder")
    ])
}

struct MeasurePreview: View {
    enum Field: Hashable {
        case age
        case height
        case weight
    }

    enum Example {
        case empty
        case filled
        case invalid
    }

    let example: Example
    var startsFocused = false

    @State private var age = ""
    @State private var height = ""
    @State private var weight = ""
    @FocusState private var focus: Field?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        PreviewPage {
            StepBar(step: 2, label: Text(verbatim: "Passo 2 de 4"))
            LazyVGrid(columns: columns, spacing: 14) {
                cell("Idade", unit: "anos", text: $age, field: .age)
                cell("Altura", unit: "cm", text: $height, field: .height)
                cell("Peso", unit: "kg", text: $weight, field: .weight, isInvalid: example == .invalid)
                MeasureMenuCell(
                    title: Text(verbatim: "Sexo"),
                    value: example == .empty ? nil : Text(verbatim: "Prefiro não dizer"),
                    placeholder: Text(verbatim: "Escolher")
                ) {
                    Button { focus = nil } label: { Text(verbatim: "Feminino") }
                }
            }
        }
        .onAppear(perform: fill)
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(spacing: 14), count: dynamicTypeSize.isAccessibilitySize ? 1 : 2)
    }

    private func cell(
        _ title: String,
        unit: String,
        text: Binding<String>,
        field: Field,
        isInvalid: Bool = false
    ) -> some View {
        MeasureCell(
            title: Text(verbatim: title),
            unit: Text(verbatim: unit),
            text: text,
            spokenValue: nil,
            isInvalid: isInvalid,
            field: field,
            focus: $focus
        )
    }

    private func fill() {
        if example != .empty {
            age = "30"
            height = "165"
            weight = example == .invalid ? "700" : "168,5"
        }
        if startsFocused {
            focus = .height
        }
    }
}

struct ResultPreview: View {
    let value: Double
    let shown: String
    var isSixtyPlus = false

    var body: some View {
        PreviewPage {
            VStack(alignment: .leading, spacing: 12) {
                header
                BMIScale(
                    value: value,
                    ranges: isSixtyPlus ? Self.sixtyPlus : Self.adult,
                    label: Text(verbatim: "Seu IMC é \(shown)")
                )
            }
            .padding(20)
            .background(PratoColor.surfaceRaised, in: RoundedRectangle(cornerRadius: 24))

            VStack(spacing: 14) {
                ValueRow(title: Text(verbatim: "Seu corpo gasta parado"), value: Text(verbatim: "1.400 kcal"))
                Divider()
                ValueRow(title: Text(verbatim: "Com a sua rotina"), value: Text(verbatim: "1.930 kcal"))
                Divider()
                ValueRow(title: Text(verbatim: "Água para beber"), value: Text(verbatim: "1,6 L, 6 copos"))
            }
            .padding(20)
            .background(PratoColor.surfaceRaised, in: RoundedRectangle(cornerRadius: 24))
        }
    }

    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                Text(verbatim: "Seu IMC")
                Spacer()
                Text(verbatim: shown).font(.headline)
            }
            VStack(alignment: .leading) {
                Text(verbatim: "Seu IMC")
                Text(verbatim: shown).font(.headline)
            }
        }
        .foregroundStyle(PratoColor.textPrimary)
    }

    private static let adult: [BMIScale.Range] = [
        .init(.low, upTo: 18.5, description: Text(verbatim: "Baixo peso: abaixo de 18,5")),
        .init(.adequate, upTo: 25, description: Text(verbatim: "Adequado: de 18,5 até menos de 25")),
        .init(.overweight, upTo: 30, description: Text(verbatim: "Sobrepeso: de 25 até menos de 30")),
        .init(.obesity, upTo: nil, description: Text(verbatim: "Obesidade: 30 ou mais"))
    ]

    private static let sixtyPlus: [BMIScale.Range] = [
        .init(.low, upTo: 22, description: Text(verbatim: "Baixo peso: abaixo de 22")),
        .init(.adequate, upTo: 27, description: Text(verbatim: "Adequado: de 22 a 27")),
        .init(.overweight, upTo: nil, description: Text(verbatim: "Sobrepeso: acima de 27"))
    ]
}

private struct PreviewPage<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(spacing: 14) { content }
                .padding(24)
        }
        .background(PratoColor.background)
        .environment(\.locale, Locale(identifier: "pt_BR"))
        .preferredColorScheme(.dark)
    }
}

#Preview("Health") { ChoicePreview.health }
#Preview("Routine, SE") { ChoicePreview.routine.frame(width: 375, height: 667) }
#Preview("Health, AX5") { ChoicePreview.health.dynamicTypeSize(.accessibility5) }

#Preview("Measures, empty") { MeasurePreview(example: .empty) }
#Preview("Measures, SE") { MeasurePreview(example: .invalid).frame(width: 375, height: 667) }
#Preview("Measures, AX5") { MeasurePreview(example: .filled).dynamicTypeSize(.accessibility5) }

#Preview("Result") { ResultPreview(value: 24.9, shown: "24,9 · Adequado") }
#Preview("Result, 60 or more, SE") {
    ResultPreview(value: 27.3, shown: "27,3 · Sobrepeso", isSixtyPlus: true).frame(width: 375, height: 667)
}
#Preview("Result, AX5") {
    ResultPreview(value: 52, shown: "52,0 · Obesidade").dynamicTypeSize(.accessibility5)
}
#endif
