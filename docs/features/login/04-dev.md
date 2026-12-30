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
- [ ] **L8.** Apagar a conta em modo avião e seguir os três passos na Conta Apple: os nomes das telas dos Ajustes batem com o texto, e entrar de novo pede o nome outra vez.
- [ ] **L9.** Primeira abertura em aparelho, nos dois caminhos: o anel vira o obturador, o haptic vem com o anel fechado e o pedido da câmera só aparece depois. Repetir com Reduzir Movimento.
- [ ] **L10.** Remover o Prato na Conta Apple com o app aberto e com o app fechado: a sessão termina com o cartão e as refeições ficam. Anotar se a resposta da Apple vem como `revoked` ou `notFound`.
- [ ] **L11.** Entrada, "Olá, Ana", falha, conta apagada e cartão de sessão encerrada com VoiceOver: ordem da leitura, anúncios e foco; a câmera só abre depois do anúncio.
- [ ] **L12.** Com refeições gravadas no Apple Saúde real, apagar conta e refeições: as do Prato somem do app Saúde e os dados de outros apps ficam. Repetir com a permissão desligada em Ajustes > Saúde.
- [ ] **L13.** Confirmação com dois botões e tela final com VoiceOver e com o maior tamanho de texto: o texto inteiro é alcançado antes dos botões, e a linha do Apple Saúde é anunciada quando muda.
- [ ] **L14.** Com login real, sair: Ajustes fecha e a entrada aparece na hora. Fechar e reabrir: continua nela. Entrar de novo pela entrada.

## 2026-12-27 — Fatia 1 / PR 1a (domínio, regras e portas)

- **Branch / PR:** `feat/login-domain-and-ports` · PR #64 · CI verde · mergeado (squash)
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

- **Branch / PR:** `feat/login-keychain-and-preferences` · PR #65 · CI verde na segunda execução (na primeira, o GitHub não achou máquina macOS livre; nada mudou no código) · mergeado (squash)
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

## 2026-12-27 — Fatia 1 / PR 1c (pedido à Apple, botão e entitlements por configuração)

- **Branch / PR:** `feat/login-apple-request` · PR #66 · CI verde · mergeado (squash)
- **O que foi feito:**
  - `AppleIDAuthorizer`: abre a folha do sistema pedindo só o nome, um pedido por vez. `cancel()` responde na hora e o resultado atrasado do sistema é ignorado. Os tokens não são lidos.
  - `AppleSignInButton`: botão oficial, branco, em cápsula, com largura até 375 pt. Só chama uma ação; `.disabled` para os toques sem mudar a aparência.
  - Entitlements por configuração e SDK (L11): `App/PratoSignIn.entitlements` novo, `APP_ENTITLEMENTS` nos `.xcconfig` e `CODE_SIGN_ENTITLEMENTS: $(APP_ENTITLEMENTS)` no `project.yml`. `App/Prato.entitlements` deixa de ser gerado e sai do `.gitignore`.
- **Conferido com `-showBuildSettings`:**

  | Build | Entitlements |
  |---|---|
  | Dev, simulador | `App/PratoSignIn.entitlements` |
  | Dev, aparelho | `App/Prato.entitlements` (como antes) |
  | Dev, aparelho, com a linha no `Local.xcconfig` | `App/PratoSignIn.entitlements` |
  | QA e Prod, simulador e aparelho | `App/Prato.entitlements` (como antes) |

- **Testes (critério coberto):** `AppleIDAuthorizerTests` (RN7, RN8 e RN13: erro → resultado, estado → situação), `SigningConfigurationTests` (tabela acima; flag ligada em QA ou Prod exige o arquivo com login; os dois arquivos têm HealthKit).
- **Resultado:** app com 337 testes em 58 suítes, todos passando; lint limpo.
- **Desvios do plano:**
  - A Apple documenta que `.notFound` sempre vem com erro. Por isso, erro não vira "não verificável" nesse caso (senão a revogação pelo aviso nunca encerraria a sessão). Já `.revoked` **com** erro não encerra.
  - Quem mostra a folha é um objeto à parte (`SheetPresenter`), com a janela já encontrada; sem janela, o pedido falha em vez de abrir em uma janela vazia.
- **Débitos criados:** dois arquivos de entitlement até o login chegar a Prod (previsto na arquitetura).
- **Pendências:** ação A1 do usuário para o login real em aparelho; 1d (sessão).

## 2026-12-27 — Fatia 1 / PR 1d (`AccountSession` e máquina de estados)

