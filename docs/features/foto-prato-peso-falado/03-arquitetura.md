# Foto do prato com peso falado — Arquitetura

> Slug: `foto-prato-peso-falado` · Pilar 3 (Arquitetura & Planejamento Técnico) · Base: [01-prd.md](01-prd.md), [02-design.md](02-design.md), [prototype/](prototype/)
> Projeto: Swift 6 (strict concurrency `complete`), SwiftUI, iOS 18 mínimo, XcodeGen (`project.yml`), pacotes locais `Core` e `DesignSystem`, Swift Testing, CI no GitHub Actions (Core testado também em Linux com `swift:6.1`).

## Resumo das decisões que estavam abertas

| # | Pergunta | Decisão |
|---|---|---|
| 1 | Reconhecimento no aparelho (iOS 18) | **Fatia 1 vira 1a + 1b.** 1a: chips, sem reconhecimento. 1b: `ClassifyImageRequest` do Vision (iOS 18), com mapa de rótulos para o catálogo, atrás de flag e só depois de medir no conjunto de referência. Foundation Models com imagem só existe a partir do **iOS 27** (não iOS 26) e fica como melhoria progressiva futura. Core ML próprio: rejeitado agora (G, sem dataset). |
| 2 | Divisão do peso sem reconhecimento | Regra pura no Core: cada alimento tem `typicalPortionGrams`; peso de cada um = `total × (porçãoTípica × fator) / Σ(porçãoTípica × fator)`, com fator Pouco 0,5 · Normal 1,0 · Bastante 1,5 **[PREMISSA]**. O mesmo campo dá o peso estimado da fatia 3 (sem balança). |
| 3 | Fala e modo silencioso | Sem fone: `.ambient` (respeita o silencioso). Com fone ou "Ouvir de novo": `.playback` + modo `.spokenAudio` + `.duckOthers`. Fone detectado por `AVAudioSession.currentRoute.outputs`. VoiceOver ligado: `AccessibilityNotification.Announcement`, sem `AVSpeechSynthesizer`. O estado da chave de silencioso **não é legível**; validação só em aparelho físico. |
| 4 | TACO | 4ª ed. (NEPA/Unicamp, 2011): "É permitida a reprodução total ou parcial, desde que citada a fonte". Pode ir embutida com citação. Formato: **JSON** com o subconjunto curado (~30 itens) em `Packages/Core/Sources/Core/Resources/food-catalog.json`. |
| 5 | Persistência e Saúde | SwiftData com `VersionedSchema` desde a V1, no target do app; repositório por protocolo no Core. HealthKit (fatia 2): correlação `.food` com 4 `HKQuantitySample`, permissão só de escrita, entitlement `com.apple.developer.healthkit`, `NSHealthUpdateUsageDescription`. Privacy Manifest na fatia 1 (UserDefaults `CA92.1`, nenhum dado coletado). |

## Visão geral

O app segue o que já existe: **MVVM com `@Observable` + Clean em pacotes locais** (README). Regras puras e contratos no `Core` (Foundation apenas, compila e testa em Linux); componentes visuais no `DesignSystem`; frameworks Apple (AVFoundation, Vision, SwiftData, HealthKit, AVSpeech) só no target `Prato`, atrás de protocolos.

```mermaid
flowchart TB
    subgraph App["Target Prato (iOS)"]
        Root[RootView / AppRouter]
        subgraph Features
            Cam[Camera\nCameraScreen + CameraViewModel]
            Plate[Plate\nPlateScreen + PlateViewModel\nWeightSheet, AddFoodSheet]
            Today[Today\nTodayScreen + TodayViewModel]
            Settings[Settings sheet]
        end
        subgraph Services["Serviços (adaptadores de framework)"]
            CamSvc[CameraService\nAVCaptureSession]
            Speech[SpeechService\nAVSpeechSynthesizer + AVAudioSession]
            Route[AudioContextProvider\nrota, VoiceOver, ligação]
            Repo[SwiftDataMealRepository\nSchemaV1]
            Thumb[ThumbnailMaker\nImageIO]
            Recog[VisionFoodRecognizer\nfatia 1b]
            Health[HealthKitMealWriter\nfatia 2]
            Flags[FeatureFlags\nInfo.plist]
        end
    end
    subgraph Core["Pacote Core (Foundation, Linux-safe)"]
        Domain[Food, Portion, PlateItem,\nPlateEstimate, MealRecord]
        Rules[WeightInput · PortionSplitter ·\nNutritionCalculator · SpokenSummary ·\nSpeechPolicy · VisionLabelMap]
        Catalog[BundledFoodCatalog\nfood-catalog.json TACO]
        Ports[Protocolos: FoodCatalog,\nMealRepository, HealthWriting]
        State[ViewState, AppError]
    end
    subgraph DS["Pacote DesignSystem"]
        Comp[ConfidenceRing · ConfidenceBadge ·\nFoodChip/FoodChipGrid · MacroTile ·\nPrimaryActionButton · UndoToast · PermissionCard]
        Tokens[PratoColor · pratoGlass · skeleton]
    end
    Root --> Cam --> Plate --> Today
    Today --> Settings
    Cam --> CamSvc
    Cam --> Thumb
    Plate --> Rules
    Plate --> Catalog
    Plate --> Speech
    Speech --> Route
    Plate --> Recog
    Today --> Repo
    Today --> Health
    Repo --> Ports
    Health --> Ports
    Features --> Comp
    Features --> State
```

Estrutura de pastas proposta (cria o que ainda não existe, sem mexer no que funciona):

```
App/Sources/
  PratoApp.swift, RootView.swift (vira o roteador: abre na Câmera)
  AppEnvironment.swift, FeatureFlags.swift
  Features/Camera/   Features/Plate/   Features/Today/   Features/Settings/
  Services/Camera/   Services/Speech/  Services/Persistence/  Services/Health/ (fatia 2)
  Services/Recognition/ (fatia 1b)
App/Resources/ Localizable.xcstrings, InfoPlist.xcstrings (novo), PrivacyInfo.xcprivacy (novo)
Packages/Core/Sources/Core/ Domain/, Rules/, Catalog/, Ports/, Resources/food-catalog.json
Packages/DesignSystem/Sources/DesignSystem/ Components/
```

## Decisões (ADR curto)

