# Salvar no Apple Saúde — Entrega

> Slug: `salvar-apple-saude` · Pilar 5 (Entrega, Métricas & Feedback) · Fatia **2** do produto (2a, 2c e 2b) · Base: [01-prd.md](01-prd.md), [02-design.md](02-design.md), [03-arquitetura.md](03-arquitetura.md), [04-dev.md](04-dev.md) · Entrega anterior: [foto-prato-peso-falado/05-entrega.md](../foto-prato-peso-falado/05-entrega.md) (fatia 1a)

**Status: NÃO PRONTO para QA.**

> **Atualização 2026-12-14:** o plano único de promoção (1a + fatia 2 + fatia 3, gate e flags de cada build) está em [so-foto-sem-peso/05-entrega.md](../so-foto-sem-peso/05-entrega.md). Os checklists deste documento continuam valendo.

Todo o código da fatia 2 está em `develop` (docs #24 a #26, código #27 a #39, último `6dbdf72`), com 263 testes em 45 suítes no app e 103 no Core, CI verde no push de `develop` (CI, 2026-12-13). Nenhum cenário de aceite ficou sem teste. O que falta é o que o CI não prova, porque não assina o app (`CODE_SIGNING_ALLOWED=NO`) e não toca o HealthKit de verdade:

1. **Checklist em aparelho da fatia 1a** (A1–A10, B1–B3): nenhum item marcado. Ele já bloqueava a promoção da 1a (PR #23).
2. **Checklist em aparelho da fatia 2** (A1–A7, B1, C1–C5): nenhum item marcado. O A1 (apagar só com permissão de escrita) é o de maior risco: se falhar, entra o plano B (pedir leitura) antes de qualquer promoção.
3. **Passos manuais no portal Apple e no App Store Connect** (capability HealthKit nos 3 App IDs, perfis regenerados, política de privacidade publicada, App Privacy).

`qa` e `main` ainda estão no commit inicial (`20aff70`): a primeira promoção `develop → qa` leva **a 1a e a fatia 2 juntas** (39 commits). Por isso ela depende dos dois checklists. O PR `develop → qa` **não foi aberto** e só será aberto com o OK do usuário e os itens do [gate de promoção](#gate-de-promoção-develop--qa) marcados.

## Checklist de prontidão (release readiness)

- [x] **Critérios de aceite da fatia cobertos por teste.** Os 17 cenários do PRD têm teste com tag `acceptance` (mapa em [03-arquitetura.md](03-arquitetura.md#estratégia-de-testes) e entradas do [04-dev.md](04-dev.md)): coordenador e ViewModel com `FakeHealthStore`, regras puras no Core (Linux) e `HealthKitSampleFactoryTests` para a montagem da correlação. O que depende do HealthKit real (sheet do sistema, apagar, substituição por `SyncIdentifier`, aparência no app Saúde) está no checklist em aparelho.
- [x] **Build e testes verdes.** PR #39 com todos os checks verdes (Conventional PR title, Secrets scan, SwiftLint `--strict`, Package tests Linux, iOS build and tests, SonarCloud); push de `develop` em `6dbdf72` verde.
- [x] **Feature flag criada e com default seguro.** `healthKitSync` (`FF_HEALTHKIT_SYNC`): Dev `YES`, QA `NO`, Prod `NO` (`Config/*.xcconfig`). Desligada, o `HealthSyncCoordinator` não é criado e o app se comporta exatamente como a 1a (RN1, teste "Flag desligada"). Critério para ligar em [Feature flag `healthKitSync`](#feature-flag-healthkitsync-critério-para-ligar).
- [ ] **Estados de erro/vazio/offline conferidos.** No código e nos testes: negado, indisponível (RN6), falha ao gravar (RN11), apagar sem permissão (RN14), fila de apagar, religar sem nada (vazio da 2c), status "Não disponível" e "Ainda não pedido" em Ajustes. Offline não se aplica (HealthKit é local). **Falta:** A6, A7, C1 e C4 em aparelho.
- [ ] **Acessibilidade (VoiceOver, Dynamic Type).** Janela de 10 s com VoiceOver, anúncios únicos, toasts que não somem sozinhos com VoiceOver, toast em coluna e aviso 2c sem miniaturas em tamanhos de acessibilidade, Reduce Motion (fade de 0,2 s): tudo testado na parte lógica e visto em `#Preview`. **Falta:** A5, C2 e C5 em aparelho.
- [ ] **Privacy Manifest e textos de permissão.** `PrivacyInfo.xcprivacy` sem mudança e correto (HealthKit não é API de motivo obrigatório; nada sai do aparelho; `UserDefaults` coberto por `CA92.1`). `NSHealthUpdateUsageDescription` e `NSHealthShareUsageDescription` em en + pt-BR com `InfoPlistTests`. **Falta (manual):** política de privacidade publicada com a seção do Apple Saúde e App Privacy preenchido (ver [Revisão de App Store](#revisão-de-app-store-healthkit)).
- [ ] **Versão e build number atualizados.** Hoje `MARKETING_VERSION = 0.1.0`, `CURRENT_PROJECT_VERSION = 1` (`Config/Base.xcconfig`), nunca enviados. Serve para o primeiro upload de QA (1a + fatia 2). Cada novo upload precisa de build number maior; ligar a flag em QA depois de um upload também exige build novo. Versão de loja: decidir antes do PR `qa → main` (sugestão `1.0.0`).
- [ ] **Riscos de App Review revisados.** Revisados abaixo. Falta o usuário resolver os itens que dependem dele, e decidir o caso "entitlement HealthKit sem a função ligada" (risco R1) antes do primeiro envio à loja.

### Gate de promoção `develop → qa`

Todos marcados para abrir o PR `develop → qa`. Qualquer falha vira issue `fix:` com teste de regressão em `develop` antes da promoção (ou risco aceito por escrito pelo usuário no PR).

**1. Checklist em aparelho da fatia 1a** (itens completos em [foto-prato-peso-falado/05-entrega.md](../foto-prato-peso-falado/05-entrega.md#checklist-em-iphone-físico-para-o-usuário-marcar))

- [ ] 1a-A1 a 1a-A10 (áudio e voz: silencioso, fones, ducking, ligação, VoiceOver, voz pt-BR, AirPlay, "Falar resultado").
- [ ] 1a-B1 (abertura a frio < 1 s, build Release), 1a-B2 (câmera real), 1a-B3 (fluxo inteiro com VoiceOver e maior Dynamic Type).

**2. Checklist em aparelho da fatia 2** (build Dev, flag ligada, App ID `.dev` com HealthKit; itens completos em [04-dev.md](04-dev.md#checklist-em-aparelho-fatia-2a))

- [ ] 2-A1. Apagar só com permissão de escrita leva correlação e amostras. **Se falhar:** plano B (pedir leitura dos 4 tipos) em `develop`, com o texto `NSHealthShareUsageDescription` já pronto, e o sheet maior aceito pelo design.
- [ ] 2-A2. Aparência em Saúde > Nutrição (nome dos alimentos, horário da foto, corte de 80 caracteres) e em 1 app de dieta popular.
- [ ] 2-A3. Autorização parcial (2 tipos) aparece certa.
- [ ] 2-A4. Regravar a mesma refeição deixa exatamente 1 no Saúde.
- [ ] 2-A5. Sheet do Saúde + `scenePhase`; "Desfazer" com 5 s cheios depois do sheet; 10 s com VoiceOver; transição anel → coração.
- [ ] 2-A6. "Ajustes" abre a página do Prato nos Ajustes do iPhone (aparece "Saúde" nela?).
- [ ] 2-A7. Aparelho bloqueado no fim da janela → pendente → gravada ao abrir.
- [ ] 2-B1. Atualizar por cima de uma instalação da 1a com refeições (migração V1 → V2 real).
- [ ] 2-C1. Negar, salvar 2 ou 3, ligar nos Ajustes do iPhone, voltar: aviso "Mandei suas N refeições…" 1 vez, refeições no Saúde com o horário de cada foto, Diagnóstico "Completadas ao religar" = N.
- [ ] 2-C2. Animação do aviso 2c, com Reduce Motion e com VoiceOver.
- [ ] 2-C3. Voltar dos Ajustes do iPhone com Ajustes do Prato aberto: aviso dentro do sheet, sem duplicar.
- [ ] 2-C4. Ajustes do Prato nos estados reais (nova, negado, em parte, ligado) e atualização ao voltar.
- [ ] 2-C5. VoiceOver em Ajustes ("Apple Saúde, Desligado" + rodapé + dica do botão).

Ordem sugerida: 2-B1 primeiro (instalar a 1a, usar, atualizar para `develop`), depois 2-A1 (o resultado pode mudar código), depois o resto. A 1a e a fatia 2 podem ser feitas na mesma sessão com o mesmo iPhone. Anotar modelo do iPhone e versão do iOS no PR de promoção.

**3. Passos manuais do usuário** (portal Apple e App Store Connect)

- [ ] Habilitar a capability **HealthKit** nos App IDs `app.carlosribeiro.prato.dev`, `.qa` e `app.carlosribeiro.prato` (sem "Clinical Health Records", sem "Background Delivery") e regenerar os perfis de desenvolvimento e distribuição. Sem isso, o archive de QA e de Prod falha na assinatura: **o entitlement está nas 3 configurações, mesmo com a flag desligada**.
- [ ] Criar o app no App Store Connect (se ainda não existe) e reservar o nome.
- [ ] Publicar a URL da política de privacidade com a seção do Apple Saúde (conteúdo mínimo na [revisão de App Store](#revisão-de-app-store-healthkit)) e preencher no App Store Connect (app e "Informações de teste" do TestFlight).
- [ ] App Privacy: "Dados não coletados".

## Feature flag `healthKitSync`: critério para ligar

A flag é **de build** (vem do `.xcconfig`): ligar ou desligar exige novo build e, em produção, nova revisão da Apple. Ela é removida quando a fatia estiver estável em produção (D14).

| Ambiente | Hoje | Liga quando | Como |
|---|---|---|---|
| Dev | `YES` | — | — |
| QA | `NO` | (a) gate de promoção completo (1a + fatia 2 em aparelho + portal); (b) 2-A1 resolvido (passou ou plano B mergeado); (c) capability HealthKit no App ID `.qa` com perfil regenerado; (d) política de privacidade publicada | PR em `develop`: `chore(flags): turn on apple health sync in qa` (`Config/QA.xcconfig`: `FF_HEALTHKIT_SYNC = YES`), CI verde, merge; depois a promoção `develop → qa` |
| Prod | `NO` | TestFlight externo aprovado com a flag ligada (critérios da etapa 4 do plano abaixo): entrega ao Saúde ≥ 99%, 0 refeição órfã, 0 duplicata, crash-free ≥ 99,5% | PR em `develop`: `chore(flags): turn on apple health sync in prod`, promovido por `qa → main` |

**Recomendação: ligar em QA já na primeira promoção** (a flag vai junto com o código da 1a). Motivos: o gate já exige os dois checklists; a fatia 2 não muda o caminho principal (só acrescenta o sheet uma vez e o toast); e o testador que negar a permissão continua testando a 1a pura. Separar em dois builds de QA (1a primeiro, Saúde uma semana depois) custa uma rodada de TestFlight e só se justifica se o usuário quiser medir a 1a isolada. Decisão do usuário (ver "Para revisar").

**Ligar em Prod vem junto com a primeira versão da loja**, não depois. Motivo (risco R1 abaixo): o binário de Prod já carrega o entitlement HealthKit; enviar à loja com a função desligada é motivo comum de rejeição por 2.5.1 ("app declara HealthKit e não usa"). Se o TestFlight externo não aprovar a fatia 2 a tempo, a saída é tirar o entitlement do Prod (entitlement por configuração no `project.yml`, PR `build:`), não enviar com a flag desligada.

## Plano de release

Fluxo do projeto: `develop → qa → main → App Store`. Três apps separados (`.dev`, `.qa`, produção). Sem Xcode Cloud: archive e upload são do usuário (Xcode Organizer).

| Etapa | Quem | O que | Duração | Avançar se | Voltar se |
|---|---|---|---|---|---|
| 0. Aparelho | Usuário | Gate de promoção (1a + fatia 2 + portal) no build Dev | 1 a 2 dias | Todos os itens marcados | Item falha → `fix:` em `develop`, refazer o item |
| 1. Flag em QA | Agente abre, usuário revisa | PR `chore(flags): turn on apple health sync in qa` em `develop` | ½ dia | CI verde | — |
| 2. Promover para QA | Agente abre, **usuário faz o merge** | PR `develop → qa`, título `chore(release): promote plate photo and apple health to qa` | ½ dia | CI verde e OK do usuário | — |
| 3. TestFlight interno | Usuário | Archive `Prato-QA` (0.1.0, build 1) → grupo interno (2 a 5 pessoas). Metade autoriza o Saúde, metade nega e liga depois (para exercitar a 2c) | 1 semana | 0 crash; 0 hang > 2 s; cada testador ≥ 5 refeições reais; Diagnóstico de cada um com "Gravações com falha" = 0 ou só transitórias e "Pendentes agora" = 0 ao fim do dia; 0 refeição órfã ou duplicada no app Saúde (conferência manual) | Refeição órfã, duplicata, refeição perdida no Prato, gravação antes do fim do "Desfazer", crash no salvar/apagar → expirar build, `fix:`, novo build |
| 4. TestFlight externo | Usuário | Mesmo build (ou seguinte) para 5 a 10 pessoas do perfil do design (≥ 3 que já usam o app Saúde, ≥ 1 usuário de VoiceOver). Exige Beta App Review e política de privacidade | 2 semanas | Crash-free ≥ 99,5%; aceite da permissão ≥ 60%; entrega ao Saúde ≥ 99% (Diagnóstico por print); 0 órfã; critérios da 1a (mediana ≤ 15 s até confirmar, voz) mantidos | Aceite < 40% (rever texto e momento, variante B do design); entrega < 95%; qualquer órfã ou duplicata confirmada |
| 5. Flag em Prod + promover | Agente abre, **usuário faz o merge** | PR `chore(flags): turn on apple health sync in prod` em `develop`, promovido por `develop → qa` e depois `qa → main` (`chore(release): promote plate photo and apple health to main`); versão de loja `1.0.0`, build number novo | 1 dia | Etapa 4 aprovada; metadados, capturas, notas para o revisor e política prontos | — |
| 6. App Store | Usuário | Archive `Prato-Prod` → envio com **liberação manual**, só Brasil | 1 a 3 dias de revisão | Aprovado | Rejeição (ver riscos) → corrigir e reenviar |

**Phased release:** a liberação gradual de 7 dias (1%, 2%, 5%, 10%, 20%, 50%, 100%) só vale para atualizações. Se a 1a e a fatia 2 saírem juntas na primeira versão, o controle de risco é o TestFlight externo e a disponibilidade só no Brasil. Se a fatia 2 sair numa **atualização** (por exemplo, se a loja receber primeiro a 1a sem o entitlement), ela usa phased release com:

- Seguir avançando: crash-free ≥ 99,5%, nenhum pico de hangs no Organizer, nenhum relato de refeição duplicada ou órfã no Saúde (avaliações e e-mail de suporte).
- Pausar (até 30 dias): crash-free < 99%, crash novo no topo da lista ligado a `HealthSyncCoordinator`/`SchemaV2`, ou relato confirmado de duplicata/órfã. Corrigir em `hotfix/*` e enviar build maior.

**Texto "O que testar" no TestFlight (pt-BR):**
> Registre suas refeições como de costume. Na primeira, o iPhone pede acesso ao Apple Saúde: escolha o que preferir. Se autorizar, confira no app Saúde (Navegar > Nutrição) se a refeição aparece com o horário da foto. Apague uma refeição no Prato e veja se ela sai do Saúde. Se negou, ligue depois em Ajustes do iPhone > Privacidade e Segurança > Saúde > Prato e volte ao app. Ao fim de cada dia, mande um print de Ajustes > Diagnóstico.

## Notas de versão

Para a primeira versão da loja (1a + fatia 2 juntas), o texto "Novidades" não aparece; estas notas servem ao TestFlight e a uma atualização, caso a fatia 2 saia separada.

**PT-BR**
> Suas refeições agora vão sozinhas para o Apple Saúde, com o horário da foto.
> Desfez ou apagou no Prato? Sai do Saúde também.
> Ligou o Saúde depois? O Prato completa a sua semana.

**EN**
> Your meals now go to Apple Health on their own, with the time of the photo.
> Undid or deleted a meal in Prato? It leaves Health too.
> Turned Health on later? Prato fills in your week.

**Descrição da loja (acréscimo obrigatório pela 2.5.1):** "Integra com o Apple Saúde: grava calorias, proteína, carboidratos e gordura de cada refeição que você confirmar. O Prato não lê nenhum dado do Apple Saúde." Usar sempre o nome "Apple Saúde" / "Apple Health" (diretrizes de marca da Apple), sem prometer benefício de saúde (RN20).

**Capturas sugeridas (acrescentar às da 1a):** 1. Toast "No Apple Saúde" com o coração ("Vai sozinho para o Apple Saúde"); 2. Aviso "Mandei suas 5 refeições desta semana" ("Ligou depois? Ele completa a semana"). Fazer em aparelho; o coração e o aviso só existem com a flag ligada (build Dev ou QA).

## Revisão de App Store (HealthKit)

| # | Risco | Diretriz | Situação | Ação |
|---|---|---|---|---|
| R1 | Entitlement HealthKit no binário sem a função ligada (flag `NO` em Prod) | 2.5.1, 2.3.1 | O entitlement está nas 3 configurações; a flag desliga a UI inteira | Nunca enviar Prod com entitlement e flag `NO`. Ou liga a flag em Prod, ou tira o entitlement do Prod (ver [critério da flag](#feature-flag-healthkitsync-critério-para-ligar)) |
| R2 | Uso do HealthKit pouco claro para o usuário e o revisor | 2.5.1 | Pedido só no "Confirmar" ou no "Ligar Apple Saúde"; status em Ajustes (2b); coração nas 3 primeiras | Descrição da loja cita a integração; nota para o revisor (abaixo) |
| R3 | Falta de política de privacidade | 5.1.1(i), 5.1.3 | Não publicada | **Usuário:** publicar antes do TestFlight externo (ver conteúdo mínimo) |
| R4 | Dado de saúde em iCloud, anúncios, terceiros ou mineração | 5.1.3(i), 5.1.3(iii) | SwiftData local sem CloudKit; sem SDKs; sem rede; só escrita | Nada; manter (qualquer sincronização em nuvem futura reabre este item) |
| R5 | Gravar dado impreciso no HealthKit | 5.1.3(ii) | Valores são estimativas da tabela com peso real ("cerca de" na UI). Na fatia 3 ("só foto"), o valor central de uma faixa | Hoje aceitável (estimativa nutricional é o uso normal de apps de dieta). Reavaliar na fatia 3: talvez não gravar "só foto" no Saúde |
| R6 | Pedido de permissão fora de contexto ou repetido | 5.1.1(iv) | Nunca na abertura; no máximo 1 pedido (teste) | — |
| R7 | Chave de uso ausente ou genérica | 5.1.1(ii) | `NSHealthUpdateUsageDescription` específica (en + pt-BR, teste). `NSHealthShareUsageDescription` presente sem pedir leitura (inofensivo; necessária se o plano B de A1 entrar) | — |
| R8 | App Privacy inconsistente | 5.1.2 | Nada sai do aparelho; gravar no HealthKit local não é coleta pelo desenvolvedor | **Usuário:** "Dados não coletados" |
| R9 | Revisor testa num iPad (modo compatibilidade) ou sem dados | 2.1 | iPadOS tem app Saúde; sem Saúde, o caminho "Não disponível" (RN6) não bloqueia | Nota para o revisor |
| R10 | Linguagem de benefício de saúde | 1.4.1 | Só "Apple Saúde" como nome (RN20); aviso "O Prato não é um app médico" da 1a | — |

**Nota para o revisor (App Review Information):**
> Prato logs meals locally. To try it: take or pick any photo, choose a few foods, type 482 as the weight and tap Calculate, then Confirm. On the first meal iOS asks for Apple Health access (write only: energy, protein, carbohydrates, fat). 5 seconds after confirming (after the Undo window) the meal appears in Health > Browse > Nutrition. Deleting the meal in Prato also removes it from Health. No data leaves the device; there is no account and no server.

Com a flag `login` ligada em Prod, a última frase e o item 1 abaixo ficam falsos: usar os [textos do login](../login/04-dev.md#textos-para-a-app-store).

**Conteúdo mínimo da política de privacidade** (página estática, pt-BR + en):
1. O Prato não tem conta, servidor nem SDK de terceiros; fotos e refeições ficam só no iPhone.
2. Apple Saúde: com a permissão do usuário, o Prato **grava** energia, proteína, carboidratos e gordura de cada refeição confirmada; **não lê** dados do Apple Saúde; nada do Apple Saúde é usado para anúncios, vendido ou enviado a terceiros.
3. Como desligar: Ajustes do iPhone > Privacidade e Segurança > Saúde > Prato. O que já foi gravado continua no Apple Saúde e pode ser apagado lá.
4. Apagar o app apaga os dados do Prato; os dados no Apple Saúde são do usuário.
5. Contato para dúvidas.

## Métricas

**Restrição (igual à 1a):** sem backend, sem SDK, App Privacy "Dados não coletados". Fontes: (1) tela **Diagnóstico** (Ajustes, só Dev/QA, com o Saúde ligado) com os contadores locais da RN19, lida por print no TestFlight; (2) conferência manual no app Saúde; (3) Xcode Organizer e TestFlight (crashes, hangs, abertura); (4) App Store Connect App Analytics (instalações, retenção, sem eventos); (5) entrevistas. Em Prod **não há** Diagnóstico: as métricas de uso da fatia 2 só existem no TestFlight.

Contadores do Diagnóstico: Permissão concedida (`granted`), Permissão negada (`denied`), Gravações ok (`written`), Gravações com falha (`writeFailed`), Apagadas no Apple Saúde (`deleted`), Completadas ao religar (`backfilled`), Pendentes agora.

| Métrica | Tipo (uso/saúde/negócio) | Evento/fonte | Meta | Alerta se |
|---|---|---|---|---|
| **North Star da fatia:** % de refeições confirmadas que chegam ao Saúde (usuários que autorizaram) | Negócio | Diagnóstico: `written` ÷ (`written` + Pendentes agora), print no fim do dia (proxy de "em até 24 h") + conferência por amostragem no app Saúde | ≥ 99% em até 24 h [PREMISSA do PRD] | < 95%, ou "Pendentes agora" > 0 em 2 prints seguidos do mesmo testador |
| Ativação: aceite da permissão no primeiro salvamento | Uso | Diagnóstico: `granted` ÷ (`granted` + `denied`), somado entre testadores | ≥ 60% | < 40% → rever texto e momento (variante B do design) |
| **Momento uau 2a:** % de testadores que viram o coração "No Apple Saúde" e entenderam que a refeição foi ao Saúde sem abrir o app Saúde | Uso | Entrevista (tarefa 3 do plano de validação do design); `confirmationsShown` em `UserDefaults` chega a 3 | ≥ 4 de 5 | ≤ 2 de 5 |
| **Momento uau 2c:** refeições completadas ao religar | Uso | Diagnóstico `backfilled` + reação na entrevista (tarefa 6) | ≥ 1 por testador que negou e religou; reação "surpresa boa" em ≥ 3 de 5 | `backfilled` = 0 com religamento relatado (bug); reação de desconfiança em ≥ 2 de 5 |
| Refeições órfãs (desfeitas/apagadas no Prato que ficam no Saúde) | Saúde | Item 2-A1, conferência manual no TestFlight, relatos | 0 | Qualquer caso confirmado → pausa |
| Refeições duplicadas no Saúde | Saúde | Item 2-A4, conferência manual | 0 | Qualquer caso confirmado → pausa |
| Taxa de falha de gravação | Saúde | Diagnóstico: `writeFailed` ÷ (`written` + `writeFailed`) | ≤ 2% (bloqueio de aparelho explica o resto) | > 5% |
| Apagamentos no Saúde | Uso | Diagnóstico `deleted` | Sem meta (observação: o usuário corrige pelo Prato?) | — |
| Retenção D7: autorizou vs. negou | Negócio | Entrevista + Diagnóstico de cada testador (App Analytics não segmenta) | Só observação (hipótese: quem autoriza retém mais) | — |
| North Star do produto: refeições confirmadas por usuário ativo por semana | Negócio | Contagem local de refeições por semana (fatia 1a) | Mediana ≥ 7 | Cair em relação à 1a (Saúde atrapalhou o fluxo) |
| Crash-free rate (sessões) | Saúde | Xcode Organizer + TestFlight | ≥ 99,5% | < 99%, ou crash em `HealthSyncCoordinator`, `HealthKitStore` ou migração `SchemaV2` |
| Hangs | Saúde | Xcode Organizer (hang rate) | Nenhum hang > 2 s; hang rate < 1 s/hora | Hang no "Confirmar", no fim do "Desfazer" ou na volta do fundo (`appBecameActive`) |
| Tempo de abertura (a frio, até câmera utilizável) | Saúde | Instruments App Launch (1a-B1) + Organizer | < 1 s (p50), sem piora vs. 1a | p90 > 2 s, ou piora > 100 ms com a flag ligada (a rotina de abertura do Saúde roda na partida) |

## Plano de rollback

| Onde | Como voltar | Tempo |
|---|---|---|
| TestFlight | Expirar o build. Para só desligar o Saúde: PR `chore(flags): turn off apple health sync in qa`, novo build | Minutos (expirar); horas (novo build) |
| App Store, 1ª versão | Remover da venda enquanto a correção é revisada; quem instalou continua com o app | Minutos + 1 a 3 dias |
| App Store, atualização | Pausar o phased release; `hotfix/*` a partir de `main` com `FF_HEALTHKIT_SYNC = NO` no `Prod.xcconfig` (ou a correção com teste de regressão), build maior, revisão acelerada se grave | Pausa imediata; 1 a 3 dias |
| Problema só de um usuário | Ajustes do iPhone > Privacidade e Segurança > Saúde > Prato: desligar a escrita. O Prato segue funcionando (RN5) | Imediato |

**O que acontece com os dados ao desligar a flag (ou a permissão):**
- **Nada é apagado do Apple Saúde** (RN15). As refeições gravadas ficam lá, identificadas por `HKMetadataKeyExternalUUID` e `HKMetadataKeySyncIdentifier` (`prato.meal.<uuid>`), e o usuário pode apagá-las no app Saúde.
- **Com a flag desligada, apagar no Prato não apaga no Saúde** (o coordenador não existe). Cada apagamento nesse período vira uma refeição órfã no Saúde. É o custo do rollback; registrar no PR de rollback e, se a flag voltar, não há como recuperar essas órfãs automaticamente (o id não fica guardado depois de apagar).
- Os estados (`pending`, `synced`, `skipped`) ficam guardados no `SchemaV2`. Se a flag voltar a ligar, as pendentes com menos de 7 dias são gravadas na abertura e as mais antigas viram `skipped`; a fila de apagamentos em `UserDefaults` é drenada.
- **O `SchemaV2` não é controlado pela flag.** Qualquer build que já abriu o store migra V1 → V2 e não volta. A App Store não faz downgrade: toda correção precisa abrir a V2 (ou migrar dela com `MigrationStage`).
- Contadores e fila de apagamentos estão em `UserDefaults`: reinstalar zera (não afeta o Saúde).

## Review (roteiro de demo de 5 minutos)

Preparação: iPhone com o build QA (flag ligada), Saúde **nunca pedido** (app recém-instalado), app Saúde aberto em outra aba com Nutrição vazia, um segundo iPhone (ou o mesmo, reinstalado) com 3 refeições salvas com o Saúde **negado** nesta semana.

1. **(0:00–0:30) O problema.** "Quem usa o Apple Watch ou outro app de dieta tinha que copiar 4 números por refeição. Agora o Prato alimenta o Saúde."
2. **(0:30–1:45) Primeira refeição.** Foto → chips → peso 482 → Calcular → Confirmar. O toast mostra "Pedindo acesso ao Apple Saúde…", o sheet do sistema pede só escrita de 4 itens. Permitir. Mostrar que o "Desfazer" começa com 5 s cheios depois do sheet.
3. **(1:45–2:30) Momento uau 2a.** Deixar a janela acabar: o anel vira coração, haptic, "No Apple Saúde". Trocar para o app Saúde: a refeição está lá, com o nome dos alimentos e o horário da foto.
4. **(2:30–3:15) Desfazer e apagar.** Nova refeição → "Desfazer" → nada no Saúde. Apagar a refeição sincronizada: "Ela também sai do Apple Saúde." → some dos dois.
5. **(3:15–4:20) Momento uau 2c.** No aparelho com o Saúde negado: mostrar Ajustes do Prato ("Apple Saúde: Desligado", "Abrir Ajustes do iPhone"), ir até Saúde > Prato, ligar, voltar. O aviso "Mandei suas 3 refeições desta semana para o Apple Saúde" com as miniaturas entrando no coração.
6. **(4:20–4:45) Diagnóstico.** Ajustes > Diagnóstico: os contadores que medem a North Star, "Contadores só deste iPhone. Nada é enviado."
7. **(4:45–5:00) Fechamento.** "Nenhum botão novo no caminho principal; nada sai do iPhone. Próximo: só foto (fatia 3) e o que o TestFlight disser sobre confiança."

## Retrospectiva (template)

Data: ____ · Participantes: ____ · Fatia: 2 (2a, 2c, 2b)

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
| Simples (nenhum botão novo; um pedido na vida do app; negar não bloqueia) | _ /5 | |
| Sexy (anel → coração, haptic, nome dos alimentos e horário da foto no app Saúde) | _ /5 | |
| Surpreende ("Mandei suas N refeições desta semana" ao religar) | _ /5 | |

**Perguntas para conduzir a retro**
1. O código da fatia 2 ficou pronto em `develop` antes de a 1a ser validada em aparelho. Acumular dois checklists (31 itens) antes da primeira promoção atrasou o feedback? Devíamos ter parado na 1a?
2. O spike da 2a-03 parou no toque humano em "Permitir". O aprendizado 5 da 1a ("validar em aparelho por tarefa") foi seguido? O que faltou para o usuário validar o A1 logo na 2a-03?
3. A1 (apagar só com escrita) passou ou caiu no plano B? Se caiu, quanto custou mudar o sheet depois de 13 PRs?
4. O CI quebrou de novo por diferença de toolchain (Swift 6.1 no CI vs. 6.4 local, 2a-08 e 2b-01) e o SonarCloud por duplicação do `SchemaV2`. Vale fixar a mesma versão local e no CI?
5. A ordem 2a → 2c → 2b (por valor) se pagou? O aviso 2c surpreendeu ou gerou desconfiança nos testadores?
6. O coração nas 3 primeiras gravações bastou para confiar, ou os testadores pediram ícone por linha (pergunta 4 do PRD)?
7. O Diagnóstico local foi suficiente para decidir o avanço do TestFlight, ou os prints manuais pesaram?
8. O entitlement HealthKit em todas as configurações (mesmo com a flag desligada) apareceu como problema só no Pilar 5. Deveria ter sido decidido no Pilar 3?

**Ações para o próximo ciclo**

| Ação | Dono | Prazo |
|---|---|---|
| | | |

## Aprendizados para o próximo ciclo (entradas para o Pilar 1 da próxima fatia)

1. **Não começar a próxima fatia de código antes de promover a anterior.** Hoje há 2 fatias em `develop` sem nenhum teste em aparelho e `qa` vazio. Para a fatia 3, o PRD deve trazer como pré-condição "fatia 2 no TestFlight externo".
2. **Itens de aparelho com dono e data dentro da tarefa**, não no fechamento: o spike da 2a-03 parou sem ninguém para tocar em "Permitir". Quando a tarefa depende de hardware ou toque humano, o Pilar 3 marca o PR como "aguarda aparelho" e o Pilar 4 para ali.
3. **Flag de build não desliga entitlement nem schema.** Fatias futuras com capability nova (câmera do visor, App Intents) devem decidir no Pilar 3 se o entitlement fica por configuração, e registrar que a migração de schema não tem rollback.
4. **Fatia 3 ("só foto") e o Saúde:** decidir no PRD se refeições "Estimativa pela foto" vão ao Saúde (valor central, RN8) ou não, por causa da 5.1.3(ii) e da confiança nos números.
5. **Perguntas que o TestFlight vai responder e que mudam requisitos:** janela de 7 dias (2c e abandono de pendentes); 10 s de "Desfazer" com VoiceOver; ícone por linha; refeições da 1a (`nil`) irem ao Saúde no primeiro "Permitir"; meta de 99% sem background delivery.
6. **Medição em Prod continua cega** para uso: se a base crescer, avaliar telemetria opt-in (muda App Privacy e a promessa "nada sai do iPhone"); até lá, Diagnóstico + entrevista.

## Ações manuais do usuário

- [ ] Checklist em aparelho da 1a (A1–A10, B1–B3) e da fatia 2 (A1–A7, B1, C1–C5); marcar aqui e nos documentos de origem; OK para abrir os PRs de flag e de promoção.
- [ ] Portal Apple Developer: capability HealthKit nos 3 App IDs (sem Clinical Records, sem Background Delivery); regenerar perfis.
- [ ] App Store Connect: criar o app e reservar o nome; App Privacy "Dados não coletados"; URL da política de privacidade (app e TestFlight).
- [ ] Publicar a política de privacidade com a seção do Apple Saúde.
- [ ] Decidir: flag ligada em QA já na primeira promoção (recomendado) ou em dois builds.
- [ ] Decidir o R1 antes do primeiro envio à loja: Prod com a flag ligada (recomendado) ou Prod sem o entitlement.
- [ ] Archive e upload `Prato-QA` (0.1.0, build 1) para o TestFlight; build number maior a cada upload.
- [ ] Merge dos PRs `develop → qa` e `qa → main` (o agente abre, o usuário faz o merge).

## Registro

- 2026-12-13 — Pilar 5, plano de entrega da fatia 2. Branch `docs/salvar-apple-saude-entrega` · [PR #41](https://github.com/crlsribeiro/prato-ios/pull/41) (squash em `develop` com CI verde). PR de promoção `develop → qa`: **não aberto** (aguarda os checklists em aparelho da 1a e da fatia 2 e os passos manuais do portal).
