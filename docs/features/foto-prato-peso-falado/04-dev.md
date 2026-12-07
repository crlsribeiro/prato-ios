# Foto do prato com peso falado — Desenvolvimento

> Slug: `foto-prato-peso-falado` · Pilar 4 (Desenvolvimento & Qualidade Contínua) · Base: [03-arquitetura.md](03-arquitetura.md)

Uma entrada por tarefa. Cada tarefa = uma branch = um PR (squash em `develop`).

## 2026-12-05 — Fatia 1a / Tarefa 1a-01 (domínio + parser de peso)

- **Branch / PR:** `feat/weight-input-parser` · PR #9
- **O que foi feito:** tipos de domínio do Core (`FoodID`, `FoodGroup`, `NutrientsPer100g`, `Food`, `Portion`, `PlateItem`) e a regra `WeightInput.parse` (RN6), sem `NumberFormatter` (resultado igual em macOS e Linux).
  - Sem unidade: valor < 10 é quilo, senão grama. Com "g" ou "kg" no fim, a unidade manda.
  - Vírgula e ponto valem como separador decimal; ponto + 3 dígitos depois de um número não zero é separador de milhar ("1.240" = 1240 g, "10.500" = 10.500 g). Com os dois ("1.240,5"), o último é o decimal.
  - Arredonda para o grama mais próximo. Zero, negativo, letras e separadores repetidos ("1.240.000") são `unreadable`. Valores enormes são limitados a 1.000.000 g antes de virar `Int` (sem crash).
- **Arquivos alterados:**
  - `Packages/Core/Sources/Core/Domain/Food.swift`, `Portion.swift`, `PlateItem.swift`
  - `Packages/Core/Sources/Core/Rules/WeightInput.swift`
  - `Packages/Core/Tests/CoreTests/Rules/WeightInputTests.swift`, `Packages/Core/Tests/CoreTests/Domain/PortionTests.swift`
- **Testes adicionados (critério coberto):**
  - `WeightInputTests` (43 casos): gramas ("482"); quilos ("0,482", "0.482", "1,240", "1.240"); unidade e espaços no fim ("482 g", "0,482kg", "1,2 KG"); milhar ("1.240,5", "10.500"); fora da faixa ("5000", "49", "2001", "5", "0,02", "12,5"); vazio; ilegível ("abc", "0", "-482", "1.2.3" etc.); número enorme sem crash. Cobre RN6 e os cenários "Peso em quilos" e "Peso fora da faixa" no nível da regra.
  - `PortionTests` (5 casos): fatores 0,5 / 1,0 / 1,5, porção padrão `normal`, valores brutos estáveis para persistência.
- **Resultado do build/testes:** `swift test --package-path Packages/Core`: 19 testes em 4 suítes, todos passando (macOS, Swift 6.4 local). `swiftlint lint --strict`: sem violações. Build do app não rodado localmente (só o Core mudou; o CI roda o job iOS).
- **Desvios do plano de arquitetura:**
  - `Food`, `Portion`, `PlateItem` e `FoodID` já nascem `Codable` (o catálogo da 1a-02 decodifica `Food` direto do JSON; a persistência guarda `Portion` pelo valor bruto).
  - Regra de milhar com ponto e unidade explícita ("g"/"kg") detalham o que a arquitetura deixava em aberto.
- **Débitos criados:** a versão local do SwiftFormat adiciona vírgula final em listas de argumentos e o SwiftLint (`trailing_comma`) recusa. Mantido o que o SwiftLint pede (é ele que roda no CI). Vale alinhar `.swiftformat` (`--commas inline`) num `chore` separado.
- **Pendências:** nenhuma desta tarefa. Próxima: 1a-02 (catálogo TACO).

## 2026-12-05 — Fatia 1a / Tarefa 1a-02 (catálogo TACO)

- **Branch / PR:** `feat/taco-food-catalog` · PR #10
- **O que foi feito:** porta `FoodCatalog` e `BundledFoodCatalog` (carrega `food-catalog.json` do `Bundle.module`, índice por `FoodID`, `quickPicks` ordenados). Curadoria de **30 alimentos** da TACO 4ª ed. (NEPA/UNICAMP, 2011), com número do item, descrição exata e a citação da fonte no campo `source` do JSON. Valores conferidos no PDF oficial da 4ª edição (Tabela 1, centesimal).
  - 12 quick picks na ordem do design: Arroz (3), Feijão carioca (561), Frango grelhado (410), Carne bovina contra-filé grelhado (346), Salada verde = alface crespa (78), Farofa (131), Macarrão (542), Batata cozida (91), Ovo cozido (488), Legumes no vapor (546), Peixe = merluza assada (301), Mandioca cozida (129).
  - Outros 18: arroz integral, feijão preto, carne moída, estrogonofe de carne e de frango, coxa de frango, frango à milanesa, picanha, lombo, linguiça, batata frita, mandioca frita, couve refogada, abóbora, tomate, pepino, beterraba, salada de maionese.
  - `typicalPortionGrams` (30 a 120 g) é **[PREMISSA]** de porção de restaurante por quilo; calibrar com o conjunto de 50 pratos.
- **Arquivos alterados:**
  - `Packages/Core/Package.swift` (`resources: [.process("Resources")]`)
  - `Packages/Core/Sources/Core/Resources/food-catalog.json` (~10 KB)
  - `Packages/Core/Sources/Core/Ports/FoodCatalog.swift`, `Packages/Core/Sources/Core/Catalog/BundledFoodCatalog.swift`
  - `Packages/Core/Tests/CoreTests/Catalog/FoodCatalogIntegrityTests.swift`