| # | Decisão | Alternativas | Por quê |
|---|---|---|---|
| D1 | **Fatia 1 dividida em 1a (chips) e 1b (Vision sugere chips)** | Fatia 1 única com reconhecimento | O classificador do Vision é genérico e de imagem inteira; a qualidade em prato brasileiro misto é desconhecida até medir nos 50 pratos de referência. A 1a entrega o "uau" (peso real falado) sem esse risco. O design já trata o reconhecimento como melhoria ("chips primeiro"). |
| D2 | **1b com `ClassifyImageRequest` (Vision, iOS 18) + `VisionLabelMap` no Core** | (a) Core ML próprio treinado em pratos brasileiros; (b) Foundation Models com imagem; (c) modelo aberto (Food-101 etc.) convertido | Conferi as 1.303 classes do Vision no macOS: há `rice`, `bean`, `beef`, `steak`, `meat`, `grilled_chicken`, `fried_chicken`, `fish`, `egg`, `pasta`, `spaghetti`, `potato`, `fries`, `salad`, `lettuce`, `vegetable`, `broccoli`, `carrot`, `tomato`, `sausage`, `soup`, `food`. Faltam farofa, purê e mandioca (ficam só em chip). Nativo, zero MB a mais, iOS 18. (a) exige dataset, treino e ~10–30 MB: G. (b) a entrada de imagem (`Attachment`) é **iOS 27+** e só em aparelhos com Apple Intelligence: não serve de base. (c) Food-101 é culinária ocidental, licenças variadas, sem ganho claro sobre o Vision. |
| D3 | **Foundation Models com imagem como melhoria progressiva futura (iOS 27+)**, não nesta feature | Subir o deployment target | Manter iOS 18 (ADR 0005 citado no `Base.xcconfig`). Quando vier: `if #available(iOS 27, *)` + `SystemLanguageModel.default.availability`, `@Generable` com a lista fechada de `FoodID`. Exige Xcode 27 no CI. |
| D4 | **Divisão do peso por porção típica × fator (Pouco/Normal/Bastante)** | Partes iguais; área na foto (segmentação) | Partes iguais erra muito (farofa 406 kcal/100 g contra salada ~15). Segmentação é G e depende de modelo. Porção típica é uma coluna no catálogo, regra pura, testável, e serve também para a fatia 3. |
| D5 | **Catálogo TACO embutido em JSON no pacote Core** (`Bundle.module`) | SQLite; tabela inteira (597 itens); TBCA-USP | ~30 itens cabem em < 15 KB; JSON decodifica em < 5 ms, roda em Linux no CI (SQLite3 exigiria configuração extra). Sem busca livre na fatia 1, não há consulta que justifique SQLite. TBCA é CC BY-NC-ND (não comercial): descartada. |
| D6 | **SwiftData no target do app, com `VersionedSchema` desde a V1**; `MealRepository` (protocolo) no Core | Core Data; GRDB; SwiftData dentro do Core | README já escolhe SwiftData. Fica fora do Core porque o Core roda em Linux. Versionar desde a V1 custa ~20 linhas e evita dor na fatia 2. |
| D7 | **Valores nutricionais gravados como snapshot na refeição** (com `catalogVersion`) | Recalcular a partir do catálogo ao exibir | Atualizar a TACO não pode mudar refeições antigas; RN5 pede versão registrada. |
| D8 | **Áudio por rota:** sem fone `.ambient`; com fone ou pedido explícito `.playback/.spokenAudio` | Sempre `.playback`; sempre `.ambient`; truques para detectar o silencioso | Não há API pública para ler a chave de silencioso. `.ambient` respeita a chave; relatos indicam que com a chave ligada `.ambient` pode ficar mudo **mesmo no fone**, então com fone usamos `.playback` (o som vai só para o fone, sem constrangimento). Truques (tocar som mudo e medir) são frágeis e arriscam App Review. |
| D9 | **VoiceOver: anúncio de acessibilidade, nunca voz própria** | Tocar a voz e o VoiceOver juntos | RN10 e cenário "VoiceOver ativo": uma leitura só. |
| D10 | **Câmera própria (AVCaptureSession) + `PhotosPicker` para galeria** | `UIImagePickerController` | O design pede câmera em tela cheia com controles em vidro e `matchedGeometryEffect`. `PhotosPicker` roda fora do processo: não precisa de `NSPhotoLibraryUsageDescription`. |
| D11 | **Foto original nunca é gravada**; só miniatura JPEG de 256 px (`@Attribute(.externalStorage)`) | Guardar a foto inteira | RN12/RN19, LGPD (minimização) e espaço em disco. |
| D12 | **Data da refeição = EXIF `DateTimeOriginal` da foto** (galeria), senão o instante da captura | Sempre "agora" | RN16 e lacuna 4 do design. ImageIO lê o EXIF sem permissão de fototeca. |
| D13 | **Saúde (fatia 2) grava depois da janela de "Desfazer" (5 s)**; pedido de permissão no toque em Confirmar | Gravar na hora e apagar se desfizer | Evita gravar e apagar no Saúde; outros apps não veem refeição fantasma. Se o app fechar antes, estado `pending` e nova tentativa na próxima abertura (já previsto no design). |
| D14 | **Feature flags em tempo de build** (chave no Info.plist vinda do `.xcconfig`), no mesmo padrão do `AppEnvironment` | Remote config; `#if DEBUG` | Sem backend (PRD). Testável com `from(infoDictionary:)`. Cada flag morre quando a fatia vai para produção. |
| D15 | **Sem dependências externas** (nem snapshot testing) | swift-snapshot-testing | Filtro "Simples". Visual coberto por `#Preview` + revisão no PR; reavaliar se a regressão visual doer. |

## Modelagem de dados

### Domínio (Core, `Sendable`, sem framework Apple)

| Tipo | Campos | Observação |
|---|---|---|
| `FoodID` | `rawValue: String` (ex.: `rice`, `beans-carioca`) | Estável; é a chave da miniatura, do mapa do Vision e da persistência. |
| `FoodGroup` | `base`, `meat`, `sides`, `salads` | Agrupa o sheet "Adicionar". |
| `NutrientsPer100g` | `kcal`, `protein`, `carbs`, `fat` (`Double`) | Valores TACO por 100 g, preparação cozida/pronta. |
| `Food` | `id`, `nameKey` (String Catalog), `group`, `tacoNumber: Int`, `tacoDescription: String`, `per100g`, `typicalPortionGrams: Double`, `quickPickRank: Int?` | `quickPickRank` 1–12 = grade inicial da fase A. |
| `Portion` | `small` (0,5) · `normal` (1,0) · `large` (1,5) | `factor: Double`. **[PREMISSA]** |
| `PlateItem` | `foodID`, `portion` | O que o usuário escolheu. |
| `Confidence` | `photo`, `weighed` | RN2. Persistido como `String`. |
| `PlateEstimate` | `confidence`, `totalGrams`, `itemGrams: [FoodID: Double]`, `kcal`, `kcalRange: ClosedRange<Double>`, `protein`, `carbs`, `fat`, `marginPercent: Int` | Resultado do cálculo, sem arredondar. |
| `SpokenSummary` | `confidence`, `kcal`, `kcalLow`, `kcalHigh` (dezena), `protein`, `carbs`, `fat` (grama inteiro) | RN9. Números já arredondados; o texto sai do String Catalog no app. |
| `MealRecord` | `id: UUID`, `takenAt: Date`, `confidence`, `weighedGrams: Int?`, `kcal`, `kcalLow`, `kcalHigh`, `protein`, `carbs`, `fat`, `items: [MealRecord.Item]` (`foodID`, `portion`, `grams`), `catalogVersion: String`, `thumbnailJPEG: Data?` | O que é salvo (snapshot, D7). |

