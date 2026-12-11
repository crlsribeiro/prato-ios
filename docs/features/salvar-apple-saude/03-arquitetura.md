# Salvar no Apple Saúde — Arquitetura

> Slug: `salvar-apple-saude` · Pilar 3 (Arquitetura & Planejamento Técnico) · Base: [01-prd.md](01-prd.md) (PR #24), [02-design.md](02-design.md) + [prototype/](prototype/) (PR #25) · Fatias 2a (foco), 2c e 2b
> Herda do [03-arquitetura do produto](../foto-prato-peso-falado/03-arquitetura.md): D6 (SwiftData versionado no app, portas no Core), D7 (snapshot), D12 (data da foto), D13 (gravar depois do "Desfazer"), D14 (flags de build), D15 (sem dependências externas).
> Projeto hoje (`develop`, 0cdc4f0): Swift 6 (strict concurrency `complete`), SwiftUI, iOS 18 mínimo, XcodeGen, pacotes `Core` (Foundation, testado em Linux `swift:6.1`) e `DesignSystem`, Swift Testing, CI `macos-15` / Xcode 16.4 com `CODE_SIGNING_ALLOWED=NO`.

## Resumo das decisões que estavam abertas

| # | Pergunta | Decisão |
|---|---|---|
| 1 | Migração do schema | **`SchemaV2`** com dois campos opcionais em `MealEntity`: `healthSyncRaw: String?` e `healthSyncChangedAt: Date?`. `MigrationStage.lightweight(V1 → V2)`. Linha vinda da V1 (`nil`) é lida como `skipped`. |
| 2 | Onde mora o HealthKit | **Porta `HealthStore` no Core** (tipos próprios, Foundation apenas, compila em Linux) e **adaptador `HealthKitStore` no target `Prato`** (único arquivo que faz `import HealthKit`, junto do `HealthKitSampleFactory`). |
| 3 | Correlação ou amostras soltas | **Correlação `HKCorrelationType(.food)`** com as 4 `HKQuantitySample` dentro. Metadados (`HKMetadataKeyFoodType`, `HKMetadataKeyExternalUUID`, `HKMetadataKeySyncIdentifier`/`SyncVersion`) **na correlação e em cada amostra**, para que apps que ignoram correlações também vejam nome e id. |
| 4 | Autorização parcial | Gravar **só os tipos liberados** (status de escrita é legível por tipo). Correlação com 1 a 4 amostras. Nenhum liberado = `denied`. "Ligado em parte" aparece só em Ajustes (2b). |
| 5 | Não duplicar sem permissão de leitura | **`HKMetadataKeySyncIdentifier` determinístico por objeto** (`prato.meal.<uuid>` na correlação, `prato.meal.<uuid>.energy` etc. nas amostras) + **`HKMetadataKeySyncVersion` crescente** (milissegundos do instante da gravação). Uma nova tentativa **substitui** a anterior dentro do próprio HealthKit, sem consultar nem apagar antes. Substitui o "apagar antes de regravar" do RN10 (mesmo efeito, sem depender de leitura). |
| 6 | Apagar sem permissão de leitura | `deleteObjects(of:predicate:)` com `HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeyExternalUUID, allowedValues: [id])`, primeiro na correlação e depois nos 4 tipos. Só escrita, premissa RN4. **Primeira coisa validada** (tarefa 2a-03, simulador + aparelho). Plano B pronto: pedir também leitura dos 4 tipos (chave `NSHealthShareUsageDescription` já entra no Info.plist). |
| 7 | Fila de pendentes | **Gravações pendentes** = estado `pending` na própria refeição (SwiftData). **Apagamentos pendentes** = lista de UUIDs em `UserDefaults` (fora do schema, como o PRD previu). Repetição a cada vez que o app fica ativo, em série, sem backoff; pendente com mais de 7 dias vira `skipped`. |
| 8 | Entitlement e Info.plist | `entitlements:` no `project.yml` gerando `App/Prato.entitlements` com `com.apple.developer.healthkit = true` (sem `healthkit.access`, sem background delivery) + `SystemCapabilities com.apple.HealthKit` para o signing automático. `NSHealthUpdateUsageDescription` **e** `NSHealthShareUsageDescription` (en no `project.yml`, pt-BR no `InfoPlist.xcstrings`). |
| 9 | Testar sem aparelho | CI: porta fake + regras puras + `HealthKitSampleFactory` (montar `HKCorrelation` não precisa de autorização nem de entitlement). Local: simulador assinado tem app Saúde e sheet de permissão reais. Aparelho: checklist curto (ver "Só valida em aparelho"). |

## Visão geral

O padrão existente se mantém: **MVVM com `@Observable` + portas no Core + adaptadores de framework no app**. A novidade é um orquestrador `@MainActor` (`HealthSyncCoordinator`) entre a tela Hoje e o Saúde, para que `TodayViewModel` continue cuidando só da lista e do toast.

```mermaid
flowchart TB
    subgraph App["Target Prato (iOS)"]
        Root[RootView\nscenePhase .active]
        Today[TodayViewModel\nlista, toast, apagar]
        Settings[SettingsSheet\nHealthStatusSection 2b\nDiagnosticsSection Dev/QA]
        Banner[HealthBackfillBanner 2c]
        Coord[HealthSyncCoordinator\n@MainActor]
        subgraph Services
            HK[HealthKitStore\nimport HealthKit]
            Factory[HealthKitSampleFactory\nHKCorrelation .food]
            Repo[SwiftDataMealRepository\nSchemaV2 + HealthSyncLedger]
            Prefs[HealthSyncPreferences\nUserDefaults: fila de apagar,\ncontadores, último acesso]
            Flags[FeatureFlags.healthKitSync]
        end
    end
    subgraph Core["Core (Foundation, Linux)"]
        Ports[HealthStore · HealthSyncLedger\nMealRepository]
        Domain[HealthAccess · HealthNutrient ·\nHealthSyncState · HealthMealEntry ·\nHealthStoreError · HealthCounters]
        Rules[HealthSyncPolicy · HealthToastPolicy ·\nHealthFoodName · HealthBackfillPolicy 2c]
    end
    subgraph DS["DesignSystem"]
        Toast[UndoToast + ToastLeading\nPratoColor.healthHeart]
    end
    Root -->|appBecameActive| Coord
    Today -->|confirmado / desfeito / janela fechou / apagado| Coord
    Settings --> Coord
    Banner --> Coord
    Coord --> Ports
    Coord --> Rules
    HK -. implementa .-> Ports
    Repo -. implementa .-> Ports
    HK --> Factory
    Coord --> Prefs
    Flags -->|off = coordinator nil| Today
    Today --> Toast
```

Pastas novas (nada existente muda de lugar):

```
App/Sources/Services/Health/      HealthKitStore.swift, HealthKitSampleFactory.swift,
                                  HealthSyncCoordinator.swift, HealthSyncPreferences.swift
App/Sources/Services/Persistence/ SchemaV2.swift (V1 fica intacta), MealEntity+Record.swift, SwiftDataMealRepository.swift
App/Sources/Features/Today/       SaveToastPhase.swift (fases do toast), TodayScreen/TodayViewModel (evoluídos)
App/Sources/Features/Settings/    HealthStatusSection.swift (2b), DiagnosticsSection.swift (2a)
App/Sources/Features/Health/      HealthBackfillBanner.swift (2c)
Packages/Core/Sources/Core/Health/ Domain + regras + portas desta fatia
```

## Decisões (ADR curto)

| # | Decisão | Alternativas | Por quê |
|---|---|---|---|
| H1 | **Porta `HealthStore` no Core com tipos próprios; `import HealthKit` só no app** | Protocolo no app; Core com `#if canImport(HealthKit)` | O Core roda em Linux no CI: não pode ver `HKQuantityType`. Tipos próprios (`HealthNutrient`, `HealthAccess`) deixam as regras testáveis em Linux. `#if canImport` espalharia condicionais e duas versões do mesmo código. Renomeia o `HealthWriting` do doc do produto, porque agora a porta também lê status e apaga. |
| H2 | **Correlação `.food` com metadados repetidos nas amostras** | 4 amostras soltas; correlação sem metadados nas amostras | A correlação é o "isto é uma refeição" do HealthKit e aparece como refeição no app Saúde (nome do alimento). Repetir `FoodType` e `ExternalUUID` nas amostras cobre apps que só leem `dietaryEnergyConsumed`. Custo: 5 objetos por refeição em vez de 4. |
| H3 | **Autorização parcial = gravar o subconjunto liberado** | Tratar parcial como negado; pedir de novo | O status de **escrita** por tipo é legível (`authorizationStatus(for:)`), ao contrário do de leitura. Gravar o que o usuário liberou respeita a escolha dele; tratar como negado jogaria fora dados permitidos. Pedir de novo não abre o sheet (o sistema só mostra uma vez) e violaria RN3. |
| H4 | **Idempotência por `SyncIdentifier` + `SyncVersion` crescente** (substitui "apagar antes de regravar" do RN10) | Apagar por `ExternalUUID` e regravar; consultar antes de gravar | A Apple documenta: salvar objeto com o mesmo `SyncIdentifier` e versão maior substitui o existente, inclusive dentro de correlação. Resolve o caso real de duplicata (gravou no Saúde, app morreu antes de marcar `synced`) **numa única chamada**, sem permissão de leitura e sem janela em que a refeição some do Saúde. Consultar exigiria leitura. Apagar-e-regravar fica como plano B se o teste em aparelho mostrar duplicata. Versão = `Int64(ms desde 1970)` no instante da tentativa: sempre maior que a anterior (empate de versão tem comportamento não documentado, então nunca reusamos versão). |
| H5 | **Apagar por `ExternalUUID`, correlação primeiro, depois os 4 tipos** | `delete(_:)` com objetos guardados; só a correlação | `delete(_:)` exigiria guardar os `HKObject` ou consultá-los (leitura). O predicado por metadado funciona com o id que já temos. Apagar também os 4 tipos garante que nenhuma amostra fique órfã caso apagar a correlação não leve as amostras junto (comportamento a confirmar em 2a-03). Tipos não autorizados são pulados. |
| H6 | **Estado de sincronização na refeição (`SchemaV2`)** e porta separada `HealthSyncLedger` | Campo em `MealRecord`; entidade `HealthSyncEntity` | `MealRecord` é o snapshot nutricional (D7) e é montado em várias telas; misturar estado de sincronização ali espalharia o Saúde pela fatia 1. Uma entidade à parte exigiria relacionamento e cascata para algo que é 1:1. Dois campos opcionais na mesma entidade = migração leve e apagar a refeição apaga o estado. |
| H7 | **Fila de apagamentos em `UserDefaults`** | Entidade SwiftData; tombstone na refeição | A refeição já saiu do Prato (RN14); guardar um "fantasma" no schema só para isso complicaria todas as consultas. A fila é uma lista curta de UUIDs. `UserDefaults` já está declarado no Privacy Manifest (`CA92.1`): nenhuma API nova. |
| H8 | **`HealthSyncCoordinator` `@MainActor` opcional** (nil com a flag desligada) | Lógica dentro do `TodayViewModel`; actor | Mantém o `TodayViewModel` (hoje ~200 linhas) focado em lista e toast. Opcional = RN1 garantido pelo tipo: sem coordenador, o comportamento é literalmente o da 1a. `@MainActor` porque fala com o `ModelContext` principal e com a UI; o trabalho pesado (HealthKit) é `async` fora da main. |
| H9 | **Contador do "Desfazer" só corre com o toast visível e o app ativo** (design) | Contar desde o "Confirmar" | Validado no design (RN7). Implementado sem mexer em `UndoCountdown`: o toast nasce em `.waitingForPermission` (anel cheio parado) e o `UndoCountdown` só é criado quando o sheet fecha. App indo para `.background` durante a contagem encerra a janela; a refeição fica `pending` e é gravada na volta. |
| H10 | **Lógica de fases e de "quando avisar" como regras puras no Core** | Ifs no ViewModel | "3 primeiras", "uma vez por sessão", "não avisar logo depois de negar", "abandonar após 7 dias" são exatamente as regras que quebram em silêncio. Puras = tabela de verdade testada em Linux. |
| H11 | **Sem background delivery, sem observer query, sem leitura** | Gravar em background | Fora do escopo do PRD. Com o iPhone bloqueado o banco do Saúde fica inacessível; tudo acontece com o app aberto, e o que falhar vira `pending`. |
| H12 | **`NSHealthShareUsageDescription` presente mesmo sem pedir leitura** | Só a chave de escrita | Custo zero; evita recusa no upload/revisão por chave ausente num app com o entitlement HealthKit e já deixa pronto o plano B de H5. O sheet não mostra leitura porque o pedido não inclui tipos de leitura. |

## Modelagem de dados

### Domínio novo (Core, `Packages/Core/Sources/Core/Health/`, `Sendable`, sem HealthKit)

| Tipo | Forma | Observação |
|---|---|---|
| `HealthNutrient` | `enum: String, CaseIterable { energy, protein, carbs, fat }` | Os 4 tipos de RN4. O adaptador mapeia para `.dietaryEnergyConsumed`, `.dietaryProtein`, `.dietaryCarbohydrates`, `.dietaryFatTotal`. |
| `HealthAccess` | `enum { unavailable, notDetermined, denied, authorized(Set<HealthNutrient>) }` | `authorized` nunca vazio; `isPartial` quando `count < 4`. |
| `HealthSyncState` | `enum: String { pending, synced, skipped }` | Persistido em `healthSyncRaw`. Valor desconhecido ou `nil` → `skipped` (leitura mais segura: nada é gravado sem decisão). |
| `HealthMealEntry` | `id: UUID`, `date: Date`, `foodName: String`, `values: [HealthNutrient: Double]` | O que vai para o Saúde. `init(meal: MealRecord, foodNames: [String])`: valores = snapshot (D7), `kcal` central (RN8, já é o central para "Estimativa pela foto"), `date = takenAt` (D12). |
| `HealthFoodName` | `static func make(from names: [String], limit: Int = 80) -> String` | "Arroz, feijão carioca, frango grelhado": junta com ", ", maiúscula só na primeira letra, corta em 80 com "…" sem quebrar no meio de um caractere composto. Os nomes chegam já localizados do app (String Catalog). |
| `HealthStoreError` | `enum: Error { notAuthorized, unavailable, failed }` | O adaptador traduz `HKError`: `errorAuthorizationDenied`/`errorAuthorizationNotDetermined` → `notAuthorized`; `errorHealthDataUnavailable`/`errorHealthDataRestricted` → `unavailable`; resto (inclui `errorDatabaseInaccessible`, aparelho bloqueado) → `failed`. |
| `HealthCounters` | `struct { granted, denied, written, writeFailed, deleted, backfilled: Int }` | RN19. Só valores; persistência no app. "Pendentes agora" é calculado na hora pelo ledger. |

Não entram casos novos em `AppError`: os avisos do Saúde são fases do toast com textos próprios, não erros de tela (o doc do produto previa `healthDenied`/`healthWriteFailed`; ficam de fora porque nenhuma tela os mostraria).

### Persistência (`SchemaV2`)

```swift
enum SchemaV2: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(2, 0, 0) }   // computado, como na V1 (Xcode 16)
    static var models: [any PersistentModel.Type] { [MealEntity.self, MealItemEntity.self] }

    @Model final class MealEntity {
        #Index<MealEntity>([\.takenAt])
        @Attribute(.unique) var id: UUID
        // ... todos os campos da V1, idênticos ...
        /// `HealthSyncState.rawValue`. nil = refeição de antes da fatia 2 (lida como skipped).
        var healthSyncRaw: String?
        /// Quando o estado mudou: entrou em pending (confirmar) ou virou synced/skipped.
        var healthSyncChangedAt: Date?
    }
    @Model final class MealItemEntity { /* idêntica à V1 */ }
}

typealias MealEntity = SchemaV2.MealEntity          // typealiases passam a apontar para a V2
typealias MealItemEntity = SchemaV2.MealItemEntity

enum PratoMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self, SchemaV2.self] }
    static var stages: [MigrationStage] { [.lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self)] }
}
```

- **Migração necessária: sim, leve.** Só atributos opcionais novos; nenhum dado copiado. `SchemaV1.swift` não muda (as classes aninhadas da V1 continuam existindo para o plano de migração). `PersistenceController` passa a usar `SchemaV2`.
- `healthSyncChangedAt` substitui o `healthSyncedAt` previsto no doc do produto: um único carimbo serve para "abandonar pendente após 7 dias" (conta desde que ficou pendente, não desde a foto: uma foto antiga da galeria confirmada hoje não pode ser abandonada amanhã) e para Diagnóstico.
- Sem índice novo: as consultas por estado varrem poucas linhas (pendentes são raras; a 2c olha 7 dias por `takenAt`, que já tem índice).
- Mapeamento: `MealRecord` **não** ganha campo. O ledger lê/escreve os dois campos direto na entidade.

### Fora do schema (`HealthSyncPreferences`, `UserDefaults`, chaves `health.*`)

| Chave | Tipo | Uso |
|---|---|---|
| `health.pendingDeletions` | `[String]` (UUIDs) | Fila de RN14 (falha temporária ao apagar). Sem duplicatas; removido quando apagar dá certo ou dá `notAuthorized`. |
| `health.confirmationsShown` | `Int` | RN9: quantas vezes o "No Apple Saúde" foi **visto** (lacuna 6 do design). Para de contar em 3. |
| `health.lastKnownAccess` | `String` (`denied`/`authorized`/`partial`/...) | 2c: detectar a passagem de negado para autorizado entre aberturas. |
| `health.counters.*` | `Int` | RN19. |

Estado de sessão (não persiste): "já avisei Saúde desligado nesta sessão", "já mostrei falha nesta sessão", ids em voo. Vive no `HealthSyncCoordinator`.

## Contratos

### APIs externas

**Nenhuma API de rede.** O contrato externo é o HealthKit, local:

| Chamada (no `HealthKitStore`) | Uso | Timeout / retry / erro |
|---|---|---|
| `HKHealthStore.isHealthDataAvailable()` | `unavailable` (RN6) | Síncrono. |
| `authorizationStatus(for:)` × 4 tipos | Monta `HealthAccess` (escrita é legível por tipo) | Síncrono. `notDetermined` em todos → `.notDetermined`; nenhum `sharingAuthorized` → `.denied`. |
| `requestAuthorization(toShare: 4 tipos, read: [])` (async) | Primeiro "Confirmar" (RN2) ou "Ligar Apple Saúde" em Ajustes (2b) | Sem timeout (o usuário está no sheet). Erro → relê o status; nunca lança para a UI. **Nunca** incluir `HKCorrelationType` no pedido (o HealthKit recusa: a autorização é dos tipos contidos). |
| `save(HKCorrelation)` (async) | Gravar a refeição (correlação + amostras, uma transação) | Sem timeout próprio (local, < 100 ms esperado); a UI deixa de esperar depois de 1 s (design). Falha → `pending`, nova tentativa na próxima ativação. Sem retry imediato. |
| `deleteObjects(of:predicate:)` (async) × correlação + tipos autorizados | Apagar (RN13) | `notAuthorized` → toast "Apagada no Prato…"; `failed` → fila; repetido na próxima ativação. |

Metadados gravados (correlação e cada amostra):

| Chave | Valor |
|---|---|
| `HKMetadataKeyExternalUUID` | `meal.id.uuidString` (igual nos 5 objetos; é o filtro de apagar) |
| `HKMetadataKeySyncIdentifier` | `prato.meal.<uuid>` (correlação) · `prato.meal.<uuid>.<nutrient>` (amostras) |
| `HKMetadataKeySyncVersion` | `Int64` ms do instante da tentativa (mesmo valor nos 5) |
| `HKMetadataKeyFoodType` | `HealthFoodName.make(...)` |

Unidades: `HKUnit.kilocalorie()` para energia, `HKUnit.gram()` para os macros. `start == end == takenAt`.

### Protocolos Swift entre camadas

Core (`Packages/Core/Sources/Core/Health/`):

```swift
public protocol HealthStore: Sendable {
    /// Status atual de escrita; nunca abre UI.
    func access() async -> HealthAccess
    /// Mostra o sheet do sistema se ainda não respondido e devolve o status depois dele. Nunca lança.
    func requestAccess() async -> HealthAccess
    /// Grava a refeição só com `nutrients` (subconjunto autorizado). Substitui uma gravação anterior do mesmo id.
    func save(_ entry: HealthMealEntry, nutrients: Set<HealthNutrient>, version: Int64) async throws(HealthStoreError)
    /// Apaga correlação e amostras com este id. Apagar o que não existe não é erro.
    func deleteMeal(id: UUID) async throws(HealthStoreError)
}

@MainActor
public protocol HealthSyncLedger: AnyObject {
    func healthSync(for mealID: UUID) throws -> HealthSyncState?     // nil = refeição não existe
    func setHealthSync(_ state: HealthSyncState, for mealID: UUID, at date: Date) throws
    /// Refeições no estado pedido, com o instante da mudança, mais antigas primeiro.
    func meals(withHealthSync state: HealthSyncState) throws -> [(meal: MealRecord, changedAt: Date)]
}

public enum HealthSyncPolicy {
    public enum AfterUndo: Equatable, Sendable { case write(Set<HealthNutrient>), skip, keepPending }
    /// Fim da janela do "Desfazer": authorized → write; denied/unavailable → skip; notDetermined → keepPending.
    public static func afterUndoWindow(access: HealthAccess) -> AfterUndo
    /// Pendentes a tentar agora e as que viram skipped (changedAt mais antigo que `maxAge`, padrão 7 dias).
    public static func retryPlan(pending: [(id: UUID, changedAt: Date)], now: Date, maxAge: TimeInterval) -> (retry: [UUID], abandon: [UUID])
}

public struct HealthToastPolicy: Sendable {
    public enum Detail: Equatable, Sendable { case none, healthOff }
    public enum Outcome: Equatable, Sendable { case silent, inHealth, writeFailed }
    public init(confirmationsShown: Int, healthOffShownThisSession: Bool,
                writeFailureShownThisSession: Bool, justDenied: Bool)
    /// Segunda linha do toast ao confirmar (RN18 + exceção "acabou de negar" do design).
    public func detailOnSave(access: HealthAccess) -> Detail
    /// O que o toast mostra depois de gravar (RN9: só as 3 primeiras; RN11: falha 1x por sessão).
    public func outcome(writeSucceeded: Bool) -> Outcome
}

// 2c
public enum HealthBackfillPolicy {
    /// true quando o último acesso conhecido era denied (ou notDetermined depois de negar) e agora há escrita.
    public static func shouldBackfill(lastKnown: HealthAccess?, current: HealthAccess) -> Bool
    /// Refeições skipped com takenAt nos últimos 7 dias.
    public static func candidates(skipped: [MealRecord], now: Date, calendar: Calendar) -> [MealRecord]
}
```

App (`App/Sources/Services/Health/`):

```swift
/// Único lugar com HKHealthStore. struct se o SDK do Xcode 16.4 marcar HKHealthStore como Sendable;
/// senão `final class: @unchecked Sendable` com comentário (HKHealthStore é thread-safe pela documentação).
struct HealthKitStore: HealthStore { ... }

/// Puro sobre HealthKit: monta objetos sem tocar no store. Testável no CI (não exige entitlement).
enum HealthKitSampleFactory {
    static func correlation(for entry: HealthMealEntry, nutrients: Set<HealthNutrient>, version: Int64) -> HKCorrelation
    static func deletionPredicate(mealID: UUID) -> NSPredicate
    static func quantityType(for nutrient: HealthNutrient) -> HKQuantityType
}

@MainActor @Observable
final class HealthSyncCoordinator {
    init(store: any HealthStore, ledger: any HealthSyncLedger, preferences: HealthSyncPreferences,
         foodNames: @escaping ([FoodID]) -> [String], now: @escaping () -> Date)

    /// Logo depois de salvar no repositório: marca pending e, se preciso, pede a permissão.
    func mealConfirmed(_ meal: MealRecord) async -> SaveStart          // .ready(detail) | .askedNow(granted: Bool)
    /// Usuário desfez dentro da janela (antes ou depois do sheet).
    func mealUndone(id: UUID)
    /// A janela de 5 s terminou com o app ativo.
    func undoWindowClosed(for meal: MealRecord) async -> HealthToastPolicy.Outcome
    /// Antes do diálogo de apagar: a mensagem "Ela também sai do Apple Saúde." aparece?
    func deletionMentionsHealth(mealID: UUID) -> Bool                    // synced ou pending
    /// Depois de apagar no repositório (o estado foi lido antes de apagar).
    func mealDeleted(id: UUID, previousState: HealthSyncState?) async -> DeleteOutcome   // .done | .keptInHealth
    /// scenePhase == .active: pendentes, fila de apagar, (2c) completar a semana.
    func appBecameActive() async -> BackfillResult?
}
```

`HealthSyncLedger` é implementado pelo `SwiftDataMealRepository` (mesmo `ModelContext`, mesma regra de erro: tudo vira `AppError.storageFailed`).

## Concorrência e estado

| Peça | Isolamento | Roda onde | Notas |
|---|---|---|---|
| Regras (`HealthSyncPolicy`, `HealthToastPolicy`, `HealthFoodName`, `HealthBackfillPolicy`) | Puras, `Sendable` | Main (microssegundos) | Testadas em Linux. |
| `HealthKitStore` | `Sendable` (struct ou classe `@unchecked`) | Executor global (chamadas `async` do HealthKit) | Nenhum estado mutável. Os `HKObject` nascem e morrem dentro do adaptador; só `HealthMealEntry`/`HealthAccess` cruzam fronteiras. |
| `HealthSyncCoordinator` | `@MainActor @Observable` | Main, com `await` no store | Mantém `inFlight: Set<UUID>` (refeições na janela do "Desfazer" ou sendo gravadas) e um `isActivating` para serializar `appBecameActive`. |
| `SwiftDataMealRepository` (+ ledger) | `@MainActor` | Main | Como hoje. |
| `TodayViewModel` | `@MainActor @Observable` | Main | Ganha `toastPhase: SaveToastPhase?` e recebe o coordenador opcional. |

Corridas que o desenho precisa fechar (cada uma vira teste no 2a-06/2a-09/2a-10):

1. **O sheet do Saúde muda o `scenePhase`** (`.inactive` → `.active` ao fechar). `appBecameActive` **não** tenta gravar ids em `inFlight` (a refeição que acabou de ser confirmada não pode ser gravada antes do fim do "Desfazer"). Só `.active` vindo de `.background` dispara a rotina completa; `.inactive` → `.active` é ignorado.
2. **Apagar durante a gravação.** `undoWindowClosed` grava; se o usuário apagar no meio, o `save` pode terminar depois. Ao voltar do `await`, o coordenador consulta o ledger: refeição sumiu → chama `deleteMeal(id:)` na hora. Nenhum órfão.
3. **Desfazer antes do sheet** (600 ms do design). `mealUndone` cancela a `Task` do pedido; o pedido fica para o próximo "Confirmar" (estado continua `notDetermined`).
4. **App vai para o fundo durante a contagem.** A janela encerra; nada é gravado em background; a refeição fica `pending` e entra no `appBecameActive` seguinte. Aparelho bloqueado → `errorDatabaseInaccessible` → `failed` → `pending` (mesma rota).
5. **App fechado com o sheet aberto.** Refeição `pending` e acesso `notDetermined`: `retryPlan` devolve a refeição, mas `afterUndoWindow(.notDetermined)` = `keepPending` (RN2: não pede na abertura). No próximo "Confirmar", o pedido acontece e a pendente é resolvida junto.
6. **Ordem confirmar → pending.** `repository.save` e `ledger.setHealthSync(.pending)` rodam no mesmo turno da main, um depois do outro. Se o app morrer entre os dois (microssegundos), a refeição fica `nil` = `skipped` e não vai ao Saúde. Aceito como débito (ver abaixo).

Fluxo do primeiro "Confirmar" com permissão não determinada:

```mermaid
sequenceDiagram
    participant P as Plate
    participant T as TodayViewModel
    participant C as HealthSyncCoordinator
    participant S as HealthStore
    P->>T: mealSaved(meal)
    T->>C: mealConfirmed(meal)
    C->>C: ledger = pending, inFlight += id
    T->>T: toast .waitingForPermission (anel parado)
    C->>S: requestAccess() [após 600 ms]
    S-->>C: authorized(4)
    C-->>T: .askedNow(granted: true)
    T->>T: toast .counting(UndoCountdown(now))
    Note over T: 5 s (10 s com VoiceOver)
    T->>C: undoWindowClosed(meal)
    C->>S: save(entry, nutrients, version)
    S-->>C: ok
    C->>C: ledger = synced, counters.written += 1
    C-->>T: .inHealth (se < 3 vistas)
    T->>T: toast .inHealth 1,5 s + haptic
```

## Dependências

| Item | Onde | Detalhe |
|---|---|---|
| SDKs externos | — | **Nenhum.** Só `HealthKit` (link automático pelo `import`). |
| Entitlement `com.apple.developer.healthkit = true` | `project.yml` → `targets.Prato.entitlements` (path `App/Prato.entitlements`, gerado pelo XcodeGen e posto no `.gitignore`, como o `Info.plist`) | Sem `com.apple.developer.healthkit.access` (não é registro clínico) e sem `healthkit.background-delivery`. |
| Capability HealthKit | `project.yml` → `targets.Prato.attributes.SystemCapabilities: com.apple.HealthKit: enabled: 1` | Com signing automático o Xcode registra a capability no App ID `.dev` para desenvolvimento. **Ação manual do usuário:** habilitar HealthKit nos 3 App IDs (`.dev`, `.qa`, produção) no portal e regenerar os perfis de distribuição. O CI não assina (`CODE_SIGNING_ALLOWED=NO`), então não é afetado. |
| `NSHealthUpdateUsageDescription` | `project.yml` (en) + `App/Resources/InfoPlist.xcstrings` (pt-BR, texto do design) | "Para gravar no Apple Saúde as calorias, proteína, carboidratos e gordura das refeições que você confirmar, com o horário da foto." |
| `NSHealthShareUsageDescription` | Idem (H12) | "Para conferir e apagar as refeições que o Prato gravou." Não aparece no sheet enquanto não pedirmos leitura. |
| `PrivacyInfo.xcprivacy` | Sem mudança | HealthKit não é "required reason API"; os dados não saem do aparelho (`NSPrivacyCollectedDataTypes` continua vazio); novas chaves de `UserDefaults` já estão cobertas por `CA92.1`. O teste existente continua valendo. |
| App Privacy (App Store Connect) | Sem mudança | "Dados não coletados": gravar no HealthKit local não é coleta pelo desenvolvedor. |
| Política de privacidade (URL) | App Store Connect | **Ação do usuário**, obrigatória para app com HealthKit (5.1.1, 2.5.1, 5.1.3). Bloqueia TestFlight com a flag ligada, não bloqueia o desenvolvimento. |
| Background modes | — | Nenhum. |

## Feature flags

| Flag | Default Dev / QA / Prod | Lida em | Controla |
|---|---|---|---|
| `healthKitSync` (`FF_HEALTHKIT_SYNC`, já existe) | on / **off** / off | `AppComposition.init` (cria ou não o `HealthSyncCoordinator`); `RootView` (passa o coordenador ao Settings) | Tudo da fatia 2: pedido, gravação, apagar no Saúde, toasts de Saúde, mensagem do diálogo de apagar, seção de Ajustes, aviso 2c, Diagnóstico. Coordenador `nil` = comportamento exato da 1a (RN1). |

- Liga em **QA** quando 2a-01..2a-10 estiverem em `develop` **e** o checklist em aparelho passar. Por isso não é preciso dividir em 2a-1/2a-2: a flag só sai do Dev com "apagar sincronizado" e "pendentes na abertura" prontos (exigência do PRD).
- Desligar a flag não apaga nada do Saúde (RN15) e não mexe nos estados gravados.
- O Diagnóstico depende também de `AppEnvironment` (`dev`/`qa`), não de flag: em Prod nunca aparece.
- A flag é removida quando a fatia estiver estável em produção (D14).

## Quebra técnica por fatia

Convenção (igual à fatia 1): cada linha é um PR (< ~300 linhas de código; strings e dados não contam), branch `feat/...` a partir de `develop`, commit `test(...)` falhando **antes** do `feat(...)`. Ordem = ordem de execução.

### Fatia 2a — Refeição no Saúde, ida e volta

| # | Fatia | Tarefa técnica | Arquivos/módulos | Est. | Testes necessários |
|---|---|---|---|---|---|
| 2a-01 | 2a | Domínio e porta do Saúde no Core: `HealthNutrient`, `HealthAccess` (+`isPartial`), `HealthSyncState` (raw tolerante), `HealthMealEntry.init(meal:foodNames:)`, `HealthFoodName`, `HealthStoreError`, `HealthCounters`, protocolos `HealthStore` e `HealthSyncLedger` | Core: `Health/*` | P | `HealthFoodNameTests` (junção, maiúscula só na 1ª, corte em 80 com "…", lista vazia, acentos/grafemas); `HealthMealEntryTests` (valores = snapshot, `date = takenAt`, kcal central para `.photo`); `HealthSyncStateTests` (raw desconhecido/nil → `skipped`). Linux. |
| 2a-02 | 2a | Configuração HealthKit: entitlement + capability no `project.yml`, `NSHealthUpdateUsageDescription` e `NSHealthShareUsageDescription` (en + pt-BR), `App/Prato.entitlements` no `.gitignore` | `project.yml`, `App/Resources/InfoPlist.xcstrings`, `.gitignore`, `AppTests/InfoPlistTests.swift` | P | `InfoPlistTests`: as duas chaves existem; tradução pt-BR igual ao texto do design. (Sem teste de entitlement no CI: não há assinatura.) |
| 2a-03 | 2a | Adaptador `HealthKitStore` + `HealthKitSampleFactory` **e spike de validação** (simulador assinado e aparelho Dev): RN4 (apagar só com escrita), correlação no app Saúde, parcial, substituição por `SyncIdentifier` | App: `Services/Health/HealthKitStore.swift`, `HealthKitSampleFactory.swift`; `docs/features/salvar-apple-saude/04-dev.md` (resultado do spike) | M | `HealthKitSampleFactoryTests` (CI): correlação `.food` com N amostras para N tipos liberados; unidades kcal/g; `start == end == takenAt`; 4 metadados em todos os objetos; `SyncIdentifier` distinto por objeto; predicado de apagar usa `ExternalUUID`; mapeamento `HKError` → `HealthStoreError`. Suite `HealthKitIntegrationTests` só local (`.enabled(if:)` com variável `PRATO_HEALTHKIT_IT`), fora do CI. **Checklist A1–A5 em aparelho.** Se A1 falhar, plano B (pedir leitura) entra neste PR. |
| 2a-04 | 2a | Regras de decisão: `HealthSyncPolicy` (pós-janela, `retryPlan` com 7 dias) e `HealthToastPolicy` (3 primeiras vistas, "desligado" 1x por sessão com exceção de "acabou de negar", falha 1x por sessão, indisponível silencioso) | Core: `Health/HealthSyncPolicy.swift`, `Health/HealthToastPolicy.swift` | P | Testes parametrizados com tabela de verdade (acesso × flags de sessão × contagem); limite de 7 dias exato (6d23h retry, 7d abandona). Linux. |
| 2a-05 | 2a | `SchemaV2` + plano de migração + `HealthSyncLedger` no `SwiftDataMealRepository` | App: `Services/Persistence/SchemaV2.swift`, `PersistenceController.swift`, `SwiftDataMealRepository.swift` | M | `SchemaMigrationTests`: store em disco (pasta temporária) criado com a V1, uma refeição com 2 itens, reaberto com V2 + plano → refeição e itens intactos, `healthSyncRaw == nil` lido como `skipped`. `SwiftDataMealRepositoryTests`: `setHealthSync` / `healthSync(for:)` ida e volta; `meals(withHealthSync:)` ordenado; apagar a refeição apaga o estado; id inexistente → `nil`. Testes existentes de persistência seguem verdes. |
| 2a-06 | 2a | `HealthSyncCoordinator` (núcleo) + `HealthSyncPreferences`: confirmar → pending (+ pedido se `notDetermined`), desfazer, fim da janela → gravar/skip/manter, contadores | App: `Services/Health/HealthSyncCoordinator.swift`, `HealthSyncPreferences.swift`; `AppTests/Support/HealthFakes.swift` (`FakeHealthStore` com respostas programáveis e registro de chamadas) | M | BDD com `FakeHealthStore` + ledger em memória + `UserDefaults(suiteName:)`: "Primeiro salvamento pede a permissão" (pede 1x, só se `notDetermined`), "Gravação depois do Desfazer" (entry com 640/38/72/21, data 12:47, nome), "Desfazer não grava nada", "Permissão negada não bloqueia" (sem novo pedido, `skipped`), "Saúde indisponível" (sem pedido), "Falha ao gravar com permissão" (`pending`), parcial grava só o subconjunto, apagar durante a gravação → `deleteMeal`. |
| 2a-07 | 2a | DesignSystem: `ToastLeading` (`.waiting`, `.countdown(UndoCountdown)`, `.symbol(name:color:effect:)`), ação trailing opcional ("Desfazer"/"Ajustes"/nenhuma), layout em coluna em tamanhos de acessibilidade, token `PratoColor.healthHeart` (0xFF375F) | DesignSystem: `Components/UndoToast.swift`, `Components/ToastLeading.swift`, `PratoColor.swift`/`PratoPalette.swift` | P | `PaletteAccessibilityTests`: `healthHeart` ≥ 3:1 sobre `background` e `surfaceRaised`. Teste da lógica de `ToastLeading` (rótulo/oculto para acessibilidade). `#Preview` das 5 fases + Dynamic Type de acessibilidade + Reduce Motion. API antiga do `UndoToast` mantida por um init de conveniência (nenhuma tela quebra). |
| 2a-08 | 2a | Today, salvar: `SaveToastPhase` no `TodayViewModel` (esperando → contando → gravando → no Saúde / falhou / some), contador só com app ativo (encerra em `.background`), janela de 10 s com VoiceOver, "Ajustes" abre `openSettingsURLString`, haptic `.impact(.light)`, strings novas | App: `Features/Today/TodayViewModel.swift`, `SaveToastPhase.swift`, `TodayScreen.swift`; `Localizable.xcstrings` (`today.savedLocalOnly`, `today.health.*`, `today.healthOff`, `today.settingsLink`, `today.healthWriteFailed`, `today.a11y.*`) | M | `TodayViewModelTests` com relógio injetado e coordenador sobre fakes: o contador não existe enquanto o pedido está aberto e começa com 5 s cheios ao fechar; "Gravações seguintes são silenciosas" (4ª sem `.inHealth`); "Segundo salvamento negado na mesma sessão"; ida a `.background` durante a contagem encerra a janela sem gravar; desfazer antes do sheet cancela o pedido; flag desligada (coordenador `nil`) = fases da 1a. `TodayStringsTests` cobre as chaves novas (en + pt-BR). |
| 2a-09 | 2a | Today, apagar: mensagem condicional no `confirmationDialog`, apagar no Saúde depois de apagar no Prato, toast "Apagada no Prato…" (`heart.slash`, 4 s), fila de apagamentos em `HealthSyncPreferences` | App: `Features/Today/*`, `Services/Health/HealthSyncCoordinator.swift`, `HealthSyncPreferences.swift`; strings `today.delete.healthMessage`, `today.deleted.healthKept.*` | P | BDD: "Apagar uma refeição sincronizada" (mensagem + `deleteMeal(id)`), "Apagar uma refeição que não foi para o Saúde" (sem mensagem, sem chamada), "Apagar depois de desligar o Saúde" (`notAuthorized` → toast, nada na fila), falha temporária → id na fila, apagar `pending` na janela não chama o Saúde. |
| 2a-10 | 2a | Repetição na abertura + Diagnóstico: `appBecameActive` (só vindo de `.background` ou na partida; ignora `inFlight`; pendentes ≤ 7 dias; abandona as antigas; drena a fila de apagar), ligação ao `scenePhase` no `RootView`, `DiagnosticsSection` em Ajustes (Dev/QA) | App: `Services/Health/HealthSyncCoordinator.swift`, `RootView.swift`, `AppComposition.swift`, `Features/Settings/DiagnosticsSection.swift`, `SettingsSheet.swift`; strings `settings.diagnostics.*` | M | BDD: "App fechado durante o Desfazer" (gravada 1x na abertura, sem toast), "Nova tentativa não duplica" (a 2ª tentativa usa versão maior e o mesmo `SyncIdentifier`; o fake modela a substituição e termina com 1 refeição), pendente de 8 dias → `skipped`, pendente com `notDetermined` não pede permissão, `.inactive → .active` não dispara nada, fila de apagar drena e esvazia, "Flag desligada" (nada é chamado). Diagnóstico: aparece em `.dev`/`.qa`, some em `.prod`; contadores refletem as ações. |

Total 2a: 5 P + 5 M ≈ tamanho M do PRD, em 10 PRs. 2a-02 e 2a-07 não dependem das outras e podem ir em paralelo; 2a-03 vem cedo de propósito (aprendizado 5 do Pilar 5 da fatia 1: validar no aparelho por tarefa, não no fim).

### Fatia 2c — Religou? Completei a semana

| # | Fatia | Tarefa técnica | Arquivos/módulos | Est. | Testes necessários |
|---|---|---|---|---|---|
| 2c-01 | 2c | `HealthBackfillPolicy` (transição negado → autorizado; candidatas `skipped` com `takenAt` nos últimos 7 dias, fuso local) | Core: `Health/HealthBackfillPolicy.swift` | P | Tabela de transições (`nil`/`notDetermined`/`denied`/`partial`/`authorized` × atual); 5 refeições em 7 dias + 2 antes → 5 candidatas; borda de 7 dias à meia-noite (São Paulo). Linux. |
| 2c-02 | 2c | Backfill no `appBecameActive` (grava em série, conta só sucessos, atualiza `lastKnownAccess`, contador `backfilled`) + `HealthBackfillBanner` (miniaturas em leque, número com `numericText`, Reduce Motion, VoiceOver sem sumir) sobre Câmera/Hoje/Ajustes + strings plurais | App: `Services/Health/HealthSyncCoordinator.swift`, `Features/Health/HealthBackfillBanner.swift`, `RootView.swift`; `health.backfill.*` | M | BDD: "Religar o Saúde completa a semana" (5 gravadas com o horário de cada foto, aviso 1x, 2 antigas intocadas), "Religar sem nada para completar" (nenhum aviso), erro parcial conta só as que chegaram e deixa as outras `pending`, mesmo religamento não avisa 2x. `#Preview` 1 e 5 refeições. |

### Fatia 2b — Status do Saúde em Ajustes

| # | Fatia | Tarefa técnica | Arquivos/módulos | Est. | Testes necessários |
|---|---|---|---|---|---|
| 2b-01 | 2b | `HealthStatusSection` com os 5 estados do design (Ligado, com a variação "com pendentes"; Ligado em parte, Desligado, Não determinado com "Ligar Apple Saúde", Não disponível) + "Abrir Ajustes do iPhone" + skeleton ≤ 300 ms; status relido ao abrir o sheet | App: `Features/Settings/HealthStatusSection.swift`, `SettingsSheet.swift`, `HealthSyncCoordinator.swift` (expõe `access` e `pendingCount`); strings `settings.health*` | P | Unit da função `HealthAccess` + pendentes → estado da seção (tabela); "Status em Ajustes" (negado → "Desligado" + botão); "Ligar Apple Saúde" chama `requestAccess` uma vez; flag desligada → seção não existe. `#Preview` dos 5 estados. |

## Riscos e mitigação

| Tipo | Risco | Prob./Impacto | Mitigação |
|---|---|---|---|
| **App Review** | HealthKit exige política de privacidade publicada, uso claro na UI e nada de dado de saúde em iCloud/anúncios/terceiros (2.5.1, 5.1.1, 5.1.3). | Média / Alto | Store local sem CloudKit (já); status em Ajustes (2b) e texto do sheet explicam o uso; nenhum envio para fora; **ação do usuário:** URL da política antes do TestFlight com a flag ligada. Nas notas para o revisor: "Confirme uma refeição; o Prato grava energia e macros no app Saúde." |
| **App Review** | Pedir permissão fora de contexto ou repetir o pedido (5.1.1(iv)). | Baixa / Alto | Pedido só no toque em "Confirmar" (ou "Ligar Apple Saúde", iniciado pelo usuário); nunca na abertura; teste garante 1 pedido no máximo. |
| **App Review / Upload** | Chave de uso ausente num app com entitlement HealthKit. | Baixa / Médio | As duas chaves (H12) + `InfoPlistTests`. |
| Técnico | **Apagar exigir permissão de leitura** (RN4) ou apagar a correlação não levar as amostras. | Média / Alto | Validação na 2a-03, antes de construir o resto; apagar por tipo também (H5); plano B pronto (pedir leitura, texto já existe). Se cair no plano B, o sheet passa a mostrar leitura: avisar design/PRD no 04-dev. |
| Técnico | **Substituição por `SyncIdentifier` dentro de correlação** não se comportar como documentado (duplicata ao repetir). | Baixa / Alto (refeição em dobro no Saúde) | Item A4 do checklist; fallback = apagar por `ExternalUUID` e regravar (H4). |
| Técnico / concorrência | `scenePhase` oscila com o sheet do Saúde e dispara a rotina de abertura no meio do "Desfazer". | Alta / Alto (gravaria antes do fim da janela) | Só `.background → .active` dispara; ids em `inFlight` são ignorados; teste dedicado na 2a-10; item A5 no aparelho. |
| Técnico | Aparelho bloqueado / banco do Saúde inacessível no fim da janela. | Média / Baixo | Vira `failed` → `pending` → próxima ativação. Meta ≥ 99% em 24 h coberta porque o usuário abre o app várias vezes ao dia. |
| Técnico | Migração V1 → V2 falhar no aparelho de quem já usa a 1a. | Baixa / Alto | Só opcionais (leve); teste de migração com store em disco; o `PersistenceController` já cai para memória com aviso se o store não abrir (comportamento existente). Testar a atualização em aparelho com dados reais (B1). |
| Swift 6 / CI | `HKHealthStore`/`HKObject` sem `Sendable` no SDK do Xcode 16.4. | Média / Baixo | `HKObject` nunca cruza isolamento (fica no adaptador); fallback `@unchecked Sendable` em um único tipo, documentado. |
| Privacidade / LGPD | Dados alimentares indo para o Saúde podem ser lidos por outros apps que o usuário autorizar. | Baixa / Médio | Decisão do usuário no sheet do sistema; Prato grava só os 4 tipos; RN15 (não apaga ao desligar) respeita que os dados no Saúde são do usuário. Sem coleta: App Privacy continua "Dados não coletados". |
| Produto / dados | "Estimativa pela foto" (fatia 3) gravada no Saúde como número exato. | Média / Médio | Grava o valor central (RN8); risco registrado para a fatia 3 decidir se marca de outro jeito (não há metadado padrão de incerteza). |
| Performance | Gravar demorar e o coração aparecer tarde. | Baixa / Baixo | Gravação local esperada < 100 ms; a UI espera no máximo 1 s e depois segue em silêncio (design). Nada na main além de montar a `HealthMealEntry`. |

## Débitos técnicos

**Existentes que atrapalham:**
- Sem target de UI test no CI: os 17 cenários são cobertos no nível de coordenador/ViewModel com fakes; o ponta a ponta com o sheet do sistema é manual.
- O CI não assina (`CODE_SIGNING_ALLOWED=NO`): nenhum teste automatizado toca o HealthKit de verdade. Compensado pelo `HealthKitSampleFactory` puro e pela suite local opcional.
- `docs/adr/` ainda não existe (citado no `Base.xcconfig`); H1–H12 ficam aqui.
- `MealRepository.save` e o estado `pending` são duas escritas seguidas (ver abaixo).

**Novos, aceitos conscientemente:**
- **Janela de microssegundos entre salvar a refeição e marcar `pending`.** Se o app morrer ali, a refeição não vai ao Saúde. Pagar com um `save(_:healthSync:)` atômico se o Diagnóstico mostrar casos.
- Refeições da 1a (`healthSyncRaw == nil`) nunca são gravadas, nem no primeiro "Permitir". Pagar só se o TestFlight pedir.
- Fila de apagamentos e contadores em `UserDefaults` (não migram com o store; reinstalar zera).
- `HealthKitStore` possivelmente `@unchecked Sendable` (depende do SDK).
- Repetição só quando o app fica ativo (sem background delivery). Pagar se a meta de 99% em 24 h não for atingida.

## Estratégia de testes

| Nível | Ferramenta / onde | Cobre |
|---|---|---|
| Unit (regras) | Swift Testing no Core, **Linux + macOS** | RN8 (entrada e nome), RN9/RN11/RN18 (toast), RN10 (versão e id), RN11 (7 dias), RN16 (2c), estados tolerantes. |
| Unit (adaptador) | `AppTests` no simulador do CI | Montagem da correlação, metadados, unidades, predicado, mapeamento de erros. |
| BDD (aceite) | `AppTests` com `FakeHealthStore`, ledger SwiftData em memória, `UserDefaults(suiteName:)`, relógio injetado; nomes = cenários, tag `acceptance` | Os 17 cenários (tabela abaixo). |
| Integração | `AppTests`: migração V1 → V2 em disco; repositório + ledger | Migração e persistência do estado. |
| Integração HealthKit real | Suite local `HealthKitIntegrationTests` (simulador assinado, `PRATO_HEALTHKIT_IT=1`, permissão dada antes no simulador) | Gravar, regravar sem duplicar, apagar. Fora do CI. |
| Visual | `#Preview` + revisão no PR | Fases do toast, apagar, aviso 2c, Ajustes, Dynamic Type, Reduce Motion. |
| Manual em aparelho | Checklist no PR da 2a-03 e no fechamento da 2a | Itens A e B abaixo. |

**Dá para validar no simulador (local, com o app assinado):** sheet de permissão real, gravação e apagamento no app Saúde do simulador, autorização parcial, substituição por `SyncIdentifier`, aparência da refeição no app Saúde.

**Só valida em aparelho (checklist):**
- A1. Apagar uma refeição gravada **só com permissão de escrita** (RN4) e se apagar a correlação leva as amostras.
- A2. Como a refeição aparece em Saúde > Nutrição (nome visível? horário da foto?) e em 1 app de dieta popular (pergunta 2 do PRD; corte de 80 caracteres, pergunta 7 do design).
- A3. Autorização parcial: correlação com 2 tipos aparece certa.
- A4. Regravar a mesma refeição (matar o app entre gravar e marcar `synced`) deixa exatamente 1 refeição.
- A5. `scenePhase` durante o sheet do Saúde; o "Desfazer" começa com 5 s cheios depois do sheet; VoiceOver com 10 s.
- A6. `openSettingsURLString` mostra "Saúde" na página do Prato? (pergunta 3 do design).
- A7. Aparelho bloqueado no fim da janela → pendente → gravada ao desbloquear e abrir.
- B1. Atualizar por cima de uma instalação da 1a com refeições (migração real) e conferir a lista.

Mapa cenário → teste:

| Cenário do PRD | Fatia | Teste |
|---|---|---|
| Primeiro salvamento pede a permissão | 2a | `HealthSyncCoordinatorTests` + `TodayViewModelTests` (contador só depois do sheet) + A5 |
| Gravação depois do Desfazer | 2a | `HealthSyncCoordinatorTests` + `HealthMealEntryTests` + `HealthKitSampleFactoryTests` + A2 |
| Gravações seguintes são silenciosas | 2a | `HealthToastPolicyTests` + `TodayViewModelTests` |
| Desfazer não grava nada | 2a | `HealthSyncCoordinatorTests` (nenhuma chamada a `save`) |
| Permissão negada não bloqueia | 2a | `HealthSyncCoordinatorTests` + `HealthToastPolicyTests` |
| Segundo salvamento negado na mesma sessão | 2a | `HealthToastPolicyTests` + `TodayViewModelTests` |
| Saúde indisponível | 2a | `HealthSyncCoordinatorTests` |
| Falha ao gravar com permissão | 2a | `HealthSyncCoordinatorTests` + `TodayViewModelTests` |
| App fechado durante o Desfazer | 2a | `HealthSyncCoordinatorTests` (`appBecameActive`) + A7 |
| Nova tentativa não duplica | 2a | `HealthSyncCoordinatorTests` (versão crescente, mesmo id) + `HealthKitSampleFactoryTests` + A4 |
| Apagar uma refeição sincronizada | 2a | `TodayViewModelTests` (mensagem) + `HealthSyncCoordinatorTests` + A1 |
| Apagar uma refeição que não foi para o Saúde | 2a | `TodayViewModelTests` |
| Apagar depois de desligar o Saúde | 2a | `HealthSyncCoordinatorTests` (`notAuthorized`) + `TodayViewModelTests` |
| Religar o Saúde completa a semana | 2c | `HealthBackfillPolicyTests` + `HealthSyncCoordinatorTests` |
| Religar sem nada para completar | 2c | `HealthBackfillPolicyTests` + `HealthSyncCoordinatorTests` |
| Status em Ajustes | 2b | `HealthStatusSectionTests` (estado por acesso) |
| Flag desligada | 2a | `TodayViewModelTests` + `AppCompositionTests` (coordenador `nil`) |

## Perguntas em aberto

1. **RN4 em aparelho (A1):** se apagar exigir leitura, o pedido passa a incluir leitura dos 4 tipos. A arquitetura já comporta; o PRD/design só precisam aceitar o sheet maior. Resposta sai na 2a-03.
2. **Refeições da 1a (`nil`)** devem ir ao Saúde no primeiro "Permitir"? Default: não (só o que for confirmado com a fatia 2 ligada; a 2c só olha `skipped` explícitos). Mudar custa uma linha na regra.
3. **Janela de 10 s com VoiceOver** (premissa do design): implementada como parâmetro; confirmar no teste com usuário de VoiceOver.
4. **Versão de sincronização por tempo de relógio:** se o usuário voltar o relógio do iPhone, a versão nova pode ser menor e a substituição não acontecer. Raro; se A4 mostrar problema, trocar por contador persistido por refeição.

## Fontes consultadas

- `HKMetadataKeySyncIdentifier` e `HKMetadataKeySyncVersion` (substituição por versão maior, inclusive dentro de correlação; a chave de versão é obrigatória com o identificador): https://developer.apple.com/documentation/healthkit/hkmetadatakeysyncidentifier e https://developer.apple.com/documentation/healthkit/hkmetadatakeysyncversion
- `HKMetadataKeyExternalUUID`: https://developer.apple.com/documentation/healthkit/hkmetadatakeyexternaluuid
- Chaves de metadados do HealthKit: https://developer.apple.com/documentation/healthkit/metadata-keys
- Correlações e autorização dos tipos contidos: https://developer.apple.com/documentation/healthkit/hkcorrelationtype