- **Testes adicionados (critério coberto):** `FoodCatalogIntegrityTests` (12 testes, RN5): carrega do bundle; versão e citação TACO/NEPA presentes; ids e `nameKey` únicos (prefixo `food.`); 12 quick picks com ranks 1–12 sem buraco; porção > 0 e macros ≥ 0; número TACO entre 1 e 597 e descrição preenchida; **Atwater** (`|kcal − (4P + 4C + 9G)| ≤ máx(15%, 5 kcal)`); busca por id e id desconhecido; valor de referência do arroz (item 3); todo grupo tem alimento; JSON inválido lança erro.
- **Resultado do build/testes:** `swift test --package-path Packages/Core`: 31 testes em 5 suítes, todos passando. `xcodegen generate` + `xcodebuild test -scheme Prato-Dev` (simulador iPhone): `TEST SUCCEEDED`, 6 testes do app passando (o recurso do pacote entra no app sem ajuste). `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:**
  - **Purê saiu da grade inicial** e entrou **Mandioca cozida**: a TACO 4ª ed. não tem purê de batata, e a regra é "item sem TACO não entra".
  - **Macarrão = "Macarrão, molho bolognesa" (542):** a TACO não tem macarrão cozido simples (só cru). É a preparação pronta mais próxima; o chip continua "Macarrão". Precisa de validação (ver "Para revisar").
  - **Atwater com piso de 5 kcal:** a regra de 15% sozinha reprova alface (11 kcal, diferença de 2,8 kcal) e pepino (10 kcal), porque o carboidrato da TACO inclui fibra. O piso só afeta alimentos de baixíssima caloria.
  - Feijoada ficou fora: a diferença de Atwater passa de 15% (fibra alta); entraria só com o campo de fibra, que não existe no modelo.
  - `load(from: Bundle? = nil)` em vez de `Bundle = .module`: `Bundle.module` é interno e não pode ser argumento padrão de função pública.
  - Os nomes dos alimentos (`food.*`) ainda não estão no String Catalog do app; entram com a grade de chips (1a-06/1a-11).
- **Débitos criados:** nenhum novo além dos nomes `food.*` pendentes.
- **Pendências:** nomes `food.*` em en + pt-BR no `Localizable.xcstrings` quando a UI usar o catálogo. Próxima: 1a-03.

## 2026-12-05 — Fatia 1a / Tarefa 1a-03 (divisão do peso, cálculo e resumo falado)

- **Branch / PR:** `feat/nutrition-calculator` · PR #11
- **O que foi feito:**
  - `PortionSplitter`: divide o peso total por `porçãoTípica × fator` (Pouco 0,5 · Normal 1,0 · Bastante 1,5). As partes somam o total; um alimento só recebe tudo; o mesmo alimento duas vezes vira uma entrada; alimento fora do catálogo fica de fora. `estimatedTotal` (fatia 3) já existe e é testado.
  - `NutritionCalculator` com `throws(CalculationError)`: `noItems` para prato vazio (nunca inventa número), `unknownFood(id)` para alimento sem valor. Com peso: confiança `weighed`, margem ±15% (RN4). Sem peso: confiança `photo`, total pelas porções típicas, faixa ±30% (RN3). Margens injetáveis (`EstimateMargins`).
  - `Confidence` e `PlateEstimate` (sem arredondar) e `SpokenSummary` (RN9: kcal e faixa na dezena, meio sobe; macros em grama inteiro).
- **Arquivos alterados:**
  - `Packages/Core/Sources/Core/Domain/PlateEstimate.swift`, `Packages/Core/Sources/Core/Domain/SpokenSummary.swift`
  - `Packages/Core/Sources/Core/Rules/PortionSplitter.swift`, `Packages/Core/Sources/Core/Rules/NutritionCalculator.swift`
  - `Packages/Core/Tests/CoreTests/Support/TestCatalog.swift` (catálogo em memória com valores TACO do arroz, feijão carioca e peito de frango grelhado, independente do JSON)
  - `Packages/Core/Tests/CoreTests/Rules/PortionSplitterTests.swift`, `NutritionCalculatorTests.swift`, `Packages/Core/Tests/CoreTests/Domain/SpokenSummaryTests.swift`
- **Testes adicionados (critério coberto):**
  - `PortionSplitterTests` (8 testes, 11 casos): soma = total (50, 482, 1.240, 2.000 g); item único recebe tudo; divisão 120/100/100 → 180,75 / 150,625 / 150,625 g; Bastante > Normal > Pouco; prato vazio; alimento desconhecido ignorado; duplicado somado; peso estimado sem balança.
  - `NutritionCalculatorTests` (8 testes): arroz + feijão + frango com 482 g → 585,33 kcal, 59,95 g proteína, 71,28 g carboidrato, 4,88 g gordura (cenário "Resultado com peso digitado", tag `acceptance`); margem ±15% com peso (RN4); faixa ±30% sem peso (RN3); gramas por alimento somam o peso; margens customizadas; `noItems`; `unknownFood`; mudar a porção muda a divisão e mantém o total.
  - `SpokenSummaryTests` (4 testes, 9 casos): 635→640, 634,9→630, 634→630, 645→650, 4→0, 5→10; macros 37,5→38, 71,49→71, 20,51→21; faixa 517,4–764,6 → 520–760; confiança preservada.
- **Resultado do build/testes:** `swift test --package-path Packages/Core`: 51 testes em 8 suítes, todos passando. `swiftlint lint --strict`: sem violações. Só o Core mudou (build do app fica com o CI).
- **Desvios do plano de arquitetura:** nenhum na assinatura. O `NutritionCalculator` guarda o catálogo como `any FoodCatalog` (a arquitetura recebe `some FoodCatalog` no `init`, que continua igual para quem chama).
- **Débitos criados:** nenhum.
- **Pendências:** o texto falado (`speech.weighed` / `speech.photo`) é montado no app a partir do `SpokenSummary` (1a-12). Próxima: 1a-04.

## 2026-12-05 — Fatia 1a / Tarefa 1a-04 (política de fala, erros, refeição e repositório)

- **Branch / PR:** `feat/speech-policy-meal-record` · PR #12
- **O que foi feito:**
  - `SpeechPolicy` (RN10, RN11) com `SpeechTrigger`, `SpeechContext`, `AudioPolicy` e `SpeechAction`, seguindo a tabela de verdade da arquitetura: VoiceOver sempre anuncia (nunca voz); recalcular nunca fala; resultado novo fala só com o ajuste ligado e fora de ligação (`.playEvenIfSilent` com fone, `.respectSilentSwitch` sem fone); "Ouvir de novo" toca mesmo no silencioso e ignora o ajuste, menos em ligação.
  - 5 novos `AppError` da fatia 1a (`cameraDenied`, `cameraUnavailable`, `weightOutOfRange`, `calculationFailed`, `storageFailed`) com chaves `error.*` em en + pt-BR no `Localizable.xcstrings` (textos do design).
  - `MealRecord` (snapshot dos números, D7) com `init` a partir de `PlateItem` + `PlateEstimate`: guarda confiança, peso pesado (só quando `weighed`), kcal e faixa, macros, gramas por item na ordem escolhida e `catalogVersion`.
  - Porta `MealRepository` (`@MainActor`, `save`, `delete(id:)`, `meals(in:)`).
- **Arquivos alterados:**
  - `Packages/Core/Sources/Core/Rules/SpeechPolicy.swift`, `Packages/Core/Sources/Core/AppError.swift`, `Packages/Core/Sources/Core/Domain/MealRecord.swift`, `Packages/Core/Sources/Core/Ports/MealRepository.swift`
  - `App/Resources/Localizable.xcstrings`
  - `Packages/Core/Tests/CoreTests/Rules/SpeechPolicyTests.swift`, `Packages/Core/Tests/CoreTests/Domain/MealRecordTests.swift`, `Packages/Core/Tests/CoreTests/AppErrorTests.swift`, `AppTests/ErrorStringsTests.swift`
- **Testes adicionados (critério coberto):**
  - `SpeechPolicyTests` (5 testes, 52 casos): todas as 48 combinações (3 gatilhos × ajuste × VoiceOver × fone × ligação) conferidas contra a tabela de verdade escrita no teste na mesma ordem do documento; cenários "Modo silencioso sem fone", "VoiceOver ativo" e "Corrigir alimentos" (tag `acceptance`, nível de regra); "Ouvir de novo" ignora o ajuste.
  - `MealRecordTests` (3 testes): snapshot de uma refeição pesada (D7, RN5); itens com porção e gramas na ordem; refeição só foto sem `weighedGrams`.
  - `AppErrorTests` (+1 teste, 5 casos): chave de cada erro novo. Os testes existentes de prefixo `error.` e unicidade passam a cobrir os 9 casos.
  - `ErrorStringsTests` (app, 10 casos): cada erro da 1a tem texto em `en` e `pt-BR` no bundle do app.
- **Resultado do build/testes:** `swift test --package-path Packages/Core`: 60 testes em 10 suítes, todos passando. `xcodegen generate` + `xcodebuild test -scheme Prato-Dev` (simulador iPhone): `TEST SUCCEEDED`, 7 testes em 3 suítes. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:**
  - `MealRecord` ganhou um `init(id:takenAt:items:estimate:catalogVersion:thumbnailJPEG:)` para montar o snapshot num lugar só (a arquitetura lista só os campos). O `init` completo continua para o mapeamento do SwiftData (1a-07).
  - `ErrorStringsTests` no app (não estava no plano) para garantir os textos dos erros novos. Ele cobre só os erros da 1a: os 4 antigos (`network`, `unauthorized`, `notFound`, `unknown`) ainda não têm texto no String Catalog.
- **Débitos criados:** textos dos 4 `AppError` antigos fora do String Catalog (débito anterior, agora visível). Quando entrarem, trocar a lista do `ErrorStringsTests` por `AppError.allCases`.
- **Pendências:** fatia 1a segue com 1a-05 (componentes do DesignSystem, parte 1). O domínio puro do Core (1a-01 a 1a-04) está completo.

## 2026-12-05 — Fatia 1a / Tarefa 1a-05 (DesignSystem, parte 1)

- **Branch / PR:** `feat/design-system-confidence-components` · PR #13
- **O que foi feito:**
  - Token `warning` (âmbar `0xE8B04B`) em `PratoPalette`/`PratoColor`, com contraste WCAG AA testado sobre `background`, `surface` e `surfaceRaised` (≥ 8,7:1).
  - `ConfidenceRing`: estados `awaiting` ("?"), `failed` (tracejado âmbar + `exclamationmark.triangle`), `photo(low:high:)` (tracejado `textSecondary`, faixa 40 pt) e `weighed(kcal:marginPercent:)` (contínuo `accent` com brilho, número 56 pt). Tracejado → contínuo anima (`dash` [4, 8] → [1, 0], mola 0,6 s); com Reduce Motion vira fade de 0,2 s e o número troca por opacidade em vez de `numericText`. Número e anel crescem com Dynamic Type até 1,6×; em tamanhos de acessibilidade o anel vira um glifo de 28 pt ao lado do número em linha (a forma continua indicando a confiança). Um elemento só para o VoiceOver ("Cerca de 640 calorias, com peso real, margem de 15 por cento.").
  - `ConfidenceBadge`: regular (cápsula cheia `accent` + `scalemass.fill` / vazada + `camera.viewfinder`) e compacto (ícone colorido + texto curto, para a lista do dia).
  - `MacroTile` + `MacroTileStack`: "38 g" / "~38 g" (espaço sem quebra), `numericText`, linha em vez de coluna em tamanhos de acessibilidade; VoiceOver lê "Proteína, cerca de 38 gramas" (nunca "til").
  - `PrimaryActionButton` + `PrimaryActionButtonStyle`: cápsula em largura total, altura mínima 56 pt escalada, texto em várias linhas, desativado com `.disabled(_:)` (superfície elevada + `textSecondary`), leve encolhida ao tocar (desligada com Reduce Motion).
  - Regras de cada componente em tipos puros (`ConfidenceRingAppearance`, `ConfidenceBadgeAppearance`, `MacroKind`, `PrimaryActionAppearance`) testados também em Linux; as Views ficam em `#if canImport(SwiftUI)`.
  - 14 chaves novas no `Localizable.xcstrings` do app (en + pt-BR): `confidence.*`, `plate.kcal`, `macro.*`, `macro.a11y.*`, `ring.a11y.*`.