### Persistência (target do app, SwiftData)

```swift
enum SchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] { [MealEntity.self, MealItemEntity.self] }
}

@Model final class MealEntity {
    #Index<MealEntity>([\.takenAt])            // iOS 18
    @Attribute(.unique) var id: UUID
    var takenAt: Date
    var confidenceRaw: String
    var weighedGrams: Int?
    var kcal: Double; var kcalLow: Double; var kcalHigh: Double
    var protein: Double; var carbs: Double; var fat: Double
    var catalogVersion: String
    @Attribute(.externalStorage) var thumbnailJPEG: Data?
    @Relationship(deleteRule: .cascade, inverse: \MealItemEntity.meal) var items: [MealItemEntity]
}

@Model final class MealItemEntity {
    var foodID: String; var portionRaw: String; var grams: Double
    var meal: MealEntity?
}
```

- Consulta do dia: `#Predicate { $0.takenAt >= start && $0.takenAt < end }` com `Calendar.current.dateInterval(of: .day, for:)` (fuso local, RN16).
- Total do dia calculado em memória (poucas refeições por dia), sem coluna agregada.
- **Migração:** nenhuma agora (store novo). Fatia 2 adiciona `healthSyncRaw: String?` e `healthSyncedAt: Date?` em `SchemaV2` com `MigrationStage.lightweight`. Ficam fora da V1 de propósito (sem campo "para o futuro").
- Store local, sem CloudKit (`ModelConfiguration(cloudKitDatabase: .none)`): PRD exclui sincronização, e dado de saúde fora do iCloud simplifica a revisão.

### Catálogo (`food-catalog.json`)

```json
{
  "source": "TACO - Tabela Brasileira de Composição de Alimentos, 4ª ed. rev. e ampl., NEPA/UNICAMP, 2011",
  "version": "TACO-4-2011+prato-1",
  "foods": [
    { "id": "rice", "nameKey": "food.rice", "group": "base", "tacoNumber": 0,
      "tacoDescription": "<descrição exata da TACO>", "per100g": { "kcal": 0, "protein": 0, "carbs": 0, "fat": 0 },
      "typicalPortionGrams": 150, "quickPickRank": 1 }
  ]
}
```

(números acima são marcadores; a curadoria é a tarefa 1a-02.) Regras de curadoria: usar a preparação pronta mais próxima do que se serve no por quilo (ex.: arroz tipo 1 cozido, feijão carioca cozido, peito de frango grelhado sem pele); item sem correspondente na TACO **não entra** (nada de misturar fontes na fatia 1). Os valores do protótipo (`PrototypeModels.swift`) são fake e não devem ser copiados.

## Contratos

### APIs externas

**Nenhuma.** Não há rede nesta feature (RN12, PRD "Fora do escopo"). Sem endpoints, timeout ou retry HTTP. Os "contratos externos" são frameworks do sistema:

| Framework | Chamada | Timeout / falha |
|---|---|---|
| AVFoundation (câmera) | `AVCaptureDevice.requestAccess(for: .video)`, `AVCapturePhotoOutput.capturePhoto` | Sessão não inicia em 3 s → `AppError.cameraUnavailable`; galeria sempre disponível. |
| Vision (1b) | `ClassifyImageRequest().perform(on: CGImage)` | Corte em 2 s (design): some o skeleton e a grade continua sem pré-seleção. Erro → mesma coisa, sem mensagem. |
| AVSpeechSynthesizer | `speak(_:)`, delegate `willSpeakRangeOfSpeechString` | Voz pt-BR ausente → só legenda (sem erro). |
| HealthKit (fatia 2) | `requestAuthorization(toShare:read:)`, `save(_:)`, `deleteObjects(of:predicate:)` | Falha → `pending`, nova tentativa na próxima abertura; nunca bloqueia a refeição. |

### Protocolos e assinaturas entre camadas

Core (regras puras):

```swift
public enum WeightParseResult: Equatable, Sendable {
    case empty
    case unreadable
    case outOfRange(grams: Int)
    case valid(grams: Int)
}
public enum WeightInput {
    public static let validRange: ClosedRange<Int> = 50...2_000          // RN6 [PREMISSA]
    /// Aceita "482", "0,482", "0.482", "1.240" (pt-BR). Valor < 10 = kg. Sem NumberFormatter (determinístico em Linux).
    public static func parse(_ text: String) -> WeightParseResult
}

public enum PortionSplitter {
    /// Soma dos gramas devolvidos == totalGrams. Um item só recebe tudo.
    public static func split(totalGrams: Double, items: [PlateItem], catalog: some FoodCatalog) -> [FoodID: Double]
    /// Fatia 3: peso estimado sem balança = Σ porçãoTípica × fator.
    public static func estimatedTotal(items: [PlateItem], catalog: some FoodCatalog) -> Double
}

public struct EstimateMargins: Sendable, Equatable {
    public var weighed: Double = 0.15   // RN4 [PREMISSA]
    public var photo: Double = 0.30     // RN3 [PREMISSA]
}
public enum CalculationError: Error, Equatable, Sendable { case noItems, unknownFood(FoodID) }
public struct NutritionCalculator: Sendable {
    public init(catalog: some FoodCatalog, margins: EstimateMargins = .init())
    public func estimate(items: [PlateItem], weighedGrams: Int?) throws(CalculationError) -> PlateEstimate
}

public struct SpokenSummary: Equatable, Sendable { public init(_ estimate: PlateEstimate) }

public enum SpeechTrigger: Sendable { case resultAppeared, recalculated, replayTapped }
public struct SpeechContext: Sendable, Equatable {
    public var speakSetting: Bool, voiceOverRunning: Bool, headphonesConnected: Bool, inCall: Bool
}
public enum AudioPolicy: Sendable, Equatable { case respectSilentSwitch, playEvenIfSilent }
public enum SpeechAction: Sendable, Equatable { case none, announceWithVoiceOver, speak(AudioPolicy) }
public enum SpeechPolicy {
    public static func action(for trigger: SpeechTrigger, in context: SpeechContext) -> SpeechAction
}
```

Tabela de verdade de `SpeechPolicy` (vira teste parametrizado):

