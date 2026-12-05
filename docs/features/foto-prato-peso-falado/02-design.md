# Foto do prato com peso falado — Design

> Slug: `foto-prato-peso-falado` · Pilar 2 (Design UX/UI & Prototipação) · Base: [01-prd.md](01-prd.md) · iPhone, retrato, iOS 18+ · Tema escuro (o app força `UIUserInterfaceStyle: Dark`)
>
> Protótipo navegável com dados fake: [`prototype/`](prototype/) (Views com `#Preview`, fora de qualquer target). Para abrir, copie a pasta para um target que dependa de `DesignSystem` ou arraste os arquivos para um Playground. Preview principal: "Fluxo navegável" em `CameraScreenPrototype.swift`. Outros: níveis de confiança, fase A, sugestões da foto, só foto, silencioso, peso em quilos, peso fora da faixa, câmera negada, Hoje, dia vazio, acabou de salvar, Saúde negado.

## Decisões de design que orientam o resto

1. **Chips primeiro, foto como sugestão.** O caminho principal da fatia 1 é **escolher os alimentos por chips** numa grade curta de itens de restaurante por quilo. Quando o reconhecimento existir (fatia 1b), ele só **pré-seleciona** chips e marca esses chips como "sugerido". A tela é a mesma nos dois casos: o reconhecimento é uma melhoria, nunca um pré-requisito. Se o modelo falhar, demorar ou não existir, o usuário vê a mesma grade, sem nada pré-selecionado.
2. **O app abre na câmera.** Zero toques até a foto. A lista do dia ("Hoje") fica a um toque, numa pílula de vidro no topo da câmera, e é para lá que a refeição "voa" depois de confirmada. **[PREMISSA]** — ver Perguntas em aberto.
3. **Três telas no fluxo principal:** Câmera → Prato → Hoje. Peso, Adicionar alimento e Ajustes são *sheets* sobre a tela atual, não telas novas.
4. **A confiança tem forma, não só cor.** "Estimativa pela foto" usa anel **tracejado**, faixa de valores e selo vazado. "Com peso real" usa anel **contínuo** e fechado em verde-limão, número único e selo preenchido. Funciona para daltônicos e em escala de cinza.
5. **A fala sempre tem legenda.** O que o app fala aparece escrito na tela, com a palavra atual destacada. Quem está no silencioso, quem não ouve bem e quem está num restaurante barulhento recebe a mesma informação.

## Fluxo principal

```mermaid
flowchart LR
    A[Câmera] -- "toca no obturador" --> B[Prato: o que tem no prato?]
    B -- "toca nos chips" --> B
    B -- "toca em Informar peso" --> P{{Sheet Peso}}
    P -- "digita 482 / fotografa o visor" --> R[Prato: resultado + fala]
    B -- "Pular peso (fatia 3)" --> R
    R -- "toca em Confirmar" --> H[Hoje: refeição entra na lista + Desfazer 5 s]
    H -- "toca no botão da câmera" --> A
    A -- "pílula Hoje" --> H
```

Caminho mais curto com peso digitado (fatia 1): **foto → 2 a 4 toques em chips → Informar peso → 3 dígitos → Calcular → Confirmar**. Alvo ≤ 15 s.
Com reconhecimento (1b) e visor na mesma foto (fatia 5): **foto → Confirmar**. Dois toques.

Sheets auxiliares:

| Sheet | Aberto a partir de | Fecha com |
|---|---|---|
| Peso | Prato ("Informar peso" ou toque no valor do peso) | "Calcular" ou arrastar para baixo |
| Adicionar alimento | Prato (chip "+ Mais") | Toque num item (adiciona e fecha) |
| Ajustes | Hoje (botão `gearshape` na barra) | Arrastar para baixo |

## Telas

### 1. Câmera

- **Objetivo:** tirar a foto do prato o mais rápido possível.
- **Ação principal:** tocar no obturador.
- **Layout (de cima para baixo):**
  1. Visualização da câmera em tela cheia, sob a área segura.
  2. Topo: pílula de vidro (`pratoGlass()`) "Hoje · 1.240 kcal" à esquerda (abre Hoje). Se o dia estiver vazio: "Hoje". À direita, botão de flash (`bolt.slash` / `bolt.fill`), também em vidro.
  3. Centro: guia circular discreta (traço 1 pt, `textPrimary` 30%) com o texto "Enquadre o prato" que some depois de 2 s ou no primeiro movimento.
  4. Base, numa barra de vidro: miniatura da galeria (`photo.on.rectangle`) à esquerda, obturador no centro (círculo de 76 pt, anel branco, miolo verde-limão), espaço vazio à direita (reservado para "Modo visor" da fatia 4, ver tela Peso).
- **Haptic:** `.impact(.light)` no disparo.
- **Transição:** a foto congelada encolhe e vira a miniatura do topo da tela Prato (`matchedGeometryEffect`, id `plate-photo`).

| Estado | O que aparece | Texto exato | Ação disponível |
|---|---|---|---|
| Carregando (iniciando a câmera) | Fundo `background`, obturador em `skeleton(isActive: true)` | — | Galeria já disponível |
| Sucesso (pronta) | Layout acima | "Enquadre o prato" | Obturador, galeria, Hoje |
| Vazio | Não se aplica (a câmera nunca está vazia) | — | — |
| Erro (câmera indisponível ou falhou) | Ícone `camera.badge.ellipsis` em `textSecondary` | "A câmera não abriu." / "Feche outros apps que usam a câmera ou escolha uma foto da galeria." | **Escolher da galeria** (principal), "Tentar de novo" |
| Sem permissão (negada ou restrita) | Ícone `camera.fill` com barra, cartão de vidro centralizado | "O Prato precisa da câmera para ver seu prato." / "A foto fica só no seu iPhone." | **Abrir Ajustes** (principal), **Escolher da galeria** (secundário) |
| Permissão ainda não pedida | O pedido do sistema aparece na primeira abertura, sobre a câmera escurecida | Texto do `NSCameraUsageDescription`: "Para fotografar seu prato e o visor da balança. As fotos ficam só no seu iPhone." | Alerta do sistema |
| Offline | Igual a "Sucesso". Nada depende de rede. | — | — |