- **Arquivos alterados:**
  - `Packages/DesignSystem/Sources/DesignSystem/PratoPalette.swift`, `PratoColor.swift`
  - `Packages/DesignSystem/Sources/DesignSystem/Components/`: `ConfidenceLevel.swift`, `ConfidenceRingAppearance.swift`, `ConfidenceRing.swift`, `ConfidenceBadgeAppearance.swift`, `ConfidenceBadge.swift`, `MacroKind.swift`, `MacroTile.swift`, `PrimaryActionAppearance.swift`, `PrimaryActionButton.swift`, `DesignSystemStrings.swift`
  - `App/Resources/Localizable.xcstrings`
  - `Packages/DesignSystem/Tests/DesignSystemTests/Components/` (4 arquivos), `PaletteAccessibilityTests.swift`, `AppTests/DesignSystemStringsTests.swift`
- **Testes adicionados (critério coberto):**
  - `ConfidenceRingTests` (7 testes, 17 casos): contínuo/`accent`/brilho com peso; tracejado/`textSecondary` só foto; "?" antes do resultado; âmbar sem número no erro; peso e foto diferem na forma (decisão 4 do design: confiança nunca só por cor); número por locale ("1.240" pt-BR, "1,240" en-US, "520–760"); limite de 1,6× no Dynamic Type.
  - `ConfidenceBadgeTests` (4 testes): cheio/vazado, ícones diferentes por nível, chaves curtas no compacto.
  - `MacroTileTests` (3 testes, 8 casos): "~" só em estimativa (RN3), chaves, ordem P/C/G.
  - `PrimaryActionButtonTests` (5 testes): cores, contraste AA nos dois estados, 56 pt, Reduce Motion.
  - `PaletteAccessibilityTests`: `warning` entra na matriz de contraste.
  - `DesignSystemStringsTests` (app, 2 testes, 32 casos): toda chave usada pelo DesignSystem existe em en e pt-BR; títulos de confiança iguais ao design.
- **Resultado do build/testes:** `swift test --package-path Packages/DesignSystem`: 24 testes em 6 suítes, todos passando. `xcodegen generate` + `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador): `TEST SUCCEEDED`, 9 testes em 4 suítes. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:**
  - **`ConfidenceLevel` no DesignSystem** (espelho de `Core.Confidence`) em vez de o DesignSystem depender do Core: o pacote visual continua sem dependência de domínio. O app converte com um `switch` de duas linhas.
  - **Textos dos componentes vêm do String Catalog do app** (`Text(key, bundle: .main)`), não de um catálogo no pacote: `.xcstrings` em pacote não compila no CI Linux. As chaves ficam listadas em `DesignSystemStrings.allKeys` e o app testa a tradução de cada uma. Consequência: nos `#Preview` do pacote os textos aparecem como chave.
  - **Estado de erro do anel em âmbar (`warning`)**: o design pede "vermelho-neutro", que não existe na paleta. Reaproveitei o `warning` proposto para não criar dois tokens; a forma (tracejado + ícone) já diferencia.
  - `MacroTileStack` (três macros juntos, linha → coluna em acessibilidade) não estava na lista, mas evita repetir esse layout no Prato e no Hoje.
  - Haptic `.success` ao fechar o anel fica fora do componente (é do `PlateViewModel`/tela, junto com a política de fala), para não tocar duas vezes.
- **Débitos criados:** `macro.a11y.*` sem variação de plural ("1 gramas" quando o macro for 1 g). Resolver com plural no String Catalog quando a tela usar.
- **Pendências:** conferir os componentes em aparelho com VoiceOver e Dynamic Type de acessibilidade quando entrarem na tela (1a-11). Próxima: 1a-06.

## 2026-12-05 — Fatia 1a / Tarefa 1a-06 (DesignSystem, parte 2)

- **Branch / PR:** `feat/design-system-chips-toast-permission` · PR #14
- **O que foi feito:**
  - `FoodChip` com 4 estados (`FoodChipState`): não selecionado (vidro), selecionado (`accent` + `checkmark`), sugerido (`accent` + `sparkles`, VoiceOver "sugerido pela foto") e problema (contorno `warning` + `exclamationmark.triangle`, VoiceOver "não consegui calcular"). Altura mínima 44 pt escalada com Dynamic Type, traço `isSelected` e dica "Toque duas vezes para adicionar/remover". `MoreFoodChip` ("+ Mais"). O menu de porção (toque e segure + ação de acessibilidade) fica com a tela, por `.contextMenu`/`.accessibilityAction` sobre o chip.
  - `FoodChipGrid` sobre um `FlowLayout` (`Layout` público): chips da esquerda para a direita com quebra de linha; item mais largo que a linha é limitado à largura e o texto quebra dentro dele; em tamanhos de acessibilidade, um chip por linha. A conta de quebra está em `FlowLayoutEngine` (puro, testado em Linux).
  - `UndoToast`: vidro, mensagem + linha extra opcional (Saúde negado), botão de desfazer ≥ 44 pt e anel que esvazia em 5 s com os segundos dentro. `UndoCountdown` recebe o "agora" (testável); a View usa o relógio do `TimelineView` e, com Reduce Motion, atualiza uma vez por segundo. Quem mostra o toast decide quando esconder (relógio injetado no `TodayViewModel`, 1a-13).
  - `PermissionCard`: ícone, título (traço de cabeçalho), texto, ação principal (`PrimaryActionButton`) e secundária opcional em texto.
  - 5 chaves novas no `Localizable.xcstrings` (en + pt-BR): `plate.foods.more`, `chip.a11y.*`.
- **Arquivos alterados:**
  - `Packages/DesignSystem/Sources/DesignSystem/Components/`: `FoodChipAppearance.swift`, `FoodChip.swift`, `FlowLayoutEngine.swift`, `FoodChipGrid.swift`, `UndoCountdown.swift`, `UndoToast.swift`, `PermissionCard.swift`, `DesignSystemStrings.swift`
  - `App/Resources/Localizable.xcstrings`
  - `Packages/DesignSystem/Tests/DesignSystemTests/Components/`: `FoodChipTests.swift`, `FlowLayoutEngineTests.swift`, `UndoCountdownTests.swift`
- **Testes adicionados (critério coberto):**
  - `FoodChipTests` (6 testes): cada estado; estados diferem por ícone ou preenchimento (confiança e seleção nunca só por cor); alvo de 44 pt.
  - `FlowLayoutEngineTests` (8 testes): uma linha com espaçamento; quebra quando não cabe; encaixe exato; linha com a altura do item mais alto; item largo limitado; uma coluna; sem limite de largura; vazio.
  - `UndoCountdownTests` (4 testes, 13 casos): progresso de 1 a 0 em 5 s (antes do início e depois do fim limitados); segundos arredondados para cima (mostra 1 até o fim); expira exatamente em 5 s (RN17); duração configurável.
  - `DesignSystemStringsTests` (app) passa a cobrir as 5 chaves novas.
