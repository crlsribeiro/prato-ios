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

## Checklist em aparelho (fatias 2c e 2b)

Mesmas condições (build Dev, flag ligada). Nenhum item validado ainda.

- [ ] **C1.** Negar no sheet, salvar 2 ou 3 refeições, ligar o Prato em Ajustes do iPhone > Privacidade e Segurança > Saúde e voltar: o aviso "Mandei suas N refeições…" aparece uma vez, as refeições aparecem no app Saúde com o horário de cada foto e "Completadas ao religar" no Diagnóstico mostra N.
- [ ] **C2.** Animação do aviso (miniaturas entrando no coração, bounce, número rolando, haptic `.success`), com Reduce Motion (só fade) e com VoiceOver (anúncio uma vez, não some sozinho, fecha com "OK" ou com o gesto de escape).
- [ ] **C3.** Voltar dos Ajustes do iPhone com Ajustes do Prato aberto: o aviso aparece dentro do sheet e não fica duplicado atrás dele.
- [ ] **C4.** Ajustes do Prato nos estados reais: instalação nova ("Desligado" + "Ligar Apple Saúde" abre o sheet do sistema uma vez), negado ("Desligado" + "Abrir Ajustes do iPhone"), ligado em parte, ligado. Voltar dos Ajustes do iPhone com o sheet aberto atualiza o status sem fechar e abrir.
- [ ] **C5.** VoiceOver em Ajustes: a linha é lida como "Apple Saúde, Desligado", seguida do rodapé; o botão tem a dica "Abre os Ajustes do iPhone.".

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

- **Branch / PR:** `feat/healthkit-entitlement-usage-texts` · PR #28 · CI verde · mergeado (squash)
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

## 2026-12-10 — Fatia 2a / Tarefa 2a-03 (adaptador HealthKit + fábrica de amostras + spike)

- **Branch / PR:** `feat/healthkit-store-adapter` · PR #29 · CI verde · mergeado (squash)
- **O que foi feito:**
  - `HealthKitSampleFactory` (puro, sem tocar no store): tipo e unidade por nutriente (kcal / g); `correlation(for:nutrients:version:)` monta `HKCorrelation(.food)` só com os tipos liberados (nenhum liberado → `nil`), `start == end == takenAt`, valores negativos viram 0; os 4 metadados (`ExternalUUID`, `SyncIdentifier`, `SyncVersion`, `FoodType`) na correlação **e** em cada amostra (H2); `SyncIdentifier` estável por objeto (`prato.meal.<uuid>` e `prato.meal.<uuid>.<nutriente>`); nome vazio não entra no metadado; `deletionPredicate` por `ExternalUUID`; `HKError` → `HealthStoreError`; `HKAuthorizationStatus` → `HealthWriteStatus`.
  - `HealthKitStore` (`final class`, `@unchecked Sendable`, único `HKHealthStore` do app): `access()` lê o status de escrita dos 4 tipos; `requestAccess()` pede só escrita (nunca o tipo de correlação, nunca leitura) e relê o status, sem lançar; `save` grava a correlação numa chamada; `deleteMeal` apaga a correlação e depois cada tipo autorizado. Se o HealthKit recusar apagar o tipo de correlação, segue apagando as amostras por tipo (o resultado real é o item A1).
  - Suíte local `HealthKitIntegrationTests` (`.enabled(if:)` com `PRATO_HEALTHKIT_IT=1`), fora do CI: gravar, regravar com versão maior e apagar; apagar id inexistente.
- **Arquivos alterados:** `App/Sources/Services/Health/HealthKitSampleFactory.swift`, `HealthKitStore.swift`; `AppTests/Health/HealthKitSampleFactoryTests.swift`, `HealthKitIntegrationTests.swift`.
- **Testes adicionados (critério coberto):** `HealthKitSampleFactoryTests` (11 testes, 20 casos, no CI): correlação `.food` com 4 amostras, 640 kcal / 38 / 72 / 21 g na hora da foto (tag `acceptance`, "Gravação depois do Desfazer"); parcial grava só o subconjunto (H3); nenhum tipo → nada; 4 metadados em todos os 5 objetos (RN8, RN10); `SyncIdentifier` distinto por objeto e igual numa nova tentativa ("Nova tentativa não duplica", no nível do objeto); nome vazio fora do metadado; predicado por `ExternalUUID` (H5); tipos e unidades; mapeamento de erros e de status.
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador, `CODE_SIGNING_ALLOWED=NO`): `TEST SUCCEEDED`, 165 testes em 32 suítes (a suíte local fica desligada sem a variável). `swiftlint lint --strict`: sem violações.
- **Spike (simulador):** build assinado ad hoc (`CODE_SIGN_IDENTITY=-`, sem time) com o entitlement roda no simulador e a suíte local liga com `TEST_RUNNER_PRATO_HEALTHKIT_IT=1`; ela para em "Allow Apple Health…" porque o status é `notDetermined` e não há como aceitar o sheet do sistema sem toque humano (`simctl privacy` não tem serviço de Saúde). **A1–A5 não foram validados**: dependem de alguém abrir o app Dev, confirmar uma refeição e tocar em "Permitir" (simulador ou aparelho) e depois rodar a suíte local. Nenhum resultado de spike mudou o plano; o plano B de A1 (pedir leitura) continua pronto e não entrou.
- **Desvios do plano de arquitetura:**
  - `HealthKitStore` é `final class @unchecked Sendable` desde já (a arquitetura previa `struct` se o SDK do Xcode 16.4 marcasse `HKHealthStore` como `Sendable`): o SDK local marca, mas o do CI não é garantido; uma classe sem estado mutável compila nos dois.
  - Apagar o tipo de correlação com erro não interrompe o apagamento das amostras (só os erros dos 4 tipos sobem).
  - `writeStatus` e `storeError` na fábrica (testáveis no CI) em vez de dentro do adaptador.
