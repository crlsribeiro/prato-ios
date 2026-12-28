# Login — Entrega

> Slug: `login` · Pilar 5 (Entrega, Métricas & Feedback) · Fatias 1, 2 e 3 do [PRD](01-prd.md) · Base: [02-design.md](02-design.md), [03-arquitetura.md](03-arquitetura.md), [04-dev.md](04-dev.md)
>
> **O plano de promoção é um só** e continua em [so-foto-sem-peso/05-entrega.md](../so-foto-sem-peso/05-entrega.md). Aqui fica só o que é do login: o que falta, como ligar a flag, como voltar atrás e os textos.

## Veredito

| Para onde | Pronto? | Motivo |
|---|---|---|
| Código em `develop` | **Sim** | PRs #64 a #78 mergeados, cada um com os checks verdes. 487 testes no app, 122 no Core e 62 no DesignSystem |
| Seu iPhone (Dev) | **Pronto para testar** | Falta ligar a capability no App ID de Dev e uma linha local ([Parte 1](#parte-1-dev-no-seu-iphone)) |
| QA, com o login **desligado** | **Não** | O login não acrescenta bloqueio, mas os checklists das três fatias anteriores e o portal da Apple seguem pendentes |
| QA, com o login **ligado** | **Não** | L1 a L13 não foram feitos. Login, revogação e assinatura nunca rodaram em um iPhone |
| App Store, com o login ligado | **Não** | Tudo acima, mais: TestFlight, política publicada, limpeza dos dados no [rollback](#como-voltar-atrás) e decisão sobre a [revogação](#revisão-da-app-store) |

**Recomendação:** a primeira promoção e a versão 1.0.0 vão com `FF_LOGIN = NO`. O login liga em QA num build seguinte e chega à loja numa **atualização**, que permite liberação gradual. É a sugestão do PRD (pergunta 5). O código vai junto, desligado e sem o entitlement.

Nenhum PR para `qa` ou `main` foi aberto.

## Checklist de prontidão (release readiness)

- [x] **Critérios de aceite cobertos por teste.** Os 24 cenários estão no [mapa cenário → teste](04-dev.md#cenário--teste). O 18 (VoiceOver e texto grande) é teste de UI local mais L11.
- [x] **Build e testes verdes.** O PR #78 passou nos 6 checks, com o mesmo conteúdo de `605c6a4`. O push de `develop` nesse commit também terminou verde (28/12/2026). Conferir de novo se entrar código antes da promoção.
- [x] **Feature flag com default seguro.** `FF_LOGIN`: Dev `YES`, QA e Prod `NO`; valor ausente conta como desligado.
- [ ] **Erro, vazio e offline.** Testados no código e no simulador. Faltam L4, L8, L10 e L12.
- [ ] **Acessibilidade.** Faltam L5, L9, L11 e L13.
- [x] **Privacy Manifest e permissões.** Nenhuma permissão nova; nada coletado; `CA92.1` cobre as preferências.
- [ ] **Assinatura.** O CI não assina o app. Faltam L1, L2 e um archive de QA.
- [ ] **Versão e build.** Hoje `0.1.0 (1)`, nunca enviado. Cada envio pede um número maior.
- [ ] **Riscos de revisão.** Levantados [abaixo](#revisão-da-app-store); falta a sua decisão sobre a revogação.

## Passo a passo do dono

### Parte 1: Dev no seu iPhone

1. Antes de mexer no portal, instale o **Prato Dev** como está e faça o **L1**. Ele prova que nada quebrou para quem não ligou o login.
2. Entre em [developer.apple.com/account](https://developer.apple.com/account) > Certificates, Identifiers & Profiles > **Identifiers** e abra `app.carlosribeiro.prato.dev`.
3. Marque **Sign in with Apple**, como **primary App ID**, e salve. Confira também o **HealthKit**.
4. Faça o mesmo em `app.carlosribeiro.prato.qa` e `app.carlosribeiro.prato`. Mudar um App ID [invalida os perfis que o usam](https://developer.apple.com/help/account/identifiers/enable-app-capabilities/); ligando HealthKit e login na mesma visita, você refaz os perfis uma vez só. Isso não liga o login em QA nem em Prod.
5. Se a assinatura for manual, gere os perfis de novo. Se for automática, o Xcode costuma renovar sozinho.
6. No `Config/Local.xcconfig`, abaixo do seu `DEVELOPMENT_TEAM`, acrescente:
   ```
   APP_ENTITLEMENTS[config=Dev] = App/PratoSignIn.entitlements
   ```
7. Rode `xcodegen generate`, abra o projeto, escolha o scheme **Prato-Dev** e o seu iPhone, e toque em Run.
8. Siga o [checklist em aparelho](#checklist-em-aparelho-ordem-prática). Se algo falhar, anote o item, o iPhone e o iOS: vira um `fix:` com teste.

### Parte 2: QA e TestFlight

1. Feche o [gate do plano único](../so-foto-sem-peso/05-entrega.md#gate-de-promoção-develop--qa) e dê o OK para o PR `develop → qa`, com o login desligado. O merge é seu.
2. No App Store Connect, crie o app do **Prato QA** (`app.carlosribeiro.prato.qa`). Ele é separado do app da loja.
3. Archive com **Prato-QA** e envie ao TestFlight interno.
4. Com L1 a L13 marcados e o build anterior estável, peça o PR que [liga o login em QA](#plano-da-flag). Depois: promoção, build com número maior e novo envio.
5. Instale esse build e repita **L2, L8 e L10**: o App ID e o perfil são outros.
6. Antes do TestFlight externo, publique a [política de privacidade](#política-de-privacidade). O primeiro build externo passa por uma [revisão da Apple](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/).

### Parte 3: App Store

1. Publique a 1.0.0 pelo plano único, com o login desligado.
2. Decida o que fazer se a Apple recusar a [revogação manual](#revisão-da-app-store).
3. Peça o PR de limpeza da conta (condição do [rollback](#como-voltar-atrás)) e, depois, o PR que liga o login em Prod.
4. Dê o OK e faça o merge de `develop → qa` e `qa → main`.
5. No App Store Connect: notas de versão, nota ao revisor, URL da política e respostas de privacidade, todas prontas abaixo.
6. Archive com **Prato-Prod**. Envie com **liberação manual** e **liberação gradual** ligadas.

## Checklist em aparelho (ordem prática)

Os textos completos de L1 a L13 estão no [04-dev.md](04-dev.md#checklist-em-aparelho); marque lá. Aqui só a ordem e o que preparar.

**Três cuidados que evitam repetir trabalho:**

- **A Apple manda o nome só na primeira autorização.** Para recebê-lo de novo, remova o Prato na Conta Apple (L8 e L10 fazem isso).
- **Qualquer fala automática gasta o "primeiro prato do dia", mesmo sem conta.** Faça o L5 antes de testar outros pratos. Para repetir no mesmo dia, apague o app, instale, entre e escolha o nome em "Como chamar você".
- **L12 apaga todas as refeições do Prato-Dev e as do Apple Saúde.** Deixe para o fim, depois dos checklists das outras fatias.

| Ordem | Item | Preparação |
|---|---|---|
| 1 | L1 e L9 (caminho sem conta) | App recém-instalado, **sem** a linha local. Depois faça os passos 2 a 7 da Parte 1 |
| 2 | L4 | App reinstalado, com a linha local, antes do primeiro login |
| 3 | L9 (caminho com conta) e L2 | Voltar a internet e entrar; é aqui que o nome chega |
| 4 | L5 | Logo em seguida, antes de qualquer outro prato |
| 5 | L7 | Reiniciar o iPhone, uma vez em modo avião |
| 6 | L3 | Depois, dar um nome em "Como chamar você" |
| 7 | L6 | Aproveitar a reinstalação para repetir o L9 com Reduzir Movimento e o L5 com fone |
| 8 | L10 | Duas vezes: app aberto e app fechado. Anotar `revoked` ou `notFound` |
| 9 | L8 | Conferir com que nome o app Dev aparece na lista da Apple: o texto diz "Prato" |
| 10 | L11 | VoiceOver ligado, passando pela entrada, falha, cartão e conta apagada |
| 11 | L13 e L12 | Com refeições já no Apple Saúde. Conferir a tela (L13) antes de confirmar (L12). Repetir sem a permissão |

**Se L10 vier como `notFound` com o app fechado,** a sessão continua aberta, porque na abertura só `revoked` a encerra. É uma decisão da arquitetura (L7 dos ADRs) a rever antes de ligar em QA.

## Plano da flag

A flag é **de build**: ligar ou desligar exige um build novo e, na loja, outra revisão. Não há botão remoto.

| Ambiente | Hoje | Liga quando | PR em `develop` |
|---|---|---|---|
| Dev | `YES` | — | — |
| QA | `NO` | L1 a L13 marcados; capability e perfil de QA prontos; build anterior no TestFlight interno sem falha grave | `chore(flags): turn on login in qa` |
| Prod | `NO` | Critérios do TestFlight externo; limpeza da conta mergeada; política publicada; decisão sobre a revogação; 1.0.0 no ar | `chore(flags): turn on login in prod` |

Cada PR muda **duas linhas** do mesmo arquivo (`Config/QA.xcconfig` ou `Config/Prod.xcconfig`): `FF_LOGIN = YES` e `APP_ENTITLEMENTS = App/PratoSignIn.entitlements`. `SigningConfigurationTests` reprova a flag sem o entitlement.

### Etapas e critérios

Metas numéricas são **premissas** do PRD ou do plano único, não resultados.

| Etapa | Avançar se | Voltar se |
|---|---|---|
| TestFlight interno, 1 semana | Todos chegam à câmera pelos dois caminhos; nenhuma falha de login com internet; nenhuma refeição some ao entrar, sair ou apagar só a conta | Login não abre, refeição perdida ou crash |
| TestFlight externo, 2 semanas | Crash-free ≥ 99,5%; login concluído ≥ 95%; primeira refeição sem queda em relação ao build sem a entrada | Crash-free < 99%, ou menos de 15% entram: o login sai da abertura e fica só em Ajustes |
| Loja, liberação gradual | Crash-free ≥ 99,5% e nenhum relato de login travado ou dado que não apaga | Pausar: crash novo em `AccountSession` ou `LoginScreen`, ou relato confirmado |

A [liberação gradual](https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases/) leva 7 dias: 1%, 2%, 5%, 10%, 20%, 50% e 100%, com até 30 dias de pausa no total. Ela só segura a atualização **automática**: quem atualizar à mão recebe o login já no primeiro dia.

## Como voltar atrás

| Onde | Como | Tempo |
|---|---|---|
| TestFlight | Expirar o build, ou enviar outro com a flag desligada | Minutos ou horas |
| Loja | Pausar a liberação gradual; enviar build com `FF_LOGIN = NO` e `APP_ENTITLEMENTS = App/Prato.entitlements` | Pausa na hora; o build depende da revisão |
| Login recusado na revisão | O mesmo build com a flag e o entitlement desligados | Nova revisão |

### O que acontece com quem já entrou

Conferido em `AppComposition`, `AccountSession`, `KeychainAccountStore` e `AccountPreferences`. Com a flag desligada, a sessão nem é criada:

| O quê | Com a flag desligada | Se ela voltar a ligar |
|---|---|---|
| Refeições e Apple Saúde | Nada muda; a refeição não tem dono | Nada muda |
| Entrada e Ajustes > Conta | Somem; o app abre na câmera | Conta volta; a entrada não reaparece para quem já decidiu |
| Fala | Sem o nome | O nome volta |
| Nome e identificador | **Continuam no Keychain, sem uso** | A pessoa volta logada, sem aviso |
| Sair e apagar conta | **Não há como fazer pelo app** | Voltam |
| Acesso na Conta Apple | Continua; só a pessoa remove | Se ela removeu nesse meio-tempo, a sessão termina quando a Apple responder `revoked` |

**Problema a resolver antes de Prod:** desligar a flag prende o nome e o identificador no iPhone de quem entrou, sem botão para apagar. Nem apagar o app resolve: no experimento da arquitetura, o item do Keychain sobreviveu à desinstalação. Duas saídas:

1. **Recomendada:** com a flag desligada, o app apaga o item do Keychain uma vez na abertura. É um PR pequeno. O custo: se a flag voltar, a pessoa entra de novo, provavelmente sem o nome.
2. No rollback, esconder só a entrada e manter Ajustes > Conta. Não serve se o motivo for a revisão ou o próprio login.

**Não combine** login ligado com `healthKitSync` desligado depois que alguém já gravou no Saúde: sem o coordenador, "Apagar conta e refeições" não apaga no Apple Saúde nem avisa que algo ficou lá.

## Notas de versão

Só para a atualização que ligar o login.

**PT-BR**
> Inicie sessão com a Apple e o Prato chama você pelo nome no primeiro prato do dia.
> É opcional: sem conta, tudo funciona igual.
> Mudou de ideia? Apague a conta em Ajustes, com ou sem as refeições.

**EN**
> Sign in with Apple and Prato calls you by name with your first plate of the day.
> It's optional: without an account, everything works the same.
> Changed your mind? Delete your account in Settings, with or without your meals.

**Captura sugerida:** o resultado com a legenda "Ana, cerca de 590 calorias…" ([04](screenshots/04-prato-fala-com-nome.png)), refeita em aparelho e sem o selo DEV. Não prometer backup, sincronização nem recuperação de refeições.

**O que testar (TestFlight):**
> Na primeira abertura, entre com a Apple ou continue sem conta, como preferir. Se entrar, ouça o primeiro prato do dia. Depois de uma semana, mande um print de Ajustes > Conta e outro do Diagnóstico.

## Revisão da App Store

Regras lidas no site da Apple em 28/12/2026.

| Regra | O que a Apple pede | O que o código faz | Risco |
|---|---|---|---|
| [5.1.1(v)](https://developer.apple.com/app-store/review/guidelines/#data-collection-and-storage) | Deixar usar sem login quando a conta não é essencial; oferecer exclusão dentro do app | "Continuar sem conta" na entrada; Ajustes > Conta > Apagar conta | Baixo |
| [Exclusão de conta](https://developer.apple.com/support/offering-account-deletion-in-your-app/) | Opção fácil de achar; apagar a conta e os dados associados; desativar não basta; confirmar é permitido | Apaga nome e identificador na hora, também offline. Com refeições salvas, oferece apagar tudo | Baixo |
| Mesma página: revogação | "Apps that support Sign in with Apple **should** use the Sign in with Apple REST API to revoke user tokens" | Não revoga: não há servidor | **Médio** |
| [TN3194](https://developer.apple.com/documentation/technotes/tn3194-handling-account-deletions-and-revoking-tokens-for-sign-in-with-apple) | Sem token nem código de autorização: apagar os dados, orientar a pessoa a revogar à mão e reagir ao aviso de credencial revogada | Faz os três | Reduz o risco acima |
| [2.1(a)](https://developer.apple.com/app-store/review/guidelines/#app-completeness) | Testar em aparelho antes de enviar e dar acesso de demonstração se houver login | Não há senha a fornecer: a nota explica. **Aparelho: pendente** | Alto até o checklist |
| [4.8](https://developer.apple.com/app-store/review/guidelines/#login-services) | Alternativa equivalente para quem usa login de terceiros | Só há o da Apple | Não se aplica |

**O ponto fraco, sem rodeio:** o TN3194 descreve o caminho manual para quem **não tem** o token nem o código de autorização. A Apple entrega esse código no login, e o Prato escolhe não lê-lo. Um revisor pode aceitar ou pedir a revogação automática; só o envio responde.

**Se recusarem,** a escolha é sua:
- criar um serviço mínimo só para revogar, o que acaba com o "sem servidor" e obriga a rever política e privacidade; ou
- enviar sem o login.

Os três passos que o app mostra depois de apagar batem com a [página atual da Apple em português](https://support.apple.com/pt-br/102571): Ajustes, seu nome, "Iniciar sessão com a Apple", escolher o app, "Apagar". O L8 confirma no iPhone.

### Nota ao revisor

Substitui a última frase da [nota do plano único](../so-foto-sem-peso/05-entrega.md#impacto-na-revisão-de-app-store) ("No data leaves the device; there is no account and no server."). Só vale com `FF_LOGIN = YES` em Prod.

> Sign in with Apple is optional: tap "Continue without an account" on the first screen and every feature works. No demo account is needed; you can also sign in with any Apple Account. We request only the name, used to greet the person in the first spoken result of the day.
> There is no server. The name and the Apple user identifier are stored only in the device Keychain. The app does not read, store or send the identity token or the authorization code.
> To delete the account: Today > Settings > Account > Delete Account. If there are saved meals, the person can also delete them, including what Prato saved to Apple Health. As we hold no token to revoke, we follow the manual steps in TN3194: the app deletes the local account data, shows how to stop using Sign in with Apple in the Apple Account settings, and responds to the credential revoked notification.

### Respostas de privacidade (App Privacy)

**Resposta: "Dados não coletados".** Para a Apple, [coletar](https://developer.apple.com/app-store/app-privacy-details/) é transmitir para fora do aparelho de um modo que dê acesso a você ou a parceiros. O que só é processado no aparelho não se declara.

| Dado | O que o código faz | Declarar? |
|---|---|---|
| Nome | Pedido à Apple ou digitado; fica no Keychain, sem sincronizar | Não |
| Identificador da Apple | Fica no Keychain; não aparece em tela nem em log | Não |
| E-mail | Nunca é pedido | Não |
| Contadores do login | Em `UserDefaults`, também em Prod, onde ninguém os vê; não são enviados | Não |
| Refeições e fotos | Sem mudança com o login | Não |
| Rastreamento | Não há | Não |

Conferido: não há SDK externo nem código que envie dados pela rede. O login só usa a rede pelo sistema da Apple, para checar se há conexão e para abrir `account.apple.com` no navegador, quando a pessoa toca. Refazer a conferência no envio.

### Política de privacidade

Com o login ligado, troca o **item 1** do [conteúdo mínimo](../salvar-apple-saude/05-entrega.md#revisão-de-app-store-healthkit). Os outros itens continuam, e a página precisa ser publicada por você.

> **PT-BR:** A conta é opcional e usa Iniciar sessão com a Apple. O Prato pede só o seu nome. O nome e o identificador que a Apple entrega ficam guardados neste iPhone e não são enviados a nós. O Prato não tem servidor nem SDK de terceiros. Para apagar: Hoje > Ajustes > Conta > Apagar conta; você escolhe se apaga também as refeições. Para remover o acesso na Apple: Ajustes do iPhone > seu nome > Iniciar sessão com a Apple > Prato > Apagar. Se você usa o backup do iPhone, os dados do app podem fazer parte dele.

> **EN:** The account is optional and uses Sign in with Apple. Prato asks only for your name. The name and the identifier that Apple provides are stored on this iPhone and are not sent to us. Prato has no server and no third-party SDK. To delete it: Today > Settings > Account > Delete Account; you choose whether to delete your meals too. To remove the access at Apple: iPhone Settings > your name > Sign in with Apple > Prato > Delete. If you use iPhone backup, the app's data may be part of it.

A frase do backup é nova: o Prato não exclui o banco de refeições do backup do iPhone. Por isso, evite "tudo fica só no seu iPhone" nos textos da loja, inclusive nas notas da 1a.

## Métricas

Sem servidor, **não há funil de login em produção**. As fontes são o Diagnóstico (só Dev e QA, por print), os testes com pessoas e o que a Apple mostra no TestFlight, no App Store Connect e no Xcode Organizer. Ainda não há nenhum resultado: os números das capturas de tela vêm de testes simulados.

| Métrica | Tipo (uso/saúde/negócio) | Evento/fonte | Meta (premissa) | Alerta se (premissa) |
|---|---|---|---|---|
| **North Star:** pessoas com a conta ativa 7 dias depois da entrada | Negócio | Print de Ajustes > Conta no dia 7 ÷ testadores que viram a entrada | ≥ 40% | < 40% no fim do teste externo |
| Ativação: pessoas que entram | Uso | Testadores com "Entrou" > 0 ÷ com "Entrada vista" > 0 | Sem meta no PRD | < 15% |
| Login concluído | Saúde | Entrou ÷ (Entrou + Erro ao entrar); "Cancelou" fica fora | ≥ 95% | < 95% |
| **Momento uau:** ouvir o próprio nome | Uso | Teste com 5 pessoas ([design, tarefa 4](02-design.md#plano-de-validação-5-pessoas)). Não há contador | 3 de 5 reagem ou comentam | 0 ou 1 de 5 |
| Primeira refeição no dia da instalação | Uso | Relato no TestFlight, comparado ao build sem a entrada | Não cair | Queda |
| "Continuar sem conta" até a câmera | Uso | Vídeo de tela em aparelho | ≤ 1 s | > 1 s |
| Entendem que falta um passo na Apple | Uso | Teste com 5 pessoas (design, tarefa 5) | 4 de 5 | ≤ 2 de 5 |
| Instalações e retenção | Negócio | App Analytics, só de quem aceita compartilhar | Meta do plano único | Queda depois da atualização, sem provar que a causa é o login |
| Crash-free, hangs e abertura | Saúde | TestFlight e Xcode Organizer | ≥ 99,5%; nenhum hang > 2 s; < 1 s | < 99%; qualquer hang > 2 s; p90 > 2 s |

**Limites dos contadores**, para não ler errado:

- "Entrada vista" soma cada vez que a tela aparece; conte pessoas, não o total.
- "Entrou" junta a entrada e Ajustes, e soma de novo a cada novo login.
- "Apagou a conta" não diz se as refeições foram junto.
- Sessão encerrada pela Apple e fala com o nome não têm contador.
- Reinstalar zera tudo.

## Review (roteiro de demo de 5 minutos)

Preparação: iPhone com o build Dev assinado, Prato removido da Conta Apple, app recém-instalado, silencioso desligado, nenhuma fala no dia, Apple Saúde pronto.

1. **(0:00–0:30) A chegada.** Abrir o app: o anel do ícone se desenha. "Uma tela, uma vez, um toque para pular."
2. **(0:30–1:15) Entrar.** Iniciar sessão com a Apple: o anel se fecha, "Olá, Ana", e vira o botão da câmera.
3. **(1:15–2:15) Momento uau.** Fotografar, calcular e ficar em silêncio: "Ana, cerca de…". O segundo prato sai sem o nome.
4. **(2:15–2:50) Do seu jeito.** Ajustes > Conta > "Como chamar você": trocar por um apelido.
5. **(2:50–4:10) Sair sem deixar rastro.** "Apagar conta e refeições": some do Prato e do app Saúde; mostrar os três passos na Apple.
6. **(4:10–4:40) Sem conta.** Reinstalar e tocar em "Continuar sem conta": tudo funciona.
7. **(4:40–5:00) Fechamento.** "Sem servidor. O nome mora só neste iPhone." Dizer o que falta: aparelho, política e a resposta da Apple.

## Retrospectiva

Os fatos abaixo vêm do repositório e do CI. Notas e ações são do dono, depois do teste em aparelho.

**O que funcionou**
- 15 PRs pequenos, cada um com `develop` lançável e a flag desligada fora de Dev.
- Entitlement por ambiente, decidido na arquitetura: o problema do HealthKit na fatia 2 não se repetiu.
- Testar em disco e no Apple Saúde do simulador achou um erro que os testes em memória não mostravam: depois de uma falha, a lista de refeições parecia vazia.
- Pensar no nome que a Apple só manda uma vez trouxe "Como chamar você" para a primeira entrega.

**O que travou o fluxo (em qual pilar)**

| Pilar | O que travou | Evidência |
|---|---|---|
| 4 Dev | **Falta de máquina macOS no GitHub.** Não era erro de código; bastou reexecutar o job | 8 dos 15 PRs (#65, #69, #71, #73, #74, #75, #76 e #78) precisaram reexecutar; o #75, duas vezes. O job também não rodou nos pushes de #62, #69 e #70 em `develop` |
| 4 Dev | **Swift 6.1 no CI e Xcode 27 no Mac.** O código compilava no Mac e falhava no CI | `weak let` em um teste (#75) e isolamento da main em `TodayPill` (#78). É a quarta entrega seguida com esse problema |
| 5 Entrega | **Nada foi testado em iPhone.** Já são quatro entregas em `develop`, com `qa` vazio | L1 a L13 e os checklists anteriores, todos em aberto |
| 3 Arquitetura | O rollback deixa a conta presa no Keychain | Estava anotado como débito, mas sem o efeito para a pessoa: não há como apagar |

**O 3S se manteve?**

| S | Nota | O que observar |
|---|---|---|
| Simples (uma tela, uma vez, um toque para pular) | _ /5 | A entrada atrasou alguém com o prato na mão? |
| Sexy (o anel do ícone vira o obturador) | _ /5 | Haptic e fluidez no L9 |
| Surpreende (o app fala o seu nome) | _ /5 | Alguém reagiu sem ser perguntado? |

**Perguntas para conduzir a retro**
1. Por que a quarta entrega começou sem nenhum teste em aparelho das anteriores? O que impede de verdade?
2. O login valeu o que custou, já que não guarda nem recupera refeições?
3. A tela na abertura ajuda ou atrapalha? A Apple sugere adiar o login.
4. O nome por dia encanta ou cansa depois de uma semana?
5. Vale pagar por uma máquina de CI mais previsível, ou reexecutar basta?

**Ações para o próximo ciclo**

| Ação | Dono | Prazo |
|---|---|---|
| Fazer os checklists em aparelho, começando pelas fatias anteriores | Dono | A definir |
| Decidir a versão do Xcode no CI | Dono | A definir |
| Limpar a conta quando a flag desliga | Dev | Antes de ligar em Prod |

## Aprendizados para o próximo ciclo (entradas para o Pilar 1 da próxima fatia)

1. **Aparelho antes de código novo.** A próxima fatia só começa com um build no TestFlight interno.
2. **O CI deve usar um Xcode que a loja aceita.** Desde 28/04/2026 a Apple [exige Xcode 26 ou mais novo](https://developer.apple.com/news/upcoming-requirements/) nos envios. O CI usa o 16.4: hoje, o compilador que gera o app da loja nunca passa pelo CI.
3. **Todo PRD com flag responde: "o que acontece com os dados de quem já usou, se ela desligar?"**
4. **Identidade sem servidor tem teto.** Se as pessoas esperarem backup, a resposta é outro PRD (opção C).

**Candidatos, por prioridade:**

| # | Candidato | Por quê |
|---|---|---|
| 1 | Checklists em aparelho e primeira promoção | Libera as quatro entregas |
| 2 | Apagar a conta do Keychain com a flag desligada | Condição para ligar em Prod |
| 3 | CI com Xcode 26 ou mais novo | Fim das diferenças de compilador |
| 4 | Rever o `notFound` na abertura, conforme o L10 | A sessão pode continuar depois da revogação |
| 5 | Contadores de fala com o nome, sessão encerrada e conta apagada com refeições | O momento uau hoje só se mede por entrevista |
| 6 | Backup das refeições, com PRD próprio | É a dor real que o login não resolve |

## Registro

- 2026-12-28 — Pilar 5, plano de entrega do login. Branch `docs/login-delivery` · [PR #79](https://github.com/crlsribeiro/prato-ios/pull/79). PR `develop → qa`: **não aberto** (aguarda os checklists em aparelho e o OK do dono).
