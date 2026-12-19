# Só foto, sem peso — Design

> Slug: `so-foto-sem-peso` · Pilar 2 (Design UX/UI & Prototipação) · Base: [01-prd.md](01-prd.md) (PR #43) · Fatias 3a (foco), 3b e 3c · iPhone, retrato, iOS 18+ · Tema escuro (o app força `UIUserInterfaceStyle: Dark`)
>
> Herda a linguagem visual do [design da fatia 1](../foto-prato-peso-falado/02-design.md) (Prato em três fases, `ConfidenceRing`, `ConfidenceBadge`, `MacroTileStack`, `FoodChip`, `PrimaryActionButton`, `SpokenCaption`, `ReplayButton`, `MealRow`, `DaySummary`) e do [design da fatia 2](../salvar-apple-saude/02-design.md) (fases do toast de salvar, apagar, Ajustes). Não refaz telas: descreve **o que muda** no Prato (fase B e resultado só foto), em Hoje, na pílula da Câmera e em Ajustes, e o único componente novo, o seletor de porção.
>
> Protótipo navegável com dados fake: [`prototype/`](prototype/) (Views com `#Preview`, fora de qualquer target). Compila contra o `DesignSystem` (conferido com `xcodebuild` num pacote temporário, iOS Simulator, Swift 6, sem warnings). Para abrir com os textos traduzidos dos componentes do DesignSystem (selo, "kcal", macros), copie a pasta para o target do app; fora dele, esses componentes mostram a chave. Preview principal: **"Fluxo navegável (Pular peso → Hoje)"** em `SkipWeightTodayPrototype.swift`. Outros: fase B padrão, flag desligada, hábito (3c), faixa com dica de primeira vez, faixa no silencioso, erro de cálculo, com peso real depois de "Adicionar peso", Dynamic Type AX3, seletor de porção (normal, AX3, escala de cinza), Hoje com mistura, toast em 5 fases.

## Decisões de design que orientam o resto

1. **Nenhuma tela nova.** A fatia mora na fase B e na fase C do Prato, que já existem. Fluxo principal continua Câmera → Prato → Hoje.
2. **"Pular peso" é texto, "Informar peso" continua cápsula.** Na fase B há uma ação principal e uma secundária, nunca duas cápsulas. A fatia 3c só inverte quem é quem (RN8).
3. **Porção a um toque: seção "Quanto de cada" no resultado só foto** (decisão da pergunta em aberto 2 do PRD, detalhada abaixo). Uma linha por alimento escolhido, cada uma com um seletor segmentado de três opções: **Pouco · Normal · Bastante**. Mudar recalcula a faixa na hora, sem falar (RN6, RN11 do produto).
4. **A estimativa nunca se parece com peso real (RN4).** Anel tracejado, faixa, selo vazado, "~" nos macros e "~640 no centro da faixa" aparecem juntos e somem juntos. Confiança por forma, ícone e texto, nunca só por cor.
5. **Salvar não muda.** O toast de salvar, as fases do Apple Saúde, o "Desfazer", apagar e Ajustes funcionam exatamente como nas fatias 1 e 2 (RN11). A diferença fica invisível para o usuário: o Saúde recebe o valor central e os metadados de confiança (RN9).
6. **O "Pular" não é lembrado entre pratos.** Se a pessoa remove todos os chips, volta para "O que tem no prato?" e o pulo é esquecido: ao escolher alimentos de novo, cai na fase B. Cada prato pede a escolha de novo (com a ajuda da 3c para quem sempre pula).

### Decisão: porção a um toque (pergunta em aberto 2 do PRD)

| Opção | Como fica | Problema | Decisão |
|---|---|---|---|
| A. Ciclo no próprio chip (Normal → Bastante → Pouco) | Tocar no chip selecionado troca a porção | O toque no chip selecionado já **remove** o alimento (fatia 1, cenário "Remover todos os chips"). Mudar o significado do toque quebra o hábito e o VoiceOver ("toque duas vezes para remover"). A porção fica escondida num rótulo pequeno do chip. | Rejeitada |
| B. Um segmentado único sob a grade, para "o chip ativo" | Toca no chip para torná-lo ativo, depois na porção | São **dois** toques e um conceito novo ("chip ativo") que conflita de novo com tocar = remover. | Rejeitada |
| C. Toque longo no chip (como hoje) | `contextMenu` com Pouco/Normal/Bastante | Invisível. É exatamente o risco apontado no 3S do PRD: ninguém acha e a faixa fica sempre no Normal. | Mantida só como atalho |
| **D. Seção "Quanto de cada"** | No resultado só foto, entre a legenda e a grade: uma linha por alimento escolhido com `Pouco · Normal · Bastante` | Ocupa ~96 pt por alimento (3 alimentos ≈ 300 pt; eram ~52 pt com o nome ao lado, layout corrigido depois de ver no simulador). Repete o nome do alimento (que também está no chip). Aceitável: é ali que a faixa se decide, e fica perto do número. | **Escolhida** |

Detalhes da opção D:
- **Só no resultado só foto.** Com peso real a porção só redistribui os gramas entre os alimentos (D4); o total não muda e a seção seria ruído. Com peso, o toque longo e as ações do VoiceOver no chip continuam valendo.
- **Ordem das linhas = ordem em que os chips foram escolhidos** (a mesma de `items`).
- **Não aparece na fase B.** A pessoa ajusta depois de ver a faixa, quando o efeito é visível; antes disso seria uma pergunta a mais.
- **Componente novo pequeno** (`PortionSelector`, DesignSystem), sem dependência nova. Mantém a 3a em P.

## Fluxo principal

```mermaid
flowchart LR
    A[Câmera] -- "obturador" --> B[Prato · fase A: O que tem no prato?]
    B -- "toca nos chips" --> C[Prato · fase B]
    C -- "Informar peso (principal)" --> P{{Sheet Peso}}
    P -- "Calcular" --> W[Prato · resultado com peso real]
    C -- "Pular peso (texto, flag ligada)" --> R[Prato · resultado só foto: faixa + fala]
    R -- "toca em Pouco/Normal/Bastante" --> R
    R -- "Adicionar peso (3b)" --> P
    P -- "Calcular a partir da faixa" --> W
    R -- "Confirmar" --> H[Hoje: linha 450–830 kcal · Pela foto + toast]
    W -- "Confirmar" --> H
    R -- "remove todos os chips" --> B
```

Caminho mais curto sem balança (3a): **foto → 2 a 4 toques em chips → Pular peso → Confirmar**. Sem teclado. Alvo ≤ 10 s (métrica 1 do PRD).
Com o hábito (3c): **foto → chips → Ver estimativa → Confirmar**, mesma contagem, com o caminho certo já na cápsula.

## Telas

### 1. Prato — fase B com "Pular peso" (3a)

- **Objetivo:** escolher entre o número exato (com peso) e a estimativa (sem peso).
- **Ação principal:** **Informar peso** (padrão) ou **Ver estimativa** (3c, hábito).
- **Layout (de cima para baixo, só o que muda):**
  1. Barra superior, anel tracejado com "?" e chips: iguais à fatia 1.
  2. Texto sob o anel: o mesmo da fatia 1 ("Informe o peso da balança para um número mais certo."). No hábito (3c): "Sem balança, eu estimo pela porção de cada alimento."
  3. Linha "Peso · Informar": **some quando a flag está ligada** (o botão principal já abre o sheet e a linha competiria com "Pular peso"). Com a flag desligada, fica como na fatia 1.
  4. Barra de ação fixa na base, em coluna:
     - Cápsula `PrimaryActionButton` "Informar peso" (`scalemass`).
     - Logo abaixo, botão de texto "Pular peso" em `.subheadline.semibold`, cor `accent`, largura total, 44 pt de altura. Sem ícone (é o secundário).
  5. O `ScrollView` reserva ~190 pt na base (era 120) para a barra mais alta.
- **Haptic:** `.success` quando a faixa aparece (o mesmo do resultado com peso, `successCount`).
- **Transição:** "Pular peso" leva direto ao resultado só foto na mesma tela: o "?" do anel dá lugar à faixa (o anel continua tracejado, não "fecha"), o selo vazado entra com escala 0,9 → 1,0, os macros caem em sequência.

| Estado | O que aparece | Texto exato | Ação disponível |
|---|---|---|---|
| Flag desligada (RN2) | Exatamente a fatia 1a: só a cápsula, linha "Peso · Informar" visível | "Informe o peso da balança para um número mais certo." / "Informar peso" | **Informar peso** |
| Vazio — fase A (sem alimentos, RN1) | Como na fatia 1. "Pular peso" **não existe** nesta fase | "O que tem no prato?" / botão desativado "Escolha o que tem no prato" | Tocar nos chips, "+ Mais" |
| Sucesso — fase B padrão | Cápsula + texto abaixo | "Informar peso" / "Pular peso" | **Informar peso**, Pular peso |
| Sucesso — fase B hábito (3c, RN8) | Ordem invertida: cápsula "Ver estimativa" (`camera.viewfinder`), texto "Informar peso" abaixo | "Sem balança, eu estimo pela porção de cada alimento." / "Ver estimativa" / "Informar peso" | **Ver estimativa**, Informar peso |
| Hábito, primeira vez que inverte (3c) | Uma linha acima da cápsula, `sparkles` em `accent` + texto `footnote` `textSecondary`. Some ao tocar em qualquer botão e nunca mais volta para essa inversão | "Deixei a estimativa na frente: você tem pulado o peso." | As mesmas |
| Hábito desfeito (confirmou com peso) | Volta ao padrão, **sem aviso** | — | — |
| Carregando | Não se aplica: o cálculo sem peso é local e instantâneo | — | — |
| Erro | Ver "Resultado só foto · erro de cálculo" (o erro só existe depois de tocar em "Pular peso") | — | — |
| Offline | Igual. Tudo no iPhone | — | — |
| Sem permissão | Não se aplica (a câmera já foi usada; o Saúde é tratado no salvar) | — | — |

### 2. Prato — resultado só foto (3a) e "Adicionar peso" (3b)

- **Objetivo:** ver e ouvir a faixa de calorias, ajustar quanto há de cada alimento e confirmar.
- **Ação principal:** **Confirmar**.
- **Layout (de cima para baixo):**
  1. **Barra superior:** igual (Cancelar, miniatura).
  2. **Anel** `ConfidenceRing(.photo(low:high:))`: tracejado `textSecondary`, "450–830" em 40 pt arredondado, "kcal" abaixo.
  3. **Centro da faixa:** "~640 no centro da faixa" em `.footnote` `textSecondary`, com `.numericText()` (chave nova `plate.rangeCenter`, que estava no design da fatia 1 e não foi implementada).
  4. **Linha do selo:** `ConfidenceBadge(.photo)` vazado ("Estimativa pela foto", `camera.viewfinder`) e, ao lado, o link **"Adicionar peso"** (`scalemass`, `accent`, `.subheadline.semibold`, 44 pt) — **fatia 3b**. Na 3a a linha tem só o selo.
  5. **Macros:** `MacroTileStack(isApproximate: true)` → "~38 g", "~72 g", "~21 g".
  6. **Legenda da fala:** `SpokenCaption` com "Entre 450 e 830 calorias. Cerca de 38 gramas de proteína, 72 de carboidrato e 21 de gordura."
  7. **Quanto de cada (novo):** título `.headline` "Quanto de cada"; na primeira vez, a dica (ver estados); depois, uma linha por alimento em cartão `surface` (canto 16): nome em cima (`.body`), `PortionSelector` embaixo na largura toda, igual para todos os alimentos (lado a lado, "Bastante" era cortado e nomes longos empilhavam as opções).
  8. **No prato:** grade de chips igual (tocar remove/adiciona; toque longo continua oferecendo a porção).
  9. **Nota de primeiro uso** ("Os valores são estimativas…"): regra da fatia 1, inalterada.
  10. **Barra de ação:** `ReplayButton` (Ouvir de novo) + cápsula **Confirmar**.
- **Sem linha "Peso"** no resultado só foto: o caminho para o peso é o link "Adicionar peso" (3b). Na 3a, sem link, quem quiser o peso remove os chips ou cancela; aceitável porque a flag só está ligada em Dev até a 3b chegar (ver Perguntas em aberto).
- **Haptics:** `.success` quando a faixa aparece; `.selection` a cada toque no seletor de porção; `.success` quando o anel fecha na 3b.

| Estado | O que aparece | Texto exato | Ação disponível |
|---|---|---|---|
| Sucesso — faixa (caminho feliz, RN4/RN5) | Layout acima; fala automática se houver fone ou fora do silencioso (RN10 do produto) | Anel "450–830 kcal" / "~640 no centro da faixa" / selo "Estimativa pela foto" / macros "~38 g", "~72 g", "~21 g" / fala `speech.photo` | **Confirmar**, Ouvir de novo, porções, chips, Adicionar peso (3b) |
| Primeira vez (primeiro resultado só foto da vida) | Dica `PortionTip` (TipKit, estilo inline) no topo de "Quanto de cada", ícone `hand.tap` em `accent`, `xmark` para fechar. Invalidada ao fechar ou ao tocar em qualquer seletor. Convive com a nota de primeiro uso (estão em pontos diferentes da tela) | "Sem balança, eu uso a porção típica de cada alimento. Ajuste aqui se tiver mais ou menos." | Fechar dica, seletor |
| Silencioso, sem fone | Igual à fatia 1: sem voz, legenda inteira em `textSecondary` com `speaker.slash`, dica do silencioso na primeira vez | Legenda com o texto de `speech.photo` | Ouvir de novo (fala pelo alto-falante) |
| VoiceOver | Sem voz própria; um anúncio único com o texto da fala; foco no anel | "Entre 450 e 830 calorias. Cerca de 38 gramas…" | Todas |
| Recalculando (mudou porção ou chips, RN6) | Faixa, centro e macros rolam para o novo valor (`.numericText()`); legenda atualiza com `arrow.clockwise`; **sem fala**; ponto verde no "Ouvir de novo" | Ex.: arroz em Bastante → "520–970", "~750 no centro da faixa" | Ouvir de novo (fala o novo) |
| Removeu todos os chips | Volta para a fase A; faixa, selo, macros e "Quanto de cada" somem com fade; o pulo é esquecido | "O que tem no prato?" | Chips |
| Erro de cálculo (alimento sem valor na tabela) | Anel `.failed` (tracejado âmbar com triângulo), chip com `exclamationmark.triangle` (`.problem`), **sem faixa, sem macros, sem "Quanto de cada", sem fala** | "Não consegui calcular este prato." / "Tire o alimento marcado ou tente de novo." | **Tentar de novo**, remover o chip marcado |
| Adicionar peso — sheet aberto (3b) | Sheet Peso da fatia 1 sobre a faixa | "Peso da balança" / "Digite em gramas (482) ou quilos (0,482)." | Calcular, arrastar para fechar |
| Adicionar peso — peso inválido (3b) | Mensagem do sheet em âmbar, "Calcular" desativado; **a faixa atrás não muda** | "5.000 g parece demais para um prato. Confira o peso." / "Confira o peso: o Prato aceita de 50 g a 2 kg." | Corrigir |
| Adicionar peso — cancelou (3b) | Sheet desce; tudo como estava (faixa, selo, porções) | — | — |
| Adicionar peso — sucesso (3b, RN7) | Ver "Momento uau". Resultado vira "Com peso real": número único, anel contínuo verde, selo cheio, sem "~", "cerca de · ±15%", linha "Peso · 482 g" volta; "Quanto de cada" sai com fade; **sem fala**, ponto verde no "Ouvir de novo" | "640 kcal" / "Com peso real" | **Confirmar**, Ouvir de novo, editar peso |
| Carregando | Não se aplica (cálculo local) | — | — |
| Vazio | Não se aplica: sem alimentos a tela está na fase A | — | — |
| Offline | Igual | — | — |
| Sem permissão | Não se aplica | — | — |

#### Seletor de porção (`PortionSelector`)

- Trilho de vidro (`pratoGlass`, cantos arredondados) com três segmentos de texto de 36 pt (`@ScaledMetric`) + 4 pt de margem = alvo de 44 pt.
- Selecionado: pílula `accent` com texto `onAccent` semibold; não selecionado: texto `textPrimary` regular. A pílula desliza entre os segmentos (`matchedGeometryEffect`, `.snappy(0.25)`).
- Padrão de cada alimento: **Normal**.
- Em Dynamic Type de acessibilidade: a linha vira coluna (nome em cima, seletor em largura total) e, se as três palavras não couberem lado a lado, os segmentos empilham (`ViewThatFits`).
- O chip **não** ganha marcação de porção (evita texto extra na grade). A porção escolhida aparece só na seção.

### 3. Hoje — lista com refeições com peso e por estimativa (3a)

Sem mudança de layout: `MealRow` e `DaySummary` já tratam a faixa (RN10). O que esta fatia garante e ajusta:

- **Objetivo:** ver o que foi registrado hoje, com e sem balança, e um total que serve para alguma coisa.
- **Ação principal:** Fotografar prato (igual).
- **Layout (o que importa aqui):**
  1. **Resumo:** total = soma dos **valores centrais arredondados** (o mesmo que foi ao Saúde). Com pelo menos uma refeição só foto: "~1.280 kcal" e, abaixo, "inclui estimativas pela foto"; macros do resumo com "~".
  2. **Linhas:** com peso: "12:47 · 640 kcal · `scalemass.fill` Peso real"; só foto: "20:15 · 450–830 kcal · `camera.viewfinder` Pela foto". A linha só foto mostra a **faixa**, não o centro; o total mostra o centro. A diferença é explicada pelo "~" e pelo "inclui estimativas pela foto".
  3. **Pílula da Câmera:** hoje mostra "Hoje · 1.280 kcal" sem "~". **Ajuste:** com estimativa no dia, "Hoje · ~1.280 kcal" (chave nova `camera.todayPill.approx`), para a pílula não ser mais precisa do que o resumo.

| Estado | O que aparece | Texto exato | Ação disponível |
|---|---|---|---|
| Só refeições com peso | Total sem "~", sem a linha de estimativas | "1.280 kcal" | Câmera, apagar, dias |
| Mistura (peso + pela foto) | Total com "~" e a linha de estimativas; cada linha com seu selo | "~1.280 kcal" / "inclui estimativas pela foto" / "640 kcal · Peso real" / "450–830 kcal · Pela foto" | Câmera, apagar, dias |
| Só refeições pela foto | Igual à mistura | "~870 kcal" / "inclui estimativas pela foto" | Câmera, apagar, dias |
| Acabou de salvar uma refeição só foto | Linha nova no topo (voo do anel, fatia 1) e toast com as fases da fatia 2, sem diferença | Ver tabela "Salvar" abaixo | Desfazer |
| Desfez a refeição só foto | Linha sai, total rola; o "~" some se era a única estimativa | — | — |
| Apagar refeição só foto | Diálogo da fatia 2, igual | "Apagar esta refeição?" / "Ela também sai do Apple Saúde." (se `synced`/`pending`) | **Apagar**, Cancelar |
| Vazio | Como na fatia 1 | "Nada registrado hoje." / "Fotografe seu prato e ouça as calorias em segundos." | **Fotografar prato** |
| Carregando | `skeleton` como na fatia 1 | — | — |
| Erro ao carregar | Como na fatia 1 | "Não consegui abrir suas refeições." / "Seus dados continuam no iPhone. Tente de novo." | **Tentar de novo** |
| Offline | Igual | — | — |
| Flag desligada | Não muda nada: refeições só foto não podem ser criadas, mas a lista continua sabendo mostrá-las | — | — |

#### Salvar uma refeição só foto (fases do Apple Saúde, inalteradas)

Mesmo componente (`UndoToast` + `SaveToastPhase`), mesma sequência e mesmos textos da fatia 2. Nenhum texto menciona estimativa no toast: a linha já mostra a faixa e o selo.

| Fase / situação | Toast | O que vai ao Saúde (invisível na UI) |
|---|---|---|
| Primeiro salvamento (permissão não determinada) | "Refeição salva." / "Pedindo acesso ao Apple Saúde…" (anel parado) → sheet do sistema → contagem de 5 s | Depois do Desfazer, se autorizado |
| Contando (Desfazer) | "Refeição salva." + Desfazer (10 s com VoiceOver) | Nada ainda |
| Gravando | `heart` pulsando | 641 kcal, 38 g, 72 g, 21 g (centrais, sem arredondar, D7), horário da foto, nomes sem sufixo, metadados `PratoConfidence = photo`, `PratoKcalLow`, `PratoKcalHigh` |
| No Apple Saúde (3 primeiras) | `heart.fill` + "No Apple Saúde" | — |
| Saúde desligado (1ª da sessão) | "Refeição salva no Prato." / "O Apple Saúde está desligado para o Prato." + Ajustes | Nada |
| Falhou (1ª da sessão) | "Refeição salva no Prato." / "Não consegui gravar no Apple Saúde agora; tento de novo depois." | Fica `pending` |
| Saúde indisponível ou flag `healthKitSync` desligada | "Refeição salva." | Nada |
| Desfez | Toast desce, linha sai | Nada |

### 4. Ajustes (3a, mudança mínima)

- **Sobre os valores:** o texto ganha uma frase: "Sem peso, o Prato mostra uma faixa a partir da porção típica de cada alimento." (chave nova `settings.about.photo`, logo abaixo de `settings.about`).
- **Diagnóstico (Dev/QA):** três contadores novos, mesma forma da fatia 2: "Refeições com peso", "Refeições pela foto" (métrica 2) e "Adicionar peso usado" (métrica 3, entra na 3b). A seção passa a aparecer também com a flag `healthKitSync` desligada, se `skipWeight` estiver ligada **[PREMISSA]**.
- Nenhum ajuste para o usuário ligar/desligar "Pular peso" ou o hábito (RN8: ninguém configura nada).

| Estado | O que aparece | Texto exato | Ação disponível |
|---|---|---|---|
| Flag ligada | "Sobre os valores" com a frase nova; Diagnóstico com os contadores (Dev/QA) | Ver acima | — |
| Flag desligada | Igual à fatia 2 | — | — |

## Momento uau

**Principal (3b): "a faixa trava no número".** Tela Prato, no resultado só foto, logo depois de tocar em "Calcular" no sheet aberto por "Adicionar peso". Sequência (≈ 1,2 s):
1. O sheet desce; a linha "Peso · 482 g" entra no lugar do link, e o número rola até 482.
2. O anel tracejado **se fecha** num traço contínuo verde-limão (o `ConfidenceRing` já anima `dash` e cor entre `.photo` e `.weighed`).
3. A faixa "450–830" **colapsa** no número único "640" (`.numericText()`), e a fonte cresce de 40 para 56 pt.
4. O selo vazado "Estimativa pela foto" vira o selo cheio "Com peso real" com um pequeno salto (escala 0,9 → 1,0, mola); os "~" dos macros somem; "~640 no centro da faixa" vira "cerca de · ±15%".
5. "Quanto de cada" sai com fade (já não decide nada).
6. Haptic `.success` no instante em que o anel fecha. **Sem voz** (RN7/RN11 do produto); o ponto verde aparece no "Ouvir de novo".

**Por que surpreende:** a pessoa vê a incerteza virar certeza na frente dela. A faixa não é "um resultado pior", é a mesma coisa ainda aberta; o peso só fecha o anel. Ninguém precisou recomeçar.

**Menor (3a): "a faixa responde".** No seletor de porção, a pílula desliza para "Bastante" com haptic `.selection` e, no mesmo instante, "450–830" rola para "520–970", "~640" para "~750" e os macros acompanham. A pessoa entende, sem texto, que a faixa vem do que ela disse.

**"Como ele sabia?" (3c).** Depois de 3 jantares sem balança, a fase B já abre com "Ver estimativa" na cápsula e, uma única vez, a linha "Deixei a estimativa na frente: você tem pulado o peso." No almoço por quilo seguinte, ao usar o peso, a ordem volta sem aviso.

**Com Reduce Motion:** sem rolagem numérica, sem pílula deslizando, sem salto do selo: tudo vira fade de 0,2 s (o `ConfidenceRing` e o `MacroTile` já fazem isso). O anel aparece já fechado. Haptics continuam.

## Componentes

| Componente | Novo ou reaproveitado | Onde | Observação |
|---|---|---|---|
| `PortionSelector` | **Novo** (DesignSystem) | Prato, "Quanto de cada" | Trilho de vidro + 3 segmentos + pílula com `matchedGeometryEffect`; `Binding` de um enum espelho de `Portion` (o DesignSystem não depende do Core, como `ConfidenceLevel`); adjustable no VoiceOver; `ViewThatFits` em AX. Textos `plate.portion.small/.normal/.large` (já existem) entram em `DesignSystemStrings.allKeys`. |
| `PortionSection` | **Novo** (feature Plate) | Prato | Título, dica de primeira vez e linhas nome + `PortionSelector`. |
| `PortionTip` | **Novo** (feature Plate, TipKit) | Prato | Mesmo padrão de `SilentModeTip`. |
| `HabitNote` (linha "Deixei a estimativa…") | **Novo** (feature Plate) | Prato, fase B | Um `HStack` de ícone + texto; a regra de "primeira vez" fica no ViewModel/persistência (Pilar 3). |
| Botão de texto secundário ("Pular peso" / "Informar peso") | **Novo** (feature Plate) | Prato, fase B | Estilo simples; se aparecer um segundo uso, promover a `SecondaryActionButton` no DesignSystem. |
| `ConfidenceRing`, `ConfidenceBadge`, `MacroTileStack` | Reaproveitados | Prato | Já desenham faixa, tracejado, selo vazado, "~" e a transição para peso real. |
| `FoodChip`, `FoodChipGrid`, `MoreFoodChip`, `PlateFoodChip` | Reaproveitados | Prato | `contextMenu` de porção e ações do VoiceOver mantidos como atalho. |
| `PrimaryActionButton`, `ReplayButton`, `SpokenCaption`, `SilentModeTip`, `FirstUseNote` | Reaproveitados | Prato | — |
| `WeightSheet` | Reaproveitado | Prato (3b) | Cancelar mantém a faixa (já não muda nada sem peso válido). |
| `MealRow`, `MealNumbers`, `DaySummary` | Reaproveitados | Hoje | Só a ordem do rótulo de VoiceOver muda (ver Acessibilidade). |
| `TodayPill` | Reaproveitado, **ajuste** | Câmera | Variante com "~". |
| `UndoToast`, `SaveToastPhase`, `SaveToastContent` | Reaproveitados | Hoje | Sem mudança. |
| `DiagnosticsSection` | Reaproveitado, **ajuste** | Ajustes | 3 contadores novos. |

Nenhuma cor nova. Nenhum ícone fora do SF Symbols.

## Microcopy

Tom: o mesmo das fatias 1 e 2. Direto, caloroso, o app em primeira pessoa ("eu estimo", "Deixei"), nunca julga o prato (RN20), números sempre como estimativa ("Entre", "~", "cerca de"). "Pular" é neutro, não é falha: nada de "sem precisão", "menos confiável" ou "aproximado demais".

Chaves em inglês, en (base) + pt-BR no String Catalog. (existe) = já está no catálogo.

| Chave | pt-BR | en | Onde |
|---|---|---|---|
| `plate.cta.enterWeight` (existe) | Informar peso | Enter weight | Fase B |
| `plate.cta.skipWeight` | Pular peso | Skip weight | Fase B (secundário) |
| `plate.cta.seeEstimate` | Ver estimativa | See estimate | Fase B, hábito (principal) |
| `plate.hint.enterWeight` (existe) | Informe o peso da balança para um número mais certo. | — | Fase B |
| `plate.hint.estimateFirst` | Sem balança, eu estimo pela porção de cada alimento. | Without a scale, I estimate from each food's portion. | Fase B, hábito |
| `plate.habit.note` | Deixei a estimativa na frente: você tem pulado o peso. | I put the estimate first: you've been skipping the weight. | Fase B, 1ª inversão |
| `plate.a11y.skipWeight.hint` | Mostra uma faixa estimada, sem peso. | Shows an estimated range, without weight. | VoiceOver |
| `plate.a11y.enterWeight.hint` | Abre o peso da balança. | Opens the scale weight. | VoiceOver |
| `plate.rangeCenter %lld` | ~%lld no centro da faixa | ~%lld at the middle of the range | Resultado só foto |
| `plate.weight.add` | Adicionar peso | Add weight | Resultado só foto (3b) |
| `plate.a11y.addWeight.hint` | Abre o peso da balança para um número mais certo. | Opens the scale weight for a more exact number. | VoiceOver (3b) |
| `plate.portions.title` | Quanto de cada | How much of each | Resultado só foto |
| `plate.portion.small` / `.normal` / `.large` (existem) | Pouco / Normal / Bastante | Little / Normal / A lot | Seletor |
| `plate.portion.a11y.label %@` | Porção de %@ | Portion of %@ | VoiceOver |
| `plate.portion.a11y.hint` | Deslize para cima ou para baixo para mudar. | Swipe up or down to change. | VoiceOver |
| `plate.portion.tip` | Sem balança, eu uso a porção típica de cada alimento. Ajuste aqui se tiver mais ou menos. | Without a scale, I use each food's typical portion. Adjust here if you have more or less. | Dica, 1ª vez |
| `confidence.photo` / `.short` (existem) | Estimativa pela foto / Pela foto | — | Selo |
| `speech.photo` (existe) | Entre %1$lld e %2$lld calorias. Cerca de %3$lld gramas de proteína, %4$lld de carboidrato e %5$lld de gordura. | — | Fala, legenda, anúncio |
| `ring.a11y.photo` (existe) | Entre %1$lld e %2$lld calorias, estimativa pela foto. | — | VoiceOver |
| `today.meal.a11y.photo %@ %lld %lld` (existe, **muda**) | %1$@, estimativa pela foto, entre %2$lld e %3$lld calorias. | %1$@, photo estimate, between %2$lld and %3$lld calories. | VoiceOver, linha de Hoje (RN10) |
| `today.includesEstimates` (existe) | inclui estimativas pela foto | — | Resumo |
| `today.total.approx` (existe) | ~%@ kcal | — | Resumo |
| `camera.todayPill.approx %@` | Hoje · ~%@ kcal | Today · ~%@ kcal | Pílula |
| `camera.a11y.todayPill.approx %lld` | Hoje, cerca de %lld calorias, inclui estimativas. Abre a lista do dia. | Today, about %lld calories, includes estimates. Opens the day list. | VoiceOver |
| `settings.about.photo` | Sem peso, o Prato mostra uma faixa a partir da porção típica de cada alimento. | Without weight, Prato shows a range based on each food's typical portion. | Ajustes |
| `settings.diagnostics.weighedMeals` / `.photoMeals` / `.addWeightUsed` | Refeições com peso / Refeições pela foto / Adicionar peso usado | Weighed meals / Photo meals / Add weight used | Diagnóstico |

## Acessibilidade

**VoiceOver**
- Fase B: ordem anel → texto → chips → "Informar peso" → "Pular peso". Os dois botões têm dica (`plate.a11y.*.hint`). No hábito, a ordem de leitura acompanha a ordem visual ("Ver estimativa" antes de "Informar peso"); a linha "Deixei a estimativa…" é lida antes dos botões, uma vez.
- Ao aparecer a faixa: **um** anúncio com o texto de `speech.photo`, sem voz sintetizada (RN5); foco no anel ("Entre 450 e 830 calorias, estimativa pela foto.").
- Ordem do resultado: anel → "~640 no centro da faixa" → selo → "Adicionar peso" (3b) → macros ("Proteína, cerca de 38 gramas") → "Quanto de cada" (cabeçalho) → um seletor por alimento → chips → Confirmar → Ouvir de novo. A legenda fica oculta (já está no anúncio).
- **Seletor de porção:** um único elemento ajustável por alimento: "Porção de arroz, Normal. Deslize para cima ou para baixo para mudar." Deslizar para cima: Normal → Bastante; para baixo: Normal → Pouco. Os segmentos internos ficam ocultos. Mudar não anuncia o novo total (RN11); o "Ouvir de novo" ganha o valor "novo resultado".
- A dica de primeira vez é lida uma vez e tem botão "Fechar dica".
- 3b: ao fechar o anel, **nenhum** anúncio automático (RN7). Como o link "Adicionar peso" deixa de existir, o foco vai para o anel ("Cerca de 640 calorias, com peso real, margem de 15 por cento.").
- Hoje: a linha só foto lê "20:15, estimativa pela foto, entre 450 e 830 calorias." (RN10: chave `today.meal.a11y.photo` muda a ordem). O resumo lê "Cerca de 1.280 calorias, inclui estimativas pela foto."
- Voice Control: rótulos visíveis = nomes ("Pular peso", "Ver estimativa", "Adicionar peso", "Pouco", "Normal", "Bastante").

**Dynamic Type**
- Todos os textos em estilos do sistema; segmentos com `@ScaledMetric`.
- Tamanhos de acessibilidade: barra de ação entra na rolagem (já é assim), "Pular peso" fica logo abaixo da cápsula; "Quanto de cada" vira coluna e os segmentos empilham se não couberem; o anel vira texto em linha ("450–830 kcal" com o glifo tracejado de 28 pt, já no `ConfidenceRing`); "Adicionar peso" quebra para a linha de baixo do selo.
- Nada trunca: `fixedSize(horizontal: false, vertical: true)` na dica, na linha do hábito e nos nomes dos alimentos.

**Contraste**
- Sem cores novas. `onAccent` sobre `accent` (pílula do seletor) e `accent` sobre `background` (texto "Pular peso", "Adicionar peso") já passam AA em `PaletteAccessibilityTests`.
- Segmento selecionado difere por preenchimento **e** peso da fonte; preview "escala de cinza" no protótipo.
- Estimativa x peso real: forma do anel, ícone e texto do selo, "~" — nunca só cor.

**Reduce Motion**
- Sem pílula deslizando (troca com fade de 0,15 s), sem rolagem numérica, sem salto do selo, sem voo para Hoje: fade de 0,2 s. A transição da 3b vira cruzamento de opacidade.
- Haptics (`.selection`, `.success`) e fala continuam.

**Outros**
- Alvos ≥ 44 × 44 pt (segmentos com trilho, botões de texto com 44 pt de altura).
- Uso com uma mão: "Pular peso" fica na metade de baixo, logo abaixo da cápsula.

## Pontos de integração Apple

| Integração | Proposta | Fatia |
|---|---|---|
| **Apple Saúde** | Valor central (kcal, proteína, carboidratos, gordura) + metadados `PratoConfidence`, `PratoKcalLow`, `PratoKcalHigh` na correlação e nas amostras; nada visível no app Saúde (RN9). Sem nova permissão. | 3a |
| **TipKit** | `PortionTip` (primeira faixa). A linha do hábito não usa TipKit: depende de regra de negócio (RN8) e precisa aparecer exatamente na primeira inversão. | 3a / 3c |
| **App Intents / Siri** | Nada novo agora. Futuro: "Quantas calorias hoje no Prato?" deve dizer "cerca de 1.280 calorias, incluindo estimativas" quando houver refeição só foto. | Futuro |
| **Widget** | Nada novo. Quando existir (fatia 6), o total ganha "~" pela mesma regra do resumo. | — |
| **Live Activity** | Não se aplica (fluxo de segundos). | — |
| **Notificações** | Nenhuma. O hábito (3c) não vira lembrete. | — |

## Plano de validação (teste com 5 pessoas)

**Perfil:** 5 adultos que comem fora do restaurante por quilo (casa, delivery, PF) pelo menos 5 vezes por semana; pelo menos 2 que também almoçam em restaurante por quilo; pelo menos 1 usuário de VoiceOver **[PREMISSA]**. Build Dev (flag ligada) ou protótipo no aparelho.

**Onde:** em casa ou no trabalho, com um prato real e sem balança à vista; uma balança de cozinha guardada, para a tarefa 4.

**Tarefas:**
1. "Registre este prato. Você não tem balança." (sem explicar nada). Observar: acha "Pular peso"? Quanto tempo até "Confirmar"?
2. "O que esse número quer dizer?" (apontando para a faixa). Observar: entende "entre 450 e 830"? Lê "~640 no centro"? Confunde com peso real?
3. "Você pôs bem mais arroz do que o normal. Ajuste." Observar: encontra "Quanto de cada" sem procurar no chip? Percebe a faixa mudando? Espera ouvir de novo?
4. "Achei a balança: 482 g. Use." (3b). Observar a reação ao anel fechando; entende a diferença sem explicação?
5. "Abra a lista de hoje. Quanto você comeu?" (lista com um almoço com peso e o jantar pela foto). Observar: lê "~1.280"? Estranha a linha mostrar faixa e o total um número só?
6. (Aparelho com 3 refeições só foto) "Registre mais um prato." Observar: percebe a inversão? Reação à linha "Deixei a estimativa na frente…" (surpresa, desconfiança, indiferença)?
7. Pergunta final: "Você confia mais em qual dos dois registros de hoje? Por quê?"

**O que observar:**
- Tempo entre a foto e "Confirmar" (vídeo da tela).
- Se alguém toca e segura no chip procurando a porção (sinal de que a seção não foi vista).
- Se alguém toca no chip esperando mudar a porção e o remove sem querer.
- Se a palavra "Pular" soa como "fazer errado".
- Se o "~" e "inclui estimativas pela foto" são lidos.

**Critérios de sucesso:**
- 4 de 5 completam a tarefa 1 sem ajuda, mediana ≤ 10 s (≤ 15 s aceitável no protótipo).
- 4 de 5 explicam a faixa com as próprias palavras ("deve ser uns 640, pode ser mais ou menos").
- 4 de 5 ajustam a porção na tarefa 3 em ≤ 5 s, sem toque longo. Se 2 ou mais procurarem no chip, rever a posição da seção (acima da legenda).
- 5 de 5 percebem que depois do peso o número ficou "mais certo" (tarefa 4).
- 4 de 5 entendem o total "~" na tarefa 5.
- No máximo 1 de 5 reage mal à inversão da 3c; se 2 ou mais disserem que o app "escondeu" o peso, trocar a linha por algo mais explícito ou subir o gatilho para 5 refeições.
- Usuário de VoiceOver ajusta uma porção com o gesto de deslizar e ouve a faixa uma única vez.

## Mapa critério de aceite → tela/estado

| # | Cenário do PRD | Tela / estado | Fatia |
|---|---|---|---|
| 1 | Pular o peso (caminho feliz) | Prato fase B padrão → "Resultado só foto · Sucesso — faixa"; Acessibilidade (anúncio único); fala da fatia 1 (fone/silencioso) | 3a |
| 2 | Flag desligada | Prato fase B "Flag desligada" | 3a |
| 3 | Sem alimentos (vazio) | Prato fase B "Vazio — fase A" ("Pular peso" não existe) | 3a |
| 4 | Mudar a porção recalcula a faixa | Resultado só foto "Recalculando" + `PortionSelector`; Momento uau menor | 3a |
| 5 | Remover todos os alimentos no resultado | Resultado só foto "Removeu todos os chips" (volta à fase A, pulo esquecido) | 3a |
| 6 | Erro de cálculo | Resultado só foto "Erro de cálculo" (chip `.problem`, sem faixa, sem fala) | 3a |
| 7 | Adicionar peso depois da faixa (3b) | Resultado só foto "Adicionar peso — sucesso"; Momento uau principal | 3b |
| 8 | Peso inválido ao adicionar depois | Resultado só foto "Adicionar peso — peso inválido" (faixa intacta) | 3b |
| 9 | Confirmar refeição só foto com Saúde autorizado | Hoje "Mistura" + tabela "Salvar uma refeição só foto" (centrais + metadados) | 3a |
| 10 | Total do dia com estimativa | Hoje "Mistura" ("~1.280 kcal" + "inclui estimativas pela foto"); pílula com "~" | 3a |
| 11 | Desfazer refeição só foto | Hoje "Desfez a refeição só foto" + fase "Desfez" do toast | 3a |
| 12 | Hábito de pular o peso (3c) | Prato fase B "hábito", "primeira vez que inverte" e "Hábito desfeito" | 3c |

Todos os 12 cenários estão cobertos. Regras sem cenário, mas desenhadas: RN11 (apagar, permissão, falha, Saúde desligado para refeição só foto), RN10 (VoiceOver da linha), primeira vez (dica), silencioso, Ajustes ("Sobre os valores", Diagnóstico), pílula da Câmera.

### Lacunas encontradas no PRD

1. **Cancelar o sheet em 3a.** Na 3a sem a 3b não há caminho para o peso a partir da faixa. O design aceita (flag só em Dev) e recomenda não ligar a flag em QA sem a 3b.
2. **O "pular" é lembrado?** O PRD não diz o que acontece ao remover todos os chips e escolher de novo. Decisão: volta à fase B (o pulo é esquecido). Sugiro cenário.
3. **Pílula "Hoje" sem "~".** RN10 fala do resumo, mas a pílula da Câmera mostra o mesmo total sem "~". O design inclui o ajuste; sugiro estender RN10.
4. **Ordem do rótulo de VoiceOver na linha.** O PRD pede "estimativa pela foto, entre 450 e 830 calorias"; o catálogo atual diz "12:47, entre 450 e 830 calorias, pela foto." RN10 diz "já implementado", mas a frase difere. O design muda a chave.
5. **"~640 no centro da faixa"** está na RN4, mas não existe no código (`plate.rangeCenter` não está no catálogo nem no `PlateScreen`). Entra na 3a.
6. **Linha "Peso" na fase B com a flag ligada.** Não há regra; o design a esconde para não haver três caminhos (cápsula, linha, texto).
7. **Primeira vez.** O PRD não prevê explicação para a faixa. O design acrescenta uma dica única em "Quanto de cada"; sem cenário.
8. **Diagnóstico sem Saúde.** Os contadores da fatia (métricas 2 e 3) precisam aparecer mesmo com `healthKitSync` desligada; hoje a seção depende dela.

## Perguntas em aberto

1. **Posição de "Quanto de cada":** abaixo da legenda (design) ou logo abaixo do anel, antes dos macros? Decidir pelo teste (tarefa 3).
2. **Ligar `skipWeight` em QA só com 3a + 3b juntas?** O design recomenda que sim (sem a 3b, quem pula não tem como pôr o peso sem recomeçar).
3. **"Pular peso" x "Sem balança":** "Pular" pode soar como fazer errado. Alternativa a testar: "Estimar sem peso". Mantido "Pular peso" (texto do PRD) até o teste.
4. **Linha do hábito (3c):** aparece só na primeira inversão (design) ou toda vez que a ordem inverter de novo depois de voltar ao padrão? O design mostra a cada nova inversão, uma vez cada.
5. **A seção "Quanto de cada" com peso real:** fica de fora (design). Se o teste mostrar que as pessoas querem ajustar a distribuição com peso, reavaliar.