- **Débitos criados:** a suíte local não confere o conteúdo no Saúde (exigiria permissão de leitura); a conferência de "1 refeição só" (A4) é visual no app Saúde.
- **Pendências:** checklist A1–A5 em aparelho/simulador com toque humano. Próxima: 2a-04 (regras de decisão).

## 2026-12-10 — Fatia 2a / Tarefa 2a-04 (regras de decisão: sincronização e toast)

- **Branch / PR:** `feat/health-sync-toast-policies` · PR #30 · CI verde · mergeado (squash)
- **O que foi feito:**
  - `HealthSyncPolicy.afterUndoWindow(access:)`: autorizado → `write(subconjunto)`; negado/indisponível → `skip`; não determinado → `keepPending` (RN2: não pede na abertura).
  - `HealthSyncPolicy.retryPlan(pending:now:maxAge:)` com `RetryPlan` (`retry: [MealRecord]`, `abandon: [UUID]`): idade contada desde que a refeição ficou pendente (`changedAt`), não desde a foto; exatamente 7 dias já abandona; mudança "no futuro" (relógio voltou) é tentada de novo.
  - `HealthToastPolicy` (RN9, RN11, RN18): `detailOnSave(access:)` devolve `.healthOff` (1ª refeição negada da sessão), `.localOnly` (acabou de negar no sheet: "Refeição salva no Prato." sem a segunda linha) ou `.none` (indisponível, autorizado, não determinado ou já avisado); `outcome(writeSucceeded:)` devolve `.inHealth` só enquanto `confirmationsShown < 3`, `.writeFailed` só na 1ª falha da sessão, senão `.silent`.
- **Arquivos alterados:** `Packages/Core/Sources/Core/Health/HealthSyncPolicy.swift`, `HealthToastPolicy.swift`; `Packages/Core/Tests/CoreTests/Health/HealthSyncPolicyTests.swift`, `HealthToastPolicyTests.swift`.
- **Testes adicionados (critério coberto):**
  - `HealthSyncPolicyTests` (5 testes, 9 casos): tabela de `afterUndoWindow` (5 acessos); limite de 7 dias exato (6d23h tenta, 7d e 8d abandonam, ordem preservada); limite configurável; plano vazio; relógio voltado.
  - `HealthToastPolicyTests` (6 testes, 18 casos): tabela de verdade da segunda linha (acesso × já avisado × acabou de negar, 9 linhas); cenários **"Permissão negada não bloqueia"** e **"Segundo salvamento negado na mesma sessão"** (tag `acceptance`); coração só nas 3 primeiras (0, 1, 2 → coração; 3, 10 → silêncio) e **"Gravações seguintes são silenciosas"**; falha uma vez por sessão.
- **Resultado do build/testes:** `swift test --package-path Packages/Core`: 95 testes em 15 suítes, todos passando. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:**
  - `HealthToastPolicy.Detail` ganhou `.localOnly` (além de `.none` e `.healthOff`): o design pede "Refeição salva no Prato." sem segunda linha quando o usuário acabou de negar, que é diferente do toast normal.
  - `retryPlan` recebe `[HealthSyncedMeal]` e devolve `RetryPlan` (struct) em vez de tuplas: o coordenador precisa da refeição inteira para montar a entrada do Saúde.
- **Débitos criados:** nenhum.
- **Pendências:** próxima: 2a-05 (`SchemaV2` + ledger).

## 2026-12-10 — Fatia 2a / Tarefa 2a-05 (`SchemaV2`, migração e ledger)

- **Branch / PR:** `feat/schema-v2-health-sync-ledger` · PR #31 · CI verde · mergeado (squash)
- **O que foi feito:**
  - `SchemaV2` (2.0.0): cópia da V1 com dois atributos opcionais em `MealEntity` (`healthSyncRaw: String?`, `healthSyncChangedAt: Date?`); `MealItemEntity` idêntica. `PratoMigrationPlan` com `[SchemaV1, SchemaV2]` e um estágio `.lightweight(V1 → V2)`. Os `typealias` `MealEntity`/`MealItemEntity` passam a apontar para a V2.
  - `PersistenceController` abre o store com a V2 + plano; novo `makeContainer(url:)` (store num arquivo dado, usado pelo teste de migração).
  - `SwiftDataMealRepository` implementa `HealthSyncLedger`: `healthSync(for:)` (`nil` = refeição não existe; `nil` no campo = `skipped`), `setHealthSync(_:for:at:)` (refeição inexistente: nada acontece), `meals(withHealthSync:)` (só estados explícitos, mais antiga mudança primeiro). Salvar de novo a refeição mantém o estado; apagar apaga o estado junto. Erros viram `AppError.storageFailed`, como no resto do repositório.
- **Arquivos alterados:** `App/Sources/Services/Persistence/SchemaV2.swift` (novo), `SchemaV1.swift` (só saíram os `typealias` e o plano, que foram para a V2), `PersistenceController.swift`, `SwiftDataMealRepository.swift`; `AppTests/Persistence/SchemaMigrationTests.swift`, `HealthSyncLedgerTests.swift`, `SwiftDataMealRepositoryTests.swift`.
- **Testes adicionados (critério coberto):**
  - `SchemaMigrationTests` (2): store **em disco** (pasta temporária) criado só com a V1, uma refeição com 2 itens e miniatura, reaberto com V2 + plano → refeição, itens e miniatura intactos e estado lido como `skipped` (`healthSyncRaw == nil`) — base automática de B1; forma do plano (1.0.0 → 2.0.0, 1 estágio).
  - `HealthSyncLedgerTests` (7): ida e volta do estado; refeição salva sem estado = `skipped`; id inexistente = `nil` e `set` sem efeito; `meals(withHealthSync:)` ordenado pela mudança e filtrado pelo estado; `skipped` só explícito (refeições da 1a ficam de fora, pergunta em aberto 2); salvar de novo mantém o estado; apagar apaga o estado.
  - `SwiftDataMealRepositoryTests`: teste de versão atualizado (V1 = 1.0.0, V2 = 2.0.0 com 2 modelos). Os 11 testes existentes seguem verdes.
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador, `CODE_SIGNING_ALLOWED=NO`): `TEST SUCCEEDED`, 176 testes em 34 suítes. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:**
  - `SchemaV1.swift` mudou um pouco: os `typealias` e o `PratoMigrationPlan` saíram de lá para o `SchemaV2.swift` (as classes da V1 continuam idênticas).
  - `meals(withHealthSync: .skipped)` não lista refeições da 1a (`nil`): é o default da pergunta em aberto 2 (refeições da 1a nunca vão ao Saúde), e evita que a 2c complete refeições antigas.