| Trigger | VoiceOver | Ajuste "Falar" | Fone | Ligação | Ação |
|---|---|---|---|---|---|
| `resultAppeared` | sim | qualquer | qualquer | qualquer | `announceWithVoiceOver` |
| `resultAppeared` | não | desligado | qualquer | qualquer | `none` |
| `resultAppeared` | não | ligado | qualquer | sim | `none` |
| `resultAppeared` | não | ligado | sim | não | `speak(.playEvenIfSilent)` |
| `resultAppeared` | não | ligado | não | não | `speak(.respectSilentSwitch)` |
| `recalculated` | qualquer | qualquer | qualquer | qualquer | `none` (RN11) |
| `replayTapped` | sim | qualquer | qualquer | qualquer | `announceWithVoiceOver` |
| `replayTapped` | não | qualquer | qualquer | sim | `none` (fala depois da ligação: fora do escopo da 1a) |
| `replayTapped` | não | qualquer | qualquer | não | `speak(.playEvenIfSilent)` |

Core (portas):

```swift
public protocol FoodCatalog: Sendable {
    var version: String { get }
    var foods: [Food] { get }
    func food(_ id: FoodID) -> Food?
    var quickPicks: [Food] { get }          // 12 itens, ordenados por quickPickRank
}
public struct BundledFoodCatalog: FoodCatalog {
    public static func load(from bundle: Bundle = .module) throws -> BundledFoodCatalog
}

@MainActor
public protocol MealRepository: AnyObject {
    func save(_ meal: MealRecord) throws
    func delete(id: UUID) throws
    func meals(in interval: DateInterval) throws -> [MealRecord]
}

// Fatia 2
public enum HealthAuthorization: Sendable { case unavailable, notDetermined, denied, authorized }
public protocol HealthWriting: Sendable {
    func authorization() async -> HealthAuthorization
    func requestAuthorization() async throws
    func write(_ meal: MealRecord) async throws
    func deleteMeal(id: UUID) async throws
}

// Fatia 1b (regra pura)
public enum VisionLabelMap {
    /// "rice" -> rice, "grilled_chicken" -> chicken-grilled, "steak"/"beef"/"meat" -> beef ...
    public static func foods(for observations: [(label: String, confidence: Float)], threshold: Float) -> [FoodID]
}
```

App (adaptadores):

```swift
enum CameraAuthorization: Sendable { case notDetermined, authorized, denied, restricted }
struct CapturedPhoto: Sendable { let jpeg: Data; let takenAt: Date }

protocol CameraControlling: Sendable {
    func authorization() async -> CameraAuthorization
    func requestAccess() async -> Bool
    func start() async throws(AppError)
    func stop() async
    func capture() async throws(AppError) -> CapturedPhoto
}

@MainActor protocol AudioContextProviding: AnyObject {
    var headphonesConnected: Bool { get }
    var voiceOverRunning: Bool { get }
    var inCall: Bool { get }
}

@MainActor protocol SpeechSpeaking: AnyObject {
    var isSpeaking: Bool { get }
    var spokenRange: Range<String.Index>? { get }   // legenda com destaque
    func speak(_ text: String, language: String, policy: AudioPolicy)
    func announce(_ text: String)                    // VoiceOver
    func stop()
}

enum ThumbnailMaker {
    /// ImageIO, maxPixelSize 256, JPEG 0.7, fora da main. Também lê EXIF DateTimeOriginal.
    static func make(from jpeg: Data) async -> (thumbnail: Data?, takenAt: Date?)
}

protocol FoodRecognizing: Sendable {                  // fatia 1b
    func suggestions(for jpeg: Data) async -> [FoodID]   // nunca lança; vazio = nada reconhecido
}
```

Novos casos de `AppError` (só os que a fatia usa, cada um com chave `error.*` no String Catalog; o teste existente já garante prefixo e unicidade):

| Fatia | Casos |
|---|---|
| 1a | `cameraDenied`, `cameraUnavailable`, `weightOutOfRange`, `calculationFailed`, `storageFailed` |
| 1b | `nothingRecognized` |
| 2 | `healthDenied`, `healthWriteFailed` |
| 4 | `scaleUnreadable` |

## Concorrência e estado

| Peça | Isolamento | Roda onde | Notas |
|---|---|---|---|
| `CameraViewModel`, `PlateViewModel`, `TodayViewModel`, `SettingsViewModel` | `@MainActor @Observable final class` | Main | Estado de tela em `ViewState<...>` + enum de fase do Prato (`choosing`, `needsWeight`, `result`). |
| Regras do Core (`WeightInput`, `PortionSplitter`, `NutritionCalculator`, `SpeechPolicy`) | Funções puras, `Sendable` | Chamadas na main (custam microssegundos) | Recalcular a cada toque é instantâneo: sem spinner (filtro "Sexy"). |
| `BundledFoodCatalog` | Struct imutável `Sendable` | Carregado uma vez em `Task` na abertura, fora da main | ~15 KB; pronto antes de a primeira foto ser tirada. |
| `CameraService` | `actor` | Executor do actor | `AVCaptureSession` não é `Sendable`: fica dentro do actor; o preview recebe a sessão via `nonisolated(unsafe) let session` em **um único arquivo** (débito aceito, ver abaixo). `startRunning()` nunca na main (abrir em < 1 s). Captura via `withCheckedThrowingContinuation` no delegate. |
| `ThumbnailMaker` | `nonisolated` async | Executor global | ImageIO thumbnail + EXIF. A foto original é descartada logo depois. |
| `SpeechService` | `@MainActor final class` + `NSObject` delegate | Main | Delegate `nonisolated` → `Task { @MainActor in ... }` para atualizar `spokenRange`. Configura e ativa a `AVAudioSession` por fala; desativa com `.notifyOthersOnDeactivation` ao terminar. |
| `AudioContextProvider` | `@MainActor` | Main | Lê `AVAudioSession.currentRoute`, `UIAccessibility.isVoiceOverRunning`, `CXCallObserver().calls`. Observa `routeChangeNotification`: `.oldDeviceUnavailable` (tirou o fone) → `stop()` imediato. |
| `SwiftDataMealRepository` | `@MainActor` (usa `mainContext`) | Main | Volume mínimo (poucas linhas por dia). Testado com `ModelConfiguration(isStoredInMemoryOnly: true)`. |
| `VisionFoodRecognizer` (1b) | `struct` `Sendable`, async | Executor global | `ClassifyImageRequest` sobre imagem reduzida (≤ 1024 px). Corrida com `Task.sleep(2 s)` via `withTaskGroup`; perdeu → `[]`. |
| `HealthKitMealWriter` (2) | `actor` (HKHealthStore é thread-safe) | Executor do actor | Disparado por um `MealSaveCoordinator` `@MainActor` 5 s após confirmar (D13). |

