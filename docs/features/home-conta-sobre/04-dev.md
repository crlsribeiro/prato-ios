# Home, Conta e Sobre — Desenvolvimento

> Slug: `home-conta-sobre` · Pilar 4 (Desenvolvimento & Qualidade Contínua) · Base: [01-prd.md](01-prd.md), `02-design.md` e `03-arquitetura.md`

Uma entrada por PR da quebra técnica da arquitetura. Cada PR = uma branch = um squash em `develop`, só com todos os checks verdes.

## 2026-12-28 — Fatias 1 e 2 / PR 1 (regra de cálculo)

- **Branch / PR:** `feat/goal-calculator` · PR #83 · CI verde · mergeado (squash)
- **O que foi feito:** `Core/Goal`, só com números inteiros e sem `Foundation`. Nada disso é usado pelo app ainda.
  - `BodyMeasures`: idade, altura em cm, peso em décimos de kg e sexo.
  - `BodyMassIndex`: classifica pelo valor exato, mostra uma casa truncada e troca de escala aos 60 anos.
  - `WaterTarget`: 1,6 L, 2,0 L ou 1,8 L, em 6, 8 ou 7 copos.
  - `GoalCalculator`: exclusões, redução, piso e arredondamento, na ordem definida na arquitetura, já com as mudanças propostas 1 (gasto abaixo de 800 kcal fica sem meta) e 2 (aviso quando o piso ou o arredondamento anula a redução).
- **Arquivos:** `Packages/Core/Sources/Core/Goal/{BodyMeasures, BodyMassIndex, WaterTarget, GoalCalculator}.swift` e os testes em `Packages/Core/Tests/CoreTests/Goal/`.
- **Testes (critério coberto):**
  - `GoalCalculatorTests`: os 4 exemplos do PRD com todas as colunas; as 10 bordas; limites de IMC 18,5, 20, 25 e 40 com 0,1 kg a mais e a menos; idades 17, 18, 59 e 60; metade exata; pisos; teto de 500 kcal; gasto de 800 kcal.
  - `BodyMassIndexTests`: limites das duas escalas e todas as 299.811 combinações aceitas de altura e peso.
  - `GoalSweepTests`: varredura de alturas, pesos, idades, sexos, rotinas e objetivos; a meta não existe ou é ≥ 800, múltipla de 50 e nunca acima do gasto arredondado.
  - `WaterTargetTests`: RN17.
- **Resultado:** Core com 147 testes em 25 suítes, todos passando; `swiftlint lint --strict` sem violações.
- **Desvios do plano:** nenhum na regra.
- **Débitos criados:** nenhum.
- **Pendências:** revisão da regra por nutricionista com CRN, antes da loja. Próximo: PR 2 (registro das respostas).

## 2026-12-28 — Fatia 1 / PR 2 (registro das respostas)

- **Branch / PR:** `feat/goal-record` · PR #84 · CI verde na segunda execução (na primeira, o GitHub não achou máquina macOS; nada mudou no código) · mergeado (squash)
- **O que foi feito:** o que o app vai guardar, ainda sem arquivo nem tela.
  - `LocalDay`: dia do calendário gregoriano, guardado como "2026-12-28", com a conta de anos completos.
  - `GoalAnswers`: respostas com a data da idade e do peso. Refazer sem mudar a idade mantém a data antiga (RN37).
  - `GoalRecord`: situação, consentimento e metas por período (RN24). `saving` grava de hoje em diante, `period(on:today:)` responde a meta de um dia, `refreshed(on:)` refaz a conta quando a idade avança e `erased` é o que sobra depois de apagar.
  - `MeasureInput`: o que fica no campo ao digitar ou colar e a leitura de idade, altura e peso, dígito por dígito.
  - `GoalStoring`: a porta que o arquivo do PR 4 vai cumprir.
- **Arquivos:** `Packages/Core/Sources/Core/Goal/{LocalDay, GoalRecord, MeasureInput, GoalStoring}.swift`, `BodyMeasures.swift` (limites aceitos e leitura do JSON) e os testes em `Packages/Core/Tests/CoreTests/Goal/`.
- **Testes (critério coberto):**
  - `GoalRecordTests`: mudança no mesmo dia, no dia seguinte e com fuso ("Meta mudou"); 59 para 60 anos; relógio atrasado; descarte das medidas em `skipped`, `tracking` e `withheld` ("Menor de 18", "Sem meta por saúde"); JSON ida e volta, formato da versão 1, versão desconhecida e medidas danificadas.
  - `LocalDayTests`: fuso, ordem, dias que não existem, 29 de fevereiro, texto.
  - `MeasureInputTests`: tabela de teclado do design, separadores, colar, apagar ("Medida inválida").
- **Resultado:** Core com 180 testes em 28 suítes, todos passando; `swiftlint lint --strict` sem violações.
- **Desvios do plano (acréscimos de proteção):**
  - Relógio ou fuso antes do último período: `refreshed` não muda nada. Sem isso, quem viaja no dia em que a idade avança veria a meta ir e voltar.
  - Respostas de menor de 18 viram `withheld` ao salvar, mesmo que a tela erre.
  - Um arquivo com medidas fora dos limites é erro de leitura, nunca uma meta errada.
  - `GoalAnswers` tem campos `let`: muda só criando outra, para a regra das datas não ser pulada.
- **Decisões a confirmar:** quem respondeu a idade em 29 de fevereiro completa o ano em 1º de março; refazer as respostas sem mexer no peso conta como peso confirmado naquele dia (afeta só a pergunta da fatia 10).
- **Débitos criados:** nenhum.
- **Pendências:** PR 4 (arquivo, `GoalBook`, flags e textos).

## 2026-12-28 — Fatias 1 e 2 / PR 3 (componentes do questionário e do IMC)

- **Branch / PR:** `feat/goal-components` · PR #86 · CI verde · mergeado (squash)
- **O que foi feito:** só componentes novos no DesignSystem e duas cores. Nenhuma tela usa ainda, e os textos chegam prontos de quem usa (entram no PR 4).
  - `ChoiceCard`: borda de 2,5 e `checkmark` quando marcado; 92 de altura mínima, ou 64 sem apoio; sem ícone no texto de acessibilidade; haptic de seleção.
  - `MeasureCell` (número) e `MeasureMenuCell` (menu do sexo): a célula inteira abre o teclado; borda verde em foco e âmbar quando inválida. O foco é o da tela, para "Próximo" funcionar.
  - `StepBar`, `ValueRow` (empilha no texto de acessibilidade) e `BMIScale` (15 a 40, marcador preso na ponta, limites em lista no texto de acessibilidade).
  - `scaleLow` `#6CB8F0` e `scaleHigh` `#E07B4F` em `PratoPalette` e `PratoColor`.