- **Débitos criados:** nenhum novo (a janela entre `save` e `pending` já estava aceita na arquitetura).
- **Pendências:** B1 (migração real em aparelho com dados da 1a). Próxima: 2a-06.

## 2026-12-10 — Fatia 2a / Tarefa 2a-06 (`HealthSyncCoordinator` + `HealthSyncPreferences`)

- **Branch / PR:** `feat/health-sync-coordinator` · PR #32 · CI verde · mergeado (squash)
- **O que foi feito:**
  - `HealthSyncCoordinator` (`@MainActor @Observable`), só ordena os passos; as regras são do Core:
    - `mealConfirmed(_:)`: marca `pending` (a refeição nunca espera o Saúde, RN5), põe o id em voo e devolve `.ready(detail)` (texto do toast pelo `HealthToastPolicy`) ou `.needsPermission` (nunca respondido).
    - `requestPermission()`: chama o sheet do sistema (só nesse caso, RN2/RN3); conta concedida/negada; negou agora → `.localOnly` e a sessão conta como avisada.
    - `mealUndone(id:)`, `undoWindowInterrupted(mealID:)` (app foi para o fundo durante a contagem, H9: a refeição fica `pending`).
    - `undoWindowClosed(for:)`: relê o acesso; `write` grava com versão = ms do instante (H4) e marca `synced`; `skip` marca `skipped`; `keepPending` não faz nada. Falha → continua `pending`, contador de falhas, `.writeFailed` 1x por sessão. Refeição apagada durante a gravação → `deleteMeal` na hora (corrida 2).
    - `healthConfirmationShown()`: só corações vistos contam para as 3 primeiras (lacuna 6 do design). `lastAccess` (último acesso conhecido) para a tela decidir se mostra "Gravando".
  - `HealthSyncPreferences` (`UserDefaults`, chaves `health.*`): contadores da RN19 e `confirmationsShown` (para em 3).
  - Fakes de teste: `FakeHealthStore` (respostas programáveis, registro de chamadas e **substituição por versão**, como o `SyncIdentifier`), `HealthTestRig`, e o `InMemoryMealRepository` passou a ser também `HealthSyncLedger`.
- **Arquivos alterados:** `App/Sources/Services/Health/HealthSyncCoordinator.swift`, `HealthSyncPreferences.swift`; `AppTests/Health/HealthSyncCoordinatorTests.swift`, `HealthSyncPreferencesTests.swift`; `AppTests/Support/HealthFakes.swift` (novo), `PlateFakes.swift`.
- **Testes adicionados (critério coberto):** `HealthSyncCoordinatorTests` (15, tag `acceptance` nos cenários): **"Primeiro salvamento pede a permissão"** (pede 1x, só se não determinado; 2ª refeição não pede); **"Gravação depois do Desfazer"** (640/38/72/21, data 12:47, "Arroz, feijão carioca, frango grelhado", versão = instante, `synced`, contador); **"Gravações seguintes são silenciosas"** (4ª sem coração) e coração não visto não conta; **"Desfazer não grava nada"**; **"Permissão negada não bloqueia"** (sem pedido, `.healthOff` 1x, `skipped`); negou agora (`.localOnly`, sessão avisada); **"Saúde indisponível"**; **"Falha ao gravar com permissão"** (`pending`, falha 1x por sessão); parcial grava só o subconjunto; não determinado no fim da janela fica `pending` sem pedir; apagar durante a gravação → `deleteMeal`; em voo do confirmar ao fim da janela; último acesso; janela interrompida. `HealthSyncPreferencesTests` (4): zero no início, contadores persistem, coração para em 3, chaves `health.*`.
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador): `TEST SUCCEEDED`, 195 testes em 36 suítes. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:**
  - O pedido de permissão saiu de dentro do `mealConfirmed` para `requestPermission()`: quem mostra "Pedindo acesso…" e espera os 600 ms é o `TodayViewModel` (dono do relógio e do cancelamento por "Desfazer"); assim "desfazer antes do sheet" cancela a `Task` do VM e o sheet nunca aparece (corrida 3).
  - `SaveStart` = `.ready(detail) | .needsPermission` (em vez de `.askedNow(granted:)`); `undoWindowInterrupted(mealID:)` e `lastAccess` não estavam no contrato.
  - `HealthSyncPreferences` é `@MainActor final class` (só a main usa).