Configuração de áudio (D8), em código:

```swift
switch policy {
case .respectSilentSwitch:
    try session.setCategory(.ambient, mode: .default)                       // mistura com o que estiver tocando
case .playEvenIfSilent:
    try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
}
try session.setActive(true)
synthesizer.usesApplicationAudioSession = true
// fim da fala: try session.setActive(false, options: .notifyOthersOnDeactivation)
```

Fone conectado = alguma saída em `[.headphones, .bluetoothA2DP, .bluetoothLE, .bluetoothHFP, .usbAudio, .carAudio]`. AirPlay **não** conta (pode ser caixa de som na sala).

VoiceOver: `AccessibilityNotification.Announcement(AttributedString(text)` com `accessibilitySpeechAnnouncementPriority = .high`)`.post()`. A legenda fica `accessibilityHidden(true)` (design). O anúncio sai 0,5 s depois da transição para a fase C, para não competir com a troca de tela.

**Só valida no aparelho físico** (o simulador não tem chave de silencioso, rota de fone real nem VoiceOver fiel):
1. Silencioso ligado, sem fone: resultado não emite som; "Ouvir de novo" fala pelo alto-falante.
2. Silencioso desligado, sem fone: fala sozinha.
3. Silencioso ligado, com AirPods e com fone USB-C: fala sozinha só no fone.
4. Tirar o fone durante a fala: para na hora e não sai pelo alto-falante.
5. Música tocando: abaixa (`.playback`) ou mistura (`.ambient`) e volta depois.
6. Durante ligação: não fala.
7. VoiceOver: uma leitura só, sem voz sintetizada.
8. Voz pt-BR presente e duração ≤ 7 s (RN9).

Limitação aceita: com `.ambient` e silencioso ligado o sintetizador "fala mudo" e o app **não sabe** disso. A legenda vai destacar as palavras mesmo sem som. Ver "Para revisar".

## Dependências

| Item | Fatia | Onde |
|---|---|---|
| SDKs externos | — | **Nenhum.** Só frameworks Apple: AVFoundation, AVFAudio, Vision (1b), ImageIO, PhotosUI, SwiftData, CallKit (`CXCallObserver`, sem permissão), TipKit, HealthKit (2). |
| `NSCameraUsageDescription` | 1a | `project.yml` → `targets.Prato.info.properties` (o `App/Info.plist` é gerado pelo XcodeGen e está no `.gitignore`). Tradução en/pt-BR em `App/Resources/InfoPlist.xcstrings`. Texto do design. |
| `NSHealthUpdateUsageDescription` | 2 | Idem. Sem `NSHealthShareUsageDescription`: o app não lê nada do Saúde (só apaga o que gravou). Se o teste em aparelho mostrar que `deleteObjects` exige leitura, adicionar leitura dos 4 tipos + a chave (texto já existe no design). |
| Entitlement `com.apple.developer.healthkit = true` | 2 | `App/Prato.entitlements`, declarado em `project.yml` (`entitlements:`). **Ação manual:** habilitar a capability HealthKit nos três App IDs (`.dev`, `.qa`, produção) no portal. Sem `healthkit.access` (não é dado clínico) e sem background delivery. |
| `PrivacyInfo.xcprivacy` | 1a | `App/Resources/PrivacyInfo.xcprivacy`: `NSPrivacyTracking = false`, `NSPrivacyTrackingDomains = []`, `NSPrivacyCollectedDataTypes = []` (nada sai do aparelho), `NSPrivacyAccessedAPITypes`: `NSPrivacyAccessedAPICategoryUserDefaults` com motivo `CA92.1` (ajuste "Falar resultado", nota de primeiro uso, TipKit). Não usar APIs de timestamp de arquivo nem espaço em disco (evita novos motivos). |
| App Privacy (App Store Connect) | 1a | "Dados não coletados". |
| Política de privacidade (URL) | 2 | Obrigatória para apps com HealthKit (diretriz 5.1.3 / 2.5.1). Pode ser uma página estática. **Ação do usuário.** |
| Background modes | — | Nenhum. A fala acontece com o app aberto. |

## Feature flags

Padrão: chave `FF_*` no `.xcconfig` → chave no Info.plist via `project.yml` → `FeatureFlags.from(infoDictionary:)` (mesmo desenho testável do `AppEnvironment`). Ausente = desligada (seguro em produção). Cada flag é removida quando a fatia vai para produção.

| Flag | Default Dev / QA / Prod | Lida em | Controla |
|---|---|---|---|
| `plateRecognition` (`FF_PLATE_RECOGNITION`) | on / off / off | `PlateViewModel.init` (decide se injeta `VisionFoodRecognizer` ou um que devolve `[]`) | Fatia 1b. Liga em QA só depois de medir no conjunto de referência. |
| `healthKitSync` (`FF_HEALTHKIT_SYNC`) | on / off / off | `MealSaveCoordinator`, `SettingsViewModel` | Fatia 2. |
| `skipWeight` (`FF_SKIP_WEIGHT`) | on / off / off | `PlateViewModel` (botão "Pular peso") | Fatia 3. |
| `scaleScan` (`FF_SCALE_SCAN`) | on / off / off | `WeightSheet` | Fatia 4. |

A fatia 1a não precisa de flag: é o fluxo base. O ajuste "Falar resultado" é preferência do usuário (`@AppStorage("settings.speakResult")`, padrão ligado), não flag.

## Quebra técnica por fatia

Convenção: cada linha é um PR (< ~300 linhas de código; arquivos de dados e strings não contam), branch `feat/...`, commit `test(...)` com o teste falhando **antes** do `feat(...)`. Ordem = ordem de execução.

### Fatia 1a — Prato por quilo falado, alimentos por chips (sem reconhecimento)

