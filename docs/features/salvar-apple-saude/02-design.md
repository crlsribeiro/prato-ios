# Salvar no Apple Saúde — Design

> Slug: `salvar-apple-saude` · Pilar 2 (Design UX/UI & Prototipação) · Base: [01-prd.md](01-prd.md) (PR #24) · Fatias 2a (foco), 2c e 2b · iPhone, retrato, iOS 18+ · Tema escuro (o app força `UIUserInterfaceStyle: Dark`)
>
> Herda a linguagem visual do [02-design da fatia 1](../foto-prato-peso-falado/02-design.md): `PratoColor`, `pratoGlass()`, `UndoToast`, `PermissionCard`, `PrimaryActionButton`, `MealRow`, `SettingsSheet`. Não refaz telas: este documento descreve **o que muda** em Hoje, no toast de salvar, na confirmação de apagar e em Ajustes, e o único elemento novo (o aviso da fatia 2c).
>
> Protótipo navegável com dados fake: [`prototype/`](prototype/) (Views com `#Preview`, fora de qualquer target, mesmo esquema da fatia 1: copie a pasta para um target que dependa de `DesignSystem`). Preview principal: **"Primeiro salvamento (navegável)"** em `HealthFirstSavePrototype.swift`. Outros: fases do toast, Saúde desligado, falha, apagar (3 variações), aviso da 2c (1 e 5 refeições), Ajustes (5 estados + Diagnóstico), Dynamic Type de acessibilidade.

## Decisões de design que orientam o resto

1. **Nenhuma tela nova no caminho principal.** O usuário continua fazendo só "Confirmar". O Saúde aparece em quatro lugares que já existem: o toast de salvar, a confirmação de apagar, Ajustes e, uma vez na vida, o sheet do sistema. O único componente novo visível é o aviso da 2c ("Mandei suas 5 refeições…"), que aparece no máximo uma vez a cada vez que o Saúde é religado.
2. **O toast de salvar vira a "voz" do Saúde.** Ele já existe (`UndoToast`) e ganha fases: *esperando a permissão* → *contando* (Desfazer) → *gravando* → *No Apple Saúde* (só nas 3 primeiras) ou *falhou* (uma vez por sessão). O anel do contador é o mesmo elemento que vira o coração (`matchedGeometryEffect`), então a confirmação parece consequência do "Desfazer" ter acabado, não um aviso novo.
3. **Premissa do PRD validada (RN7), com uma regra mais geral:** o contador de 5 s do "Desfazer" só corre **com o toast visível e o app ativo na frente**. No primeiro salvamento, isso significa que ele começa quando o sheet do sistema fecha. Ver "Validação da premissa RN7" abaixo.
4. **Sem pré-permissão própria (sem tela "Por que pedimos?").** O contexto é a própria refeição que acabou de pousar na lista e uma linha no toast, "Pedindo acesso ao Apple Saúde…", por 0,6 s antes do sheet. O texto do sistema (`NSHealthUpdateUsageDescription`) faz o resto. Se o aceite ficar abaixo de 40% (métrica do PRD), a variante B é um cartão de pré-permissão (descrito em "Primeiro salvamento", variante B) **[PREMISSA]**.
5. **Nada de culpa, nada de insistência.** Negou? Um aviso discreto uma vez por sessão (e nunca logo depois de o usuário ter acabado de negar), e o caminho para religar fica em Ajustes.

## Validação da premissa RN7 ("Desfazer começa quando o sheet fecha")

**Veredito: válida. Manter.** Com dois ajustes de detalhe.

| Opção | Como fica | Problema | Decisão |
|---|---|---|---|
| A. Contar desde o "Confirmar" | A refeição pousa, o sheet do sistema cobre a tela inteira, o usuário lê 4 itens, decide | O sheet leva de 4 a 15 s para ser lido. Quando fecha, o "Desfazer" já acabou ou sobra 1 s. O usuário perde o direito de desfazer sem ter visto o botão, e a refeição já foi para o Saúde. Quebra RN12 na prática. | Rejeitada |
| B. Pedir a permissão antes de a refeição entrar na lista | Toque em "Confirmar" → sheet → depois a refeição voa para Hoje | Atrasa o momento de "pousar" na lista (o "segundo momento uau" da fatia 1) e coloca o pedido entre o usuário e o resultado. Se o app fechar com o sheet aberto, a refeição não foi salva: quebra RN5 ("a refeição nunca espera o Saúde"). | Rejeitada |
| **C. Contar só depois do sheet (PRD)** | Refeição pousa → 0,6 s → sheet → fecha → toast aparece com 5 s cheios | Gravar no Saúde demora mais alguns segundos na primeira vez. Ninguém percebe: a gravação é invisível até o coração. | **Escolhida** |

Ajustes de detalhe:

1. **Regra geral, não caso especial:** o contador só corre com o toast visível e `scenePhase == .active`. Isso cobre o sheet do Saúde, o VoiceOver (o tempo começa depois do anúncio, premissa herdada da fatia 1) e qualquer outro sheet do sistema. Se o app for para o fundo **durante** a contagem, a janela termina ali (a refeição fica `pending` e é gravada na volta, RN11): não pausamos para sempre.
2. **Sequência com tempo definido**, para o sheet não parecer "do nada":

| t | O que acontece |
|---|---|
| 0 ms | Toque em "Confirmar". Haptic `.success` (já existe). A refeição voa para o topo de Hoje (`matchedGeometryEffect`, id `meal-<id>`). |
| 400 ms | Toast aparece na fase *esperando a permissão*: anel cheio parado (sem contar), "Refeição salva." e, na segunda linha, "Pedindo acesso ao Apple Saúde…" com `heart` em contorno. "Desfazer" já está visível. |
| 1.000 ms | O sheet do sistema sobe. |
| Fecha o sheet | A segunda linha some. O anel começa a esvaziar: 5 s cheios. Com VoiceOver, o foco vai para "Desfazer" e o anúncio "Refeição salva. Desfazer disponível por 5 segundos." toca antes de contar. |

Se o usuário tocar "Desfazer" nos 600 ms antes do sheet (raro), a refeição sai da lista e **o sheet não aparece**: o pedido fica para o próximo "Confirmar" (continua "não determinado"). Assim ninguém recebe um pedido de permissão sobre uma refeição que acabou de apagar.

## Fluxo principal

```mermaid
flowchart LR
    P[Prato: resultado] -- "Confirmar" --> H[Hoje: refeição pousa + toast]
    H -- "1ª vez: permissão não determinada" --> S{{Sheet do sistema: Apple Saúde}}
    S -- "Permitir / Não permitir" --> T[Toast: Desfazer 5 s]
    H -- "já respondida" --> T
    T -- "Desfazer" --> X[Refeição sai; nada vai ao Saúde]
    T -- "5 s acabam, autorizado" --> G[Gravando]
    G -- "ok, 3 primeiras" --> U[Toast: coração + No Apple Saúde 1,5 s]
    G -- "ok, da 4ª em diante" --> Q[Toast some em silêncio]
    G -- "erro" --> F[Toast: tento de novo depois · pendente]
    T -- "5 s acabam, negado/indisponível" --> Q
```

Fluxos secundários:

```mermaid
flowchart LR
    L[Hoje: deslizar Apagar] --> D{{Confirmação}}
    D -- "Apagar" --> R[Sai da lista + sai do Saúde]
    R -- "sem permissão" --> W[Toast: Apagada no Prato. No Apple Saúde ela continua]
    A[Ajustes do Prato: Desligado] -- "Abrir Ajustes do iPhone" --> I[Ajustes do iPhone]
    I -- "liga o Prato no Saúde e volta" --> B[Aviso 2c: Mandei suas N refeições]
```

Toques no caminho principal: **zero a mais** que a fatia 1. Uma vez na vida: o sheet do sistema (1 a 2 toques: "Ativar Tudo" + "Permitir").

## Telas

### 1. Hoje — toast de salvar (fatia 2a)

- **Objetivo:** confirmar que a refeição foi salva, dar 5 s para desfazer e, sem pedir nada, mostrar que ela chegou ao Apple Saúde.
- **Ação principal:** nenhuma obrigatória; "Desfazer" é a única ação do toast. A ação principal da tela continua sendo "Fotografar prato".
- **Layout (de cima para baixo, só o que muda):**
  1. Barra do dia, resumo e lista: iguais à fatia 1. **Sem ícone de sincronização por linha** (fora do escopo do PRD).
  2. Toast de vidro (`pratoGlass`, canto 20) acima do botão da câmera, com três zonas:
     - **Esquerda (28 pt, `@ScaledMetric`):** o anel do contador. Nas fases do Saúde ele se transforma no mesmo lugar (`matchedGeometryEffect`, id `toast-leading`): anel → `heart` contornado pulsando (gravando) → `heart.fill` com bounce (no Saúde) ou `arrow.clockwise.heart` (falhou).
     - **Centro:** linha 1 em `.subheadline.semibold` `textPrimary`; linha 2 opcional em `.footnote` `textSecondary`. Troca de texto com `.contentTransition(.opacity)` e `.animation(.snappy)`.
     - **Direita:** "Desfazer" (`.headline`, `accent`, alvo 44 × 44) enquanto a janela está aberta; "Ajustes" no lugar dele quando a janela fecha e a linha "Saúde desligado" está visível.
  3. Botão "Fotografar prato": igual.
- **Haptics:** `.success` no "Confirmar" (já existe); `.impact(.light)` quando o coração aparece (só nas 3 primeiras, RN9); nenhum haptic na falha (não é culpa do usuário e não pede ação).

**Fases do toast** (o mesmo componente, de cima para baixo no tempo):

| Fase | Esquerda | Linha 1 | Linha 2 | Direita | Duração |
|---|---|---|---|---|---|
| Esperando a permissão (só 1ª vez) | Anel cheio, parado | "Refeição salva." | "Pedindo acesso ao Apple Saúde…" | Desfazer | Até o sheet fechar |
| Contando | Anel esvaziando + segundos | "Refeição salva." | — (ou "Saúde desligado", ver estados) | Desfazer | 5 s |
| Gravando | `heart` contorno, `.symbolEffect(.pulse)` | "Refeição salva." | — | — | Até 1 s; se passar disso, o toast some e o resultado fica silencioso |
| No Apple Saúde (3 primeiras) | `heart.fill` em `healthHeart`, `.symbolEffect(.bounce)` | "No Apple Saúde" | — | — | 1,5 s |
| Falhou (1ª da sessão) | `arrow.clockwise.heart` em `warning` | "Refeição salva no Prato." | "Não consegui gravar no Apple Saúde agora; tento de novo depois." | — | 4 s (sem limite com VoiceOver: fecha com toque) |

**Estados:**

| Estado | O que aparece | Texto exato | Ação disponível |
|---|---|---|---|
| Primeira vez (pré-permissão), variante A — padrão | Refeição pousa; toast em "esperando a permissão"; 600 ms depois, sheet do sistema | Toast: "Refeição salva." / "Pedindo acesso ao Apple Saúde…" · Sheet: texto do `NSHealthUpdateUsageDescription` (ver Microcopy) | Desfazer (antes do sheet); sheet do sistema |
| Primeira vez, variante B (só se o aceite < 40%) **[PREMISSA]** | Antes do sheet, o toast cresce para um cartão de vidro com `heart.text.square` | "Mandar suas refeições para o Apple Saúde?" / "Calorias, proteína, carboidratos e gordura, com o horário da foto. Você pode mudar isso quando quiser." | **Continuar** (abre o sheet), "Agora não" (não chama o sistema; pergunta de novo só no próximo "Confirmar" de outra sessão) |
| Aceito (autorizou agora ou antes) | Contando → gravando → no Apple Saúde (3 primeiras) ou some | "Refeição salva." → "No Apple Saúde" | Desfazer durante 5 s |
| Aceito, da 4ª gravação em diante | Contando → some ao fim dos 5 s, como na fatia 1 | "Refeição salva." | Desfazer |
| Aceito em parte (ligou só alguns dos 4 itens) **[PREMISSA]** | Igual a "Aceito"; grava só os tipos liberados; detalhe fica em Ajustes | "Refeição salva." → "No Apple Saúde" | Desfazer |
| Negado agora, no sheet | Toast sem segunda linha. Não repetimos o que o usuário acabou de escolher; a sessão conta como "já avisada" | "Refeição salva no Prato." | Desfazer |
| Negado (sessão nova, 1ª refeição da sessão, RN18) | Toast com segunda linha; ao fim dos 5 s o "Desfazer" vira "Ajustes" por mais 3 s | "Refeição salva no Prato." / "O Apple Saúde está desligado para o Prato." | Desfazer; **Ajustes** (abre os Ajustes do iPhone) |
| Negado, refeições seguintes da sessão | Toast normal | "Refeição salva." | Desfazer |
| Saúde indisponível (RN6) | Toast normal, nada sobre o Saúde | "Refeição salva." | Desfazer |
| Falha ao gravar / pendente (RN11) | Fase "Falhou", só na 1ª falha da sessão; nas seguintes, toast some em silêncio | "Refeição salva no Prato." / "Não consegui gravar no Apple Saúde agora; tento de novo depois." | Nenhuma (o app tenta sozinho ao voltar a ficar ativo) |
| App fechado durante o "Desfazer" | Na volta, nada aparece; a refeição pendente é gravada uma vez, sem toast | — | — |
| Pendente e permissão ainda não respondida (app fechou com o sheet aberto) | Na volta, nada aparece e nada é pedido (RN2). No próximo "Confirmar", o sheet aparece; ao responder, a pendente é gravada (autorizou) ou vira `skipped` (negou) | — | — |
| Desfazer | Toast desce, linha sai com fade, total do dia rola para baixo | — | — |
| Carregando / vazio / erro ao carregar | Iguais à fatia 1; o Saúde não muda esses estados | Ver fatia 1 | Ver fatia 1 |
| Offline | Igual ao normal. O Saúde é local: nada depende de rede | — | — |
| Flag desligada (RN1) | Exatamente a fatia 1a: sem fase de Saúde, sem sheet | "Refeição salva." | Desfazer |

### 2. Hoje — apagar uma refeição (fatia 2a)

- **Objetivo:** apagar sem deixar sobra no Saúde, e dizer isso antes.
- **Ação principal:** "Apagar" (destrutivo) na confirmação nativa.
- **Layout:** `confirmationDialog` que já existe. O **título** continua "Apagar esta refeição?" (chave `today.delete.title`); o Saúde entra como **mensagem** do diálogo, para não mexer na chave existente e para a mensagem só existir quando for verdade.

| Estado | O que aparece | Texto exato | Ação disponível |
|---|---|---|---|
| Refeição `synced` ou `pending` | Diálogo com mensagem | "Apagar esta refeição?" / "Ela também sai do Apple Saúde." | **Apagar**, Cancelar |
| Refeição `skipped`, Saúde indisponível ou flag desligada | Diálogo sem mensagem | "Apagar esta refeição?" | **Apagar**, Cancelar |
| Sucesso | Linha sai, total rola; nenhum toast (o diálogo já avisou) | — | — |
| Erro: sem permissão para apagar (desligou depois, RN14) | Linha sai do Prato; toast informativo, sem "Desfazer", ícone `heart.slash` em `textSecondary`, 4 s | "Apagada no Prato." / "No Apple Saúde ela continua; apague por lá." | Nenhuma (fecha sozinho; com VoiceOver, fecha com toque) |
| Erro temporário ao apagar | Linha sai; nada aparece; o id entra na fila e o app tenta de novo na próxima abertura **[PREMISSA do PRD]** | — | — |
| Apagar durante a janela do "Desfazer" | Igual à fatia 1 (o toast some); nada chegou ao Saúde, nada a apagar | Mensagem do diálogo: "Ela também sai do Apple Saúde." (está `pending`) | Apagar, Cancelar |

### 3. Aviso "Completei a semana" (fatia 2c)

- **Objetivo:** contar, uma vez, que o Prato percebeu o Saúde religado e mandou o que faltava.
- **Ação principal:** nenhuma obrigatória; "OK" fecha.
- **Onde aparece:** no topo da tela que estiver ativa quando o app volta (Câmera, abaixo da pílula Hoje; Hoje, abaixo da barra do dia; Ajustes, como primeira seção). Normalmente o usuário volta para Ajustes do Prato ou para Hoje, porque saiu por um desses atalhos.
- **Layout (cartão de vidro, largura total menos 20 pt de margem, canto 20):**
  1. Esquerda: até 5 miniaturas redondas (28 pt) das refeições completadas, sobrepostas em leque. Se N > 5, a quinta vira "+N".
  2. Ao lado, `heart.fill` em `healthHeart` (24 pt).
  3. Texto em duas linhas: "Mandei suas 5 refeições desta semana para o Apple Saúde." (`.subheadline.semibold`) / "Com o horário de cada foto." (`.footnote`, `textSecondary`).
  4. Botão "OK" (texto `accent`, 44 pt).
- **Comportamento:** some sozinho depois de 6 s (sem VoiceOver) ou com "OK" / arrastar para cima. Não volta a aparecer para o mesmo religamento.

| Estado | O que aparece | Texto exato | Ação disponível |
|---|---|---|---|
| Carregando (gravando as N) | Nada. A gravação acontece em silêncio; o aviso só aparece quando todas terminam (ou quando a primeira tentativa de todas termina) | — | — |
| Sucesso, N > 1 | Cartão acima, animação do momento uau | "Mandei suas 5 refeições desta semana para o Apple Saúde." / "Com o horário de cada foto." | OK |
| Sucesso, N = 1 | Uma miniatura | "Mandei sua refeição desta semana para o Apple Saúde." / "Com o horário da foto." | OK |
| Vazio (N = 0, RN16) | **Nada aparece.** Não há convite: não existe próxima ação a sugerir e o status já está em Ajustes ("Ligado") | — | — |
| Erro parcial (algumas falharam) | O aviso conta só as que chegaram; as que falharam ficam `pending` e seguem RN11 em silêncio | "Mandei suas 3 refeições…" | OK |
| Erro total | Nada aparece; todas ficam `pending` | — | — |
| Offline | Igual ao normal | — | — |
| Sem permissão | Não se aplica (o aviso só existe porque a permissão foi dada) | — | — |
| Flag desligada | Nunca aparece | — | — |

### 4. Ajustes — seção "Apple Saúde" (fatia 2b)

- **Objetivo:** saber a qualquer hora se o Prato manda para o Saúde e como religar.
- **Ação principal:** "Abrir Ajustes do iPhone" (só quando desligado).
- **Layout:** nova seção no `Form` do `SettingsSheet`, entre "Falar resultado" e "Sobre os valores":
  1. Linha: `heart.fill` (em `healthHeart`, ou `heart.slash` em `textSecondary` quando desligado) + "Apple Saúde" + status à direita em `textSecondary` ("Ligado" em `accent`).
  2. Linha de botão (quando aplicável): "Abrir Ajustes do iPhone" (`accent`) ou "Ligar Apple Saúde".
  3. Rodapé da seção com a explicação do estado.
  4. Seção "Diagnóstico" (só Dev e QA, RN19), no fim do `Form`.

| Estado | O que aparece | Texto exato | Ação disponível |
|---|---|---|---|
| Ligado | `heart.fill` + "Ligado" em `accent` | Rodapé: "O Prato grava calorias, proteína, carboidratos e gordura de cada refeição, 5 segundos depois de você confirmar." | Nenhuma |
| Ligado, com pendentes | Igual + linha extra no rodapé | "…confirmar. %lld refeições esperando para ir ao Apple Saúde." (1: "1 refeição esperando…") | Nenhuma (o app tenta sozinho) |
| Ligado em parte **[PREMISSA]** | `heart.fill` + "Ligado em parte" | Rodapé: "Só alguns itens estão ligados. Para mandar tudo, ligue os 4 em Ajustes do iPhone > Privacidade e Segurança > Saúde > Prato." | Abrir Ajustes do iPhone |
| Desligado (negado) | `heart.slash` + "Desligado" | Rodapé: "Para ligar: Ajustes do iPhone > Privacidade e Segurança > Saúde > Prato. O que já foi gravado continua no Apple Saúde." | **Abrir Ajustes do iPhone** |
| Ainda não pedido (não determinado) | `heart` contorno + "Desligado" | Rodapé: "O Prato pede acesso quando você salvar a primeira refeição." | "Ligar Apple Saúde" (chama o sheet do sistema; pedido em contexto, iniciado pelo usuário) |
| Não disponível (RN6) | `heart.slash` + "Não disponível" | Rodapé: "O Apple Saúde não está disponível neste iPhone." | Nenhuma |
| Carregando | Status com `skeleton(isActive: true)` por até 300 ms (leitura do status é local e rápida) | — | — |
| Erro | Não se aplica: sem status confiável, mostra "Desligado" com rodapé de "Desligado" | — | — |
| Offline | Igual | — | — |
| Flag desligada (RN1) | **A seção não existe.** Ajustes fica como na fatia 1 | — | — |

**Diagnóstico (Dev/QA, RN19):** seção "Diagnóstico" com linhas `LabeledContent`, só leitura, números em `.monospacedDigit()`:
"Permissão concedida", "Permissão negada", "Gravações ok", "Gravações com falha", "Apagadas no Apple Saúde", "Completadas ao religar", "Pendentes agora". Rodapé: "Contadores só deste iPhone. Nada é enviado." Sem botão de zerar (reinstalar zera) **[PREMISSA]**.

### Sheet do sistema (Apple Saúde)

Não é desenhado por nós e não pode ser alterado. O que controlamos: **quando** aparece (sequência acima), **o texto** do `NSHealthUpdateUsageDescription` e **o que é pedido** (só escrita dos 4 tipos; o sheet lista "Energia Ingerida", "Proteína", "Carboidratos", "Gordura Total" em "Permitir que 'Prato' grave dados"). Não pedimos leitura (RN4), então a seção "ler" não aparece.

## Momento uau

**Dois momentos, um por fatia.**

**1. "Ele mandou sozinho" (2a), no toast de Hoje, nas 3 primeiras gravações:**
1. O anel do "Desfazer" chega a zero e, em vez de sumir, **se fecha num coração**: o traço do anel encolhe para o centro e o `heart` desenha-se no mesmo lugar (`matchedGeometryEffect`, id `toast-leading`, mola de 0,35 s).
2. O coração enche de rosa (`healthHeart`) com `.symbolEffect(.bounce)`; no mesmo instante, haptic `.impact(.light)`.
3. "Refeição salva." vira "No Apple Saúde" (troca de opacidade, 150 ms).
4. 1,5 s depois o toast desce.

**Por que surpreende:** a pessoa não fez nada. O "Desfazer" que ela já conhecia vira a prova de que a refeição chegou. E se ela abrir o app Saúde, vê "Arroz, feijão carioca, frango grelhado" às 12:47 (horário da foto), não "Energia: 640". Limitado a 3 vezes para não virar ruído (RN9): depois disso a confiança já está construída.

**2. "Como ele sabia?" (2c), no aviso ao voltar dos Ajustes do iPhone:**
1. O cartão desce do topo com as miniaturas das refeições da semana em leque.
2. As miniaturas deslizam, uma a uma (80 ms de intervalo), para dentro do coração; o coração dá um bounce a cada uma.
3. O número no texto rola de 0 até 5 (`.contentTransition(.numericText())`).
4. Haptic `.success` ao fim.

**Por que surpreende:** quem negou espera ter "perdido" a semana. O app percebeu a mudança sozinho e completou, com o horário de cada foto. É o momento em que o Prato deixa de ser "mais um app" e passa a alimentar o resto.

**Com Reduce Motion:** sem voo nem bounce. O coração aparece com fade de 0,2 s; as miniaturas aparecem já paradas; o número aparece direto no valor final. Haptics continuam.

## Componentes

| Componente | Novo ou reaproveitado | Onde | Observação |
|---|---|---|---|
| `UndoToast` | **Evoluído** (DesignSystem) | Hoje | Ganha `leading` configurável (anel / coração / ícone), `detail` (já existe), ação trailing opcional ("Desfazer" ou "Ajustes") e um modo "contador pausado" (anel cheio parado). Recomendação: em vez de enfiar fases no componente, o `DesignSystem` expõe `ToastLeading` (`.countdown(UndoCountdown, isPaused:)`, `.symbol(name:, color:, effect:)`) e o app decide a fase. |
| `UndoCountdown` | **Evoluído** (DesignSystem) | Hoje | Precisa de "não começou ainda" (pausado). Sugestão: `startedAt` opcional ou um `UndoCountdown.paused` com `progress = 1`. Detalhe do Pilar 3. |
| `HealthBackfillBanner` | **Novo** (feature) | Câmera, Hoje, Ajustes (sobreposto) | Miniaturas em leque + coração + texto + OK. Usa `pratoGlass`, `MealThumbnail` (reaproveitado). |
| `HealthStatusSection` | **Novo** (feature) | Ajustes | Seção do `Form` com status, botão e rodapé por estado. |
| `DiagnosticsSection` | **Novo** (feature) | Ajustes (Dev/QA) | Lista de contadores, só leitura. |
| `PratoColor.healthHeart` | **Novo token** | Toast, aviso 2c, Ajustes | `0xFF375F` (rosa do coração do Saúde no escuro). Só para o ícone, nunca para texto. Contraste ≈ 5,6:1 sobre `background` e ≈ 4,8:1 sobre `surfaceRaised` (≥ 3:1 de ícone); entra no `PaletteAccessibilityTests`. |
| `PratoColor.warning` | Reaproveitado | Toast de falha (ícone) | Já existe (0xE8B04B). |
| `confirmationDialog` de apagar | Reaproveitado | Hoje | Ganha `message:` condicional. |
| `MealRow`, `MealThumbnail` | Reaproveitados | Hoje, aviso 2c | Sem mudança na linha (sem ícone de sincronização). |
| `PermissionCard` | Reaproveitado | Só na variante B da pré-permissão | Ícone `heart.text.square`, "Continuar" / "Agora não". |
| `skeleton(isActive:)` | Reaproveitado | Status em Ajustes | — |

## Microcopy

Tom: o mesmo da fatia 1. Direto, caloroso, primeira pessoa para o app ("Mandei", "Não consegui", "tento de novo"), nunca "saúde" como benefício (RN20): "Apple Saúde" é só o nome do app. Nada de "sincronizar", "HealthKit", "amostra", "correlação" na UI.

Chaves em inglês, en (base) + pt-BR no String Catalog. Chaves já existentes estão marcadas com (existe).

| Chave | pt-BR | Onde |
|---|---|---|
| `today.saved` (existe) | Refeição salva. | Toast |
| `today.savedLocalOnly` | Refeição salva no Prato. | Toast (negado, falha) |
| `today.undo` (existe) | Desfazer | Toast |
| `today.health.asking` | Pedindo acesso ao Apple Saúde… | Toast, 1ª vez |
| `today.health.saved` | No Apple Saúde | Toast, 3 primeiras |
| `today.healthOff` | O Apple Saúde está desligado para o Prato. | Toast, negado |
| `today.settingsLink` | Ajustes | Toast, negado |
| `today.healthWriteFailed` | Não consegui gravar no Apple Saúde agora; tento de novo depois. | Toast, falha |
| `today.delete.title` (existe) | Apagar esta refeição? | Diálogo |
| `today.delete.healthMessage` | Ela também sai do Apple Saúde. | Diálogo (synced/pending) |
| `today.delete` (existe) | Apagar | Diálogo |
| `today.deleted.healthKept.title` | Apagada no Prato. | Toast, erro ao apagar |
| `today.deleted.healthKept.body` | No Apple Saúde ela continua; apague por lá. | Toast, erro ao apagar |
| `health.backfill.title %lld` | Mandei sua refeição desta semana para o Apple Saúde. / Mandei suas %lld refeições desta semana para o Apple Saúde. (plural) | Aviso 2c |
| `health.backfill.body %lld` | Com o horário da foto. / Com o horário de cada foto. (plural) | Aviso 2c |
| `action.ok` (existe) | OK | Aviso 2c |
| `health.prePermission.title` | Mandar suas refeições para o Apple Saúde? | Variante B |
| `health.prePermission.body` | Calorias, proteína, carboidratos e gordura, com o horário da foto. Você pode mudar isso quando quiser. | Variante B |
| `health.prePermission.continue` / `.notNow` | Continuar / Agora não | Variante B |
| `settings.health` | Apple Saúde | Ajustes |
| `settings.health.on` / `.partial` / `.off` / `.unavailable` | Ligado / Ligado em parte / Desligado / Não disponível | Ajustes |
| `settings.health.onFooter` | O Prato grava calorias, proteína, carboidratos e gordura de cada refeição, 5 segundos depois de você confirmar. | Ajustes |
| `settings.health.pending %lld` | %lld refeição esperando para ir ao Apple Saúde. / %lld refeições esperando para ir ao Apple Saúde. (plural) | Ajustes |
| `settings.health.partialFooter` | Só alguns itens estão ligados. Para mandar tudo, ligue os 4 em Ajustes do iPhone > Privacidade e Segurança > Saúde > Prato. | Ajustes |
| `settings.health.offFooter` | Para ligar: Ajustes do iPhone > Privacidade e Segurança > Saúde > Prato. O que já foi gravado continua no Apple Saúde. | Ajustes |
| `settings.health.notAskedFooter` | O Prato pede acesso quando você salvar a primeira refeição. | Ajustes |
| `settings.health.unavailableBody` | O Apple Saúde não está disponível neste iPhone. | Ajustes |
| `settings.health.openSettings` | Abrir Ajustes do iPhone | Ajustes |
| `settings.health.turnOn` | Ligar Apple Saúde | Ajustes (não determinado) |
| `settings.diagnostics` | Diagnóstico | Ajustes (Dev/QA) |
| `settings.diagnostics.granted` / `.denied` / `.written` / `.writeFailed` / `.deleted` / `.backfilled` / `.pending` | Permissão concedida / Permissão negada / Gravações ok / Gravações com falha / Apagadas no Apple Saúde / Completadas ao religar / Pendentes agora | Ajustes (Dev/QA) |
| `settings.diagnostics.footer` | Contadores só deste iPhone. Nada é enviado. | Ajustes (Dev/QA) |
| `today.a11y.undoAvailable` | Refeição salva. Desfazer disponível por 5 segundos. | Anúncio VoiceOver |
| `today.a11y.healthSaved` | Refeição gravada no Apple Saúde. | Anúncio VoiceOver |
| `NSHealthUpdateUsageDescription` (InfoPlist.xcstrings) | Para gravar no Apple Saúde as calorias, proteína, carboidratos e gordura das refeições que você confirmar, com o horário da foto. | Sheet do sistema |
| `NSHealthShareUsageDescription` (só se RN4 falhar em aparelho) | Para conferir e apagar as refeições que o Prato gravou. | Sheet do sistema |

Nome da refeição gravada no Saúde (`HKMetadataKeyFoodType`): nomes dos alimentos em pt-BR, como aparecem nos chips, separados por vírgula e espaço, primeira letra maiúscula só no primeiro ("Arroz, feijão carioca, frango grelhado"). Limite de 80 caracteres com "…" no fim **[PREMISSA]**.

## Acessibilidade

**VoiceOver**
- Primeira vez: o anúncio "Refeição salva." acontece ao pousar; o sheet do sistema tem a própria acessibilidade. Ao fechar o sheet, o foco vai para "Desfazer" e o anúncio `today.a11y.undoAvailable` toca; **só então** os 5 s começam (regra geral: contador corre com o toast visível, app ativo e anúncio terminado).
- Com VoiceOver, a janela do "Desfazer" é de **10 s** em vez de 5 s **[PREMISSA]** (pergunta 6 do design da fatia 1). A gravação no Saúde espera a janela, como sempre.
- Toast: um único elemento de texto ("Refeição salva no Prato. O Apple Saúde está desligado para o Prato.") + botões separados "Desfazer" e "Ajustes". O anel e o coração ficam ocultos (`accessibilityHidden`).
- "No Apple Saúde": anúncio `today.a11y.healthSaved` com prioridade baixa (não interrompe o que está sendo lido).
- Falha, "Apagada no Prato" e aviso 2c: **não somem sozinhos** com VoiceOver ligado; o foco não é roubado; o anúncio é feito uma vez; fecham com "OK" ou com o gesto de escape (dois dedos em Z).
- Aviso 2c: rótulo "Mandei suas 5 refeições desta semana para o Apple Saúde, com o horário de cada foto." As miniaturas ficam ocultas.
- Ajustes: a linha de status é um elemento só: "Apple Saúde, desligado." O rodapé é lido em seguida. O botão "Abrir Ajustes do iPhone" tem dica "Abre os Ajustes do iPhone."
- Diálogo de apagar: nativo, lê título e mensagem.

**Dynamic Type**
- Todos os textos com estilos do sistema; ícones do toast com `@ScaledMetric`.
- Em tamanhos de acessibilidade (`dynamicTypeSize.isAccessibilitySize`): o toast vira coluna (ícone + textos em cima, botões "Desfazer" / "Ajustes" embaixo, em largura total); o texto nunca trunca (`fixedSize(horizontal: false, vertical: true)`). O aviso 2c esconde as miniaturas (fica só o coração) e o texto ocupa a largura toda.
- A lista de Hoje já reserva 140 pt sob a última linha; com o toast em coluna, a reserva passa a acompanhar a altura real do toast (`onGeometryChange`) para nenhuma linha ficar embaixo dele.

**Contraste**
- `healthHeart` só em ícone, com contraste ≥ 3:1 (≈ 5,6:1 sobre `background`); entra no `PaletteAccessibilityTests`.
- O estado do Saúde nunca é só cor: ícone diferente (`heart.fill` / `heart.slash` / `heart` contorno / `arrow.clockwise.heart`) e texto.
- Toast sobre a lista: vidro com material mais opaco quando "Reduzir transparência" está ligado (já vem do `pratoGlass`).

**Reduce Motion**
- Sem `matchedGeometryEffect` anel → coração, sem bounce, sem voo das miniaturas, sem rolagem numérica. Tudo vira fade de 0,2 s. O anel do contador já atualiza 1×/s (`CountdownCircle`).
- Haptics continuam.

**Outros**
- Voice Control: rótulos visíveis = nomes dos botões ("Desfazer", "Ajustes", "OK", "Abrir Ajustes do iPhone").
- Alvos ≥ 44 × 44 pt.

## Pontos de integração Apple

| Integração | Proposta | Fatia |
|---|---|---|
| **Apple Saúde (HealthKit)** | Correlação de alimento com energia, proteína, carboidratos e gordura; data = horário da foto; `HKMetadataKeyFoodType` = nomes dos alimentos; `HKMetadataKeyExternalUUID` = id da refeição. Só escrita. | 2a |
| **App Saúde (aparência)** | Validar em aparelho como a refeição aparece em Saúde > Nutrição > Energia Ingerida (nome visível? horário?). Pergunta 2 do PRD. | 2a |
| **Widget** | Nada novo nesta fatia. Quando o widget da fatia 6 existir, ele continua lendo do Prato, não do Saúde. | — |
| **Live Activity** | Não se aplica (gravação em < 1 s, sem evento em andamento). | — |
| **App Intents / Siri** | Nada novo. Futuro `LogPlateIntent` herda a gravação no Saúde sem trabalho extra. | — |
| **Notificações** | Nenhuma. Gravações e o aviso 2c acontecem só com o app aberto (sem background delivery, fora do escopo). | — |
| **Ajustes do iPhone** | `UIApplication.openSettingsURLString` abre a página do Prato; o rodapé ensina o caminho Privacidade e Segurança > Saúde > Prato, porque não há URL pública para a tela de permissões do Saúde. | 2a / 2b |

## Plano de validação (teste com 5 pessoas)

**Perfil:** 5 adultos do perfil da fatia 1; pelo menos 3 que já usam o app Saúde (Apple Watch, app de treino ou de dieta) e pelo menos 1 usuário de VoiceOver **[PREMISSA]**. iPhone de teste com build Dev (flag ligada) e o app Saúde limpo de refeições.

**Tarefas:**
1. "Registre seu almoço." (primeira vez, permissão não determinada; sem explicar nada). Observar: lê o sheet? Toca em "Ativar Tudo"? Percebe que ainda pode desfazer depois do sheet?
2. "Você se enganou: desfaça este registro." (logo após o sheet, dentro dos 5 s). Observar: encontra o "Desfazer"? Tempo é suficiente?
3. "Registre de novo e me mostre no app Saúde onde ele foi parar." Observar: viu o coração? Encontra a refeição em Saúde > Nutrição? Reconhece pelo horário e pelos nomes?
4. "Apague essa refeição no Prato." Depois: "Ela ainda está no Saúde?" Observar: leu "Ela também sai do Apple Saúde."? Confia que saiu?
5. (Aparelho novo, nega no sheet.) "Registre outra refeição." Depois: "O Prato está mandando para o Saúde? Como você ligaria?" Observar: encontra Ajustes e o caminho até o Saúde.
6. "Ligue o Saúde e volte para o Prato." Observar a reação ao aviso 2c ("Mandei suas N refeições…"): surpresa, desconfiança, indiferença?
7. Pergunta final: "Você confiaria que tudo que registrar aqui aparece no Saúde? O que te faria confiar mais?" (valida pergunta 4 do PRD: precisa de ícone por linha?)

**O que observar:**
- Tempo e hesitação no sheet do sistema; se alguém toca "Não permitir" por medo/pressa.
- Se o "Desfazer" depois do sheet é percebido (olhar, toque) ou ignorado.
- Se o coração é notado e entendido ("foi para o Saúde") sem explicação.
- Se alguém procura um ícone de "sincronizado" na linha da refeição.
- Reação ao aviso 2c: entende de onde vieram as refeições?

**Critérios de sucesso:**
- 4 de 5 autorizam na tarefa 1 (meta do PRD ≥ 60%; abaixo de 3 de 5 → testar variante B).
- 5 de 5 conseguem desfazer na tarefa 2 depois do sheet (valida RN7).
- 4 de 5 dizem que a refeição foi para o Saúde **antes** de abrir o app Saúde (o coração funciona).
- 4 de 5 encontram a refeição no app Saúde e reconhecem pelos nomes/horário.
- 5 de 5 entendem que apagar no Prato apaga no Saúde.
- 4 de 5 descrevem como religar na tarefa 5.
- Usuário de VoiceOver desfaz dentro da janela e ouve "Refeição gravada no Apple Saúde." uma única vez.
- No máximo 1 de 5 pede ícone por linha; se 2 ou mais pedirem, abrir item para a próxima fatia.

## Mapa critério de aceite → tela/estado

| # | Cenário do PRD | Tela / estado | Fatia |
|---|---|---|---|
| 1 | Primeiro salvamento pede a permissão (RN2, RN5, RN7) | Hoje/toast: "Primeira vez (pré-permissão), variante A" + "Validação da premissa RN7" (sequência com tempos; contador só depois do sheet) | 2a |
| 2 | Gravação depois do Desfazer (RN7, RN8, RN9) | Hoje/toast: fases Contando → Gravando → No Apple Saúde; Momento uau 1; Microcopy (`HKMetadataKeyFoodType`) | 2a |
| 3 | Gravações seguintes são silenciosas (RN9) | Hoje/toast: "Aceito, da 4ª gravação em diante" | 2a |
| 4 | Desfazer não grava nada (RN12) | Hoje/toast: "Desfazer"; também "Desfazer antes do sheet" (sheet não aparece) | 2a |
| 5 | Permissão negada não bloqueia (RN3, RN5, RN18) | Hoje/toast: "Negado (sessão nova, 1ª refeição da sessão)" com "Ajustes" | 2a |
| 6 | Segundo salvamento negado na mesma sessão (RN18) | Hoje/toast: "Negado, refeições seguintes da sessão" | 2a |
| 7 | Saúde indisponível (RN6) | Hoje/toast: "Saúde indisponível"; Ajustes: "Não disponível" | 2a / 2b |
| 8 | Falha ao gravar com permissão (RN11) | Hoje/toast: fase "Falhou" e estado "Falha ao gravar / pendente"; Ajustes: "Ligado, com pendentes" | 2a |
| 9 | App fechado durante o Desfazer (RN11) | Hoje/toast: "App fechado durante o Desfazer" (silencioso) | 2a |
| 10 | Nova tentativa não duplica (RN10) | Sem UI (regra do Pilar 3); a UI garante só "sem aviso extra" | 2a |
| 11 | Apagar uma refeição sincronizada (RN13) | Hoje/apagar: "Refeição synced ou pending" (título + mensagem) | 2a |
| 12 | Apagar uma refeição que não foi para o Saúde (RN13) | Hoje/apagar: "Refeição skipped…" (só título) | 2a |
| 13 | Apagar depois de desligar o Saúde (RN14) | Hoje/apagar: "Erro: sem permissão para apagar" | 2a |
| 14 | Religar o Saúde completa a semana (RN16) | Aviso 2c: "Sucesso, N > 1"; Momento uau 2 | 2c |
| 15 | Religar sem nada para completar (RN16) | Aviso 2c: "Vazio (N = 0)" (nada aparece) | 2c |
| 16 | Status em Ajustes (RN17) | Ajustes: "Desligado (negado)" com "Abrir Ajustes do iPhone" | 2b |
| 17 | Flag desligada (RN1) | Hoje/toast, Hoje/apagar, Aviso 2c e Ajustes: estados "Flag desligada" | 2a |

Todos os 17 cenários estão cobertos. Regras sem cenário mas desenhadas: RN19 (Diagnóstico Dev/QA), RN20 (microcopy), RN15 (rodapé "O que já foi gravado continua no Apple Saúde").

### Lacunas encontradas no PRD

1. **Autorização parcial.** O sheet do sistema permite ligar só alguns dos 4 itens. O PRD não diz o que fazer. Decisão do design: gravar só os tipos liberados e mostrar "Ligado em parte" em Ajustes **[PREMISSA]**. Precisa de regra de negócio e cenário; o Pilar 3 confirma se a correlação aceita só parte dos tipos.
2. **Negar no sheet e receber logo em seguida "O Apple Saúde está desligado para o Prato."** soa como cobrança. O design não mostra a segunda linha na refeição em que o usuário acabou de negar e conta a sessão como "já avisada". RN18 precisa dessa exceção.
3. **Pendente com permissão ainda não respondida** (app fechou com o sheet aberto). Não há regra. O design: não pede na abertura (RN2), pede no próximo "Confirmar" e resolve a pendente conforme a resposta.
4. **"Desfazer" antes do sheet aparecer**: o design cancela o pedido (o sheet não aparece). Não está no PRD.
5. **RN11, "primeira falha visível"** é ambígua. O design interpreta como "uma vez por sessão".
6. **RN9, contagem das 3 primeiras:** o design conta só as confirmações **vistas** (se a gravação demorar mais de 1 s e o toast já tiver sumido, ela não conta).
7. **RN17 tem 3 estados, a UI precisa de 5:** falta "ainda não pedido" (não determinado) e "ligado em parte". O design propõe "Ligar Apple Saúde" em Ajustes no estado não determinado (pedido iniciado pelo usuário, compatível com RN2).
8. **Texto de apagar:** o PRD escreve título e mensagem numa frase só. O design separa em título existente ("Apagar esta refeição?") + mensagem nova ("Ela também sai do Apple Saúde."). Mesmo texto, chaves estáveis.
9. **Janela de "Desfazer" com VoiceOver** (10 s) não está no PRD; herdada da pergunta 6 do design da fatia 1.

## Perguntas em aberto

1. **Aceite da permissão:** a variante A (sem pré-permissão, só "Pedindo acesso ao Apple Saúde…") chega a ≥ 60%? Se o teste com 5 pessoas der menos de 3 de 5, trocar pela variante B antes do TestFlight.
2. **Autorização parcial:** gravar só os tipos liberados (padrão do design) ou tratar como desligado? Depende de a correlação aceitar subconjunto (Pilar 3, em aparelho).
3. **Abrir Ajustes do iPhone:** `openSettingsURLString` mostra "Saúde" na página do Prato no iOS 18/26? Se mostrar, simplificar o rodapé para "Ajustes do iPhone > Prato > Saúde". Confirmar em aparelho.
4. **Cor do coração (`healthHeart`, 0xFF375F):** usar o rosa do Saúde para reconhecimento imediato ou o `accent` verde-limão da marca? O design escolhe o rosa só no ícone.
5. **Janela de 10 s com VoiceOver:** confirmar no teste com o usuário de VoiceOver; se 5 s bastarem depois do anúncio, voltar para 5 s.
6. **Aviso 2c fora de Hoje:** aparece também sobre a Câmera, ou só quando o usuário abrir Hoje? O design mostra onde estiver, porque a surpresa perde força se demorar.
7. **Limite de 80 caracteres no nome da refeição no Saúde:** o app Saúde e apps de dieta truncam? Confirmar em aparelho junto com a pergunta 2 do PRD.