- **Nota sobre a 2a-05 (PR #31):** o SonarCloud reprovou por 20,9% de duplicação: o `SchemaV2` é, por regra do SwiftData, uma cópia congelada da V1. Criei `.sonarcloud.properties` com `sonar.cpd.exclusions=App/Sources/Services/Persistence/SchemaV*.swift` (1ª tentativa de correção de CI da 2a-05).
- **Débitos criados:** nenhum.
- **Pendências:** próxima: 2a-07 (DesignSystem do toast).

## 2026-12-10 — Fatia 2a / Tarefa 2a-07 (DesignSystem: fases do toast e `healthHeart`)

- **Branch / PR:** `feat/design-system-toast-leading` · PR #33 · CI verde · mergeado (squash)
- **O que foi feito:**
  - `ToastLeading` (puro, testado em Linux): `.waiting(duration:)` (anel cheio parado, mostra 5 ou 10), `.countdown(UndoCountdown)` e `.symbol(name:tint:effect:)`; `ToastTint` (só tokens da paleta) e `ToastSymbolEffect` (`.none`/`.pulse`/`.bounce`, desligados com Reduce Motion).
  - `UndoToast` evoluído: novo `init(message:detail:leading:actions:)` com até 2 `ToastAction` à direita ("Ajustes", "Desfazer" ou nenhuma); o `init` antigo (`undoTitleKey:countdown:onUndo:`) continua e monta o anel + "Desfazer" (nenhuma tela quebrou). Anel → coração no mesmo lugar (`matchedGeometryEffect`, id `toast-leading`, mola 0,35 s; fade 0,2 s com Reduce Motion); coração com `pulse` (gravando) ou um `bounce` ao aparecer; em tamanhos de acessibilidade vira coluna (ações embaixo, largura total) e o texto nunca trunca. Ícone oculto do VoiceOver; texto como um elemento só.
  - Token `PratoColor.healthHeart` / `PratoPalette.healthHeart` = `0xFF375F` (só ícone).
  - `#Preview` das 5 fases e das mesmas em Dynamic Type XXXL.
- **Arquivos alterados:** `Packages/DesignSystem/Sources/DesignSystem/Components/ToastLeading.swift` (novo), `UndoToast.swift`, `PratoPalette.swift`, `PratoColor.swift`; `Packages/DesignSystem/Tests/DesignSystemTests/Components/ToastLeadingTests.swift`, `PaletteAccessibilityTests.swift`.
- **Testes adicionados (critério coberto):** `ToastLeadingTests` (7 testes, 16 casos): esperando = anel cheio e parado (RN7, base de "Primeiro salvamento pede a permissão"); 10 s com VoiceOver; contando segue o `UndoCountdown`; símbolo sem anel; Reduce Motion desliga pulse/bounce; cada tinta é um token; contraste de ícone ≥ 3:1 sobre `surfaceRaised`. `PaletteAccessibilityTests`: `healthHeart` ≥ 3:1 sobre `background`, `surface` e `surfaceRaised`.
- **Resultado do build/testes:** `swift test --package-path Packages/DesignSystem`: 50 testes em 10 suítes. `xcodebuild test -scheme Prato-Dev`: `TEST SUCCEEDED`, 195 testes em 36 suítes. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:**
  - `ToastLeading.waiting(duration:)` em vez de `.waiting` sem valor: com VoiceOver o anel parado mostra 10.
  - Tintas por token (`ToastTint`) em vez de `Color` no enum: mantém a parte testável sem SwiftUI (Linux).
- **Débitos criados:** a transição anel → coração só foi vista em `#Preview`; conferir no aparelho junto com A5.
- **Pendências:** próxima: 2a-08 (fases do toast no Hoje).

## 2026-12-10 — Fatia 2a / Tarefa 2a-08 (Hoje: fases do toast de salvar)

- **Branch / PR:** `feat/today-health-save-toast` · PR #34 · CI verde · mergeado (squash)
- **O que foi feito:**
  - `SaveToastPhase` (esperando → contando → gravando → no Saúde / falhou / "Ajustes" por 3 s) e `SaveToastContent` (fase → chaves do String Catalog, anel ou ícone, "Desfazer"/"Ajustes"). O `TodayViewModel` guarda `toast: SaveToast?` (refeição + fase); `undo` continua existindo (computado) para o que já usava a forma da 1a.
  - `TodayViewModel` recebe o coordenador **opcional** (`nil` = fluxo exato da 1a, RN1) e `voiceOverRunning`. Com coordenador: confirmar → `mealConfirmed`; se nunca respondido, toast "Pedindo acesso ao Apple Saúde…" com anel cheio parado, 600 ms, sheet, e só então o contador nasce com 5 s cheios (RN7). Desfazer antes do sheet cancela a `Task` e o pedido nunca acontece. Fim da janela → "Gravando" (só se há escrita liberada; no máximo 1 s) → "No Apple Saúde" 1,5 s com haptic `.impact(.light)` (contado como visto) / "Falhou" 4 s (sem limite com VoiceOver; toque fecha) / some. Negado na 1ª refeição da sessão: "Refeição salva no Prato." + "O Apple Saúde está desligado para o Prato." + "Ajustes" (abre `openSettingsURLString`), que fica mais 3 s depois da janela. App em `.background` durante a contagem encerra a janela sem gravar (fica `pending`). Janela de 10 s com VoiceOver (premissa do design), só com o coordenador.
  - `TodayScreen`: `SaveToastView` no lugar do `UndoToast` fixo; haptic leve; `scenePhase` → `appMovedToBackground`; reserva sob a lista acompanha a altura real do toast (`onGeometryChange`); anúncios do VoiceOver ("Refeição salva. Desfazer disponível por N segundos." e "Refeição gravada no Apple Saúde." com prioridade baixa).
  - Temporizadores de esconder usam o relógio injetado (`dismissToastIfDue`), como o "Desfazer" da 1a: testáveis sem esperar.
  - String Catalog (en + pt-BR): `today.savedLocalOnly`, `today.health.asking`, `today.health.saved`, `today.healthOff`, `today.settingsLink`, `today.healthWriteFailed`, `today.a11y.undoAvailable %lld`, `today.a11y.healthSaved`.
- **Arquivos alterados:** `App/Sources/Features/Today/SaveToastPhase.swift`, `SaveToastView.swift`, `TodayViewModel+HealthToast.swift` (novos), `TodayViewModel.swift`, `TodayScreen.swift`; `App/Resources/Localizable.xcstrings`; `AppTests/Today/TodayHealthToastTests.swift`, `SaveToastContentTests.swift`, `TodayStringsTests.swift`; `AppTests/Support/HealthFakes.swift`.
- **Testes adicionados (critério coberto):** `TodayHealthToastTests` (9, tag `acceptance` nos cenários): **"Primeiro salvamento pede a permissão"** (durante o sheet o toast está em "esperando"; o contador nasce depois, com 5 s cheios, mesmo com 8 s de sheet); **"Gravação depois do Desfazer"** (coração, haptic, contado como visto, some depois de 1,5 s); **"Gravações seguintes são silenciosas"**; **"Permissão negada não bloqueia"** + **"Segundo salvamento negado na mesma sessão"**; **"Falha ao gravar com permissão"**; ida ao fundo encerra a janela sem gravar; desfazer antes do sheet cancela o pedido; 10 s com VoiceOver; **"Flag desligada"** (fases da 1a, nada no Saúde). `SaveToastContentTests` (2 testes, 9 casos): textos, ações e ícone de cada fase. `TodayStringsTests`: 7 chaves novas + anúncio com 5 e 10 s em pt-BR. Repetido 5x seguidas sem falha intermitente.
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador): `TEST SUCCEEDED`, 207 testes em 38 suítes. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura e do design:**
  - Fase extra `healthOffSettings` (o design descreve "Desfazer vira Ajustes por mais 3 s", sem nome de fase).
  - A fase "Gravando" só aparece quando o último acesso conhecido tem escrita; negado/indisponível somem direto (evita um coração piscando sem gravar nada).
  - O `TodayViewModel` foi dividido em dois arquivos (lista e toast do Saúde) para respeitar o limite de tamanho do lint.
  - A `matchedGeometryEffect` "refeição voa para o topo" segue como débito da 1a.