- **Branch / PR:** `feat/login-account-session` · PR #67 · CI verde · mergeado (squash)
- **O que foi feito:** `AccountSession` (`@MainActor`, `@Observable`), com as três portas, preferências, relógio e calendário pelo `init`:
  - Entrar, cancelar, falhar (`offline`, `apple`, `notSaved`), tentar de novo e continuar sem conta. Cada tentativa tem um número; a resposta de uma tentativa abandonada é ignorada.
  - Abertura: lê o Keychain, descarta item de outra instalação (RN14) e confere a credencial. Keychain ilegível continua em `loading` e tenta na próxima ativação.
  - Sair, apagar, trocar o nome e a primeira fala do dia. O Keychain é apagado antes de a sessão mudar.
- **Arquivos:** `App/Sources/Services/Account/AccountSession.swift`, `AppTests/Account/AccountSession{SignIn,Launch,Manage}Tests.swift`, `AppTests/Support/AccountFakes.swift`. Nada disso é usado pelo app ainda.
- **Testes (critério coberto, no nível da sessão):** cenários 1, 2, 5, 6, 7, 8, 10, 12 e 17 e a regra do cenário 4 com a tag `acceptance`; mais corridas (segundo toque, desistir durante o pedido e durante a gravação, leitura atrasada, conferência de outra conta), `notSaved` sem novo pedido à Apple, falha ao sair e ao apagar, revogação com Keychain que não apaga.
- **Resultado:** app com 371 testes em 61 suítes, todos passando; lint limpo.
- **Desvios do plano:**
  - Limpezas do Keychain (item antigo, revogação, desistência durante a gravação) rodam em uma tarefa que o próximo login espera. Sem isso, uma limpeza atrasada poderia apagar a conta nova.
  - Uma sessão válida encontrada na abertura também marca a entrada como decidida (app encerrado entre gravar a conta e gravar a decisão).
  - A conferência de credencial na abertura já entra aqui; o aviso do sistema e o cartão na tela continuam no 1l.
- **Débitos criados:** nenhum.
- **Pendências:** 1e (fala com o nome).

## 2026-12-27 — Fatia 1 / PR 1e (fala com o nome)

- **Branch / PR:** `feat/login-named-speech` · PR #68 · CI verde · mergeado (squash)
- **O que foi feito:** a primeira fala automática do dia pode começar pelo nome (RN6):
  - `SpokenText.make(_:name:)` com `speech.weighed.named` e `speech.photo.named` (pt-BR e en). O nome entra como argumento, nunca no formato.
  - `PlateEnvironment.takeNameForAutomaticSpeech`, com padrão `{ nil }`: sem sessão, a fala é a de hoje.
  - `PlateViewModel` decide primeiro **se** vai falar; só então pede o nome. Voz, legenda, VoiceOver e "Ouvir de novo" usam o mesmo texto.
- **Arquivos:** `App/Sources/Features/Plate/{SpokenText,PlateEnvironment,PlateViewModel}.swift`, `App/Resources/Localizable.xcstrings`, `AppTests/Plate/PlateNamedSpeechTests.swift`, `AppTests/Plate/SpokenTextTests.swift`, `AppTests/Support/PlateFakes.swift`. O app ainda não liga a sessão ao prato.
- **Testes (critério coberto):** cenário 4 com a sessão real (tag `acceptance`); com peso e só foto, segunda fala, repetir, recalcular, completar com peso, fala desligada, em ligação, VoiceOver, erro de cálculo e nomes como "100%" e "%@ %d".
- **Resultado:** app com 384 testes em 62 suítes, todos passando; os testes de prato que já existiam não mudaram. Lint limpo.
- **Desvios do plano:** nenhum.
- **Débitos criados:** nenhum.
- **Pendências:** 1f (flag, composição e Ajustes > Conta).

## 2026-12-27 — Fatia 1 / PR 1f (flag, composição e Ajustes > Conta)

- **Branch / PR:** `feat/login-settings-account` · PR #69 · CI verde · mergeado (squash)
- **O que foi feito:**
  - Flag `login` (`FF_LOGIN` → `FFLogin`): Dev `YES`, QA e Prod `NO`. Desligada, `AccountSession` é `nil`: sem seção Conta, sem Keychain e com a fala de hoje.
  - `AppComposition` cria a sessão e a liga à fala do prato; `RootView` a inicia depois do primeiro quadro e a confere na volta do segundo plano.
  - Ajustes > Conta: botão oficial, "Iniciando sessão…", falhas com "Tentar de novo", linha da pessoa com o anel fechado e "Sair" com confirmação e aviso de falha. Ao entrar por ali, o anel se fecha, com haptic e foco do VoiceOver na linha.