- **Arquivos:** `Packages/DesignSystem/Sources/DesignSystem/Components/{ChoiceCard, ChoiceCardAppearance, MeasureCell, MeasureCellAppearance, StepBar, StepBarAppearance, ValueRow, BMIScale, BMIScaleLayout, GoalComponentsPreviews}.swift`, `PratoPalette.swift`, `PratoColor.swift` e testes.
- **Testes:** `BMIScaleTests` (posição do marcador, fora de 15 a 40, trechos das duas escalas), `ChoiceCardTests`, `MeasureCellTests`, `StepBarTests` e, em `PaletteAccessibilityTests`, contraste ≥ 3:1 das cores da escala.
- **Conferência visual:** simulador iOS 26.5, em 390 × 844, SE e AX5, e o maior texto comum no SE.
- **Resultado:** DesignSystem com 79 testes em 16 suítes, todos passando; `swiftlint lint --strict` sem violações.
- **Desvios do plano:** a célula do sexo virou um tipo próprio (`MeasureMenuCell`), porque não tem texto nem foco.
- **Débitos criados:** nenhum.
- **Para o PR 6:** escolher o teclado com `.keyboardType` na tela; alinhar a grade pelo topo, porque "Prefiro não dizer" pode ficar mais alto com texto grande; animar "1,65" virando "165"; conferir VoiceOver, que não foi testado em aparelho.

## 2026-12-29 — Fatias 1 e 2 / PR 4 (arquivo, flags e textos)