- **Resultado do build/testes:** `swift test --package-path Packages/DesignSystem`: 42 testes em 9 suítes, todos passando. `xcodegen generate` + `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador): `TEST SUCCEEDED`, 9 testes em 4 suítes. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:**
  - `FlowLayout` ficou público (além do `FoodChipGrid`): serve para o sheet "Adicionar alimento" sem duplicar o layout.
  - `MoreFoodChip` separado do `FoodChip`: o "+ Mais" não tem estado de seleção.
  - Textos do `UndoToast` e do `PermissionCard` vêm de quem usa (`Text`/`LocalizedStringKey`): são contêineres genéricos; as chaves (`today.undo`, `action.openSettings` etc.) entram com as telas.
- **Débitos criados:** nenhum novo. Observação: o gitleaks (regra `generic-api-key`) acusou falso positivo em propriedades com nome terminado em "Key" que recebiam uma chave do String Catalog como texto literal. As propriedades viraram `voiceOverValue`/`voiceOverHint` e os commits da branch foram refeitos (o scan olha cada commit do PR). Evitar nomes terminados em `Key`/`Token` com literal atribuído.
- **Pendências:** nomes dos alimentos (`food.*`) no String Catalog entram com a tela do Prato (1a-11). Foco do VoiceOver no "Desfazer" e tempo do toast com VoiceOver (pergunta 5 da arquitetura) ficam com o `TodayScreen` (1a-13). Próxima: 1a-07.

## 2026-12-05 — Fatia 1a / Tarefa 1a-07 (persistência SwiftData)

- **Branch / PR:** `feat/swiftdata-meal-repository` · PR #15
- **O que foi feito:**
  - `SchemaV1` (`VersionedSchema` 1.0.0) com `MealEntity` (`id` único, índice em `takenAt`, snapshot dos números, `catalogVersion`, miniatura em `.externalStorage`, itens com `.cascade`) e `MealItemEntity`. `PratoMigrationPlan` vazio, pronto para a `SchemaV2` da fatia 2.
  - `MealEntity+Record`: mapeamento ida e volta `MealRecord` ↔ entidade. Valor gravado desconhecido cai no mais seguro: confiança `.photo` (mostra como estimativa) e porção `.normal`.
  - `SwiftDataMealRepository` (`@MainActor`, `mainContext`): `save` insere ou substitui a refeição com o mesmo id (itens antigos apagados), `delete(id:)` (id desconhecido não faz nada), `meals(in:)` com intervalo meio-aberto (`>= início && < fim`: meia-noite é do dia novo), do mais antigo para o mais novo. Qualquer falha desfaz as mudanças pendentes (`rollback`) e vira `AppError.storageFailed`.
  - `PersistenceController`: store local sem CloudKit (`cloudKitDatabase: .none`). No app, cria a pasta `Application Support` antes de abrir (evita o log de erro do CoreData na primeira abertura) e, se o store em disco não abrir, o app sobe com store em memória em vez de travar na abertura (com log).
  - `PratoApp` injeta o `ModelContainer` com `.modelContainer(_:)`.
- **Arquivos alterados:**
  - `App/Sources/Services/Persistence/SchemaV1.swift`, `MealEntity+Record.swift`, `SwiftDataMealRepository.swift`, `PersistenceController.swift`
  - `App/Sources/PratoApp.swift`
  - `AppTests/Persistence/SwiftDataMealRepositoryTests.swift`
- **Testes adicionados (critério coberto):** `SwiftDataMealRepositoryTests` (12 testes, store em memória, fuso `America/Sao_Paulo` injetado no calendário):
  - ida e volta de refeição pesada e só foto (D7, RN5; parte local de "Confirmar e salvar");
  - ordem dos itens preservada; refeições do dia do mais antigo ao mais novo;
  - 23:59 e 00:01 em dias diferentes; meia-noite exata no dia novo; dia vazio (RN16, base de "Dia vazio");
  - apagar remove os itens (cascade); apagar id desconhecido; salvar de novo substitui sem sobrar item;
  - valores gravados desconhecidos; versão do schema 1.0.0 com 2 modelos.
- **Resultado do build/testes:** `xcodegen generate` + `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador, app reinstalado do zero): `TEST SUCCEEDED`, 21 testes em 5 suítes. Conferido no simulador que o `default.store` é criado em disco. `swiftlint lint --strict`: sem violações. Pacotes não mudaram. CI: a 1ª execução falhou no Xcode 16.4 do runner (`Schema.Version` não é `Sendable` nesse SDK, então `static let versionIdentifier` não compila no Swift 6 estrito); corrigido com propriedade computada (`fix(persistence)`), que compila nos dois Xcodes.
- **Desvios do plano de arquitetura:**
  - **`MealItemEntity.position: Int`** (não estava no esquema): relacionamento do SwiftData não guarda ordem, e o `MealRecord` guarda os itens na ordem escolhida. Entrou já na V1 para não exigir migração depois.
  - `items` com valor padrão `[]` e `init` explícito nas entidades (exigência do `@Model`).
  - `save` também substitui (upsert por id), não só insere: deixa o repositório idempotente para a fatia 2 (atualizar status do Saúde) e para repetições.
  - Fallback para store em memória se o disco falhar (a arquitetura não definia). Os dados dessa sessão não são gravados; a tela vai mostrar `storageFailed` só se a leitura falhar. Ver "Para revisar".
- **Débitos criados:** o fallback em memória não avisa o usuário; quando o `TodayViewModel` existir (1a-13), avaliar mostrar o erro de armazenamento uma vez.
- **Pendências:** `TodayViewModel` usa o repositório na 1a-13. Próxima: 1a-08.

## 2026-12-05 — Fatia 1a / Tarefa 1a-08 (feature flags, Privacy Manifest, permissão de câmera)

- **Branch / PR:** `feat/feature-flags-privacy-manifest` · PR #16
- **O que foi feito:**
  - `FeatureFlags` (D14): `plateRecognition` (1b), `healthKitSync` (2), `skipWeight` (3), `scaleScan` (4). Caminho: `FF_*` no `.xcconfig` → chave `FF...` no Info.plist (via `project.yml`) → `FeatureFlags.from(infoDictionary:)`. Liga só com "YES" (qualquer caixa) ou booleano `true`; ausente, vazio, variável não resolvida ou outro valor = desligada. Dev: todas ligadas; QA e Prod: todas desligadas. Nenhuma tela lê as flags ainda (a fatia 1a é o fluxo base e não tem flag).
  - `PrivacyInfo.xcprivacy`: sem rastreamento, sem domínios, nenhum dado coletado; API `UserDefaults` com motivo `CA92.1` (ajuste "Falar resultado", nota de primeiro uso, TipKit).
  - `NSCameraUsageDescription` no `project.yml` (texto base em inglês, porque o Info.plist é gerado) e `InfoPlist.xcstrings` com en + pt-BR ("Para fotografar seu prato e o visor da balança. As fotos ficam só no seu iPhone.", texto do design).
- **Arquivos alterados:**
  - `App/Sources/FeatureFlags.swift`, `App/Resources/PrivacyInfo.xcprivacy`, `App/Resources/InfoPlist.xcstrings`
  - `project.yml`, `Config/Dev.xcconfig`, `Config/QA.xcconfig`, `Config/Prod.xcconfig`
  - `AppTests/FeatureFlagsTests.swift`, `AppTests/InfoPlistTests.swift`
- **Testes adicionados (critério coberto):**
  - `FeatureFlagsTests` (5 testes, 11 casos): sem valores = tudo desligado; só "YES"/"yes" ligam ("NO", "", "$(FF_...)", "1", "true" desligam); booleano lido como está; cada flag lê a sua chave; build Dev com todas ligadas.
  - `InfoPlistTests` (5 testes, 8 casos, regressão do Info.plist gerado): `NSCameraUsageDescription` presente; tradução pt-BR igual ao design (cenário "Permissão ainda não pedida"); as 4 chaves de flag presentes; manifesto sem rastreamento nem coleta; `UserDefaults` com `CA92.1`.
