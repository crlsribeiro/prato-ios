# Home, Conta e Sobre — Arquitetura

> Slug: `home-conta-sobre` · Pilar 3 (Arquitetura & Planejamento Técnico) · Base: [01-prd.md](01-prd.md) (versão 2) e [02-design.md](02-design.md), com as mudanças propostas do design aceitas em Dev
>
> **Fatias 1 a 4 prontas para programar.** Das fatias 5 a 11, só o que evita refazer.
>
> Projeto hoje (`develop`, 255ff31): Swift 6 com concorrência `complete`, SwiftUI, iOS 18, MVVM com `@Observable`, `Core` e `DesignSystem` testados também em Linux (`swift:6.1`), SwiftData V2, CI em Xcode 16.4, SwiftLint `--strict`. Nada disso muda.

## Resumo

- **A conta usa só números inteiros.** Com `Double`, uma mulher de 18 anos, 160 cm e 64,0 kg, sedentária, com IMC exatamente 25, seria lida como 24,999… e receberia 1.400 em vez de 1.350 kcal.
- **As respostas ficam em um arquivo próprio**, fora do backup e do iCloud. **O SwiftData não muda nas fatias 1 a 4**: sem migração, nenhuma refeição corre risco.
- **A home reaproveita o `TodayViewModel`.** Salvar, desfazer, apagar e Apple Saúde continuam no mesmo código.
- **11 PRs, 8 deles em sequência.** Os outros 3 correm em paralelo, em arquivos diferentes.
- **Já começou:** o PR 1 está em `develop` ([#83](https://github.com/crlsribeiro/prato-ios/pull/83)) e o PR 2 está em revisão ([#84](https://github.com/crlsribeiro/prato-ios/pull/84)). O registro fica em `04-dev.md`.
- **Nada impede continuar.** Há três mudanças nas regras, em [Mudanças propostas](#mudanças-propostas); uma delas é de segurança.

## Visão geral

```mermaid
flowchart TB
    subgraph App["Target Prato (iOS)"]
        Comp[AppComposition<br/>lê as flags uma vez]
        Router[AppRouter<br/>login, goal, today, camera, plate]
        Quest[Features/Goal<br/>QuestionnaireModel e telas]
        Home[Features/Home<br/>HomeScreen, HomeContent]
        Today[TodayViewModel<br/>como hoje, mais a virada do dia]
        Set[Ajustes<br/>Minha estimativa, apagar conta]
        Book[GoalBook<br/>MainActor, Observable<br/>nil com dailyGoal desligada]
        File[GoalFileStore<br/>goal.json fora do backup]
        DB[(SwiftData V2<br/>refeições, sem mudança)]
    end
    subgraph Core["Core (Foundation, Linux)"]
        Calc[GoalCalculator · BodyMassIndex<br/>só inteiros]
        Rec[GoalRecord · LocalDay<br/>histórico e idade]
        Inp[MeasureInput]
        Day[DayBalance · DayGreeting · MealMoment]
    end
    subgraph DS["DesignSystem"]
        Ring[DayRing · DayRingLayout]
        Comps[ChoiceCard · MeasureCell · StepBar<br/>ValueRow · BMIScale · ShutterButton]
    end
    Comp --> Router
    Comp --> Book
    Router --> Quest --> Book
    Router --> Home --> Today --> DB
    Home --> Book
    Set --> Book
    Book --> File
    Book --> Calc
    Book --> Rec
    Quest --> Inp
    Quest --> Comps
    Home --> Day
    Home --> Ring
```

Pastas novas:

```
Packages/Core/Sources/Core/Goal/        cálculo, registro, leitura das medidas, porta
Packages/Core/Sources/Core/Day/         frase do topo, saudação, nome da refeição pelo horário
App/Sources/Services/Goal/              GoalFileStore, GoalBook, GoalCounters
App/Sources/Features/Goal/              questionário, resultado, como calculamos
App/Sources/Features/Home/              home
App/Sources/Navigation/                 RingHandoff (sai de Features/Login)
```

## Decisões

| # | Decisão | Alternativas | Por quê |
|---|---|---|---|
| G1 | **Conta em inteiros**, com o peso em décimos de kg (68,1 kg = 681) | `Double` com margem; `Decimal` | Todos os fatores são exatos em inteiros. Uma margem só mudaria o erro de lugar |
| G2 | **Um arquivo JSON** em `Application Support/Goal/goal.json` | SwiftData V3; segundo banco; Keychain; `UserDefaults` | O banco das refeições vai para o backup, e estas respostas não podem ir (RN35). Um segundo banco traria configuração e migração para guardar um registro só. O Keychain sobrevive à remoção do app (RN36). `UserDefaults` entra no backup |
| G3 | **A decisão "já respondeu" mora no mesmo arquivo** | Uma chave em `UserDefaults`, como `account.entryDecided` | Ela viajaria no backup: no iPhone novo a pessoa ficaria sem respostas **e** sem o questionário |
| G4 | **Leitura e gravação síncronas na main** | `actor`, como o Keychain | É um arquivo de poucos KB, lido na abertura e na volta. Evita piscar a tela errada, e apagar respostas não tem estado intermediário |
| G5 | **`GoalBook` opcional**, `nil` com `dailyGoal` desligada | `if flag` nas telas | Mesmo desenho de `AccountSession` e do Apple Saúde: o tipo garante a RN40 |
| G6 | **O histórico guarda a meta pronta por período**, não as medidas antigas | Recalcular o passado | Cumpre a RN24 sem guardar pesos antigos, e uma mudança de fórmula não altera dias passados |
| G7 | **A rota `.today` continua uma só**; a flag escolhe `HomeScreen` ou `TodayScreen` | Rota `.home` com outro view model | `mealSaved`, desfazer, apagar e Saúde já passam por ali. Dois view models do mesmo dia divergiriam |
| G8 | **`NavigationStack` com a barra do sistema** no questionário | Cabeçalho desenhado à mão | Voltar, arrastar da borda e VoiceOver vêm prontos. No texto de acessibilidade, a `StepBar` desce para o conteúdo |
| G9 | **Exclusão interrompida: o app pergunta**, não apaga sozinho | Terminar em silêncio na abertura | Uma marca antiga ou vinda de um backup apagaria refeições sem ninguém pedir |
| G10 | **Todos os textos das fatias 1 e 2 entram no PR 4** | Cada PR com os seus | `Localizable.xcstrings` é o arquivo que mais gera conflito. Assim os PRs 5 e 6 correm juntos |

## Regras de cálculo (Core)

### Sem erro de arredondamento

| Conta | Forma exata |
|---|---|
| IMC contra um limite | `10.000 × décimosDeKg` comparado com `(limite × 10) × altura²`. Sem divisão |
| IMC mostrado | `10.000 × décimosDeKg ÷ altura²`, divisão inteira: trunca sozinha (249 → "24,9") |
| TMB | `4 × décimosDeKg + 25 × altura − 20 × idade + 4 × constante`, em quartos de kcal |
| Fatores | 1,2 = 48/40 · 1,375 = 55/40 · 1,55 = 62/40 · 1,725 = 69/40 |
| Unidade comum | 1 kcal = 3.200 unidades. TMB, GET, −15%, −20%, −500 e piso ficam inteiros |
| Arredondar | `(2 × valor + passo) ÷ (2 × passo) × passo`, sempre a partir do valor exato: metade para cima, passo 50 na meta e 10 em TMB e GET |

Conferido em um protótipo:

- Nas 299.811 combinações aceitas de altura e peso, `Double` erra 13 comparações com os limites e mostra o décimo errado em 146 valores.
- Os 14 casos do PRD (4 exemplos e 10 bordas) deram o resultado esperado na forma inteira.

```swift
/// Weight in tenths of a kilo and height in centimeters: every rule below is exact in integers.
public struct BodyMeasures: Equatable, Codable, Sendable {
    public var age: Int
    public var heightCm: Int
    public var weightTenths: Int
    public var sex: BiologicalSex          // female, male, undisclosed
}

public enum GoalObjective: String, Codable, Sendable { case lose, keep }
public enum ActivityLevel: String, Codable, Sendable { case none, light, moderate, high }

public struct GoalResult: Equatable, Sendable {
    public struct Calories: Equatable, Sendable { public let goal, resting, routine: Int }
    /// Why there is no goal, or why there is no reduction.
    public enum Note: Sendable { case noCut, noCut60, lowBMI, highBMI, health, minor }

    public let calories: Calories?
    public let water: WaterTarget?         // milliliters; glasses = 6, 8 or 7
    public let bmi: BodyMassIndex?         // tenths, category, scale (adult or 60+)
    public let note: Note?
}

public enum GoalCalculator {
    public static func result(objective: GoalObjective, body: BodyMeasures, activity: ActivityLevel) -> GoalResult
    /// Without numbers: what the result screen shows for the other ways out.
    public static let minor: GoalResult
    public static let health: GoalResult
}
```

### Ordem das regras

1. Menor de 18 → `minor`. Saúde diferente de "Nenhuma delas" → `health`: a tela usa esse resultado sem chamar o cálculo. `result` também devolve `minor` se receber menos de 18.
2. IMC baixo (< 18,5; < 22 a partir dos 60) → `lowBMI`. IMC ≥ 40 → `highBMI`. Com água e IMC, sem calorias.
3. GET abaixo de 800 kcal → `highBMI`, sem calorias ([mudança 1](#mudanças-propostas)).
4. Manter → GET.
5. Perder com 60 anos ou mais → GET e `noCut60`. Perder com IMC < 20 → GET e `noCut`.
6. Perder → GET − menor(15% ou 20%, 500), nunca abaixo do piso.
7. Meta = o menor entre o passo 6 e o GET, os dois já em múltiplos de 50. Se forem iguais, não houve redução: "Com a sua rotina" repete a meta e a nota é `noCut` ([mudança 2](#mudanças-propostas)).

### Testes obrigatórios do PR 1

| Conjunto | O que confere |
|---|---|
| Quatro exemplos do PRD | Todas as colunas: meta, parado, rotina, água, copos, IMC e faixa |
| Dez bordas do PRD | Meta |
| Limites exatos de IMC | 170 cm e 115,6 kg = 40; 160 cm e 64,0 kg = 25; 160 cm e 51,2 kg = 20; 200 cm e 74,0 kg = 18,5. Cada um também com 0,1 kg a mais e a menos |
| 60 anos ou mais | 22 e 27 exatos entram em "Adequado"; 27,34 é "Sobrepeso"; o mesmo corpo aos 59 e aos 60 |
| Idade | 17, 18, 59 e 60 |
| Múltiplos de 50 | Metade exata sobe; logo abaixo da metade desce |
| Piso | 1.200 e 1.500; mulher de 55 anos, 145 cm, 45 kg, fator 1,2: 1.100 kcal com `noCut`; de 70 anos, 145 cm, 47 kg, fator 1,2: 1.050 kcal com `noCut60` |
| Varredura de alturas, pesos, idades, sexos e fatores | Meta nula ou ≥ 800, múltipla de 50 e nunca acima do GET arredondado |

## Modelagem de dados

### SwiftData: sem mudança

`SchemaV2` atende as fatias 1 a 4: a refeição já tem foto, horário, itens e números. Um teste confirma que o plano de migração continua com V1 e V2.

A **fatia 7** (água) cria o `SchemaV3`, com uma entidade `WaterDayEntity` (`day: String` única, `glasses: Int`). É migração leve, só com adição. O PR precisa de um teste que:

- grava um banco V2 real com itens, miniatura e estado do Saúde, e outro V1;
- abre os dois em V3 e compara cada campo;
- confirma que `deleteAll()` também apaga a água.

### Registro das respostas

```swift
/// A day on this iPhone's calendar ("2026-12-28"). Always Gregorian, compared without hours or time zone.
public struct LocalDay: Hashable, Comparable, Codable, Sendable { /* year, month, day */ }

public struct GoalRecord: Equatable, Codable, Sendable {
    public enum Status: Equatable, Codable, Sendable {
        case skipped                       // also after "Apagar meus dados"
        case tracking                      // "Acompanhar o que como"
        case withheld                      // under 18 or health: never which one
        case answered(GoalAnswers)
    }
    public let version: Int                // 1
    public let status: Status
    public let consentedOn: LocalDay?      // nil after deleting: asks again
    public let periods: [GoalPeriod]       // from: LocalDay, kcal: Int?, waterMl: Int?
}

public struct GoalAnswers: Equatable, Codable, Sendable {
    public var objective: GoalObjective
    public var body: BodyMeasures          // age as answered
    public var activity: ActivityLevel
    public var ageAnsweredOn: LocalDay     // RN37
    public var weightAnsweredOn: LocalDay  // RN32, slice 10
}
```

Sem arquivo = ainda não decidiu.

| Regra | Como funciona |
|---|---|
| **Descarte das medidas** | `withheld`, `tracking` e `skipped` não têm onde guardar medidas: o tipo impede. Refazer e cair em `withheld` substitui as antigas |
| **Histórico (RN24)** | Salvar troca os períodos de hoje em diante por um novo. Os anteriores ficam. Dia anterior ao primeiro período: sem meta |
| **Hoje e passado** | Hoje usa sempre o último período; dia passado usa o último que começou até aquele dia. Assim, voltar um dia ao mudar de fuso não apaga a meta |
| **Idade (RN37)** | Idade atual = resposta + anos completos desde `ageAnsweredOn`. Relógio atrasado conta zero. Refazer sem mudar a idade mantém a data antiga; senão, cada edição atrasaria a soma do ano |
| **Recalcular sozinho** | Ao abrir, ao voltar e na virada do dia. Só grava se a meta mudou, a partir de hoje. Se falhar, mantém a meta anterior e tenta na próxima vez |
| **Apagar** | Grava por cima um registro `skipped`, sem histórico nem consentimento. Se não der (disco cheio), remove o arquivo; nesse caso o questionário volta uma vez. Só há erro se os dois falharem |

### Como o arquivo é protegido

1. Criar a pasta `Goal` e marcar `isExcludedFromBackup` **antes** de gravar o primeiro dado. Se a marca falhar, é falha ao guardar.
2. Gravar com `[.atomic, .completeFileProtection]`: o arquivo é o antigo ou o novo, nunca meio a meio, e fica ilegível com o iPhone bloqueado.
3. Marcar também o arquivo, de novo a cada gravação: a gravação atômica troca o arquivo.

O app só lê e grava com a tela em uso, então a proteção mais forte não atrapalha. Em um teste no Mac, pasta e arquivo continuaram marcados após regravar. No iPhone falta conferir, inclusive a proteção com a tela bloqueada.

### `UserDefaults`

`goal.counters.*` (visto, concluído, pulado), `home.counters.*` (aberta, câmera) e `account.deletionInProgress`. Nenhuma resposta, meta ou motivo.

## Contratos

Não há API externa nas fatias 1 a 4. Só os links das fontes, em "Como calculamos", usam a internet.

As assinaturas mostram a forma. Nos tipos do Core já escritos (PRs 1 e 2), vale o código.

```swift
// Core
@MainActor
public protocol GoalStoring {
    /// `nil` = nothing decided yet. Throws when the file exists but cannot be read.
    func load() throws -> GoalRecord?
    func save(_ record: GoalRecord) throws
    /// Throws only when the old answers are still there.
    func erase() throws
}

public enum MeasureInput {
    public enum Field: Sendable { case age, height, weight }
    /// What stays in the field after typing or pasting.
    public static func filtered(_ new: String, previous: String, field: Field) -> String
    public static func age(_ text: String) -> Int?            // 1...120
    public static func heightCm(_ text: String) -> Int?       // 120...230; below 3 is meters
    public static func weightTenths(_ text: String) -> Int?   // 300...3000
}

public enum DayBalance: Equatable, Sendable {
    case left(Int), near, above
    public init(goal: Int, eaten: Int)
}

// App
@MainActor @Observable
final class GoalBook {
    enum State: Equatable { case undecided, unreadable, decided(GoalRecord) }
    private(set) var state: State
    var needsQuestionnaire: Bool { get }     // undecided and not dismissed in this launch
    var savedAnswers: GoalAnswers? { get }   // with today's age
    func save(_ outcome: QuestionnaireOutcome) throws
    func erase() throws
    func targets(on day: Date) -> GoalPeriod?
    func refresh()                           // launch, return and new day
}
```

- `MeasureInput` lê os dígitos, sem passar por `Double`. "1,65" → 165, "68,05" → 681.
- `unreadable` **nunca** abre o questionário e nunca é regravado sozinho: pode ser o iPhone bloqueado. `refresh()` tenta de novo a cada volta ao app.
- Relógio, calendário, pasta e gravador entram pelo `init`, para testar falhas e datas.

### Estados e erros

| Onde | Situação | O que acontece |
|---|---|---|
| Questionário | "Pular" ou "Acompanhar" não gravou | Segue sem aviso; pergunta de novo na próxima abertura |
| Resultado | Não gravou | Aviso, "Tentar de novo" e "Seguir sem meta" (só nesta abertura) |
| Refazer | Não gravou | O mesmo aviso; as respostas antigas continuam valendo |
| Home | Arquivo ilegível | Home sem meta, com "Não consegui abrir sua meta." e "Tentar de novo" |
| Ajustes | Arquivo ilegível | A mesma linha, mais **Refazer respostas** e **Apagar meus dados**, que gravam por cima ([mudança 3](#mudanças-propostas)) |
| Home | Refeições ilegíveis | `PermissionCard`, sem anel, total ou "faltam"; câmera ativa |
| Home | Banco temporário | Banner atual; a meta continua funcionando |

## Sair e apagar

`AccountSession` não muda. `AccountDeletionActions`, que já junta conta e refeições, passa a receber também as respostas.

| Ação | Ordem | Se falhar |
|---|---|---|
| **Sair**, ou acesso revogado | Só a conta, como hoje. A confirmação de Sair ganha o texto novo | Como hoje |
| **Apagar meus dados** | `goal.erase()` | Alerta com "Tentar de novo"; nada mudou |
| **Apagar só a conta** | 1. Keychain · 2. respostas | Em 1: "Nada foi apagado". Em 2: a folha final diz que as respostas continuam, com "Tentar de novo" |
| **Apagar conta e refeições** | 1. Keychain · 2. fila do Saúde e refeições · 3. respostas · 4. Apple Saúde | Em 2: a conta volta, como hoje, e as respostas nem foram tocadas. Em 3: igual à linha acima |

As respostas só são apagadas depois das refeições para que "Nada foi apagado" continue verdadeiro.

**App fechado no meio.** `account.deletionInProgress` recebe `account` ou `accountAndMeals` antes do passo 1. Sai quando conta, refeições e respostas terminaram, ou quando nada foi apagado; a fila do Saúde já se retoma sozinha. Se a marca ainda estiver lá na abertura, depois da leitura do Keychain, o app pergunta:

| Chave | pt-BR | en |
|---|---|---|
| `account.unfinished.title` | A exclusão não terminou. | The deletion didn't finish. |
| `account.unfinished.account.goal` | “Terminar de apagar” tira deste iPhone sua conta e suas respostas. Suas refeições ficam. | “Finish Deleting” removes your account and answers from this iPhone. Your meals stay. |
| `account.unfinished.accountAndMeals.goal` | “Terminar de apagar” tira deste iPhone sua conta, suas respostas e todas as suas refeições, inclusive as salvas depois da primeira tentativa. Não dá para desfazer. | “Finish Deleting” removes your account, your answers and all your meals from this iPhone, including any saved after the first try. This can't be undone. |
| `account.unfinished.health`, somada à de cima se houver refeição do Prato no Apple Saúde | O Prato também apaga o que gravou no Apple Saúde, se tiver permissão. | Prato also deletes what it saved to Apple Health, if it has permission. |
| `account.unfinished.finish` | Terminar de apagar | Finish Deleting |
| `account.unfinished.keep` | Manter o que ficou | Keep What's Left |

A mensagem segue o escopo da marca e não diz por que a exclusão parou: o app pode ter fechado ou as refeições podem não ter saído. Sem respostas guardadas, valem as chaves sem `.goal`, que não citam as respostas.

"Terminar" roda a mesma ação, que já funciona sem sessão. Isso também paga o débito registrado no login, enquanto `dailyGoal` estiver ligada.

**Flag desligada depois de usada.** Apagar a conta remove `goal.json` se ele existir, mesmo sem `GoalBook`. Para quem nunca teve o arquivo, nada muda.

**Textos.** As chaves atuais ficam intactas. As versões novas têm chave própria, com sufixo `.goal`, e só aparecem quando há respostas guardadas.

## Navegação

### Rota inicial

```
login pendente                       → .login
dailyGoal ligada e nada decidido     → .goal
home ligada                          → .today, com HomeScreen
senão                                → .camera, como hoje
```

A mesma função decide depois da entrada (sem a primeira linha) e depois do questionário (sem as duas primeiras).

| `home` | `dailyGoal` | Abre em | Depois de salvar um prato | "Minha estimativa" em Ajustes |
|---|---|---|---|---|
| não | não | Câmera | `TodayScreen` | Não |
| não | sim | Questionário uma vez; depois, câmera | `TodayScreen` | Sim |
| sim | não | Home sem meta | Home | Não |
| sim | sim | Questionário uma vez; depois, home | Home | Sim |

- **Flag `login`:** independente. Desligada, `account` é `nil`: não há entrada, a saudação não tem nome e o avatar mostra a pessoa genérica. O teste de rota cobre as 8 combinações das três flags.
- **Questionário:** o router cria o `QuestionnaireModel` ao entrar e o solta ao sair, como faz com o prato. As respostas em edição só existem ali, sem `SceneStorage`. Em Ajustes, "Refazer" usa o mesmo modelo em `fullScreenCover`.
- **Avisos do Saúde e de sessão encerrada:** esperam o questionário terminar. Na home, ficam abaixo do topo, com a altura medida pela tela.

### Câmera

A `CameraScreen` só existe na rota `.camera`, e é ela que liga a câmera e pede permissão. Abrir na home, portanto, não toca em nada.

Com a home, entrar e sair da câmera fica frequente, e um risco que já existe aumenta: a tela antiga só some no fim da transição, e o `stop()` dela pode chegar **depois** do `start()` da nova. A imagem congelaria com o estado "pronta". No PR 10, cada `start()` do `CameraViewModel` ganha um número: um `stop()` antigo é ignorado, e um `start()` abandonado na espera da permissão não liga a câmera.

### Anel entre as telas

`PlateHandoff` vira `RingHandoff`, com origem e destino do mesmo tipo:

```swift
struct RingPlace: Equatable {
    var frame: CGRect
    var lineWidth: CGFloat
    var progress: Double
    var fill: Double        // 1 on the shutter, 0 elsewhere
}
```

A espessura entra porque o `PlateMark` usa 7,8% do diâmetro e o `DayRing`, 16 pt em 296. Cada tela de destino informa o próprio lugar, como a câmera já faz com `onShutterFrame`. Sem destino em 0,6 s, ou com Reduzir Movimento, fica o fade. A foto que voa para o anel (fatia 4) usa a mesma camada, com outra vista.

### Virada do dia

- **Gatilhos:** `UIApplication.significantTimeChangeNotification` (meia-noite, fuso, relógio) e a volta do app ao primeiro plano.
- **Ação:** `router.dayMayHaveChanged()` chama `goal.refresh()`. Com `home` ligada e o dia diferente do último visto, mostra hoje e fecha o diálogo de apagar. Câmera e prato em andamento não mudam.
- Voltar no mesmo dia mantém o dia que a pessoa estava olhando.
- Com `home` ligada, o calendário do `TodayViewModel` passa a ser `.autoupdatingCurrent`. O atual é uma cópia feita na abertura e não acompanha o fuso.

## Home

`HomeContent` é um valor puro, montado a partir de `DaySummary`, metas do dia, dia na tela, hora e nome. A tela só desenha. Isso permite testar sem tela todas as linhas das tabelas "Estados de hoje", "Hoje, sem meta" e "Dia anterior" do design.

- **Total:** sempre `DaySummary.kcal`, o mesmo da pílula da câmera (RN21).
- **Nomes dos alimentos:** saem de `MealRecord.items` com o catálogo atual. Já estão no banco.
- **Ordem no anel:** horário e, em empate, `id`, para as fotos não trocarem de lugar ao recarregar.
- **Partes comuns com `TodayScreen`** (toast, diálogo de apagar, alerta, haptics, Ajustes): saem para um `ViewModifier` usado pelas duas.
- **Miniaturas:** hoje `MealThumbnail` decodifica o JPEG a cada redesenho. Com o anel animando, passa a decodificar uma vez por foto.
- **Carregamento:** a leitura é síncrona, então o esqueleto quase nunca aparece. Fica como proteção.

`DayRingLayout` é Swift puro no DesignSystem: recebe calorias, meta e medidas; devolve ângulos e grupos. A regra do design foi testada com 300 mil dias sorteados em cada um dos 3 tamanhos: nenhuma foto se sobrepôs, a mais recente ficou sempre no lugar exato e os 4 exemplos bateram. Um trecho menor que a folga de 3 pt não é desenhado; a largura nunca é negativa.

## Concorrência

| Peça | Isolamento |
|---|---|
| Regras de `Core/Goal` e `Core/Day`, `DayRingLayout` | Puros e `Sendable` |
| `GoalBook`, `QuestionnaireModel`, `AppRouter`, `TodayViewModel`, `GoalFileStore` | `@MainActor`, síncronos |
| Câmera, Keychain, Apple Saúde | Sem mudança de isolamento |

Cuidados para o Swift 6.1 do CI: nada de `weak let`; `@MainActor` em suítes e auxiliares de `#Preview` que chamem métodos de View; o aviso de virada do dia chega por `.onReceive`, na main. **O CI é a referência**, não o Xcode 27.

## Dependências e privacidade

| Item | Mudança |
|---|---|
| SDK externo, permissão, entitlement | Nenhum |
| Info.plist | `FFHome` e `FFDailyGoal`, em `project.yml` |
| `PrivacyInfo.xcprivacy` | Sem mudança: `UserDefaults` já está declarado. Não ler datas de arquivo nem espaço em disco, que exigiriam motivo |
| Rótulo da App Store | "Dados não coletados" continua: nada sai do iPhone |

**Nada de saúde em log, Diagnóstico ou métrica.** As pastas `Goal` não importam `OSLog` nem usam `print`. Os erros não levam conteúdo. Um teste lê essas pastas e falha se achar `Logger`, `print(` ou `dump(`. Outro percorre o fluxo inteiro e confere que `UserDefaults` só recebeu as chaves da lista acima.

## Feature flags

| Flag | Dev / QA / Prod | Lida em |
|---|---|---|
| `FF_HOME` → `FFHome` → `FeatureFlags.home` | YES / NO / NO | `AppComposition`, uma vez |
| `FF_DAILY_GOAL` → `FFDailyGoal` → `FeatureFlags.dailyGoal` | YES / NO / NO | `AppComposition`, uma vez |

As duas entram no PR 4, ainda sem efeito visível.

## Quebra técnica por fatia

Tamanho: P até ~150 linhas, M até ~300, G até ~450, sem contar testes e textos. Todo PR segue TDD, passa com as flags desligadas e deixa `develop` funcionando.

| PR | Fatia | Tarefa | Arquivos | Tam. | Testes | Pronto quando |
|---|---|---|---|---|---|---|
| **1** | 1, 2 | **Só a regra de cálculo:** meta, IMC, água, exclusões | `Core/Goal/{BodyMeasures, BodyMassIndex, WaterTarget, GoalCalculator}` | M | [Lista acima](#testes-obrigatórios-do-pr-1) | Tabelas do PRD verdes em Linux; nenhum `Double` na conta |
| **2** | 1 | Registro, dia local, idade, histórico, leitura das medidas, porta | `Core/Goal/{LocalDay, GoalRecord, MeasureInput, GoalStoring}` | M | Mudança no mesmo dia, dia seguinte e fuso; 29 de fevereiro; relógio atrasado; 59 → 60 anos; descarte; JSON ida e volta e versão desconhecida; tabela de teclado do design, colar e separadores | Regras de [Registro das respostas](#registro-das-respostas) cobertas |
| **3** | 1, 2 | `ChoiceCard`, `MeasureCell`, `StepBar`, `ValueRow`, `BMIScale` e cores da escala | `DesignSystem/Components/*` (novos), `PratoPalette`, `PratoColor` | M | Contraste ≥ 3:1; posição do marcador, inclusive fora de 15 a 40; aparência por estado | Previews normal, SE e AX5 |
| **4** | 1 | Flags, arquivo, `GoalBook`, contadores e **todos os textos das fatias 1 e 2** | `Services/Goal/*`, `FeatureFlags`, `Config/*`, `project.yml`, `AppComposition`, `SettingsInfo`, `Localizable.xcstrings` | M | Pasta temporária real: backup, regravação, ausente, corrompido, versão nova, falha de gravação, apagar; `GoalBook` por estado; flags; privacidade; migração segue com V1 e V2 | Nada muda na tela, nem em Dev |
| **5** | 1 | Apagar conta apaga as respostas; exclusão interrompida | `AccountDeletion`, `AccountDeletedSheet`, `AccountDeleteButton`, `AccountSection`, `SettingsSheet`, `RootView` | M | Cada linha de [Sair e apagar](#sair-e-apagar); fechar entre cada passo; terminar e manter; sem respostas; flag desligada com arquivo antigo | Os testes atuais de exclusão passam sem mudança |
| **6** | 1 | Modelo e telas: objetivo, consentimento, medidas, rotina, saúde | `Features/Goal/*` (novos) | G | Cada caminho; pular e recusar; voltar mantém; menor de 18 limpa os campos; inválido e vazio; refazer já preenchido; nada gravado antes de "Começar" | Previews em SE e AX5. Ainda sem entrada no app |
| **7** (em dois PRs: resultado; Ajustes) | 1, 2 | Resultado, IMC, "Como calculamos" e Ajustes > Minha estimativa (calcular, refazer, apagar) | `Features/Goal/{ResultScreen, HowSheet, EstimateSection}`, `SettingsSheet` | G | As 8 linhas da tabela do resultado; falha ao guardar; textos em pt-BR e en; cada estado da seção | Em Dev, dá para calcular, refazer e apagar por Ajustes |
| **8** | 1 | Rota do questionário, anel genérico, contadores no Diagnóstico | `AppRouter`, `RootView`, `Navigation/RingHandoff`, `LoginMotion`, `LoginScreen`, `DiagnosticsSection`, `SettingsSheet`, `UITests/*` | M | Rotas com `home` desligada × decidido, não decidido e ilegível; fechar no meio; já usava o app; lugares do anel | **Fatias 1 e 2 completas em Dev** |
| **9** | 3, 4 | Peças da home: frase, saudação, horário, anel e obturador | `Core/Day/*`, `DesignSystem/Components/{DayRing, DayRingLayout, ShutterButton}` (novos) | M | 1.590, 1.600, 1.700 e 1.710 de 1.650; limites de cada horário; as 4 tabelas do anel e o sorteio, nos 3 tamanhos | Previews com 0, 1, 4 e 20 refeições, com e sem meta |
| **10** | 3 | Home, virada do dia e câmera a um toque | `Features/Home/*` (novos), `AppRouter`, `RootView`, `TodayViewModel`, `TodayScreen`, `MealRow`, `CameraViewModel`, `CameraScreen`, `AppComposition`, avisos, catálogo, `DiagnosticsSection`, `UITests/*` | G | 8 combinações de flags; todas as linhas dos estados; virada em cada tela; fuso; meta de ontem; erro ao ler; desfazer; `stop()` atrasado da câmera; a home não chama a câmera | **Fatia 3 completa em Dev.** Com `home` desligada, `TodayScreen` igual |
| **11** | 4 | Fotos no anel, grupos, voo da foto e transições da home | `HomeScreen`, `Navigation/*`, `RootView`, `PlateComponents`, `PlateScreen`, `MealRow` | M | Sem miniatura; 0 kcal; grupo; destino desconhecido cai no fade; Reduzir Movimento | **Fatia 4 completa em Dev** |

### Ordem e paralelo

```mermaid
flowchart LR
    P1[1 cálculo] --> P2[2 registro] --> P4[4 arquivo e flags] --> P6[6 questionário] --> P7[7 resultado] --> P8[8 rota] --> P10[10 home] --> P11[11 pratos]
    P3[3 componentes] --> P6
    P4 --> P5[5 apagar conta] --> P7
    P9[9 peças da home] --> P10
```

| PR | Pode correr junto com | Sem conflito porque |
|---|---|---|
| **3** | 1, 2, 4, 5 e 9 | Só cria componentes e muda as cores do DesignSystem |
| **9** | Qualquer um de 1 a 8 | Só cria arquivos, em pastas próprias ou com nomes novos |
| **5** | 6 | O 6 só cria arquivos em `Features/Goal`; os textos já entraram no 4 |

Os PRs 7, 8, 10 e 11 tocam `SettingsSheet` ou `RootView`: um de cada vez. Se o 6, o 7 ou o 10 passar de ~450 linhas, dividir. No 10, a correção da câmera é a primeira a sair, porque vale sozinha.

## Fatias 5 a 11: o que já fica pronto

| Fatia | Decisão que evita refazer |
|---|---|
| 5 Conta | `GoalBook` e `EstimateSection` mudam de tela, não de código. Quem só acompanha e pede uma estimativa precisa de um novo caso em `GoalRecord.Status`; o campo `version` permite |
| 6 Sobre | `HowSheet` é independente |
| 7 Água | A meta em ml já está em cada período. Copos vão para o SwiftData, em `SchemaV3` |
| 8 Fala | `DaySummary` dá o total; muda só o texto falado |
| 9 Fim do dia | `MealMoment` já nomeia as refeições |
| 10 Semana | `periods` responde a meta de qualquer dia; `weightAnsweredOn` diz quando perguntar |
| 11 Sem calorias | `HomeContent` concentra o que é mostrado; o `DayRing` já funciona sem número |

## Mudanças propostas

O plano já conta com as três, e as duas primeiras já estão no código do PR 1. Recusar qualquer uma muda poucas linhas.

| # | Regra atual | Proposta | Motivo |
|---|---|---|---|
| 1 | RN12: se o piso passa do GET, a meta é o GET, sem limite | GET abaixo de **800 kcal** → sem meta, com o texto "uma fórmula não basta" | A regra aceita metas perigosas. Mulher de 90 anos, 135 cm, 41 kg, sedentária: **750 kcal**. O PRD já trata menos de 800 por dia como sinal de alerta (RN33) |
| 2 | O design só explica a falta de redução com IMC de 18,5 a 19,9 ou 60 anos ou mais | Usar o mesmo texto quando o piso ou o arredondamento anula a redução | Mulher de 55 anos, 145 cm, 45 kg, sedentária, pede para perder peso, recebe a manutenção (1.100) e não sabe por quê |
| 3 | Arquivo ilegível só oferece "Tentar de novo" | Em Ajustes, também Refazer e Apagar | Um arquivo corrompido não se conserta sozinho |

**Para o nutricionista, sem mudar agora:** a partir dos 60 anos, "Sobrepeso" começa acima de 27. Um IMC de 27,03 aparece como "27,0 · Sobrepeso", ao lado do limite 27, que é "Adequado". Classificar esse limite pelo valor mostrado resolveria.

## Riscos e mitigação

| Área | Risco | Prob. / Impacto | Mitigação |
|---|---|---|---|
| Saúde | Conta certa, regra errada para a pessoa | Média / Alto | PR 1 isolado, com varredura; exclusões no mesmo PR; `dailyGoal` só em Dev até a revisão com CRN |
| App Review | Falta método ou lembrete médico (1.4.1), saúde no iCloud (5.1.3), política sem citar saúde (5.1.1) | Média / Alto | "Como calculamos" no PR 7; arquivo fora do backup; a política bloqueia a loja, não o Dev |
| LGPD | Dado de saúde sem consentimento ou que não sai | Baixa / Alto | Nada gravado antes do aceite e de "Começar"; apagar chega antes ou junto da primeira tela que grava (PRs 5 e 7) |
| Privacidade | A transferência direta de um iPhone para outro pode copiar o arquivo; não achei garantia da Apple sobre isso | Média / Baixo | Conferir em aparelho. Se copiar, a RN35 ("num iPhone novo, responde de novo") precisa de outra trava |
| Dados | Apagar refeições sem querer ao retomar uma exclusão | Baixa / Alto | G9: sempre pergunta |
| Performance | Abertura e anel lentos com muitas fotos | Baixa / Médio | Um arquivo pequeno; foto decodificada uma vez; medir em aparelho com 20 refeições |
| Interface | Teclado, `NavigationStack` e texto grande nas medidas | Média / Médio | Conferir em SE e AX5 no PR 6 |
| Animação | Anel e foto entre telas ficarem instáveis | Média / Baixo | O fade é o plano B; as animações estão nos PRs 8 e 11 |
| CI | Fila por máquina macOS | Alta / Médio | Rodar antes, em Linux, o que é Core; reexecutar só o job que faltou |

## Débitos técnicos

**Existentes**

- `stop()` atrasado da câmera: pago no PR 10.
- Conta apagada e refeições não, se o app fechar no meio: pago no PR 5, com `dailyGoal` ligada.
- UITests não rodam no CI. Os roteiros locais passam a tocar em "Pular" e a abrir a câmera pela home (PRs 8 e 10).

**Novos, aceitos**

- `TodayScreen` e `HomeScreen` convivem até a flag `home` sair; depois, a primeira é removida.
- Duas versões dos textos de sair e apagar, até a flag `dailyGoal` sair.
- "Terminar de apagar" não repete os passos na Conta Apple; eles continuam na folha da exclusão normal.
- Se a idade chega a 60 e a meta muda sozinha, a pessoa não é avisada. Rever na fatia 5.

## Estratégia de testes

| Nível | Cobre | Onde roda |
|---|---|---|
| Core | Cálculo, bordas, registro, idade, leitura, frase do dia | Linux e macOS, no CI |
| DesignSystem | Anel, escala, contraste | Linux e macOS, no CI |
| App, com fakes | Arquivo, `GoalBook`, questionário, exclusões, rota, home | CI |
| Previews e simulador | SE, padrão, AX5, Reduzir Movimento, pt-BR e en | À mão, em cada PR de tela |
| Aparelho | Proteção com o iPhone bloqueado, backup, VoiceOver, câmera em até 1 s | Checklist da entrega |

| Critério do PRD | Onde é testado | PR |
|---|---|---|
| Exemplos conferidos e bordas da regra | `GoalCalculatorTests` | 1 |
| IMC baixo; saúde; menor de 18; IMC de 60 anos ou mais | `GoalCalculatorTests`, `GoalRecordTests`, `GoalResultTests` | 1, 2, 7 |
| Acompanhar; pular ou recusar; fechar no meio | `QuestionnaireModelTests`, `GoalEntryTests` | 6, 8 |
| Medida inválida | `MeasureInputTests`, `QuestionnaireModelTests` | 2, 6 |
| Falha ao guardar | `GoalFileStoreTests`, `GoalResultTests` | 4, 7 |
| Como calculamos; mudar ou apagar | `EstimateSectionTests` | 7 |
| Apagar conta, com e sem refeições; falha ao apagar | `AccountAnswersDeletionTests` | 5 |
| Manhã; durante o dia; perto e acima; "~"; sem meta | `DayBalanceTests`, `HomeContentTests` | 9, 10 |
| Cada prato no anel; sem miniatura | `DayRingLayoutTests`, `HomeContentTests` | 9, 11 |
| Fotografar em um toque; o dia virou; meta mudou | `HomeRouteTests`, `DayChangeTests` | 10 |
| Salvar e desfazer; falha ao ler | `HomeContentTests`, `TodayViewModelTests` | 10 |
| Flags desligadas | `FeatureFlagsTests`, `HomeRouteTests` | 4, 10 |
| Acessibilidade | Rótulos e previews AX5; VoiceOver em aparelho | 3, 6, 7, 10 |

Cada cenário automatizado leva a tag `acceptance`.

## Perguntas em aberto

1. **[BLOQUEANTE para a loja]** O nutricionista aprova a regra dos 800 kcal e o limite de 27 a partir dos 60 anos, junto com o resto?
2. Em Dev, entre os PRs 10 e 11, a home mostra o anel sem as fotos. Tudo bem ver assim por um tempo?
