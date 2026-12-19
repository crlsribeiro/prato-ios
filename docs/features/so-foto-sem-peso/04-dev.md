# Só foto, sem peso — Desenvolvimento

> Slug: `so-foto-sem-peso` · Pilar 4 (Desenvolvimento & Qualidade Contínua) · Base: [03-arquitetura.md](03-arquitetura.md) (PR #45), [02-design.md](02-design.md) + [prototype/](prototype/) (PR #44), [01-prd.md](01-prd.md) (PR #43)

Uma entrada por tarefa. Cada tarefa = uma branch = um PR (squash em `develop`). A flag `skipWeight` (`FF_SKIP_WEIGHT`) continua **ligada só em Dev** e desligada em QA e Prod.

## PRs

| Tarefa | Branch | PR | CI | Status |
|---|---|---|---|---|
| 3a-01 | `feat/plate-skip-weight` | [#46](https://github.com/crlsribeiro/prato-ios/pull/46) | verde na 1ª | mergeado |
| 3a-02 | `feat/design-system-portion-selector` | [#47](https://github.com/crlsribeiro/prato-ios/pull/47) | verde na 1ª | mergeado |
| 3a-03 | `feat/plate-skip-weight-action` | [#49](https://github.com/crlsribeiro/prato-ios/pull/49) | verde na 1ª | mergeado |
| 3a-04 | `feat/plate-photo-only-result` | [#53](https://github.com/crlsribeiro/prato-ios/pull/53) | verde na 1ª | mergeado |
| 3a-05 | `feat/health-confidence-metadata` | [#48](https://github.com/crlsribeiro/prato-ios/pull/48) | verde na 1ª | mergeado |
| 3a-06 | `feat/today-approximate-total` | [#50](https://github.com/crlsribeiro/prato-ios/pull/50) | verde na 1ª | mergeado |
| 3a-07 | `feat/settings-photo-diagnostics` | [#51](https://github.com/crlsribeiro/prato-ios/pull/51) | verde na 2ª (1 correção) | mergeado |
| 3a-08 | `test/photo-only-meal-acceptance` | [#55](https://github.com/crlsribeiro/prato-ios/pull/55) | verde na 1ª | mergeado |
| 3b-01 | `feat/plate-add-weight` | [#54](https://github.com/crlsribeiro/prato-ios/pull/54) | verde na 1ª | mergeado |
| 3b-02 | `feat/plate-add-weight-link` | [#56](https://github.com/crlsribeiro/prato-ios/pull/56) | verde (1 re-execução por falta de runner macOS) | mergeado |
| 3c-01 | `feat/weight-habit-rule` | [#52](https://github.com/crlsribeiro/prato-ios/pull/52) | verde na 1ª | mergeado |
| 3c-02 | `feat/plate-weight-habit-order` | (este) | — | — |

Ordem de merge: #46, #47, #50, #48, #49, #52, #53, #55, #51, #54, #56 e este. As tarefas independentes rodaram o CI em paralelo (PRs abertos ao mesmo tempo, cada um a partir de `develop` atualizado); por isso as entradas da 3a-03 em diante entraram neste arquivo de uma vez, no PR da 3c-02 (o último), para os PRs paralelos não brigarem por este arquivo.

## Decisões tomadas durante o desenvolvimento

- **Números do prato de referência** (ver nota abaixo): testes do ViewModel usam o que o catálogo produz (388,6 kcal → 270–510); testes de domínio e do Saúde usam o registro 641,3/38/72/21 do PRD.
- **Foco do VoiceOver**: não move para o anel quando a faixa aparece (cortaria o anúncio único); move para o anel quando "Adicionar peso" fecha o anel (não há anúncio nesse caso).
- **Nota do hábito** marcada como vista quando aparece (uma vez por inversão, mesmo se o prato for cancelado).
- **`PlateEnvironment` montado uma vez** no `AppComposition` (o `init` passou de 40 linhas no lint com os contadores e o hábito).
- **CI, lição nova**: suíte de testes que chama método estático de uma `View` (isolada na `MainActor`) precisa de `@MainActor` no tipo; o Swift local só avisa, o Swift 6.1 do CI recusa (PR #51, 1ª tentativa).
- **CI sem runner**: o job iOS do PR #56 ficou na fila e o GitHub cancelou ("not acquired by Runner… capacity constraints"). Não é falha de código: re-execução do job, sem commit novo.
- **Rebase de PRs paralelos**: uma junção automática sem conflito duplicou `let flags` no `AppComposition` (3a-01 e 3a-07 adicionaram a mesma linha); pego no teste local antes do push. Sempre rodar build depois de rebase, mesmo sem conflito.

## Débitos e pendências da feature

- Sem UI test no CI: transições (pílula do seletor, 3b) e a ordem do VoiceOver só em `#Preview` e no aparelho (C3, C5).
- Refeições `synced` antes da 3a ficam sem `PratoConfidence` (aceito).
- Hábito pela hora da foto, não pela ordem de confirmação (S7, aceito).
- Contadores (`addWeightUsed`) em `UserDefaults` zeram ao reinstalar (aceito).
- `skipWeight` continua **YES só em Dev** (`Config/Dev.xcconfig`), **NO em QA e Prod**. Ligar em QA é decisão do Pilar 5 (3a + 3b já estão em `develop`; falta a medição nos 50 pratos).

## Checklist em aparelho

O CI não assina o app (`CODE_SIGNING_ALLOWED=NO`) e não toca áudio real: nada abaixo é coberto por teste automático. Build Dev (flag ligada). Nenhum item foi validado ainda.

- [ ] **C1.** Fala "Entre … e … calorias…" com fone e fora do silencioso; muda no silencioso sem fone (igual à 1a).
- [ ] **C2.** Refeição só foto aparece no app Saúde com o kcal central e os macros centrais no horário da foto; nada de faixa visível; apagar no Prato apaga no Saúde.
- [ ] **C3.** VoiceOver: anúncio único; seletor de porção ajustável com deslizar para cima/baixo; ordem de leitura do design.
- [ ] **C4.** Atualizar por cima da build anterior com refeições existentes: lista igual (prova de que não há migração).
- [ ] **C5.** Seletor de porção e transição da 3b a 120 fps (Instruments, iPhone ProMotion).

## Nota sobre os números do prato de referência

O PRD e a arquitetura usam "641,3 kcal → 449–833 (450–830), 38/72/21 g" como exemplo. Com o catálogo real (TACO) arroz 120 g + feijão carioca 100 g + frango grelhado 100 g em porção Normal dão **388,6 kcal → 272,0…505,2 (270–510), centro 390, 40/47/3 g**. Os testes do ViewModel usam os números que o código produz; os testes de domínio e do Saúde (3a-05, 3a-08) usam o registro 641,3/38/72/21 montado à mão, como no PRD.

---

## 2026-12-14 — Fatia 3a / Tarefa 3a-01 (ViewModel: pular o peso)

- **O que foi feito:**
  - `PlateViewModel.skippedWeight` (S2): fase C = alimentos **e** (peso **ou** pulo). `recalculate()` chama `calculator.estimate(items:weighedGrams:)` com o peso opcional (sem peso = `photo`, faixa ±30%) e esquece o pulo quando o prato fica vazio (design, decisão 6).
  - `PlateViewModel+Weight.swift` (extensão nova): `canSkipWeight` (flag + fase B), `skipWeight()`, `showsPortionSection` (só resultado `photo`), `submitWeight` e `retry` saíram do arquivo principal.
  - `PlateEnvironment.skipWeightEnabled` (default `false`) e leitura da flag **uma vez** no `AppComposition` (S8).
- **Arquivos alterados:** `App/Sources/Features/Plate/PlateViewModel.swift`, `PlateViewModel+Weight.swift` (novo), `PlateEnvironment.swift`, `App/Sources/AppComposition.swift`; `AppTests/Support/PlateFakes.swift`, `AppTests/Plate/PlateSkipWeightTests.swift` (novo).
- **Testes adicionados (critério coberto):** `PlateSkipWeightTests` (9, tag `acceptance` nos cenários):
  - "Pular o peso" (fase C, `photo`, 270/510/390, 40/47/3 g, fala com fone, `successCount` 1, seção de porção visível) e a variante com VoiceOver (anúncio único).
  - "Flag desligada" (`canSkipWeight == false`, `skipWeight()` não faz nada).
  - "Sem alimentos" (nada calculado nem falado).
  - "Mudar a porção recalcula a faixa" (arroz Bastante → 330–610, sem nova fala, ponto verde).
  - "Remover todos os alimentos" (fase A, pulo esquecido, escolher de novo = fase B).
  - "Erro de cálculo" (`.failed`, chip marcado, sem fala; tirar o chip fala a faixa como resultado novo).
  - Peso real sem seção de porção; confirmar a faixa salva `photo` sem peso com a porção escolhida.
  - Regressão: os testes da 1a (`PlateViewModelTests`, `PlateViewModelBehaviorTests`) continuam verdes sem mudança.
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador, `CODE_SIGNING_ALLOWED=NO`): `TEST SUCCEEDED`, 272 testes em 46 suítes. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:**
  - `weighedGrams` e `skippedWeight` têm setter `internal` (antes `private(set)`) e `recalculate()` deixou de ser `private`: a extensão em outro arquivo precisa deles. `environment` virou `let` interno (só leitura).
  - Testes num arquivo novo (`PlateSkipWeightTests`) em vez de dentro de `PlateViewModelTests`, para cada arquivo de teste ficar abaixo do limite do lint.
- **Débitos criados:** nenhum.
- **Pendências:** próxima: 3a-02 (`PortionSelector` no DesignSystem).

## 2026-12-14 — Fatia 3a / Tarefa 3a-02 (DesignSystem: `PortionSelector`)

- **O que foi feito:**
  - `PortionOption` (`small`/`normal`/`large`), espelho de `Core.Portion` sem depender do Core (S5): `more`/`less` param nas pontas (ajuste do VoiceOver) e `titleKey` (`plate.portion.*`, catálogo do app).
  - `PortionSelectorAppearance` (puro, Linux): selecionado = pílula `accent` + texto `onAccent` semibold; não selecionado = `textPrimary` regular; segmento 36 pt + 2 × 4 pt de trilho = 44 pt.
  - `PortionSelector` (SwiftUI, atrás de `#if canImport(SwiftUI)`): trilho `pratoGlass`, pílula que desliza com `matchedGeometryEffect` (`.snappy(0.25)`), `@ScaledMetric`, `ViewThatFits` (empilha quando as três palavras não cabem), um único elemento ajustável no VoiceOver (rótulo vem do app, valor = porção, dica `plate.portion.a11y.hint`), `.sensoryFeedback(.selection)`; com Reduce Motion a pílula troca com fade de 0,15 s. `#Preview` normal, AX3 e escala de cinza.
  - `DesignSystemStrings.allKeys` + `plate.portion.small/.normal/.large` e `plate.portion.a11y.hint` (nova no catálogo, en + pt-BR).
- **Arquivos alterados:** `Packages/DesignSystem/Sources/DesignSystem/Components/PortionOption.swift` (novo), `PortionSelector.swift` (novo), `DesignSystemStrings.swift`; `Packages/DesignSystem/Tests/DesignSystemTests/Components/PortionSelectorTests.swift` (novo); `App/Resources/Localizable.xcstrings`.
- **Testes adicionados (critério coberto):** `PortionSelectorTests` (6 testes, 12 casos, Linux + macOS): `more`/`less` com parada nas pontas ("Mudar a porção", gesto do VoiceOver), ordem Pouco → Normal → Bastante, chaves de título no `allKeys`, selecionado difere por preenchimento **e** peso da fonte (nunca só cor), alvo ≥ 44 pt. `DesignSystemStringsTests` (app) passa a cobrir as 4 chaves novas em en + pt-BR.
- **Resultado do build/testes:** `swift test` no `DesignSystem` (macOS): 56 testes em 11 suítes, verdes. `xcodebuild test -scheme Prato-Dev`: `TEST SUCCEEDED`. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:** a aparência ficou no mesmo arquivo de `PortionOption` (as duas são puras e pequenas) em vez de um terceiro arquivo.
- **Débitos criados:** nenhum. A pílula deslizando só foi vista em `#Preview`; 120 fps fica para C5.
- **Pendências:** próxima: 3a-05 (metadados no Saúde, já pronta em branch) e depois 3a-03.

## 2026-12-14 — Fatia 3a / Tarefa 3a-05 (Saúde: confiança e faixa nos metadados)

- **O que foi feito:**
  - `HealthMealEntry` ganhou `confidence` e `kcalRange` (só em `photo`, sem arredondar); `init(meal:foodNames:)` preenche a partir do snapshot; o `init` memberwise tem defaults (`.weighed`, `nil`), então os testes da fatia 2 não mudaram.
  - `HealthKitSampleFactory.MetadataKey`: `PratoConfidence` (`NSString` `"photo"`/`"weighed"`) em **toda** refeição e `PratoKcalLow`/`PratoKcalHigh` (`NSNumber`) só em `photo`, na correlação e nas 4 amostras (S6). As 4 amostras continuam com os valores **centrais** (RN9).
- **Arquivos alterados:** `Packages/Core/Sources/Core/Health/HealthDomain.swift`, `App/Sources/Services/Health/HealthKitSampleFactory.swift`; `Packages/Core/Tests/CoreTests/Health/HealthMealEntryTests.swift`, `AppTests/Health/HealthKitSampleFactoryTests.swift`.
- **Testes adicionados (critério coberto):**
  - `HealthMealEntryTests` (Core, Linux + macOS, +3): refeição só foto 641,3/38/72/21 → valores centrais exatos, `confidence == .photo`, `kcalRange == 448,91...833,69` (tag `acceptance`, "Confirmar refeição só foto com Saúde autorizado" no nível da regra); pesada → `kcalRange == nil`; defaults do `init` memberwise.
  - `HealthKitSampleFactoryTests` (+3): 5 objetos com `PratoConfidence == "photo"` e faixa como `NSNumber`; pesada com `"weighed"` e sem as chaves da faixa; só as chaves oficiais começam com `HK`.
- **Resultado do build/testes:** Core `swift test`: 106 testes verdes. `xcodebuild test -scheme Prato-Dev`: `TEST SUCCEEDED`. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:** nenhum.
- **Débitos criados:** nenhum (refeições `synced` antes da 3a ficam sem `PratoConfidence`, débito já aceito na arquitetura). Gravação real com as chaves novas: caso novo na suíte local `HealthKitIntegrationTests` (3a-08) e C2 no aparelho.
- **Pendências:** próxima: 3a-03.

## 2026-12-14 — Fatia 3a / Tarefa 3a-03 (Tela, fase B)

- **O que foi feito:**
  - `PlateActionBar` (extraído do `PlateScreen`): "Ouvir de novo" + ação principal e, na fase B com a flag, o botão de texto **"Pular peso"** (`PlateSecondaryAction`: `.subheadline.semibold`, `accent`, largura total, 44 pt, sem ícone) sob a cápsula. Dicas de VoiceOver nos dois botões (`plate.a11y.enterWeight.hint`, `plate.a11y.skipWeight.hint`).
  - Linha "Peso · Informar" pela regra `PlateViewModel.showsWeightRow`: fase A não; fase B só com a flag desligada; fase C só com peso real (some no resultado só foto, volta com peso).
  - Rolagem reserva 190 pt na base quando "Pular peso" aparece (era 120).
  - `#Preview`: fase B com a flag e AX3 (o "B: needs weight" existente é a flag desligada).
  - Limpeza: tirei o `internal(set)` redundante (aviso do compilador) da 3a-01.
- **Arquivos alterados:** `App/Sources/Features/Plate/PlateActionBar.swift` (novo), `PlateScreen.swift`, `PlateViewModel+Weight.swift`, `PlateViewModel.swift`, `PlatePreviews.swift`; `App/Resources/Localizable.xcstrings`; `AppTests/Plate/PlateStringsTests.swift`, `PlateSkipWeightTests.swift`.
- **Testes adicionados (critério coberto):** `PlateStringsTests` (+3 chaves pt-BR); `PlateSkipWeightTests` +2: "Flag desligada" (linha "Peso" na fase B, como na 1a) e flag ligada (some na fase B e no resultado só foto, volta com peso real).
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev`: `TEST SUCCEEDED`, 274 testes em 46 suítes. `swiftlint lint --strict`: sem violações. `PlateScreen` 253 linhas (antes 280).
- **Desvios do plano de arquitetura:** a regra da linha "Peso" virou propriedade do ViewModel (`showsWeightRow`) em vez de função estática da tela: testável igual e já cobre o resultado só foto da 3a-04.
- **Débitos criados:** nenhum.
- **Pendências:** próxima: 3a-04.

## 2026-12-14 — Fatia 3a / Tarefa 3a-04 (Tela, resultado só foto)

- **O que foi feito:**
  - Sob o anel, no resultado só foto: "~390 no centro da faixa" (`plate.rangeCenter`, `.numericText`, fade com Reduce Motion), selo vazado com `.id` por confiança (entra com escala 0,9 → 1,0). Sem linha "Peso" (regra da 3a-03).
  - `PortionSection` ("Quanto de cada"): título, `PortionTip` (TipKit, `hand.tap`, `MaxDisplayCount(1)`, invalidada ao fechar ou ao tocar num seletor) e uma linha por alimento **na ordem dos chips** (`PlateViewModel.portionFoods`): nome + `PortionSelector` (até 260 pt; em AX vira coluna). Rótulo de VoiceOver "Porção de arroz". Mudar chama `setPortion` (recalcula sem falar, ponto verde).
  - `Portion` ↔ `PortionOption` (extensão de 2 `switch`).
  - `#Preview`: faixa, AX3, erro de cálculo depois de "Pular peso".
- **Arquivos alterados:** `App/Sources/Features/Plate/PortionSection.swift` (novo), `PlateScreen.swift`, `PlatePreviews.swift`; `App/Resources/Localizable.xcstrings`; `AppTests/Plate/PortionSectionTests.swift` (novo).
- **Testes adicionados (critério coberto):** `PortionSectionTests` (4 testes, 9 casos): mapeamento ida e volta (3 casos); linhas na ordem dos chips; "~640 no centro da faixa" em pt-BR; textos `plate.portions.title`, `plate.portion.a11y.label`, `plate.portion.tip`.
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev`: `TEST SUCCEEDED`. `swiftlint lint --strict`: sem violações. `PlateScreen` < 300 linhas.
- **Desvios do plano de arquitetura e do design:**
  - **Foco do VoiceOver no anel não foi movido** quando a faixa aparece: mover o foco logo depois do anúncio único corta o anúncio (o VoiceOver lê o elemento focado por cima). O anúncio já leva o texto inteiro da fala; o anel continua o primeiro elemento da tela. Conferir em C3.
  - Sem `#Preview` com Reduce Motion: o ambiente `accessibilityReduceMotion` é só leitura; o comportamento está no código (fade 0,2 s, como o resto da tela).
- **Débitos criados:** nenhum.
- **Pendências:** próxima: 3a-06.

## 2026-12-14 — Fatia 3a / Tarefa 3a-06 (Hoje e Câmera)

- **O que foi feito:**
  - `TodayViewModel.todayTotal() -> DayTotal?` (`kcal` + `isApproximate`) no lugar de `todayKcal()` (S10): mesmo número do resumo (centrais arredondados) e "~" quando há refeição só foto hoje.
  - `AppRouter.todayTotal`, `CameraScreen(todayTotal:)`, `TodayPill(total:)`: "Hoje · ~1.280 kcal" (`camera.todayPill.approx`) e rótulo de VoiceOver próprio ("Hoje, cerca de 1280 calorias, inclui estimativas…").
  - `today.meal.a11y.photo` com a ordem do design: "20:15, estimativa pela foto, entre 450 e 830 calorias." (en também).
- **Arquivos alterados:** `App/Sources/Features/Today/TodayViewModel.swift`, `DaySummary.swift`, `App/Sources/Features/Camera/TodayPill.swift`, `CameraScreen.swift`, `App/Sources/AppRouter.swift`, `App/Sources/RootView.swift`; `App/Resources/Localizable.xcstrings`; `AppTests/Today/DaySummaryTests.swift`, `TodayViewModelTests.swift`, `TodayStringsTests.swift`, `AppTests/App/AppRouterTests.swift`, `CameraPillTests.swift`.
- **Testes adicionados (critério coberto):** `DaySummaryTests` "Total do dia com estimativa" (640 com peso + 641,3 pela foto → 1.280, faixa 450–830, `includesEstimates`; tag `acceptance`); `TodayViewModelTests` (+2): total aproximado só com refeição foto **de hoje**; `AppRouterTests` com as duas variantes da pílula; `CameraPillTests` (+2) textos pt-BR; `TodayStringsTests` (+1) ordem do rótulo da linha.
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev`: `TEST SUCCEEDED`. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:** `DayTotal` mora em `DaySummary.swift` (é derivado dele).
- **Débitos criados:** nenhum.
- **Pendências:** próxima: 3a-07.

## 2026-12-14 — Fatia 3a / Tarefa 3a-07 (Ajustes e Diagnóstico)

- **O que foi feito:**
  - `SettingsInfo` (versão da tabela, flag `skipWeight`, contagem de refeições), montado uma vez no `AppComposition` e passado `RootView → TodayScreen → SettingsSheet` (S8).
  - "Sobre os valores" ganha `settings.about.photo` com a flag ligada.
  - `DiagnosticsSection`: visível em Dev/QA com `healthKitSync` **ou** `skipWeight`; linhas "Refeições com peso" e "Refeições pela foto" (com `skipWeight`) antes das do Saúde (com `healthKitSync`).
  - `SwiftDataMealRepository.mealCounts()` (fora da porta): `fetchCount` por `confidenceRaw`; refeição desfeita ou apagada não existe, então não conta.
- **Arquivos alterados:** `App/Sources/Features/Settings/SettingsSheet.swift`, `DiagnosticsSection.swift`, `App/Sources/Services/Persistence/SwiftDataMealRepository.swift`, `App/Sources/AppComposition.swift`, `App/Sources/RootView.swift`, `App/Sources/Features/Today/TodayScreen.swift`, `TodayPreviews.swift`; `App/Resources/Localizable.xcstrings`; `AppTests/Settings/SettingsDiagnosticsTests.swift` (novo), `AppTests/Persistence/SwiftDataMealRepositoryTests.swift`.
- **Testes adicionados (critério coberto):** `SettingsDiagnosticsTests`: tabela ambiente × 2 flags (7 casos); textos pt-BR; defaults sem contadores. `SwiftDataMealRepositoryTests` (+2): contagem por confiança com store em memória, refeição apagada não conta; vazio = 0/0.
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev`: `TEST SUCCEEDED`. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:** `TodayScreen` recebe `settings: SettingsInfo` no lugar de `catalogVersion` (o Ajustes precisa da flag e da contagem sem ler `FeatureFlags` na View).
- **Débitos criados:** nenhum.
- **Pendências:** próxima: 3a-08.

## 2026-12-14 — Fatia 3a / Tarefa 3a-08 (Aceite ponta a ponta)

- **O que foi feito:** testes de aceite que atravessam `PlateViewModel` → `TodayViewModel` → `HealthSyncCoordinator` → `FakeHealthStore`, com o mesmo repositório em memória e relógio de teste; caso novo na suíte local de HealthKit real com os metadados da 3a-05.
- **Arquivos alterados:** `AppTests/Plate/PhotoOnlyMealAcceptanceTests.swift` (novo), `AppTests/Health/HealthKitIntegrationTests.swift`.
- **Testes adicionados (critério coberto):**
  - "Confirmar refeição só foto com Saúde autorizado" (tag `acceptance`): Pular peso → Confirmar → janela do Desfazer termina → a lista de hoje tem a refeição `photo` com faixa 270–510 e o "~" do resumo; o Saúde recebe **uma** gravação com os 4 valores centrais (388,6 kcal no catálogo de teste), a data da foto, "Arroz, feijão carioca, frango grelhado" sem sufixo, `confidence == .photo` e a faixa do snapshot; estado `synced`.
  - "Desfazer refeição só foto" (tag `acceptance`): Desfazer dentro da janela → repositório vazio, lista vazia, nenhuma chamada a `save`.
  - Local (`PRATO_HEALTHKIT_IT=1`, fora do CI): gravar uma refeição só foto com `PratoConfidence`/`PratoKcalLow`/`PratoKcalHigh` no HealthKit real não falha.
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev`: `TEST SUCCEEDED` (a suíte local fica desligada sem a variável). `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:** nenhum. Os números do aceite são os do catálogo de teste (ver "Nota sobre os números"), não 641,3.
- **Débitos criados:** nenhum. C1–C4 continuam no checklist em aparelho (não validados).
- **Pendências:** fatia 3a completa em código. Próxima: 3b-01.

## 2026-12-14 — Fatia 3b / Tarefa 3b-01 (ViewModel: subir para peso real)

- **O que foi feito:**
  - `canAddWeight` (resultado só foto sem erro). `submitWeight` válido a partir da faixa recalcula como `weighed` pelo caminho de recálculo que já existia (para a voz, ponto verde, **sem falar**, RN7) e chama `ringClosed()`: `successCount += 1` (haptic `.success` de "anel fecha") só nessa transição, mais o contador.
  - `PlateCounters` (`plate.counters.addWeightUsed` em `UserDefaults`) e `PlateEnvironment.addWeightUsed`, ligado no `AppComposition`.
  - Peso inválido não muda nada (RN6 do produto): faixa, selo e contador iguais. Cancelar o sheet não chama o ViewModel.
- **Arquivos alterados:** `App/Sources/Features/Plate/PlateViewModel+Weight.swift`, `PlateViewModel.swift`, `PlateEnvironment.swift`, `PlateCounters.swift` (novo), `App/Sources/AppComposition.swift`; `AppTests/Support/PlateFakes.swift`, `AppTests/Plate/PlateAddWeightTests.swift` (novo), `PlateCountersTests.swift` (novo).
- **Testes adicionados (critério coberto):** `PlateAddWeightTests` (5, tag `acceptance` nos cenários): "Adicionar peso depois da faixa" (482 → `weighed`, 590 kcal, nenhuma fala nova, ponto verde, haptic 1x, contador 1); "Peso inválido ao adicionar depois" (5000 → estado idêntico, contador 0); cancelar não muda nada; só existe no resultado só foto sem erro; mudar o peso depois não repete haptic nem contador. `PlateCountersTests`: contador começa em 0 e soma.
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev`: `TEST SUCCEEDED`. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:** o contador ficou numa classe pequena (`PlateCounters`) em vez de uma closure solta no `AppComposition`, para o Diagnóstico (3b-02) ler o mesmo valor.
- **Débitos criados:** nenhum (contador zera ao reinstalar, débito aceito).
- **Pendências:** próxima: 3b-02 (tela e Diagnóstico).

## 2026-12-14 — Fatia 3b / Tarefa 3b-02 (Tela: link e momento uau)

- **O que foi feito:**
  - `PlateBadgeRow`: selo + link **"Adicionar peso"** (`scalemass`, `accent`, `.subheadline.semibold`, 44 pt) ao lado do selo no resultado só foto; em AX o link desce para a linha de baixo (`ViewThatFits`). Abre o mesmo sheet Peso.
  - Transição (≈ o que o design pede, com as peças que já existiam): o `ConfidenceRing` anima tracejado → contínuo e faixa → número; o selo troca com escala 0,9 → 1,0 (`.id` por confiança); "~… no centro da faixa" dá lugar a "cerca de · ±15%"; "Quanto de cada" sai com fade; a linha "Peso · 482 g" volta (regra da 3a-03); haptic `.success` pelo `successCount` da 3b-01; sem voz. Reduce Motion = fade (como o resto da tela).
  - VoiceOver: quando a confiança passa de `photo` para `weighed`, o foco vai para o anel (`@AccessibilityFocusState`), sem anúncio (RN7).
  - Diagnóstico: linha "Adicionar peso usado" (`PlateCounters`, via `SettingsInfo.addWeightUsed`).
  - `AppComposition`: o `PlateEnvironment` passou a ser montado uma vez antes do roteador (o `init` passava de 40 linhas no lint).
  - `#Preview` "C: after Add weight (3b)".
- **Arquivos alterados:** `App/Sources/Features/Plate/PlateComponents.swift`, `PlateScreen.swift`, `PlatePreviews.swift`, `App/Sources/Features/Settings/SettingsSheet.swift`, `DiagnosticsSection.swift`, `App/Sources/AppComposition.swift`; `App/Resources/Localizable.xcstrings`; `AppTests/Plate/PlateStringsTests.swift`, `AppTests/Settings/SettingsDiagnosticsTests.swift`.
- **Testes adicionados (critério coberto):** textos pt-BR de `plate.weight.add`, `plate.a11y.addWeight.hint`, `settings.diagnostics.addWeightUsed`; `SettingsInfo` sem flag não conta "Adicionar peso". O comportamento ("Adicionar peso depois da faixa", "Peso inválido…") está nos testes da 3b-01.
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev`: `TEST SUCCEEDED`. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura e do design:**
  - A fonte do número (40 → 56 pt) e a animação do anel são as do `ConfidenceRing` existente (nada novo no DesignSystem).
  - O sheet abre com o campo vazio a partir da faixa (não há peso anterior), igual ao "Informar peso".
- **Débitos criados:** nenhum. A transição só foi vista em `#Preview`; 120 fps e a sequência completa ficam para C5.
- **Pendências:** fatia 3b completa em código. Próxima: 3c-01.

## 2026-12-14 — Fatia 3c / Tarefa 3c-01 (Regra e consulta)

- **O que foi feito:**
  - Core: `WeightHabit.streak = 3` e `prefersEstimate(latest:)` (verdadeiro só com ≥ 3 confianças e as 3 mais recentes `photo`).
  - Porta `MealRepository.latestMeals(limit:)` (mais recentes por `takenAt` primeiro); `SwiftDataMealRepository` com `sortBy takenAt desc` + `fetchLimit`; fakes de teste e repositórios dos `#Preview` atualizados.
- **Arquivos alterados:** `Packages/Core/Sources/Core/Rules/WeightHabit.swift` (novo), `Packages/Core/Sources/Core/Ports/MealRepository.swift`, `App/Sources/Services/Persistence/SwiftDataMealRepository.swift`, `App/Sources/Features/Plate/PlatePreviews.swift`, `App/Sources/Features/Today/TodayPreviews.swift`; `Packages/Core/Tests/CoreTests/Rules/WeightHabitTests.swift` (novo), `AppTests/Support/PlateFakes.swift`, `AppTests/Persistence/SwiftDataMealRepositoryTests.swift`.
- **Testes adicionados (critério coberto):** `WeightHabitTests` (Core, Linux + macOS, tabela de 7 casos, tag `acceptance`, regra do cenário "Hábito de pular o peso"): `[]`, `[photo, photo]`, `[photo×3]`, `[photo, photo, weighed]`, `[weighed, photo×3]`, `[photo×4]`, `[photo×3, weighed]`. `SwiftDataMealRepositoryTests` (+2): ordem por `takenAt` desc, `limit` respeitado, refeição apagada some; vazio.
- **Resultado do build/testes:** Core `swift test`: verde. `xcodebuild test -scheme Prato-Dev`: `TEST SUCCEEDED`. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:** nenhum.
- **Débitos criados:** nenhum novo (ordem pela hora da foto, já aceito em S7).
- **Pendências:** próxima: 3c-02.

## 2026-12-14 — Fatia 3c / Tarefa 3c-02 (Ordem invertida e a linha do hábito)

- **O que foi feito:**
  - `PlateViewModel.weightPrompt` (`.weightFirst`/`.estimateFirst`), calculado **uma vez no `init`** só com a flag: lê as 3 refeições mais recentes (`latestMeals`) e aplica `WeightHabit`. Falha ao ler = ordem padrão.
  - `WeightHabitNoteStore` (`plate.habit.noteShown`): a nota "Deixei a estimativa na frente…" aparece no primeiro prato de cada inversão e é marcada como mostrada nesse momento; quando a regra volta a `false` (refeição com peso), o flag zera sem aviso. `showsHabitNote` some ao tocar em qualquer botão da fase B (`habitNoteSeen()`).
  - Tela: com o hábito, cápsula **"Ver estimativa"** (`camera.viewfinder`) e texto **"Informar peso"** (nunca some); dica sob o anel "Sem balança, eu estimo pela porção de cada alimento."; `HabitNote` (`sparkles` + `footnote`) acima dos botões, lida antes deles pelo VoiceOver. A ordem visual e a de leitura acompanham.
  - `#Preview`: hábito e primeira inversão.
- **Arquivos alterados:** `App/Sources/Features/Plate/PlateViewModel.swift`, `PlateViewModel+Habit.swift` (novo), `PlateViewModel+Weight.swift`, `WeightHabitNoteStore.swift` (novo), `PlateEnvironment.swift`, `PlateActionBar.swift`, `PlateScreen.swift`, `PlatePreviews.swift`, `App/Sources/AppComposition.swift`; `App/Resources/Localizable.xcstrings`; `AppTests/Support/PlateFakes.swift`, `AppTests/Plate/PlateWeightHabitTests.swift` (novo), `PlateStringsTests.swift`.
- **Testes adicionados (critério coberto):** `PlateWeightHabitTests` (9): **"Hábito de pular o peso"** (3 só foto → `.estimateFirst` com nota; confirmar uma com peso → `.weightFirst`, sem aviso; tag `acceptance`); nota uma vez por inversão e não volta no prato seguinte; "Ver estimativa" esconde a nota e mostra a faixa; nova inversão mostra a nota de novo; 2 só foto = padrão; flag desligada = sempre padrão; falha ao ler = padrão; só vale na fase B; `WeightHabitNoteStore` lembra e esquece. `PlateStringsTests` (+3 chaves).
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev` (iPhone 17): `TEST SUCCEEDED`, 311 testes em 52 suítes do app. Pacotes: Core 108 testes em 17 suítes, DesignSystem 56 em 11 (`swift test`). `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:** a nota é marcada como mostrada quando aparece (no `init` do prato), não quando a pessoa toca num botão: se ela cancelar o prato, a nota não volta (o design pede "uma vez por inversão"). `estimateGoesFirst` (não previsto) junta flag + fase B + hábito num lugar testável.
- **Débitos criados:** nenhum novo (ordem pela hora da foto, S7, já aceito).
- **Pendências:** fatias 3a, 3b e 3c completas em código. Falta o checklist em aparelho (C1–C5) e a medição dos 50 pratos antes de ligar a flag em QA (Pilar 5).

## 2026-12-19 — Correção: linhas de "Quanto de cada" desiguais

- **Problema (visto no simulador, iPhone 17, pt-BR):** "Bastante" aparecia cortado ("Basta…") e nomes longos ("Frango grelhado") empilhavam as opções só na linha deles.
- **Causa:** nome e seletor dividiam a mesma linha, com o seletor limitado a 260 pt em três partes iguais.
- **Correção:** `PortionRow` com o nome em cima e o seletor embaixo na largura toda; os títulos do `PortionSelector` não são mais cortados (sem espaço, as opções empilham).
- **Teste:** `PortionRowRegressionTests` (tag `regression`), que falhava antes: nome longo e nome curto dão a mesma altura de linha. O corte do texto foi conferido no simulador.
- **Branch:** `fix/portion-selector-truncation`.