- **Resultado do build/testes:** `xcodegen generate` (o manifesto e o `InfoPlist.xcstrings` entram na fase de recursos) + `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador, app reinstalado): `TEST SUCCEEDED`, 31 testes em 7 suítes. `swiftlint lint --strict`: sem violações. Pacotes não mudaram.
- **Desvios do plano de arquitetura:**
  - Chaves do Info.plist com prefixo `FF` em camelCase (`FFPlateRecognition` etc.); a arquitetura só fixava o nome do `.xcconfig` (`FF_*`).
  - Além de "YES", um booleano `true` também liga a flag (caso alguém declare a chave como booleano no `project.yml`).
- **Débitos criados:** nenhum. Lembrete: App Privacy no App Store Connect = "Dados não coletados" (ação do usuário).
- **Pendências:** fatia 1a segue com 1a-09 (câmera: `CameraService`, `CameraViewModel`, `CameraScreen`, `PhotosPicker`, `ThumbnailMaker`).

## 2026-12-05 — Fatia 1a / Tarefa 1a-09 (câmera, galeria e miniatura)

- **Branch / PR:** `feat/camera-capture-and-library` · PR #17
- **O que foi feito:**
  - Porta `CameraControlling` (`isAvailable`, `authorization`, `requestAccess`, `start`, `stop`, `capture`) com `CameraAuthorization` e `CapturedPhoto`. A `AVCaptureSession` fica escondida atrás dela: testes e previews usam fakes, sem câmera.
  - `CameraService` (`actor`): configura a câmera traseira uma vez, `startRunning()` fora da main, captura JPEG com `withCheckedThrowingContinuation` no delegate. Sem câmera, sessão que não sobe ou captura com erro viram `AppError.cameraUnavailable`. A sessão é exposta ao preview pelo único `nonisolated(unsafe)` do app (débito já aceito na arquitetura).
  - `CameraPreview` (`AVCaptureVideoPreviewLayer`, tela cheia).
  - `ThumbnailMaker` (ImageIO, fora da main): miniatura JPEG de no máximo 256 px no maior lado, qualidade 0,7, **sem metadados** (não leva EXIF nem localização); lê `DateTimeOriginal` com `OffsetTimeOriginal` quando existe, senão no fuso local.
  - `CameraViewModel` (`@MainActor @Observable`, `ViewState<Content>`): sem câmera no aparelho (simulador) → `cameraUnavailable` **sem pedir permissão**; negada ou restrita → `cameraDenied`; não pedida → pede e segue; falha ao iniciar → `cameraUnavailable` com "Tentar de novo". Captura usa a hora da captura; foto da galeria usa a data EXIF (D12, RN16) ou "agora". Dado que não é imagem é ignorado. Relógio e fuso injetados.
  - `CameraScreen`: preview em tela cheia, guia circular com "Enquadre o prato" que some em 2 s, barra de vidro com galeria e obturador (76 pt, `skeleton` enquanto inicia, haptic leve no disparo). Estados "sem permissão" (Abrir Ajustes + Escolher da galeria) e "indisponível" (Escolher da galeria + Tentar de novo) com `PermissionCard` que rola em Dynamic Type grande. Galeria por `PhotosPicker` (fora do processo, sem permissão de fototeca).
  - 9 chaves novas no String Catalog (en + pt-BR): `camera.*`, `action.openSettings`, `action.pickFromLibrary`, `action.tryAgain`.
- **Arquivos alterados:**
  - `App/Sources/Services/Camera/`: `CameraControlling.swift`, `CameraService.swift`, `CameraPreview.swift`, `ThumbnailMaker.swift`
  - `App/Sources/Features/Camera/`: `CameraViewModel.swift`, `CameraScreen.swift`, `PlatePhoto.swift`, `PreviewCamera.swift` (só `DEBUG`)
  - `App/Resources/Localizable.xcstrings`
  - `AppTests/Camera/`: `CameraViewModelTests.swift`, `ThumbnailMakerTests.swift`, `CameraStringsTests.swift`; `AppTests/Support/`: `FakeCamera.swift`, `JPEGFixture.swift` (JPEG gerado em memória, sem fixture binária), `Tags.swift` (+`acceptance`)
- **Testes adicionados (critério coberto):**
  - `CameraViewModelTests` (15): cenário **"Câmera negada"** (tag `acceptance`: estado `cameraDenied`, nenhuma sessão iniciada e a galeria entrega a foto); restrita = negada; pedir e aceitar; pedir e recusar; aparelho sem câmera → indisponível sem pedido de permissão; falha ao iniciar e "Tentar de novo"; parar a sessão; captura → miniatura 256 px + hora da captura + haptic; falha na captura; obturador inativo antes de a câmera estar pronta; foto da galeria de ontem mantém a data (RN16); galeria sem data → agora; dado que não é imagem; foto consumida pela tela do Prato.
  - `ThumbnailMakerTests` (8 testes, 10 casos): 4032×3024 → 256×192; retrato → 192×256; miniatura sem EXIF (RN19/LGPD); data local; offset; sem data; dado inválido; datas EXIF malformadas.
  - `CameraStringsTests` (9 casos): textos pt-BR iguais ao design.
- **Resultado do build/testes:** `xcodegen generate` + `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador): `TEST SUCCEEDED`, 55 testes em 10 suítes, sem warnings de compilação. `swiftlint lint --strict`: sem violações. Pacotes não mudaram. Conferido no simulador (pt-BR) com uma raiz temporária não commitada: estado "indisponível" real (simulador não tem câmera) e "sem permissão".
- **Desvios do plano de arquitetura:**
  - `CameraControlling.isAvailable()` (não estava no contrato): sem ele o simulador pediria permissão de câmera antes de mostrar "indisponível".
  - **Sem o corte de 3 s** para a sessão iniciar: `startRunning()` é síncrono e não cancelável; a falha é detectada quando ele volta sem a sessão rodando. Fica como débito (medir em aparelho na 1a-14).
  - Pílula "Hoje" e botão de flash do topo da câmera ficaram fora: a pílula depende do Hoje/roteamento (1a-13/1a-14) e o flash não estava em nenhuma tarefa da arquitetura.
  - `CameraScreen` recebe `onPhoto` e a sessão do preview por parâmetro; quem monta é o roteador da 1a-14.
- **Débitos criados:** corte de 3 s da sessão; flash.
- **Pendências:** a tela não está ligada ao `RootView` (1a-14). Próxima: 1a-10.

## 2026-12-05 — Fatia 1a / Tarefa 1a-10 (PlateViewModel)

- **Branch / PR:** `feat/plate-view-model` · PR #18
- **O que foi feito:**
  - `PlateViewModel` (`@MainActor @Observable`) com as fases A (`choosing`), B (`needsWeight`) e C (`result`), estado em `ViewState<Result>` (`idle` nas fases A/B, `loaded` com o resultado, `failed(.calculationFailed)` com o chip problemático em `problemFood`). Usa as regras do Core: `WeightInput` (só peso válido muda o prato, RN6), `NutritionCalculator`/`PortionSplitter` (porção Pouco/Normal/Bastante), `SpokenSummary` (RN9) e `SpeechPolicy` (RN10, RN11).
  - Resultado novo: `successCount` (gatilho do haptic `.success`) e fala pela política (sem fone → `.respectSilentSwitch`, fone → `.playEvenIfSilent`, VoiceOver → só anúncio, ajuste desligado ou ligação → nada). Recálculo (chips, porção ou peso) não fala, para a voz se estiver falando e acende `hasUnheardResult` (ponto verde). "Ouvir de novo" fala o resultado atual ou para a voz se estiver falando. Tirar todos os chips volta à fase A.
  - Grade: 12 quick picks + alimentos escolhidos no "Adicionar" ao fim; `foods(in:)` para o sheet. Confirmar salva o `MealRecord` (data da foto, miniatura, itens, `catalogVersion`) só com resultado (RN15); falha vira `saveError = .storageFailed` e o resultado continua na tela.
  - Portas `SpeechSpeaking` e `AudioContextProviding` (contrato da arquitetura) e `PlateEnvironment` (dependências injetadas: catálogo, repositório, voz, contexto de áudio, ajuste "Falar resultado", gerador de id).
  - `SpokenText`: frase falada a partir do String Catalog (`speech.weighed`, `speech.photo`, en + pt-BR) e idioma da voz pelo idioma do app.
- **Arquivos alterados:**
  - `App/Sources/Features/Plate/`: `PlateViewModel.swift`, `PlateEnvironment.swift`, `SpokenText.swift`
  - `App/Sources/Services/Speech/SpeechSpeaking.swift`
  - `App/Resources/Localizable.xcstrings`
  - `AppTests/Plate/`: `PlateViewModelTests.swift` (cenários), `PlateViewModelBehaviorTests.swift`, `SpokenTextTests.swift`; `AppTests/Support/PlateFakes.swift`
- **Testes adicionados (critério coberto):**
  - `PlateViewModelTests` (6 cenários BDD, Dado/Quando/Então, tag `acceptance`): **"Resultado com peso digitado"** (arroz + feijão + frango, 482 g → 590 kcal, 60/71/5 g, selo com peso, haptic, fala uma vez); **"Peso em quilos"** ("0,482" → 482 g); **"Peso fora da faixa"** ("5000": nada calculado, falado nem vibrado); **"Corrigir alimentos"** (macarrão → batata recalcula, não fala, ponto verde; "Ouvir de novo" fala o novo resultado); **"Modo silencioso sem fone"** (`.respectSilentSwitch`, haptic, fase C com "Ouvir de novo"); **"VoiceOver ativo"** (um anúncio, nenhuma voz, mesmo depois de recalcular).
  - `PlateViewModelBehaviorTests` (17 testes, 18 casos): fases A e B; fone toca mesmo no silencioso; ajuste desligado (sem fala, com haptic, replay funciona); ligação; "Ouvir de novo" durante a fala para; mudar o peso não fala (RN11); porção Bastante; tirar todos os chips volta à fase A; peso vazio/ilegível; alimento sem valor na tabela (erro, chip marcado, tirar resolve); adicionar do "Mais"; grupos; confirmar salva o snapshot; confirmar sem resultado não salva (RN15); falha ao salvar; cancelar para a voz.
  - `SpokenTextTests` (4 testes, 7 casos): frases pt-BR iguais ao design (com peso e só foto), frase em inglês, idioma da voz.