- **CI (1 correção):** o Swift 6.1 do CI não compilou `let countdown = try #require(countdown(of:))` (variável local com o mesmo nome da função auxiliar; o Swift 6.4 local aceita). Renomeada para `started`. O SonarCloud apontou 20 closures vazias (`{}` no `#Preview` e `{ _ in }` nos testes): trocadas por funções nomeadas com comentário.
- **Débitos criados:** nenhum novo. A5 (sheet real + `scenePhase` + VoiceOver 10 s) só em aparelho.
- **Pendências:** próxima: 2a-09 (apagar).

## 2026-12-10 — Fatia 2a / Tarefa 2a-09 (Hoje: apagar no Saúde)

- **Branch / PR:** `feat/health-delete-sync` · PR #35 · CI verde · mergeado (squash)
- **O que foi feito:**
  - Coordenador: `healthState(of:)` (lido antes de apagar), `deletionMentionsHealth(mealID:)` (`synced` ou `pending`), `mealDeleted(id:previousState:)` → `.done` / `.keptInHealth`. `synced` → `deleteMeal`; `pending` dentro da janela → nada (nunca chegou ao Saúde); `pending` fora da janela → apaga também (pode ter sido gravada antes de o app fechar); `skipped`/sem estado → nada. Falha temporária → fila; sem permissão ou indisponível → `.keptInHealth`, nada na fila. Contador `deleted`.
  - `HealthSyncPreferences`: fila `health.pendingDeletions` (UUIDs, sem duplicatas).
  - `TodayViewModel`: `deletionMentionsHealth` (sempre `false` com a flag desligada); `confirmDelete` apaga no Prato primeiro (sempre, RN14) e depois chama o Saúde numa `Task` (`deleteFlow`); `.keptInHealth` → toast "Apagada no Prato." / "No Apple Saúde ela continua; apague por lá." com `heart.slash`, 4 s (sem limite com VoiceOver).
  - `TodayScreen`: `confirmationDialog` ganha `message:` só quando a refeição está no Saúde ou a caminho ("Ela também sai do Apple Saúde."); o título `today.delete.title` não mudou.
  - String Catalog: `today.delete.healthMessage`, `today.deleted.healthKept.title`, `today.deleted.healthKept.body` (en + pt-BR).
- **Arquivos alterados:** `App/Sources/Services/Health/HealthSyncCoordinator.swift`, `HealthSyncPreferences.swift`; `App/Sources/Features/Today/TodayViewModel.swift`, `TodayViewModel+HealthToast.swift`, `SaveToastPhase.swift`, `TodayScreen.swift`; `App/Resources/Localizable.xcstrings`; `AppTests/Health/HealthSyncCoordinatorDeleteTests.swift`, `AppTests/Today/TodayHealthDeleteTests.swift`, `TodayStringsTests.swift`.
- **Testes adicionados (critério coberto):** `HealthSyncCoordinatorDeleteTests` (8): **"Apagar uma refeição sincronizada"** (mensagem + `deleteMeal(id)`, contador); **"Apagar uma refeição que não foi para o Saúde"** (sem mensagem, sem chamada); refeição da 1a sem mensagem; **"Apagar depois de desligar o Saúde"** (`notAuthorized` → `.keptInHealth`, fila vazia); falha temporária → id na fila; `pending` na janela não chama o Saúde; `pending` fora da janela apaga; fila sem duplicatas e persistente. `TodayHealthDeleteTests` (4, tag `acceptance`): os três cenários de apagar no nível do VM (diálogo, lista, toast "Apagada no Prato." que some em 4 s) e **"Flag desligada"** (diálogo sem Saúde, nenhuma chamada). `TodayStringsTests`: 3 chaves novas.
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador): `TEST SUCCEEDED`, 219 testes em 40 suítes. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:**
  - `pending` fora da janela também apaga no Saúde (a arquitetura só citava `synced`): cobre o caso "gravou, o app morreu antes de marcar `synced`" sem custo (apagar o que não existe não é erro).
  - `unavailable` ao apagar vira `.keptInHealth` (mesmo toast de sem permissão), em vez de ir para a fila: é uma restrição do aparelho, não uma falha temporária.
- **Débitos criados:** nenhum.
- **Pendências:** A1 em aparelho (apagar só com escrita). Próxima: 2a-10.

## 2026-12-10 — Fatia 2a / Tarefa 2a-10 (repetição na abertura + Diagnóstico + ligação no app)

