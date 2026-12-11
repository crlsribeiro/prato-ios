# Salvar no Apple Saúde — Desenvolvimento

> Slug: `salvar-apple-saude` · Pilar 4 (Desenvolvimento & Qualidade Contínua) · Base: [03-arquitetura.md](03-arquitetura.md) (PR #26), [02-design.md](02-design.md), [01-prd.md](01-prd.md)

Uma entrada por tarefa. Cada tarefa = uma branch = um PR (squash em `develop`). A flag `healthKitSync` continua **ligada só em Dev** e desligada em QA e Prod.

## Checklist em aparelho (fatia 2a)

O CI não assina o app (`CODE_SIGNING_ALLOWED=NO`): nada abaixo é coberto por teste automático. Fazer num iPhone com o build Dev (flag ligada), App ID `.dev` com HealthKit habilitado. Nenhum item foi validado ainda.

- [ ] **A1.** Apagar uma refeição gravada **só com permissão de escrita** (RN4) e conferir se apagar a correlação leva as amostras. Se falhar: plano B (pedir leitura dos 4 tipos; a chave `NSHealthShareUsageDescription` já existe).
- [ ] **A2.** Como a refeição aparece em Saúde > Nutrição (nome visível? horário da foto?) e em 1 app de dieta popular; corte de 80 caracteres.
- [ ] **A3.** Autorização parcial: correlação com 2 tipos aparece certa.
- [ ] **A4.** Regravar a mesma refeição (matar o app entre gravar e marcar `synced`) deixa exatamente 1 refeição no Saúde.
- [ ] **A5.** `scenePhase` durante o sheet do Saúde; o "Desfazer" começa com 5 s cheios depois do sheet; VoiceOver com 10 s.
- [ ] **A6.** `openSettingsURLString` mostra "Saúde" na página do Prato?
- [ ] **A7.** Aparelho bloqueado no fim da janela → pendente → gravada ao desbloquear e abrir.
- [ ] **B1.** Atualizar por cima de uma instalação da 1a com refeições (migração V1 → V2 real) e conferir a lista.

## 2026-12-10 — Fatia 2a / Tarefa 2a-01 (domínio e portas do Saúde no Core)

- **Branch / PR:** `feat/health-domain-and-ports` · PR #27 · CI verde (Linux + iOS) · mergeado (squash)
- **O que foi feito:** domínio do Saúde no Core, só Foundation (compila em Linux):
  - `HealthNutrient` (energy, protein, carbs, fat), `HealthWriteStatus` e `HealthAccess` (`unavailable`, `notDetermined`, `denied`, `authorized(Set)`), com `make(isAvailable:statuses:)`: indisponível vence; os 4 não determinados → `notDetermined`; nenhum autorizado → `denied`; senão o subconjunto autorizado (H3). `writableNutrients` e `isPartial`.
  - `HealthSyncState` (`pending`/`synced`/`skipped`) com `init(storedValue:)`: `nil` (refeição da 1a) ou valor desconhecido → `skipped`.
  - `HealthMealEntry.init(meal:foodNames:)`: valores = snapshot (D7), `kcal` central, `date = takenAt` (D12).
  - `HealthFoodName.make(from:limit:)`: junta com ", ", maiúscula só na primeira letra do primeiro nome (os seguintes têm só a primeira letra em minúscula), ignora nomes vazios, corta em 80 caracteres (contando `Character`, sem quebrar acento composto) com "…" e sem deixar vírgula/espaço antes do "…".
  - `HealthStoreError`, `HealthCounters` e as portas `HealthStore` (`Sendable`, `throws(HealthStoreError)`) e `HealthSyncLedger` (`@MainActor`).
- **Arquivos alterados:** `Packages/Core/Sources/Core/Health/HealthDomain.swift`, `HealthFoodName.swift`, `HealthPorts.swift`; `Packages/Core/Tests/CoreTests/Health/HealthFoodNameTests.swift`, `HealthMealEntryTests.swift`, `HealthSyncStateTests.swift`.
- **Testes adicionados (critério coberto):**
  - `HealthFoodNameTests` (10): junção "Arroz, feijão carioca, frango grelhado" (RN8, cenário "Gravação depois do Desfazer" no nível da regra); primeira maiúscula; item único; lista vazia; nomes em branco; corte em 80 com "…"; exatamente 80 não corta; corte sem vírgula antes do "…"; grafemas compostos inteiros; resto dos nomes seguintes preservado.
  - `HealthMealEntryTests` (3): snapshot 640/38/72/21 com data da foto (tag `acceptance`); refeição só foto usa o kcal central (RN8); os 4 valores presentes.
  - `HealthSyncStateTests` (11 testes, 19 casos): ida e volta dos estados; `nil`/desconhecido → `skipped`; raw estável; acesso indisponível (RN6), não determinado (RN2), negado, parcial (H3), completo, status ausente, nada gravável fora de `authorized`; contadores começam em zero.
- **Resultado do build/testes:** `swift test --package-path Packages/Core` (macOS, Swift 6.4 local): 84 testes em 13 suítes, todos passando. `swiftlint lint --strict`: sem violações. Só o Core mudou.
- **Desvios do plano de arquitetura:**
  - `HealthSyncLedger.meals(withHealthSync:)` devolve `[HealthSyncedMeal]` (struct `meal` + `changedAt`) em vez de tupla: comparável em teste e sem `large_tuple` no lint.
  - `HealthWriteStatus` + `HealthAccess.make(isAvailable:statuses:)` no Core (não previstos): a regra "todos não determinados / nenhum autorizado / subconjunto" fica testada em Linux e o adaptador só lê o status de cada tipo.
- **Débitos criados:** nenhum.
- **Pendências:** próxima: 2a-02 (entitlement, capability e textos de uso).

## 2026-12-10 — Fatia 2a / Tarefa 2a-02 (entitlement, capability e textos de uso)

- **Branch / PR:** `feat/healthkit-entitlement-usage-texts` · PR #28
- **O que foi feito:**
  - `project.yml`: `entitlements` do target `Prato` gera `App/Prato.entitlements` com `com.apple.developer.healthkit = true` (sem `healthkit.access`, sem background delivery) e `CODE_SIGN_ENTITLEMENTS` nas 3 configurações; `attributes.SystemCapabilities.com.apple.HealthKit.enabled = 1` para o signing automático.
  - `NSHealthUpdateUsageDescription` e `NSHealthShareUsageDescription` (H12) no Info.plist (en, no `project.yml`) e no `InfoPlist.xcstrings` (pt-BR igual ao design).
  - `App/Prato.entitlements` no `.gitignore` (gerado, como o `Info.plist`).
- **Arquivos alterados:** `project.yml`, `.gitignore`, `App/Resources/InfoPlist.xcstrings`, `AppTests/InfoPlistTests.swift`.
- **Testes adicionados (critério coberto):** `InfoPlistTests` (+2 testes, 4 casos): as duas chaves existem no Info.plist gerado; texto pt-BR de cada uma igual ao design (sheet do sistema do cenário "Primeiro salvamento pede a permissão"). Sem teste de entitlement: o CI não assina. `LocalizationCatalogTests` passa a cobrir as duas chaves novas (en + pt-BR).
- **Resultado do build/testes:** `xcodegen generate` + `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador, `CODE_SIGNING_ALLOWED=NO`): `TEST SUCCEEDED`, 154 testes em 30 suítes. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:** nenhum.
- **Débitos criados:** nenhum.
- **Ação manual do usuário (fora do código):** habilitar HealthKit nos App IDs `.dev`, `.qa` e produção no portal e regenerar os perfis de distribuição; publicar a URL da política de privacidade antes do TestFlight com a flag ligada.
- **Pendências:** próxima: 2a-03 (adaptador HealthKit + spike).
