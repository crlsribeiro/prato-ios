# Foto do prato com peso falado — Entrega

> Slug: `foto-prato-peso-falado` · Pilar 5 (Entrega, Métricas & Feedback) · Fatia: **1a** (chips + peso digitado + fala + salvar local) · Base: [01-prd.md](01-prd.md), [02-design.md](02-design.md), [03-arquitetura.md](03-arquitetura.md), [04-dev.md](04-dev.md)

**Status: NÃO PRONTO para QA até o checklist de aparelho.**

> **Atualização 2026-12-14:** o plano único de promoção (1a + fatia 2 + fatia 3, gate e flags de cada build) está em [so-foto-sem-peso/05-entrega.md](../so-foto-sem-peso/05-entrega.md). Os checklists deste documento continuam valendo.

O código da fatia 1a está completo em `develop` (tarefas 1a-01 a 1a-14, PRs #9 a #22, mais os docs #6 a #8), com 152 testes em 30 suítes passando no CI (iOS build and tests, Package tests Linux, SwiftLint `--strict`, Secrets scan, SonarCloud). O que falta é o que o simulador não consegue provar: áudio com silencioso e fone, VoiceOver real, abertura < 1 s e câmera real. A fala é o momento uau; promover sem validar o áudio no aparelho é arriscar justamente a parte que precisa surpreender.

O PR de promoção `develop → qa` (`chore(release): promote plate photo and spoken weight to qa`) **só será aberto depois do OK do usuário** com o checklist de aparelho marcado.

## Checklist de prontidão (release readiness)

- [x] **Critérios de aceite da fatia cobertos por teste.** Cenários da 1a com tag `acceptance`: "Resultado com peso digitado", "Peso em quilos", "Peso fora da faixa", "Corrigir alimentos", "Modo silencioso sem fone" (política), "VoiceOver ativo" (um anúncio), "Confirmar e salvar" (parte local), "Desfazer", "Câmera negada", "Dia vazio". Cenários do Saúde, só foto e leitura do visor são das fatias 2, 3 e 4. "Modo silencioso sem fone" e "VoiceOver ativo" dependem também do aparelho (itens A1 e A7 abaixo).
- [x] **Build e testes verdes.** PR #22: todos os checks verdes. `swiftlint lint --strict` sem violações. UI test local (`Prato-UITests`) passou no iPhone 17 simulador. Conferir que o CI de push em `develop` do merge do #22 terminou verde (estava na fila em 2026-12-07).
- [x] **Feature flag criada e com default seguro.** As 4 flags das próximas fatias (`plateRecognition`, `healthKitSync`, `skipWeight`, `scaleScan`) existem e estão **desligadas em QA e Prod** (só Dev liga). A fatia 1a é o fluxo base e **não tem flag** por decisão da arquitetura (D14). Consequência: o rollback da 1a não é por flag (ver Plano de rollback). A preferência "Falar resultado" funciona como desligador da voz pelo próprio usuário.
- [ ] **Estados de erro/vazio/offline conferidos.** No código e nos testes: câmera negada, câmera indisponível, peso vazio/fora da faixa/ilegível, falha de armazenamento (alerta), armazenamento temporário (aviso no Hoje), dia vazio de hoje e de dia passado. Offline não se aplica: o app não usa rede. **Falta:** conferir câmera negada e indisponível com câmera real (item B2).
- [ ] **Acessibilidade (VoiceOver, Dynamic Type).** Rótulos, ações do VoiceOver ("Apagar"), anúncio único e `PermissionCard` que rola em Dynamic Type grande estão no código e em testes. **Falta:** passar o fluxo inteiro com VoiceOver e com o maior tamanho de acessibilidade num iPhone (itens A7 e B3).
- [x] **Privacy Manifest e textos de permissão.** `PrivacyInfo.xcprivacy` sem rastreamento e sem coleta; `UserDefaults` com motivo `CA92.1`; `NSCameraUsageDescription` em en + pt-BR, com teste de regressão do Info.plist. **Falta (manual):** App Privacy no App Store Connect = "Dados não coletados" (ver Ações manuais).
- [ ] **Versão e build number atualizados.** Hoje: `MARKETING_VERSION = 0.1.0`, `CURRENT_PROJECT_VERSION = 1` (`Config/Base.xcconfig`). Serve para o **primeiro** upload de QA. Cada novo upload para o TestFlight precisa de build number maior (2, 3...). Decidir se a versão de loja será `1.0.0` antes do PR `qa → main`.
- [ ] **Riscos de App Review revisados.** Revisados neste documento (abaixo); falta o usuário confirmar os itens que dependem dele (política de privacidade, nome na loja, capturas).

### Checklist em iPhone físico (para o usuário marcar)

Fazer com o build **Prato-Dev** ou **Prato-QA** instalado por cabo num iPhone com iOS 18 ou mais novo, idioma pt-BR. Anote o modelo do iPhone e a versão do iOS no PR de promoção.

**A. Áudio e voz (tarefa 1a-12)**

- [ ] A1. Silencioso ligado, sem fone: o resultado aparece sem som (legenda + haptic + dica única); "Ouvir de novo" fala pelo alto-falante.
- [ ] A2. Silencioso desligado, sem fone: fala sozinha quando o resultado aparece.
- [ ] A3. Silencioso ligado, com AirPods **e** com fone USB-C: fala sozinha, só no fone.
- [ ] A4. Tirar o fone durante a fala: para na hora e não sai pelo alto-falante.
- [ ] A5. Música tocando: com fone, abaixa (ducking) e volta ao fim; sem fone, mistura.
- [ ] A6. Durante uma ligação: não fala (nem no "Ouvir de novo"). Testar também uma ligação que **começa no meio da fala** (débito conhecido).
- [ ] A7. VoiceOver ligado: uma leitura só (anúncio), sem voz sintetizada; "Ouvir de novo" também anuncia.
- [ ] A8. Voz pt-BR presente e frase com duração ≤ 7 s (RN9); com o iPhone em inglês, voz en-US.
- [ ] A9. AirPlay para uma caixa de som: tratado como sem fone (respeita o silencioso).
- [ ] A10. "Falar resultado" desligado em Ajustes: não fala sozinho; "Ouvir de novo" continua falando.

**B. Abertura, câmera e acessibilidade (tarefa 1a-14)**

- [ ] B1. Abertura a frio < 1 s até a câmera utilizável (Instruments, template App Launch, build Release). Anotar o valor medido.
- [ ] B2. Câmera real: permissão pedida na primeira abertura com o texto pt-BR; foto do prato vai para o Prato com miniatura e horário certos; negar a permissão mostra "Abrir Ajustes" + galeria; a sessão sobe sem travar (o corte de 3 s não foi implementado, ver débitos).
- [ ] B3. Fluxo inteiro Câmera → Prato → Peso → Confirmar → Hoje → Desfazer com VoiceOver ligado e depois com o maior tamanho de texto de acessibilidade: nada cortado, todo botão alcançável.

Critério: **todos marcados** para abrir o PR `develop → qa`. Qualquer falha vira issue `fix:` com teste de regressão antes da promoção (exceto se o usuário aceitar o risco por escrito no PR).

### Riscos de App Review

| Risco | Diretriz | Situação | Ação |
|---|---|---|---|
| Valores nutricionais lidos como conselho de saúde | 1.4.1 | Tudo é "cerca de"; nota de primeiro uso "O Prato não é um app médico"; nenhum "saudável"/"você deveria" (RN20) | Repetir o aviso na descrição da loja |
| Uso da câmera sem propósito claro | 5.1.1 | Texto de permissão específico em en + pt-BR; galeria funciona sem permissão | — |
| Falta de URL de política de privacidade | 5.1.1 | Obrigatória para todo app na loja; mais crítica na fatia 2 (HealthKit, 2.5.1) | **Usuário:** publicar página estática |
| Rótulos de privacidade inconsistentes | 5.1.2 | Manifest sem coleta | **Usuário:** App Privacy = "Dados não coletados" |
| Funcionalidade mínima | 4.2 | Fluxo completo: foto, peso, cálculo, voz, lista do dia | Capturas mostrando o fluxo |
| Testador do App Review sem balança | 2.1 | O peso é digitado; não precisa de balança | Nota para o revisor: "digite 482 no peso" |
| Nome "Prato" indisponível na loja | — | Não verificado | **Usuário:** reservar o nome ao criar o app no App Store Connect |

### Débitos conhecidos que não bloqueiam a 1a

- Animações do momento uau que ficaram fora: foto voando da câmera para o Prato, peso voando do sheet, macros caindo com 80 ms de atraso, anel virando a linha do Hoje. Hoje a troca de tela é um fade. O núcleo do uau (anel fechando, número rolando, haptic e voz) está entregue.
- Sessão da câmera sem corte de 3 s; botão de flash ausente.
- Ligação que começa no meio da fala: só o comportamento do sistema (validar em A6).
- Aviso de armazenamento temporário aparece só no Hoje.

## Plano de release

Fluxo do projeto: `develop → qa → main → App Store`. Cada ambiente é um app separado (`app.carlosribeiro.prato.dev`, `.qa` e produção). Não há Xcode Cloud: o archive e o upload são feitos pelo usuário no Xcode (Organizer).

| Etapa | Quem | O que | Duração | Avançar se | Voltar se |
|---|---|---|---|---|---|
| 0. Aparelho | Usuário | Checklist A + B acima no build Dev | 1 dia | Todos os itens marcados | Qualquer item falha → `fix:` em `develop` |
| 1. Promover para QA | Agente abre, usuário aprova | PR `develop → qa` com título `chore(release): promote plate photo and spoken weight to qa`, CI verde, merge pelo usuário | ½ dia | CI verde e OK do usuário | — |
| 2. TestFlight interno | Usuário | Archive `Prato-QA` (0.1.0, build 1) → upload → grupo interno (2 a 5 pessoas, incluindo o próprio usuário) | 1 semana | 0 crash; 0 hang > 2 s no Organizer; cada testador registrou ≥ 5 refeições reais em restaurante por quilo; ninguém relatou fala no silencioso sem fone | Crash no salvar/desfazer, refeição perdida, fala em público sem querer → expirar o build, `fix:`, novo build |
| 3. TestFlight externo | Usuário | Mesmo build (ou o seguinte) para um grupo externo de 5 a 10 pessoas no perfil do teste do design (almoçam por quilo ≥ 2×/semana, ≥ 1 usuário de VoiceOver). Exige Beta App Review | 2 semanas | Crash-free ≥ 99,5% das sessões; mediana de tempo até confirmar ≤ 15 s nas sessões observadas; ≥ 4 de 5 entrevistados dizem que a voz ajudou; North Star provisória ≥ 5 refeições/semana | Crash-free < 99%; a maioria desliga "Falar resultado"; erro de cálculo reportado com peso real > 15% em prato de referência |
| 4. Promover para produção | Agente abre, usuário aprova | PR `qa → main` com título `chore(release): promote plate photo and spoken weight to main`; definir versão de loja (sugestão `1.0.0`) | ½ dia | Etapa 3 aprovada, metadados e capturas prontos | — |
| 5. App Store | Usuário | Archive `Prato-Prod` → upload → envio para revisão com **liberação manual** | 1 a 3 dias de revisão | Aprovado | Rejeição → corrigir e reenviar |

**Phased release:** a liberação gradual da App Store (7 dias: 1%, 2%, 5%, 10%, 20%, 50%, 100%) só vale para **atualizações** a quem já tem o app. A primeira versão sai para todos de uma vez. Por isso, na primeira versão, o controle de risco é o TestFlight externo e a disponibilidade **só no Brasil**. A partir da segunda versão (fatia 2 em diante), todo envio usa phased release, com estes critérios por dia:

- Seguir avançando: crash-free ≥ 99,5% e nenhum pico de hangs no Organizer.
- Pausar (até 30 dias): crash-free < 99% ou crash novo no topo da lista; corrigir e enviar build com build number maior.

**Texto "O que testar" no TestFlight (pt-BR):**
> No restaurante por quilo: fotografe o prato, escolha os alimentos, digite o peso da balança e toque em Calcular. Ouça o resultado. Teste com o iPhone no silencioso, com e sem fone. Confirme e use "Desfazer" uma vez. Conte o que você esperava ouvir e o que ouviu.

## Notas de versão

**PT-BR**
> Fotografe o prato, digite o peso da balança e ouça na hora as calorias e os macros.
> Um toque salva a refeição no seu dia.
> Tudo fica só no seu iPhone.

**EN**
> Snap your plate, type the weight from the scale and hear calories and macros right away.
> One tap logs the meal to your day.
> Everything stays on your iPhone.

Sugestão de capturas da App Store (em ordem): 1. Resultado com o anel verde e a legenda da fala ("Você ouve o resultado"); 2. Sheet de peso com "= 482 g" ("Use o peso real da balança"); 3. Hoje com o total do dia ("Seu dia em um toque"); 4. Câmera com a pílula Hoje ("Sem buscar alimento em lista"). Base: `screenshots/` (simulador), refazer em aparelho para a loja.

## Métricas

**Restrição:** o app não tem backend, conta nem SDK de terceiros, e o App Privacy será "Dados não coletados". Nenhuma métrica pode sair do aparelho por conta do app. As fontes possíveis são:

1. **App Store Connect → App Analytics:** instalações, sessões, usuários ativos, retenção D1/D7/D28. Só de quem aceitou compartilhar dados com desenvolvedores (amostra parcial). Não vê eventos dentro do app.
2. **Xcode Organizer (dados do MetricKit que a Apple agrega):** crashes, hangs, tempo de abertura, uso de memória e bateria, por versão. Também só de quem compartilha diagnósticos.
3. **TestFlight:** crashes e feedback com captura enviados pelos testadores.
4. **Contagem local, no aparelho (proposta):** a North Star sai **do próprio SwiftData**: cada `MealRecord` já tem `takenAt` e `weighedGrams`, então "refeições confirmadas por semana" e "% com peso real" são consultas locais, sem dado novo. Para os eventos que não ficam gravados (momento uau falado, tempo até confirmar), propor para a próxima fatia um contador local mínimo (`UserDefaults` ou SwiftData, só números agregados por semana) e uma tela **"Diagnóstico"** em Ajustes, só nos builds Dev e QA, que mostra os números para o testador mandar por print no feedback do TestFlight. Nada é enviado pela rede, então o rótulo "Dados não coletados" continua verdadeiro.
5. **Telemetria anônima opt-in com servidor:** **não recomendada agora.** Exige backend, muda o App Privacy e o Privacy Manifest, e contraria a promessa "tudo fica só no seu iPhone". Reavaliar só se a base passar de algumas centenas de usuários.

| Métrica | Tipo (uso/saúde/negócio) | Evento/fonte | Meta | Alerta se |
|---|---|---|---|---|
| **North Star:** refeições confirmadas por usuário ativo por semana | Negócio | Contagem local de `MealRecord` por semana (`takenAt`), lida na tela Diagnóstico (QA) e nas entrevistas | Mediana ≥ 7 [PREMISSA do PRD] | Mediana < 3 na 2ª semana do TestFlight externo |
| Ativação: % de instalações que confirmam a 1ª refeição em até 24 h | Uso | QA: Diagnóstico (data da 1ª refeição vs. 1ª abertura); Prod: proxy = sessões no D1 (App Analytics) | ≥ 60% | < 40% |
| **Momento uau:** % de resultados com peso real em que a voz tocou ou o VoiceOver anunciou | Uso | Contador local proposto (`resultSpoken` / `resultShown`); hoje: observação nas sessões de teste | ≥ 50% (o silencioso sem fone derruba este número de propósito) | < 25%, ou > 30% dos testadores com "Falar resultado" desligado |
| Uso do peso real | Uso | `weighedGrams != nil` / total de refeições (local) | Na 1a é sempre 100% (o peso é obrigatório); passa a valer com a fatia 3 (só foto), meta ≥ 30% | — na 1a |
| Tempo até confirmar (câmera aberta → Confirmar) | Uso | Contador local proposto (mediana local); hoje: cronômetro nas sessões observadas | Mediana ≤ 15 s | > 25 s |
| Retenção D7 | Negócio | App Analytics (Prod); Diagnóstico (QA) | ≥ 35% [PREMISSA] | < 20% |
| Crash-free rate (sessões) | Saúde | Xcode Organizer + TestFlight | ≥ 99,5% | < 99% |
| Hangs | Saúde | Xcode Organizer (hang rate) | Nenhum hang > 2 s; hang rate < 1 s/hora | Qualquer hang > 2 s na câmera ou no Confirmar |
| Tempo de abertura (a frio, até câmera utilizável) | Saúde | Instruments App Launch (aparelho, item B1) + Organizer (Launch Time) | < 1 s (p50) | p90 > 2 s |
| Erro de calorias com peso real (qualidade) | Saúde | Conjunto de referência de pratos pesados (manual, antes de cada release) | ≤ 15% | > 15% → alargar a margem mostrada (RN4) |

## Plano de rollback

**A fatia 1a não tem feature flag** (é o fluxo base, D14). E as flags do projeto são **de build** (vêm do `.xcconfig`), não remotas: desligar uma flag exige novo build e, em produção, nova revisão da Apple. Por isso o rollback por etapa é:

| Onde | Como voltar | Tempo |
|---|---|---|
| TestFlight interno/externo | Expirar o build no App Store Connect; testadores voltam a não ter o app (ou ficam no build anterior, se houver) | Minutos |
| App Store, 1ª versão | Remover da venda (Disponibilidade) enquanto a correção é revisada; quem já instalou continua com o app | Minutos para remover, 1 a 3 dias para a correção (pedir revisão acelerada se for grave) |
| App Store, atualizações (2ª versão em diante) | Pausar o phased release; corrigir em `hotfix/*` a partir de `main`, PR `fix:` com teste de regressão, build com número maior | Pausa imediata; correção em 1 a 3 dias |
| Só a voz incomodando | O próprio usuário desliga "Falar resultado" em Ajustes. Na próxima versão, mudar o padrão para desligado é uma linha (`settings.speakResult`) | Imediato para o usuário |
| Fatias futuras (Saúde, só foto, visor, reconhecimento) | Build com `FF_<flag> = NO` no `Prod.xcconfig` (ou `QA.xcconfig`) | 1 a 3 dias em produção |

**O que acontece com os dados:**
- As refeições ficam no SwiftData do aparelho (`SchemaV1`, versionado). Expirar, pausar ou remover da venda **não apaga nada**. Apagar o app apaga tudo (não há nuvem).
- A App Store não faz downgrade. Toda correção vai para frente e precisa abrir o mesmo `SchemaV1` (ou migrar dele). Nunca publicar um build que mude o schema sem `MigrationStage`.
- Se o store em disco falhar, o app já sobe em memória e avisa no Hoje (PR #15/#21): o usuário não perde o uso, só as refeições daquela sessão.
- Fatia 2 (lembrar desde já): desligar `healthKitSync` não apaga o que já foi gravado no Apple Saúde; as amostras ficam lá, identificadas pelo `HKMetadataKeyExternalUUID`.

## Review (roteiro de demo de 5 minutos)

Preparação: iPhone com o build QA, silencioso **desligado**, AirPods no bolso, um prato de verdade (ou foto de prato na galeria), dia de hoje vazio.

1. **(0:00–0:30) O problema.** "No restaurante por quilo, o número mais preciso do almoço aparece no visor da balança e é jogado fora. O Prato usa esse número."
2. **(0:30–1:00) Abertura.** Abrir o app a frio: cai direto na câmera, com a pílula "Hoje". Mostrar que dá para usar sem conta e que não há onboarding longo. (Com a flag `login` ligada, a primeira abertura mostra a entrada: tocar em "Continuar sem conta".)
3. **(1:00–2:30) Momento uau.** Fotografar o prato → escolher arroz, feijão e frango nos chips → "Peso" → digitar `0,482` e mostrar "= 482 g" → Calcular. Ficar em silêncio: o anel fecha, o número rola, haptic, e o app **fala** "Cerca de ... calorias...". Mostrar o selo "Com peso real".
4. **(2:30–3:15) Correção sem retrabalho.** Remover um chip e adicionar "batata": números recalculam e o app **não** fala de novo. Tocar "Ouvir de novo".
5. **(3:15–4:00) Respeito ao contexto.** Ligar o silencioso e refazer: sem som, legenda + haptic + dica. Colocar os AirPods: fala só no fone. (Se houver tempo: VoiceOver, uma leitura só.)
6. **(4:00–4:40) Salvar.** Confirmar → Hoje com a refeição, miniatura e total do dia → "Desfazer" → refazer e confirmar. Mostrar dia anterior e "Voltar para hoje".
7. **(4:40–5:00) Fechamento.** "Nada saiu do iPhone. Próximos passos: Apple Saúde, só foto, e ler o visor da balança sozinho."

## Retrospectiva (template)

Data: ____ · Participantes: ____ · Fatia: 1a

**O que funcionou**
- ...

**O que travou o fluxo (em qual pilar)**
| Pilar | O que travou | Custo (horas/dias) |
|---|---|---|
| 1 PRD | | |
| 2 Design | | |
| 3 Arquitetura | | |
| 4 Dev | | |
| 5 Entrega | | |

**O 3S se manteve? (nota 1 a 5, com motivo)**
| S | Nota | Motivo |
|---|---|---|
| Simples (uma ação por tela, < 15 s até confirmar) | _ /5 | |
| Sexy (anel, número rolando, vidro, haptic) | _ /5 | |
| Surpreende (a voz no restaurante, antes de olhar a tela) | _ /5 | |

**Perguntas para conduzir a retro**
1. O checklist de aparelho achou algo que os 152 testes não pegaram? O que isso diz sobre testar áudio só no fim da fatia?
2. Quantas vezes o CI falhou por diferença de toolchain (Swift 6.1 no CI vs. Xcode local, caso do `nonisolated(unsafe)` na 1a-14)? Vale fixar a mesma versão do Xcode local e no CI?
3. As animações cortadas (voo da foto, macros escalonados) fizeram falta no teste com usuários, ou o uau veio da voz?
4. Escolher alimentos por chips, sem reconhecimento, foi simples o bastante, ou virou "digitador de correções"? Isso muda a prioridade da 1b?
5. Respeitar o silencioso matou o uau no restaurante? Quantos testadores nunca ouviram a voz?
6. Tarefas de 1 PR cada (14 PRs) ajudaram ou pesaram na revisão?
7. A falta de métricas no aparelho atrapalhou decidir o avanço do TestFlight?

**Ações para o próximo ciclo**
| Ação | Dono | Prazo |
|---|---|---|
| | | |

## Aprendizados para o próximo ciclo (entradas para o Pilar 1 da próxima fatia)

1. **Medição precisa entrar no PRD da próxima fatia como requisito**, não como pergunta em aberto: contador local agregado + tela Diagnóstico em Dev/QA (eventos `resultShown`, `resultSpoken`, `confirmDuration`). Sem isso, a North Star e o momento uau só se medem por entrevista.
2. **Ordem sugerida das fatias:** 2 (Apple Saúde, P) é a próxima natural e já tem flag e desenho prontos; antes dela, resolver as ações manuais de HealthKit (capability nos 3 App IDs, política de privacidade). A 3 (só foto) é P e destrava o uso fora do restaurante por quilo.
3. **Decisões que o teste em aparelho e o TestFlight vão responder** e que mudam requisitos: falar na primeira vez mesmo no silencioso (pergunta 4 do PRD); padrão de "Falar resultado"; se a balança dos restaurantes já desconta o prato (RN8, tara).
4. **Débitos de UX da 1a** (animações do uau, corte de 3 s da câmera, flash) devem ser priorizados conforme o feedback, não automaticamente.
5. **Validar no aparelho mais cedo:** a parte de áudio só foi verificável no fim. Nas próximas fatias com hardware (visor da balança, Saúde), prever checagem em aparelho por tarefa, não só no fechamento.

## Ações manuais do usuário

- [ ] Rodar o checklist em iPhone físico (A1–A10, B1–B3) e marcar neste documento; dar o OK para abrir o PR `develop → qa`.
- [ ] Portal Apple Developer: registrar os App IDs `app.carlosribeiro.prato.dev`, `.qa` e `app.carlosribeiro.prato` (se ainda não existirem), com as capabilities necessárias; criar o app no App Store Connect (reserva do nome).
- [ ] App Store Connect → App Privacy: **"Dados não coletados"**.
- [ ] Publicar uma **URL de política de privacidade** (página estática; obrigatória para a loja e para HealthKit) e preencher no App Store Connect.
- [ ] Fatia 2: habilitar a capability **HealthKit** nos três App IDs e regenerar os perfis de provisionamento.
- [ ] Archive e upload para o TestFlight (QA) e depois para a App Store (Prod); build number maior a cada upload.
- [ ] Decidir os 4 PRs do Dependabot abertos (#2 `actions/checkout` 4→7, #3 `gitleaks-action` 2→3, #4 `upload-artifact` 4→7, #5 `action-semantic-pull-request` 5→6): revisar breaking changes e fazer merge um a um com CI verde, ou fechar.

## Registro

- 2026-12-07 — Pilar 5, plano de entrega da fatia 1a. Branch `docs/foto-prato-peso-falado-entrega` · [PR #23](https://github.com/crlsribeiro/prato-ios/pull/23) (squash em `develop` com CI verde). PR de promoção `develop → qa`: **não aberto** (aguarda o checklist de aparelho).
