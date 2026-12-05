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