- **Arquivos:** `FeatureFlags`, `AppComposition`, `RootView`, `SettingsSheet`, `AccountSection` (novo), `Localizable.xcstrings`, `project.yml`, `Config/*`; `AccountSectionTests`, `AccountWiringTests`, `FeatureFlagsTests`, `InfoPlistTests`, `SigningConfigurationTests`.
- **Testes (critério coberto):** cenários 9, 11 e 19 com a tag `acceptance` (o 10 já está na sessão); modelo da seção por estado; textos em pt-BR e en; flag por ambiente.
- **Resultado:** app com 395 testes em 64 suítes, todos passando; lint limpo; QA e Prod compilam com `FFLogin = NO`.
- **Conferido no simulador** (iPhone 17, iOS 26.5, build assinado localmente, com um roteiro de UI descartável; [imagens](screenshots/)):
  - Sem sessão, no texto padrão e no maior tamanho.
  - Tocar no botão sem Conta Apple no iPhone: "Iniciando sessão…", alerta do sistema e, ao fechar, o aviso de falha com "Tentar de novo".
  - Com uma conta gravada por teste no Keychain real: "Ana" e "Conta Apple", sair com confirmação e continuar fora ao reabrir.
  - Desinstalar e instalar com a conta ainda no Keychain: volta sem sessão.
  - Primeiro prato do dia com a legenda "Ana, cerca de 590 calorias…" e o segundo, depois de reabrir o app, sem o nome.
- **Não conferido:** login real com autorização da Apple, voz, haptic e VoiceOver em aparelho (checklist no topo).
- **Desvios do plano:**
  - Sem nome, o rodapé é o mesmo de quem tem nome. O texto do design manda usar "Como chamar você", que só existe no 1h; `account.footer.noName` entra junto com ele.
  - "Iniciando sessão…" e a falha ficam em um cartão próprio, logo abaixo do botão: colados na cápsula, perdiam os cantos de cima.
  - A sessão chega a Ajustes por `SettingsInfo.account`, sem mudar a `TodayScreen`.
- **Débitos criados:**
  - `AccountRing` desenha o anel de 44 pt; trocar por `PlateMark` quando ele existir (1i).
  - Com a flag ligada em Dev, ainda **não dá para apagar a conta** pelo app, só sair. A flag não pode ir para QA nem Prod antes do 1g.
- **Pendências:** 1g (apagar conta e o passo na Apple).

## 2026-12-27 — Fatia 1 / PR 1g (apagar conta e o passo na Apple)

- **Branch / PR:** `feat/login-delete-account` · PR #70 · CI verde · mergeado (squash)
- **O que foi feito:**
  - Ajustes > Conta > "Apagar conta", com confirmação, aviso "Nada foi apagado" e "Tentar de novo" (RN11).
  - `AccountDeletedSheet`: três passos para parar de usar o Prato na Conta Apple, "Entendi" e "Abrir account.apple.com". O texto nunca diz que o acesso foi revogado (RN12).
  - `AccountDeletion`: os passos do pedido, guardados em Ajustes, porque as linhas da conta somem assim que ela é apagada.
  - Cor `destructive` `#FF6961` na paleta.
- **Arquivos:** `AccountDeletion`, `AccountDeleteButton` e `AccountDeletedSheet` (novos), `AccountSection`, `SettingsSheet`, `PratoPalette`, `PratoColor`, `Localizable.xcstrings`; `AccountDeletionTests`, `PaletteAccessibilityTests`.
- **Testes (critério coberto):** cenários 12 (sem internet) e 13 com a tag `acceptance`; falha e nova tentativa; confirmação dupla; contraste sobre a célula `#2C2C2E`; textos em pt-BR e en.
- **Resultado:** app com 401 testes em 65 suítes e DesignSystem com 57 em 11, todos passando; lint limpo.
- **Conferido no simulador** (iPhone 17, iOS 26.5; login e falha do Keychain simulados por um build descartável): confirmação, falha, conta apagada e a volta a "Sem sessão", no texto padrão e no maior tamanho.
- **Desvios do plano:** no iOS 26 a confirmação do sistema é um balão, sem o botão "Cancelar"; tocar fora desiste.
- **Débitos criados:** nenhum.
- **Pendências:** 1h (escolher como ser chamado).

## 2026-12-27 — Fatia 3 / PR 1h (escolher como ser chamado)

- **Branch / PR:** `feat/login-choose-name` · PR #71 · CI verde · mergeado (squash)
- **O que foi feito:**
  - Ajustes > Conta > "Como chamar você": alerta do sistema com um campo, "Salvar" e "Cancelar" (RN17). Se não der para guardar, o nome anterior continua e o aviso oferece "Tentar de novo", com o texto já digitado.
  - Sem nome, o rodapé passa a dizer onde escolher um (`account.footer.noName`, a pendência do 1f).
- **Arquivos:** `AccountNameEditor` e `AccountNameButton` (novos), `AccountSection`, `Localizable.xcstrings`; `AccountNameEditorTests`, `AccountSectionTests`.
- **Testes (critério coberto):** cenários 20 a 24 com a tag `acceptance`; rodapé sem nome; textos em pt-BR e en.
- **Resultado:** app com 407 testes em 66 suítes, todos passando; lint limpo.
- **Conferido no simulador** (iPhone 17, iOS 26.5; login e falha do Keychain simulados por um build descartável): sem nome, digitar "  Aninha " e ver "Aninha", falha com nova tentativa, desistir, e o alerta no maior tamanho de texto.
- **Desvios do plano:** nenhum.
- **Débitos criados:** nenhum.
- **Pendências:** 1i (`PlateMark` e `CutleryShape`).

