# Só foto, sem peso — Desenvolvimento

> Slug: `so-foto-sem-peso` · Pilar 4 (Desenvolvimento & Qualidade Contínua) · Base: [03-arquitetura.md](03-arquitetura.md) (PR #45), [02-design.md](02-design.md) + [prototype/](prototype/) (PR #44), [01-prd.md](01-prd.md) (PR #43)

Uma entrada por tarefa. Cada tarefa = uma branch = um PR (squash em `develop`). A flag `skipWeight` (`FF_SKIP_WEIGHT`) continua **ligada só em Dev** e desligada em QA e Prod.

## PRs

| Tarefa | Branch | PR | CI | Status |
|---|---|---|---|---|
| 3a-01 | `feat/plate-skip-weight` | (este) | — | — |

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