### 2. Prato (escolha dos alimentos + resultado)

É uma tela só que evolui em três fases. O botão principal na base muda de função conforme a fase, sempre com **uma** ação principal visível.

- **Objetivo:** dizer o que tem no prato e quanto pesa, e receber o número.
- **Ação principal por fase:**
  - Fase A (sem alimentos escolhidos): tocar nos chips. Botão da base desativado: "Escolha o que tem no prato".
  - Fase B (alimentos escolhidos, sem peso): **Informar peso**. Secundário em texto: "Pular peso" (só a partir da fatia 3).
  - Fase C (resultado): **Confirmar**.
- **Layout (de cima para baixo):**
  1. **Barra superior:** "Cancelar" (`xmark`, vidro) à esquerda; miniatura circular da foto (48 pt, destino do `matchedGeometryEffect`) no centro; botão "Ouvir de novo" (`speaker.wave.2.fill`, vidro) à direita, visível só na fase C.
  2. **Bloco de número (fase C):** anel de confiança (160 pt) com o número dentro.
     - *Com peso real:* "640" em `.system(size: 56, weight: .bold, design: .rounded)`, "kcal" abaixo em `.title3`. Embaixo do anel: "cerca de · ±15%" em `textSecondary`.
     - *Estimativa pela foto:* "520–760" em `.system(size: 40, weight: .semibold, design: .rounded)`, "kcal" abaixo; "~640 no centro da faixa" em `.footnote`, `textSecondary`.
     - Nas fases A e B, o lugar do anel mostra o anel tracejado vazio com "?" e o texto "Escolha os alimentos e informe o peso para ver as calorias." (fase A) ou "Informe o peso da balança para um número mais certo." (fase B).
  3. **Selo de confiança:** cápsula logo abaixo do anel (ver "Diferença visual dos níveis de confiança").
  4. **Macros (fase C):** três colunas iguais em cartões `surfaceRaised`: "Proteína 38 g", "Carboidrato 72 g", "Gordura 21 g". Sem peso, cada valor ganha "~" ("~38 g"). Em Dynamic Type de acessibilidade, as três viram linhas.
  5. **Legenda da fala (fase C):** cartão de vidro com o texto falado; enquanto fala, a palavra atual fica em `textPrimary` e o resto em `textSecondary`; ícone de onda animado à esquerda. Quando a fala não acontece (silencioso), o cartão aparece com o texto inteiro em `textSecondary` e o ícone `speaker.slash`.
  6. **Peso:** linha com `scalemass` + "Peso" + valor ("482 g", ou "Informar" em verde se vazio). Toque abre o sheet Peso.
  7. **Alimentos (chips):** título "No prato" + contador "3". Grade fluida de chips:
     - Selecionado: fundo `accent`, texto `onAccent`, ícone `checkmark`.
     - Sugerido pela foto (fatia 1b): selecionado + ícone `sparkles` no lugar do `checkmark`, rótulo de acessibilidade "sugerido pela foto".
     - Não selecionado: vidro, texto `textPrimary`.
     - Último chip: "+ Mais" abre o sheet Adicionar alimento.
     - Toque e segure num chip selecionado: menu "Pouco · Normal · Bastante" (porção relativa, usada para distribuir o peso quando não houver proporção pela foto). Padrão: Normal. **[PREMISSA]**, ver Lacunas.
     - Na fase A, a grade mostra os **12 itens mais comuns** já visíveis (Arroz, Feijão, Frango grelhado, Carne bovina, Salada verde, Farofa, Macarrão, Batata, Ovo, Legumes, Peixe, Purê) + "+ Mais".
  8. **Nota de primeiro uso (uma vez só, fase C):** cartão discreto "Os valores são estimativas para referência. O Prato não é um app médico." com "Entendi".
  9. **Barra de ação fixa na base:** botão principal cápsula em largura total, `accent` com texto `onAccent`, 56 pt de altura. Na fase C, à esquerda dele um botão menor de vidro "Ouvir de novo" se o topo estiver fora de alcance (uso com uma mão). **[PREMISSA]**: duplicar o "Ouvir de novo" no topo e na base só se o teste mostrar que o topo é difícil de alcançar; o protótipo coloca só na base.

| Estado | O que aparece | Texto exato | Ação disponível |
|---|---|---|---|
| Carregando (analisando a foto, fatia 1b) | Miniatura com varredura verde (shimmer), chips em `skeleton`, anel tracejado girando devagar | "Olhando seu prato…" | Os chips já podem ser tocados (o usuário não espera o modelo). Após 2 s sem resposta, o skeleton some e a grade normal aparece. |
| Vazio — fase A (fatia 1, sem reconhecimento) | Grade de chips sem seleção, anel com "?" | Título: "O que tem no prato?" / Botão: "Escolha o que tem no prato" (desativado) | Tocar nos chips, "+ Mais" |
| Vazio — nada reconhecido (fatia 1b, RN14) | Miniatura da foto, ícone `fork.knife` cortado, sem anel, sem número | "Não encontrei comida nesta foto." / "Tente outro ângulo, com mais luz, ou escolha os alimentos." | **Tentar de novo** (volta à câmera), **Escolher alimentos** (mostra a grade da fase A) |
| Foto ruim (escura, borrada ou muito de perto) | Faixa amarela-neutra de vidro sob a barra superior, ícone `camera.metering.unknown` | Escura: "A foto ficou escura." / Borrada: "A foto ficou tremida." / Texto comum: "As sugestões podem falhar. Você ainda pode escolher os alimentos." | **Tirar de novo** (na faixa), grade de chips continua funcionando |
| Sucesso — fase B (alimentos, sem peso) | Chips selecionados, anel tracejado com "?" | "Informe o peso da balança para um número mais certo." | **Informar peso**, "Pular peso" (fatia 3) |
| Sucesso — fase C com peso real | Número único, anel contínuo verde, selo "Com peso real", macros, legenda da fala | Fala: "Cerca de 640 calorias. 38 gramas de proteína, 72 de carboidrato e 21 de gordura." | **Confirmar**, Ouvir de novo, editar chips e peso |
| Sucesso — fase C só foto (fatia 3) | Faixa, anel tracejado, selo "Estimativa pela foto", macros com "~" | Fala: "Entre 520 e 760 calorias. Cerca de 38 gramas de proteína, 72 de carboidrato e 21 de gordura." | **Confirmar**, "Adicionar peso" (link sob o selo), Ouvir de novo |
| Recalculando (editou chips ou peso, RN11) | Números rolam para o novo valor (`contentTransition(.numericText())`), sem nova fala; a legenda é atualizada e ganha o ícone `arrow.clockwise` | Legenda atualizada com os novos números | "Ouvir de novo" ganha um ponto verde indicando que há resultado novo não ouvido |
| Removeu todos os chips na fase C | Volta para a fase A, número some com fade | "O que tem no prato?" | Chips |
| Erro de cálculo (alimento sem valor na tabela ou falha local) | Anel vermelho-neutro tracejado, sem número | "Não consegui calcular este prato." / "Tire o alimento marcado ou tente de novo." (chip problemático com `exclamationmark.triangle`) | **Tentar de novo**, remover o chip |
| Offline | Igual ao normal. Tudo acontece no iPhone. | — | — |
| Sem permissão | Não se aplica nesta tela (câmera já foi usada; Saúde é tratado no salvar) | — | — |

