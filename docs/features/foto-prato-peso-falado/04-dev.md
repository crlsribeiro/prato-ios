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