- **Branch / PR:** `feat/health-retry-on-activation-diagnostics` · PR #36 · CI verde · mergeado (squash)
- **O que foi feito:**
  - Coordenador: `appBecameActive()` (serializado) relê o acesso, abandona pendentes com 7 dias ou mais (`skipped`), grava as outras em série com versão nova (nunca as que estão em voo), marca `skipped` se o acesso agora é negado/indisponível, não pede nada se não determinado (RN2) e drena a fila de apagar (apagou ou foi recusado → sai; falha temporária → fica). Sem toast. `diagnostics()` = contadores + "Pendentes agora".
  - `HealthActivation.shouldRun(from:to:)`: só `.background → .active` dispara; `.inactive → .active` (sheet do Saúde) não. `RootView` roda a rotina uma vez na partida (`.task`) e em cada volta do fundo.
  - `AppComposition`: cria o `HealthSyncCoordinator` só com `FeatureFlags.healthKitSync` (Dev: ligado; QA e Prod: desligado), com `HealthKitStore`, o `SwiftDataMealRepository` como ledger, `UserDefaults.standard` e os nomes dos alimentos do String Catalog (como nos chips); passa `UIAccessibility.isVoiceOverRunning` ao `TodayViewModel`.
  - `DiagnosticsSection` em Ajustes (só Dev/QA **e** com o Saúde ligado): 7 linhas `LabeledContent` com números `.monospacedDigit()` e o rodapé "Contadores só deste iPhone. Nada é enviado.".
  - String Catalog: `settings.diagnostics*` (9 chaves, en + pt-BR).
- **Arquivos alterados:** `App/Sources/Services/Health/HealthSyncCoordinator.swift`, `HealthActivation.swift` (novo); `App/Sources/Features/Settings/DiagnosticsSection.swift` (novo), `SettingsSheet.swift`; `App/Sources/RootView.swift`, `AppComposition.swift`; `App/Sources/Features/Today/TodayScreen.swift`; `App/Resources/Localizable.xcstrings`; `AppTests/Health/HealthSyncActivationTests.swift`, `HealthWiringTests.swift`.
- **Testes adicionados (critério coberto):** `HealthSyncActivationTests` (9, tag `acceptance` nos cenários): **"App fechado durante o Desfazer"** (gravada 1x na abertura seguinte, sem toast; 2ª ativação não regrava); **"Nova tentativa não duplica"** (gravação parcial anterior com versão 1 é substituída: 1 refeição, 4 valores, versão maior); pendente de 8 dias → `skipped`; pendente + não determinado → nada pedido; pendente + negado → `skipped`; refeição em voo é ignorada; fila de apagar drena (ok/recusado saem, falha temporária fica); regra do `scenePhase`; Diagnóstico reflete gravação ok, falha e pendentes. `HealthWiringTests` (5 testes, 15 casos): **"Flag desligada"** (sem coordenador), flag ligada cria; Diagnóstico só Dev/QA com o Saúde ligado; nomes do catálogo na ordem, desconhecido fora; textos pt-BR do Diagnóstico.
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador): `TEST SUCCEEDED`, 233 testes em 42 suítes. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:**
  - O nome gravado no Saúde usa os nomes **dos chips** ("Arroz, feijão, frango grelhado"), não "feijão carioca" como no exemplo do PRD: o design manda usar os nomes "como aparecem nos chips".
  - `makeHealthCoordinator(enabled:ledger:defaults:catalog:)` e `foodNames(for:catalog:bundle:)` estáticos no `AppComposition` (testáveis sem montar câmera e voz).
  - Diagnóstico exige também o Saúde ligado (protótipo: `flagOn && showsDiagnostics`).
- **Ajuste de qualidade:** o SonarCloud dos PRs #34 e #35 apontou o parâmetro sem uso em `instantSleep` dos testes; renomeado para `_` aqui.
- **Débitos criados:** o contador "Completadas ao religar" fica em 0 até a fatia 2c (é ela que completa refeições ao religar). O Diagnóstico lê os números ao abrir Ajustes (não atualiza com o sheet aberto).
- **Pendências:** checklist A1–A7 e B1 em aparelho antes de ligar a flag em QA; fatias 2c e 2b.

### Estado da fatia 2a ao fim da 2a-10