### Sheet: Peso

- **Objetivo:** informar o peso líquido da comida.
- **Ação principal:** **Calcular**.
- **Layout (de cima para baixo), sheet em `.height(…)` médio com vidro:**
  1. Título "Peso da balança".
  2. Campo grande centralizado, `.system(size: 48, weight: .semibold, design: .rounded)`, teclado `.decimalPad` aberto automaticamente. Placeholder "0".
  3. Linha de conversão logo abaixo, sempre visível quando há valor: "= 482 g" (RN6). Se o usuário digitou "482", mostra "482 g". Se digitou "0,482", mostra "= 482 g".
  4. Botão de vidro **"Fotografar o visor"** (`camera.viewfinder`) — fatia 4. Na fatia 1 não aparece.
  5. Nota pequena: "Use o peso que aparece na balança, já sem o prato." (RN8)
  6. Botão principal "Calcular" (desativado se vazio ou fora da faixa).

| Estado | O que aparece | Texto exato | Ação disponível |
|---|---|---|---|
| Vazio | Campo "0", conversão escondida | "Digite em gramas (482) ou quilos (0,482)." | Teclado |
| Válido | Conversão em verde-limão | "= 482 g" | **Calcular** |
| Fora da faixa (RN6) | Campo com contorno e texto de apoio em âmbar, ícone `exclamationmark.triangle`, haptic `.warning`; nenhum número é calculado nem falado | "Confira o peso: o Prato aceita de 50 g a 2 kg." (com "5000": "5.000 g parece demais para um prato. Confira o peso.") | Corrigir o valor. "Calcular" desativado. |
| Lendo o visor (fatia 4) | Câmera em retângulo largo dentro do sheet, moldura verde, texto "Aponte para o número do peso" | "Lendo o visor…" | Cancelar |
| Visor lido (fatia 4) | O número reconhecido aparece destacado na foto com caixa verde e "voa" para o campo (`matchedGeometryEffect`, id `scale-digits`); preço riscado em cinza na foto para mostrar que foi ignorado | Campo: "482 g" / Apoio: "Lido do visor. Confira antes de calcular." | **Calcular** (um toque), editar o campo |
| Visor ilegível (fatia 4, RN7) | Teclado abre com o campo vazio ou com o melhor candidato selecionado | "Não consegui ler o visor. Digite o peso." | Teclado, "Tentar de novo" |
| Dois candidatos (fatia 4, RN7) | Teclado com o melhor candidato pré-preenchido e um chip com a alternativa | "Achei dois números. É este?" + chip "0,320 kg" | Calcular, tocar no chip alternativo |
| Sem permissão de câmera (fatia 4) | Botão "Fotografar o visor" vira texto | "Sem acesso à câmera. Digite o peso." | Teclado, link "Abrir Ajustes" |

### Sheet: Adicionar alimento

- **Objetivo:** adicionar um alimento que não está entre os chips visíveis.
- **Ação principal:** tocar num item (adiciona e fecha).
- **Layout:** título "Adicionar ao prato"; lista em grade dos ~30 itens de restaurante por quilo agrupados ("Base": arroz, feijão, macarrão…; "Carnes": frango grelhado, carne bovina, linguiça, peixe…; "Acompanhamentos": farofa, batata frita, purê, legumes…; "Saladas"). No fim, em texto pequeno: "Não achou? Buscar" (busca livre como último recurso, RN13; fora da fatia 1).
- **Estados:** vazio não se aplica (lista embarcada). Busca sem resultado: "Nada com "xyz". Tente outro nome ou escolha da lista." com ação "Limpar busca".

### 3. Hoje (lista do dia)

- **Objetivo:** ver o que já foi registrado hoje e o total.
- **Ação principal:** botão da câmera (registrar mais uma refeição).
- **Layout (de cima para baixo):**
  1. Barra: "‹" dia anterior, título "Hoje" (ou "Ontem", "Seg, 30 nov"), "›" dia seguinte (desativado em hoje); `gearshape` à direita (Ajustes).
  2. **Resumo do dia:** total "1.240 kcal" grande, abaixo três macros em linha (P / C / G). Se alguma refeição do dia for só foto, o total ganha "~" e o texto "inclui estimativas pela foto".
  3. **Lista de refeições:** linha com miniatura redonda (44 pt), horário ("12:47"), calorias ("640 kcal" ou "520–760 kcal"), selo de confiança compacto (ícone + texto curto: "Peso real" / "Pela foto"). Deslizar para a esquerda: "Apagar".
  4. **Botão da câmera:** cápsula verde-limão flutuante na base, `camera.fill` + "Fotografar prato".
- **Transição de chegada:** o anel do Prato encolhe e vira a nova linha no topo da lista (`matchedGeometryEffect`, id `meal-<id>`), com haptic `.success`.