- **Resultado do build/testes:** `xcodegen generate` + `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador): `TEST SUCCEEDED`, 82 testes em 13 suítes. `swiftlint lint --strict`: sem violações. Pacotes não mudaram.
- **Desvios do plano de arquitetura:**
  - `PlateEnvironment` agrupa as dependências (o lint estrito não aceita mais de 5 parâmetros no `init`).
  - A frase falada é montada já na 1a-10 (`SpokenText`), não na 1a-12: o VM precisa dela para a legenda e para chamar a voz. A 1a-12 só implementa a voz real.
  - O atraso de 0,5 s do anúncio do VoiceOver fica com o serviço de fala (1a-12), não com o VM.
  - Um recálculo para a voz que estava falando os números antigos (a arquitetura não definia).
  - Sem feature flag: a fatia 1a é o fluxo base (arquitetura, "Feature flags"). `skipWeight` (fatia 3) e `plateRecognition` (1b) não são lidas ainda.
- **Débitos criados:** nenhum.
- **Pendências:** telas (1a-11). Próxima: 1a-11.

## 2026-12-05 — Fatia 1a / Tarefa 1a-11 (telas do Prato)

- **Branch / PR:** `feat/plate-screens` · PR #19
- **O que foi feito:**
  - `PlateScreen` ligada ao `PlateViewModel` com os componentes do DesignSystem: barra de topo (fechar + miniatura redonda de 48 pt), `ConfidenceRing` (aguardando "?", com peso, erro), `ConfidenceBadge` com salto de escala, "cerca de · ±15%", `MacroTileStack`, legenda da fala, linha de peso (abre o sheet), grade de chips (`FoodChipGrid` com 12 quick picks + escolhidos no "Mais" + `MoreFoodChip`), nota de primeiro uso e barra de ação fixa com **uma** ação principal por fase (A desativada, B "Informar peso", C "Confirmar", erro "Tentar de novo") e o botão "Ouvir de novo"/"Parar" com ponto verde de resultado novo. Haptic `.success` quando o resultado aparece. Em tamanhos de acessibilidade a barra entra na rolagem; o conteúdo some num degradê sob a barra fixa. Animações viram fade de 0,2 s com Reduce Motion.
  - Chips: toque adiciona/remove; toque e segure abre "Porção" (Pouco/Normal/Bastante) e o VoiceOver tem as mesmas opções como ações; chip que quebrou o cálculo aparece como `problem`.
  - `WeightSheet`: título, campo grande (`decimalPad`, foco automático, tamanho escalado), linha de conversão "= 482 g" sempre antes de calcular, fora da faixa com contorno âmbar, ícone, texto do design ("5.000 g parece demais…") e haptic `.warning`; "Calcular" só com peso válido. Lógica em `WeightFeedback` (pura, testada).
  - `AddFoodSheet`: os 30 alimentos por grupo (Base, Carnes, Acompanhamentos, Saladas); toque adiciona e fecha.
  - `SpokenCaption` + `SpokenCaptionStyle`: onda animada e palavra destacada enquanto fala, `arrow.clockwise` depois de editar, `speaker.slash` quando não falou, alto-falante parado depois de falar. Oculta do VoiceOver.
  - `FirstUseNote` (RN20), uma vez só (`@AppStorage("plate.disclaimerSeen")`).
  - Fala ainda **não** existe: `SilentSpeechService` e `StaticAudioContext` cumprem os protocolos sem tocar som (a voz real é a 1a-12).
  - String Catalog: 30 nomes `food.*` e 40 chaves das telas (`plate.*`, `weight.*`, `addFood.*`, `speech.replay`/`stop`, `disclaimer.*`, `action.ok`), en + pt-BR.
  - Previews de todos os estados (fase A, B, C com peso, erro de cálculo, C em acessibilidade XXXL, sheet de peso, legenda).
- **Arquivos alterados:**
  - `App/Sources/Features/Plate/`: `PlateScreen.swift`, `PlateComponents.swift` (`PlateTopBar`, `PlateFoodChip`, `ReplayButton`), `WeightSheet.swift`, `WeightFeedback.swift`, `AddFoodSheet.swift`, `SpokenCaption.swift`, `FirstUseNote.swift`, `PlatePreviews.swift` (só `DEBUG`)
  - `App/Sources/Services/Speech/SilentSpeechService.swift`
  - `App/Resources/Localizable.xcstrings`
  - `AppTests/LocalizationCatalogTests.swift`, `AppTests/Plate/WeightFeedbackTests.swift`, `SpokenCaptionStyleTests.swift`, `PlateStringsTests.swift`
- **Testes adicionados (critério coberto):**
  - `LocalizationCatalogTests` (4 testes, 9 casos): **todo item do `Localizable.xcstrings` e do `InfoPlist.xcstrings` tem texto en e pt-BR** (lê o catálogo-fonte); en e pt-BR usam os mesmos placeholders; todo alimento do catálogo TACO tem nome traduzido; nomes da grade iguais ao design.
  - `WeightFeedbackTests` (4 testes, 9 casos): vazio/ilegível → dica e "Calcular" desativado; gramas e quilos mostram a conversão (cenário "Peso em quilos"); 5000 → "parece demais" e 49 → "confira o peso" (cenário "Peso fora da faixa").
  - `SpokenCaptionStyleTests` (4 testes, 6 casos): falando, atualizado (RN11, "Corrigir alimentos"), sem fala ("Modo silencioso"/ajuste desligado), falado ou anunciado.
  - `PlateStringsTests` (20 casos): textos pt-BR das telas iguais ao design.
- **Resultado do build/testes:** `xcodegen generate` + `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador): `TEST SUCCEEDED`, 95 testes em 17 suítes. `swiftlint lint --strict`: sem violações. Pacotes não mudaram. Telas conferidas no simulador (pt-BR) com uma raiz temporária não commitada: fase A, fase C com peso real, erro de cálculo e sheet de peso fora da faixa.
- **Desvios do plano de arquitetura e do design:**
  - "Ouvir de novo" fica só na barra da base (como o protótipo); o design deixava a duplicação no topo como premissa a validar.
  - A conversão do peso mostra sempre "= 482 g" (o design sugeria "482 g" sem "=" quando o usuário já digita gramas).
  - Grade usa `LazyVGrid`→`FoodChipGrid` (fluxo real do DesignSystem) e o número de itens "No prato 3" é texto, não badge.
  - Sem: queda dos macros com 80 ms de atraso, voo do peso para a linha e `matchedGeometryEffect` da foto (dependem do roteamento da 1a-14), data "Ontem, 12:47" no topo para fotos antigas da galeria (lacuna 4 do design, premissa). Ficam como pendências da fatia.
  - "Não achou? Buscar" do Adicionar não entra (busca é fora da fatia 1, RN13).
- **Débitos criados:** `SilentSpeechService`/`StaticAudioContext` saem quando a 1a-12 trouxer a voz real. `macro.a11y.*` continua sem plural (débito da 1a-05).
- **Pendências:** a tela não está ligada ao `RootView` (1a-14). Checagem manual de Dynamic Type de acessibilidade e VoiceOver em aparelho. Próxima: 1a-12 (`SpeechService` + `AudioContextProvider` + ajuste "Falar resultado").

## 2026-12-05 — Fatia 1a / Tarefa 1a-12 (voz real, rota de áudio, ajuste "Falar resultado" e dica)

- **Branch / PR:** `feat/speech-service-audio-route` · PR #20
- **O que foi feito:**
  - `SpeechService` (`@MainActor @Observable`, `NSObject` + delegate do `AVSpeechSynthesizer`): configura a `AVAudioSession` a cada frase (D8), fala com a voz do idioma do app (pt-BR), atualiza `spokenRange` palavra a palavra para a legenda e, ao terminar ou cancelar, desativa a sessão com `.notifyOthersOnDeactivation` (a música volta). O fim atrasado de uma frase antiga nunca corta a nova (compara a identidade da frase). Sem voz para o idioma ou sessão que não ativa: não fala e não dá erro (fica só a legenda).
  - VoiceOver (D9, RN10): `announce` publica `AccessibilityNotification.Announcement` com prioridade alta 0,5 s depois da troca de fase, sem nunca tocar a voz própria. Sair da tela antes cancela o anúncio.
  - `AudioSessionSetup` (regra pura): `.respectSilentSwitch` → `.ambient`/`.default`; `.playEvenIfSilent` → `.playback`/`.spokenAudio`/`[.duckOthers]`.
  - `AudioRoute`: fone = alguma saída em `headphones`, `bluetoothA2DP`, `bluetoothLE`, `bluetoothHFP`, `usbAudio`, `carAudio`. AirPlay, HDMI, line out e alto-falante não contam. Só `oldDeviceUnavailable` (tirou o fone) para a voz.
  - `AudioContextProvider`: lê a rota atual (`currentRoute.outputs`), `UIAccessibility.isVoiceOverRunning` e ligação ativa (`CXCallObserver`, sem permissão) **a cada** resultado; observa `routeChangeNotification` e avisa quando o fone sai. `VoiceServices` liga os dois: tirar o fone chama `stop()` na hora.
  - Ajuste "Falar resultado": `SpeechSettings` (`settings.speakResult` no `UserDefaults`, padrão ligado) e `SettingsSheet` (toggle com o rodapé do design e "Sobre os valores" com a versão da TACO). O sheet é aberto pelo botão de Ajustes do Hoje (1a-13).
  - Dica TipKit única (`SilentModeTip`, `MaxDisplayCount(1)`): aparece abaixo da legenda só depois de um resultado falado sem fone (`.ambient`, o que fica mudo no silencioso) e é invalidada ao tocar em "Ouvir de novo". `Tips.configure()` na abertura do app.
  - `SilentSpeechService`/`StaticAudioContext` ficaram só em `DEBUG` (previews).
  - String Catalog: `settings.title`, `settings.speak`, `settings.speak.footer`, `settings.about %@`, `speech.silentTip` (en + pt-BR).
