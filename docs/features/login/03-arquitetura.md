# Login — Arquitetura

> Slug: `login` · Pilar 3 (Arquitetura & Planejamento Técnico) · Base: [01-prd.md](01-prd.md) (PR #61), [02-design.md](02-design.md) (PR #62) · Primeira entrega = fatias 1 e 3; depois, fatia 2
> Herda do [03 do produto](../foto-prato-peso-falado/03-arquitetura.md): D14 (flags de build), D15 (sem dependência externa). Herda do [03 do Apple Saúde](../salvar-apple-saude/03-arquitetura.md): H1 (framework só no app, porta no Core), H7 (fila de apagar em `UserDefaults`), H8 (coordenador `@MainActor` opcional, `nil` com a flag desligada).
> Projeto hoje (`develop`, 69f0841): Swift 6 com concorrência `complete`, SwiftUI, iOS 18, XcodeGen, MVVM com `@Observable`, `Core` e `DesignSystem` testados também em Linux (`swift:6.1`), CI em Xcode 16.4 com `CODE_SIGNING_ALLOWED=NO`, SwiftLint `--strict`.

## Resumo

- **Decisão do usuário (fechada, 27/12/2026):** a conta é só identidade no iPhone, sem servidor.
- **Decisões reversíveis, assumidas neste plano:**
  - **[DECISÃO REVERSÍVEL]** (a) "Escolher como ser chamado" (fatia 3) entra na primeira entrega, no PR 1h. Para voltar atrás, basta não fazer esse PR e devolver o rodapé antigo.
  - **[DECISÃO REVERSÍVEL]** (b) A entrada diz "Entrar não envia suas refeições para lugar nenhum." / "Signing in doesn't send your meals anywhere." Para voltar atrás, mudam duas chaves do catálogo.
- **Nenhuma pergunta impede começar.** Os PRs 1a, 1b, 1d e 1e nem precisam da assinatura. O teste do login real em aparelho precisa da ação A1 (capability no App ID de Dev).
- **O build atual em aparelho não muda** ao atualizar `develop`: o entitlement novo só entra em builds de aparelho quando for ligado de propósito.

## Visão geral

```mermaid
flowchart TB
    subgraph App["Target Prato (iOS)"]
        Comp[AppComposition<br/>flag login desligada = session nil]
        Root[RootView + AppRouter<br/>rota .login antes de .camera]
        Login[LoginScreen<br/>AppleSignInButton]
        Acc[AccountSection em Ajustes<br/>nome, sair, apagar]
        Plate[PlateViewModel<br/>primeira fala do dia]
        Session[AccountSession<br/>MainActor, Observable]
        Apple[AppleIDAuthorizer<br/>AuthenticationServices]
        Key[KeychainAccountStore<br/>actor, Security]
        Prefs[AccountPreferences<br/>UserDefaults account.*]
        Net[NetworkConnectivity<br/>Network]
    end
    subgraph Core["Core (Foundation, Linux)"]
        Ports[AppleIDAuthorizing · AccountStoring<br/>ConnectivityChecking]
        Rules[AccountState · DisplayName ·<br/>CredentialPolicy · NamedSpeechPolicy]
    end
    subgraph DS["DesignSystem"]
        Mark[PlateMark · CutleryShape ·<br/>destructive]
    end
    Comp --> Session
    Root --> Login --> Session
    Root --> Acc --> Session
    Plate -->|pede o nome da 1a fala| Session
    Session --> Ports
    Session --> Rules
    Session --> Prefs
    Apple -. implementa .-> Ports
    Key -. implementa .-> Ports
    Net -. implementa .-> Ports
    Login --> Mark
```

Pastas novas; nada existente muda de lugar:

```
Packages/Core/Sources/Core/Account/   domínio, regras e portas
App/Sources/Services/Account/         AccountSession, AppleIDAuthorizer, KeychainAccountStore, AccountPreferences, NetworkConnectivity
App/Sources/Features/Login/           LoginScreen, LoginErrorNotice, AppleSignInButton, AccountEndedBanner
App/Sources/Features/Settings/        AccountSection, AccountDeletedSheet
```

## Decisões (ADR curto)

O projeto registra decisões nesta tabela (`docs/adr/` não existe). A arquitetura continua a mesma: portas no Core e adaptadores no app.

| # | Decisão | Alternativas | Por quê |
|---|---|---|---|
| L1 | **Portas no Core; `AuthenticationServices`, `Security` e `Network` só no app** | Protocolos no app | O Core compila em Linux. Mesmo desenho do Apple Saúde (H1). |
| L2 | **`AccountSession` opcional**, `nil` com a flag desligada | `if flag` nas telas | Sem sessão não há entrada, seção, leitura do Keychain nem nome na fala. O tipo garante a RN16. |
| L3 | **Um só caminho para pedir o login:** botão oficial `ASAuthorizationAppleIDButton` em `UIViewRepresentable`, que chama `AccountSession.signIn()` | `SignInWithAppleButton` do SwiftUI | O botão do SwiftUI faz o próprio pedido e não pode ser acionado por código. Com um caminho só, botão, "Tentar de novo" e teste usam o mesmo código e o mesmo fake. |
| L4 | **Conta em um único item do Keychain** (JSON), `WhenUnlockedThisDeviceOnly` e não sincronizável | `UserDefaults`; um item por campo; `AfterFirstUnlock` | Gravar e apagar é tudo ou nada, então "Nada foi apagado" é verdade. O app só lê em primeiro plano, e [essa classe é a recomendada para isso](https://developer.apple.com/documentation/security/ksecattraccessiblewhenunlockedthisdeviceonly); ela não migra para outro iPhone. |
| L5 | **`installID` amarra o item à instalação** (RN14): um UUID em `UserDefaults`, repetido dentro do item. Se não bater, o item é ignorado e apagado | Só apagar o Keychain na primeira abertura | O Keychain sobrevive à desinstalação e o `UserDefaults` não. Se a limpeza falhar, o dado antigo ainda assim nunca vira sessão, e um login novo não é apagado por engano na abertura seguinte. |
| L6 | **Tela inicial decidida só por `UserDefaults`** (`account.entryDecided`) | Esperar o Keychain | Leitura síncrona: sem piscar a entrada nem atrasar a câmera. |
| L7 | **Na abertura, só `.revoked` encerra a sessão.** `.notFound` encerra apenas quando chega o aviso de revogação do sistema | Encerrar com qualquer resposta diferente de `.authorized` | No teste, sem Conta Apple, a resposta foi `.notFound` **com erro**: igual a "não consegui verificar". Encerrar nesse caso violaria a RN13. |
| L8 | **A credencial fica em memória até ser gravada** | Descartar em caso de falha | O nome só vem uma vez. "Tentar de novo" repete a gravação, sem voltar à Apple. |
| L9 | **Um campo `name` só**, vindo da Apple ou digitado | Guardar os dois | Mais simples. "Sair" apaga tudo (RN10); quem voltar sem nome digita de novo. |
| L10 | **O dia é gasto por qualquer fala automática**, com ou sem sessão | Contar só as falas com nome | É o texto do PRD: "não ouvi nenhum resultado hoje". Ver pergunta 1. |
| L11 | **Entitlements por configuração e SDK**, em dois arquivos versionados | Um arquivo para os três ambientes | Ver [Assinatura](#assinatura-e-entitlement). |

## Modelagem de dados

**SwiftData:** sem mudança e sem migração. A refeição não tem dono (RN9).

**Core (`Sendable`, sem framework da Apple)**

| Tipo | Forma | Regra |
|---|---|---|
| `DisplayName` | `init?(_ raw: String?)`, `value` | Apara, junta espaços e quebras de linha, remove caracteres de controle, corta em 30 caracteres visíveis. Vazio = `nil`. Usa o `givenName` inteiro ("Ana Maria" não é cortado). |
| `StoredAccount` | `userID`, `name: String?`, `installID: UUID` | `Codable`. É o conteúdo do item do Keychain. |
| `Account` | `name: DisplayName?` | O que as telas veem. O identificador não sai do `AccountSession`. |
| `AccountState` | `loading`, `signedOut`, `signingIn`, `failed(LoginFailure)`, `signedIn(Account)` | Ver a máquina de estados. |
| `LoginFailure` | `offline`, `apple`, `notSaved` | Cada um tem seu texto. |
| `AppleCredentialStatus` | `authorized`, `revoked`, `notFound`, `unverifiable` | `CredentialPolicy.endsSession(status:trigger:)` decide (L7). |
| `NamedSpeechPolicy` | `isFirst(lastSpokenAt:now:calendar:) -> Bool` | Compara o dia local. |
| `LoginCounters` | 7 inteiros | Diagnóstico. |

**`UserDefaults` (`account.*`)**: `installID`, `entryDecided`, `lastAutomaticSpeechAt` e `counters.*`. Nunca o nome nem o identificador.

**Keychain:** `kSecClassGenericPassword`, serviço `app.prato.account`, `kSecAttrSynchronizable = false`. Dev, QA e Prod têm bundle IDs diferentes, então não se misturam.

## Contratos

### Apple (única "API externa")

| Chamada | Pedido | Resposta | Erros e tempo |
|---|---|---|---|
| `ASAuthorizationController` | `requestedScopes = [.fullName]`, sem e-mail | `user` e `fullName?.givenName` | `.canceled` → `signedOut` sem mensagem. Qualquer outro código → `offline` se não houver rede, senão `apple`. Sem timeout: a folha é do sistema. Sem retry automático. |
| `getCredentialState(forUserID:)` | na abertura e na volta do segundo plano, só com sessão | `CredentialState` | Erro ou estado desconhecido → a sessão continua. Tenta de novo na próxima ativação. |
| `credentialRevokedNotification` | observada enquanto o app roda | — | Dispara nova conferência com `trigger: .notification`. |

`identityToken` e `authorizationCode` são ignorados: não há servidor para validá-los. Por isso, **o login identifica, mas não protege nada**, e nenhuma função pode depender dele como segurança.

### Protocolos Swift (Core)

```swift
public enum AppleSignInOutcome: Equatable, Sendable {
    case authorized(userID: String, givenName: String?)
    case canceled
    case failed
}

@MainActor
public protocol AppleIDAuthorizing: AnyObject {
    /// Shows the system sheet. Only one request at a time.
    func signIn() async -> AppleSignInOutcome
    func cancel()
    func credentialStatus(forUserID userID: String) async -> AppleCredentialStatus
}

public protocol AccountStoring: Sendable {
    /// `nil` = no item. Throws when it cannot be read (never treat that as "signed out").
    func load() async throws -> StoredAccount?
    func save(_ account: StoredAccount) async throws
    /// Deleting an item that does not exist succeeds.
    func delete() async throws
}

public protocol ConnectivityChecking: Sendable {
    func isOnline() async -> Bool
}
```

### App

```swift
@MainActor
@Observable
final class AccountSession {
    private(set) var state: AccountState
    /// "Sua sessão foi encerrada." until dismissed (RN13).
    private(set) var showsEndedNotice: Bool
    var needsEntry: Bool { get }              // !entryDecided, synchronous

    func start() async                        // installID, load, credential check
    func appBecameActive() async              // retries load, checks the credential
    func signIn() async                       // also "Tentar de novo" (L8)
    func continueWithoutAccount()             // cancels a pending request
    func rename(to raw: String) async -> Bool // empty text removes the name
    func signOut() async -> Bool              // false = nothing changed
    func deleteAccount() async -> Bool
    func dismissEndedNotice()
    /// Marks today's first automatic speech; returns the name only for the first one.
    func takeNameForAutomaticSpeech() -> String?
}

struct PlateEnvironment {
    // ... current fields ...
    /// `nil` name = speech as today. Default keeps tests and previews unchanged.
    var takeNameForAutomaticSpeech: () -> String? = { nil }
}
```

Relógio, calendário, `UserDefaults` e as três portas entram pelo `init`.

### Máquina de estados

```mermaid
stateDiagram-v2
    [*] --> loading
    loading --> signedOut: sem item, ou installID diferente
    loading --> signedIn: item válido
    loading --> loading: Keychain ilegível, tenta na próxima ativação
    signedOut --> signingIn: signIn
    signingIn --> signedIn: autorizou e gravou
    signingIn --> signedOut: cancelou, ou continuou sem conta
    signingIn --> failed: offline, apple ou notSaved
    failed --> signingIn: tentar de novo
    failed --> signedOut: continuou sem conta
    signedIn --> signedIn: trocou o nome
    signedIn --> signedOut: saiu, apagou ou credencial revogada
```

| Regra | Comportamento |
|---|---|
| Toque durante `loading` | `signIn()` é aceito. O resultado de uma leitura que chegar depois é descartado. |
| "Continuar sem conta" durante `signingIn` | Marca `entryDecided`, chama `cancel()` e ignora o resultado tardio (cada tentativa tem um número). |
| `notSaved` | A credencial fica em memória; "Tentar de novo" só regrava. "Continuar sem conta" a descarta. |
| Sair e apagar | O Keychain é apagado **primeiro**; memória e contadores mudam só com sucesso. Funciona offline. |
| Falha ao sair ou apagar | A sessão continua e o alerta oferece "Tentar de novo". |
| Revogada, mas o Keychain não apaga | A sessão termina mesmo assim: o `installID` é trocado, o item fica inválido (L5) e a limpeza é repetida na próxima abertura. |
| Depois de apagar | Não há sessão, então a revogação feita em seguida na Apple não gera aviso. |
| A pessoa entrou com outra conta durante a conferência | O resultado só vale se o `userID` ainda for o mesmo. |

Chaves que faltam no design, a criar no catálogo:

| Chave | pt-BR | en |
|---|---|---|
| `login.error.notSaved` | Não consegui guardar sua conta neste iPhone. Tente de novo. | I couldn't save your account on this iPhone. Try again. |
| `account.signOut.failed.title` | Não consegui sair da conta. | I couldn't sign you out. |
| `account.signOut.failed.body` | Nada mudou. Tente de novo. | Nothing changed. Try again. |

### Primeira fala do dia (RN6)

Em `PlateViewModel.showNewResult()`, tudo no mesmo passo da main:

1. Calcula a `SpeechAction`, como hoje.
2. Se for `.none` ("Falar resultado" desligado ou em ligação), para aqui: sem nome e **sem gastar o dia**.
3. Senão, chama `takeNameForAutomaticSpeech()`. Com nome, troca o `spokenText` do resultado pela versão `speech.*.named`.
4. Fala ou anuncia. Legenda, voz e "Ouvir de novo" usam o mesmo `spokenText`, então sempre coincidem.

Recalcular gera um `spokenText` novo, sem nome. "Ouvir de novo" não conta como fala automática. O nome entra como argumento de `String(format:)`, nunca dentro do formato; um nome como "100%" não quebra a frase.

## Concorrência e estado

| Peça | Isolamento | Nota |
|---|---|---|
| Regras do Core | puras | Testadas em Linux |
| `AccountSession`, `AccountPreferences` | `@MainActor` | Estado da tela |
| `KeychainAccountStore` | `actor` | As chamadas do Keychain bloqueiam; ficam fora da main e em fila |
| `AppleIDAuthorizer` | `@MainActor` | Callbacks conforme abaixo |
| `NetworkConnectivity` | função `async` | Lê o primeiro resultado do `NWPathMonitor` e encerra. Só roda depois de uma falha |

**Padrões obrigatórios** (Swift 6.1 no CI):

- Métodos do delegate são `nonisolated`: extraem só valores `Sendable` e voltam com `Task { @MainActor in }`, como no `SpeechService`. Vale tanto se o SDK marcar o protocolo como `@MainActor` (o atual marca) quanto se não marcar.
- O bloco de `getCredentialState` é `@Sendable`. Sem isso, ele herda a main do tipo e pode derrubar o app ao ser chamado de outra fila.
- O aviso de revogação segue o `AudioContextProvider` (`queue: .main` e `assumeIsolated`). O `NotificationObservation`, hoje privado ali, vai para um arquivo próprio.
- `switch` sobre códigos da Apple usa `default` ou `@unknown default` e nenhum caso posterior ao iOS 18.0.
- **`@MainActor` em todo auxiliar de `#Preview` e em toda suíte que chama método de View.** A falta disso já quebrou o CI.

**Performance:** a abertura só ganha uma leitura de `UserDefaults`. Keychain e Apple são consultados depois do primeiro quadro. O pedido de câmera espera a transição: a `CameraScreen` ganha `startDelay` (padrão zero).

## Dependências

| Item | Mudança | PR |
|---|---|---|
| SDK externo | Nenhum | — |
| Permissões do Info.plist | Nenhuma. Só a entrada da flag, `FFLogin` | 1f |
| Entitlement `com.apple.developer.applesignin` = `[Default]` | Novo, por configuração | 1c |
| `PrivacyInfo.xcprivacy` | **Sem mudança.** O manifesto lista [APIs com motivo obrigatório](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api); Keychain, Sign in with Apple e `NWPathMonitor` não estão nela. As chaves novas de `UserDefaults` já têm `CA92.1`. Nada é coletado. `InfoPlistTests` continua conferindo | 1m confere |
| Rótulo da App Store | "Dados não coletados" continua. Conferir antes do envio | 1m |

### Assinatura e entitlement

**O que a Apple diz** ([Supported capabilities, iOS](https://developer.apple.com/help/account/reference/supported-capabilities-ios/), conferido em 27/12/2026):

| Capability | Programa pago (ADP) | Enterprise | Conta gratuita |
|---|---|---|---|
| **Sign in with Apple** | Sim | **Não** | **Não** |
| HealthKit | Sim | Sim | Sim |

**Impacto se o entitlement entrasse nas três configurações:**

- **Conta gratuita:** o build em aparelho falha ao assinar, mesmo com a flag desligada, porque o perfil não pode conter esse entitlement. Hoje funciona, já que o HealthKit é permitido.
- **Conta paga, App ID sem a capability:** com assinatura automática, o Xcode costuma habilitar a capability e renovar o perfil sozinho. Com perfil manual, o build ou o archive falha até a capability ser ligada e o perfil regenerado.
- **Simulador e CI:** não usam perfil, então não são afetados.

**Solução (L11):** dois arquivos versionados, escolhidos por variável.

| Build | Arquivo | Resultado |
|---|---|---|
| Dev, simulador | `App/PratoSignIn.entitlements` (HealthKit + Sign in with Apple) | Login pronto para testar |
| Dev, aparelho | `App/Prato.entitlements` (só HealthKit, como hoje) | **Nada muda na assinatura atual** |
| Dev, aparelho, com a linha local | `App/PratoSignIn.entitlements` | Login real |
| QA e Prod | `App/Prato.entitlements` | Archive como hoje |

```
// Config/Base.xcconfig, before the #include? of Local.xcconfig
APP_ENTITLEMENTS = App/Prato.entitlements

// Config/Dev.xcconfig
APP_ENTITLEMENTS[sdk=iphonesimulator*] = App/PratoSignIn.entitlements

// Config/Local.xcconfig (git-ignored), only after the capability is on for the Dev App ID
APP_ENTITLEMENTS[config=Dev] = App/PratoSignIn.entitlements
```

No `project.yml`, sai o bloco `entitlements:` do target `Prato` e entra `CODE_SIGN_ENTITLEMENTS: $(APP_ENTITLEMENTS)` nos `settings` do mesmo target. Os dois passos são necessários:

- Com o bloco presente, o XcodeGen 2.49 grava o caminho fixo e **ignora** a variável.
- Definir `CODE_SIGN_ENTITLEMENTS` direto no `.xcconfig` passaria o entitlement também aos targets de teste.

`App/Prato.entitlements` deixa de ser gerado e sai do `.gitignore` (já estava versionado, apesar de ignorado).

**Sem o entitlement em aparelho,** o app abre e funciona. Tocar no botão da Apple deve cair no aviso de falha (foi o que ocorreu no simulador sem assinatura), e "Continuar sem conta" segue valendo.

**Ligar em QA e Prod depois:** habilitar a capability no App ID, regenerar o perfil e, **no mesmo PR**, mudar `FF_LOGIN` e `APP_ENTITLEMENTS` do ambiente. Um teste impede flag ligada sem o entitlement. O binário também não carrega capability sem uso.

### Ações manuais do usuário

| # | Ação | Quando |
|---|---|---|
| A1 | Confirmar que a conta é paga; ligar "Sign in with Apple" no App ID de Dev; pôr a linha no `Local.xcconfig`; rodar `xcodegen generate` | Antes do teste em aparelho de 1c. **Não bloqueia código nem merge** |
| A2 | Mesma capability nos App IDs de QA e Prod, com perfis novos | Antes de ligar a flag em cada um |
| A3 | Publicar a política de privacidade com o texto novo | Antes do TestFlight externo com a flag ligada |

### Privacidade e revisão da App Store

Textos prontos para o PR 1m:

- **Política, item 1:** "A conta é opcional. O nome e o identificador que a Apple entrega ficam só no iPhone. O Prato não tem servidor nem SDK de terceiros. Para apagar: Ajustes > Conta > Apagar conta."
- **Nota ao revisor:** "Sign in with Apple is optional; the app works fully without it. There is no server: the name and the Apple user identifier are stored only in the device Keychain. To delete the account: Today > Settings > Account > Delete Account. Because no token ever leaves the device, the app then shows how to stop using Sign in with Apple in the Apple Account settings."

## Feature flags

| Flag | Dev / QA / Prod | Lida em | Desligada |
|---|---|---|---|
| `FF_LOGIN` → `FFLogin` → `FeatureFlags.login` | YES / NO / NO | `AppComposition`, uma vez | `AccountSession` é `nil`: abre na câmera, sem seção Conta, sem Keychain, fala igual à atual |

**Testes e previews existentes:**

- **AppTests:** `AppRouter` ganha `account: AccountSession? = nil`. Sem ele, a primeira tela é `.camera` e os testes atuais não mudam. `PlateEnvironment` tem padrão `{ nil }`.
- **UITests:** `MainFlowScreenshots` passa `-account.entryDecided YES` nos `launchArguments`. O iOS lê esse argumento como `UserDefaults`, então não há código de teste no app. Para fotografar a entrada: `NO`.
- **Previews:** nenhuma usa `RootView`. As novas recebem valores prontos, sem Keychain nem Apple.
- **`FeatureFlagsTests` e `InfoPlistTests`:** ganham a flag no PR 1f.

## Quebra técnica por fatia

Tamanho: P até ~150 linhas, M até ~300 (sem contar o catálogo de textos). Todo PR segue TDD e deixa `develop` lançável: até o 1f nada aparece no app, e depois tudo fica atrás da flag. A fala (1e) entra **antes** de qualquer texto que prometa o nome (1f e 1j).

### Primeira entrega (fatias 1 e 3)

| PR | Tarefa | Arquivos | Tam. | Testes | Aceite |
|---|---|---|---|---|---|
| **1a** | Domínio, regras e portas | `Core/Account/*` | P | Linux: `DisplayName` (espaços, emoji, 30 caracteres, controle, vazio); `NamedSpeechPolicy` (23:59 e 00:01, troca de fuso, sem data); `CredentialPolicy` (tabela completa) | Core verde em Linux; nenhum framework da Apple |
| **1b** | Keychain, preferências e conectividade | `KeychainAccountStore`, `AccountPreferences`, `NetworkConnectivity` | M | Atributos da consulta (não sincroniza, ThisDeviceOnly); mapa de `OSStatus`; preferências com `TestDefaults`. Integração real só local, com variável de ambiente | Gravar, regravar, ler e apagar no simulador assinado; apagar sem item dá sucesso |
| **1c** | Pedido à Apple, botão e entitlements por configuração | `AppleIDAuthorizer`, `AppleSignInButton`, `App/PratoSignIn.entitlements`, `project.yml`, `Config/*`, `.gitignore` | M | Mapa de erro → resultado; teste que lê os `.xcconfig` e `.entitlements`: flag ligada em QA ou Prod exige o arquivo com login, e os dois arquivos têm HealthKit | `-showBuildSettings` igual à tabela de assinatura; Dev em aparelho assina como antes |
| **1d** | `AccountSession` e máquina de estados | `AccountSession`, `AppTests/Support/AccountFakes` | M | Todas as transições e corridas; reinstalação; Keychain ilegível; `notSaved` regrava sem novo pedido; falha ao sair e ao apagar | Cenários 5 a 8, 10, 12 e 17 no nível da sessão |
| **1e** | Fala com o nome | `SpokenText`, `PlateEnvironment`, `PlateViewModel`, catálogo | P | Com peso e só foto; segunda fala; repetir; recalcular; fala desligada; ligação; VoiceOver; nome "100%" | Cenário 4. Sem sessão, os testes atuais passam sem mudança |
| **1f** | Flag, composição e Ajustes > Conta: entrar e sair | `FeatureFlags`, `Config/*`, `project.yml`, `AppComposition`, `RootView`, `SettingsSheet`, `AccountSection`, catálogo | M | `FeatureFlagsTests`, `InfoPlistTests`, modelo da seção por estado; flag desligada sem seção | Cenários 9, 10, 11 e 19 (Ajustes) |
| **1g** | Apagar conta e o passo na Apple | `AccountSection`, `AccountDeletedSheet`, token `destructive`, catálogo | M | Confirmar, cancelar, falha; `PaletteAccessibilityTests` | Cenários 12 e 13; offline |
| **1h** | Escolher como ser chamado (fatia 3) | `AccountSection`, catálogo | P | Trocar, limpar, cancelar, falha mantém o nome anterior | Cenários 20 a 24 |
| **1i** | `PlateMark` e `CutleryShape` | `DesignSystem/Components/*` | P | Geometria em Linux: arco de 80%, traço de 7,8%; previews normal e Reduzir Movimento | Igual ao ícone. **Pode ir em paralelo desde o início** |
| **1j** | Tela de entrada e rota | `LoginScreen`, `LoginErrorNotice`, `AppRouter`, `RootView`, `UITests/MainFlowScreenshots`, catálogo | M | Rota inicial (nunca decidiu, decidiu, flag desligada); textos; modelo por estado; previews no SE e em AX3 | Cenários 1 a 3, 5 a 7, 17, 18 e 19 |
| **1k** | Animação: anel fecha e vira obturador | `LoginScreen`, `RootView`, `CameraScreen` (`startDelay`) | M | Tempos como valores puros; Reduzir Movimento; `startDelay` padrão zero | "Continuar sem conta" chega à câmera em menos de 1 s; o pedido de câmera não cobre a transição |
| **1l** | Acesso revogado | `AccountSession`, `AccountEndedBanner`, `NotificationObservation`, `RootView`, `SettingsSheet`, catálogo | M | `.revoked`, `.notFound` e sem rede, na abertura e pelo aviso; ordem com o cartão do Saúde; não aparece durante a fala | Cenários 8 e 16 |
| **1m** | Diagnóstico, aceite e textos | `DiagnosticsSection`, `AppTests/Account/*AcceptanceTests`, documentos do produto, `04-dev.md` | M | 7 contadores; um teste `.acceptance` por cenário; `isVisible` com a flag nova | 22 cenários com teste ou item da lista em aparelho; política e nota ao revisor atualizadas |

Ordem: 1a → 1b → 1c → 1d → 1e → 1f → 1g → 1h → 1i → 1j → 1k → 1l → 1m.

### Segunda entrega (fatia 2, antes da App Store)

| PR | Tarefa | Arquivos | Tam. | Testes | Aceite |
|---|---|---|---|---|---|
| **2a** | Apagar todas as refeições e enfileirar o Saúde | `MealRepository.deleteAll()`, `SwiftDataMealRepository`, `HealthSyncCoordinator`, `HealthSyncPreferences` | M | Tudo ou nada; itens e miniaturas somem; só refeições `synced` ou `pending` entram na fila; janela de desfazer aberta | Cenários 14 e 15 com fakes |
| **2b** | Segunda opção na confirmação | `AccountSection`, `AccountDeletedSheet`, `AccountSession`, `TodayViewModel`, `AppRouter`, catálogo | M | Falha em cada passo; total da câmera e Hoje zerados | Cenários 14 e 15 |

**Ordem segura da fatia 2:**

1. Encerrar a janela de desfazer.
2. Apagar a conta do Keychain, com cópia em memória.
3. Pôr os ids na fila do Saúde.
4. Apagar as refeições em uma única gravação.
5. Se o passo 4 falhar, regravar a conta e tirar os ids da fila.
6. Esvaziar a fila.

A conta vai primeiro porque pode ser refeita; as refeições, não.

**Lacuna da fatia 2:** sem permissão no Saúde, a fila atual descarta o pedido, e "tento de novo depois" seria falso. O PR 2b precisa de um texto próprio para "continua no Apple Saúde".

## Riscos e mitigação

| Área | Risco | Prob. / Impacto | Mitigação |
|---|---|---|---|
| App Review | Exclusão sem revogar o token. A Apple [orienta usar a API de revogação](https://developer.apple.com/documentation/technotes/tn3194-handling-account-deletions-and-revoking-tokens-for-sign-in-with-apple), que exige servidor | Média / Alto | Caminho manual na tela, nota ao revisor e fatia 2 antes do envio. Se reprovar: serviço mínimo de revogação ou tirar o login. É decisão do usuário |
| App Review | Login na abertura sem função que dependa dele (5.1.1(v)) | Baixa / Médio | Sempre opcional; um toque para pular |
| Assinatura | Conta ou App ID sem suporte | Média / Alto | L11: o padrão em aparelho não muda; ligação por ambiente |
| Dados | O nome só vem uma vez | Alta / Médio | L8 e PR 1h |
| Plataforma | Em aparelho, a revogação pode chegar como `.notFound`, sem o aviso com o app fechado; a sessão continuaria | Média / Baixo | Conferir em aparelho no 1l. Se ocorrer, rever a L7. O dano é só o nome continuar local |
| CI | O Keychain responde `-34018` sem assinatura | Certa / Baixo | Teste real só local; no CI, fake e tradução de status |
| CI | Diferença entre o SDK local (Xcode 27) e o 16.4 | Média / Médio | Padrões de concorrência acima; o CI é a referência |
| Dados | Trocar o time de assinatura pode tornar o item do Keychain ilegível | Baixa / Baixo | A pessoa entra de novo; refeições intactas |
| Privacidade / LGPD | O nome é dado pessoal | Baixa / Médio | Só no Keychain; nunca em log, contador, teste real ou captura; apagável no app |
| Animação | O anel virar obturador fica instável entre as duas telas | Média / Baixo | PR 1k separado; o plano B é o fade do Reduzir Movimento |

## Débitos técnicos

**Existentes**
- `docs/adr/` e `docs/TESTING.md` são citados, mas não existem.
- Os UITests não rodam no CI; a entrada é coberta por testes de estado e captura local.
- `SystemCapabilities` do HealthKit no `project.yml` é redundante com o entitlement; fica como está.

**Novos, aceitos**
- Revogação manual na Apple (sem servidor).
- Dois arquivos de entitlement até o login chegar a Prod; depois volta a ser um.
- `AccountEndedBanner` repete parte do `HealthBackfillBanner`; extrair só se surgir um terceiro cartão.
- Se a flag for desligada depois de alguém entrar, o item fica parado no Keychain, sem uso. Se a feature for abandonada, um PR final precisa apagá-lo.
- Restaurar o backup em outro iPhone leva as preferências, mas não o Keychain: a pessoa fica sem sessão e sem ver a entrada; entra por Ajustes.

## Estratégia de testes

| Nível | Cobre | Onde roda |
|---|---|---|
| Core | Nome, dia, credencial | Linux e macOS, no CI |
| `AccountSession` com fakes | Transições, corridas, falhas, reinstalação | CI |
| Prato | Fala com e sem nome | CI |
| Telas | Modelo por estado, textos em pt-BR e en, previews | CI (modelo); previews à mão |
| Keychain real | Ciclo completo | Local, build assinado (como `HealthKitIntegrationTests`) |
| UITests | Fluxo principal e captura da entrada | Local |

| O que testar | Simulador | Só em aparelho |
|---|---|---|
| Layout, continuar sem conta, estados com fake, Dynamic Type | Sim | — |
| Keychain e reinstalação | Sim, build assinado localmente | Repetir uma vez |
| iPhone sem Conta Apple | Sim: o sistema mostra o próprio alerta | — |
| Login real, com e sem nome | Possível com uma Conta Apple no simulador; não testado | **Sim, é a referência** |
| Assinatura, capability e perfil | Não | **Sim** |
| Revogar na Conta Apple, com o app aberto e fechado | Não confiável | **Sim** |
| Sem rede no meio do login, Face ID, haptic, voz, silencioso | Não confiável | **Sim** |
| Backup em outro iPhone | Não | **Sim** |

**Cenários por camada:** 1 a 3 e 17 a 19 na rota e na entrada; 4 no prato; 5 a 8, 10, 12, 13 e 16 na sessão; 9 e 11 com o repositório em memória; 14 e 15 na fatia 2; 20 a 24 na sessão e na seção Conta.

**O que o experimento mostrou** (projeto descartável, fora do repositório, Xcode 27, simulador iOS 26.5, já apagado):

- O código do botão, do delegate e do Keychain compila em Swift 6 com concorrência completa. **Não foi testado no Xcode 16.4.**
- A seleção de entitlements dá o resultado da tabela de assinatura, para simulador e aparelho. A assinatura em si não foi testada.
- O Keychain funciona no build assinado do simulador e responde `-34018` com `CODE_SIGNING_ALLOWED=NO`.
- O item do Keychain sobreviveu a desinstalar e reinstalar.
- Sem Conta Apple, `getCredentialState` devolve `.notFound` com erro.
- `-account.entryDecided YES` é lido como `UserDefaults`.

## Premissas

- **[PREMISSA]** Existe uma conta paga do Apple Developer Program. Sem ela, o login não funciona em aparelho nem chega à loja.
- **[PREMISSA]** O `givenName` da Apple é o "primeiro nome" do PRD.
- **[PREMISSA]** 30 caracteres bastam para um nome ou apelido.
- **[PREMISSA]** Mudar o nome depois da primeira fala do dia vale a partir do dia seguinte.

## Perguntas em aberto

Nenhuma é bloqueante para o Pilar 4.

1. **Quem entra no meio do dia, depois de já ter ouvido um resultado, só ouve o nome amanhã.** É o texto do PRD. Para a pessoa ouvir logo no primeiro prato depois de entrar, bastaria zerar a marca do dia no login. Recomendo decidir no teste em aparelho do 1f.
2. **A revogação manual será aceita pela App Store?** Só o envio responde. Decidir antes se o plano B é um serviço mínimo ou retirar o login.
3. **Quando ligar em QA e Prod?** Continua a sugestão do PRD: depois da primeira promoção pendente.
4. As decisões reversíveis (a) e (b) ficam?