## 2026-12-27 — Fatia 1 / PR 1i (`PlateMark` e `CutleryShape`)

- **Branch / PR:** `feat/login-plate-mark` · PR #72 · CI verde · mergeado (squash)
- **O que foi feito:**
  - `PlateMark` no DesignSystem: o anel do ícone, com `progress` e rotação animáveis e qualquer conteúdo no centro. Decorativo, oculto do VoiceOver.
  - `CutleryShape` e `PlateCutlery`: garfo e faca do ícone em vetor.
  - `PlateMarkGeometry`: as proporções (arco de 80%, traço de 60/772 do diâmetro), só Swift, testadas também em Linux.
  - `AccountRing`, em Ajustes, passa a usar `PlateMark` (débito do 1f quitado).
- **Arquivos:** `DesignSystem/Components/{PlateMark,PlateMarkGeometry,CutleryShape}.swift`, `AccountSection`; `PlateMarkTests`.
- **Testes:** proporções em vários tamanhos, limites do progresso, talheres dentro do anel, centrados e sem esticar.
- **Resultado:** DesignSystem com 62 testes em 12 suítes, todos passando; lint limpo.
- **Conferido:** desenho sobreposto ao `AppIcon.png`: anel, talheres e pontas coincidem.
- **Desvios do plano:** nenhum.
- **Débitos criados:** nenhum.
- **Pendências:** 1j (tela de entrada).

## 2026-12-27 — Fatia 1 / PR 1j (tela de entrada e rota)

- **Branch / PR:** `feat/login-entry-screen` · PR #73 · CI verde · mergeado (squash)
- **O que foi feito:**
  - Rota `.login` antes de `.camera`, só enquanto a pessoa não decidiu (RN2). Com a flag desligada, a rota nunca aparece.
  - `LoginScreen`: anel do ícone, "Prato", frase, benefício, linha das refeições, botão oficial da Apple e "Continuar sem conta" fixos na base (RN3).
  - Falha no lugar da linha de benefício, com "Tentar de novo" (`LoginErrorNotice`); cancelar não mostra nada.
  - Depois de entrar: "Olá, Ana" no anel fechado. Nome longo diminui até 60% e, se não couber, vai para baixo do anel; sem nome, um sinal de visto. Tocar adianta.
  - VoiceOver: anúncios de carregando e de boas-vindas, e a câmera espera o fim do anúncio; o foco vai para o aviso de falha.
  - Contador "entrada vista". `MainFlowScreenshots` pula a entrada com `-account.entryDecided YES`.
- **Arquivos:** `Features/Login/{LoginScreen,LoginContent,LoginHeader,LoginScreenModel,LoginErrorNotice}.swift` (novos), `AppRouter`, `RootView`, `AppComposition`, `AccountSession`, `Localizable.xcstrings`, `MainFlowScreenshots`; `LoginScreenModelTests`, `LoginEntryTests`.
- **Testes (critério coberto):** cenários 1, 2, 3, 5, 6, 7, 17 e 19 com a tag `acceptance`, da sessão à rota; modelo por estado, tamanhos, anúncios e textos em pt-BR e en.
- **Resultado:** app com 425 testes em 68 suítes, todos passando; lint limpo.
- **Conferido no simulador** (iPhone 17 e iPhone SE, iOS 26.5; respostas da Apple simuladas por um build descartável): entrada em pt-BR e en, carregando, sem internet, falha, cancelar, "Olá" com nome curto, longo e sem nome, continuar sem conta, segunda abertura direto na câmera e o maior tamanho de texto.
- **Não conferido:** VoiceOver falando (checklist em aparelho).
- **Desvios do plano:**
  - O nome dentro do anel é medido antes de desenhar, em vez de só encolher: assim dá para saber quando ele precisa ir para baixo.
  - A tela já abre com o anel desenhado; o desenho, o giro e a passagem para o obturador ficam no 1k.
- **Débitos criados:** nenhum.
- **Pendências:** 1k (animação).

## 2026-12-27 — Fatia 1 / PR 1k (o anel fecha e vira o obturador)