| # | Fatia | Tarefa técnica | Arquivos/módulos | Est. | Testes necessários |
|---|---|---|---|---|---|
| 1a-01 | 1a | Domínio + parser de peso (RN6) | Core: `Domain/Food.swift`, `Domain/Portion.swift`, `Domain/PlateItem.swift`, `Rules/WeightInput.swift` | P | `WeightInputTests`: "482"→482; "0,482"/"0.482"→482; "1.240"/"1,240"→1240; "5000"→outOfRange; "49"→outOfRange; ""→empty; "abc"/"0"→unreadable; espaços e "g"/"kg" no fim. Roda em Linux. |
| 1a-02 | 1a | Catálogo TACO: JSON curado (~30 itens, 12 quick picks) + `BundledFoodCatalog` | Core: `Catalog/BundledFoodCatalog.swift`, `Resources/food-catalog.json`, `Package.swift` (`resources: [.process("Resources")]`) | M | `FoodCatalogIntegrityTests`: carrega do `Bundle.module`; ids únicos; 12 quick picks com ranks 1–12 sem buraco; `typicalPortionGrams > 0`; macros ≥ 0; **Atwater**: `|kcal − (4P + 4C + 9G)| ≤ 15%` por item (pega erro de digitação); `version` e `source` não vazios. |
| 1a-03 | 1a | Divisão do peso + cálculo + resumo falado (RN4, RN9) | Core: `Rules/PortionSplitter.swift`, `Rules/NutritionCalculator.swift`, `Domain/PlateEstimate.swift`, `Domain/SpokenSummary.swift` | M | Soma das partes = total; item único recebe tudo; Bastante > Normal > Pouco; caso arroz+feijão+frango 482 g com valores conhecidos; `noItems`; `unknownFood`; faixa ±15% (pesado) e ±30% (foto); arredondamento de kcal para dezena (635→640, 634→630) e macros para inteiro. |
| 1a-04 | 1a | `SpeechPolicy` (RN10, RN11) + novos `AppError` da 1a + `MealRecord` + protocolo `MealRepository` | Core: `Rules/SpeechPolicy.swift`, `AppError.swift`, `Domain/MealRecord.swift`, `Ports/MealRepository.swift`; `Localizable.xcstrings` (chaves `error.*`) | P | Teste parametrizado com a tabela de verdade acima; testes de `AppError` existentes cobrem os novos casos. |
| 1a-05 | 1a | Componentes do DesignSystem, parte 1: `ConfidenceRing`, `ConfidenceBadge`, `MacroTile`, `PrimaryActionButton` | DesignSystem: `Components/*` | M | Unit test da lógica não visual (ex.: estilo do anel por `Confidence`, texto "~" nos macros); `#Preview` de todos os estados; contraste do token `warning` em `PaletteAccessibilityTests` se for criado. |
| 1a-06 | 1a | Componentes do DesignSystem, parte 2: `FoodChip`, `FoodChipGrid` (`Layout` fluido), `UndoToast`, `PermissionCard` | DesignSystem: `Components/*` | M | Teste do `Layout` (quebra de linha calculada para larguras dadas); `#Preview` com Dynamic Type XXXL e estados selecionado/sugerido/problema. |
| 1a-07 | 1a | Persistência: `SchemaV1`, `MealEntity`, `MealItemEntity`, `SwiftDataMealRepository`, `ModelContainer` no `PratoApp` | App: `Services/Persistence/*` | M | `SwiftDataMealRepositoryTests` em memória: salvar e listar por dia; refeição às 23:59 e 00:01 em dias diferentes (fuso local); apagar remove itens (cascade); mapeamento ida e volta `MealRecord` ↔ entidade. |
| 1a-08 | 1a | `FeatureFlags` + Privacy Manifest + `NSCameraUsageDescription` + `InfoPlist.xcstrings` | App: `FeatureFlags.swift`, `Resources/PrivacyInfo.xcprivacy`, `Resources/InfoPlist.xcstrings`; `project.yml`; `Config/*.xcconfig` | P | `FeatureFlagsTests` (ausente = off; "YES" = on). Regressão: `Info.plist` gerado contém `NSCameraUsageDescription` (lido do bundle no teste de app). |
| 1a-09 | 1a | Câmera: `CameraService` (actor), preview, `CameraViewModel`, `CameraScreen` com estados (carregando, pronta, erro, sem permissão) + `PhotosPicker` + `ThumbnailMaker` (miniatura + EXIF) | App: `Services/Camera/*`, `Features/Camera/*` | M | `CameraViewModelTests` com `CameraControlling` fake: negado → `failed(.cameraDenied)` e galeria disponível (cenário "Câmera negada"); falha ao iniciar → `cameraUnavailable`; captura → navega para Prato com data. `ThumbnailMakerTests`: ≤ 256 px; lê `DateTimeOriginal` de um JPEG de fixture. |
| 1a-10 | 1a | `PlateViewModel`: fases A/B/C, chips, porção, peso, recálculo, gatilho de fala via `SpeechPolicy`, confirmar | App: `Features/Plate/PlateViewModel.swift` | M | BDD com fakes (`SpeechSpeaking`, `AudioContextProviding`, `MealRepository`): cenários "Resultado com peso digitado", "Peso em quilos", "Peso fora da faixa", "Corrigir alimentos" (recalcula e **não** fala; ponto de "novo resultado"), "Modo silencioso sem fone" (política `.respectSilentSwitch` + haptic), "VoiceOver ativo" (só `announce`, uma vez). Remover todos os chips volta para a fase A. |
| 1a-11 | 1a | Telas: `PlateScreen`, `WeightSheet`, `AddFoodSheet`, `SpokenCaption`, nota de primeiro uso (RN20) | App: `Features/Plate/*` | M | `#Preview` de todos os estados da tabela do design; `WeightSheet` usa `WeightInput` (já testado). Checagem manual: Dynamic Type de acessibilidade e Reduce Motion. |
| 1a-12 | 1a | `SpeechService` + `AudioContextProvider` + ajuste "Falar resultado" (sheet Ajustes) + dica TipKit | App: `Services/Speech/*`, `Features/Settings/*` | M | Unit: escolha de categoria por `AudioPolicy` (sessão atrás de um protocolo fino); voz ausente → só legenda; texto pt-BR montado a partir do `SpokenSummary` bate com o String Catalog. **Checklist em aparelho** (itens 1–8 acima). |
| 1a-13 | 1a | `TodayViewModel` + `TodayScreen` + `MealRow`: lista e total do dia, dia vazio, navegação entre dias, apagar com confirmação, toast "Desfazer" 5 s | App: `Features/Today/*` | M | BDD: "Confirmar e salvar" (parte local: linha com miniatura, horário, kcal, selo), "Desfazer" (some da lista em até 5 s, relógio injetado), "Dia vazio", erro ao carregar → `failed(.storageFailed)`, total com "~" quando há estimativa. |
| 1a-14 | 1a | Roteamento final: abre na Câmera, pílula "Hoje", Câmera → Prato → Hoje, `matchedGeometryEffect`; remove o `RootView` temporário | App: `RootView.swift`, `PratoApp.swift` | P | Teste de `AppRouter` (estado inicial = câmera; confirmar → Hoje com toast). Medição manual de abertura < 1 s em aparelho (Instruments, App Launch). |

### Fatia 1b — A foto sugere os chips

