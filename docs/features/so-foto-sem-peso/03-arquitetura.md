# Só foto, sem peso — Arquitetura

> Slug: `so-foto-sem-peso` · Pilar 3 (Arquitetura & Planejamento Técnico) · Base: [01-prd.md](01-prd.md) (PR #43), [02-design.md](02-design.md) + [prototype/](prototype/) (PR #44) · Fatias 3a (foco), 3b e 3c
> Herda do [03-arquitetura do produto](../foto-prato-peso-falado/03-arquitetura.md): D4 (porção típica × fator), D6 (SwiftData versionado no app, portas no Core), D7 (snapshot), D14 (flags de build), D15 (sem dependências externas). Herda do [03-arquitetura da fatia 2](../salvar-apple-saude/03-arquitetura.md): H1 (HealthKit só no app), H2 (metadados na correlação e nas amostras), H4 (substituição por `SyncIdentifier`), H6 (estado do Saúde fora do `MealRecord`).
> Projeto hoje (`develop`, bf0a2ca): Swift 6 (strict concurrency `complete`), SwiftUI, iOS 18 mínimo, XcodeGen, MVVM com `@Observable`, pacotes `Core` (Foundation, testado em Linux `swift:6.1`) e `DesignSystem` (partes puras testadas em Linux, SwiftUI atrás de `#if canImport(SwiftUI)`), Swift Testing, CI `macos-15` / Xcode 16.4 com `CODE_SIGNING_ALLOWED=NO`, SwiftLint `--strict` (arquivo ≤ 400, tipo ≤ 250, função ≤ 40 linhas).

## Resumo das decisões que estavam abertas

| # | Pergunta | Decisão |
|---|---|---|
| 1 | O `MealRecord` precisa de `SchemaV3`? | **Não. Cabe no `SchemaV2` sem mudança.** O registro já guarda `confidence` (`confidenceRaw`), `kcal` central, `kcalLow`/`kcalHigh` (±30% sem arredondar), macros centrais, `weighedGrams = nil` e, por alimento, `portionRaw` + `grams` estimados (`MealItemEntity`). É exatamente o que `NutritionCalculator.estimate(items:weighedGrams: nil)` produz e o que `MealRecord.init(items:estimate:...)` já copia. Nenhuma migração nesta fatia. |
| 2 | Metadados no Saúde | **Sim, gravar.** Valor central nas 4 amostras (como hoje) + 3 chaves próprias na correlação e em cada amostra: `PratoConfidence` (`"photo"`/`"weighed"`, em **toda** refeição, não só nas só foto), `PratoKcalLow` e `PratoKcalHigh` (`NSNumber` em kcal, **só** em `photo`). Custo: ~15 linhas, sem permissão nova, invisível no app Saúde. Sem isso, uma refeição só foto no Saúde fica indistinguível de uma pesada para sempre. |
| 3 | `PortionSelector` no DesignSystem | **Componente novo no DesignSystem** com enum espelho `PortionOption` (`small/normal/large`), como `ConfidenceLevel` espelha `Confidence`. Regras puras (`more`/`less`, aparência por segmento) fora do `#if canImport(SwiftUI)` e testadas em Linux; a View recebe `Binding<PortionOption>` e o rótulo de acessibilidade pronto (`Text`). O app converte `Portion` ↔ `PortionOption` num `extension` de 6 linhas. |
| 4 | Estado do `PlateViewModel` para pular/adicionar peso | **Um `Bool` a mais: `skippedWeight`.** Fase C = alimentos **e** (`weighedGrams != nil` **ou** `skippedWeight`). O cálculo continua uma chamada só: `calculator.estimate(items:weighedGrams: weighedGrams)`, que devolve `photo` quando o peso é `nil`. "Adicionar peso" (3b) é o `submitWeight` que já existe: com resultado na tela ele cai em `showRecalculatedResult()` (sem fala, ponto verde), que é a RN7. Remover todos os chips zera `skippedWeight` (design, decisão 6). |
| 5 | Onde guardar o contador do hábito (3c) | **Não guardar contador: derivar das refeições salvas.** Regra pura no Core `WeightHabit.prefersEstimate(latest:)` sobre as 3 refeições mais recentes do repositório (`MealRepository.latestMeals(limit:)`, nova, ordenada por `takenAt` desc, usa o índice existente). "Desfeitas não contam" e "volta na primeira com peso" saem de graça (desfazer apaga a refeição). Só um `Bool` em `UserDefaults` (`plate.habit.noteShown`) para mostrar a linha "Deixei a estimativa…" uma vez por inversão. |
| 6 | Leitura da flag `skipWeight` | **Uma vez, no `AppComposition.init`** (`FeatureFlags.current.skipWeight`), passada como `PlateEnvironment.skipWeightEnabled: Bool` (default `false`) e como `Bool` ao `SettingsSheet` ("Sobre os valores" e Diagnóstico). Nenhuma View lê `FeatureFlags` direto. Desligada = `canSkipWeight` sempre `false` = 1a idêntica (RN2), garantido em teste do ViewModel. |

## Visão geral

Nenhuma tela, serviço ou dependência nova. A fatia liga peças que já existem (`NutritionCalculator` sem peso, `SpokenSummary` com faixa, `ConfidenceRing.photo`, `MealRow`/`DaySummary` com faixa, `HealthMealEntry` com valor central) e acrescenta um componente visual (`PortionSelector`), três chaves de metadados no Saúde e uma regra pura de hábito.

```mermaid
flowchart TB
    subgraph App["Target Prato (iOS)"]
        Comp[AppComposition\nlê FeatureFlags.skipWeight 1x]
        subgraph Plate["Features/Plate"]
            PVM[PlateViewModel\n+ skippedWeight, canSkipWeight,\nskipWeight, weightPrompt 3c]
            PS[PlateScreen\nfase B: Pular peso\nresultado só foto]
            Sec[PortionSection + PortionTip\nnovo]
            Habit[WeightHabitNoteStore 3c\nUserDefaults plate.habit.noteShown]
        end
        subgraph Today["Features/Today + Camera"]
            TVM[TodayViewModel\ntodayTotal com ~]
            Row[MealRow / DaySummary\nsem mudança de lógica]
            Pill[TodayPill\nvariante ~]
        end
        subgraph Health["Services/Health"]
            Coord[HealthSyncCoordinator\nsem mudança]
            Factory[HealthKitSampleFactory\n+ PratoConfidence/Low/High]
        end
        Repo[SwiftDataMealRepository\nSchemaV2 sem mudança\n+ latestMeals 3c, count por confiança]
        Settings[SettingsSheet\nsettings.about.photo + Diagnóstico]
    end
    subgraph Core["Core (Foundation, Linux)"]
        Calc[NutritionCalculator · PortionSplitter ·\nSpokenSummary · MealRecord\njá prontos]
        HEntry[HealthMealEntry\n+ confidence, kcalRange]
        WH[WeightHabit 3c\nregra pura]
        Port[MealRepository\n+ latestMeals 3c]
    end
    subgraph DS["DesignSystem"]
        Sel[PortionSelector + PortionOption\nnovo]
        Ring[ConfidenceRing · ConfidenceBadge ·\nMacroTileStack · PrimaryActionButton]
    end
    Comp -->|skipWeightEnabled| PVM
    Comp -->|skipWeight| Settings
    PVM --> Calc
    PVM --> WH
    PVM --> Port
    PS --> Sec --> Sel
    PS --> Ring
    PVM -->|savedMeal| TVM
    TVM --> Coord --> HEntry
    Coord --> Factory
    Repo -. implementa .-> Port
    TVM --> Row
    TVM --> Pill
```

Arquivos novos (nada muda de lugar):

```
Packages/DesignSystem/Sources/DesignSystem/Components/PortionOption.swift      (puro, Linux)
Packages/DesignSystem/Sources/DesignSystem/Components/PortionSelector.swift    (#if canImport(SwiftUI))
Packages/Core/Sources/Core/Rules/WeightHabit.swift                             (3c)
App/Sources/Features/Plate/PortionSection.swift      (seção "Quanto de cada" + PortionTip)
App/Sources/Features/Plate/PlateActionBar.swift      (barra de ação extraída do PlateScreen, ver débito)
App/Sources/Features/Plate/PlateViewModel+Weight.swift  (pular/adicionar peso, mantém o tipo < 250 linhas)
App/Sources/Features/Plate/WeightHabitNoteStore.swift   (3c)
```

## Decisões (ADR curto)

| # | Decisão | Alternativas | Por quê |
|---|---|---|---|
| S1 | **Sem `SchemaV3`: o `SchemaV2` já guarda a estimativa** | V3 com `kcalCenterRounded`, `marginPercent`, `estimatedTotalGrams`; tabela de porções à parte | Todo valor de RN3/RN4/RN9/RN10 já é derivável do snapshot: faixa = `kcalLow...kcalHigh`, centro = `kcal`, porção e gramas por alimento em `MealItemEntity`, total estimado = soma dos `grams`. A margem (30%) é recuperável (`kcalHigh / kcal − 1`) e não precisa ser exibida na lista. Migração é o maior risco de quem já usa o app (dados reais); não pagamos sem campo que falte. |
| S2 | **`skippedWeight: Bool` no `PlateViewModel`, sem nova fase** | Fase nova `.estimate`; `Phase.result(Confidence)`; peso "virtual" | A fase C já desenha faixa, anel tracejado, selo vazado e "~" a partir de `summary.confidence` (código existente em `ringState`/`underRing`/`resultDetails`). Um `Bool` muda 2 linhas de `phase` e 1 de `recalculate`. Uma fase nova duplicaria todos os `switch` da tela. |
| S3 | **"Adicionar peso" (3b) = `submitWeight` existente** | Método novo `addWeight` com regras próprias | Com `skippedWeight == true` e resultado na tela, `submitWeight` válido já recalcula como `weighed` e passa por `showRecalculatedResult()` (para a voz, ponto verde, sem falar): é a RN7. Inválido não muda nada (RN6 do produto): é o cenário "Peso inválido ao adicionar depois". A 3b só soma o haptic de "anel fecha", o contador `addWeightUsed` e a UI. |
| S4 | **Porção: mesma API `setPortion(_:for:)`; seção só aparece com `confidence == .photo`** | Estado de porção separado na seção | Uma fonte de verdade (`items`). `setPortion` já recalcula sem falar (RN11). O toque longo e as ações de VoiceOver do chip continuam chamando o mesmo método. |
| S5 | **`PortionSelector` no DesignSystem com enum espelho** | Componente no app; DesignSystem dependendo do Core | Mesmo padrão de `ConfidenceLevel`/`FoodChipState`: o DesignSystem não importa o domínio. No DesignSystem ele ganha teste em Linux (regras de incremento e aparência) e `#Preview` isolado; o design já previu reuso (Ajustes de porção futuros). |
| S6 | **Metadados `PratoConfidence`, `PratoKcalLow`, `PratoKcalHigh` no Saúde** (resolve a pergunta 1 do PRD) | Não gravar nada além do central (como a fatia 2) | Custo quase zero agora; impossível recuperar depois (o Prato não pede leitura e as refeições antigas não seriam regravadas). Chaves sem prefixo `HK` (o HealthKit reserva `HK*`), valores `NSString`/`NSNumber` (tipos aceitos). `PratoConfidence` vai também em `weighed` para que a ausência da chave signifique "gravado antes da fatia 3", não "pesado". Kcal das bordas sem arredondar (snapshot, D7), como o central. |
| S7 | **Hábito derivado das refeições salvas** (resolve "onde guardar o contador") | Contador de sequência em `UserDefaults` atualizado no fim do "Desfazer"; campo novo no schema | Contador exigiria ligar o `TodayViewModel` (fim da janela) ao Prato e tratar desfazer, apagar e app morto na janela. Derivar não tem estado para dessincronizar. Custo: 1 método na porta `MealRepository` e uma consulta `fetchLimit = 3` por `takenAt` (indexado) ao criar o Prato, < 5 ms. Efeito colateral aceito: ordem é por horário da foto, não por ordem de confirmação (ver débitos). |
| S8 | **Flag lida uma vez no `AppComposition` e injetada** | `FeatureFlags.current` dentro do ViewModel ou da View | Padrão da fatia 2 (`healthKitSync` decide o coordenador ali). Testável sem `Bundle`: o teste cria `PlateEnvironment(skipWeightEnabled:)`. |
| S9 | **Contadores das métricas 2 e 3**: "refeições com peso/pela foto" **contadas no repositório**; "Adicionar peso usado" em `UserDefaults` (`plate.counters.addWeightUsed`) | Contadores incrementados no "Confirmar" | Contar no repositório já exclui desfeitas e não cria estado. `addWeightUsed` é um gesto, não fica no dado: precisa de contador. Nada sai do aparelho (RN19 do produto). Tempo até confirmar (métrica 1) fica no vídeo de tela do TestFlight, sem instrumentação (Simples). |
| S10 | **`todayKcal()` vira `todayTotal() -> (kcal: Int, isApproximate: Bool)?`** para a pílula com "~" | Pílula lendo o `DaySummary` inteiro | A pílula só precisa do total e do "~"; `DaySummary.includesEstimates` já calcula. Mudança de assinatura pequena e coberta pelos testes do `AppRouter`. |

## Modelagem de dados

### Entidades e campos (sem mudança de schema)

Como uma refeição só foto fica gravada hoje, sem nenhuma linha nova de persistência:

| Campo (`SchemaV2.MealEntity`) | Refeição com peso | Refeição só foto (3a) |
|---|---|---|
| `confidenceRaw` | `"weighed"` | `"photo"` |
| `weighedGrams` | `482` | `nil` |
| `kcal` | central | central (ex.: 641,3), **é o que vai ao Saúde** (RN9) |
| `kcalLow` / `kcalHigh` | ±15% (não exibido na lista) | ±30% (ex.: 448,9 / 833,7), lista mostra arredondado na dezena (450–830) |
| `protein` / `carbs` / `fat` | do peso real | das porções típicas × fator |
| `MealItemEntity.portionRaw` | porção usada só para dividir o peso | porção escolhida em "Quanto de cada" |
| `MealItemEntity.grams` | fatia do peso real | porção típica × fator (D4) |
| `healthSyncRaw` / `healthSyncChangedAt` | fatia 2 | fatia 2, igual |

- **Migração necessária: não.** `PratoMigrationPlan` continua `[V1, V2]`.
- Lido de volta: `MealEntity.record` já cai para `.photo` em valor desconhecido (leitura mais segura).
- Fora do schema (`UserDefaults`, já coberto por `CA92.1` no Privacy Manifest): `plate.habit.noteShown: Bool` (3c), `plate.counters.addWeightUsed: Int` (3b). `@AppStorage("plate.disclaimerSeen")` existente não muda. A dica de primeira vez usa TipKit (`PortionTip`), com o datastore do `Tips.configure()` já chamado no `PratoApp`.

### Domínio (Core)

| Tipo | Mudança | Fatia |
|---|---|---|
| `HealthMealEntry` | + `confidence: Confidence`, + `kcalRange: ClosedRange<Double>?` (preenchido só em `.photo`). `init(meal:foodNames:)` preenche a partir do snapshot. O `init` memberwise ganha os dois parâmetros com default (`.weighed`, `nil`) para não quebrar os testes existentes. | 3a |
| `WeightHabit` | Novo, `enum` puro: `static let streak = 3`; `static func prefersEstimate(latest: [Confidence]) -> Bool` (verdadeiro se há ≥ 3 e as 3 primeiras são `.photo`). | 3c |
| `MealRepository` | + `func latestMeals(limit: Int) throws -> [MealRecord]` (mais recentes primeiro, por `takenAt`). | 3c |
| `NutritionCalculator`, `PortionSplitter`, `SpokenSummary`, `MealRecord`, `Portion` | **Nenhuma.** Já cobrem RN3 (soma das porções típicas × fator, ±30%, limite inferior ≥ 0 porque kcal ≥ 0) e RN9 do produto (dezena). | — |

## Contratos

### APIs externas

**Nenhuma API de rede.** O único contrato externo afetado é o HealthKit (local), só no conteúdo dos metadados:

| Chave | Onde | Tipo / valor | Quando |
|---|---|---|---|
| `HKMetadataKeyExternalUUID`, `HKMetadataKeySyncIdentifier`, `HKMetadataKeySyncVersion`, `HKMetadataKeyFoodType` | correlação + amostras | como na fatia 2 | sempre |
| `PratoConfidence` | correlação + amostras | `NSString` `"photo"` ou `"weighed"` (`Confidence.rawValue`) | sempre (a partir da 3a) |
| `PratoKcalLow` | correlação + amostras | `NSNumber(Double)`, kcal sem arredondar | só `photo` |
| `PratoKcalHigh` | correlação + amostras | `NSNumber(Double)`, kcal sem arredondar | só `photo` |

- Amostras: os 4 valores **centrais** (`kcal`, `protein`, `carbs`, `fat`), como já faz `HealthMealEntry.init(meal:foodNames:)` (RN9). Nome dos alimentos sem sufixo.
- Timeout, retry e erros: inalterados (fatia 2: falha → `pending` → nova tentativa na próxima ativação; substituição por `SyncIdentifier` + versão maior). Refeições já `synced` antes da 3a **não** são regravadas para ganhar metadados.
- Validação do HealthKit: valor de metadado inválido derruba o `save` inteiro (`errorInvalidArgument` → `failed` → `pending` para sempre). Por isso o teste de fábrica verifica os tipos exatos e a 3a-08 tem gravação real no simulador assinado.

### Protocolos e assinaturas Swift

DesignSystem (3a-02):

```swift
/// Mirrors `Core.Portion` so the design system does not depend on the domain package.
public enum PortionOption: Sendable, CaseIterable, Hashable {
    case small, normal, large
    /// VoiceOver adjustable: swipe up. Stops at `large`.
    public var more: PortionOption { get }
    /// VoiceOver adjustable: swipe down. Stops at `small`.
    public var less: PortionOption { get }
    /// String Catalog key: "plate.portion.small" / ".normal" / ".large" (main bundle).
    public var titleKey: String { get }
}

#if canImport(SwiftUI)
public struct PortionSelector: View {
    /// - Parameter accessibilityLabel: "Porção de arroz" (built by the app; the design system has no food names).
    public init(selection: Binding<PortionOption>, accessibilityLabel: Text)
}
#endif
```

`DesignSystemStrings.allKeys` ganha `plate.portion.small`, `.normal`, `.large` (já existem no catálogo) e `plate.portion.a11y.hint` (nova).

App, `PlateEnvironment` e `PlateViewModel` (3a-01, 3b-01, 3c-02):

```swift
@MainActor
struct PlateEnvironment {
    // ... campos atuais ...
    /// Flag `skipWeight` (RN2), read once by AppComposition. Off = slice 1a exactly.
    var skipWeightEnabled = false
    /// 3c: the habit prompt order and whether its note was already shown.
    var weightHabit: WeightHabitNoteStore? = nil
    /// 3b: "Add weight" used, for Diagnostics.
    var addWeightUsed: () -> Void = {}
}

extension PlateViewModel {
    enum WeightPrompt: Equatable { case weightFirst, estimateFirst }   // 3c

    /// Phase B with the flag on (RN1, RN2).
    var canSkipWeight: Bool { get }
    /// "Pular peso" / "Ver estimativa": photo-only result, spoken like a new result (RN4, RN5).
    func skipWeight()
    /// The photo-only result shows "Quanto de cada" (design decision 3).
    var showsPortionSection: Bool { get }
    /// 3b: "Adicionar peso" appears next to the badge.
    var canAddWeight: Bool { get }
    /// 3c: order of the two phase B actions, decided when the plate opens.
    var weightPrompt: WeightPrompt { get }
    /// 3c: "Deixei a estimativa na frente…" once per inversion.
    var showsHabitNote: Bool { get }
    func habitNoteSeen()
}
```

Regra de fase (substitui a atual):

```swift
var phase: Phase {
    if items.isEmpty { return .choosing }
    return (weighedGrams != nil || skippedWeight) ? .result : .needsWeight
}
```

`recalculate()` passa a aceitar `skippedWeight` sem peso e chama `calculator.estimate(items: items, weighedGrams: weighedGrams)`; ao esvaziar `items`, zera `skippedWeight`. O resto (`showNewResult` com fala/anúncio, `showRecalculatedResult` sem fala, erro com `problemFood`) é reaproveitado sem mudança.

Core (3a-05, 3c-01):

```swift
public struct HealthMealEntry: Equatable, Sendable {
    public var confidence: Confidence          // novo
    public var kcalRange: ClosedRange<Double>? // novo, só .photo
}

public enum WeightHabit {
    public static let streak = 3
    /// `latest`: confidences of the most recent meals, newest first.
    public static func prefersEstimate(latest: [Confidence]) -> Bool
}

@MainActor public protocol MealRepository: AnyObject {
    // ... atuais ...
    func latestMeals(limit: Int) throws -> [MealRecord]   // 3c
}
```

App, Hoje/Câmera (3a-06):

```swift
extension TodayViewModel {
    /// Today's total for the camera pill: central values rounded (as the summary), "~" when any photo meal.
    func todayTotal() -> DayTotal?        // struct DayTotal: Equatable { kcal: Int; isApproximate: Bool }
}
// AppRouter.todayKcal: Int? → todayTotal: DayTotal?; TodayPill(total: DayTotal?, action:)
```

## Concorrência e estado

| Peça | Isolamento | Roda onde | Notas |
|---|---|---|---|
| `NutritionCalculator`, `SpokenSummary`, `WeightHabit` | puros, `Sendable` | main | ~30 alimentos no catálogo: recálculo em microssegundos a cada toque no seletor. Nada de `Task` nem debounce: a faixa rola no mesmo frame do haptic (momento uau menor). |
| `PlateViewModel` | `@MainActor @Observable` | main | Estado novo: `skippedWeight`, `weightPrompt` (fixado no `init`, não muda durante o prato), `showsHabitNote`. |
| `SwiftDataMealRepository.latestMeals` | `@MainActor` | main, 1x por prato | `FetchDescriptor` com `sortBy: takenAt desc`, `fetchLimit = 3`. Miniatura (`externalStorage`) não é carregada para ler `confidenceRaw`. |
| `HealthSyncCoordinator` / `HealthKitStore` | sem mudança | — | Os metadados novos são montados no `HealthKitSampleFactory`, dentro do adaptador; só `HealthMealEntry` (Sendable) cruza fronteira. |
| `WeightHabitNoteStore` | `@MainActor final class` | main | `UserDefaults` injetado (`suiteName` nos testes). |

Corridas e bordas fechadas no desenho (cada uma vira teste):
1. **Fala do resultado novo e toque rápido no seletor.** `setPortion` com resultado na tela chama `showRecalculatedResult()`, que para a voz e acende o ponto verde. Nunca fala de novo (RN6/RN11).
2. **"Pular peso" com alimento sem valor na tabela.** `skippedWeight = true`, estado `.failed(.calculationFailed)`, `problemFood` marcado, sem fala; "Tentar de novo" recalcula. Remover o chip marcado (com outros alimentos ainda no prato) produz a faixa como resultado **novo** (`wasShowingResult == false`, porque estava em erro), então fala, exatamente como já acontece com peso na 1a.
3. **Remover todos os chips no resultado só foto.** `items` vazio → `clearResult()` + `skippedWeight = false` → fase A. Escolher de novo cai na fase B (design, decisão 6).
4. **3b com o sheet cancelado.** Nada muda (o sheet só chama `submitWeight` em "Calcular").
5. **3c e o prato aberto no meio do "Desfazer".** A refeição anterior já está no repositório durante a janela; se for desfeita depois, o prato aberto mantém a ordem calculada (fixada no `init`). Aceito: dura um prato.

## Dependências

| Item | Detalhe |
|---|---|
| SDKs externos | **Nenhum** (D15). TipKit, SwiftUI, SwiftData e HealthKit já estão no projeto. |
| Info.plist | Nada novo. `FFSkipWeight` já existe (`project.yml` → `$(FF_SKIP_WEIGHT)`). |
| Entitlements / capabilities | Nada novo. |
| Permissões | Nenhuma nova. Os metadados não pedem tipo novo no HealthKit. |
| `PrivacyInfo.xcprivacy` | **Sem mudança.** Nenhuma API de "required reason" nova; as chaves novas de `UserDefaults` estão em `CA92.1`; nenhum dado sai do aparelho. |
| App Privacy (App Store Connect) | Sem mudança ("Dados não coletados"). |
| APIs do SwiftUI usadas pela UI nova | `matchedGeometryEffect`, `ViewThatFits`, `accessibilityAdjustableAction`, `contentTransition(.numericText(value:))`, `sensoryFeedback`, `TipView`: todas iOS ≤ 17, compilam no Xcode 16.4 (o protótipo foi conferido com Swift 6). |

## Feature flags

| Flag | Default Dev / QA / Prod | Lida em | Controla |
|---|---|---|---|
| `skipWeight` (`FF_SKIP_WEIGHT`, já existe) | **on** / off / off | `AppComposition.init` → `PlateEnvironment.skipWeightEnabled` e `SettingsSheet(skipWeightEnabled:)` | "Pular peso"/"Ver estimativa" na fase B, linha "Peso" escondida na fase B, hábito (3c), "Sobre os valores" com a frase nova, contadores do Diagnóstico. **Não** controla a exibição de refeições só foto (Hoje, pílula, Saúde): o app continua sabendo mostrá-las e gravá-las com a flag desligada (design, Hoje "Flag desligada"). |

- Ligar em **QA** só com 3a **e** 3b em `develop` (lacuna 1 do design: sem 3b quem pula não volta ao peso) **e** depois de medir ±30% no conjunto de 50 pratos (pergunta 3 do PRD). Default registrado; a decisão final é do Pilar 5.
- Removida (D14) quando a fatia estiver estável em produção: `skipWeightEnabled` vira `true` fixo e o parâmetro sai.

## Quebra técnica por fatia

Convenção (igual às fatias 1 e 2): cada linha é um PR (< ~300 linhas de código; strings e dados não contam), branch `feat/...` (ou `test/`, `refactor/`) a partir de `develop`, commit `test(...)` falhando **antes** do `feat(...)`. Ordem = ordem de execução.

### Fatia 3a — Pular peso → faixa → confirmar

| # | Fatia | Tarefa técnica | Arquivos/módulos | Est. | Testes necessários |
|---|---|---|---|---|---|
| 3a-01 | 3a | **ViewModel: pular o peso.** `skippedWeight`, nova regra de `phase`, `canSkipWeight` (flag + fase B), `skipWeight()`, `showsPortionSection`, `recalculate` sem peso, reset ao esvaziar. `PlateEnvironment.skipWeightEnabled` + leitura da flag no `AppComposition`. Extrai a parte de peso para `PlateViewModel+Weight.swift` (tipo < 250 linhas). | App: `Features/Plate/PlateViewModel.swift`, `PlateViewModel+Weight.swift`, `PlateEnvironment.swift`, `AppComposition.swift`; `AppTests/Support/PlateFakes.swift` (rig com `skipWeightEnabled`) | P | BDD em `PlateViewModelTests` (nomes = cenários, tag `acceptance`): "Pular o peso" (fase C, `confidence == .photo`, `summary` 450/830/640 para o prato de referência, fala `speech.photo` com fone, anúncio com VoiceOver, `successCount += 1`), "Flag desligada" (`canSkipWeight == false`, `skipWeight()` não faz nada), "Sem alimentos" (`canSkipWeight == false` na fase A, nada falado), "Mudar a porção recalcula a faixa" (arroz Bastante → faixa sobe, sem nova fala, `hasUnheardResult`), "Remover todos os alimentos" (fase A, `skippedWeight` esquecido: escolher de novo = fase B), "Erro de cálculo" (`.failed`, `problemFood`, sem fala). Regressão: fluxo com peso da 1a inalterado (testes existentes verdes). |
| 3a-02 | 3a | **DesignSystem: `PortionSelector`.** `PortionOption` (`more`/`less`/`titleKey`) puro; `PortionSelectorAppearance` (segmento selecionado = pílula `accent` + `onAccent` semibold; não selecionado = `textPrimary` regular); View com trilho `pratoGlass`, `matchedGeometryEffect`, `@ScaledMetric` 36 pt + 4 = 44 pt, `ViewThatFits` (empilha em AX), elemento ajustável único no VoiceOver, `.sensoryFeedback(.selection)`, Reduce Motion = fade 0,15 s; `#Preview` normal/AX3/escala de cinza. Chaves em `DesignSystemStrings.allKeys`. **Paralela à 3a-01.** | DesignSystem: `Components/PortionOption.swift`, `Components/PortionSelector.swift`, `DesignSystemStrings.swift`; `Localizable.xcstrings` (`plate.portion.a11y.hint`) | P | `PortionOptionTests` (Linux + macOS): `normal.more == large`, `large.more == large`, `small.less == small`, chaves de título; `PortionSelectorAppearanceTests`: seleção difere por preenchimento **e** peso da fonte (nunca só cor). `PaletteAccessibilityTests` já cobre `onAccent`/`accent`. `DesignSystemStringsTests` (app) garante en + pt-BR das chaves. |
| 3a-03 | 3a | **Tela, fase B.** Botão de texto secundário "Pular peso" (`PlateSecondaryAction`, `.subheadline.semibold`, `accent`, 44 pt, largura total) sob a cápsula; linha "Peso · Informar" escondida com a flag ligada; padding da rolagem 190 pt; dicas de VoiceOver dos dois botões. Extrai a barra de ação para `PlateActionBar.swift` (o `PlateScreen` passa de 400 linhas sem isso). | App: `Features/Plate/PlateScreen.swift`, `PlateActionBar.swift`, `PlatePreviews.swift`; strings `plate.cta.skipWeight`, `plate.a11y.skipWeight.hint`, `plate.a11y.enterWeight.hint` | P | `PlateStringsTests` (chaves en + pt-BR). Unit da regra de visibilidade (`showsWeightRow(phase:skipWeightEnabled:)`, função estática testável). `#Preview`: fase B padrão, flag desligada, AX3. |
| 3a-04 | 3a | **Tela, resultado só foto.** "~640 no centro da faixa" (`plate.rangeCenter`, `.numericText`), sem linha "Peso" no resultado só foto, `PortionSection` (título, linhas nome + `PortionSelector`, coluna em AX, ordem de `items`), `PortionTip` (TipKit inline, invalidada ao fechar ou ao tocar num seletor), `Portion` ↔ `PortionOption`, anúncio único com VoiceOver (já existe) e foco no anel. | App: `Features/Plate/PortionSection.swift`, `PlateScreen.swift`, `PlatePreviews.swift`; strings `plate.rangeCenter %lld`, `plate.portions.title`, `plate.portion.a11y.label %@`, `plate.portion.tip` | M | Unit do mapeamento `Portion` ↔ `PortionOption` (ida e volta, 3 casos). `PlateStringsTests`. Teste do texto do centro (`640` → "~640 no centro da faixa" pt-BR). `#Preview`: faixa, primeira vez com dica, silencioso, erro de cálculo, AX3, Reduce Motion. |
| 3a-05 | 3a | **Saúde: confiança e faixa nos metadados.** `HealthMealEntry` + `confidence`/`kcalRange`; `HealthKitSampleFactory` grava `PratoConfidence` sempre e `PratoKcalLow`/`High` só em `photo`, na correlação e nas amostras. **Paralela a 3a-01..04.** | Core: `Health/HealthDomain.swift`; App: `Services/Health/HealthKitSampleFactory.swift` | P | Core (Linux): `HealthMealEntryTests` — refeição só foto 641,3/38/72/21 → valores centrais exatos, `confidence == .photo`, `kcalRange == 448,9...833,7`; pesada → `kcalRange == nil`. App: `HealthKitSampleFactoryTests` — 5 objetos com `PratoConfidence == "photo"` e `PratoKcalLow/High` como `NSNumber`; pesada sem as chaves de faixa; nenhuma chave começa com `HK` fora das oficiais. |
| 3a-06 | 3a | **Hoje e Câmera.** `todayTotal()` com `isApproximate`; `TodayPill` com "Hoje · ~1.280 kcal" e rótulo de VoiceOver próprio; `today.meal.a11y.photo` muda a ordem ("estimativa pela foto, entre…"). | App: `Features/Today/TodayViewModel.swift`, `Features/Camera/TodayPill.swift`, `AppRouter.swift`, `RootView.swift`; strings `camera.todayPill.approx %@`, `camera.a11y.todayPill.approx %lld`, `today.meal.a11y.photo` (texto) | P | `DaySummaryTests`: cenário "Total do dia com estimativa" (640 pesado + 641,3 foto → 1.280, `includesEstimates`); `TodayViewModelTests`/`AppRouterTests`: `todayTotal` aproximado só com refeição foto; `CameraPillTests` com as duas variantes; `TodayStringsTests`. |
| 3a-07 | 3a | **Ajustes e Diagnóstico.** `settings.about.photo` com a flag; Diagnóstico visível em Dev/QA se `healthKitSync` **ou** `skipWeight`; linhas "Refeições com peso" e "Refeições pela foto" contadas no repositório (`SwiftDataMealRepository.mealCount(confidence:)`, só no app, fora da porta). | App: `Features/Settings/SettingsSheet.swift`, `DiagnosticsSection.swift`, `Services/Persistence/SwiftDataMealRepository.swift`, `AppComposition.swift`/`RootView.swift`; strings `settings.about.photo`, `settings.diagnostics.weighedMeals`, `.photoMeals` | P | `DiagnosticsSection.isVisible` (tabela ambiente × 2 flags); `SwiftDataMealRepositoryTests`: contagem por confiança (store em memória), desfeita não conta. Strings. |
| 3a-08 | 3a | **Aceite ponta a ponta e aparelho.** Testes de aceite que atravessam Plate → Today → Saúde com fakes (cenários "Confirmar refeição só foto com Saúde autorizado" e "Desfazer refeição só foto"); suite local `HealthKitIntegrationTests` ganha um caso com metadados; checklist em aparelho; registro em `04-dev.md`. | `AppTests/Plate/…AcceptanceTests.swift`, `AppTests/Health/HealthKitIntegrationTests.swift`; `docs/features/so-foto-sem-peso/04-dev.md` | P | BDD: confirmar só foto → `FakeHealthStore` recebe 641,3/38/72/21, data da foto, nome sem sufixo, `confidence == .photo`, faixa; lista mostra faixa 450–830 e selo; desfazer → nenhuma chamada a `save`. Local (`PRATO_HEALTHKIT_IT=1`): gravação real com as chaves novas não falha. Checklist C1–C4 abaixo. |

Ordem da 3a: **3a-01 → 3a-03 → 3a-04 → 3a-06 → 3a-07 → 3a-08**, com **3a-02** e **3a-05** em paralelo desde o início (3a-04 depende de 3a-01 e 3a-02). Total: 7 P + 1 M, coerente com o P do PRD em PRs pequenos.

### Fatia 3b — Adicionar peso depois da faixa

| # | Fatia | Tarefa técnica | Arquivos/módulos | Est. | Testes necessários |
|---|---|---|---|---|---|
| 3b-01 | 3b | **ViewModel: subir para peso real.** `canAddWeight` (resultado só foto sem erro); `submitWeight` válido a partir da faixa → `weighed`, sem fala, ponto verde, haptic de "anel fecha" (`successCount += 1` só nessa transição, sem falar); `addWeightUsed()` (contador `plate.counters.addWeightUsed`). | App: `PlateViewModel+Weight.swift`, `PlateEnvironment.swift`, `AppComposition.swift` | P | BDD: "Adicionar peso depois da faixa" (482 → `confidence == .weighed`, número único, nenhuma `utterance` nova, `hasUnheardResult`, haptic 1x), "Peso inválido ao adicionar depois" (5000 → estado e faixa idênticos, contador não sobe), cancelar não muda nada. |
| 3b-02 | 3b | **Tela: link e momento uau.** "Adicionar peso" ao lado do selo (quebra de linha em AX), transição tracejado → contínuo (o `ConfidenceRing` já anima `dash`/cor), faixa colapsa no número (`numericText`, 40 → 56 pt), selo com mola, `PortionSection` sai com fade, linha "Peso · 482 g" volta, foco de VoiceOver no anel, Reduce Motion = fade; linha "Adicionar peso usado" no Diagnóstico. | App: `PlateScreen.swift`, `PlatePreviews.swift`, `DiagnosticsSection.swift`; strings `plate.weight.add`, `plate.a11y.addWeight.hint`, `settings.diagnostics.addWeightUsed` | P | Strings; `#Preview` antes/depois e Reduce Motion; checklist em aparelho C5 (120 fps na transição, Instruments). |

### Fatia 3c — O app aprende o hábito

| # | Fatia | Tarefa técnica | Arquivos/módulos | Est. | Testes necessários |
|---|---|---|---|---|---|
| 3c-01 | 3c | **Regra e consulta.** `WeightHabit.prefersEstimate(latest:)` no Core; `MealRepository.latestMeals(limit:)` na porta, no `SwiftDataMealRepository` e no `InMemoryMealRepository` dos testes. | Core: `Rules/WeightHabit.swift`, `Ports/MealRepository.swift`; App: `SwiftDataMealRepository.swift`, `AppTests/Support/PlateFakes.swift` | P | Core (Linux), tabela: `[]`, `[photo, photo]`, `[photo×3]` → true, `[photo, photo, weighed]`, `[weighed, photo×3]` → false, `[photo×4]` → true. Repositório: ordem por `takenAt` desc, `limit` respeitado, refeição apagada some. |
| 3c-02 | 3c | **Ordem invertida e a linha do hábito.** `weightPrompt` calculado no `init` do `PlateViewModel` (só com a flag); `WeightHabitNoteStore` (`plate.habit.noteShown`, zera quando a regra volta a `false`); tela com cápsula "Ver estimativa" (`camera.viewfinder`) e texto "Informar peso", dica `plate.hint.estimateFirst`, `HabitNote` 1x por inversão, ordem de VoiceOver acompanha. | App: `PlateViewModel.swift`, `WeightHabitNoteStore.swift`, `PlateScreen.swift`/`PlateActionBar.swift`; strings `plate.cta.seeEstimate`, `plate.hint.estimateFirst`, `plate.habit.note` | P | BDD "Hábito de pular o peso": 3 só foto → `.estimateFirst` e nota visível; nota some depois de vista e não volta no prato seguinte; confirmar uma com peso → `.weightFirst`, sem aviso; nova inversão mostra a nota de novo; flag desligada → sempre `.weightFirst`. `#Preview` hábito e primeira inversão. |

## Riscos e mitigação

| Tipo | Risco | Prob./Impacto | Mitigação |
|---|---|---|---|
| **Produto / qualidade** | ±30% não ser honesto sem reconhecimento (porções típicas fixas; erro real pode ser maior). A faixa "parece certa" e não é. | Média / Alto | Medir no conjunto de 50 pratos **antes** de ligar a flag em QA (pergunta 3 do PRD); a margem é um parâmetro (`EstimateMargins.photo`), mudar não exige código de UI. |
| **App Review** | Diretriz 1.4.1 (dados de saúde imprecisos): estimativa calórica apresentada como exata. | Baixa / Médio | Nenhuma nova permissão ou API sensível. O app nunca apresenta a estimativa como exata (RN4: faixa, "~", selo, `FirstUseNote` "Os valores são estimativas…"); "Sobre os valores" explica a origem. Nada muda nas notas para o revisor além de citar "Pular peso". |
| **Técnico / HealthKit** | Metadado próprio com tipo inválido faz o `save` falhar e a refeição ficar `pending` para sempre. | Baixa / Alto | Tipos `NSString`/`NSNumber` (aceitos), chaves sem `HK`; teste da fábrica checa os tipos; gravação real na suite local e no aparelho (C2) antes de fechar a 3a. |
| **Técnico / SwiftLint** | `PlateScreen` (280 linhas) e `PlateViewModel` (226) estourarem 400/250 linhas com fase B, resultado só foto, 3b e 3c (`--strict` quebra o CI). | Alta / Baixo | Extrações previstas nas próprias tarefas (`PlateActionBar`, `PortionSection`, `PlateViewModel+Weight`), não num PR de refatoração à parte. |
| **Performance** | Recalcular a cada toque no seletor travar a animação. | Baixa / Médio | Cálculo síncrono sobre ~30 alimentos (µs); nada de I/O no caminho; conferir 120 fps no aparelho (C5). Consulta do hábito só no `init` do prato, `fetchLimit 3`. |
| **Técnico / CI** | `PortionSelector` usar API ausente no SDK do Xcode 16.4 ou quebrar o build Linux do DesignSystem. | Baixa / Médio | Regras em arquivo sem SwiftUI; View dentro de `#if canImport(SwiftUI)`; nenhuma API iOS 26 (o protótipo compilou com Swift 6). |
| **Privacidade / LGPD** | Novos dados guardados (porções, hábito). | Baixa / Baixo | Tudo no aparelho; porções já eram gravadas na 1a; hábito é derivado, sem perfil novo; nada sai do iPhone; Privacy Manifest sem mudança. |
| **Produto** | 3c "esconder" o peso de quem ainda vai ao quilo. | Média / Médio | "Informar peso" nunca some; volta ao padrão na primeira refeição com peso; teste com 5 pessoas (tarefa 6 do design). |

## Débitos técnicos

**Existentes que atrapalham:**
- `PlateScreen` e `PlateViewModel` perto dos limites do SwiftLint: pagos nas tarefas 3a-01/3a-03/3a-04 (extrações).
- Sem UI test no CI (o target `UITests` só tira screenshots): aceite no nível de ViewModel/coordenador com fakes; ponta a ponta visual é manual.
- O CI não assina: os metadados no HealthKit real só são vistos na suite local e no aparelho.
- `docs/adr/` continua inexistente; S1–S10 ficam aqui.

**Novos, aceitos conscientemente:**
- **Hábito ordenado por horário da foto, não por ordem de confirmação.** Uma foto antiga da galeria confirmada hoje entra na sequência pelo horário dela. Pagar com `confirmedAt` no schema (V3) só se o TestFlight mostrar confusão.
- **Refeições `synced` antes da 3a ficam sem `PratoConfidence`.** Ausência da chave = "antes da fatia 3"; sem regravação retroativa.
- **Contador `addWeightUsed` em `UserDefaults`** (zera ao reinstalar), como os da fatia 2.
- **"Refeições pela foto" do Diagnóstico conta refeições existentes**, não confirmações históricas (apagar reduz a contagem). Suficiente para a métrica 2 (proporção).
- `skipWeightEnabled` como parâmetro até a flag sair (D14).

## Estratégia de testes

| Nível | Ferramenta / onde | Cobre |
|---|---|---|
| Unit (regras) | Swift Testing no Core, **Linux + macOS** | RN3 (já coberta em `NutritionCalculatorTests`/`PortionSplitterTests`; acrescentar o prato de referência 641 → 449–833), RN9 (`HealthMealEntry` com central + faixa), RN8 (`WeightHabit`). |
| Unit (DesignSystem) | Swift Testing, **Linux + macOS** | `PortionOption` e aparência do seletor. |
| Unit (adaptador) | `AppTests` no simulador do CI | Metadados novos no `HealthKitSampleFactory`; mapeamento `Portion` ↔ `PortionOption`; visibilidade da linha "Peso" e do Diagnóstico. |
| BDD (aceite) | `AppTests` com `PlateTestRig` (fakes de voz, áudio, repositório), `FakeHealthStore`, relógio injetado; nomes = cenários, tag `acceptance` | Os 12 cenários do PRD (mapa abaixo). |
| Integração | `AppTests`: `SwiftDataMealRepository` em memória | Ida e volta de refeição só foto (porções, gramas, faixa), `latestMeals`, contagem por confiança. |
| Integração HealthKit real | Suite local `HealthKitIntegrationTests` (`PRATO_HEALTHKIT_IT=1`) | Gravar refeição só foto com metadados novos sem erro. Fora do CI. |
| Visual | `#Preview` + revisão no PR | Fase B, faixa, seletor, dica, AX3, Reduce Motion, escala de cinza, 3b antes/depois, hábito. |
| Manual em aparelho | Checklist no PR da 3a-08 e da 3b-02 | Abaixo. |

**Checklist em aparelho:**
- C1. Fala "Entre 450 e 830 calorias…" com fone e fora do silencioso; muda no silencioso sem fone (igual à 1a).
- C2. Refeição só foto aparece no app Saúde com 641 kcal e macros centrais no horário da foto; nada de faixa visível; apagar no Prato apaga no Saúde.
- C3. VoiceOver: anúncio único; seletor ajustável com deslizar para cima/baixo; ordem de leitura do design.
- C4. Atualizar por cima da build anterior com refeições existentes: lista igual (prova de que não há migração).
- C5. Seletor e transição da 3b a 120 fps (Instruments, iPhone ProMotion).

**Mapa cenário → teste:**

| Cenário do PRD | Fatia | Teste |
|---|---|---|
| Pular o peso (caminho feliz) | 3a | `PlateViewModelTests` (3a-01) + C1 |
| Flag desligada | 3a | `PlateViewModelTests` (3a-01) + visibilidade da linha "Peso" (3a-03) |
| Sem alimentos (vazio) | 3a | `PlateViewModelTests` (3a-01) |
| Mudar a porção recalcula a faixa | 3a | `PlateViewModelTests` (3a-01) + `PortionOptionTests` (3a-02) |
| Remover todos os alimentos no resultado | 3a | `PlateViewModelTests` (3a-01) |
| Erro de cálculo | 3a | `PlateViewModelTests` (3a-01, catálogo de teste com alimento sem valor) |
| Adicionar peso depois da faixa | 3b | `PlateViewModelTests` (3b-01) |
| Peso inválido ao adicionar depois | 3b | `PlateViewModelTests` (3b-01) |
| Confirmar refeição só foto com Saúde autorizado | 3a | Aceite 3a-08 + `HealthMealEntryTests` + `HealthKitSampleFactoryTests` (3a-05) + C2 |
| Total do dia com estimativa | 3a | `DaySummaryTests` + `CameraPillTests` (3a-06) |
| Desfazer refeição só foto | 3a | Aceite 3a-08 (nenhum `save` no `FakeHealthStore`) |
| Hábito de pular o peso | 3c | `WeightHabitTests` (3c-01) + `PlateViewModelTests` (3c-02) |

## Perguntas em aberto

Nenhuma bloqueia a 3a. Defaults registrados:

1. **Ligar `skipWeight` em QA:** default = só com 3a + 3b em `develop` e a margem medida nos 50 pratos. Decisão final no Pilar 5.
2. **Hábito pela ordem da foto (S7):** default aceito; trocar por `confirmedAt` (SchemaV3) só com evidência do TestFlight.
3. **`PratoConfidence` também em refeições pesadas:** default sim (ausência = refeição de antes da 3a). Se o PRD preferir só em `photo`, é uma linha na fábrica.
4. **Posição de "Quanto de cada"** (pergunta 1 do design): a arquitetura não muda com a posição; a 3a-04 segue o design (abaixo da legenda) até o teste com usuários.
5. **Nota do hábito a cada nova inversão** (pergunta 4 do design): implementado como o design (uma vez por inversão, `noteShown` zera quando a regra volta a `false`).