- Tarefas 2a-01 a 2a-10 entregues (PRs #27 a #36, squash em `develop`).
- `healthKitSync`: ligada só em Dev; **desligada em QA e Prod** (sem mudança).
- Checklist de aparelho: A1–A7 e B1 **ainda não validados** (o spike da 2a-03 parou no toque humano "Permitir"). Ligar a flag em QA depende de A1–A5 e B1.
- Passos manuais do usuário: capability HealthKit nos App IDs (Dev/QA/Prod) e URL da política de privacidade (H7) antes do TestFlight.

## 2026-12-10 — Fatia 2c / Tarefa 2c-01 (regra de completar a semana ao religar)

- **Branch / PR:** `feat/health-backfill-policy` · PR #37 · CI verde · mergeado (squash)
- **O que foi feito:** `HealthBackfillPolicy` no Core (puro, Linux):
  - `shouldBackfill(lastKnown:current:)`: só **negado → alguma escrita liberada** (completo ou parcial) completa a semana. `nil` (nunca registrado), não determinado, indisponível ou já ligado não completam nada.
  - `windowStart(now:calendar:)` e `candidates(skipped:now:calendar:)`: refeições `skipped` com a foto a partir da meia-noite local de 6 dias antes de hoje (7 dias de calendário, hoje incluído), a foto mais antiga primeiro.
  - `HealthAccess.storedValue` / `init?(storedValue:)`: texto estável para guardar o último acesso conhecido entre aberturas (`denied`, `notDetermined`, `unavailable`, `authorized:energy,fat`...); valor ausente ou desconhecido = `nil`.
- **Arquivos alterados:** `Packages/Core/Sources/Core/Health/HealthBackfillPolicy.swift` (novo); `Packages/Core/Tests/CoreTests/Health/HealthBackfillPolicyTests.swift` (novo); este documento.
- **Testes adicionados (critério coberto):** `HealthBackfillPolicyTests` (8 testes, 29 casos): tabela de transições (11 linhas: `nil`/não determinado/negado/parcial/ligado/indisponível × atual); **"Religar o Saúde completa a semana"** no nível da regra (5 refeições nos 7 dias + 2 antes → 5, ordem pela foto, tag `acceptance`); **"Religar sem nada para completar"** (nada na semana → vazio); borda da meia-noite em São Paulo (00:00 entra, 23:59:59 da véspera fica fora); a borda segue o fuso local e não o UTC; ida e volta do valor guardado; valores estáveis; valores desconhecidos.
- **Resultado do build/testes:** `swift test --package-path Packages/Core` (macOS): 103 testes em 16 suítes, todos passando. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura:**
  - A arquitetura citava também "não determinado depois de negar" como gatilho. Ficou de fora: o status de escrita do HealthKit não volta para "não determinado" depois de uma resposta (só com "Redefinir Localização e Privacidade", que zera tudo), e completar refeições sem uma negação registrada surpreenderia. Indisponível → ligado também não completa (RN16 fala só de negada → autorizada).
  - `windowStart` público (não previsto): a borda vira teste próprio.
- **Débitos criados:** nenhum.
- **Pendências:** próxima: 2c-02 (completar no `appBecameActive` + aviso).

## 2026-12-10 — Fatia 2c / Tarefa 2c-02 (completar a semana ao voltar + aviso "Mandei suas N refeições")

- **Branch / PR:** `feat/health-backfill-on-return` · PR #38 · CI verde · mergeado (squash)
- **O que foi feito:**
  - Coordenador: todo acesso lido (confirmar, sheet, fim da janela, abertura) passa por `remember(_:)`, que guarda o último acesso em `health.lastKnownAccess` e, se a regra `HealthBackfillPolicy.shouldBackfill` vir negado → ligado, marca `health.backfillDue` (persistido: se um salvamento perceber a mudança antes, a abertura seguinte ainda completa). `appBecameActive()` repete as pendentes como antes e, com `backfillDue` e escrita liberada, grava em série as `skipped` da semana (nunca as em voo), com versão nova (RN10/H4) e só os tipos liberados (H3). Cada sucesso vira `synced` e soma em "Completadas ao religar"; cada falha vira `pending` e segue a RN11 em silêncio. Com pelo menos 1 sucesso, publica `backfillNotice` (refeições enviadas, foto mais recente primeiro); com 0, nada aparece. `dismissBackfillNotice()` fecha; o mesmo religamento não avisa de novo.
  - `HealthBackfillBanner` (novo, `Features/Health/`): cartão de vidro com até 5 miniaturas em leque (a 5ª vira "+N" quando há mais), `heart.fill` em `healthHeart` com bounce a cada miniatura que entra nele, número do título rolando com `numericText`, haptic `.success` no fim, "OK", arrastar para cima ou gesto de escape fecham. Some em 6 s, menos com VoiceOver (anúncio uma vez, rótulo único "…, com o horário de cada foto.", miniaturas ocultas). Reduce Motion: sem voo, sem bounce, número final direto, fade de 0,2 s. Tamanhos de acessibilidade: sem miniaturas, texto sem truncar. `HealthBackfillBannerModel` guarda a parte testável (miniaturas, "+N", número que rola, textos, 6 s).
  - Onde aparece: `RootView` sobrepõe o aviso no topo da tela ativa (Câmera, Prato, Hoje); com Ajustes aberto, o próprio `SettingsSheet` mostra o aviso (`isSettingsOpen` no coordenador evita aviso duplicado atrás do sheet).
  - String Catalog (en + pt-BR): `health.backfill.title %lld` e `health.backfill.a11y %lld` com plural (one/other); `health.backfill.body.one` / `.many`.
  - `LocalizationCatalogTests` passou a entender entradas com plural (exige as formas one e other em en e pt-BR).
- **Arquivos alterados:** `App/Sources/Services/Health/HealthSyncCoordinator.swift`, `HealthSyncPreferences.swift`; `App/Sources/Features/Health/HealthBackfillBanner.swift` (novo); `App/Sources/RootView.swift`; `App/Sources/Features/Settings/SettingsSheet.swift`; `App/Resources/Localizable.xcstrings`; `AppTests/Health/HealthSyncBackfillTests.swift`, `HealthBackfillBannerTests.swift` (novos); `AppTests/Support/HealthFakes.swift`; `AppTests/LocalizationCatalogTests.swift`; este documento.
- **Testes adicionados (critério coberto):**
  - `HealthSyncBackfillTests` (10, tag `acceptance` nos cenários): **"Religar o Saúde completa a semana"** (5 gravadas com o horário de cada foto, 2 antigas continuam `skipped`, aviso com 5, contador 5; a mudança é percebida depois de reabrir o app); aviso só uma vez (fechado, a ativação seguinte não grava nem avisa); **"Religar sem nada para completar"** (nenhum aviso, nada gravado); erro parcial (aviso conta só as que chegaram, a que falhou fica `pending` e é gravada em silêncio na volta seguinte); erro total (sem aviso, todas `pending`); ligado em parte (grava só os tipos liberados); negou no sheet e ligou depois; mudança vista primeiro por um salvamento; nunca pedido → nada completa; Diagnóstico "Completadas ao religar" deixa de ficar em 0.
  - `HealthBackfillBannerTests` (7 testes, 14 casos): até 5 miniaturas e "+N"; miniatura com a foto de cada refeição; número que rola (nunca 0) e termina em N; 1 refeição não rola; some em 6 s menos com VoiceOver; textos pt-BR com plural (1 e 5) do título e do rótulo do VoiceOver; segunda linha por chave (uma/várias).
  - `LocalizationCatalogTests`: +1 (formas de plural completas).
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador, `CODE_SIGNING_ALLOWED=NO`): `TEST SUCCEEDED`, 251 testes em 44 suítes. `swift test --package-path Packages/Core`: 103 testes. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura e do design:**
  - `appBecameActive()` continua sem retorno; o aviso é estado observável do coordenador (`backfillNotice`), não um `BackfillResult?` devolvido: quem mostra é o `RootView`/`SettingsSheet`, que já observam o coordenador.
  - `health.backfill.body %lld` virou duas chaves (`health.backfill.body.one` / `.many`): o Xcode local (27) recusa plural em que nenhuma forma usa o número. Mesmo texto do design.
  - Chave nova `health.backfill.a11y %lld` (o design só descrevia o rótulo do VoiceOver).
  - Em Ajustes o aviso aparece por cima do topo do `Form` (como nas outras telas), não como uma `Section`: mantém um componente só e a mesma animação.
  - O número rola a partir de 1 (e não de 0): em pt-BR a forma "one" cobre 0 e 1, e "Mandei sua refeição" com 0 seria falso.
  - Ordem do aviso: foto mais recente primeiro (as miniaturas mais reconhecíveis ficam visíveis quando há mais de 5).