| # | Fatia | Tarefa técnica | Arquivos/módulos | Est. | Testes necessários |
|---|---|---|---|---|---|
| 1b-01 | 1b | `VisionLabelMap` (rótulos do Vision → `FoodID`, limiar) + `AppError.nothingRecognized` | Core: `Rules/VisionLabelMap.swift` | P | Mapa: `grilled_chicken`→frango; `steak`/`beef`/`meat`→carne; rótulo `food` abaixo do limiar → vazio; sem duplicatas. |
| 1b-02 | 1b | `VisionFoodRecognizer` (`ClassifyImageRequest`, corte 2 s) + flag `plateRecognition` | App: `Services/Recognition/*` | P | Fake de tempo: mais de 2 s → `[]`. Teste de integração com 3 fotos de fixture (arroz/feijão/frango, salada, não comida). |
| 1b-03 | 1b | `PlateViewModel`: estado "analisando", pré-seleção "sugerido", "nada reconhecido" (RN14), "foto ruim" | App: `Features/Plate/*` | M | BDD: "Nenhum alimento reconhecido (estado vazio)"; chips tocáveis durante a análise. |
| 1b-04 | 1b | Avaliação offline no conjunto de referência (50 pratos) e calibração do limiar | `docs/features/foto-prato-peso-falado/` (relatório) | M | Precisão/recall por alimento. **Critério para ligar a flag em QA** **[PREMISSA]**: precisão ≥ 0,8 nos 6 alimentos mais comuns. |

### Fatias 2 a 6 (planejamento em alto nível; quebra detalhada quando a fatia começar)

| Fatia | Tarefas técnicas | Est. | Testes |
|---|---|---|---|
| 2 — Saúde | `SchemaV2` (+`healthSyncRaw`, `healthSyncedAt`) com migração leve; `HealthKitMealWriter` (correlação `HKCorrelationType(.food)` com `dietaryEnergyConsumed`, `dietaryProtein`, `dietaryCarbohydrates`, `dietaryFatTotal`, mesmo `start/end = takenAt`, metadados `HKMetadataKeyExternalUUID = meal.id`, `HKMetadataKeyFoodType` = nomes dos alimentos); permissão no primeiro Confirmar (pedir os **4 tipos de quantidade**, não a correlação); `MealSaveCoordinator` grava após 5 s; apagar com `deleteObjects(of:predicate:)` por tipo usando `predicateForObjects(withMetadataKey:allowedValues:)`; retry de `pending` na abertura; entitlement + chave de uso + status em Ajustes | P+P+P | BDD com `HealthWriting` fake: "Primeiro salvamento pede permissão", "Saúde negado (não bloqueante, sem novo pedido)", "Desfazer" (não grava), apagar remove do Saúde. Integração em aparelho. |
| 3 — Só foto | `PortionSplitter.estimatedTotal`; faixa ±30%; botão "Pular peso" (flag `skipWeight`); fala "Entre…"; transição foto → peso real | P | Cenário "Só foto, sem peso". |
| 4 — Visor | `RecognizeTextRequest` (Vision, iOS 18) no recorte; parser puro `ScaleDisplayParser` no Core (ignora `R$` e `/kg`, aceita `0,000`, ranking de candidatos); `AppError.scaleUnreadable` | M | Cenários "Leitura do visor com sucesso/falha"; corpus de fotos de visor de 7 segmentos (risco alto de OCR). |
| 5 — Uma foto | Detectar visor na foto do prato (texto com padrão de peso) e reaproveitar a fatia 4 | M | Fixtures com prato + visor. |
| 6 — Widget | Extensão WidgetKit; App Group para o store SwiftData (exige mover o store para o container do grupo: migração de local de arquivo) | P/M | Timeline provider com dados fake. |

## Riscos e mitigação

| Tipo | Risco | Prob./Impacto | Mitigação |
|---|---|---|---|
| Técnico / UX | **Chave de silencioso não é detectável.** Com `.ambient` e silencioso o app "fala mudo" e a legenda destaca palavras sem som; o cenário "Modo silencioso sem fone" depende do comportamento do sistema. | Alta / Médio | Política por rota (D8); checklist em aparelho (itens 1–8) antes do merge de 1a-12; dica TipKit mostrada uma vez no primeiro resultado com texto condicional ("Se estiver no silencioso, eu não falo…"). Ajuste no design (ver Para revisar). |
| Produto / qualidade | **Erro do "com peso real" sem proporção da foto.** Dividir pela porção típica erra quando o prato foge do padrão (muita farofa, pouca salada); a meta é ≤ 15%. | Média / Alto | "Pouco/Normal/Bastante" por chip; medir no conjunto de 50 pratos antes do TestFlight externo; se passar de 15%, alargar a margem exibida (RN3/RN4 já permitem) e calibrar `typicalPortionGrams`. |
| Dados / licença | **Cobertura da TACO** para preparações de restaurante (molhos, frituras, farofa pronta) e exigência de citação. | Média / Médio | Curadoria com `tacoNumber` e `tacoDescription` rastreáveis; item sem TACO fica fora; citação em Ajustes ("Sobre os valores") e na descrição da App Store; teste de Atwater no catálogo. |
| App Review | HealthKit (fatia 2) exige política de privacidade, uso claro na UI e nada de dado de saúde em iCloud/anúncio (5.1.3, 2.5.1). | Média / Alto | Store local sem CloudKit; status do Saúde em Ajustes; política publicada antes do envio; permissão pedida em contexto (primeiro Confirmar). |
| App Review | Diretriz 1.4.1 (apps de saúde com números imprecisos). | Baixa / Alto | RN1/RN20: tudo como estimativa, nota "não é um app médico", sem conselho; faixa explícita sem peso. |
| Privacidade / LGPD | Hábitos alimentares e foto do prato podem ser dado pessoal sensível (art. 11). | Baixa / Médio | Nada sai do aparelho; foto original descartada (D11); "Dados não coletados" no App Privacy; Privacy Manifest sem coleta; apagar refeição apaga miniatura e amostras do Saúde. |
| Performance | Iniciar `AVCaptureSession` atrasa a abertura (> 1 s). | Média / Médio | `startRunning` no actor, fora da main; UI aparece com skeleton no obturador e galeria já ativa; medir com Instruments (App Launch) na 1a-14. |
| Concorrência | `AVCaptureSession` e `AVSpeechSynthesizer` não são `Sendable` no Swift 6 estrito. | Alta / Baixo | Isolar em um actor e em um `@MainActor`; um único `nonisolated(unsafe)` documentado (débito). |
| Técnico (1b) | Classificador genérico do Vision erra em prato misto brasileiro. | Alta / Médio | Só sugere (nunca decide); flag; critério de precisão em 1b-04. |
| CI | Runner `macos-15` pode não ter o SDK do iOS 18/26 que o código pede; Foundation Models com imagem exigiria Xcode 27. | Baixa / Médio | Tudo na 1a usa APIs do iOS 18; nada de iOS 27 nesta feature. |

## Débitos técnicos