- **Arquivos alterados:**
  - `App/Sources/Services/Speech/`: `AudioSession.swift` (portas `AudioSessionControlling` e `SpeechSynthesizing`, `AudioSessionSetup`, `AudioRoute`), `SpeechService.swift`, `AudioContextProvider.swift`, `VoiceServices.swift`, `SpeechSettings.swift`, `SilentSpeechService.swift`, `SpeechSpeaking.swift`
  - `App/Sources/Features/Settings/SettingsSheet.swift`, `App/Sources/Features/Plate/SilentModeTip.swift`, `App/Sources/Features/Plate/PlateScreen.swift`, `App/Sources/PratoApp.swift`
  - `App/Resources/Localizable.xcstrings`
  - `AppTests/Speech/`: `AudioSessionSetupTests.swift`, `SpeechServiceTests.swift`, `AudioContextProviderTests.swift`, `SpeechSettingsTests.swift`; `AppTests/Support/SpeechFakes.swift`
- **Testes adicionados (critério coberto):**
  - `AudioSessionSetupTests` (2): categoria por política (D8; base de "Modo silencioso sem fone" e "Fone conectado").
  - `AudioRouteTests` (4 testes, 14 casos): 6 saídas privadas; alto-falante, receptor, AirPlay, HDMI, line out e rota vazia não são fone; rota mista; só "dispositivo saiu" para a voz.
  - `SpeechServiceTests` (11): fala com `.ambient` e com `.playback/.spokenAudio/.duckOthers`; voz pt-BR ausente → só legenda, sem sessão; sessão falha → não fala; legenda segue a palavra (`spokenRange`); fim libera a sessão avisando os outros apps; parar; parar sem fala; fim atrasado da frase antiga ignorado; **"VoiceOver ativo"** (tag `acceptance`: só anúncio, nenhuma voz, nenhuma sessão); sair da tela cancela o anúncio.
  - `AudioContextProviderTests` (5) + `VoiceServicesTests` (1): rota lida a cada vez (AirPods); AirPlay não é fone; VoiceOver e ligação; tirar o fone para a voz; outras mudanças de rota não param; integração "tirar o fone durante a fala para na hora".
  - `SpeechSettingsTests` (4 testes, 10 casos): "Falar resultado" ligado por padrão; desligado é lembrado; regra da dica (só depois de `.speak(.respectSilentSwitch)`); textos pt-BR iguais ao design.
- **Resultado do build/testes:** `xcodegen generate` + `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador, `CODE_SIGNING_ALLOWED=NO`): `TEST SUCCEEDED`, 122 testes em 23 suítes. `swiftlint lint --strict`: sem violações. Pacotes não mudaram.
- **Checklist em aparelho físico** (o simulador não tem chave de silencioso, rota de fone real, ligação nem VoiceOver fiel). Fazer antes de promover para QA; nenhum item foi validado ainda:
  1. [ ] Silencioso ligado, sem fone: o resultado aparece sem som (legenda + haptic + dica única); "Ouvir de novo" fala pelo alto-falante.
  2. [ ] Silencioso desligado, sem fone: fala sozinha ao aparecer o resultado.
  3. [ ] Silencioso ligado, com AirPods e com fone USB-C: fala sozinha, só no fone.
  4. [ ] Tirar o fone durante a fala: para na hora e não sai pelo alto-falante.
  5. [ ] Música tocando: com fone, abaixa (ducking) e volta ao fim; sem fone, mistura (`.ambient`).
  6. [ ] Durante uma ligação: não fala (nem no "Ouvir de novo").
  7. [ ] VoiceOver ligado: uma leitura só (anúncio), sem voz sintetizada; "Ouvir de novo" também anuncia.
  8. [ ] Voz pt-BR presente e frase com duração ≤ 7 s (RN9); com o iPhone em inglês, voz en-US.
  9. [ ] AirPlay para uma caixa de som: tratado como sem fone (respeita o silencioso).
  10. [ ] "Falar resultado" desligado em Ajustes: não fala sozinho; "Ouvir de novo" continua falando.
- **Desvios do plano de arquitetura:**
  - Além da porta da sessão (`AudioSessionControlling`), o sintetizador também ficou atrás de uma porta fina (`SpeechSynthesizing`): os testes não tocam som nem dependem da voz instalada no simulador.
  - `VoiceServices` (não previsto) junta voz e contexto de áudio e faz a ligação "tirou o fone → parar"; o roteador (1a-14) cria uma instância para o app.
  - A dica é inline (`TipView` abaixo da legenda), não popover: não cobre o botão "Ouvir de novo" que ela manda tocar. Texto do design (`speech.silentTip`), não o condicional sugerido na arquitetura.
  - O ajuste "Apple Saúde" do sheet fica para a fatia 2.
- **Débitos criados:** interrupção de áudio (ligação que começa no meio da fala) não é tratada além do que o sistema faz; validar no item 6 do checklist.
- **Pendências:** o app ainda não usa o `SpeechService` (o Prato só é alcançável pelo roteador da 1a-14); Ajustes é aberto pelo Hoje (1a-13). Próxima: 1a-13.

## 2026-12-07 — Fatia 1a / Tarefa 1a-13 (Hoje: lista do dia, desfazer e apagar)

- **Branch / PR:** `feat/today-screen` · PR #21
- **O que foi feito:**
  - `TodayViewModel` (`@MainActor @Observable`, `ViewState<DaySummary>`, relógio, calendário e espera injetados): carrega o dia (vazio → `.empty`, falha → `.failed(.storageFailed)`), navega entre dias (nunca para amanhã), "Voltar para hoje", `mealSaved` (abre o dia da refeição, RN16, haptic `.success` e toast "Desfazer" com `UndoCountdown` de 5 s que some sozinho), `undoSave` (só dentro dos 5 s, RN17), apagar com confirmação, erro de apagar/desfazer vira alerta `storageFailed`, e `todayKcal()` para a pílula da câmera (1a-14).
  - `DaySummary`/`MealNumbers`/`DayTitle` (regras puras): mesmo arredondamento do Prato e da voz (kcal na dezena, macros no grama, RN9); total = soma do que as linhas mostram; "~" e "inclui estimativas pela foto" se houver refeição só foto; título "Hoje"/"Ontem"/data.
  - `TodayScreen`: barra do dia (‹ título › e `gearshape` que abre o `SettingsSheet` da 1a-12), resumo com total grande e macros, lista (`MealRow`: miniatura redonda 44 pt, horário, kcal ou faixa, selo compacto; deslizar ou ação do VoiceOver "Apagar" + `confirmationDialog`), skeleton no carregamento, dia vazio de hoje (ícone, convite e botão grande da câmera) e de dia passado ("Voltar para hoje"), erro com "Tentar de novo", botão flutuante "Fotografar prato" e o `UndoToast` acima dele.
  - **Armazenamento temporário:** `PersistenceController.makeAppStore()` devolve `AppStore(container, isTemporary)`; quando o store em disco falha e o app sobe em memória (fallback do PR #15), o Hoje mostra um aviso discreto ("Não consegui abrir o armazenamento do iPhone. As refeições registradas agora somem quando o app fechar.") em vez de esconder.
  - 24 chaves novas no String Catalog (`today.*`, `action.cancel`), en + pt-BR. Previews: dia com refeições, hoje vazio, armazenamento temporário, erro.
- **Arquivos alterados:**
  - `App/Sources/Features/Today/`: `TodayViewModel.swift`, `DaySummary.swift`, `TodayScreen.swift`, `MealRow.swift`, `DayComponents.swift`, `TodayPreviews.swift` (só `DEBUG`)
  - `App/Sources/Services/Persistence/PersistenceController.swift`, `App/Sources/PratoApp.swift`
  - `App/Resources/Localizable.xcstrings`
  - `AppTests/Today/`: `TodayViewModelTests.swift`, `DaySummaryTests.swift`, `TodayStringsTests.swift`; `AppTests/Persistence/PersistenceControllerTests.swift`; `AppTests/Support/TodayFakes.swift`, `PlateFakes.swift` (repositório em memória com falhas e intervalo meio-aberto)
- **Testes adicionados (critério coberto):**
  - `TodayViewModelTests` (9, tag `acceptance` nos cenários): **"Confirmar e salvar"** (parte local: refeição no topo, título Hoje, toast com o relógio, haptic); **"Desfazer"** dentro de 5 s (some da lista) e depois de 5 s (não apaga, toast some); toast expira sozinho; **"Dia vazio"**; erro ao carregar → `storageFailed`; desfazer que falha; foto de ontem abre em Ontem (RN16); aviso de armazenamento temporário.
  - `TodayNavigationTests` (7): 23:59 de ontem e 00:01 de hoje em dias diferentes, sem amanhã; dia passado vazio e "Voltar para hoje"; apagar com confirmação (RN17); cancelar; falha ao apagar; total de hoje para a pílula e pílula sem número.
  - `DaySummaryTests` (5): kcal na dezena; faixa da foto; total e macros = soma das linhas, mais nova primeiro; "~" com estimativa; títulos.
  - `PersistenceControllerTests` (2): store em disco não é temporário; falha no disco cai para memória com `isTemporary`.
  - `TodayStringsTests` (13 casos): textos pt-BR iguais ao design.
- **Resultado do build/testes:** `xcodegen generate` + `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador): `TEST SUCCEEDED`, 146 testes em 28 suítes. `swiftlint lint --strict`: sem violações. Pacotes não mudaram.
- **Desvios do plano de arquitetura e do design:**
  - Confirmação de apagar: "Apagar esta refeição?" sem "Ela também sai do Apple Saúde." — a 1a não grava no Saúde; a frase entra com a fatia 2.
  - A janela de 5 s é fixa também com VoiceOver e o foco não vai para "Desfazer" (pergunta em aberto 5 da arquitetura).
  - O VM é dono do temporizador do toast (espera injetada), não a View: deixa "Desfazer" testável com o relógio.
  - A lista usa `List` (para o deslizar nativo); a transição "anel encolhe e vira a linha" (`meal-<id>`) não foi feita (ver 1a-14).