- **Branch / PR:** `feat/goal-file` · [PR #87](https://github.com/crlsribeiro/prato-ios/pull/87) · CI verde · mergeado em `develop` (squash)
- **O que foi feito:** tudo o que as próximas telas precisam para guardar e ler. **Nada muda na tela, nem em Dev.**
  - `GoalFileStore`: `Application Support/Goal/goal.json`. A pasta sai do backup antes da primeira gravação; se a marca falhar, nada é gravado. Gravação atômica, com proteção completa. Só "o arquivo não existe" conta como nada decidido; qualquer outra falha é `unreadable`. Os erros não levam conteúdo.
  - `GoalBook`: os três estados (`undecided`, `unreadable`, `decided`), salvar, apagar, meta de um dia e `refresh()`. Ilegível nunca abre o questionário nem é regravado sozinho.
  - `GoalCounters`: visto, concluído e pulado, em `goal.counters.*`.
  - Flags `home` e `dailyGoal`: YES em Dev, NO em QA e Prod. Com `dailyGoal` desligada, `GoalBook` é `nil` e o arquivo não é lido nem criado.
  - `SettingsInfo` recebe o próprio `GoalBook`, sem cópia das respostas.
  - 146 textos novos em pt-BR e en, copiados das tabelas por script. As 259 chaves antigas não mudaram.
- **Arquivos:** `App/Sources/Services/Goal/{GoalFileStore, GoalBook, GoalCounters}.swift`, `FeatureFlags.swift`, `AppComposition.swift`, `SettingsSheet.swift` (só `SettingsInfo`), `Config/{Dev, QA, Prod}.xcconfig`, `project.yml`, `Localizable.xcstrings` e testes.
- **Testes (critério coberto):**
  - `GoalFileStoreTests`, em pasta temporária real: ausente, ida e volta, vazio, corrompido, versão nova, sem permissão de leitura, fora do backup antes de gravar e depois de regravar, falha da marca, falha de gravação ("Falha ao guardar"), apagar, apagar com disco cheio e apagar sem sucesso.
  - `GoalBookTests`: cada estado, consentimento, histórico ("Meta mudou"), aniversário, falha ao salvar e ao apagar, fuso.
  - `GoalPrivacyTests`: sem log nas pastas `Goal`; do começo ao fim, `UserDefaults` só recebe os três contadores; o erro não mostra o conteúdo.
  - `GoalWiringTests`, `FeatureFlagsTests`, `SigningConfigurationTests`: flags por ambiente; flag desligada esconde, não apaga ("Flags desligadas").
  - `GoalStringsTests`: todas as chaves nos dois idiomas. A migração segue com V1 e V2 (`SchemaMigrationTests`, sem mudança).
- **Resultado:** 533 testes do app: 528 passaram e 5 foram pulados, os mesmos que já dependiam de permissão ou de aparelho; `swiftlint lint --strict` sem violações.
- **Desvios do plano:**
  - `savedAnswers` devolve `QuestionnaireAnswers` (objetivo, medidas com a idade de hoje e rotina), e não `GoalAnswers`, que guarda a idade como foi respondida.
  - Se só a marca do **arquivo** falhar, a gravação vale: a pasta já está fora do backup, e dizer "nada foi salvo" seria falso.
  - `home.counters.*` fica para o PR 10, com a home.
- **Textos que faltavam ou divergiam** (a confirmar):
  - Sem chave ou sem inglês nos documentos, criados aqui: `goal.result.a11y.perDay`, os seis `how.source.*` e as chaves `settings.diagnostics.goal.*`.
  - "Como calculamos" não cita a regra de 800 kcal, que entrou depois, na arquitetura. O texto foi mantido como estava no design. (Corrigido depois, no ajuste de textos.)
  - Os textos de sair e apagar usam as chaves `.goal` da arquitetura, no lugar de trocar as atuais como dizia o design.
- **Débitos criados:** nenhum.
- **Pendências:** conferir em aparelho a proteção com a tela bloqueada e o backup. `refresh()` na volta ao app entra com a virada do dia (PR 10). Próximos: PR 5 e PR 6.

## 2026-12-29 — Fatia 1 / PR 5 (apagar conta apaga as respostas)

- **Branch / PR:** `feat/delete-answers` · [PR #88](https://github.com/crlsribeiro/prato-ios/pull/88) · CI verde · mergeado em `develop` (squash)
- **O que foi feito:**
  - Ordem: Keychain, refeições (se pedidas), respostas, Apple Saúde. As respostas só são tocadas depois das refeições. `AccountSession` não mudou.
  - Se as respostas não saírem, a folha final diz que elas continuam, com **Tentar de novo**, que repete só essa parte.
  - `account.deletionInProgress` (`account` ou `accountAndMeals`) entra antes do primeiro passo e sai quando tudo terminou ou quando nada foi apagado.
  - Se a marca ainda estiver lá na abertura, depois da leitura do Keychain, o app pergunta "A exclusão não terminou.". Nada é apagado antes da resposta.
  - Os textos com sufixo `.goal`, em apagar e sair, só aparecem quando há respostas guardadas. Arquivo ilegível conta como "há".
  - `dailyGoal` desligada com arquivo antigo: apagar a conta remove `goal.json`. Quem nunca teve o arquivo não ganha marca, arquivo nem texto novo.
- **Arquivos:** `Features/Settings/{AccountDeletion, AccountDeletedSheet, AccountDeleteButton, AccountSection, SettingsSheet}.swift`, `RootView.swift`, `AppComposition.swift` e, novos, `Features/Settings/{AccountDeletionSupport, UnfinishedDeletion}.swift` e `Services/Account/DeletionMarker.swift`.
- **Testes (critério coberto):**
  - `AccountAnswersDeletionTests`: "Apagar conta, com e sem refeições"; "Falha ao apagar"; a ordem conferida em cada passo; falha no Keychain, nas refeições e nas respostas; arquivo ilegível; sem respostas; flag desligada com arquivo antigo, com falha e nunca usada.
  - `UnfinishedDeletionTests`: app fechado depois de cada passo, com a flag ligada e desligada; terminar; manter; fechar de novo sem responder; esperar o Keychain; falhas ao terminar.
  - Os testes antigos de exclusão passam sem nenhuma alteração.
  - Neste PR os testes foram escritos logo depois do código, e não antes, embora o commit deles venha primeiro.
- **Resultado:** 562 testes do app: 557 passaram e 5 foram pulados, os mesmos de antes; `swiftlint lint --strict` sem violações. A pergunta e a folha com "Tentar de novo" foram vistas no simulador (iPhone 17, iOS 26.5, pt-BR), no tamanho normal; no maior texto, só a pergunta e a parte de cima da folha.
- **Desvios do plano (proteções):**
  - Quando só as respostas falham, a marca passa de `accountAndMeals` para `account`. Senão, "Terminar" apagaria refeições salvas depois.
  - Com a flag desligada, quem tem arquivo antigo também recebe a marca, para a exclusão poder ser retomada.
  - Se terminar falhar com "Nada foi apagado", a marca continua e a pergunta volta na próxima abertura.
  - Depois de "Terminar de apagar", a folha só aparece se algo ficou para trás. Se tudo saiu, nada é mostrado.
- **Débitos criados:** nenhum.
- **Riscos conhecidos:** se as refeições e a volta da conta falharem juntas, a marca segue `accountAndMeals`. Refeições salvas ou uma conta criada antes da próxima abertura também saem se a pessoa tocar em "Terminar de apagar", e a pergunta não dizia isso. (Corrigido depois, no ajuste de textos.)
- **Pendências:** conferir a confirmação e a folha em aparelho, com uma conta Apple de verdade e VoiceOver. Próximo: PR 6.

## 2026-12-29 — Fatia 1 / Ajuste de textos (exclusão interrompida e "Como calculamos")

- **Branch / PR:** `fix/unfinished-deletion-texts` · [PR #89](https://github.com/crlsribeiro/prato-ios/pull/89) · CI verde · mergeado em `develop` (squash)
- **O que foi feito:** só textos. A lógica de exclusão não mudou.
  - A pergunta "A exclusão não terminou." agora diz o que "Terminar de apagar" tira, conforme o que foi pedido, e não afirma mais que o app fechou. Em conta e refeições, avisa que saem também as refeições salvas depois da primeira tentativa.
  - As respostas só são citadas quando há respostas guardadas. Com `dailyGoal` desligada e sem arquivo antigo, elas não aparecem.
  - Apple Saúde: terminar também apaga lá o que o Prato gravou, desde que haja permissão. A frase só entra em conta e refeições e quando alguma refeição pode estar lá.
  - "Quando não damos meta" cita o gasto estimado menor que 800 kcal por dia, como o `GoalCalculator`.
- **Arquivos:** `UnfinishedDeletion.swift`, `RootView.swift`, `Localizable.xcstrings`, testes, `02-design.md` e `03-arquitetura.md`.
- **Testes:** `UnfinishedDeletionTextTests` (cada escopo, com e sem respostas, flag desligada, refeições salvas depois, com e sem Apple Saúde) e `GoalStringsTests`.
- **Resultado:** 570 testes do app: 565 passaram e 5 foram pulados, os mesmos de antes; `swiftlint lint --strict` sem violações. A pergunta foi vista no simulador nos dois escopos, sem respostas guardadas; os textos com respostas e com Apple Saúde, só por teste.
- **Desvios do plano:** `account.unfinished.body` virou cinco chaves.
- **Débitos criados:** nenhum.
- **Pendências:** nenhuma.

## 2026-12-29 — Fatia 1 / PR 6 (modelo e telas do questionário)

- **Branch / PR:** `feat/questionnaire` · [PR #90](https://github.com/crlsribeiro/prato-ios/pull/90) · CI verde · mergeado em `develop` (squash)
- **O que foi feito:** objetivo, consentimento, medidas, rotina e saúde. **Ainda sem entrada no app:** nada muda para quem usa, nem em Dev.
  - `QuestionnaireModel`: as respostas ficam só na memória. `start()` ("Começar") é o único ponto que grava respostas, todas de uma vez. "Pular" e "Agora não" gravam só que a pessoa pulou; "Acompanhar" grava só essa escolha e termina ali.
  - `MeasuresForm`: digitação, erros e a regra de menor de 18. Ao sair da idade com menos de 18, os outros campos somem e são limpos.
  - Marcar uma situação de saúde apaga as medidas da memória no mesmo toque.
  - Refazer abre preenchido, com a saúde em branco. "Cancelar" e "Agora não" mantêm o que estava guardado.
  - Pendências do #86: teclado numérico em Idade e decimal em Altura e Peso; grade alinhada pelo topo, com uma coluna no texto de acessibilidade; "1,65" vira "165" com cruzamento de opacidade. Com Reduzir Movimento o cruzamento continua, e a rolagem até o campo e o recolhimento dos campos ficam sem animação.
  - `MeasureCell`: um caractere recusado continuava desenhado no campo ("1234" na idade, com 123 guardado). Corrigido.
- **Arquivos:** `App/Sources/Features/Goal/{QuestionnaireModel, MeasuresForm, QuestionnaireScreen, QuestionnairePage, QuestionnaireChoices, ConsentStep, MeasuresStep, QuestionnairePreviews}.swift` (novos), `MeasureCell.swift`, `MeasureCellAppearance.swift`, `GoalCalculator.swift` (só a idade mínima, agora pública) e testes.
- **Testes (critério coberto):**
  - `MeasuresFormTests`: "Medida inválida", "Menor de 18", metros, separador solto, colar texto, ordem dos campos, preenchido.
  - `QuestionnaireModelTests`: caminho inteiro sem gravar antes de "Começar"; "Acompanhar"; "Pular ou recusar o consentimento"; "Fechar no meio"; "Falha ao guardar"; "Sem meta por saúde"; voltar mantém.
  - `QuestionnaireRedoTests`: preenchido, cancelar, sem consentimento, falha ao gravar.
- **Conferência visual:** roteiro automático em um app temporário, fora do repositório, com teclado aberto, em iPhone 17 e iPhone SE (iOS 26.5, pt-BR), no texto normal e no AX5.
- **Resultado:** 602 testes do app: 597 passaram e 5 foram pulados, os mesmos de antes. Core com 180 e DesignSystem com 79, todos passando; `swiftlint lint --strict` sem violações.
- **Desvios do plano:**
  - O PR passou do limite de cerca de 450 linhas (são cerca de 900, com 5 telas e o modelo) e não foi dividido.
  - Quem marca uma situação de saúde por engano e troca para "Nenhuma delas" volta para Medidas, vazia: as medidas já foram descartadas.
  - `QuestionnaireScreen` recebe a tela de resultado de fora. O PR 7 entrega essa tela.
- **Débitos criados:** no iPhone SE com AX5 e teclado aberto, "Próximo" fica no fim da rolagem, pela regra dos 40% do design; a pessoa toca direto no próximo campo, ou rola a tela, o que fecha o teclado.
- **Pendências:** VoiceOver em aparelho e iOS 18, que não tem simulador neste Mac. Os contadores (visto, concluído, pulado) ainda não são registrados: entram com a rota, no PR 8. Próximo: PR 7.

## 2026-12-29 — Fatia 1 / Ajuste do questionário (medidas apagadas)

- **Branch / PR:** `fix/measures-cleared-note` · [PR #91](https://github.com/crlsribeiro/prato-ios/pull/91) · CI verde · mergeado em `develop` (squash)
- **O que foi feito:** quem marca uma situação de saúde e volta para Medidas agora lê "As medidas desta tela foram apagadas. Para eu calcular, preencha de novo." O descarte continua no mesmo toque. O aviso some no primeiro campo preenchido, não diz o motivo e fica só na memória.
- **Arquivos:** `QuestionnaireModel.swift`, `MeasuresForm.swift`, `MeasuresStep.swift`, `QuestionnairePreviews.swift`, `Localizable.xcstrings`, `02-design.md` e testes.
- **Testes:**
  - `QuestionnaireModelTests`: as três situações; "Continuar" sem preencher não tira o aviso; começar pelo Sexo tira; sem situação marcada não há aviso; o arquivo gravado é igual ao de quem nunca viu o aviso.
  - `MeasureTypingRegressionTests` (novo): os dois defeitos do campo numérico corrigidos no #90, digitados na tela de verdade. Com o código anterior, os testes falham. Rodam no CI, junto com os testes do app.
- **Resultado:** 609 testes do app: 604 passaram e 5 foram pulados, os mesmos de antes; `swiftlint lint --strict` sem violações. O aviso foi visto em iPhone 17 e iPhone SE, no texto normal e no AX5.
- **Desvios do plano:** o aviso também aparece se a pessoa voltar para Medidas com a situação ainda marcada, porque os campos estão vazios do mesmo jeito.
- **Débitos criados:** nenhum.
- **Pendências:** nenhuma. Próximo: PR 7.

## 2026-12-29 — Fatias 1 e 2 / PR 7, parte 1 (resultado, IMC e "Como calculamos")

- **Branch / PR:** `feat/goal-result` · [PR #92](https://github.com/crlsribeiro/prato-ios/pull/92) · CI verde · mergeado em `develop` (squash)
- **O que foi feito:** a última tela do questionário. **Ainda sem entrada no app:** ela chega com a parte 2, em Ajustes.
  - `ResultScreen`: as 8 linhas da tabela do design. Os números vêm prontos do `GoalCalculator`; um número que não existe não tem linha. As três respostas de saúde mostram exatamente a mesma tela.
  - `GoalRing`: fecha de 0 a 100% em 0,7 s enquanto o número conta; com Reduzir Movimento, já aparece pronto. Sem meta, contorno com talheres.
  - `BMICard`: valor, classificação e escala, com as faixas de 60 anos ou mais. Os limites vêm do Core (`BodyMassIndex.Scale.limits`).
  - `HowSheet`: texto local, igual para todos, com as 6 fontes.
  - Falha ao guardar: aviso, "Tentar de novo" e "Seguir sem meta". Nada é gravado antes de "Começar".
- **Arquivos:** `App/Sources/Features/Goal/{ResultScreen, GoalRing, BMICard, HowSheet, QuestionnaireScroll}.swift` (novos), `QuestionnaireModel.swift`, `QuestionnaireScreen.swift`, `QuestionnairePage.swift`, `QuestionnaireChoices.swift`, `QuestionnairePreviews.swift`, `BodyMassIndex.swift` e testes.
- **Testes (critério coberto):**
  - `GoalResultTests`: cada linha da tabela, percorrendo o questionário ("Exemplos conferidos", "IMC baixo", "Sem meta por saúde", "Menor de 18", "IMC para 60 anos ou mais"); "Falha ao guardar", com tentar de novo, seguir sem meta e refazer; textos neutros; "Como calculamos, sem internet".
  - `BodyMassIndexTests`: os limites desenhados são os mesmos em que a classificação muda.
- **Resultado:** 619 testes do app: 614 passaram e 5 foram pulados, os mesmos de antes. Core com 181 e DesignSystem com 79, todos passando; `swiftlint lint --strict` sem violações. Telas vistas em iPhone 17 e iPhone SE (iOS 26.5), no texto normal e no AX5, em pt-BR e, no texto normal, em inglês.
- **Desvios do plano:**
  - O PR 7 foi dividido em dois, porque passaria de 450 linhas: resultado e Ajustes.
  - Refazer sem conseguir gravar, com uma meta já guardada: o botão é "Cancelar", e não "Seguir sem meta", porque a meta antiga continua valendo.
  - Sem nenhum número na tela (saúde e menor de 18), a frase "É uma estimativa…" não aparece; "Como calculamos" continua.
  - Espaços um pouco menores que os do design, para tudo caber sem rolar no iPhone 17.
- **Débitos criados:** nenhum.
- **Pendências:** VoiceOver, haptics e iOS 18 em aparelho. Próximo: parte 2.

## 2026-12-29 — Fatias 1 e 2 / PR 7, parte 2 (Ajustes > Minha estimativa)

- **Branch / PR:** `feat/goal-settings` · [PR #93](https://github.com/crlsribeiro/prato-ios/pull/93) · CI verde · mergeado em `develop` (squash)
- **O que foi feito:** a seção "Minha estimativa", depois de "Conta". É a primeira entrada do questionário no app, só com `dailyGoal` ligada (Dev).
  - Cinco estados: com meta, só água, sem estimativa, sem respostas e arquivo ilegível.
  - Refazer abre preenchido, com a saúde em branco; Cancelar mantém o que havia.
  - Apagar pede confirmação; se falhar, avisa e oferece "Tentar de novo".
  - Arquivo ilegível: "Não consegui abrir sua meta.", com Tentar de novo, Refazer respostas e Apagar meus dados. Nada é gravado por cima sem a pessoa pedir.
  - Com a flag desligada, `goal` é `nil` e a seção não existe.
- **Arquivos:** `App/Sources/Features/Goal/EstimateSection.swift` (novo), `SettingsSheet.swift`, `Localizable.xcstrings` (`home.goalError`, que já estava no design) e testes.
- **Testes (critério coberto):**
  - `EstimateSectionTests`: cada estado e suas ações; "Mudar ou apagar antes de existir a tela Conta"; calcular, refazer, cancelar; arquivo ilegível; falha ao apagar.
  - `EstimateScreenshots` (local, fora do CI, como os outros roteiros): o caminho inteiro no app de verdade: calcular, começar, fechar e reabrir, refazer, cancelar e apagar.
  - Nesta parte, os testes foram escritos junto com o código, e não vistos falhar antes.
- **Resultado:** 632 testes do app: 627 passaram e 5 foram pulados, os mesmos de antes; `swiftlint lint --strict` sem violações. O caminho inteiro foi visto no app de verdade em iPhone 17 e iPhone SE (iOS 26.5), no texto normal e no AX5.
- **Desvios do plano:**
  - Abrir Ajustes relê o arquivo se ele estava ilegível e atualiza a idade.
  - "Cancelar" na primeira vez não conta como pular: o questionário ainda vai aparecer quando a rota chegar, no PR 8.
- **Débitos criados:** nenhum.
- **Pendências:** VoiceOver, proteção com a tela bloqueada e backup, em aparelho. Próximo: PR 8.
  - Toque perdido no simulador, com a máquina sobrecarregada: 4 vezes a ação não aconteceu. Foram 2 no "Começar" e 1 na linha "Apagar meus dados" (botão comum de lista), no iPhone SE, e 1 no "Continuar" da rotina, no iPhone 17. Nada foi gravado nem apagado. Com a máquina livre, 22 toques em "Começar" funcionaram. Causa não encontrada; conferir no aparelho.

## 2026-12-29 — Fatias 1 e 2 / PR 8 (o questionário abre sozinho)

- **Branch / PR:** `feat/questionnaire-route` · [PR #94](https://github.com/crlsribeiro/prato-ios/pull/94) · CI verde · mergeado em `develop` (squash)
- **O que foi feito:** com `dailyGoal` ligada, o questionário abre uma vez, depois do login ou de "Continuar sem conta", ou direto para quem já usava o app. **Fatias 1 e 2 completas em Dev.**
  - Só "nada decidido" abre. Arquivo ilegível vai para a câmera, como hoje.
  - Fechar no meio pergunta de novo, vazio, na próxima abertura. Depois de decidido, não abre mais sozinho.
  - Quem já tem refeições lê "Suas refeições continuam aqui."
  - `RingHandoff` leva o anel a qualquer lugar: da entrada para a primeira barra, do resultado para o obturador. Com Reduzir Movimento, ou sem anel na tela, fica o fade.
  - Diagnóstico: questionário visto, concluído e pulado.
  - Os avisos do Apple Saúde e de sessão encerrada esperam o questionário terminar.
  - A home só chega no PR 10: com `home` ligada, o app continua indo para a câmera. Com `dailyGoal` desligada, a abertura não muda.
- **Arquivos:** `App/Sources/Navigation/RingHandoff.swift` (novo, no lugar de `PlateHandoff`), `AppRouter.swift`, `RootView.swift`, `AppComposition.swift`, `DiagnosticsSection.swift`, `SettingsSheet.swift`, `LoginMotion.swift`, `LoginScreen.swift`, `QuestionnaireModel.swift`, `QuestionnairePage.swift`, `GoalRing.swift`, `TodayViewModel.swift`, `PlateMark.swift`, `StepBar.swift`, testes e roteiros.
- **Testes (critério coberto):**
  - `GoalEntryTests`: `dailyGoal` ligada e desligada × não decidido, decidido e ilegível, na abertura e depois da entrada; o app montado com `home` e `dailyGoal` nas quatro combinações; "Pular ou recusar o consentimento"; "Fechar no meio"; já usava o app; contadores.
  - `RingHandoffTests`: de onde sai e onde pousa; quando fica só o fade.
  - `SettingsDiagnosticsTests`: as três linhas; nunca em produção.
  - No simulador, com o app montado: arquivo ilegível e `dailyGoal` desligada abrem na câmera.
  - `QuestionnaireScreenshots` (local): desde a instalação limpa, em iPhone 17 e iPhone SE, no texto normal e no AX5. Também a atualização por cima da versão anterior, com uma refeição salva por ela: a refeição continuou no banco.
- **Toques ignorados (investigação do PR 7):** `QuestionnaireTaps` faz o caminho completo e confere o efeito de cada toque. Uma biblioteca de teste, fora do repositório, anota os toques que chegam ao app.
  - Máquina livre, um simulador por vez, iOS 26.5, texto normal, metade das voltas pelo questionário que abre sozinho e metade por Ajustes.
  - iPhone SE, 32 voltas: "Continuar" 96 toques (32 em cada tela), "Começar" 32, "Apagar meus dados" 32, a confirmação de apagar 32 e "Ver meu resultado" 32. iPhone 17, 10 voltas: 30, 10, 10, 10 e 10.
  - Os 294 toques chegaram ao app e fizeram efeito; nenhum foi ignorado. **As 4 falhas do PR 7 não se repetiram, então a causa continua desconhecida.** O teste não foi feito com a máquina sobrecarregada nem em aparelho.
- **Resultado:** 649 testes do app: 644 passaram e 5 foram pulados, os mesmos de antes; DesignSystem com 81, todos passando; `swiftlint lint --strict` sem violações.
- **Desvios do plano:**
  - Os contadores só contam o que foi gravado: se "Pular" não gravou, a pergunta volta, e contar agora contaria duas vezes. Refazer por Ajustes não conta.
  - Sem meta no resultado, não há anel cheio para virar o obturador: fica o fade.
  - `PlateMark` ganhou a espessura e `StepBar` a parte acesa da barra atual, no DesignSystem.
- **Débitos criados:** nenhum.
- **Pendências:** VoiceOver, haptics, iOS 18 e o pedido de permissão da câmera depois do questionário, em aparelho (o simulador não tem câmera). Entrar com a Apple e ver o nome no título, em aparelho. Em Dev e QA, o selo do ambiente fica colado às barras do questionário; em produção ele não existe. Próximo: PR 9.

## 2026-12-29 — Fatias 3 e 4 / PR 9 (peças da home, ainda sem uso)

- **Branch / PR:** `feat/home-pieces` · [PR #95](https://github.com/crlsribeiro/prato-ios/pull/95) · CI verde · mergeado em `develop` (squash)
- **O que foi feito:** as peças que o PR 10 vai montar. Nenhuma tela usa ainda; nada muda no app.
  - `DayBalance`: faltam X, perto da meta (até 50 kcal para mais ou para menos) ou acima da meta. Nunca diz quanto passou.
  - `DayGreeting` e `MealMoment`: saudação e nome da refeição pelo horário do iPhone.
  - `DayRingLayout`: onde fica cada parte e cada foto; fotos próximas demais dividem um lugar. `DayRingSize`: as medidas dos 3 tamanhos. `DayRing`: o desenho.
  - `ShutterButton`: o obturador da câmera e o botão maior da home, com ou sem brilho.
- **Arquivos (só novos):** `Core/Day/{DayBalance, DayGreeting, MealMoment}.swift`, `DesignSystem/Components/{DayRing, DayRingLayout, DayRingSize, DayRingPreviews, ShutterButton}.swift` e testes.
- **Testes (critério coberto):**
  - `DayBalanceTests`: "Perto e acima da meta" com 1.590, 1.600, 1.700 e 1.710 de 1.650, e os vizinhos 1.599 e 1.701.
  - `DayTimesTests`: o primeiro e o último minuto de cada horário, e outro fuso.
  - `DayRingLayoutTests`: as 4 tabelas do design nos 3 tamanhos; acima da meta; vazio; 0 kcal; sem meta; 20 mil dias sorteados por tamanho.
  - `ShutterButtonTests`: as medidas dos dois botões.
- **Resultado:** Core com 186 testes e DesignSystem com 94, todos passando; `swiftlint lint --strict` sem violações. Previews vistos no simulador com 0, 1, 4 e 20 refeições, com e sem meta, nos 3 tamanhos.
- **Desvios do plano:** `DayRingSize` e `DayRingPreviews` em arquivos próprios, para manter cada um curto.
- **Débitos criados:** nenhum.
- **Pendências:** textos, acessibilidade do anel e animação entram com a tela, no PR 10. A câmera ainda usa o obturador antigo. Próximo: PR 10.

## 2026-12-29 — Fatia 3 / PR 10a (base da home, sem mudança na tela)

- **Branch / PR:** `feat/home-groundwork` · [PR #96](https://github.com/crlsribeiro/prato-ios/pull/96) · CI verde · mergeado em `develop` (squash)
- **O que foi feito:** o PR 10 passaria do tamanho G, então foi dividido em dois. Este traz as regras e a correção da câmera; a tela vem no 10b. Nenhuma tela muda.
  - **Câmera:** cada abertura tem um número. O `stop()` atrasado da tela antiga é ignorado, e quem sai enquanto o iPhone pede a permissão não liga a câmera.
  - `HomeContent`: tudo o que a home diz sobre um dia, decidido sem tela. `HomeMeal`: nome da refeição pelos alimentos.
  - `TodayViewModel.dayMayHaveChanged()`: dia novo mostra hoje e fecha o diálogo de apagar; no mesmo dia, em outro fuso, mantém o dia que estava na tela. Ninguém chama ainda.
  - Todos os textos da home, em pt-BR e en.
  - `DayActions`: Ajustes, apagar e avisos, iguais nas duas telas do dia. `MealThumbnail` decodifica cada foto uma vez.
  - `DayRing` sem fotos, para esta fatia, e com o trecho novo crescendo.
- **Testes (critério coberto):**
  - `CameraVisitTests` (regressão): `stop()` atrasado; sair durante a permissão; `start()` abandonado.
  - `HomeContentTests`: "Manhã com meta", "Durante o dia", "Perto e acima da meta", "Total com estimativa pela foto", "Sem meta", "Falha ao ler", "Salvar e desfazer", dia anterior e nomes.
  - `DayChangeTests`: "O dia virou", mesmo dia, dia passado, 5 mudanças de fuso e relógio atrasado.
  - `HomeStringsTests`: textos do design; nenhum culpa ou elogia.
- **Resultado:** 679 testes do app: 674 passaram e 5 foram pulados, os mesmos de antes. Core com 188 e DesignSystem com 94, todos passando. `swiftlint lint --strict` sem violações.
- **Desvios do plano:** três textos de VoiceOver a mais, para dia anterior e para estimativa sem meta: o design só previa "Hoje, …".
- **Débitos criados:** nenhum.
- **Pendências:** a câmera de verdade, entrando e saindo rápido, só em aparelho. Próximo: PR 10b.

## 2026-12-29 — Fatia 3 / PR 10b (a home)

- **Branch / PR:** `feat/home` · [PR #97](https://github.com/crlsribeiro/prato-ios/pull/97) · mergeado em `develop` (squash), só com o CI verde
- **O que foi feito:** com `home` ligada, o app abre no dia da pessoa. **Fatia 3 completa em Dev.**
  - Dia vazio, com meta: "Para hoje, você precisa de", as calorias no anel e a água em litros e copos. Durante o dia: quanto falta, o anel por refeição, a lista e os nutrientes.
  - Câmera a um toque, de qualquer estado. Abrir a home não liga a câmera nem pede permissão.
  - Dia anterior e próximo, Ajustes pelo avatar, erro ao ler refeições, erro ao ler a meta e armazenamento temporário.
  - Refeição salva: a tela aparece como estava e depois o trecho cresce. Desfazer volta os números.
  - Virada do dia: na meia-noite, na volta ao app e com outro fuso ou relógio. Câmera e prato em andamento não são interrompidos.
  - O anel do resultado esvazia até virar o anel do dia (0,6 s); o da entrada também vai para a home.
  - Avisos do Apple Saúde e de sessão encerrada ficam abaixo do topo, sem cobrir o avatar.
  - Diagnóstico: home aberta e câmera aberta pela home.
  - Com `home` desligada, abertura e `TodayScreen` ficam como antes. QA e loja continuam com as flags desligadas.
- **Arquivos:** `App/Sources/Features/Home/{HomeScreen, HomeHeader, HomeRing, HomeParts, HomeCounters, HomePreviews, TodayViewModel+Home}.swift` (novos), `AppRouter`, `RootView`, `AppComposition`, `RingHandoff`, `SettingsSheet`, `DiagnosticsSection`, os dois avisos, testes e roteiros.
- **Testes (critério coberto):**
  - `HomeRouteTests`: as 8 combinações de `home`, `dailyGoal` e `login`; já decidido e arquivo ilegível; "Fotografar em um toque"; home sem tocar na câmera; "Salvar e desfazer"; "O dia virou" na home, na câmera e no prato; "Meta mudou"; "Falha ao ler"; contadores.
  - `GoalEntryTests` (o app montado, por flag), `RingHandoffTests`, `NoticePlacementTests`, `SettingsDiagnosticsTests`.
  - `HomeScreenshots` (local, iOS 26.5): da instalação limpa até salvar, desfazer e trocar de dia, no iPhone 17 e no SE. No AX5 do SE, até a câmera: dali o roteiro toca na galeria do sistema por posição, e ela muda com o texto grande.
- **Resultado:** 696 testes do app: 691 passaram e 5 foram pulados, os mesmos de antes. Core com 188 e DesignSystem com 94, todos passando. `swiftlint lint --strict` sem violações.
- **Desvios do plano:**
  - VoiceOver: o botão da câmera não fica logo depois do anel, porque a lista é um bloco só. No lugar, o anel tem a ação "Fotografar prato" e o toque duplo com dois dedos abre a câmera de qualquer ponto.
  - A linha dos nutrientes some atrás da barra com um degradê curto, para nenhum texto passar atrás do botão.
- **Débitos criados:** nenhum.
- **Pendências:** em aparelho: câmera de verdade, VoiceOver, haptics, meia-noite real, nome vindo da Apple e iOS 18. Fotos no anel, grupos e o voo da foto: PR 11.

## 2026-12-29 — Fatia 4 / PR 11 (cada prato no anel)

- **Branch / PR:** `feat/ring-photos` · [PR #98](https://github.com/crlsribeiro/prato-ios/pull/98) · mergeado em `develop` (squash), só com o CI verde
- **O que foi feito:** **fatia 4 completa em Dev.**
  - A foto de cada refeição fica no fim do trecho dela. Fotos próximas demais viram um grupo com a quantidade. Sem meta, ficam distribuídas por igual no contorno.
  - Refeição sem foto: talheres com um contorno fino, no anel e na lista. Refeição de 0 kcal tem foto e nenhum trecho.
  - Ao confirmar, a foto voa do prato até o lugar dela (0,45 s); depois o trecho cresce até ela e os números contam (0,5 s), com haptic. Desfazer recolhe em 0,3 s.
  - Só fade, sem voo: Reduzir Movimento, refeição sem foto, foto do prato rolada para fora da tela, lugar atrás da barra ou coberto por outra foto do grupo.
  - Desfazer, apagar, trocar de dia ou abrir a câmera no meio do voo cancela o pouso.
  - Home → câmera: o botão vai até o lugar do obturador, menor e sem o ícone (0,3 s). A câmera já começa a ligar.
  - Outro dia é outro anel: troca com fade, sem misturar os trechos dos dois dias.
- **Arquivos:** `App/Sources/Navigation/{HomeFlights, HomeFlightViews}.swift` (novos), `RootView`, `HomeRing`, `HomeScreen`, `HomeContent`, `HomeParts`, `TodayViewModel`, `MealRow`, `PlateScreen`, `PlateComponents`, `CameraScreen` (usa o `ShutterButton`), `DayRing`, `DayRingLayout` e testes.
- **Defeitos encontrados no vídeo e corrigidos aqui:**
  - Desde o PR 10b, o trecho novo aparecia inteiro, em um quadro. Em uma linha de lista, o SwiftUI anima o que sai, mas não o que entra. Agora o próprio trecho controla a entrada.
  - Na primeira correção, o app fechava sozinho: a transição roda fora da thread principal. Ficou um teste que desenha a tela de verdade.
  - Ao confirmar o prato ou abrir a câmera, a tela antiga sumia de uma vez e deixava um quadro preto. Agora sai com fade. Vale só com `home` ligada.
- **Testes (critério coberto):**
  - `HomeFlightsTests`: pouso, Reduzir Movimento, sem foto, sem origem, destino desconhecido, interrompido no meio, próxima refeição, botão até o obturador.
  - `HomeContentTests`: "Cada prato no anel", lugar da refeição que chega, foto da galeria de uma hora anterior, primeira refeição de um dia passado.
  - `DayRingLayoutTests`: lugar da foto nos 3 tamanhos, em grupo e sem meta.
  - `DayChangeTests`: um haptic por refeição; desfeita ou apagada antes de chegar.
  - `HomeMotionTests` (regressão): a refeição entra e sai do anel sem fechar o app.
- **Conferência em vídeo (simulador, iOS 26.5):** resultado → anel do dia, voo da foto, trecho crescendo, desfazer, grupo, acima da meta, sem meta, outro dia, botão → obturador e Reduzir Movimento.
- **Resultado:** 707 testes do app: 702 passaram e 5 foram pulados, os mesmos de antes. Core com 188 e DesignSystem com 96, todos passando. `swiftlint lint --strict` sem violações.
- **Desvios do plano:** com Reduzir Movimento, a lista ainda desliza um pouco quando o título muda de altura. É a animação da lista do sistema.
- **Débitos criados:** nenhum.
- **Pendências:** em aparelho: fluidez, haptic, câmera de verdade e VoiceOver. iOS 18. Próximo: Pilar 5 das fatias 1 a 4, ou fatia 5.

## 2027-01-01 — Fatia 5 (Minha conta)

- **Branch / PR:** `feat/account-screen` · PR #108 · CI verde · mergeado (squash)
- **O que foi feito:** com `home` ligada, o avatar da home abre "Minha conta". Com `home` desligada, os Ajustes continuam como antes.
  - Topo: nome e "Usando Iniciar sessão com a Apple", ou o botão de entrar para quem está sem conta.
  - Minha estimativa: objetivo, calorias e água por dia, IMC, "Refazer respostas" e "Como calculamos".
  - Meus dados: peso, altura, idade de hoje, sexo e rotina, com "Apagar meus dados". Sem respostas, aparece só "Calcular minha estimativa".
  - Sair e Apagar conta no fim, só com sessão e sempre com confirmação. Sair fecha a tela e volta para o login, como antes.
  - Ajustes vira uma linha: falar resultado, envio de fotos, Apple Saúde e, em Dev e QA, Diagnóstico. Não repete a conta nem a estimativa.
- **Arquivos:** `AccountExitButtons` e `PreferencesSections` (novos), `SettingsSheet`, `AccountSection`, `EstimateSection`, `BMICard`, `ResultScreen`, `HomeHeader`, textos, testes e roteiros.
- **Testes (critério coberto):** `AccountScreenTests`: "Ver e mudar meus dados" (68 para 68,1 kg dá 1.550 kcal), "Sem meta", "Sair" e sair com falha, "Apagar meus dados", a flag e os textos. As exclusões e a volta ao login continuam nos testes que já existiam. `AccountScreenshots` (local) percorre a tela sem conta.
- **Resultado:** 815 testes do app: 809 passaram e 6 foram pulados, no simulador iOS 26.5. `swiftlint --strict` sem violações. Tela vista no iPhone 17 em pt-BR, em inglês e em AX5.
- **Defeito encontrado na captura e corrigido aqui:** objetivo e sexo apareciam com a chave do texto.
- **Desvios do plano:**
  - Não há e-mail na tela: o app nunca pede o e-mail à Apple (PRD do login).
  - Ajustes fica a um toque, e não na mesma lista da RN34, para a tela ficar curta como na imagem 08.
  - "Mudar" refaz o questionário já preenchido; não há edição campo a campo.
  - **Não entrou:** estimativa para quem só acompanha, sem virar meta. Pede um estado novo no arquivo de respostas. Hoje essa pessoa refaz as perguntas e escolhe um objetivo.
- **Débitos criados:** `SettingsSheet` mantém as duas versões até a flag `home` sair.
- **Pendências:** em aparelho: sair e apagar com uma Conta Apple de verdade e VoiceOver com voz. Próximo: fatia 6.

## 2027-01-01 — Fatia 6 (Sobre)

- **Branch:** `feat/about-screen`
- **O que foi feito:** "Sobre" abre por Minha conta, que já mostra a versão na linha.
  - Versão e build lidos do próprio app. A versão do projeto passou de 0.1.0 para **1.0.0**, como o dono pediu.
  - Os números: aviso de que é estimativa e não substitui médico ou nutricionista, e quem faz cada parte da conta.
  - Tabelas de alimentos: citações da USDA (FNDDS 2021-2023) e da TACO, com os termos e o link de cada uma.
  - Privacidade da foto: o mesmo texto do pedido de permissão (Google, até 55 dias).
  - Licenças: o app não tem biblioteca de terceiros. Conferido nos pacotes e em todos os `import`.
  - Ajustes não repete mais nada disso: o envio de fotos ficou com um rodapé curto que aponta para Sobre.
- **Termos conferidos na fonte oficial em 2027-01-01:** [USDA](https://fdc.nal.usda.gov/api-guide/), domínio público, CC0 1.0; [TACO, 4ª ed.](https://www.nepa.unicamp.br/arquivo/uploads/taco-4-edicao-ampliada-e-revisada/taco_4_edicao_ampliada_e_revisada/), página iii, "É permitida a reprodução parcial ou total desta obra, desde que citada a fonte".
- **Política e contato:** um lugar só, `Config/Base.xcconfig` (`PRIVACY_POLICY_PAGE` e `SUPPORT_EMAIL`), os dois vazios. Sem valor válido, a linha não aparece. **Bloqueia TestFlight externo e loja.**
- **Arquivos:** `AboutInfo` e `AboutSections` (novos), `SettingsSheet`, `PreferencesSections`, `PhotoSendSection`, `project.yml`, `Base.xcconfig`, textos, testes e roteiro.
- **Testes (critério coberto):** `AboutTests`: "Versão real", "Fontes, sem internet" (citações dentro do app), "Política ou contato não definidos", os dois links com valores de exemplo e os textos. `AccountScreenshots` (local) abre Sobre no app de verdade.
- **Resultado:** 822 testes do app: 816 passaram e 6 foram pulados, no simulador iOS 26.5. `swiftlint --strict` sem violações. Telas vistas no iPhone 17 e no SE, em pt-BR, em inglês e em AX5.
- **Desvios do plano:** a checagem que reprova o envio sem política ou contato é um item manual do [checklist de entrega](05-entrega.md), porque ainda não há automação de envio.
- **Débitos criados:** nenhum.
- **Pendências:** endereço da política e e-mail de contato, do dono. Em aparelho: VoiceOver com voz.