- **Branch / PR:** `feat/login-ring-to-shutter` · PR #74 · CI verde · mergeado (squash)
- **O que foi feito:**
  - Chegada: o arco se desenha até 80% em 0,7 s, com os textos; os botões funcionam desde o começo.
  - Carregando: depois de 0,3 s o arco gira devagar, sempre em voltas inteiras, e descansa no lugar de origem.
  - Sucesso: o anel se fecha em 0,45 s, haptic com o anel fechado, "Olá, Ana" por 0,9 s.
  - Saída, nos dois caminhos: em 0,35 s o anel encolhe até o obturador e se enche de verde enquanto a câmera surge (`PlateHandoff`).
  - Reduzir Movimento: anel já desenhado, `ProgressView` no lugar do giro e só cruzamento de opacidade.
  - `CameraScreen` ganha `startDelay` (padrão zero): vindo da entrada, a câmera só é pedida 0,6 s depois, com a transição terminada.
- **Arquivos:** `LoginMotion` (novo), `LoginScreen`, `LoginContent`, `LoginHeader`, `RootView`, `AppRouter`, `CameraScreen`, `AccountDomain`; `LoginMotionTests`.
- **Testes (critério coberto):** cenário 2 (menos de 1 s) com a tag `acceptance`; tempos, Reduzir Movimento, origem e destino do anel, espera da câmera só depois da entrada.
- **Resultado:** app com 432 testes em 69 suítes, todos passando; lint limpo.
- **Conferido no simulador** (iPhone 17, iOS 26.5; respostas da Apple simuladas), em vídeo quadro a quadro: chegada, giro, fechamento e passagem ao obturador, com e sem Reduzir Movimento.
- **Não conferido:** haptic e o pedido real da câmera (o simulador não tem câmera): item L9 do checklist.
- **Desvios do plano:** o anel vai ao obturador em uma camada acima das duas telas, e não com `matchedGeometryEffect`, que exigiria as duas telas ligadas durante a troca.
- **Débitos criados:** nenhum.
- **Pendências:** 1l (acesso revogado).

## 2026-12-27 — Fatia 1 / PR 1l (acesso revogado)

- **Branch / PR:** `feat/login-access-removed` · PR #75 · CI verde · mergeado (squash)
- **O que foi feito:**
  - Cartão "Sua sessão foi encerrada." no topo da tela atual ou de Ajustes (RN13). Some em 6 s, no OK ou arrastando para cima; com VoiceOver, fica até o OK.
  - Vem depois do cartão do Apple Saúde e nunca durante a leitura de um resultado.
  - A sessão também escuta o aviso de revogação do sistema enquanto o app roda e pergunta à Apple antes de encerrar.
  - `NotificationObservation` saiu do `AudioContextProvider` para um arquivo próprio.
- **Arquivos:** `AccountEndedBanner` e `NotificationObservation` (novos), `AccountSession`, `RootView`, `SettingsSheet`, `AudioContextProvider`, `Localizable.xcstrings`; `AccountRevocationTests`, `AccountFakes`.
- **Testes (critério coberto):** cenários 8 e 16 com a tag `acceptance`; `revoked`, `notFound`, sem resposta e ainda autorizado depois do aviso; sem aviso depois de apagar; visibilidade do cartão; textos.
- **Resultado:** app com 442 testes em 70 suítes, todos passando; lint limpo. A primeira execução do CI não compilou: um teste usava `weak let`, que não existe no Swift 6.1 do Xcode 16.4. Corrigido no teste, sem mudar o que ele verifica.
- **Conferido no simulador** (iPhone 17, iOS 26.5; resposta "revogado" simulada por um build descartável): cartão na câmera, em Ajustes e no maior tamanho de texto; some sozinho e no OK.
- **Não conferido:** revogação real (item L10 do checklist). O simulador não é confiável para isso.
- **Desvios do plano:** nenhum.
- **Débitos criados:** o cartão repete parte do `HealthBackfillBanner` (previsto na arquitetura).
- **Pendências:** 1m (Diagnóstico, aceite e textos).

## 2026-12-27 — Fatia 1 / PR 1m (Diagnóstico, aceite e textos)

- **Branch / PR:** `feat/login-diagnostics-and-texts` · PR #76 · CI verde · mergeado (squash)
- **O que foi feito:**
  - Diagnóstico (Dev e QA) mostra os 7 contadores do login; em Prod a seção continua sem existir.
  - `EntryScreenshots`, teste de UI local: ordem e alcance da frase, do botão da Apple e de "Continuar sem conta", no texto padrão e no maior.
  - Mapa de cenários e textos para a App Store (abaixo). Os documentos dos outros PRDs dizem o que muda quando a flag ligar.