| Estado | O que aparece | Texto exato | Ação disponível |
|---|---|---|---|
| Carregando | Resumo e 3 linhas com `skeleton(isActive: true)` | — | — |
| Vazio (dia sem refeições) | Ilustração `fork.knife.circle` em verde-limão, botão da câmera maior e centralizado | "Nada registrado hoje." / "Fotografe seu prato e ouça as calorias em segundos." | **Fotografar prato** |
| Vazio (dia passado) | Mesmo ícone, menor | "Nada registrado neste dia." | **Voltar para hoje** |
| Sucesso | Layout acima | — | Câmera, apagar, navegar dias |
| Acabou de salvar | Toast de vidro na base, acima do botão da câmera, com contador circular de 5 s | "Refeição salva." + **Desfazer** | Desfazer (5 s, RN17) |
| Salvo, Saúde negado (RN18) | Mesmo toast, com uma segunda linha em `textSecondary` | "Refeição salva no Prato." / "O Apple Saúde está desligado para o Prato." + link **Ajustes** | Desfazer, Ajustes. Aparece uma vez por sessão; depois disso o aviso fica só em Ajustes do Prato. |
| Primeiro salvamento | Refeição já entra na lista; logo depois o sheet do sistema do Apple Saúde aparece | Texto do `NSHealthUpdateUsageDescription`: "Para gravar calorias, proteína, carboidratos e gordura das refeições que você confirmar." | Sheet do sistema. A lista não espera a resposta. |
| Falha ao gravar no Saúde (autorizado, mas erro) | Toast | "Refeição salva no Prato. Não consegui gravar no Apple Saúde agora; tento de novo depois." | OK. O app tenta de novo na próxima abertura. **[PREMISSA]** |
| Erro ao carregar a lista | Ícone `exclamationmark.triangle`, cartão centralizado | "Não consegui abrir suas refeições." / "Seus dados continuam no iPhone. Tente de novo." | **Tentar de novo** |
| Apagar | Confirmação nativa (`confirmationDialog`) | "Apagar esta refeição? Ela também sai do Apple Saúde." | **Apagar** (destrutivo), Cancelar |
| Offline | Igual ao normal | — | — |
| Sem permissão | Não se aplica (Saúde é tratado no toast e em Ajustes) | — | — |

### Sheet: Ajustes

- **Objetivo:** controlar fala e Saúde.
- **Ação principal:** alternar "Falar resultado".
- **Layout:** lista agrupada.
  - "Falar resultado" (toggle, padrão ligado). Rodapé: "No modo silencioso o Prato não fala, a não ser que você use fones. Você sempre pode tocar em Ouvir de novo."
  - "Apple Saúde": status "Ligado" / "Desligado" / "Não disponível". Se desligado: botão "Abrir Ajustes do iPhone".
  - "Sobre os valores": "Estimativas para referência, calculadas com a Tabela TACO (versão X). O Prato não é um app médico."
- **Estados:** sem erro possível; Saúde indisponível mostra "O Apple Saúde não está disponível neste iPhone."

### Diferença visual dos níveis de confiança

| Elemento | Estimativa pela foto | Com peso real |
|---|---|---|
| Anel | Tracejado (`StrokeStyle(lineWidth: 6, dash: [4, 8])`), `textSecondary` | Contínuo, fechado, `accent`, com leve brilho |
| Número | Faixa "520–760", fonte menor (40 pt) | Número único "640", fonte maior (56 pt) |
| Prefixo | "~" nos macros | Nenhum nos macros; "cerca de · ±15%" sob o anel |
| Selo | Cápsula vazada (contorno `textSecondary`), ícone `camera.viewfinder`, texto "Estimativa pela foto" | Cápsula cheia `accent`, ícone `scalemass.fill`, texto `onAccent` "Com peso real" |
| Peso | "Adicionar peso" (link verde) | "482 g" ao lado do selo |
| Lista do dia | Ícone `camera.viewfinder` + "Pela foto", calorias em faixa | Ícone `scalemass.fill` em verde + "Peso real", calorias em número único |
| Fala | "Entre 520 e 760 calorias. Cerca de…" | "Cerca de 640 calorias. 38 gramas…" |

A passagem de foto para peso real (quando o usuário adiciona o peso depois de ver a faixa) é animada: o tracejado "se fecha" num traço contínuo (anima `dash` para `[1, 0]` e a cor para `accent`), a faixa colapsa no número único com `.numericText()` e o selo troca com `matchedGeometryEffect`. Com Reduce Motion: cruzamento simples de opacidade.

### Fala: comportamento por contexto

| Contexto | Ao aparecer o resultado | "Ouvir de novo" | Feedback adicional |
|---|---|---|---|
| Som ligado, sem fone | Fala automaticamente (pt-BR, voz do sistema, velocidade padrão) | Fala de novo | Haptic `.success` + legenda com destaque palavra a palavra |
| Modo silencioso, sem fone | **Não fala** | Fala pelo alto-falante (pedido explícito do usuário) | Haptic `.success`; legenda completa visível com `speaker.slash`; dica única (TipKit) na primeira vez: "No silencioso eu não falo. Toque em Ouvir de novo." |
| Fone conectado (com ou sem silencioso) | Fala automaticamente no fone | Fala de novo | Haptic `.success` + legenda |
| VoiceOver ligado | **Sem fala sintetizada própria.** O resultado é anunciado uma vez pelo VoiceOver com o mesmo texto da fala (anúncio de acessibilidade), e o foco vai para o número | Também anuncia via VoiceOver, não via voz própria | Haptic `.success` |
| "Falar resultado" desligado | Não fala | Fala de novo | Haptic + legenda |
| Ligação ou outro áudio tocando | Fala abaixando o volume do outro áudio (ducking) e devolve depois; durante ligação, não fala | Fala após a ligação | Haptic + legenda |
| Editou chips ou peso (RN11) | Não fala; números rolam; ponto verde no "Ouvir de novo" | Fala o resultado novo | — |
| Usuário toca "Ouvir de novo" durante a fala | Botão vira "Parar" (`stop.fill`) e interrompe | — | — |