- **Débitos criados:** nenhum novo. O aviso de armazenamento temporário só aparece no Hoje (não na câmera nem no Prato).
- **Pendências:** ligar Hoje ao roteador e à pílula da câmera (1a-14). Próxima: 1a-14.

## 2026-12-07 — Fatia 1a / Tarefa 1a-14 (roteamento Câmera → Prato → Hoje)

- **Branch / PR:** `feat/app-router-camera-plate-today` · PR #22
- **O que foi feito:**
  - `AppRouter` (`@MainActor @Observable`): o app **abre na Câmera**; foto → Prato; cancelar → Câmera; confirmar → Hoje com a refeição no dia dela e o toast "Desfazer"; pílula → Hoje (sempre hoje); botão da câmera do Hoje → Câmera com o total da pílula atualizado.
  - `AppComposition`: cria uma vez os serviços reais (catálogo TACO, `SwiftDataMealRepository`, `CameraService`, `VoiceServices` com `SpeechService` + `AudioContextProvider`, ajuste "Falar resultado" lido do `UserDefaults`, `AppStore.isTemporary` para o aviso do Hoje). **A partir daqui o app fala** (voz real da 1a-12).
  - `RootView` deixou de ser a tela temporária: mostra a tela do roteador com fade. O selo DEV/QA continua (Prod sem selo) numa faixa própria no topo (`safeAreaInset`), sem cobrir a barra de nenhuma tela. A chave `root.tagline` saiu do catálogo.
  - `TodayPill` na câmera: "Hoje · 590 kcal" ou "Hoje" no dia vazio, em vidro, com rótulo do VoiceOver "Hoje, 590 calorias. Abre a lista do dia."
  - Target local `PratoUITests` + esquema `Prato-UITests` (fora do CI): percorre o fluxo em pt-BR e salva as capturas.
- **Arquivos alterados:**
  - `App/Sources/AppRouter.swift`, `App/Sources/AppComposition.swift`, `App/Sources/RootView.swift`, `App/Sources/PratoApp.swift`
  - `App/Sources/Features/Camera/CameraScreen.swift`, `App/Sources/Features/Camera/TodayPill.swift`
  - `App/Resources/Localizable.xcstrings` (`camera.todayPill*`, `camera.a11y.todayPill*`; sai `root.tagline`)
  - `project.yml` (target `PratoUITests` e esquema `Prato-UITests`), `.swiftlint.yml` (inclui `UITests`)
  - `AppTests/App/AppRouterTests.swift`, `AppTests/App/CameraPillTests.swift`, `UITests/MainFlowScreenshots.swift`
  - `docs/features/foto-prato-peso-falado/screenshots/01-camera-indisponivel.png`, `02-galeria.png`, `03-prato-resultado.png`, `04-hoje-desfazer.png`
- **Testes adicionados (critério coberto):**
  - `AppRouterTests` (5): estado inicial = câmera; pílula com o total de hoje e sem número no dia vazio; foto → Prato e cancelar → Câmera; **"Confirmar e salvar"** (tag `acceptance`: confirmar abre Hoje com a refeição e o toast); pílula abre hoje e a volta à câmera atualiza o total.
  - `CameraPillTests` (2 casos): textos pt-BR da pílula iguais ao design.
  - `LaunchConfigurationRegressionTests` (regressão da tela preta) segue passando.
  - `MainFlowScreenshots` (UI, local): Câmera indisponível → galeria → Prato com peso real (voz real falando, dica do silencioso) → Hoje com "Refeição salva." e "Desfazer". Passou no iPhone 17 (simulador, pt-BR).
- **Resultado do build/testes:** `xcodegen generate` + `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador, `CODE_SIGNING_ALLOWED=NO`): `TEST SUCCEEDED`, 152 testes em 30 suítes. `xcodebuild test -scheme Prato-UITests`: 1 teste, 0 falhas. `swiftlint lint --strict`: sem violações. Pacotes não mudaram.
- **Desvios do plano de arquitetura:**
  - `AppComposition` (não previsto) separa a criação dos serviços do roteador; o `AppRouter` só recebe as peças e é testado com fakes.
  - Target de UI test criado só para as capturas e como teste de fumaça local (a arquitetura não tinha XCUITest); não entra no CI para não pesar o pipeline e porque depende de foto na fototeca do simulador.
  - Selo DEV/QA numa faixa própria no topo em vez de sobreposto (sobreposto, cobria a miniatura do Prato e o título do Hoje).
  - **Sessão da câmera para o preview:** o `nonisolated(unsafe) let session` do `CameraService` (1a-09) não compila no Swift 6.1 do CI (Xcode 16.4) quando o main actor lê a sessão ("non-sendable type 'AVCaptureSession' … cannot exit nonisolated(unsafe) context"); passou despercebido até agora porque nada lia a sessão fora do actor. Virou um `CaptureSessionHolder: @unchecked Sendable` no mesmo arquivo, exposto como `nonisolated let sessionHolder`. Continua sendo o único ponto inseguro da câmera (débito já aceito na arquitetura, agora com outra forma). Duas execuções do CI falharam antes desta correção.
- **Débitos criados (animações que não couberam num PR pequeno):**
  - `matchedGeometryEffect` da foto (câmera → miniatura do Prato, id `plate-photo`) e do anel → linha nova do Hoje (`meal-<id>`): exigem namespace compartilhado entre telas trocadas pelo roteador e uma foto "congelada" na câmera. Hoje a troca de tela é um fade.
  - Macros "caindo" um a um com 80 ms: precisa de um `MacroTileStack` com atraso escalonado no DesignSystem.
  - Peso "voando" do sheet para a linha de peso: `matchedGeometryEffect` não atravessa a apresentação do sheet; pede uma sobreposição própria.
  - Medição de abertura < 1 s (Instruments, App Launch) só em aparelho.
- **Pendências:** checklist de áudio em aparelho (1a-12, 10 itens) e medição de abertura; VoiceOver e Dynamic Type de acessibilidade em aparelho. Com isso, a fatia 1a está com todo o código entregue.