- **Arquivos:** `DiagnosticsSection`, `SettingsSheet`, `AccountSession`, `Localizable.xcstrings`, `EntryScreenshots`; `SettingsDiagnosticsTests`; documentos de `foto-prato-peso-falado`, `salvar-apple-saude` e `so-foto-sem-peso`.
- **Resultado:** app com 445 testes em 70 suítes, Core com 122 e DesignSystem com 62, todos passando; `EntryScreenshots` com 3 de 3 no simulador; lint limpo.
- **Conferido:** `PrivacyInfo.xcprivacy` sem mudança (nada coletado, `CA92.1` cobre as chaves novas); `InfoPlistTests` confere. Contadores vistos no simulador.
- **Desvios do plano:** os testes de aceite ficaram junto de cada parte, com a tag `acceptance`, em vez de arquivos `*AcceptanceTests`.
- **Débitos criados:** nenhum.
- **Pendências:** checklist em aparelho; ações A1 a A3 da arquitetura; fatia 2 (2a e 2b), antes do envio à App Store.

## 2026-12-28 — Fatia 2 / PR 2a (apagar todas as refeições e enfileirar o Apple Saúde)

- **Branch / PR:** `feat/login-delete-all-meals` · PR #77 · CI verde · mergeado (squash)
- **O que foi feito:** a base do "Apagar conta e refeições", ainda sem botão no app:
  - `MealRepository.deleteAll()`: refeições, alimentos e miniaturas saem em uma única gravação. Se ela falhar, nada saiu.
  - `HealthSyncCoordinator.deleteAllMeals(in:)`: põe os ids na fila do Saúde **antes** de apagar no Prato. Se o Prato não conseguir apagar, os ids saem da fila.
  - `finishDeletingAllMeals()`: esvazia a fila na hora e diz o que aconteceu: nada havia lá, saiu, ficou para depois ou pode continuar lá (sem permissão, ou permissão só para alguns tipos).
  - Entram na fila só as refeições `synced`, as `pending` e a que estiver sendo gravada. Nunca as `skipped`, as antigas sem estado nem a que ainda está na janela de desfazer.
  - A remoção no Saúde vai em lotes de 100 ids, sempre pelos ids das refeições do Prato.
- **Arquivos:** `MealRepository`, `HealthPorts`, `SwiftDataMealRepository`, `HealthSyncCoordinator`, `HealthSyncCoordinator+Delete` (novo), `HealthSyncPreferences`, `HealthKitStore`, `HealthKitSampleFactory`; `HealthDeleteAllTests` e `DeleteAllMealsTests` (novos).
- **Testes (critério coberto):** cenários 14 e 15 com fakes e a tag `acceptance`; app fechado com a fila pendente e fechado antes de apagar; falha ao gravar e ao ler; sem permissão, permissão parcial e nunca perguntado; janela de desfazer; apagar durante uma gravação e durante o envio da semana; zero refeições; 1.050 refeições com um lote falhando; em disco real, miniaturas em arquivo próprio, falha de gravação e 2.000 refeições (cerca de 1 s no simulador).
- **Resultado:** app com 468 testes em 72 suítes, Core com 122, todos passando; lint limpo.
- **Não conferido:** remoção no Apple Saúde real (item L12 do checklist).
- **Desvios do plano:**
  - `deleteAll` usa um contexto só dele. O teste em disco mostrou que, depois de um `rollback()`, a primeira leitura do contexto principal volta vazia: a tela diria que as refeições sumiram, com todas ainda no disco.
  - Antes de apagar algo da fila no Saúde, o app confere se a refeição já saiu do Prato. Sem isso, fechar o app entre a fila e a gravação tiraria do Saúde refeições que continuam no Prato.
  - `HealthStore.deleteMeals(ids:)` no lugar de um pedido por refeição.
- **Correções junto:** uma refeição apagada enquanto espera a vez de ser gravada não vai mais para o Saúde; apagada durante a gravação, se o Saúde falhar, ela fica na fila (antes, era esquecida).
- **Débitos criados:** nenhum.
- **Pendências:** 2b (a opção em Ajustes > Conta).

## 2026-12-28 — Fatia 2 / PR 2b (apagar conta e refeições)

- **Branch / PR:** `feat/login-delete-account-and-meals` · PR #78 · mergeado (squash) só com os 6 checks verdes
- **O que foi feito:**
  - Com refeições salvas, a confirmação de "Apagar conta" tem dois botões: "Apagar só a conta" e "Apagar conta e refeições". O texto diz o que some e o que fica, e muda conforme o Apple Saúde: pode apagar, está sem permissão, ou nenhuma refeição foi para lá.
  - "Apagar só a conta" nunca toca nas refeições. "Tentar de novo" repete a escolha feita.
  - Tela final com título e última linha próprios: saiu dos dois lugares, só deste iPhone, na fila do Saúde, pode continuar no Saúde (sem permissão) ou refeições que não puderam ser apagadas. A tela abre sem esperar o Saúde e mostra "Apagando no Apple Saúde…".
  - Depois de apagar: toast de desfazer, lista do dia e total da câmera zerados.
  - Correção: os cartões "Sua sessão foi encerrada" e "Mandei suas N refeições" ficam 12 pt abaixo do botão "Hoje", também com texto grande.