Textos falados (pt-BR), arredondando calorias para a dezena e macros para o grama (RN9):
- Com peso: "Cerca de 640 calorias. 38 gramas de proteína, 72 de carboidrato e 21 de gordura."
- Só foto: "Entre 520 e 760 calorias. Cerca de 38 gramas de proteína, 72 de carboidrato e 21 de gordura."
- Duração medida com a voz pt-BR padrão: ~5–6 s. Alvo ≤ 7 s.

Observação para o Pilar 3: o iOS não oferece API pública para ler a chave de silencioso. O comportamento acima pode ser obtido usando uma categoria de áudio que respeita o silencioso para a fala automática e uma que ignora o silencioso para "Ouvir de novo". Precisa ser confirmado em aparelho, inclusive com fone (ver Perguntas em aberto).

## Momento uau

**Onde:** tela Prato, na passagem da fase B para a fase C, logo depois de tocar em "Calcular" no sheet Peso (fatia 1) ou quando o visor é lido sozinho (fatias 4 e 5).

**O que o usuário vê e sente, em sequência (≈ 1,5 s):**
1. O sheet Peso desce e o valor "482 g" voa do campo para a linha de peso (`matchedGeometryEffect`).
2. O anel tracejado com "?" se fecha num traço contínuo verde-limão, como se "travasse" no número certo.
3. O número rola de 0 até 640 (`.contentTransition(.numericText())`), e os três macros caem em seguida, um a um, com 80 ms de atraso.
4. Haptic `.success` no instante em que o anel fecha.
5. A voz diz "Cerca de 640 calorias. 38 gramas de proteína…" enquanto a legenda acende palavra por palavra.
6. O selo "Com peso real" aparece com um pequeno salto (escala 0,9 → 1,0, mola).

**Por que surpreende:** ninguém espera que um app de comida use o número da balança e responda em voz. O usuário está com o prato na mão, olhando para a mesa, e ouve o resultado antes de olhar para a tela. Na fatia 4, o "como ele sabia?" é ver o número ser recortado do visor (com o preço riscado) e voar para o campo.

**Segundo momento, menor:** ao confirmar, o anel encolhe e vira a linha nova em Hoje, e o total do dia rola para o novo valor.

**Com Reduce Motion:** sem rolagem nem voo; o anel aparece já fechado com fade de 0,2 s; haptic e fala continuam (são o coração do momento e não dependem de movimento).

## Componentes

| Componente | Novo ou reaproveitado | Onde | Observação |
|---|---|---|---|
| `PratoColor` / `PratoPalette` | Reaproveitado | Todas as telas | Nenhuma cor nova obrigatória. Proposta: token `warning` (âmbar, ex.: 0xE8B04B) para peso fora da faixa e foto ruim, com teste de contraste em `PaletteAccessibilityTests`. |
| `pratoGlass(in:)` | Reaproveitado | Barras da câmera, pílula Hoje, botões de topo, legenda da fala, toasts, sheets | Liquid Glass no iOS 26, material no iOS 18 |
| `skeleton(isActive:)` | Reaproveitado | Câmera iniciando, chips analisando, Hoje carregando | — |
| `ViewState` / `AppError` | Reaproveitado | Prato e Hoje | Novos casos de erro: câmera negada, câmera indisponível, peso inválido, nada reconhecido, visor ilegível, Saúde negado, falha de cálculo (Pilar 3) |
| `ConfidenceRing` | Novo (DesignSystem) | Prato | Anel tracejado/contínuo animável, com número ou faixa dentro |
| `ConfidenceBadge` | Novo (DesignSystem) | Prato, Hoje | Dois estilos (vazado/cheio) e dois tamanhos (normal/compacto) |
| `FoodChip` + `FoodChipGrid` (layout fluido) | Novo (DesignSystem) | Prato, Adicionar alimento | Estados: selecionado, sugerido, não selecionado, com problema |
| `MacroTile` | Novo (DesignSystem) | Prato, Hoje (resumo) | Valor + rótulo, com "~" opcional |
| `SpokenCaption` | Novo (feature) | Prato | Legenda com destaque da palavra atual e ícone de estado da fala |
| `PrimaryActionButton` | Novo (DesignSystem) | Prato, Peso, Hoje vazio | Cápsula `accent` em largura total, 56 pt, estado desativado |
| `UndoToast` | Novo (DesignSystem) | Hoje | Contador circular de 5 s, linha extra opcional |
| `PermissionCard` | Novo (DesignSystem) | Câmera, Peso | Ícone, título, texto, ação principal e secundária |
| `MealRow` | Novo (feature) | Hoje | Miniatura, horário, calorias, selo compacto |

## Microcopy

Tom de voz: direto, caloroso e neutro sobre comida. Frases curtas, segunda pessoa informal ("você"), o app fala de si na primeira pessoa ("Não consegui…"). Nunca julga o prato (RN20): nada de "saudável", "ruim", "você deveria", nem termos médicos. Números sempre como estimativa ("cerca de", "entre", "~").

Todas as chaves vão para o String Catalog com en (base) + pt-BR. Abaixo, o texto pt-BR; a chave sugerida em inglês.