**Existentes que atrapalham:**
- `Base.xcconfig` cita "ADR 0005", mas não existe `docs/adr/`. As decisões ficam neste documento; criar `docs/adr/` com as decisões transversais (D6, D14, D15) é um `docs:` separado.
- Não há target de UI test (XCUITest). Os cenários Gherkin são cobertos no nível de ViewModel (BDD com fakes); o caminho ponta a ponta fica manual nesta feature.
- `RootView` é temporário e será substituído na 1a-14.
- O `PrototypeModels.swift` tem valores nutricionais fake: não podem ser copiados para o catálogo.

**Novos, aceitos conscientemente:**
- `nonisolated(unsafe)` para expor a `AVCaptureSession` ao preview (um arquivo, comentado). Pagar quando a AVFoundation marcar os tipos como `Sendable`.
- Catálogo com ~30 itens, sem busca livre (RN13 deixa a busca fora do caminho principal). Pagar na feature de busca.
- Fatia 1a sem reconhecimento. Pagar na 1b.
- Sem snapshot test (D15). Reavaliar se houver regressão visual.
- Legenda não sabe se a fala foi audível no silencioso (limitação da plataforma).

## Estratégia de testes

| Nível | Ferramenta / onde | Cobre |
|---|---|---|
| Unit (regras puras) | Swift Testing no `Core`, roda em **Linux e macOS** no CI | RN3, RN4, RN6, RN9, RN10, RN11, RN14 (1b), integridade do catálogo (RN5). |
| Unit (componentes) | Swift Testing no `DesignSystem` | Lógica de estilo dos componentes, `Layout` dos chips, contraste de tokens novos. |
| BDD (aceite) | Swift Testing em `AppTests`, ViewModels com fakes injetados, nomes dos testes = nomes dos cenários | Todos os cenários Gherkin das fatias 1a/1b (tabela abaixo). |
| Integração | `AppTests` com SwiftData em memória; ImageIO com fixtures; Vision com fixtures (1b) | Persistência por dia, miniatura/EXIF, mapeamento do Vision. |
| Visual | `#Preview` por estado + revisão no PR | Estados das tabelas do design, Dynamic Type, Reduce Motion. |
| Manual em aparelho | Checklist anexado ao PR de 1a-12 e 1a-14 | Áudio (itens 1–8), VoiceOver, abertura < 1 s, câmera real. |
| Qualidade do número | Conjunto de 50 pratos pesados (planilha + script de cálculo usando o Core) | Métrica interna do PRD (≤ 15% com peso, ≤ 35% só foto). |

Mapa cenário → teste:

| Cenário do PRD | Fatia | Teste |
|---|---|---|
| Resultado com peso digitado | 1a | `PlateViewModelTests` + `NutritionCalculatorTests` + `SpeechPolicyTests` |
| Peso em quilos | 1a | `WeightInputTests` + `PlateViewModelTests` (mostra 482 g antes de calcular) |
| Peso fora da faixa | 1a | `WeightInputTests` + `PlateViewModelTests` (nada calculado nem falado) |
| Leitura do visor com sucesso / falha | 4 | `ScaleDisplayParserTests` + ViewModel do sheet |
| Só foto, sem peso | 3 | `NutritionCalculatorTests` (faixa) + `PlateViewModelTests` |
| Nenhum alimento reconhecido | 1b | `PlateViewModelTests` com `FoodRecognizing` fake vazio |
| Corrigir alimentos | 1a | `PlateViewModelTests` (recalcula, `SpeechSpeaking` fake sem chamada) |
| Modo silencioso sem fone | 1a | `SpeechPolicyTests` + `PlateViewModelTests` (haptic, "Ouvir de novo" visível) + **aparelho** |
| VoiceOver ativo | 1a | `PlateViewModelTests` (só `announce`, uma vez) + **aparelho** |
| Confirmar e salvar | 1a (local) / 2 (Saúde) | `TodayViewModelTests` + `SwiftDataMealRepositoryTests`; fatia 2 com `HealthWriting` fake |
| Primeiro salvamento pede permissão | 2 | `MealSaveCoordinatorTests` |
| Saúde negado | 2 | `MealSaveCoordinatorTests` (sem novo pedido, toast) |
| Desfazer | 1a (local) / 2 (Saúde) | `TodayViewModelTests` com relógio injetado |
| Câmera negada | 1a | `CameraViewModelTests` |
| Dia vazio | 1a | `TodayViewModelTests` |

## Perguntas em aberto

1. **VoiceOver: anúncio ou foco?** O design pede anúncio e foco no número. Mover o foco faz o VoiceOver ler o rótulo do número, o que pode duplicar a leitura. Proposta: só o anúncio, sem mover o foco. Validar com o usuário de VoiceOver do teste de 5 pessoas.
2. **Fatores Pouco/Normal/Bastante (0,5 / 1,0 / 1,5)** e as porções típicas de cada alimento: quem calibra e com quais pratos? Sugestão: o mesmo conjunto de 50 pratos.
3. **Conjunto de referência de 50 pratos:** quem monta (fotos + pesos por alimento) e quando? Ele é o critério de saída da 1b e da margem de ±15%.
4. **Voz pt-BR ausente:** o plano é só legenda, sem fallback para outra voz. Confirmar com design.
5. **Desfazer com VoiceOver:** 5 s fixos ou "fim do anúncio + 5 s"? Afeta o relógio do `TodayViewModel` (fácil de mudar, só precisa da decisão).
6. **Leitura no Saúde (fatia 2):** confirmar em aparelho que apagar as amostras próprias funciona só com permissão de escrita.

## Fontes consultadas

- WWDC26 "What's new in the Foundation Models framework" (entrada de imagem com `Attachment`): https://developer.apple.com/videos/play/wwdc2026/241/
- `ImageReference` / `Attachment`, disponíveis a partir do iOS 27: https://developer.apple.com/documentation/foundationmodels/imagereference
- Vision, classificação de imagens: https://developer.apple.com/documentation/vision/classifyimagerequest (lista de rótulos conferida localmente com `VNClassifyImageRequest.supportedIdentifiers()`: 1.303 classes)
- Categorias de áudio e chave de silencioso: https://developer.apple.com/library/ios/documentation/Audio/Conceptual/AudioSessionProgrammingGuide/AudioSessionCategoriesandModes/AudioSessionCategoriesandModes.html e https://developer.apple.com/forums/thread/649638
- HealthKit, correlações e permissões: https://developer.apple.com/documentation/healthkit/hkcorrelationtype e https://developer.apple.com/documentation/healthkit/hkcorrelationquery
- TACO 4ª ed. (NEPA/Unicamp, 2011), página de créditos com a permissão de reprodução citando a fonte: https://www.cfn.org.br/index.php/biblioteca/tabela-brasileira-de-composicao-de-alimentos-4a-edicao/
