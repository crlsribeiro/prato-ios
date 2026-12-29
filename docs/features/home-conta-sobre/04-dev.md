# Home, Conta e Sobre — Desenvolvimento

> Slug: `home-conta-sobre` · Pilar 4 (Desenvolvimento & Qualidade Contínua) · Base: [01-prd.md](01-prd.md), `02-design.md` e `03-arquitetura.md`

Uma entrada por PR da quebra técnica da arquitetura. Cada PR = uma branch = um squash em `develop`, só com todos os checks verdes.

## 2026-12-28 — Fatias 1 e 2 / PR 1 (regra de cálculo)

- **Branch / PR:** `feat/goal-calculator`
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