- **Se algo falha no meio:**

  | Falha | O que acontece | O que a pessoa vê |
  |---|---|---|
  | O Keychain não apaga | Nada muda | "Nada foi apagado", com "Tentar de novo" |
  | As refeições não apagam | A conta volta como era e a fila do Saúde é desfeita | O mesmo aviso |
  | As refeições não apagam e a conta não volta | Só a conta saiu | "Conta apagada do Prato" e "Não consegui apagar suas refeições…" |
  | O Apple Saúde falha | A remoção fica na fila e é tentada a cada ativação do app | "…tento de novo depois." |
  | O Prato está sem permissão no Saúde | As refeições saem do Prato; o Saúde não muda | "O que ele gravou pode continuar lá; apague pelo app Saúde." |

- **Arquivos:** `AccountDeletion`, `AccountDeleteButton`, `AccountDeletedSheet`, `AccountSection`, `SettingsSheet`, `AccountSession`, `TodayViewModel+DeleteAll` (novo), `HealthSyncCoordinator+Delete`, `TodayScreen`, `TodayPill`, `CameraScreen`, `AccountEndedBanner`, `HealthBackfillBanner`, `Localizable.xcstrings`; `AccountAndMealsDeletionTests` e `NoticePlacementTests` (novos).
- **Testes (critério coberto):** cenários 12, 14 e 15 com a tag `acceptance`, da confirmação ao texto final; cada linha da tabela acima; total da câmera e Hoje zerados; janela de desfazer; zero refeições; armazenamento temporário; textos em pt-BR e en. O espaçamento tem a tag `regression`.
- **Resultado:** app com 487 testes em 75 suítes, Core com 122 e DesignSystem com 62, todos passando; lint limpo.
- **Conferido no simulador** (iPhone 17 e iPhone SE, iOS 26.5; login, falhas e refeições simulados por um build descartável; [imagens](screenshots/) 24 a 33): as duas confirmações, os cinco resultados, a volta a Hoje, inglês e o maior tamanho de texto.
- **Conferido no Apple Saúde real do simulador:** 250 refeições gravadas pelo Prato (1.250 registros, em 4 nutrientes mais a refeição). Depois de "Apagar conta e refeições", nenhum registro ativo sobrou no banco do Saúde. Feito duas vezes, a segunda comparando antes e depois.
- **Não conferido:** iPhone de verdade, VoiceOver e dados de outros apps no Saúde (itens L12 e L13 do checklist).
- **Desvios do plano:**
  - A janela de desfazer não é fechada antes: apagar e fechar o toast acontecem no mesmo passo. Se a gravação falhar, o "Desfazer" continua valendo.
  - O texto da confirmação é maior que o do design, para dizer também o que fica. "Não dá para desfazer." vem primeiro, porque no maior tamanho de texto só o começo aparece sem rolar.
  - Sem refeições, ou com o armazenamento temporário (o banco não abriu), só existe "Apagar conta", como na fatia 1. No segundo caso, as refeições do disco estão fora de alcance e dizer "apagadas" seria falso.
  - `AppRouter` não mudou: o total da câmera já é relido ao voltar para ela.
- **Débitos criados:** se o iOS encerrar o app no instante entre apagar a conta e apagar as refeições, a conta sai e as refeições ficam, sem aviso. É um intervalo de milissegundos; o caminho é entrar de novo e apagar.
- **Pendências:** checklist em aparelho; ações A1 a A3 da arquitetura antes do envio à App Store.

### Cenário → teste

| # | Cenário | Teste (tag `acceptance`) |
|---|---|---|
| 1 | Entrar na primeira abertura | `LoginEntryTests.signIn` |
| 2 | Continuar sem conta | `LoginEntryTests.continueWithoutAccount`, `LoginMotionTests.continueWithoutAccountIsFast` |
| 3 | Fechar o app sem decidir | `LoginEntryTests.closeWithoutDeciding` |
| 4 | Ouvir o resultado com o nome | `PlateNamedSpeechTests` |
| 5 | O nome não vem | `LoginEntryTests.noName` |
| 6 | Cancelar | `LoginEntryTests.cancel` |
| 7 | Sem internet ao entrar | `LoginEntryTests.offline` |
| 8 | Sem internet já com conta | `AccountSessionLaunchTests.offlineKeepsSession`, `AccountRevocationTests.offline` |
| 9 | Entrar com refeições já salvas | `AccountWiringTests.signInKeepsMeals` |
| 10 | Sair, reabrir, continuar sem conta e falha ao sair | `AccountSessionManageTests.signOut`, `EntryAfterSignOutTests` |
| 11 | Outra pessoa entra no mesmo iPhone | `AccountWiringTests.anotherPersonSeesTheSameMeals` |
| 12 | Apagar só a conta | `AccountDeletionTests.confirm`, `AccountAndMealsDeletionTests.onlyAccount` |
| 13 | Desistir de apagar | `AccountDeletionTests.cancel` |
| 14 | Apagar conta e refeições | `AccountAndMealsDeletionTests.everythingLeaves`, `HealthDeleteAllTests.deletesEverywhere`, `DeleteAllMealsTests.leavesNothingOnDisk` |
| 15 | Apple Saúde não apaga na hora | `AccountAndMealsDeletionTests.healthFailsForNow`, `HealthDeleteAllTests.temporaryFailure` |
| 16 | Acesso revogado na Conta Apple | `AccountRevocationTests.revokedAtLaunch` |
| 17 | Reinstalar o app | `LoginEntryTests.reinstall` |
| 18 | VoiceOver e texto grande | `EntryScreenshots` (local) e item L11 em aparelho |
| 19 | Flag desligada | `LoginEntryTests.flagOff`, `AccountWiringTests.flagOffHasNoSession` |
| 20 a 24 | Escolher, trocar, apagar, desistir e falha do nome | `AccountNameEditorTests` |