- **Débitos criados:** a animação (miniaturas entrando no coração, bounce, haptic) só foi vista em `#Preview`; conferir em aparelho (C2).
- **Pendências:** C1–C3 do checklist em aparelho. Fatia 2c completa no código; próxima: 2b-01.

## 2026-12-10 — Fatia 2b / Tarefa 2b-01 (status do Saúde em Ajustes)

- **Branch / PR:** `feat/health-status-in-settings` · PR #39 · CI verde · mergeado (squash)
- **O que foi feito:**
  - `HealthStatus` (Ligado, Ligado em parte, Desligado, Ainda não pedido, Não disponível) e `HealthStatusModel` (ícone, tinta, status, rodapé, botão e linha de pendentes), puros e testados.
  - `HealthStatusSection` em Ajustes, entre "Falar resultado" e "Sobre os valores", só com a flag ligada (RN1): linha única para o VoiceOver ("Apple Saúde, Desligado"), "Ligado" em `accent`, coração rosa só quando algo vai ao Saúde (o estado nunca é só cor: ícone `heart.fill` / `heart` / `heart.slash` + texto); "Abrir Ajustes do iPhone" (negado e parcial, com dica do VoiceOver) e "Ligar Apple Saúde" (não determinado, desabilitado enquanto o sheet está aberto); rodapé por estado + "N refeições esperando para ir ao Apple Saúde." quando há pendentes; skeleton enquanto o status é lido. O status é relido ao abrir Ajustes e quando o app volta a ficar ativo (voltando dos Ajustes do iPhone).
  - Coordenador: `settingsStatus()` (lê o acesso sem UI, passa pelo `remember` da 2c e conta pendentes) e `turnOnFromSettings()` (sheet do sistema só se nunca respondido, RN2/RN3; contadores de concedida/negada; ligou → grava na hora as pendentes, como uma abertura).
  - `HealthStatusContent` separado do estado, para os `#Preview` dos 5 estados + "com pendentes", "carregando" e Dynamic Type XXXL.
  - String Catalog (en + pt-BR): `settings.health`, `.on`, `.partial`, `.off`, `.unavailable`, `.onFooter`, `.partialFooter`, `.offFooter`, `.notAskedFooter`, `.unavailableBody`, `.openSettings`, `.openSettings.hint`, `.turnOn` e `settings.health.pending %lld` (plural).
- **Arquivos alterados:** `App/Sources/Features/Settings/HealthStatusSection.swift` (novo), `SettingsSheet.swift`; `App/Sources/Services/Health/HealthSyncCoordinator.swift`; `App/Resources/Localizable.xcstrings`; `AppTests/Settings/HealthStatusSectionTests.swift` (novo); este documento.
- **Testes adicionados (critério coberto):** `HealthStatusSectionTests` (12 testes, 36 casos): tabela dos 5 estados (ícone, status, rodapé, botão); cores só com o Saúde ligado; linha de pendentes só quando ligado; **"Status em Ajustes"** (negado → "Desligado" + "Abrir Ajustes do iPhone", tag `acceptance`); pendentes contados na hora; "Ligar Apple Saúde" pede uma vez só (2º toque não pede, RN3) e conta a concedida; ligou em Ajustes → pendente gravada na hora; negou no sheet de Ajustes → "Desligado", contado, sem novo pedido; já respondido/indisponível nunca abre o sheet; **"Flag desligada"** (seção não existe, tag `acceptance`); textos pt-BR do design (13 chaves) e plural de pendentes (1 e 3).
- **Resultado do build/testes:** `xcodebuild test -scheme Prato-Dev` (iPhone 17, simulador, `CODE_SIGNING_ALLOWED=NO`): `TEST SUCCEEDED`, 263 testes em 45 suítes. `swiftlint lint --strict`: sem violações.
- **Desvios do plano de arquitetura e do design:**
  - O coordenador expõe `settingsStatus()` / `turnOnFromSettings()` (devolvem o modelo da seção) em vez de propriedades `access` e `pendingCount`: a leitura do status é `async` e não pode ser uma propriedade observável sem um carregamento à parte.
  - "Ligar Apple Saúde" que termina em "ligado" roda a rotina da abertura logo em seguida (grava pendentes deixadas com o sheet aberto). A arquitetura só previa isso no próximo "Confirmar".
  - A linha de pendentes também aparece em "Ligado em parte" (o design só mostra em "Ligado"): as refeições esperam do mesmo jeito.
  - Chave nova `settings.health.openSettings.hint` (dica do VoiceOver descrita no design sem chave).
  - O skeleton fica até o status chegar (sem o corte fixo de 300 ms): a leitura é local, rápida e não falha (o HealthKit devolve o status de escrita sem erro), então não há estado de erro.
- **CI (1 correção):** o Swift 6.1 do CI recusou a função auxiliar dos `#Preview` (`previewForm`) por chamar inits `@MainActor` num contexto não isolado (o Swift 6.4 local aceita). Marcada `@MainActor`.
- **Débitos criados:** nenhum.
- **Pendências:** C4 e C5 em aparelho.

### Estado das fatias 2c e 2b ao fim da 2b-01

- Tarefas 2c-01, 2c-02 e 2b-01 entregues (PRs #37, #38 e #39, squash em `develop`). Com a 2a (PRs #27 a #36), todo o código da fatia 2 está em `develop`.
- `healthKitSync`: ligada só em Dev; **desligada em QA e Prod** (sem mudança).
- Checklist em aparelho: A1–A7, B1 e C1–C5 ainda não validados. Ligar a flag em QA depende deles.

