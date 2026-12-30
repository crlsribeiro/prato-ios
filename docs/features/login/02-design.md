# Login — Design

> Slug: `login` · Pilar 2 (Design UX/UI & Prototipação) · Base: [01-prd.md](01-prd.md) (PR #61) · Fatias 1 e 3 (primeira entrega) e 2 · iPhone, retrato, iOS 18+ · Tema escuro (o app força `UIUserInterfaceStyle: Dark`)
>
> Herda a linguagem visual dos designs anteriores ([fatia 1 do produto](../foto-prato-peso-falado/02-design.md), [Apple Saúde](../salvar-apple-saude/02-design.md)): `PratoColor`, `pratoGlass()`, `PrimaryActionButton`, `SettingsSheet`, aviso no topo no estilo de `HealthBackfillBanner`.
>
> **Decisão de 27/12/2026:** a conta é **só identidade no iPhone, sem servidor** (opção A do PRD). Se um dia virar conta com servidor (opção C), a estrutura das telas fica e mudam estas chaves: `login.benefit`, `login.mealsStay`, `account.footer.*`, `account.name.message`, `account.signOut.message`, `account.delete.message` e `account.deleted.*`.
>
> Os layouts foram conferidos em um protótipo SwiftUI descartável, no simulador (iPhone 17 e iPhone SE, iOS 26.5, texto padrão e no maior tamanho). Ele não entra no repositório.

## Decisões de design que orientam o resto

1. **O anel do ícone é a assinatura.** A entrada mostra o mesmo prato do ícone: anel verde quase fechado (80%), garfo e faca. **O pedaço que falta é a pessoa:** ao entrar, o anel se fecha e aparece "Olá, Ana" dentro do prato. Fechar o anel já significa "agora tenho certeza" no resultado com peso real; aqui significa "agora sei quem é você".
2. **O anel vira o obturador.** Nos dois caminhos (entrar ou continuar sem conta), ele encolhe até o botão verde da câmera. A entrada não é uma parede antes do app: é o começo da câmera.
3. **Uma ação cheia, uma ação em texto.** Botão oficial da Apple em branco e "Continuar sem conta" em texto verde, logo abaixo, sempre visíveis. Nenhuma cápsula verde nesta tela, para não competir.
4. **Sem conta não é um estado de falha.** Nada de "Agora não" ou "Você vai perder…". O anel vai para a câmera do mesmo jeito.
5. **Erro na própria tela, sem alerta.** O aviso entra no lugar da linha de benefício e os botões não saem do lugar.
6. **Conta fica dentro da `SettingsSheet`, sem tela nova.** Uma seção com quatro linhas; "Apagar conta" visível sem navegar.

## Regras da Apple aplicadas

Conferidas em 27/12/2026.

| Regra | Fonte | Como fica no Prato |
|---|---|---|
| Em fundo escuro, usar o estilo **branco**; o contornado polui e o preto não pode | [HIG, Sign in with Apple](https://developer.apple.com/design/human-interface-guidelines/sign-in-with-apple) | `.signInWithAppleButtonStyle(.white)` |
| Mínimo 140 × 30 pt e margem de 1/10 da altura; não ser menor que outros botões de login; evitar que seja preciso rolar para vê-lo | HIG | 56 pt de altura (igual à `PrimaryActionButton`), 50 pt em Ajustes, fixo na base, 8 pt até o próximo botão |
| O raio pode acompanhar os outros botões; cápsula é permitida | HIG | Cápsula |
| Usar só os títulos do sistema, e o mesmo em todo o app | HIG | Tipo `.signIn` na entrada e em Ajustes: "Iniciar sessão com a Apple" |
| Não mudar o estilo além do tipo, do estilo e do raio; o botão só serve para iniciar o login | [ASAuthorizationAppleIDButton](https://developer.apple.com/documentation/authenticationservices/asauthorizationappleidbutton) | Sem opacidade nem tinta: enquanto carrega, só deixa de responder ao toque |
| Pedir login em troca de valor, com uma descrição curta | HIG | "Com a conta, eu chamo você pelo nome." |
| Dar as boas-vindas assim que o login termina | HIG | "Olá, Ana" dentro do anel |
| Mostrar que a pessoa está usando esse login | HIG | "Usando Iniciar sessão com a Apple" em Ajustes |
| Adiar o login o quanto possível | HIG | **Não seguida por escolha do PRD.** Compensada pelo pulo em um toque e por aparecer uma vez só |

## Fluxo principal

```mermaid
flowchart LR
    E[Entrada] -- "Iniciar sessão com a Apple" --> S{{Folha da Apple}}
    S -- "autoriza" --> O[Entrada: anel fecha, Olá, Ana]
    O -- "sozinho, 0,9 s" --> C[Câmera]
    S -- "cancela" --> E
    S -- "falha" --> X[Entrada com aviso]
    X -- "Tentar de novo" --> S
    X -- "Continuar sem conta" --> C
    E -- "Continuar sem conta" --> C
    C --> P[Prato: Ana, cerca de 640 calorias]
```

```mermaid
flowchart LR
    A[Ajustes: Conta sem sessão] -- "Iniciar sessão com a Apple" --> S{{Folha da Apple}}
    S -- "autoriza" --> B[Conta com sessão]
    B -- "Como chamar você" --> N{{Editar nome}} -- "Salvar ou Cancelar" --> B
    B -- "Sair" --> D{{Confirmação}} -- "Sair" --> A
    B -- "Apagar conta" --> F{{Confirmação}} -- "Apagar conta" --> G[Conta apagada: falta um passo na Apple]
    G -- "Entendi" --> A
    R[Acesso removido na Conta Apple] -- "o app fica sabendo" --> V[Aviso no topo] --> A
```

Toques: 1 para continuar sem conta; 1 mais a folha da Apple para entrar. Zero campos de texto na entrada.

## Telas

### 1. Entrada

- **Objetivo:** apresentar o Prato e deixar a pessoa entrar ou seguir para a câmera.
- **Ação principal:** **Iniciar sessão com a Apple**.
- **Layout (de cima para baixo):**
  1. **Fundo:** degradê do ícone (`surfaceRaised` → `background`) com um brilho verde muito leve atrás do anel.
  2. **`PlateMark`:** 236 pt (148 pt em tela baixa, como o iPhone SE), trilho `accent` a 22%, arco `accent` de 80%, talheres `textPrimary`.
  3. **"Prato"** em `.largeTitle` arredondado, negrito.
  4. **Frase** em `.title2` semibold, `textPrimary`: "Fotografe o prato e eu falo as calorias."
  5. **Benefício** em `.body`, `textSecondary`: "Com a conta, eu chamo você pelo nome." Em erro, o aviso ocupa este lugar.
  6. **Refeições** em `.footnote`, com `iphone`: "Entrar não envia suas refeições para lugar nenhum."
  7. **Base fixa:** botão da Apple (56 pt, largura total até 375 pt) e "Continuar sem conta" (`.headline`, `accent`, 44 pt ou mais).
- **Chegada:** o arco se desenha de 0 a 80% em 0,7 s e o texto surge junto. Os botões funcionam desde o primeiro instante.

| Estado | O que aparece | Texto exato | Ação disponível |
|---|---|---|---|
| Padrão (também é o "vazio") | Layout acima | "Fotografe o prato e eu falo as calorias." / "Com a conta, eu chamo você pelo nome." / "Entrar não envia suas refeições para lugar nenhum." | **Iniciar sessão com a Apple**, Continuar sem conta |
| Carregando (folha abrindo ou Apple respondendo) | Depois de 0,3 s, o arco gira devagar. O botão da Apple não responde a um segundo toque. "Continuar sem conta" segue ativo e cancela o pedido | VoiceOver: "Iniciando sessão…" | Continuar sem conta |
| Cancelado (RN7) | O arco volta aos 80%. Nada mais muda | — | As duas |
| Sem internet (RN8) | Aviso em vidro com `wifi.exclamationmark` âmbar | "Sem internet para iniciar a sessão. Confira a conexão." | **Tentar de novo**, botão da Apple, Continuar sem conta |
| Outra falha (RN8), inclusive iPhone sem Conta Apple | O mesmo aviso com `exclamationmark.triangle` | "Não consegui iniciar sua sessão. Confira sua Conta Apple nos Ajustes do iPhone e tente de novo." | As mesmas |
| Tentando de novo | O aviso some e volta o "Carregando" | — | Continuar sem conta |
| Sucesso com nome | Anel fecha, talheres viram "Olá, Ana", demais textos e botões somem; vai para a câmera sozinho. Tocar na tela adianta | "Olá," / "Ana" | — |
| Sucesso sem nome (RN5) | Anel fecha e os talheres viram `checkmark` | VoiceOver: "Sessão iniciada." | — |
| Sem permissão | Não se aplica: o pedido da câmera só vem depois, já na câmera | — | — |
| Já decidiu, ou flag desligada (RN2, RN16) | A tela não existe; o app abre na câmera | — | — |

Nome longo: reduz até 60% dentro do anel; se ainda não couber, vai para baixo do anel, em até duas linhas.

**Tempos do caminho feliz (cerca de 1,7 s, sem toque):**

| t | O que acontece |
|---|---|
| 0 ms | A folha da Apple fecha |
| 0–450 ms | O arco vai de 80% a 100%; talheres saem, nome entra |
| 450 ms | Haptic `.success`, junto com o anel fechado |
| 450–1.350 ms | "Olá, Ana" parado |
| 1.350–1.700 ms | O anel encolhe até o obturador (76 pt) enquanto a câmera surge |
| Depois | Se for o caso, o iOS pede a câmera. O pedido nunca cobre a transição |

**Continuar sem conta:** só o último passo (0,35 s), sem haptic. Fica dentro do limite de 1 s do PRD.

### 2. Ajustes > Conta

- **Objetivo:** ver se há uma conta, entrar, escolher o nome, sair ou apagar.
- **Ação principal:** sem sessão, **Iniciar sessão com a Apple**; com sessão, nenhuma (é consulta e ajuste do nome).
- **Layout:** primeira seção do `Form` da `SettingsSheet`, com cabeçalho "Conta". As demais seções não mudam.
  - **Sem sessão:** o botão oficial ocupa a linha inteira (50 pt, sem fundo de célula) e um rodapé.
  - **Com sessão:** linha com anel **fechado** de 44 pt e a inicial, nome (`.headline`) e "Usando Iniciar sessão com a Apple" (`.footnote`); linha **Como chamar você** (`accent`); linha **Sair** (`accent`); linha **Apagar conta** (`destructive`); rodapé.

| Estado | O que aparece | Texto exato | Ação disponível |
|---|---|---|---|
| Sem sessão (vazio) | Botão da Apple e rodapé | "Com a conta, eu chamo você pelo nome. Entrar não envia suas refeições para lugar nenhum." | **Iniciar sessão com a Apple** |
| Carregando | `ProgressView` na linha, abaixo do botão; o botão não responde | "Iniciando sessão…" | Fechar Ajustes |
| Cancelado | Volta ao estado sem sessão, sem mensagem | — | — |
| Sem internet ou falha | Linha com ícone âmbar, texto e "Tentar de novo" | Os mesmos da entrada | **Tentar de novo** |
| Acabou de entrar | O botão vira a linha da pessoa; o anel de 44 pt se fecha; haptic `.success`. Continua em Ajustes | "Ana" | — |
| Com sessão | Quatro linhas e rodapé | "As refeições são deste iPhone, não da conta. Quem entrar aqui vê as mesmas." | Como chamar você, Sair, Apagar conta |
| Com sessão, sem nome (RN5) | "Conta Apple" no lugar do nome e `person.fill` no anel | Rodapé: "Ainda não tenho um nome para chamar você. Escolha um em “Como chamar você”. As refeições são deste iPhone, não da conta." | Como chamar você, Sair, Apagar conta |
| Offline com sessão (RN8) | Igual. Trocar o nome, sair e apagar funcionam | — | — |
| Flag desligada (RN16) | A seção não existe | — | — |

#### Como chamar você (RN17)

`alert` do sistema com um campo de texto, o caminho mais curto: nenhuma tela nova.

| Estado | O que aparece | Texto exato | Ação disponível |
|---|---|---|---|
| Padrão | Campo com o nome atual, primeira letra maiúscula, sem correção automática | Título "Como chamo você?" / "Falo esse nome no primeiro prato do dia. Ele fica só neste iPhone." | **Salvar**, Cancelar |
| Sem nome (vazio) | Campo vazio com a dica | "Nome ou apelido" | **Salvar**, Cancelar |
| Salvo | A linha da pessoa mostra o nome novo. Campo vazio volta a "Conta Apple" | "Aninha" | — |
| Cancelado | Nada muda | — | — |
| Falha ao guardar | Alerta; o nome anterior continua | "Não consegui guardar o nome." / "Nada mudou. Tente de novo." | **Tentar de novo**, Cancelar |
| Offline | Igual ao padrão | — | — |

O nome aceita até 30 caracteres; o excesso é cortado ao salvar.

#### Sair

`confirmationDialog`, o mesmo padrão de apagar refeição.

- Título: "Sair da conta?"
- Mensagem: "Suas refeições continuam neste iPhone."
- Botões: **Sair** (destrutivo), Cancelar.
- Depois: Ajustes fecha e a entrada já está por baixo, com os botões prontos (RN10). Se falhar, Ajustes continua aberto e o alerta aparece.

#### Apagar conta

| Fatia | Título | Mensagem | Botões |
|---|---|---|---|
| 1 | "Apagar sua conta?" | "O nome e o identificador saem deste iPhone. Suas refeições não fazem parte da conta e continuam aqui." | **Apagar conta** (destrutivo), Cancelar |
| 2 | "Apagar sua conta?" | Três versões, conforme o Apple Saúde: `account.delete.withMeals.message`, `.healthStays` e `.onlyPrato`. Sem refeições, vale a linha da fatia 1 | **Apagar só a conta**, **Apagar conta e refeições** (destrutivos), Cancelar |

Cancelar não muda nada. Se a remoção local falhar, a sessão continua e aparece um alerta: "Não consegui apagar sua conta. Nada foi apagado. Tente de novo." com **Tentar de novo** e Cancelar.

### 3. Conta apagada (sheet, depois de confirmar)

- **Objetivo:** mostrar que o Prato já apagou a parte dele e o que falta fazer na Apple.
- **Ação principal:** **Entendi**.
- **Layout:** `checkmark.circle` em `accent`; título; explicação; cartão com três passos numerados; linha sobre as refeições; base com **Entendi** (`PrimaryActionButton`) e "Abrir account.apple.com" em texto.

| Estado | Texto exato |
|---|---|
| Só a conta | "Conta apagada do Prato" / "Falta um passo, que só você pode fazer: parar de usar o Prato na sua Conta Apple." / 1. "Abra os Ajustes do iPhone e toque no seu nome." 2. "Toque em Iniciar sessão com a Apple." 3. "Escolha Prato e toque em Apagar." / "Suas refeições continuam neste iPhone." |
| Conta e refeições (fatia 2) | Título "Conta e refeições apagadas"; última linha: "As refeições saíram deste iPhone e do Apple Saúde." |
| Apple Saúde não apagou agora (fatia 2) | Última linha, com `arrow.clockwise.heart` âmbar: "Não consegui apagar no Apple Saúde agora; tento de novo depois." |
| Offline | Igual. "Abrir account.apple.com" abre o Safari, que avisa da falta de internet |

- O caminho foi conferido no [suporte da Apple](https://support.apple.com/pt-br/102571) (texto de setembro de 2026).
- **Não há botão "Abrir Ajustes" aqui:** o iOS só deixa abrir a página do próprio Prato, que não é a da Conta Apple. O link da web leva ao lugar certo (Início de sessão e segurança > Iniciar sessão com a Apple).
- O texto nunca diz que o acesso foi revogado (RN12).

### 4. Aviso de acesso removido (RN13)

- **Objetivo:** explicar por que a sessão acabou, sem interromper.
- **Onde:** cartão de vidro no topo da tela atual, na mesma posição do `HealthBackfillBanner`, com `person.crop.circle.badge.xmark` em `textSecondary`.
- **Texto:** "Sua sessão foi encerrada." / "O acesso do Prato foi removido na sua Conta Apple. Suas refeições continuam aqui." / **OK**
- Some em 6 s, no OK ou arrastando para cima; com VoiceOver, fica até o OK. Aparece uma vez. Se coincidir com o aviso do Apple Saúde, vem depois dele. Não aparece durante a leitura de um resultado falado.
- Se quem removeu o acesso acabou de apagar a conta no Prato, **não há aviso**: já não existe sessão.
- Sem conseguir verificar (offline): nada aparece e a sessão continua.

### 5. Prato: a fala com o nome (RN6)

Sem mudança de layout. Na primeira fala automática do dia, a fala, a legenda e o anúncio do VoiceOver começam pelo primeiro nome.

| Situação | Legenda e voz |
|---|---|
| Primeira do dia, com peso | "Ana, cerca de 640 calorias. 38 gramas de proteína, 72 de carboidrato e 21 de gordura." |
| Primeira do dia, só foto | "Ana, entre 450 e 830 calorias. …" |
| "Ouvir de novo" no mesmo resultado | Repete a mesma frase, com o nome |
| Recalculou (porção, alimento ou peso) | Sem o nome |
| Demais pratos do dia, sem conta ou sem nome | Como hoje |
| "Falar resultado" desligado ou em ligação | Sem nome na legenda; não conta como a primeira do dia |
| Modo silencioso | O app não consegue saber se saiu som. A legenda mostra o nome e "Ouvir de novo" o fala. Conta como a primeira do dia |

## Momento uau

**Principal: "ele falou meu nome".** Tela Prato, primeiro resultado do dia. O anel com 640 se fecha, haptic, e a voz diz "**Ana**, cerca de 640 calorias". Na legenda, "Ana" acende primeiro, no destaque palavra a palavra que já existe. Uma vez por dia: repetido em todo prato, deixaria de ser especial.

**Menor: "o prato se completa".** Na entrada, o anel aberto do ícone se fecha com "Olá, Ana" dentro e vira o obturador. A pessoa entende, sem texto, que faltava ela e que o próximo gesto é fotografar.

**Reduzir Movimento:** o anel já aparece desenhado; fecha por cruzamento de opacidade (0,2 s); carregando usa `ProgressView` no centro em vez do giro; a passagem para a câmera é um fade, sem encolher. Haptics e "Olá, Ana" continuam.

## Componentes

| Componente | Novo ou reaproveitado | Onde | Observação |
|---|---|---|---|
| `PlateMark` | **Novo** (DesignSystem) | Entrada, linha da conta | Anel do ícone com `progress` animável e conteúdo no centro. Proporções do ícone: traço = 7,8% do diâmetro, arco de 80% começando no topo |
| `CutleryShape` | **Novo** (DesignSystem) | Entrada | Garfo e faca do `AppIcon.png` em vetor; `fork.knife` do sistema tem outro desenho |
| `LoginScreen` | **Novo** (feature Login) | Entrada | Uma rota nova antes de `.camera` |
| `LoginErrorNotice` | **Novo** (feature Login) | Entrada, Ajustes | Vidro, ícone, texto e "Tentar de novo" |
| `AccountSection` | **Novo** (feature Settings) | Ajustes | Segue `HealthStatusSection`: modelo simples, estados testáveis sem UI |
| `AccountDeletedSheet` | **Novo** (feature Settings) | Ajustes | Passos numerados |
| Cartão de sessão encerrada | **Novo**, no molde de `HealthBackfillBanner` | Topo | Se couber, extrair o molde comum |
| `PratoPalette.destructive` `#FF6961` | **Novo token** | "Apagar conta" | O vermelho do sistema fica em torno de 4,1:1 sobre a célula; este dá 4,9:1. Incluir em `PaletteAccessibilityTests` |
| `SignInWithAppleButton` | Sistema | Entrada, Ajustes | "Tentar de novo" precisa iniciar o mesmo pedido por código: ver nota ao Pilar 3 |
| Obturador da `CameraScreen` | Reaproveitado, **ajuste** | Câmera | Destino do anel (`matchedGeometryEffect`) |
| `PrimaryActionButton`, `pratoGlass()`, `PratoColor`, `SettingsSheet`, `SpokenCaption` | Reaproveitados | Várias | Sem mudança |
| `DiagnosticsSection` | Reaproveitado, **ajuste** | Ajustes (Dev/QA) | 7 contadores |

**Nota ao Pilar 3:** o botão SwiftUI não pode ser acionado por código. "Tentar de novo" pede o fluxo por `ASAuthorizationController` (ou `authorizationController` do ambiente), compartilhado com o botão.

## Microcopy

Tom: o mesmo do app, em primeira pessoa ("eu falo", "eu chamo"). Nunca citar backup, sincronização ou nuvem. Chaves novas no `Localizable.xcstrings`; (existe) = já está no catálogo. O título do botão da Apple vem do sistema e não entra no catálogo.

| Chave | pt-BR | en |
|---|---|---|
| `login.headline` | Fotografe o prato e eu falo as calorias. | Snap your plate and I'll say the calories. |
| `login.benefit` | Com a conta, eu chamo você pelo nome. | With an account, I call you by name. |
| `login.mealsStay` | Entrar não envia suas refeições para lugar nenhum. | Signing in doesn't send your meals anywhere. |
| `login.continueWithout` | Continuar sem conta | Continue without an account |
| `login.signingIn` | Iniciando sessão… | Signing in… |
| `login.error.offline` | Sem internet para iniciar a sessão. Confira a conexão. | No internet to sign in. Check your connection. |
| `login.error.failed` | Não consegui iniciar sua sessão. Confira sua Conta Apple nos Ajustes do iPhone e tente de novo. | I couldn't sign you in. Check your Apple Account in iPhone Settings and try again. |
| `login.welcome` | Olá, | Hi, |
| `login.a11y.welcome %@` | Olá, %@. Sessão iniciada. | Hi, %@. You're signed in. |
| `login.a11y.signedIn` | Sessão iniciada. | You're signed in. |
| `action.tryAgain`, `action.cancel`, `action.ok` (existem) | Tentar de novo / Cancelar / OK | Try Again / Cancel / OK |
| `account.title` | Conta | Account |
| `account.footer.signedOut` | Com a conta, eu chamo você pelo nome. Entrar não envia suas refeições para lugar nenhum. | With an account, I call you by name. Signing in doesn't send your meals anywhere. |
| `account.footer.signedIn` | As refeições são deste iPhone, não da conta. Quem entrar aqui vê as mesmas. | Meals belong to this iPhone, not to the account. Anyone who signs in here sees the same ones. |
| `account.footer.noName` | Ainda não tenho um nome para chamar você. Escolha um em “Como chamar você”. As refeições são deste iPhone, não da conta. | I don't have a name for you yet. Choose one in “What to Call You”. Meals belong to this iPhone, not to the account. |
| `account.name` | Como chamar você | What to Call You |
| `account.name.title` | Como chamo você? | What should I call you? |
| `account.name.message` | Falo esse nome no primeiro prato do dia. Ele fica só neste iPhone. | I say this name with your first plate of the day. It stays only on this iPhone. |
| `account.name.placeholder` | Nome ou apelido | Name or nickname |
| `account.name.save` | Salvar | Save |
| `account.name.failed.title` | Não consegui guardar o nome. | I couldn't save the name. |
| `account.name.failed.body` | Nada mudou. Tente de novo. | Nothing changed. Try again. |
| `account.noName` | Conta Apple | Apple Account |
| `account.method` | Usando Iniciar sessão com a Apple | Using Sign in with Apple |
| `account.signOut` | Sair | Sign Out |
| `account.signOut.title` | Sair da conta? | Sign out? |
| `account.signOut.message` | Suas refeições continuam neste iPhone. | Your meals stay on this iPhone. |
| `account.delete` | Apagar conta | Delete Account |
| `account.delete.title` | Apagar sua conta? | Delete your account? |
| `account.delete.message` | O nome e o identificador saem deste iPhone. Suas refeições não fazem parte da conta e continuam aqui. | Your name and identifier leave this iPhone. Your meals aren't part of the account and stay here. |
| `account.delete.failed.title` | Não consegui apagar sua conta. | I couldn't delete your account. |
| `account.delete.failed.body` | Nada foi apagado. Tente de novo. | Nothing was deleted. Try again. |
| `account.delete.onlyAccount` (fatia 2) | Apagar só a conta | Delete Account Only |
| `account.delete.withMeals` (fatia 2) | Apagar conta e refeições | Delete Account and Meals |
| `account.delete.withMeals.message` (fatia 2) | Não dá para desfazer. “Apagar só a conta” tira o nome e o identificador. Suas refeições continuam aqui e no Apple Saúde. “Apagar conta e refeições” também remove todas as refeições deste iPhone e o que o Prato gravou no Apple Saúde. Dados de outros apps ficam. | This can't be undone. “Delete Account Only” removes your name and identifier. Your meals stay here and in Apple Health. “Delete Account and Meals” also removes every meal on this iPhone and what Prato saved to Apple Health. Data from other apps stays. |
| `account.delete.withMeals.message.healthStays` (fatia 2) | Não dá para desfazer. “Apagar só a conta” tira o nome e o identificador. Suas refeições continuam aqui. “Apagar conta e refeições” também remove todas as refeições deste iPhone. O Prato está sem permissão para apagar tudo no Apple Saúde: o que ele gravou pode continuar lá. | This can't be undone. “Delete Account Only” removes your name and identifier. Your meals stay here. “Delete Account and Meals” also removes every meal on this iPhone. Prato doesn't have permission to delete everything from Apple Health: what it saved may stay there. |
| `account.delete.withMeals.message.onlyPrato` (fatia 2) | Não dá para desfazer. “Apagar só a conta” tira o nome e o identificador. Suas refeições continuam aqui. “Apagar conta e refeições” também remove todas as refeições deste iPhone. | This can't be undone. “Delete Account Only” removes your name and identifier. Your meals stay here. “Delete Account and Meals” also removes every meal on this iPhone. |
| `account.deleted.title` | Conta apagada do Prato | Account deleted from Prato |
| `account.deleted.body` | Falta um passo, que só você pode fazer: parar de usar o Prato na sua Conta Apple. | One step left, and only you can do it: stop using Prato with your Apple Account. |
| `account.deleted.step1` | Abra os Ajustes do iPhone e toque no seu nome. | Open iPhone Settings and tap your name. |
| `account.deleted.step2` | Toque em Iniciar sessão com a Apple. | Tap Sign in with Apple. |
| `account.deleted.step3` | Escolha Prato e toque em Apagar. | Choose Prato and tap Delete. |
| `account.deleted.mealsStay` | Suas refeições continuam neste iPhone. | Your meals stay on this iPhone. |
| `account.deleted.gotIt` | Entendi | Got It |
| `account.deleted.openWeb` | Abrir account.apple.com | Open account.apple.com |
| `account.deleted.withMeals.title` (fatia 2) | Conta e refeições apagadas | Account and meals deleted |
| `account.deleted.withMeals.body` (fatia 2) | As refeições saíram deste iPhone e do Apple Saúde. | Your meals left this iPhone and Apple Health. |
| `account.deleted.healthPending` (fatia 2) | Não consegui apagar no Apple Saúde agora; tento de novo depois. | I couldn't delete from Apple Health now; I'll try again later. |
| `account.deleted.healthMayStay` (fatia 2) | O Prato está sem permissão para apagar tudo no Apple Saúde. O que ele gravou pode continuar lá; apague pelo app Saúde. | Prato doesn't have permission to delete everything from Apple Health. What it saved may still be there; delete it in the Health app. |
| `account.deleted.healthWorking` (fatia 2) | Apagando no Apple Saúde… | Deleting from Apple Health… |
| `account.deleted.mealsFailed` (fatia 2) | Não consegui apagar suas refeições. Elas continuam neste iPhone; você pode apagar uma a uma na lista do dia. | I couldn't delete your meals. They're still on this iPhone; you can delete them one by one in the day list. |
| `account.deleted.withMeals.onlyPrato` (fatia 2) | As refeições saíram deste iPhone. | Your meals left this iPhone. |
| `account.revoked.title` | Sua sessão foi encerrada. | You were signed out. |
| `account.revoked.body` | O acesso do Prato foi removido na sua Conta Apple. Suas refeições continuam aqui. | Prato's access was removed in your Apple Account. Your meals are still here. |
| `speech.weighed.named` | %1$@, cerca de %2$lld calorias. %3$lld gramas de proteína, %4$lld de carboidrato e %5$lld de gordura. | %1$@, about %2$lld calories. %3$lld grams of protein, %4$lld of carbs and %5$lld of fat. |
| `speech.photo.named` | %1$@, entre %2$lld e %3$lld calorias. Cerca de %4$lld gramas de proteína, %5$lld de carboidrato e %6$lld de gordura. | %1$@, between %2$lld and %3$lld calories. About %4$lld grams of protein, %5$lld of carbs and %6$lld of fat. |
| `settings.diagnostics.login.seen` / `.signedIn` / `.skipped` / `.canceled` / `.failed` / `.signedOut` / `.deleted` | Entrada vista / Entrou / Continuou sem conta / Cancelou / Erro ao entrar / Saiu / Apagou a conta | Entry seen / Signed in / Continued without an account / Canceled / Sign-in failed / Signed out / Account deleted |

## Acessibilidade

**VoiceOver**
- Ordem na entrada: "Prato" (cabeçalho) → frase → benefício (ou aviso) → refeições → botão da Apple → "Continuar sem conta". O anel é decorativo e fica oculto.
- O rótulo do botão da Apple é o do sistema.
- O aviso de erro é anunciado e recebe o foco; "Tentar de novo" é o elemento seguinte.
- Sucesso: um anúncio, "Olá, Ana. Sessão iniciada."; a câmera só abre depois dele. Em Ajustes, o foco vai para a linha da pessoa.
- Linha da conta lida junta: "Ana, usando Iniciar sessão com a Apple."
- Conta apagada: foco no título; cada passo lido com seu número.

**Dynamic Type**
- Tamanhos de acessibilidade: o anel vira um glifo de 56 pt ao lado de "Prato", textos à esquerda, conteúdo rola. **Os dois botões ficam fixos na base**, para ninguém precisar rolar até o login.
- O título do botão da Apple cresce com a altura do botão: 56 a 64 pt. O limite evita cortar o título em pt-BR no iPhone SE. É o único texto que não acompanha o maior tamanho.
- "Continuar sem conta" quebra em duas linhas, nunca corta.
- No erro, a tela rola até o aviso.

**Contraste** (calculado; mínimo 4,5:1)

| Par | Contraste |
|---|---|
| Frase (`textPrimary` / `surfaceRaised`) | 15,1:1 |
| Benefício e refeições (`textSecondary` / `surfaceRaised`) | 6,7:1 |
| "Continuar sem conta" (`accent` / `background`) | 12,5:1 |
| Botão da Apple (preto / branco) | 21:1 |
| "Sair" (`accent` / célula `#2C2C2E`) | 8,8:1 |
| "Apagar conta" (`destructive` / célula) | 4,9:1 |

**Outros**
- Alvos de 44 pt ou mais. No SE, tudo cabe sem rolar no texto padrão, inclusive com o aviso de erro.
- Erro tem ícone e texto, nunca só a cor âmbar.
- Voice Control: "Continuar sem conta", "Tentar de novo", "Como chamar você", "Sair", "Apagar conta" são os próprios rótulos.

## Pontos de integração Apple

| Integração | Proposta | Fatia |
|---|---|---|
| Sign in with Apple | Pede só o nome, não o e-mail. Observa o aviso de credencial revogada e confere o estado na abertura | 1 |
| Apple Saúde | Só no apagar completo, com a fila de remoção que já existe | 2 |
| Siri, widget, Live Activity, notificações | Nada. O nome não aparece fora do app | — |

## Checagem 3S

| S | Passa? | Por quê |
|---|---|---|
| **Simples** | Sim | Uma tela, uma ação principal, nenhum campo; um toque para pular |
| **Sexy** | Sim | Anel do ícone que se fecha e vira o obturador, vidro no aviso, haptic no fechamento |
| **Surpreende** | Sim, **com a fala na mesma fatia** | "Ana, cerca de 640 calorias". Se a fala sair da fatia 1, `login.benefit` sai junto e a tela volta a ser um login comum |

## Plano de validação (5 pessoas)

Perfil: 5 adultos que comem fora; pelo menos 2 que nunca viram o app e 1 que usa VoiceOver ou texto grande. Build Dev em aparelho.

| Tarefa | Observar | Sucesso |
|---|---|---|
| 1. "Abra o app e registre este prato." | Entra ou pula? Quanto demora para decidir? | 5 de 5 chegam à câmera sem ajuda, decisão em até 10 s |
| 2. "O que acontece se você não entrar?" | Acha que perde algo? | 4 de 5 dizem que o app funciona igual |
| 3. "Entrar na conta faz o que com suas refeições?" | Supõe backup, envio ou nuvem? | 4 de 5 respondem que nada muda ou nada é enviado. Com 2 erros, reescrever a linha |
| 4. Ouvir o primeiro resultado com o nome | Reação sem pergunta nossa | 3 de 5 reagem ou comentam |
| 5. "Apague sua conta." | Acha em Ajustes? Entende que falta um passo na Apple? | 4 de 5 apagam em até 20 s e explicam o passo restante |

## Mapa critério de aceite → tela/estado

| # | Cenário do PRD | Tela / estado | Fatia |
|---|---|---|---|
| 1 | Entrar na primeira abertura | Entrada "Sucesso com nome" → Câmera; Conta "Com sessão" | 1 |
| 2 | Continuar sem conta | Entrada → Câmera em 0,35 s | 1 |
| 3 | Fechar o app sem decidir | Entrada "Padrão" de novo | 1 |
| 4 | Ouvir o resultado com o nome | Prato, tabela da fala | 1 |
| 5 | O nome não vem | Entrada "Sucesso sem nome"; Conta "sem nome" | 1 |
| 6 | Cancelar | Entrada e Conta "Cancelado" | 1 |
| 7 | Sem internet ao entrar | Entrada e Conta "Sem internet" | 1 |
| 8 | Sem internet já com conta | Conta "Offline com sessão"; aviso 4 não aparece | 1 |
| 9 | Entrar com refeições já salvas | Conta "Acabou de entrar"; Hoje não muda | 1 |
| 10 | Sair | Sair | 1 |
| 11 | Outra pessoa entra no mesmo iPhone | Rodapé da Conta "Com sessão" | 1 |
| 12 | Apagar só a conta | Apagar conta → Conta apagada | 1 |
| 13 | Desistir de apagar | Apagar conta, Cancelar | 1 |
| 14 | Apagar conta e refeições | Apagar conta (fatia 2) → "Conta e refeições" | 2 |
| 15 | Apple Saúde não apaga na hora | Conta apagada "Apple Saúde não apagou agora" | 2 |
| 16 | Acesso revogado na Conta Apple | Aviso de acesso removido | 1 |
| 17 | Reinstalar o app | Entrada "Padrão", sem sessão | 1 |
| 18 | VoiceOver e texto grande | Acessibilidade | 1 |
| 19 | Flag desligada | Entrada e Conta não existem | 1 |
| 20 | Escolher um nome quando a Apple não entregou | Como chamar você "Sem nome" → "Salvo" | 3 |
| 21 | Trocar o nome por um apelido | Como chamar você "Salvo" | 3 |
| 22 | Apagar o nome e continuar com a conta | Como chamar você "Salvo" com campo vazio; Conta "sem nome" | 3 |
| 23 | Desistir de trocar o nome | Como chamar você "Cancelado" | 3 |
| 24 | O nome novo não pôde ser guardado | Como chamar você "Falha ao guardar" | 3 |

Todos os 24 cenários estão cobertos.

### Lacunas e desvios em relação ao PRD

1. **Quem sai e entra de novo pode perder o nome.** A Apple só manda o nome na primeira autorização, e "Sair" o apaga (RN10). Sem revogar o acesso na Conta Apple, a pessoa volta como "Conta Apple" e não ouve mais o nome. **Resolvido** [DECISÃO REVERSÍVEL]: "Escolher como ser chamado" (fatia 3) entra na primeira entrega.
2. **Uma linha a mais que "uma frase" (RN3).** A linha de benefício foi acrescentada porque a HIG pede explicar o valor do login.
3. **"Só neste iPhone" e o Apple Saúde.** Quem liga o Saúde grava nele calorias e macros, e o Saúde pode sincronizar pelo iCloud. **Resolvido** [DECISÃO REVERSÍVEL]: a frase passa a "Entrar não envia suas refeições para lugar nenhum."
4. **iPhone sem Conta Apple.** Não há cenário no PRD; tratado como "Outra falha".
5. **Modo silencioso.** O iOS não informa a chave lateral, então a primeira fala do dia pode ser gasta sem som. Por isso o nome aparece também na legenda.
6. **Falha ao apagar os dados locais.** Sem cenário no PRD; o design acrescenta o alerta.

## Premissas

- "Tela padrão" é logo, frase e botões, com só a Apple como método.
- As boas-vindas de 0,9 s não atrasam a primeira refeição. Medir no teste.
- Na linha da conta, "Sair" vem antes de "Apagar conta", sem tela intermediária.
- O aviso de acesso removido some em 6 s, como o do Apple Saúde.

## Perguntas em aberto

1. ~~Editar o nome já na fatia 1?~~ **Sim** [DECISÃO REVERSÍVEL] (lacuna 1).
2. **A entrada na abertura ou depois da primeira refeição?** O design serve aos dois casos; mudar só troca o momento em que ela aparece (pergunta 3 do PRD).
3. ~~"Só neste iPhone" ou a alternativa da lacuna 3?~~ **A alternativa** [DECISÃO REVERSÍVEL].