| Chave | pt-BR |
|---|---|
| `camera.hint` | Enquadre o prato |
| `camera.todayPill` | Hoje · %@ kcal |
| `camera.todayPill.empty` | Hoje |
| `camera.error.title` | A câmera não abriu. |
| `camera.error.body` | Feche outros apps que usam a câmera ou escolha uma foto da galeria. |
| `camera.denied.title` | O Prato precisa da câmera para ver seu prato. |
| `camera.denied.body` | A foto fica só no seu iPhone. |
| `action.openSettings` | Abrir Ajustes |
| `action.pickFromLibrary` | Escolher da galeria |
| `action.tryAgain` | Tentar de novo |
| `plate.title.choose` | O que tem no prato? |
| `plate.cta.chooseFirst` | Escolha o que tem no prato |
| `plate.cta.enterWeight` | Informar peso |
| `plate.cta.skipWeight` | Pular peso |
| `plate.cta.confirm` | Confirmar |
| `plate.analyzing` | Olhando seu prato… |
| `plate.hint.chooseFoods` | Escolha os alimentos e informe o peso para ver as calorias. |
| `plate.hint.enterWeight` | Informe o peso da balança para um número mais certo. |
| `plate.empty.title` | Não encontrei comida nesta foto. |
| `plate.empty.body` | Tente outro ângulo, com mais luz, ou escolha os alimentos. |
| `plate.empty.chooseFoods` | Escolher alimentos |
| `plate.photo.dark` | A foto ficou escura. |
| `plate.photo.blurry` | A foto ficou tremida. |
| `plate.photo.body` | As sugestões podem falhar. Você ainda pode escolher os alimentos. |
| `plate.photo.retake` | Tirar de novo |
| `plate.calcError.title` | Não consegui calcular este prato. |
| `plate.calcError.body` | Tire o alimento marcado ou tente de novo. |
| `plate.foods.title` | No prato |
| `plate.foods.more` | Mais |
| `plate.portion.small` / `.normal` / `.large` | Pouco / Normal / Bastante |
| `plate.weight.label` | Peso |
| `plate.weight.add` | Adicionar peso |
| `plate.kcal` | kcal |
| `plate.margin.weighed` | cerca de · ±%lld%% |
| `plate.rangeCenter` | ~%lld no centro da faixa |
| `macro.protein` / `.carbs` / `.fat` | Proteína / Carboidrato / Gordura |
| `confidence.photo` | Estimativa pela foto |
| `confidence.weighed` | Com peso real |
| `confidence.photo.short` | Pela foto |
| `confidence.weighed.short` | Peso real |
| `speech.replay` | Ouvir de novo |
| `speech.stop` | Parar |
| `speech.silentTip` | No silencioso eu não falo. Toque em Ouvir de novo. |
| `speech.weighed` | Cerca de %1$lld calorias. %2$lld gramas de proteína, %3$lld de carboidrato e %4$lld de gordura. |
| `speech.photo` | Entre %1$lld e %2$lld calorias. Cerca de %3$lld gramas de proteína, %4$lld de carboidrato e %5$lld de gordura. |
| `disclaimer.firstUse` | Os valores são estimativas para referência. O Prato não é um app médico. |
| `disclaimer.ok` | Entendi |
| `weight.title` | Peso da balança |
| `weight.hint` | Digite em gramas (482) ou quilos (0,482). |
| `weight.conversion` | = %lld g |
| `weight.tare` | Use o peso que aparece na balança, já sem o prato. |
| `weight.outOfRange` | Confira o peso: o Prato aceita de 50 g a 2 kg. |
| `weight.tooHigh` | %@ g parece demais para um prato. Confira o peso. |
| `weight.calculate` | Calcular |
| `weight.scan` | Fotografar o visor |
| `weight.scan.aim` | Aponte para o número do peso |
| `weight.scan.reading` | Lendo o visor… |
| `weight.scan.done` | Lido do visor. Confira antes de calcular. |
| `weight.scan.failed` | Não consegui ler o visor. Digite o peso. |
| `weight.scan.twoCandidates` | Achei dois números. É este? |
| `weight.scan.noCamera` | Sem acesso à câmera. Digite o peso. |
| `addFood.title` | Adicionar ao prato |
| `addFood.group.base` / `.meat` / `.sides` / `.salads` | Base / Carnes / Acompanhamentos / Saladas |
| `addFood.search` | Não achou? Buscar |
| `addFood.search.empty` | Nada com "%@". Tente outro nome ou escolha da lista. |
| `today.title` | Hoje |
| `today.yesterday` | Ontem |
| `today.includesEstimates` | inclui estimativas pela foto |
| `today.empty.title` | Nada registrado hoje. |
| `today.empty.body` | Fotografe seu prato e ouça as calorias em segundos. |
| `today.empty.pastTitle` | Nada registrado neste dia. |
| `today.backToToday` | Voltar para hoje |
| `today.cta.camera` | Fotografar prato |
| `today.saved` | Refeição salva. |
| `today.savedLocalOnly` | Refeição salva no Prato. |
| `today.healthOff` | O Apple Saúde está desligado para o Prato. |
| `today.healthWriteFailed` | Não consegui gravar no Apple Saúde agora; tento de novo depois. |
| `today.undo` | Desfazer |
| `today.settingsLink` | Ajustes |
| `today.loadError.title` | Não consegui abrir suas refeições. |
| `today.loadError.body` | Seus dados continuam no iPhone. Tente de novo. |
| `today.delete.confirm` | Apagar esta refeição? Ela também sai do Apple Saúde. |
| `today.delete` | Apagar |
| `settings.speak` | Falar resultado |
| `settings.speak.footer` | No modo silencioso o Prato não fala, a não ser que você use fones. Você sempre pode tocar em Ouvir de novo. |
| `settings.health` | Apple Saúde |
| `settings.health.on` / `.off` / `.unavailable` | Ligado / Desligado / Não disponível |
| `settings.health.unavailableBody` | O Apple Saúde não está disponível neste iPhone. |
| `settings.about` | Estimativas para referência, calculadas com a Tabela TACO (versão %@). O Prato não é um app médico. |
| `NSCameraUsageDescription` | Para fotografar seu prato e o visor da balança. As fotos ficam só no seu iPhone. |
| `NSHealthUpdateUsageDescription` | Para gravar calorias, proteína, carboidratos e gordura das refeições que você confirmar. |
| `NSHealthShareUsageDescription` | Para conferir e apagar as refeições que o Prato gravou. |

Nomes dos alimentos: no singular, com inicial maiúscula, sem marcas ("Frango grelhado", "Carne bovina", "Salada verde").

## Acessibilidade

**VoiceOver**
- Ordem de leitura do Prato (fase C): número/faixa → selo → macros → peso → chips → "Confirmar" → "Ouvir de novo".
- Anel + número viram um único elemento: "Cerca de 640 calorias, com peso real, margem de 15 por cento." / "Entre 520 e 760 calorias, estimativa pela foto."
- Chips: "Arroz, selecionado, botão. Toque duas vezes para remover." / "Feijão, sugerido pela foto, selecionado." / "Batata, toque duas vezes para adicionar." Ação personalizada (rotor "Ações"): "Porção: pouco, normal, bastante", em vez de depender do toque e segure.
- Ao surgir o resultado: um anúncio único com o texto da fala, sem a voz sintetizada (RN10, cenário "VoiceOver ativo"). Recalcular não anuncia sozinho; "Ouvir de novo" anuncia.
- Obturador: "Tirar foto do prato". Pílula: "Hoje, 1.240 calorias. Abre a lista do dia."
- Linha de Hoje: "12:47, 640 calorias, peso real." Ação personalizada "Apagar".
- Toast "Desfazer": quando aparece com VoiceOver, o tempo de 5 s passa a contar só depois do anúncio terminar **[PREMISSA]** e o foco vai para "Desfazer".
- Legenda da fala: oculta do VoiceOver (o conteúdo já está no anúncio e no número), para não ler duas vezes.