### Textos para a App Store

**Versão final em [05-entrega.md](05-entrega.md#revisão-da-app-store)**; abaixo fica o rascunho do 1m. Só valem quando `FF_LOGIN` for `YES` em Prod. Até lá, os textos atuais continuam corretos.

- **Política de privacidade, item 1:** "A conta é opcional. O nome e o identificador que a Apple entrega ficam só no iPhone. O Prato não tem servidor nem SDK de terceiros. Para apagar: Ajustes > Conta > Apagar conta."
- **Privacy policy, item 1:** "The account is optional. The name and the identifier that Apple provides stay only on the iPhone. Prato has no server and no third-party SDK. To delete it: Settings > Account > Delete Account."
- **Nota ao revisor**, no lugar de "there is no account and no server": "Sign in with Apple is optional; the app works fully without it. There is no server: the name and the Apple user identifier are stored only in the device Keychain. To delete the account: Today > Settings > Account > Delete Account. Because no token ever leaves the device, the app then shows how to stop using Sign in with Apple in the Apple Account settings."
- **Rótulo de privacidade:** "Dados não coletados" continua. Conferir de novo antes do envio.

## 2026-12-29 — Correção: sair volta para a tela de entrada

- **Branch / PR:** `fix/login-after-sign-out` · PR #102
- **O que foi feito:** mudou a regra da RN2 e da RN10. Sair ou apagar a conta com sucesso leva à tela de entrada na hora, e ela continua nas próximas aberturas até a pessoa escolher.
  - `AccountSession`: `account.entryDecided` volta a falso ao sair ou apagar. `isEntryDue` espera Ajustes fechar, para a confirmação "Conta apagada do Prato" ser vista antes.
  - `AppRouter.openEntryIfNeeded()`: descarta prato e questionário em andamento e mostra a entrada. A câmera desliga quando a tela dela sai.
  - `SettingsSheet`: fecha ao sair, ou ao fechar a confirmação da exclusão.
- **Arquivos alterados:** `AccountSession`, `AccountPreferences`, `AppRouter`, `RootView`, `SettingsSheet`, `AccountSection`, `LoginScreen` (só comentário) e testes.
- **Textos:** os da confirmação de sair continuam corretos e não mudaram.
- **Testes (critério coberto):** `EntryAfterSignOutTests`: sair com cada combinação de `home` e `dailyGoal`, questionário não decidido, reabrir, continuar sem conta, entrar de novo, falha, apagar com e sem refeições, exclusão desfeita, acesso revogado e flag desligada. `AccountSessionManageTests.signOut` passou a cobrar a regra nova.
- **Resultado:** 720 testes do app: 715 passaram e 5 foram pulados, os mesmos de antes; `swiftlint lint --strict` sem violações.
- **Conferido no simulador** (iPhone 17, iOS 26.5, pt-BR, com uma conta de teste gravada no Keychain por um roteiro descartável): sair, reabrir na entrada, continuar sem conta, reabrir na home; sair e continuar sem fechar o app; apagar só a conta, "Entendi" e entrada.
  - Com a máquina sobrecarregada, o roteiro "sair e continuar sem fechar o app" passou em 2 de 5 vezes. As 3 falhas foram antes de a conta sair: a linha "Sair" não abriu a confirmação, a confirmação ignorou um toque dado durante a animação dela, e "Sair" não foi encontrado em Ajustes (causa não confirmada). Conferir no aparelho.
- **Não conferido:** login real da Apple e iPhone (item L14), VoiceOver, e a falha ao sair, só por teste.
- **Desvios do plano:** nenhum.
- **Débitos criados:** nenhum.
- **Pendências:** acesso revogado na Conta Apple continua só com o aviso, sem mudar de tela; falta decidir se deve levar à entrada.
