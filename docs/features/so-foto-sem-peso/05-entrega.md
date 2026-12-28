# Só foto, sem peso — Entrega

> Slug: `so-foto-sem-peso` · Pilar 5 (Entrega, Métricas & Feedback) · Fatia **3** do produto (3a, 3b e 3c) · Base: [01-prd.md](01-prd.md), [02-design.md](02-design.md), [03-arquitetura.md](03-arquitetura.md), [04-dev.md](04-dev.md) · Entregas anteriores: [foto-prato-peso-falado/05-entrega.md](../foto-prato-peso-falado/05-entrega.md) (fatia 1a), [salvar-apple-saude/05-entrega.md](../salvar-apple-saude/05-entrega.md) (fatia 2)
>
> **Este documento é o plano único de promoção** da 1a, da fatia 2 e da fatia 3. Os checklists completos continuam nos documentos de origem; aqui ficam o gate, a ordem e as flags de cada build.
>
> **Atualização 2026-12-28:** o código do [login](../login/05-entrega.md) (#64 a #78) também está em `develop` e vai junto na primeira promoção, com a flag **desligada**. Ele não muda a ordem abaixo; o que é só dele está no documento dele.

**Status: NÃO PRONTO para QA.**

Todo o código da fatia 3 está em `develop` (docs #43 a #45, código #46 a #57, último `5bffdda`), com 311 testes em 52 suítes no app, 108 no Core e 56 no DesignSystem. Os 12 cenários de aceite do PRD têm teste. Cada PR passou no CI, e o push de `develop` em `5bffdda` (#57) terminou verde em todos os jobs; o job iOS do push do #56 tinha sido cancelado por falta de runner (não é falha de código) e fica coberto pelo do #57.

O que impede a promoção não é a fatia 3, é o que vem antes dela:

1. `qa` e `main` continuam no commit inicial (`20aff70`). **Nada foi promovido.** A primeira promoção `develop → qa` leva 1a + fatia 2 + fatia 3 de uma vez (todo o `develop`; não há como separar sem cherry-pick, e não vale a pena).
2. Nenhum item em aparelho foi marcado: 1a (A1–A10, B1–B3), fatia 2 (A1–A7, B1, C1–C5) e fatia 3 (C1–C5).
3. Os passos do portal Apple e do App Store Connect (HealthKit nos 3 App IDs, perfis, app criado, política de privacidade, App Privacy) não foram feitos.
4. Só para ligar `skipWeight` em QA: a medição da margem de ±30% nos 50 pratos de referência não existe (o conjunto ainda não foi montado).

O PR `develop → qa` **não foi aberto**. Ele só será aberto com o [gate de promoção](#gate-de-promoção-develop--qa) completo e o OK do usuário, e o merge é sempre do usuário.

## Checklist de prontidão (release readiness)

- [x] **Critérios de aceite da fatia cobertos por teste.** Os 12 cenários do PRD têm teste com tag `acceptance`: "Pular o peso", "Flag desligada", "Sem alimentos", "Mudar a porção recalcula a faixa", "Remover todos os alimentos" e "Erro de cálculo" (`PlateSkipWeightTests`); "Adicionar peso depois da faixa" e "Peso inválido ao adicionar depois" (`PlateAddWeightTests`); "Confirmar refeição só foto com Saúde autorizado" e "Desfazer refeição só foto" (`PhotoOnlyMealAcceptanceTests`, ponta a ponta com `FakeHealthStore`, e `HealthMealEntryTests` no Core); "Total do dia com estimativa" (`DaySummaryTests`); "Hábito de pular o peso" (`WeightHabitTests` no Core e `PlateWeightHabitTests`). Fala real, VoiceOver real, transições e HealthKit real ficam em C1–C5.
- [x] **Build e testes verdes.** PRs #46 a #57 com todos os checks verdes (Conventional PR title, Secrets scan, SwiftLint `--strict`, Package tests Linux, iOS build and tests, SonarCloud). Push de `develop` em `5bffdda` verde. Conferir de novo se entrar commit depois deste.
- [x] **Feature flag criada e com default seguro.** `skipWeight` (`FF_SKIP_WEIGHT`): Dev `YES`, QA `NO`, Prod `NO`. Desligada, a fase B é idêntica à 1a (teste "Flag desligada"); o app continua sabendo **mostrar** refeições só foto (Hoje, pílula, Saúde), o que importa para o rollback. Critério para ligar em [Feature flag `skipWeight`](#feature-flag-skipweight-critério-para-ligar).
- [ ] **Estados de erro/vazio/offline conferidos.** No código e nos testes: sem alimentos (sem "Pular peso", nada calculado), erro de cálculo depois de "Pular peso", remover todos os chips no resultado, peso inválido ao adicionar depois, cancelar o sheet, falha ao ler o hábito (ordem padrão). Offline não se aplica (nada usa rede). **Falta:** passar os mesmos estados no aparelho dentro de C3.
- [ ] **Acessibilidade (VoiceOver, Dynamic Type).** Anúncio único da faixa, `PortionSelector` ajustável (um elemento, deslizar para cima/baixo), foco no anel só quando "Adicionar peso" o fecha, nota do hábito lida antes dos botões, AX3 em `#Preview`, Reduce Motion com fade. **Falta:** C3 no aparelho (o foco que **não** vai ao anel quando a faixa aparece foi um desvio do design; confirmar que a leitura fica boa).
- [x] **Privacy Manifest e textos de permissão.** Sem mudança necessária: nenhuma permissão nova; as chaves novas em `UserDefaults` (`plate.counters.addWeightUsed`, `plate.habit.noteShown`) estão cobertas pelo motivo `CA92.1` já declarado; nada sai do aparelho. Os metadados novos no Saúde não pedem permissão nova. **Falta (manual, herdado da fatia 2):** política de privacidade publicada, agora com o parágrafo da estimativa (ver [Política de privacidade](#política-de-privacidade-e-app-privacy)).
- [ ] **Versão e build number atualizados.** Hoje `MARKETING_VERSION = 0.1.0`, `CURRENT_PROJECT_VERSION = 1` (`Config/Base.xcconfig`), nunca enviados. Serve para o primeiro upload de QA. Se `skipWeight` ligar em QA depois do primeiro upload, o build seguinte é `0.1.0 (2)`. Versão de loja `1.0.0` decidida no PR `qa → main`.
- [ ] **Riscos de App Review revisados.** Revisados [abaixo](#impacto-na-revisão-de-app-store). O novo é o **R5** da fatia 2 (gravar estimativa no HealthKit, 5.1.3(ii)), agora real. Falta o usuário decidir a mitigação e atualizar a descrição da loja e a nota para o revisor.

### Gate de promoção `develop → qa`

Todos os itens de 1 a 4 e o 6 marcados para abrir o PR `develop → qa`. O item 5 decide só a flag `skipWeight` e **não bloqueia** a promoção. Qualquer falha vira `fix:` com teste de regressão em `develop` antes da promoção (ou risco aceito por escrito pelo usuário no PR).

**1. CI de `develop`**

- [ ] Push de `develop` no último commit verde. Era `5bffdda` (#57); entrou código depois (#59 a #78, último `605c6a4`), então a conferência precisa ser refeita antes da promoção.

**2. Checklist em aparelho da 1a e da fatia 2** (itens completos em [foto-prato-peso-falado/05-entrega.md](../foto-prato-peso-falado/05-entrega.md#checklist-em-iphone-físico-para-o-usuário-marcar) e [salvar-apple-saude/05-entrega.md](../salvar-apple-saude/05-entrega.md#gate-de-promoção-develop--qa))

- [ ] 1a-A1 a 1a-A10, 1a-B1 a 1a-B3.
- [ ] 2-A1 a 2-A7, 2-B1, 2-C1 a 2-C5 (2-A1 primeiro: se cair no plano B, muda código).
- Rodar no build **atual** de `develop` (com o código da fatia 3), não num build antigo: a fatia 3 mexeu em caminhos comuns (barra de ação do Prato, pílula Hoje, `AppComposition`, metadados de **toda** refeição no Saúde).

**3. Checklist em aparelho da fatia 3** (itens completos em [04-dev.md](04-dev.md#checklist-em-aparelho), build Dev, flag ligada)

- [ ] 3-C1. Fala "Entre … e … calorias…" com fone e fora do silencioso; muda no silencioso sem fone.
- [ ] 3-C2. Refeição só foto no app Saúde: kcal e macros **centrais** no horário da foto, sem faixa visível, nome sem sufixo; apagar no Prato apaga no Saúde. Conferir também uma refeição **pesada** (agora leva `PratoConfidence = weighed`).
- [ ] 3-C3. VoiceOver: anúncio único da faixa; seletor de porção ajustável; ordem de leitura do design; nota do hábito antes dos botões. Repetir sem alimentos e com erro de cálculo.
- [ ] 3-C4. Atualizar por cima do build anterior com refeições existentes: lista igual (sem migração).
- [ ] 3-C5. Seletor de porção e transição da 3b (tracejado → contínuo, faixa → número) a 120 fps (Instruments, iPhone ProMotion).

**4. Regressão com as flags de QA** (novo; 15 minutos)

O Dev liga todas as flags; o testador de QA vai ver outra combinação. Instalar o scheme **`Prato-QA`** por cabo, com o `Config/QA.xcconfig` exatamente como vai subir (ver tabela de flags do build 1 abaixo):

- [ ] 3-R1. Com `skipWeight = NO`: fase B sem "Pular peso", com a linha "Peso · Informar", igual à 1a; Ajustes sem a frase da estimativa e, se `healthKitSync` também estiver `NO`, sem Diagnóstico.
- [ ] 3-R2. Com `skipWeight = YES` (se o item 5 estiver pronto): "Pular peso" aparece, Diagnóstico mostra "Refeições com peso", "Refeições pela foto" e "Adicionar peso usado".
- [ ] 3-R3. Com `login = NO`: instalar do zero abre direto na câmera, Ajustes não tem a seção Conta e a fala não usa nome.

**5. Só para ligar `skipWeight` em QA** (não bloqueia a promoção)

- [ ] 3-M. Medição nos 50 pratos de referência concluída e decisão da margem registrada neste documento ([protocolo](#medição-da-margem-nos-50-pratos-de-referência)).
- [ ] 3-C1 a 3-C5 marcados (já exigidos no item 3).

**6. Passos manuais do usuário** (herdados da fatia 2, sem mudança de escopo)

- [ ] Capability **HealthKit** nos App IDs `app.carlosribeiro.prato.dev`, `.qa` e `app.carlosribeiro.prato` e perfis regenerados (sem isso o archive de QA e Prod falha na assinatura). Na mesma visita, ligar **Sign in with Apple** nos 3, para refazer os perfis uma vez só ([login](../login/05-entrega.md#parte-1-dev-no-seu-iphone)); a flag continua desligada.
- [ ] Dois apps criados no App Store Connect: `app.carlosribeiro.prato.qa` (TestFlight de QA) e `app.carlosribeiro.prato` (loja, com o nome reservado).
- [ ] Política de privacidade publicada **com a seção do Apple Saúde e o parágrafo da estimativa** (abaixo) e URL preenchida no app e no TestFlight.
- [ ] App Privacy: "Dados não coletados".

Ordem sugerida numa mesma sessão com o mesmo iPhone: 2-B1 (instalar a 1a, usar, atualizar para `develop`) → 2-A1 → resto da 1a e da fatia 2 → 3-C1 a 3-C5 → 3-R1 a 3-R3 com `Prato-QA`. O Dev já tem o login ligado: os itens dele entram na [ordem do login](../login/05-entrega.md#checklist-em-aparelho-ordem-prática), com o L12 por último, porque apaga as refeições. Os 50 pratos correm em paralelo, nas refeições reais da semana. Anotar modelo do iPhone e versão do iOS no PR de promoção.

### O que entra na primeira promoção e com quais flags

| Flag | Dev | QA — build 1 (primeira promoção) | QA — build 2 (se preciso) | Prod — 1.0.0 |
|---|---|---|---|---|
| `healthKitSync` | `YES` | **`YES`** (recomendação da fatia 2: liga junto) | `YES` | `YES` (obrigatório pelo R1 da fatia 2: entitlement no binário) |
| `skipWeight` | `YES` | **`YES` se 3-M e 3-C estiverem prontos na data da promoção; senão `NO`** | `YES` assim que 3-M e 3-C fecharem | `YES` se o TestFlight externo aprovar a fatia 3 ([critério](#feature-flag-skipweight-critério-para-ligar)); senão `NO` e a fatia 3 sai numa atualização com phased release |
| `login` | `YES` | `NO` | `NO` (liga em um build próprio, depois de L1 a L13) | `NO` (chega em uma atualização; [critério](../login/05-entrega.md#plano-da-flag)) |
| `plateRecognition` | `YES` | `NO` | `NO` | `NO` (fatia 1b, não iniciada) |
| `scaleScan` | `YES` | `NO` | `NO` | `NO` (fatia 4, não iniciada) |

**Recomendação: ligar `skipWeight` já no build 1 de QA**, e esperar a medição para isso (não promover sem ela com a flag ligada). Motivos:

- A North Star do produto (≥ 7 refeições por semana) é inalcançável só com o almoço por quilo. Um TestFlight sem a fatia 3 mede uma North Star que já sabemos que não bate.
- A fatia 3 não acrescenta permissão, schema nem entitlement: o risco técnico dela é pequeno perto da fatia 2.
- O custo de separar é uma rodada a mais de upload e de "O que testar", e um testador que se acostuma a "inventar o peso" na semana 1.

Se a medição atrasar mais que o gate 1–4, **não segurar a promoção**: sobe o build 1 com `skipWeight = NO` e o build 2 liga a flag (só o PR de flag, promovido de novo por `develop → qa`).

## Feature flag `skipWeight`: critério para ligar

A flag é **de build** (`Config/*.xcconfig` → `Info.plist` `FFSkipWeight`, lida uma vez no `AppComposition`): ligar ou desligar exige novo build e, em produção, nova revisão da Apple. Ela sai do código quando a fatia estiver estável em produção (D14): `skipWeightEnabled` vira `true` fixo.

| Ambiente | Hoje | Liga quando | Como |
|---|---|---|---|
| Dev | `YES` | — | — |
| QA | `NO` | (a) 3a + 3b em `develop` ✔ (3c também ✔); (b) 3-C1 a 3-C5 marcados; (c) medição nos 50 pratos concluída e margem decidida (manter ±30% ou PR que alarga, mergeado); (d) 3-R2 conferido com o `Prato-QA` | PR em `develop`: `chore(flags): turn on skip weight in qa` (`Config/QA.xcconfig`: `FF_SKIP_WEIGHT = YES`), CI verde, merge; depois a promoção `develop → qa` |
| Prod | `NO` | TestFlight externo com a flag ligada aprovado (etapa 4 do plano): mediana ≥ 7 refeições/semana ou subida clara vs. semana sem a flag; tempo até confirmar só foto ≤ 10 s; nenhum relato de "número só foto que pareceu pesado" (RN4); ≤ 2 de 5 entrevistados desconfiam da faixa; crash-free ≥ 99,5% | PR em `develop`: `chore(flags): turn on skip weight in prod`, promovido por `develop → qa` e `qa → main` |

### Medição da margem nos 50 pratos de referência

**Pergunta que a medição responde:** sem balança e sem reconhecimento, porção típica × Pouco/Normal/Bastante acerta o bastante para a faixa ±30% conter o valor real? Se não, a faixa mente e o selo "Estimativa pela foto" não basta.

**Quem e quando:** o usuário (e quem cozinhar junto), nas refeições reais de 1 a 2 semanas, em paralelo ao gate 1–4. Precisa de uma balança de cozinha (resolução 1 g) e de uma planilha.

**Composição do conjunto (50 pratos):**
- ≥ 30 fora do restaurante por quilo (casa, delivery, prato feito, à la carte, lanche), que são o público da fatia; ≤ 20 no por quilo (pesar em casa uma marmita montada do mesmo jeito serve).
- Os 6 alimentos mais usados nos chips aparecem em ≥ 10 pratos cada.
- Porções variadas de propósito: ≥ 10 pratos com algum alimento claramente "Pouco" e ≥ 10 com algum "Bastante".

**Protocolo por prato:**
1. Montar o prato pesando **cada alimento separado** (tara a cada um) e anotar os gramas reais na planilha.
2. Fotografar o prato montado.
3. Uma pessoa que **não viu** os pesos registra no build Dev: chips, porção de cada alimento a olho, "Pular peso". Anotar faixa (baixo, alto) e centro.
4. "Adicionar peso" com o peso total do prato (sem a louça) e anotar o número com peso. Isso mede, de graça, a meta de ≤ 15% com peso real da 1a.
5. Cancelar ou confirmar; se confirmar, a refeição conta no Diagnóstico como pesada (não usar o Diagnóstico deste aparelho como métrica de uso).
6. Calcular as kcal **reais** na planilha com os gramas do passo 1 e os mesmos valores da TACO do catálogo do app (versão em Ajustes > Sobre os valores). Assim o erro medido é só o da porção, não o da tabela.

**O que calcular (sobre os 50):**
- Erro % de cada prato = (centro − real) ÷ real.
- **Cobertura** = % de pratos com o real dentro de [baixo, alto] da faixa.
- **MAPE** só foto = média de |erro %|; **viés** = mediana do erro % com sinal; **P80** = percentil 80 de |erro %|.
- Mesmas contas para o número com peso (MAPE com peso).
- Por alimento: em quais pratos o erro passou de 50% e qual alimento dominava.

**Decisão:**

| Resultado | Decisão |
|---|---|
| Cobertura ≥ 80% **e** MAPE só foto ≤ 35% (meta de qualidade do PRD do produto) | Mantém ±30%. Liga a flag (critério QA). |
| \|viés\| > 15% (o app erra sempre para o mesmo lado) | Antes de mexer na margem, calibrar `typicalPortionGrams` dos alimentos culpados (PR `fix(core): calibrate typical portions from the reference plates`, com teste) e recalcular a planilha. |
| Cobertura < 80% e P80 ≤ 50% | Alargar a margem para o P80 arredondado para cima ao múltiplo de 5% (ex.: ±40%) em `EstimateMargins.photo`: PR `fix(core): widen the photo-only margin to match the reference plates`, testes de faixa e da fala atualizados. Refeições já salvas mantêm a faixa do snapshot (D7). Liga a flag. |
| P80 > 50% | **Não liga.** Uma faixa como 200–700 não ajuda ninguém. Volta ao Pilar 1: porção em medidas caseiras, reconhecimento (1b) ou só foto como "registro sem número". |
| MAPE com peso > 15% | Não bloqueia a fatia 3, mas bloqueia o TestFlight externo da 1a (critério já registrado na entrega da 1a): alargar a margem com peso (±15%) do mesmo jeito. |

Registrar na seção [Registro](#registro): data, nº de pratos, cobertura, MAPE só foto, viés, P80, MAPE com peso e a decisão. A planilha fica fora do repositório (tem fotos de refeições pessoais); só os números agregados entram aqui.

## Plano de release

Fluxo do projeto: `develop → qa → main → App Store`. Três apps separados (`.dev`, `.qa`, produção). Sem Xcode Cloud: archive e upload são do usuário (Xcode Organizer). O plano abaixo **substitui** os planos das entregas da 1a e da fatia 2 (que nunca foram executados) e os junta numa sequência.

| Etapa | Quem | O que | Duração | Avançar se | Voltar se |
|---|---|---|---|---|---|
| 0. Aparelho e portal | Usuário | Gate 1–4 e 6 (1a + fatia 2 + fatia 3 + regressão + portal). Em paralelo: 50 pratos (item 5) | 2 a 3 dias (50 pratos: 1 a 2 semanas) | Gate 1–4 e 6 marcados | Item falha → `fix:` em `develop`, refazer o item |
| 1. Flags em QA | Agente abre, usuário revisa | PR `chore(flags): turn on apple health sync in qa` e, se o item 5 estiver pronto, `chore(flags): turn on skip weight in qa` (podem ir num PR só: `chore(flags): turn on apple health and skip weight in qa`) | ½ dia | CI verde | — |
| 2. Promover para QA | Agente abre, **usuário faz o merge** | PR `develop → qa`, título `chore(release): promote plate photo, apple health and photo-only estimate to qa` (sem `skipWeight`: `… promote plate photo and apple health to qa`) | ½ dia | CI verde e OK do usuário | — |
| 3. TestFlight interno | Usuário | Archive `Prato-QA` (0.1.0, build 1) → grupo interno (2 a 5 pessoas). Metade autoriza o Saúde, metade nega e liga depois (2c). Com `skipWeight`: cada um registra ≥ 3 refeições sem balança (jantar, delivery) | 1 semana | 0 crash; 0 hang > 2 s; ≥ 5 refeições reais por testador; critérios da fatia 2 (0 órfã, 0 duplicata, "Pendentes agora" = 0 no fim do dia); com `skipWeight`: nenhuma refeição só foto mostrada como "Com peso real" | Crash, refeição perdida, órfã/duplicata no Saúde, faixa com selo cheio → expirar build, `fix:`, novo build |
| 3b. Build 2 (só se o build 1 subiu com `skipWeight = NO`) | Agente abre o PR de flag e a promoção, usuário faz o merge e o upload | `chore(flags): turn on skip weight in qa` → `develop → qa` → `0.1.0 (2)` | ½ dia + upload | Item 5 marcado | — |
| 4. TestFlight externo | Usuário | Mesmo build (ou seguinte) para 5 a 10 pessoas do perfil do design: almoçam por quilo ≥ 2×/semana **e** jantam/pedem delivery em casa; ≥ 3 usam o app Saúde; ≥ 1 usa VoiceOver. Exige Beta App Review e política de privacidade | 2 semanas | Crash-free ≥ 99,5%; critérios da 1a (voz, ≤ 15 s até confirmar com peso) e da fatia 2 (aceite ≥ 60%, entrega ao Saúde ≥ 99%); fatia 3: [métricas abaixo](#métricas) dentro da meta | Crash-free < 99%; faixa vista como "número exato" por ≥ 2 de 5; "Pular peso" > 90% entre quem almoça no quilo (canibalizou o peso real); qualquer órfã/duplicata |
| 5. Flags em Prod + promover | Agente abre, **usuário faz o merge** | PR `chore(flags): turn on apple health and skip weight in prod` em `develop` → `develop → qa` → `qa → main` (`chore(release): promote plate photo, apple health and photo-only estimate to main`); versão `1.0.0`, build number novo | 1 dia | Etapa 4 aprovada; metadados, capturas, nota para o revisor e política prontos | — |
| 6. App Store | Usuário | Archive `Prato-Prod` → envio com **liberação manual**, só Brasil | 1 a 3 dias de revisão | Aprovado | Rejeição (ver riscos) → corrigir e reenviar |

**Se a fatia 3 não passar no TestFlight externo a tempo:** a 1.0.0 sai com `skipWeight = NO` (não há entitlement nem permissão da fatia 3, então não existe o problema do R1 da fatia 2) e a fatia 3 vem na **1.1.0** como atualização com phased release.

**Phased release** (só para atualizações; a 1.0.0 sai para todos no Brasil de uma vez, e o controle de risco dela é o TestFlight externo). Para a 1.1.0 ou qualquer atualização:

| Dia | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| % dos usuários com atualização automática | 1% | 2% | 5% | 10% | 20% | 50% | 100% |

- Seguir avançando: crash-free ≥ 99,5%; nenhum pico de hangs no Organizer; nenhum relato (avaliação, e-mail) de número "só foto" tratado como exato ou de refeição duplicada/órfã no Saúde.
- Pausar (até 30 dias): crash-free < 99%; crash novo no topo ligado a `PlateViewModel`, `PortionSelector`, `WeightHabit` ou `HealthKitSampleFactory`; relato confirmado de faixa com selo "Com peso real". Corrigir em `hotfix/*` a partir de `main` (ou build com `FF_SKIP_WEIGHT = NO`) e enviar build maior.

**Texto "O que testar" no TestFlight (pt-BR), acrescentar ao da fatia 2:**
> Sem balança (jantar, delivery, comida de casa): escolha os alimentos e toque em "Pular peso". Ouça a faixa ("Entre … e … calorias") e ajuste "Quanto de cada" se o prato tiver mais ou menos de algo. Se tiver balança por perto, toque em "Adicionar peso" e veja o número fechar. Depois de algumas refeições sem peso, repare se o app muda algo. Conte se a faixa pareceu justa.

## Notas de versão

A 1.0.0 não mostra "Novidades". Estas notas servem ao TestFlight (build com `skipWeight`) e à 1.1.0, se a fatia 3 sair como atualização.

**PT-BR**
> Sem balança? Toque em "Pular peso" e ouça: entre 450 e 830 calorias.
> Achou uma balança? Adicione o peso e o número fecha na hora.
> Pulou o peso algumas vezes? A estimativa já vem na frente.

**EN**
> No scale? Tap "Skip weight" and hear it: between 450 and 830 calories.
> Found a scale? Add the weight and the number locks in.
> Skipped it a few times? The estimate now comes first.

**Descrição da loja (acréscimo):** "Sem balança, o Prato mostra uma faixa de calorias pela porção de cada alimento, sempre marcada como estimativa. Com o peso da balança, o número fica mais preciso." No parágrafo do Apple Saúde: "Refeições estimadas vão ao Apple Saúde pelo valor central da faixa." Sem prometer precisão nem benefício de saúde (RN20).

**Capturas sugeridas (acrescentar às da 1a e da fatia 2):** 1. Resultado só foto com o anel tracejado, "450–830 kcal" e a legenda da fala ("Sem balança, ele estima"); 2. Meio da transição da 3b, anel fechando em verde ("Com balança, o número fecha"); 3. Hoje com uma refeição "Pela foto" e o total "~" ("Todas as refeições do dia"). Fazer em aparelho com o build Dev ou QA com a flag ligada.

## Impacto na revisão de App Store

Riscos da 1a e da fatia 2 continuam valendo ([fatia 2, R1–R10](../salvar-apple-saude/05-entrega.md#revisão-de-app-store-healthkit)). O que a fatia 3 muda:

| # | Risco | Diretriz | Situação | Ação |
|---|---|---|---|---|
| R5 (fatia 2, agora real) | Gravar dado impreciso no HealthKit | 5.1.3(ii) | Refeição só foto grava o **valor central** de uma faixa ±30% como se fosse a energia ingerida. A UI marca estimativa (faixa, tracejado, selo, "~"), mas o app Saúde mostra só o número | Mitigação já no código: `PratoConfidence = photo` e a faixa nos metadados. **Acrescentar:** frase na descrição da loja e na nota para o revisor ("estimated meals are written with the centre of the range and marked as an estimate in the sample metadata"). Plano B pronto se a Apple questionar: não gravar refeições `photo` no Saúde (uma condição no `HealthSyncCoordinator`, PR `fix(health): …`), sem mudar UI |
| R11 | Estimativa lida como conselho nutricional ou dado médico | 1.4.1 | Faixa larga, "cerca de", aviso "O Prato não é um app médico" da 1a; nenhum texto de saúde novo | Nada além de manter RN20 nos textos da loja |
| R12 | Funcionalidade escondida ou desligada no binário | 2.3.1 | Se a 1.0.0 sair com `skipWeight = NO`, o código está no binário mas não é alcançável e **não** é ligável remotamente (flag de build no `Info.plist`) | Aceitável. Nunca transformar a flag em remota sem declarar; a flag sai do código na versão seguinte à estável (D14). O mesmo vale para o login, que ainda fica fora do entitlement de Prod |
| R13 | Revisor sem balança | 2.1 | Com `skipWeight`, o revisor nem precisa digitar peso | Nota para o revisor atualizada (abaixo) |

**Nota para o revisor (substitui a da fatia 2 quando `skipWeight = YES` em Prod):**
> Prato logs meals locally. To try it: take or pick any photo and choose a few foods. Without a scale, tap "Skip weight" to get a calorie range; with one, tap "Enter weight", type 482 and tap Calculate. Then Confirm. On the first meal iOS asks for Apple Health access (write only: energy, protein, carbohydrates, fat). 5 seconds after confirming (after the Undo window) the meal appears in Health > Browse > Nutrition. Estimated meals are written with the centre of the range and marked as an estimate in the sample metadata. Deleting the meal in Prato also removes it from Health. No data leaves the device; there is no account and no server.

Com a flag `login` ligada em Prod, trocar a última frase pela dos [textos do login](../login/05-entrega.md#nota-ao-revisor).

## Política de privacidade e App Privacy

**Política de privacidade:** acrescentar à seção do Apple Saúde (conteúdo mínimo da [fatia 2](../salvar-apple-saude/05-entrega.md#revisão-de-app-store-healthkit)) o item:

> 2a. Refeições registradas sem balança são **estimativas**. Para elas, o Prato grava no Apple Saúde o valor central da faixa mostrada no app e, junto de cada registro, três informações técnicas: que o valor é uma estimativa e os limites inferior e superior da faixa. Essas informações não aparecem no app Saúde, mas podem ser lidas por outros apps a que você der permissão de leitura de dados de nutrição. Refeições com peso levam a marca "pesada". Nada disso é enviado ao Prato nem a terceiros.

(EN equivalente na versão em inglês da página.) A frase sobre "outros apps com permissão de leitura" é necessária: metadados de amostras do HealthKit são visíveis a qualquer app que o usuário autorizar a ler aquele tipo.

**App Privacy (App Store Connect):** continua **"Dados não coletados"**. Gravar no HealthKit local não é coleta pelo desenvolvedor; contadores e a marca do hábito ficam em `UserDefaults` no aparelho.

**Privacy Manifest (`PrivacyInfo.xcprivacy`):** sem mudança (ver checklist).

## Métricas

**Restrição (igual às fatias anteriores):** sem backend, sem SDK, "Dados não coletados". Fontes: (1) **Diagnóstico** em Ajustes (só Dev/QA; com `skipWeight` ele aparece mesmo sem o Saúde), lido por print no TestFlight; (2) vídeo de tela e entrevistas; (3) Xcode Organizer e TestFlight (crashes, hangs, abertura); (4) App Analytics (instalações, retenção). Em Prod **não há** Diagnóstico.

Contadores novos no Diagnóstico: **Refeições com peso** e **Refeições pela foto** (contadas no repositório: desfeitas e apagadas não entram; são **acumuladas**, não por semana, então a leitura semanal é a diferença entre dois prints) e **Adicionar peso usado** (`UserDefaults`, zera ao reinstalar).

| Métrica | Tipo (uso/saúde/negócio) | Evento/fonte | Meta | Alerta se |
|---|---|---|---|---|
| **North Star:** refeições confirmadas por usuário ativo por semana | Negócio | Diagnóstico (com peso + pela foto), diferença entre prints de segunda-feira; entrevista | Mediana de < 5 para **≥ 7** entre testadores [PREMISSA do PRD] | Mediana < 5 na 2ª semana do externo (a fatia não moveu a North Star) |
| Ativação da fatia: % de testadores com ≥ 1 refeição pela foto na 1ª semana | Uso | Diagnóstico "Refeições pela foto" > 0 | ≥ 70% | < 40% ("Pular peso" não é achado ou não é entendido) |
| **Momento uau 3a:** ouvir/ver a faixa e entender que é estimativa | Uso | Entrevista: "o que esse número quer dizer?" logo após o resultado só foto | ≥ 4 de 5 respondem "mais ou menos isso" / "entre X e Y" | ≥ 2 de 5 leem como número exato (RN4 falhou) |
| **Momento uau 3b:** subida para peso real | Uso | Diagnóstico: Adicionar peso usado ÷ (Refeições pela foto + Adicionar peso usado) | Observação, sem meta [PRD, métrica 3]; esperado 5–20% | 0 em todos os testadores (link não é visto) |
| **Momento uau 3c:** "como ele sabia?" | Uso | Entrevista com quem teve a inversão (≥ 3 só foto seguidas) | ≥ 3 de 5 notam a ordem nova e acham útil | ≥ 2 de 5 se sentem "empurrados" para longe do peso |
| Tempo até confirmar (só foto) | Uso | Vídeo de tela do TestFlight (sem instrumentação, S9) | Mediana ≤ 10 s | > 15 s |
| Mistura de confiança | Uso | Diagnóstico: pela foto ÷ (com peso + pela foto) | Observação, sem meta | > 90% entre quem almoça no quilo (canibalizou o peso real) |
| Qualidade da faixa (cobertura e MAPE só foto) | Saúde | 50 pratos de referência (3-M), antes de ligar a flag e antes de cada release que mexa em porções | Cobertura ≥ 80%; MAPE ≤ 35% | Cobertura < 80% → alargar margem (protocolo) |
| Qualidade com peso (MAPE com peso) | Saúde | Mesmo conjunto (passo 4 do protocolo) | ≤ 15% | > 15% → alargar ±15% (critério da 1a) |
| Entrega ao Saúde de refeições só foto | Saúde | Diagnóstico da fatia 2 + conferência de 3 refeições só foto no app Saúde por testador | Mesmo ≥ 99% da fatia 2; valor central correto | Faixa ou valor diferente do central no Saúde |
| Crash-free rate (sessões) | Saúde | Xcode Organizer + TestFlight | ≥ 99,5% | < 99%, ou crash em `PlateViewModel`, `PortionSelector`, `WeightHabit`, `HealthKitSampleFactory` |
| Hangs | Saúde | Xcode Organizer (hang rate) | Nenhum hang > 2 s; < 1 s/hora | Hang ao abrir o Prato (consulta do hábito, `latestMeals`, prevista < 5 ms) ou ao mexer no seletor de porção |
| Tempo de abertura (a frio, até câmera utilizável) | Saúde | Instruments App Launch (1a-B1) + Organizer | < 1 s (p50), sem piora vs. 1a | p90 > 2 s |

## Plano de rollback

| Onde | Como voltar | Tempo |
|---|---|---|
| TestFlight | Expirar o build. Para só tirar a fatia 3: PR `chore(flags): turn off skip weight in qa`, promover, build maior | Minutos (expirar); horas (novo build) |
| App Store, 1.0.0 com a fatia 3 | Remover da venda enquanto a correção é revisada, ou build com `FF_SKIP_WEIGHT = NO` (`hotfix/*` a partir de `main`), revisão acelerada se grave | Minutos + 1 a 3 dias |
| App Store, atualização (1.1.0) | Pausar o phased release; build com `FF_SKIP_WEIGHT = NO` ou correção com teste de regressão | Pausa imediata; 1 a 3 dias |
| Só a margem errada | Sem desligar a flag: PR que alarga `EstimateMargins.photo` (parâmetro, sem UI) | 1 a 3 dias |

**O que acontece com os dados ao desligar `skipWeight`:**
- **Nada é apagado.** As refeições só foto já confirmadas continuam no SwiftData com a faixa do snapshot e continuam aparecendo no Hoje ("Pela foto", faixa, total com "~"): a flag controla só a entrada, não a exibição (arquitetura, tabela de flags).
- **Apple Saúde:** as refeições só foto já gravadas ficam lá com o valor central e os metadados. Apagar uma delas no Prato continua apagando no Saúde, porque isso depende de `healthKitSync`, não de `skipWeight`.
- **Sem schema novo** (S1): desligar e religar a flag não envolve migração; a fatia 3 roda no `SchemaV2` da fatia 2.
- O hábito (3c) volta ao padrão sozinho com a flag desligada (`weightPrompt` só é calculado com a flag). A marca `plate.habit.noteShown` e o contador `addWeightUsed` ficam em `UserDefaults` sem efeito; religar a flag retoma de onde estava.
- Se a margem mudar depois, as refeições antigas mantêm a faixa antiga (snapshot, D7). Aceito: é o que foi mostrado e falado na hora.

## Review (roteiro de demo de 5 minutos)

Preparação: iPhone com o build QA (`healthKitSync` e `skipWeight` ligadas), Saúde autorizado, AirPods, um almoço com peso já salvo hoje, app Saúde aberto em outra aba. Um segundo aparelho (ou o mesmo, com dados de teste) com 3 refeições só foto seguidas.

1. **(0:00–0:30) O problema.** "O Prato só funcionava com balança, ou seja, no almoço por quilo. Jantar, delivery e comida de casa ficavam de fora, e o dia nunca fechava."
2. **(0:30–1:45) Momento uau 3a.** Foto do jantar → arroz, feijão, frango → "Pular peso". Silêncio: anel tracejado, "Entre 270 e 510 calorias" na voz, selo "Estimativa pela foto", "~390 no centro da faixa". Mudar o arroz para "Bastante": a faixa sobe e o app **não** fala de novo; "Ouvir de novo" com o ponto verde.
3. **(1:45–2:30) Momento uau 3b.** "E se aparecer uma balança?" → "Adicionar peso" → 482 → o tracejado fecha em verde, a faixa vira um número, selo "Com peso real", haptic, sem voz.
4. **(2:30–3:15) O dia inteiro.** Fazer outra só foto e confirmar → Hoje: almoço com peso + jantar "Pela foto", total "~" com "inclui estimativas pela foto"; pílula da câmera "Hoje · ~… kcal".
5. **(3:15–3:50) No Apple Saúde.** Trocar para o app Saúde: o jantar está lá com o valor central, sem faixa, no horário da foto.
6. **(3:50–4:35) Momento uau 3c.** No aparelho com 3 só foto seguidas: abrir o Prato → "Ver estimativa" é o botão principal, "Informar peso" virou texto, e a nota "Deixei a estimativa na frente…". Confirmar uma com peso e mostrar que a ordem volta.
7. **(4:35–5:00) Diagnóstico e fechamento.** Ajustes > Diagnóstico: com peso, pela foto, "Adicionar peso usado". "Nenhuma tela nova, nada sai do iPhone. A faixa foi medida em 50 pratos reais: cobertura de __%."

## Retrospectiva (template)

Data: ____ · Participantes: ____ · Fatia: 3 (3a, 3b, 3c)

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
| Simples (nenhuma tela nova; "Pular peso" como texto; porção a um toque) | _ /5 | |
| Sexy (anel tracejado → contínuo, faixa → número, selo vazado → cheio) | _ /5 | |
| Surpreende (o app aprende o hábito e põe a estimativa na frente) | _ /5 | |

**Perguntas para conduzir a retro**
1. O aprendizado 1 da fatia 2 era "não começar a próxima fatia de código antes de promover a anterior". A fatia 3 foi inteira para `develop` com `qa` vazio: hoje são 3 fatias e ~36 itens de aparelho sem nenhum marcado. O que fez a regra não ser seguida, e o que muda para a fatia 4?
2. Os 50 pratos de referência são pedidos desde o PRD da 1a e nunca foram montados. Quem é o dono, e devia ter sido uma tarefa do Pilar 4 (com data) em vez de "ação do usuário"?
3. A margem de ±30% se sustentou? Se foi alargada, a faixa maior ainda serviu para algo nas entrevistas?
4. Os números do prato de referência do PRD (641,3 kcal) não batiam com o catálogo real (388,6 kcal). Onde isso devia ter sido pego: no Pilar 1 (rodar o Core antes de escrever o exemplo) ou no 3?
5. Rodar 12 PRs em paralelo deu velocidade, mas gerou um rebase que duplicou código sem conflito (`let flags`) e um CI cancelado por falta de runner. Valeu a pena?
6. O CI quebrou de novo por diferença de toolchain (Swift 6.1 no CI recusa o que o Swift local só avisa, PR #51). É a terceira fatia seguida: fixar a versão já?
7. A inversão de botões (3c) foi notada como ajuda ou como o app "escondendo" o peso de quem vai ao quilo?
8. Gravar o valor central no Saúde gerou alguma desconfiança nos testadores que usam outros apps de dieta? A Apple questionou (R5)?

**Ações para o próximo ciclo**

| Ação | Dono | Prazo |
|---|---|---|
| | | |

## Aprendizados para o próximo ciclo (entradas para o Pilar 1 da próxima fatia)

1. **Pré-condição dura para a próxima fatia de código:** `qa` com pelo menos um build no TestFlight interno. Três fatias acumuladas sem aparelho tornam cada falha encontrada mais cara (qualquer `fix:` agora passa pela regressão das três).
2. **Conjunto de referência como entregável com dono e data**, não como pergunta em aberto: planilha + protocolo deste documento. Ele decide a 3 (margem só foto), a 1a (±15% com peso) e a 1b (precisão do reconhecimento). A próxima fatia que dependa dele deve começar só depois do primeiro relatório.
3. **Exemplos numéricos do PRD gerados pelo Core**, não escritos à mão (caso 641,3 vs. 388,6).
4. **Perguntas que o TestFlight responde e que mudam requisitos:** 3 refeições é o gatilho certo do hábito, ou deve considerar horário (jantar)? Hábito pela hora da foto (S7) incomodou? "Pular peso" ou "Estimar sem peso"? Refeição só foto deve ir ao Saúde (R5)? Porções em medidas caseiras ("2 conchas") fazem falta?
5. **Ordem sugerida das próximas fatias:** depois do TestFlight externo, a 4 (ler o visor da balança) completa o caminho com peso; a 1b (reconhecimento) só depois de o conjunto de referência existir. Se a cobertura da faixa ficar baixa, a 1b sobe de prioridade porque é o que estreita a faixa.
6. **Medição em Prod continua cega** para uso (sem Diagnóstico). A fatia 3 é a primeira cujo sucesso depende de comportamento (quanto se pula o peso); se a base crescer, reavaliar telemetria opt-in (muda App Privacy e a promessa "nada sai do iPhone").

## Ações manuais do usuário

- [ ] Checklists em aparelho: 1a (A1–A10, B1–B3), fatia 2 (A1–A7, B1, C1–C5), fatia 3 (C1–C5) e regressão com `Prato-QA` (3-R1 a 3-R3). Marcar aqui e nos documentos de origem.
- [ ] Montar e medir os 50 pratos de referência (protocolo acima) e registrar os números agregados.
- [ ] Portal Apple Developer: HealthKit e Sign in with Apple nos 3 App IDs, perfis regenerados.
- [ ] App Store Connect: criar os apps de QA e da loja, reservar o nome, App Privacy "Dados não coletados", URL da política (app e TestFlight).
- [ ] Publicar a política de privacidade com a seção do Apple Saúde **e o parágrafo da estimativa**.
- [ ] Decidir: `skipWeight` no build 1 de QA (recomendado, esperando a medição) ou build 2.
- [ ] Dar o OK para os PRs de flag e para o PR `develop → qa`; fazer o merge da promoção.
- [ ] Archive e upload `Prato-QA` (0.1.0, build 1) para o TestFlight; build number maior a cada upload.

## Registro

- 2026-12-14 — Pilar 5, plano de entrega da fatia 3 e plano único de promoção (1a + 2 + 3). Branch `docs/so-foto-sem-peso-entrega` · [PR #58](https://github.com/crlsribeiro/prato-ios/pull/58) (squash em `develop` com CI verde). PR de promoção `develop → qa`: **não aberto** (aguarda o gate 1–4 e 6). Medição dos 50 pratos: **não feita**.
- 2026-12-28 — O login entra neste plano com a flag desligada em QA e Prod: linha na tabela de flags, item 3-R3, dois apps no App Store Connect e as duas capabilities na mesma visita ao portal. Nenhuma promoção aberta.