**Dynamic Type**
- Todos os textos usam estilos do sistema. O número principal usa `.system(size:…)` com `@ScaledMetric`, limitado a 1,6× para caber no anel; acima disso o anel some e o número vira texto grande em linha.
- Em tamanhos de acessibilidade: macros em lista vertical, chips em uma coluna, barra de ação deixa de ser fixa e entra no fluxo de rolagem.

**Contraste**
- Paleta escura já testada em `PaletteAccessibilityTests`. `accent` (0x9BE15D) sobre `background` (0x0B0B0B) e `onAccent` sobre `accent` passam AA para texto.
- O token `warning` proposto entra no mesmo teste antes de ser usado.
- Texto sobre vidro em cima da câmera: sempre `textPrimary` com sombra leve, e o vidro usa o material mais opaco quando "Reduzir transparência" está ligado.
- Confiança nunca é indicada só por cor: forma do anel (tracejado vs. contínuo), ícone e texto do selo.

**Reduce Motion**
- Sem rolagem numérica, sem voo de `matchedGeometryEffect`, sem varredura na miniatura e sem shimmer (o `skeleton` já respeita). Tudo vira fade de 0,2 s.
- Haptics e fala continuam.

**Outros**
- Alvos de toque ≥ 44 × 44 pt, inclusive os chips.
- Uso com uma mão: ações principais na metade de baixo.
- Legenda da fala ajuda pessoas surdas ou com baixa audição e ambientes barulhentos.
- Voice Control: os rótulos visíveis batem com os nomes dos botões ("Confirmar", "Ouvir de novo", "Informar peso").

## Pontos de integração Apple

| Integração | Proposta | Fatia |
|---|---|---|
| **Apple Saúde (HealthKit)** | Correlação de alimento com energia, proteína, carboidrato e gordura; permissão no primeiro salvamento; apagar sincronizado | 2 |
| **Widget** | Pequeno: total "1.240 kcal" + selo "~" se houver estimativa. Médio: total + 3 macros + botão "Fotografar prato" (deep link para a Câmera). Fundo `background`, número em `accent`. | 6 |
| **App Intents / Siri / Atalhos** | `LogPlateIntent` "Registrar prato no Prato" abre a Câmera. `TodayTotalIntent` "Quantas calorias hoje no Prato?" responde falando o total do dia (combina com a proposta de voz). | Pós-fatia 1 **[PREMISSA]** |
| **Controle (Central de Controle / botão de Ação, iOS 18)** | Controle "Fotografar prato" que abre direto na Câmera. Combina com o uso de fila: um aperto no botão de Ação e a câmera já está aberta. | Pós-fatia 1 |
| **Câmera na tela bloqueada (LockedCameraCapture, iOS 18)** | Possível no futuro; exige cuidado porque salvar no Saúde precisa do aparelho desbloqueado. Fora do escopo agora. | Futuro |
| **Live Activity** | Não se aplica: o fluxo dura segundos, não há evento em andamento. | — |
| **Notificações** | Nenhuma nesta feature. Lembretes de refeição seriam feature separada e opt-in (evita culpa e tom de "você deveria"). | — |
| **TipKit** | Dica do silencioso e dica do toque e segure nos chips (porção). | 1 |

## Plano de validação (teste com 5 pessoas)

**Perfil:** 5 adultos que almoçam em restaurante por quilo pelo menos 2 vezes por semana; pelo menos 2 que já tentaram um app de contagem e desistiram; pelo menos 1 usuário de VoiceOver ou com baixa visão **[PREMISSA]**. iPhone próprio com o protótipo (TestFlight ou Xcode Previews no aparelho).

**Onde:** de preferência num restaurante por quilo real, na hora do almoço (barulho e pressa fazem parte do teste). Alternativa: sala com balança de cozinha, prato servido e ruído de fundo gravado.

**Tarefas:**
1. "Você acabou de servir seu prato. Registre ele no app." (sem nenhuma explicação; com som ligado)
2. "Agora o app errou um alimento: troque o macarrão por batata." (observa se encontra chips e se espera ouvir de novo)
3. "Coloque o celular no silencioso e registre outro prato." (observa se percebe o haptic, a legenda e o "Ouvir de novo")
4. "A balança mostrou 5 kg por engano. Digite isso." (observa a mensagem de fora da faixa)
5. "Você não tem o peso. Registre só com a foto." (fatia 3; observa se entende a faixa e o selo)
6. "Você se arrependeu do último registro. Desfaça." (observa os 5 s)
7. Pergunta final: "Qual dos dois registros você confia mais? Por quê?" (sem apontar o selo)

**O que observar:**
- Tempo entre abrir o app e o toque em "Confirmar" (cronômetro, a partir do vídeo da tela).
- Hesitações acima de 3 s e onde acontecem (principalmente na grade de chips e no campo de peso).
- Reação à fala: surpresa, sorriso, constrangimento, olhar em volta (vergonha no restaurante).
- Se digita gramas ou quilos e se lê a conversão "= 482 g".
- Se diferencia "Estimativa pela foto" de "Com peso real" sem ajuda.
- Se tenta tocar em algo que não é tocável (o anel, a legenda).

**Critérios de sucesso:**
- 4 de 5 completam a tarefa 1 sem ajuda, com mediana ≤ 15 s (≤ 20 s aceitável no protótipo sem reconhecimento).
- 4 de 5 trocam o alimento na tarefa 2 em ≤ 10 s.
- 4 de 5 explicam com as próprias palavras a diferença entre os dois selos na pergunta 7.
- 5 de 5 entendem por que nada foi calculado na tarefa 4.
- No máximo 1 de 5 relata constrangimento com a fala; se 2 ou mais relatarem, revisar o padrão de fala automática.
- Usuário de VoiceOver ouve o resultado uma única vez e consegue confirmar sem ajuda.

