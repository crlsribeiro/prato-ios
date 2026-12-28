# Login — Desenvolvimento

> Slug: `login` · Pilar 4 (Desenvolvimento & Qualidade Contínua) · Base: [03-arquitetura.md](03-arquitetura.md) (PR #63), [02-design.md](02-design.md) (PR #62), [01-prd.md](01-prd.md) (PR #61)

Uma entrada por PR da [quebra técnica](03-arquitetura.md#quebra-técnica-por-fatia). Cada PR = uma branch = um squash em `develop`, só com todos os checks verdes. A flag `login` nasce no 1f, **ligada só em Dev**.

## Checklist em aparelho

O CI não assina o app e o simulador não prova o login real. Nenhum item foi validado ainda. Antes: ação A1 da arquitetura (capability no App ID de Dev e a linha no `Config/Local.xcconfig`).

- [ ] **L1.** Sem a linha local, o Prato-Dev assina e abre em aparelho como antes; tocar em "Iniciar sessão com a Apple" cai no aviso de falha.
- [ ] **L2.** Com a linha local, login real com nome; Ajustes > Conta mostra o primeiro nome.
- [ ] **L3.** Sair e entrar de novo: a Apple não manda o nome, e a linha mostra "Conta Apple".
- [ ] **L4.** Modo avião no meio do login: aviso "Sem internet para iniciar a sessão."
- [ ] **L5.** Primeiro prato do dia falado com o nome; o segundo, sem. Repetir com VoiceOver, com fone e no silencioso.
- [ ] **L6.** Apagar o app e instalar de novo: começa sem sessão.
- [ ] **L7.** Fechar e abrir o app (e reiniciar o iPhone): a sessão continua, também sem internet.

## 2026-12-27 — Fatia 1 / PR 1a (domínio, regras e portas)

- **Branch / PR:** `feat/login-domain-and-ports` · PR #64
- **O que foi feito:** `Core/Account`, só Foundation (compila em Linux):
  - `DisplayName`: apara, junta espaços e quebras de linha, tira caracteres de controle, corta em 30 caracteres visíveis; vazio = `nil`.
  - `StoredAccount`, `Account`, `AccountState`, `LoginFailure`, `LoginCounters`.
  - `CredentialPolicy` (L7) e `NamedSpeechPolicy` (primeira fala do dia local).
  - Portas `AppleIDAuthorizing`, `AccountStoring` e `ConnectivityChecking`.
- **Arquivos:** `Packages/Core/Sources/Core/Account/*`, `Packages/Core/Tests/CoreTests/Account/*`.
- **Testes (critério coberto):** `DisplayNameTests` (RN17: espaços, emoji, 30 caracteres, controle, vazio), `NamedSpeechPolicyTests` (RN6: 23:59 e 00:01, troca de fuso, sem data), `CredentialPolicyTests` (RN13: tabela completa), `StoredAccountTests`.
- **Resultado:** Core 122 testes em 21 suítes e DesignSystem 56 em 11, todos passando; `swiftlint lint --strict` sem violações.
- **Desvios do plano:** um nome só com caracteres invisíveis (espaço de largura zero) também conta como vazio, senão a fala teria um nome mudo.
- **Débitos criados:** nenhum.
- **Pendências:** 1b (Keychain, preferências e conectividade).

## 2026-12-27 — Fatia 1 / PR 1b (Keychain, preferências e conectividade)

- **Branch / PR:** `feat/login-keychain-and-preferences` · PR #65
- **O que foi feito:**
  - `KeychainAccountStore` (`actor`): um item só, em JSON, `WhenUnlockedThisDeviceOnly` e sem sincronizar (L4). Gravar tenta atualizar e, sem item, cria. Apagar o que não existe dá sucesso.
  - `AccountPreferences`: `account.*` em `UserDefaults` (`installID`, `entryDecided`, `lastAutomaticSpeechAt` e 7 contadores). Nunca o nome nem o identificador.
  - `NetworkConnectivity`: lê a primeira resposta do `NWPathMonitor` e encerra.
- **Arquivos:** `App/Sources/Services/Account/*`, `AppTests/Account/*`. Nada disso é usado pelo app ainda.
- **Testes (critério coberto):** `KeychainAccountStoreTests` (RN4: atributos da consulta, mapa de `OSStatus`), `AccountPreferencesTests` (RN2, RN14, contadores), `KeychainIntegrationTests` (só local, com `TEST_RUNNER_PRATO_KEYCHAIN_IT=1`).
- **Resultado:** app com 327 testes em 56 suítes, todos passando. A integração com o Keychain real passou no simulador (iOS 26.5, build assinado localmente): gravar, regravar, ler e apagar.
- **Desvios do plano:** um item com conteúdo que não dá para decodificar conta como "sem item"; se fosse erro, a sessão ficaria em `loading` para sempre.
- **Débitos criados:** nenhum. `NetworkConnectivity` não tem teste automático: depende da rede real.
- **Pendências:** 1c (pedido à Apple, botão e entitlements).