## Mapa critério de aceite → tela/estado

| # | Cenário do PRD | Tela / estado | Fatia |
|---|---|---|---|
| 1 | Resultado com peso digitado (caminho feliz) | Prato, fase C com peso real; sheet Peso, estado válido; Fala: "Som ligado" e "Fone conectado" | 1 |
| 2 | Peso em quilos | Sheet Peso, estado válido: "= 482 g" antes de "Calcular" | 1 |
| 3 | Peso fora da faixa | Sheet Peso, estado fora da faixa: mensagem, "Calcular" desativado, nada calculado nem falado | 1 |
| 4 | Leitura do visor com sucesso | Sheet Peso, estado "Visor lido" (preço riscado na foto, "482 g" no campo) | 4 |
| 5 | Leitura do visor falha | Sheet Peso, estado "Visor ilegível" (teclado aberto, "Calcular" desativado até valor válido) | 4 |
| 6 | Só foto, sem peso | Prato, fase C só foto (faixa + selo "Estimativa pela foto" + fala "Entre…") | 3 |
| 7 | Nenhum alimento reconhecido | Prato, estado "Vazio — nada reconhecido" (sem número, sem fala) | 1b |
| 8 | Corrigir alimentos | Prato, estado "Recalculando" (chips; sem fala; ponto verde em "Ouvir de novo") | 1 |
| 9 | Modo silencioso sem fone | Fala: "Modo silencioso, sem fone" (sem fala, haptic, "Ouvir de novo" visível) | 1 |
| 10 | VoiceOver ativo | Fala: "VoiceOver ligado"; Acessibilidade → anúncio único | 1 |
| 11 | Confirmar e salvar com Saúde autorizado | Hoje, estado "Acabou de salvar" + `MealRow` com miniatura, horário, calorias e selo | 1 (lista) + 2 (Saúde) |
| 12 | Primeiro salvamento pede permissão do Saúde | Hoje, estado "Primeiro salvamento" (lista não espera o sheet do sistema) | 2 |
| 13 | Saúde negado | Hoje, estado "Salvo, Saúde negado" (toast discreto + link Ajustes, sem novo pedido) | 2 |
| 14 | Desfazer | Hoje, toast "Desfazer" com contador de 5 s | 1 (lista) + 2 (Saúde) |
| 15 | Câmera negada | Câmera, estado "Sem permissão" (Abrir Ajustes + Escolher da galeria) | 1 |
| 16 | Dia vazio | Hoje, estado "Vazio (dia sem refeições)" com botão da câmera em destaque | 1 |

Todos os 16 cenários estão cobertos. Regras sem cenário, mas desenhadas aqui: RN17 apagar (Hoje → Apagar), RN10 ajuste "Falar resultado" (Ajustes), RN20 nota de primeiro uso (Prato fase C), navegação por dias (Hoje), foto ruim (Prato), offline (todas as telas).

### Lacunas encontradas no PRD

1. **Fatia 1a sem reconhecimento não tem como distribuir o peso entre os alimentos.** RN4 divide o peso "pela proporção estimada na foto", que não existe sem modelo. O design propõe proporções típicas por alimento (tabela fixa) ajustáveis com "Pouco · Normal · Bastante" no chip. Precisa de regra de negócio e de cenário Gherkin.
2. **Detecção do modo silencioso.** RN10 depende de saber se o iPhone está no silencioso, e não há API pública para isso. O design assume o comportamento da categoria de áudio; precisa ser validado em aparelho (com fone e sem fone).
3. **Sem cenários para:** foto ruim, offline, apagar refeição (RN17), ajuste "Falar resultado", nota de primeiro uso (RN20), navegação por dias, e "dois candidatos" no visor (RN7). Sugiro acrescentar ao PRD.
4. **Foto da galeria e RN16:** se a foto escolhida da galeria for de ontem, a refeição vai para ontem? O design assume que sim, usando a data da foto, e mostra "Ontem, 12:47" no topo do Prato **[PREMISSA]**.
5. **Por onde o app abre** (Câmera ou Hoje) não está definido. O cenário "Câmera negada" sugere a câmera; "Dia vazio" sugere a lista. O design escolhe Câmera.
6. **Editar uma refeição já salva** não está no PRD. O design não oferece edição (só apagar e registrar de novo) nesta feature.
7. **Modo claro:** o app força o tema escuro, mas o template de PR pede "light and dark mode". Precisa decidir se o item vale para este app.

## Perguntas em aberto

1. **Abrir na Câmera ou em Hoje?** O design abre na Câmera para cortar um toque. Se o teste mostrar que as pessoas abrem o app para ver o total do dia, inverter.
2. **Fala no silencioso na primeira vez:** o PRD pergunta se o "uau" exige falar sempre na primeira vez. O design respeita o silencioso e compensa com a dica "No silencioso eu não falo…". Validar no teste (tarefa 3).
3. **Proporções sem reconhecimento:** aceitar tabela de proporções típicas + "Pouco/Normal/Bastante", ou dividir o peso em partes iguais? Afeta o erro "com peso real" na fatia 1a.
4. **Categoria de áudio e fones:** confirmar no aparelho se a fala automática com fone toca mesmo com a chave de silencioso ligada, e se "Ouvir de novo" pode ignorar o silencioso.
5. **Quais 12 alimentos aparecem de saída na grade** e quais ~30 entram na lista completa? Depende da cobertura da TACO e, no futuro, do que o modelo reconhece.
6. **Desfazer com VoiceOver:** 5 s é pouco para quem usa leitor de tela. Estender para "até o anúncio terminar + 5 s" ou manter 5 s fixos?
7. **Token de cor `warning`:** criar no DesignSystem (com teste de contraste) ou usar só ícone e texto `textPrimary` para avisos?
8. **Voz pt-BR ausente:** se a voz pt-BR não estiver no aparelho (raro), cair para legenda sem fala ou usar a voz do idioma do sistema?
