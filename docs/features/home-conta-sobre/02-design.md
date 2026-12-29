# Home, Conta e Sobre — Design

> Slug: `home-conta-sobre` · Pilar 2 (Design UX/UI & Prototipação) · Base: [01-prd.md](01-prd.md), versão 2 · iPhone, retrato, iOS 18+ · só modo escuro
>
> **Fatias 1 a 4 prontas para programar.** Das fatias 5 a 11, só o que evita refazer. O reconhecimento da comida pela foto (`so-a-foto`) está fora: a pessoa continua escolhendo os alimentos.
>
> Direção visual: as 12 telas aprovadas pelo dono em 28/12/2026. Onde este documento difere delas ou do PRD, está em [Mudanças propostas](#mudanças-propostas). Contrastes e ângulos foram calculados. O anel e a tela Saúde foram desenhados em um protótipo SwiftUI descartável, no Mac; **nada foi conferido ainda no simulador nem com texto grande**.

## Decisões que orientam o resto

1. **Um anel só, do começo ao fim.** O anel da entrada vira a primeira barra do questionário, volta cheio no resultado, esvazia e passa a ser o dia na home.
2. **Um lugar para cada número.** O que falta fica no topo; o que já foi comido, no centro do anel.
3. **Sem meta não é uma versão pior.** Mesma home, com anel de contorno e pratos distribuídos em volta. Nada parece incompleto.
4. **O motivo aparece no resultado, uma vez.** Quem não recebe meta lê uma explicação curta e segue.
5. **A comida nunca muda a cor.** Âmbar só para "confira este campo" e falha do app. `destructive` só para apagar.

## Fluxo

```mermaid
flowchart LR
    E[Entrada] --> D{Já decidiu a meta?}
    U[Abrir o app, já usava] --> D
    D -- não --> O[1 Objetivo]
    D -- sim --> H[Home]
    O -- Perder ou Manter --> C[2 Consentimento]
    O -- Acompanhar --> H
    C -- Aceito --> M[2 Medidas]
    C -- Agora não --> H
    M -- 18 ou mais --> R[3 Rotina]
    M -- menor de 18 --> X[Resultado sem meta]
    R --> S[4 Saúde]
    S --> G[Resultado]
    G -- Começar --> H
    X -- Começar --> H
    H -- botão de câmera --> F[Câmera] --> P[Prato: escolher alimentos] -- Confirmar --> H
```

"Pular", em Objetivo, Medidas, Rotina e Saúde, leva à home sem meta.

| Quem | O que vê |
|---|---|
| **Novo** | Entrada → Objetivo. O nome, se a Apple o entregou, já está no título |
| **Já usava, primeira abertura com `dailyGoal`** | Objetivo direto, sem passar pela entrada, com a linha "Suas refeições continuam aqui." |
| **Já decidiu** | Home. Nunca mais vê o questionário sozinho |
| **Fechou no meio** | Objetivo, vazio |
| **Apagou os dados** | Fica sem meta. O questionário não volta sozinho; refaz em Ajustes ou Conta |

### Destino conforme as flags

| `home` | `dailyGoal` | Depois da entrada | Depois do questionário |
|---|---|---|---|
| não | não | Câmera, como hoje | — |
| não | sim (fatias 1 e 2, em Dev) | Questionário | Câmera; onde se lê "Home" no fluxo, é a câmera |
| sim | não | Home sem meta | — |
| sim | sim | Questionário | Home |

### Transição do anel

| De → para | O que acontece | Duração |
|---|---|---|
| Entrada → Objetivo | O anel encolhe até a primeira barra de progresso e some; a barra acende da esquerda para a direita | 0,35 s |
| Entrada → Home (já decidiu, ou `dailyGoal` desligada) | O anel cresce até o lugar do anel da home. Com meta, abre até o total do dia; sem meta, afina até o contorno | 0,35 s |
| Entrada → Câmera (`home` desligada, já decidiu) | A de hoje: vira o obturador | 0,35 s |
| Saúde → Resultado | O anel se desenha de 0 a 100% e o número conta até a meta; haptic `.success` ao fechar | 0,7 s |
| Resultado → Home | O anel vai de 202 a 296 pt e **esvazia no sentido contrário**: agora é o dia, para encher. Se já há refeições hoje, para no total | 0,6 s |
| Resultado → Câmera (fatias 1 e 2) | Vira o obturador, como na entrada | 0,35 s |
| Pular → Home | Fade | 0,2 s |
| Home → Câmera | O botão de câmera vai para o lugar do obturador. A câmera começa a ligar no toque, sem esperar a animação | 0,3 s |

- `PlateHandoff` hoje só conhece o obturador. Passa a receber um destino genérico: posição, diâmetro, espessura, progresso e preenchimento.
- Da resposta na entrada até a tela seguinte: ≤ 1 s, sem contar o "Olá, Ana" de 0,9 s.
- **Reduzir Movimento:** todas viram fade de 0,2 s; o anel e o número já aparecem no valor final; haptics continuam.

## Medidas e estilos comuns

Base 390 × 844 pt.

| Item | Valor |
|---|---|
| Margem lateral | 24 |
| Título de tela | `.largeTitle` bold, `textPrimary`; na home, `.title` bold |
| Apoio | `.body`, `textSecondary`, 8 abaixo do título |
| Cartão | `surfaceRaised`, raio 24, 14 entre cartões, 20 de margem interna |
| Rodapé explicativo | `.footnote`, `textSecondary` |
| Números grandes | Arredondados e em negrito, como em `ConfidenceRing` |
| Ação principal | `PrimaryActionButton`, fixo na base com `safeAreaInset`, 56 de altura, 8 da borda segura |
| Ação em texto | `.headline`, `accent`, alvo de 44 |

**Cabeçalho do questionário:** uma linha de 44 pt com voltar (`chevron.left`, 44 × 44, ausente em Objetivo), quatro barras (5 de altura, 8 entre elas, `accent` nas feitas e na atual, `textSecondary` a 25% nas demais) e **Pular** (`accent`). Consentimento e Medidas usam o passo 2. Voltar mantém as respostas na memória; arrastar da borda também volta.

## Telas do questionário (fatia 1)

Estados comuns às telas de escolha: nada vem marcado; "Continuar" fica desativado até haver escolha; tudo funciona offline; não há carregamento nem permissão do sistema.

### 1. Objetivo

- **Objetivo:** saber o que a pessoa busca. **Ação principal:** Continuar.
- **Layout:** cabeçalho; título (com ou sem nome); apoio; três `ChoiceCard`; botão.

| Cartão | Ícone | Título | Apoio |
|---|---|---|---|
| Perder | `chart.line.downtrend.xyaxis` | Perder peso | Devagar e com cuidado |
| Acompanhar | `clock` | Acompanhar o que como | Só quero entender meus hábitos |
| Manter | `checkmark` | Manter minha dieta | Quero continuar com o peso que tenho |

| Estado | O que muda |
|---|---|
| Acompanhar marcado | O botão vira **Começar**: não há mais perguntas |
| Sem nome, ou o nome chega depois | "O que você busca?" Não troca com a tela já aberta |
| Já usava o app | Rodapé: "Suas refeições continuam aqui." |
| Não deu para guardar "Acompanhar" ou "Pular" | Segue para a home, que é igual; a pergunta volta na próxima abertura |

### 2a. Consentimento

- **Objetivo:** pedir a autorização antes do primeiro dado. **Ação principal:** Aceito.
- **Layout:** cabeçalho sem "Pular"; ícone `lock` de 40 em `accent`; título; texto da RN4 em `.body`, `textPrimary`; "Ficam só neste iPhone."; rodapé; base com **Aceito** e **Agora não** (texto, 44).
- "Agora não" vale como pular. O rodapé diz, antes do toque, que o app continua funcionando.
- Voltar daqui e escolher "Acompanhar" não pede consentimento. Aceitar, voltar e avançar não pergunta de novo. Nada é gravado até "Começar".

### 2b. Medidas

- **Objetivo:** informar idade, altura, peso e sexo. **Ação principal:** Continuar.
- **Layout:** título; apoio; grade 2 × 2 de `MeasureCell` (164 × 97, 14 entre elas): **Idade, Altura / Peso, Sexo**; mensagem de erro, se houver; linha com `lock`; botão.
- **Célula:** rótulo `.subheadline` em `textSecondary`; valor 32 pt arredondado; unidade `.headline` em `textSecondary`. Vazia: "0" em `textSecondary` a 60% e a unidade. Em foco: borda `accent` de 2. A célula inteira é o alvo.
- **Sexo:** a célula abre um `Menu` com Feminino, Masculino e Prefiro não dizer. Vazia: "Escolher", em `accent`. Valor em `.title3`, até duas linhas. Rodapé: "A fórmula usa o sexo para estimar o gasto do corpo."

**Teclado e números**

| Campo | Teclado | Aceita | Guarda | Limites |
|---|---|---|---|---|
| Idade | `.numberPad` | até 3 dígitos | anos inteiros | 1 a 120 |
| Altura | `.decimalPad` | "165", "1,65", "1.65", "1,7" | cm inteiros | 120 a 230 |
| Peso | `.decimalPad` | "68", "68,1", "68.1" | uma casa | 30 a 300 |

- Vírgula e ponto valem como decimal nos dois idiomas. Um separador só; outro é ignorado. Sem separador de milhar.
- **Altura:** valor menor que 3 é metro: multiplica por 100 e arredonda para cm. Ao sair do campo, "1,65" vira "165 cm" na célula, com cruzamento de opacidade. "1,7" é 170. "1" é 100 cm e "16" é 16 cm: pedem conferência.
- **Peso:** no máximo uma casa ao digitar; texto colado com mais casas é arredondado.
- Colar qualquer coisa que não seja número não muda o campo.
- O teclado não abre sozinho: a pessoa vê a tela inteira antes.
- Com o teclado aberto, o botão da base fica acima dele e muda: **Próximo** em Idade e Altura, **Pronto** em Peso (fecha o teclado). Sem barra extra. A tela rola até o campo e a mensagem.

| Estado | O que aparece | Texto exato | Ação |
|---|---|---|---|
| Vazio | Quatro células vazias, botão ativo | "Uso só para fazer as contas." | Tocar em um campo |
| Inválido, ao sair do campo preenchido ou em Continuar | Borda `warning` de 2 em cada célula errada; abaixo da grade, `exclamationmark.triangle` e a mensagem da primeira; haptic `.warning` | `goal.error.*` | Corrigir. A mensagem some quando o valor fica válido |
| Continuar com campo vazio | O mesmo, com foco no primeiro campo que falta | `goal.error.*` do campo | Preencher |
| **Menor de 18** (idade de 1 a 17, ao sair do campo) | Altura, Peso e Sexo recolhem e são limpos | "Para menores de 18, não preciso das outras medidas." | **Continuar** → resultado de menor de 18. Corrigir a idade traz os campos vazios |
| **Medidas apagadas** (marcou uma situação em Saúde e voltou, por exemplo ao trocar para "Nenhuma delas") | Células vazias; acima da grade, `info.circle` e a frase em `textPrimary`, sem cor de erro. Nunca diz o motivo | `goal.measures.cleared` | Preencher. A frase some no primeiro campo preenchido |
| Sucesso | Rotina | — | — |

Enquanto a pessoa digita não há erro: o "1" de "18" não pode recolher a tela.

### 3. Rotina

- **Objetivo:** estimar o gasto do dia. **Ação principal:** Continuar.
- **Layout:** título; apoio; quatro `ChoiceCard`; rodapé "Trabalha em pé ou com esforço? Escolha um nível acima."; botão.

| Fator | Ícone | Título | Apoio |
|---|---|---|---|
| 1,2 | `chair` | Quase não me mexo | Nenhum dia de exercício |
| 1,375 | `figure.walk` | Me mexo um pouco | 1 ou 2 dias de exercício |
| 1,55 | `bicycle` | Me mexo bem | 3 a 5 dias de exercício |
| 1,725 | `bolt` | Me mexo muito | 6 ou 7 dias de exercício |

### 4. Saúde

- **Objetivo:** não sugerir uma meta que não serve para a pessoa. **Ação principal:** Ver meu resultado.
- **Layout:** título; apoio; quatro `ChoiceCard`; rodapé; botão. A lista de condições fica **inteira** no cartão, sem "ver mais": quem tem uma delas precisa se reconhecer antes de marcar "Nenhuma delas".

| Ícone | Título | Apoio |
|---|---|---|
| `checkmark` | Nenhuma delas | Pode calcular minha meta |
| `stroller` | Gestante ou amamentando | — |
| `heart` | Condição de saúde | Diabetes, rim, coração, fígado, câncer, transtorno alimentar atual ou passado, cirurgia bariátrica, remédio para emagrecer, diurético ou limite de líquidos indicado por médico |
| `hand.raised` | Prefiro não responder | — |

Rodapé: "Nas outras três, o Prato registra o que você come, mas não dá meta. Quem define é seu médico ou nutricionista. Não guardo qual você marcou."

Nesta tela os cartões sem apoio têm altura mínima de 64. Em 390 × 844 os quatro cartões aparecem sem rolar e só o rodapé pode ficar abaixo; em aparelhos menores a tela rola. O botão fica sempre visível.

## Resultado (fatias 1 e 2)

- **Objetivo:** dizer de quanto a pessoa precisa e de onde veio o número. **Ação principal:** Começar.
- **Layout com meta, de cima para baixo:**
  1. Linha de 44 com voltar (corrigir respostas). Sem barras e sem "Pular".
  2. Título centralizado, `.title` bold: "Seu ponto de partida, Ana".
  3. `PlateMark` de 202 (148 em tela baixa), fechado; dentro, "cerca de", número de 52 e "kcal por dia".
  4. Explicação, só nos casos da tabela abaixo (`.subheadline`, `textSecondary`).
  5. Cartão do IMC (**fatia 2**; antes dela o espaço não existe).
  6. Cartão de três linhas: "Seu corpo gasta parado", "Com a sua rotina", "Água para beber". Rótulo em `textSecondary`, valor `.headline` em `textPrimary`, separador de 1 pt.
  7. "É uma estimativa e não substitui um médico ou nutricionista." e o botão em texto **Como calculamos** (44 de alvo, sublinhado).
  8. **Começar**.

Cada valor do cartão leva "cerca de" no VoiceOver; na tela, a frase do item 7 vale para todos.

| Caso | Anel | Explicação | IMC | Gastos | Água |
|---|---|---|---|---|---|
| Com meta, com redução | Meta | — | Sim | Sim | Sim |
| Manter | Meta | — | Sim | Sim, "Com a sua rotina" igual à meta | Sim |
| Perder, IMC de 18,5 a < 20 | Meta | `goal.result.noCut` | Sim | Idem | Sim |
| Perder, 60 anos ou mais | Meta | `goal.result.noCut60` | Escala de 60+ | Idem | Sim |
| IMC baixo | Contorno com talheres, sem número | `goal.result.lowBMI` | Sim | Não | Sim |
| IMC ≥ 40 | Contorno com talheres | `goal.result.highBMI` | Sim | Não | Sim |
| Saúde (as três respostas) | Contorno com talheres | `goal.result.health` e `goal.result.healthWater` | Não | Não | Não |
| Menor de 18 | Contorno com talheres | `goal.result.minor` | Não | Não | Não |

Sem meta, a explicação sobe para `.body` em `textPrimary`, logo abaixo do anel, e o título continua. "Como calculamos" aparece em todos os casos.

| Estado | O que aparece | Texto exato | Ação |
|---|---|---|---|
| Carregando | Não existe: a conta é imediata | — | — |
| Guardando | O botão não aceita segundo toque; sem indicador se durar menos de 0,3 s | — | — |
| **Falha ao guardar** | Aviso no lugar do item 7, no molde de `LoginErrorNotice`; o foco vai para ele | "Não consegui guardar suas respostas neste iPhone. Nada foi salvo." | **Tentar de novo** (também no botão da base) ou **Seguir sem meta** |
| Offline | Igual | — | — |

"Seguir sem meta" leva à home; na próxima abertura o questionário volta, porque nada foi guardado.

### IMC (fatia 2)

- **Cartão:** "Seu IMC" à esquerda; à direita "24,9 · Adequado", tudo em `textPrimary`. Abaixo, a escala.
- **Escala:** altura 8, cantos arredondados, 2 entre trechos, linear de **15 a 40**. Marcador: círculo de 14 em `textPrimary` com contorno de 3 na cor do cartão. Fora da faixa, o marcador para na ponta.
- **Números sob os limites:** `.footnote`, `textSecondary`.

| Idade | Trechos e cores | Limites |
|---|---|---|
| 18 a 59 | Baixo peso `scaleLow` · Adequado `accent` · Sobrepeso `warning` · Obesidade `scaleHigh` | 18,5 · 25 · 30 |
| 60 ou mais | Baixo peso `scaleLow` · Adequado `accent` · Sobrepeso `warning` | 22 · 27 |

- A classificação não recebe a cor da faixa: verde soaria como elogio e laranja como alerta. O marcador, os limites e o texto dizem o mesmo sem depender da cor.
- Nas idades de 60 ou mais, linha extra: "Faixas para 60 anos ou mais."

### Como calculamos

`sheet` com `NavigationStack`, título e **OK**. Texto local, seções com título `.headline` e corpo `.body`. É igual para todos e não mostra dados da pessoa. Textos em Microcopy, "Como calculamos".

### Ajustes > Minha estimativa (fatia 1)

Seção na `SettingsSheet`, depois de "Conta". Deixa de existir na fatia 5, quando Conta assume.

| Estado | Linhas |
|---|---|
| Com meta | "Por dia" → "cerca de 1.650 kcal e 1,6 L" · **Refazer respostas** · **Como calculamos** · **Apagar meus dados** (`destructive`) |
| Sem meta por IMC | "Por dia" → "sem meta de calorias, 1,6 L" · as mesmas ações |
| Sem meta por idade ou saúde | "Sem estimativa. Combine suas metas com um profissional." · **Refazer respostas** · **Apagar meus dados** |
| Pulou, recusou ou acompanha | **Calcular minha estimativa** · **Como calculamos** |

- **Refazer** abre o questionário em tela cheia, já preenchido com o que está guardado; Saúde vem sempre em branco. No lugar de "Pular" há **Cancelar**, que mantém as respostas antigas. O consentimento só volta se foi retirado.
- **Apagar meus dados:** `confirmationDialog` com `goal.delete.*`. Falha: alerta "Não consegui apagar seus dados." com **Tentar de novo** e Cancelar; a seção continua como estava.

## Home (fatias 3 e 4)

- **Objetivo:** mostrar de quanto a pessoa precisa, quanto já comeu e onde fotografar. **Ação principal:** o botão de câmera.
- **Layout, de cima para baixo:**
  1. **Topo:** linha pequena (`.subheadline`, `textSecondary`), título (`.title` bold, até 3 linhas) e **avatar** à direita (`PlateMark` fechado de 48 com a inicial; sem nome, `person.fill`). O avatar abre Ajustes até a fatia 5 e Conta depois.
  2. **Anel** (`DayRing`), 24 abaixo.
  3. **Água**, 24 abaixo: na fatia 3, só com meta e dia vazio, um cartão **sem botão**. O botão e o contador chegam na fatia 7.
  4. **Convite** (dia vazio) ou **refeições**, a mais recente primeiro.
  5. **Macros do dia**, no fim da lista: uma linha `.footnote`, `textSecondary`: "Proteína 52 g · Carboidrato 120 g · Gordura 38 g", com "~" se houver estimativa pela foto.
  6. **Barra fixa de 104:** dia anterior (`chevron.left` e "Anterior") · **botão de câmera** de 88 · próximo dia (`chevron.right` e "Próximo"). Hoje, o lado direito fica vazio. O conteúdo rola por baixo, com degradê para `background`.
- O aviso de desfazer fica acima da barra. Os avisos do Apple Saúde e de sessão encerrada entram 12 abaixo do topo, sem cobrir o avatar.

**Botão de câmera:** o obturador da câmera em 88: borda `textPrimary` de 4, folga de 5, círculo `accent` de 70 com `camera.fill` em `onAccent`. No dia vazio, um brilho verde suave e parado em volta.

### Estados de hoje, com meta de 1.650

| Estado | Linha pequena | Título | Centro do anel | Abaixo |
|---|---|---|---|---|
| **Vazio** | "Bom dia, Ana." | "Para hoje, você precisa de" | "cerca de" / "1.650" / "kcal" | Água: "1,6 L de água", "cerca de 6 copos". Convite: "Fotografe o café da manhã e eu começo a contar." |
| **Durante** (falta mais de 50) | "Para hoje, ainda faltam" | "580 kcal" | "Hoje" / "1.070" / "de cerca de 1.650 kcal" | Refeições |
| **Perto** (até 50, para mais ou menos) | — | "Você está perto da sua estimativa de hoje." | Igual | Refeições |
| **Acima** (mais de 50) | — | "Hoje ficou acima da estimativa." e, em `.subheadline`, "Um dia não define nada." | Igual | Refeições |
| **Com estimativa pela foto** | Igual ao caso | "~580 kcal" | "~1.070" | A linha da refeição mostra a faixa |

### Hoje, sem meta

| Estado | Título | Centro do anel | Abaixo |
|---|---|---|---|
| **Vazio** | "Fotografe sua primeira refeição de hoje." (linha pequena: saudação) | Talheres, sem número | — |
| **Com refeições** | "Boa tarde, Ana." | "Hoje" / "1.070" / "kcal" | Refeições |

Nada de "faltam", porcentagem, barra ou convite para criar meta. O mesmo vale para IMC baixo e IMC ≥ 40, que só ganham a meta de água, na fatia 7.

### Demais estados

| Estado | O que aparece | Texto exato | Ação |
|---|---|---|---|
| Carregando | Depois de 0,3 s, trilho do anel e três linhas em `skeleton` | — | Câmera ativa |
| **Erro ao ler as refeições** | Saudação e `PermissionCard`; sem anel, total ou "faltam" | "Não consegui abrir suas refeições." / "Seus dados continuam no iPhone. Tente de novo." | **Tentar de novo**; câmera ativa |
| Erro ao ler a meta | Home sem meta e uma linha com `exclamationmark.triangle` | "Não consegui abrir sua meta." | **Tentar de novo** |
| Armazenamento temporário | `TemporaryStorageBanner`, como hoje | (existe) | — |
| Offline, sem permissão | Não mudam nada. A permissão da câmera só é pedida na câmera | — | — |
| **Dia anterior** | Linha pequena vazia; título "Ontem" ou "sáb., 26 de dez."; centro "Total" / "1.070" / "de cerca de 1.650 kcal", com a meta daquele dia | Nunca há frase de "faltam", "perto" ou "acima" | Voltar para hoje, câmera |
| Dia anterior vazio | Só o contorno | "Nada registrado neste dia." | **Voltar para hoje** |

**Virada do dia:** ao voltar ao app em outro dia, ou à meia-noite com a home aberta, ela mostra hoje, vazio, com fade de 0,2 s. Diálogo de apagar aberto é fechado. Câmera e prato em andamento não são interrompidos.

**Saudação:** Bom dia, 5h às 11h59; Boa tarde, 12h às 17h59; Boa noite, 18h às 4h59. Sem nome: "Bom dia." **Convite do dia vazio:** usa os horários da RN29; fora deles, "Fotografe sua refeição e eu começo a contar."

### Linha da refeição

- Miniatura de 44, nomes dos alimentos (`.headline`, até 2 linhas), hora (`.subheadline`, `textSecondary`) e calorias à direita (`.headline`).
- Nomes na ordem escolhida: até três, "Arroz, feijão e frango grelhado"; mais que isso, "Arroz, feijão e mais 2". Alimento que saiu do catálogo não entra; sem nenhum nome, "Refeição".
- Pela foto: calorias "~640 kcal" (o centro, para a soma bater com o anel) e, junto à hora, "12:40 · entre 450 e 830". O `ConfidenceBadge` sai da linha.
- Apagar: arrastar, tocar e segurar, ou ação do VoiceOver. A confirmação atual não muda.

### Salvar e desfazer

| t | O que acontece |
|---|---|
| 0 | A home surge com o total **anterior** |
| 0–450 ms | (Fatia 4) A foto do prato voa da tela do prato até o lugar dela no anel |
| 450–950 ms | O trecho cresce até a foto; o total e o que falta contam juntos; haptic `.success` |
| Depois | `UndoToast` atual. **Desfazer** recolhe o trecho e os números em 0,3 s |

Na fatia 3 só o arco cresce. Se a posição da foto não for conhecida, ela aparece no lugar com fade. Mudança de estado (por exemplo, para "perto") troca o título com cruzamento de opacidade.

## Geometria do anel

### Tamanhos

| Onde | Diâmetro | Espessura | Miniatura | Folga em volta | Raio do centro do traço | Número no centro |
|---|---|---|---|---|---|---|
| Padrão | menor entre 296 e largura − 94 | 16 | 54 | 7 | (diâmetro − 16) ÷ 2 | 62 |
| Tela baixa (área útil < 560) | 220 | 12 | 44 | 7 | 104 | 40 |
| Texto de acessibilidade | 160 | 10 | 32 | 4 | 75 | fora do anel |

Na tela baixa, "de cerca de 1.650 kcal" quebra em duas linhas: em uma só, encosta nas fotos.

A miniatura passa da borda do anel: reservar (miniatura − espessura) ÷ 2 em volta, 19 no padrão. O trilho é `accent` a 22%, como em `PlateMark`.

### Com meta

1. Base = o maior entre a meta e o total do dia. Ângulo de cada refeição = 360° × calorias ÷ base, usando o mesmo valor arredondado da lista.
2. Começa no topo, sentido horário, em ordem de horário. Cor única, `accent`. Entre um trecho e outro, 3 pt de `background`.
3. A miniatura fica no **fim** do trecho, com a folga cortando o arco.
4. Acima da meta, a base é o total: o anel fecha e a última miniatura fica no topo. Sem segunda volta, marca de limite ou outra cor.
5. Vazio: só o trilho, sem o ponto verde que aparece na imagem 06; com zero comido não há arco.
6. Refeição de 0 kcal tem miniatura e nenhum trecho.

Exemplo do PRD (320, 610 e 140 de 1.650): fins em 69,8°, 202,9° e 233,5°; anel 65% cheio. Com mais 480, a quarta fica em 338,2°.

### Miniaturas que se sobrepõem

Distância mínima entre centros = 2 × arcsen((miniatura + 4) ÷ (2 × raio)): **23,9°** no padrão (cerca de 110 kcal numa meta de 1.650), 26,7° na tela baixa, 27,8° no texto de acessibilidade.

1. Percorrer da refeição **mais recente** para a mais antiga. A mais recente fica sempre no lugar exato.
2. Se a anterior está a menos da distância mínima do centro do último grupo, entra nele. Senão, abre um grupo no próprio fim de trecho.
3. O grupo mostra a foto mais recente e um selo com a quantidade: 20 de altura, `textPrimary` com número `onAccent`, embaixo à direita.
4. **Volta pelo topo:** se o primeiro e o último grupo ficarem perto demais, o primeiro se junta ao segundo. Só com dois grupos, viram um. Repetir até caber.
5. Os trechos nunca mudam: agrupar afeta só as fotos. Todas aparecem na lista.

Com isso há no máximo 15 fotos no anel padrão, sem sobreposição, com qualquer número de refeições.

| Teste | Fins | Fotos |
|---|---|---|
| 320, 610, 140 (meta 1.650) | 69,8° / 202,9° / 233,5° | 3 |
| 320, 610, 10 | 69,8° / 202,9° / 205,1° | 2: a primeira e um grupo de 2 em 205,1° |
| 90, 100, 610 | 19,6° / 41,5° / 174,5° | 2: grupo de 2 em 41,5° e a de 174,5° |
| 10, 320, 1.300 | 2,2° / 72° / 355,6° | 2: a de 2,2° se junta à de 72° |

### Sem meta

- Contorno de 2 pt, `textSecondary` a 40%, completo e fixo, no mesmo diâmetro.
- Miniaturas **igualmente distribuídas** (360° ÷ quantidade), a primeira no topo. Assim o anel parece sempre completo e não pode ser lido como progresso. Uma refeição nova redistribui as outras em 0,4 s.
- Até 8 posições. Da nona em diante, as mais antigas viram um grupo no topo.

### Sem foto

Círculo `surfaceRaised` com `fork.knife` em `textSecondary` e contorno de 1 em `textSecondary` a 40%, para não sumir no fundo.

## Momento uau

**Fatia 4, o prato vira o dia.** Ao confirmar, a foto que a pessoa acabou de tirar voa para o anel e fecha a parte dela, enquanto "faltam 580" conta até "faltam 100", com haptic. Ela não lê um gráfico: reconhece o almoço dela.

**Fatia 1, menor:** no resultado o anel do ícone volta cheio com o número; ao tocar em "Começar", ele se esvazia e vira o dia.

O uau principal do PRD, o app falar o total do dia, vem na fatia 8.

## Componentes

| Componente | Situação | Onde | Observação |
|---|---|---|---|
| `PrimaryActionButton`, `PermissionCard`, `UndoToast`, `skeleton`, `PratoColor`, `pratoGlass()` | Reaproveitados | Várias | Sem mudança |
| `PlateMark`, `PlateCutlery` | Reaproveitados | Resultado, avatar, vazio | O anel sem meta não usa `PlateMark`: ele não pode encher |
| `MealThumbnail` | Reaproveitado, ajuste | Anel e lista | Contorno na versão sem foto |
| `MealRow`, `DayBar`, `DaySummaryHeader` | Ajuste | Home | Continuam como estão com `home` desligada |
| `PlateHandoff` | Ajuste | Transições | Destino genérico |
| Obturador da `CameraScreen` | **Extrair** como `ShutterButton` | Câmera e home | Diâmetro 76 ou 88, ícone opcional |
| `DayRing` e `DayRingLayout` | **Novos** (DesignSystem) | Home, fim do dia | `DayRingLayout` é Swift puro: ângulos e grupos testados sem tela |
| `ChoiceCard` | **Novo** (DesignSystem) | Objetivo, Rotina, Saúde | Altura mínima 92; ícone 28 em `accent`; marcado: borda `accent` de 2,5 **e** `checkmark.circle.fill`; haptic `.selection` |
| `MeasureCell` | **Novo** (DesignSystem) | Medidas; Conta e Semana depois | Número ou menu |
| `StepBar` | **Novo** (DesignSystem) | Questionário | Quatro passos |
| `BMIScale` | **Novo** (DesignSystem) | Resultado; Conta depois | Recebe limites, valor e trechos |
| `ValueRow` | **Novo** (DesignSystem) | Resultado; fim do dia e Conta depois | Rótulo e valor; empilha no texto de acessibilidade |
| Leitura de idade, altura e peso | **Nova** (Core) | Medidas | No molde de `WeightInput`, com regras próprias |

**Tokens novos em `PratoPalette`:** `scaleLow` `#6CB8F0` (também a água, na fatia 7) e `scaleHigh` `#E07B4F`. Só gráficos, nunca texto. Entram em `PaletteAccessibilityTests` com mínimo de 3:1.

## Microcopy

Tom do app: primeira pessoa, frases curtas, sem elogio nem cobrança. Números sempre formatados no idioma. **(existe)** = já está no catálogo.

### Questionário

| Chave | pt-BR | en |
|---|---|---|
| `action.continue` | Continuar | Continue |
| `action.next` | Próximo | Next |
| `action.done` | Pronto | Done |
| `action.back` | Voltar | Back |
| `goal.skip` | Pular | Skip |
| `goal.a11y.skip` | Pular perguntas | Skip questions |
| `goal.a11y.step %lld %lld` | Passo %1$lld de %2$lld | Step %1$lld of %2$lld |
| `goal.start` | Começar | Get Started |
| `goal.objective.title` | O que você busca? | What are you looking for? |
| `goal.objective.title.named %@` | O que você busca, %@? | What are you looking for, %@? |
| `goal.objective.body` | Quatro perguntas rápidas e o Prato se ajusta a você. | Four quick questions and Prato adjusts to you. |
| `goal.objective.mealsStay` | Suas refeições continuam aqui. | Your meals are still here. |
| `goal.objective.lose` | Perder peso | Lose weight |
| `goal.objective.lose.body` | Devagar e com cuidado | Slowly and carefully |
| `goal.objective.track` | Acompanhar o que como | Track what I eat |
| `goal.objective.track.body` | Só quero entender meus hábitos | I just want to understand my habits |
| `goal.objective.keep` | Manter minha dieta | Keep my diet |
| `goal.objective.keep.body` | Quero continuar com o peso que tenho | I want to stay at my current weight |
| `goal.consent.title` | Posso usar seus dados de saúde? | May I use your health data? |
| `goal.consent.body` | Uso seu peso, altura, idade e respostas de saúde só para calcular suas estimativas. Você pode apagar quando quiser. | I use your weight, height, age and health answers only to calculate your estimates. You can delete them whenever you want. |
| `goal.consent.local` | Ficam só neste iPhone. | They stay only on this iPhone. |
| `goal.consent.optional` | Se preferir não, você registra suas refeições do mesmo jeito, sem estimativa. | If you'd rather not, you can still log your meals, without an estimate. |
| `goal.consent.accept` | Aceito | I Agree |
| `goal.consent.decline` | Agora não | Not Now |
| `goal.measures.title` | Sobre você | About you |
| `goal.measures.body` | Uso só para fazer as contas. | I only use this to do the math. |
| `goal.measures.privacy` | Essas informações ficam no seu iPhone. Você pode mudar ou apagar quando quiser. | This information stays on your iPhone. You can change or delete it whenever you want. |
| `goal.measures.minor` | Para menores de 18, não preciso das outras medidas. | For people under 18, I don't need the other measurements. |
| `goal.measures.cleared` | As medidas desta tela foram apagadas. Para eu calcular, preencha de novo. | The measurements on this screen were cleared. For me to calculate, fill them in again. |
| `goal.age` / `goal.age.unit` | Idade / anos | Age / years |
| `goal.height` / `goal.height.unit` | Altura / cm | Height / cm |
| `goal.weight` / `goal.weight.unit` | Peso / kg | Weight / kg |
| `goal.sex` / `goal.sex.choose` | Sexo / Escolher | Sex / Choose |
| `goal.sex.female` | Feminino | Female |
| `goal.sex.male` | Masculino | Male |
| `goal.sex.undisclosed` | Prefiro não dizer | Prefer not to say |
| `goal.sex.help` | A fórmula usa o sexo para estimar o gasto do corpo. | The formula uses sex to estimate how much energy your body uses. |
| `goal.error.age` | Confira a idade: aceito de 1 a 120 anos. | Check your age: I accept 1 to 120 years. |
| `goal.error.height` | Confira a altura: aceito de 120 a 230 cm. Também pode ser em metros, como 1,65. | Check your height: I accept 120 to 230 cm. Meters work too, like 1.65. |
| `goal.error.weight` | Confira o peso: aceito de 30 a 300 kg. | Check your weight: I accept 30 to 300 kg. |
| `goal.error.sex` | Escolha uma opção em Sexo. Pode ser “Prefiro não dizer”. | Choose an option for Sex. It can be “Prefer not to say”. |
| `goal.routine.title` | Como é o seu dia? | What is your day like? |
| `goal.routine.body` | Conte os dias de exercício na semana. | Count the days you exercise in a week. |
| `goal.routine.help` | Trabalha em pé ou com esforço? Escolha um nível acima. | Do you stand or do physical work? Choose one level up. |
| `goal.routine.none` / `.body` | Quase não me mexo / Nenhum dia de exercício | I hardly move / No days of exercise |
| `goal.routine.light` / `.body` | Me mexo um pouco / 1 ou 2 dias de exercício | I move a little / 1 or 2 days of exercise |
| `goal.routine.moderate` / `.body` | Me mexo bem / 3 a 5 dias de exercício | I move quite a bit / 3 to 5 days of exercise |
| `goal.routine.high` / `.body` | Me mexo muito / 6 ou 7 dias de exercício | I move a lot / 6 or 7 days of exercise |
| `goal.health.title` | Alguma destas é a sua situação? | Does any of these apply to you? |
| `goal.health.body` | Assim eu não sugiro algo que não é para você. | This way I don't suggest something that isn't right for you. |
| `goal.health.none` / `.body` | Nenhuma delas / Pode calcular minha meta | None of these / Go ahead and calculate my goal |
| `goal.health.pregnancy` | Gestante ou amamentando | Pregnant or breastfeeding |
| `goal.health.condition` | Condição de saúde | Health condition |
| `goal.health.condition.body` | Diabetes, rim, coração, fígado, câncer, transtorno alimentar atual ou passado, cirurgia bariátrica, remédio para emagrecer, diurético ou limite de líquidos indicado por médico | Diabetes, kidney, heart or liver disease, cancer, current or past eating disorder, bariatric surgery, weight loss medication, diuretics, or a fluid limit set by a doctor |
| `goal.health.undisclosed` | Prefiro não responder | Prefer not to answer |
| `goal.health.footer` | Nas outras três, o Prato registra o que você come, mas não dá meta. Quem define é seu médico ou nutricionista. Não guardo qual você marcou. | With the other three, Prato logs what you eat but doesn't set a goal. Your doctor or dietitian does. I don't keep which one you chose. |
| `goal.health.cta` | Ver meu resultado | See My Result |

### Resultado, IMC e Ajustes

| Chave | pt-BR | en |
|---|---|---|
| `goal.result.title` | Seu ponto de partida | Your starting point |
| `goal.result.title.named %@` | Seu ponto de partida, %@ | Your starting point, %@ |
| `goal.about` | cerca de | about |
| `goal.result.perDay` | kcal por dia | kcal per day |
| `goal.result.resting` | Seu corpo gasta parado | Your body uses at rest |
| `goal.result.routine` | Com a sua rotina | With your routine |
| `goal.result.water` | Água para beber | Water to drink |
| `goal.result.water.value %@ %lld` | %1$@ L, %2$lld copos | %1$@ L, %2$lld glasses |
| `goal.result.estimate` | É uma estimativa e não substitui um médico ou nutricionista. | This is an estimate and doesn't replace a doctor or dietitian. |
| `goal.result.noCut` | Com essas medidas, não sugiro comer menos. A estimativa é para manter seu peso. | With these measurements, I don't suggest eating less. The estimate is for keeping your weight. |
| `goal.result.noCut60` | A partir dos 60 anos, não sugiro comer menos. Para perder peso, vale ter o acompanhamento de um nutricionista ou médico. | From age 60, I don't suggest eating less. To lose weight, it's worth having the support of a dietitian or doctor. |
| `goal.result.lowBMI` | Pelos dados informados, não vamos sugerir comer menos. Vale conversar com um nutricionista ou médico. | Based on what you entered, we won't suggest eating less. It's worth talking to a dietitian or doctor. |
| `goal.result.highBMI` | Pelos dados informados, uma fórmula não basta para sugerir suas calorias. Vale conversar com um nutricionista ou médico. | Based on what you entered, a formula isn't enough to suggest your calories. It's worth talking to a dietitian or doctor. |
| `goal.result.health` | Suas metas devem ser combinadas com um nutricionista ou médico. Enquanto isso, você registra suas refeições normalmente. | Your goals should be set with a dietitian or doctor. Meanwhile, you can log your meals as usual. |
| `goal.result.healthWater` | Sua quantidade de água deve ser combinada com seu médico. | How much water you drink should be agreed with your doctor. |
| `goal.result.minor` | Antes dos 18 anos, o Prato não calcula metas. Se tiver dúvidas sobre alimentação, converse com um médico ou nutricionista. Você pode registrar suas refeições normalmente. | Under 18, Prato doesn't calculate goals. If you have questions about food, talk to a doctor or dietitian. You can log your meals as usual. |
| `goal.saveFailed` | Não consegui guardar suas respostas neste iPhone. Nada foi salvo. | I couldn't save your answers on this iPhone. Nothing was saved. |
| `goal.continueWithout` | Seguir sem meta | Continue without a goal |
| `bmi.title` | Seu IMC | Your BMI |
| `bmi.value %@ %@` | %1$@ · %2$@ | %1$@ · %2$@ |
| `bmi.low` / `bmi.adequate` / `bmi.over` / `bmi.obesity` | Baixo peso / Adequado / Sobrepeso / Obesidade | Underweight / Adequate / Overweight / Obesity |
| `bmi.scale60` | Faixas para 60 anos ou mais. | Ranges for age 60 and over. |
| `bmi.range.below %@ %@` | %1$@: abaixo de %2$@ | %1$@: below %2$@ |
| `bmi.range.fromBelow %@ %@ %@` | %1$@: de %2$@ até menos de %3$@ | %1$@: %2$@ to less than %3$@ |
| `bmi.range.through %@ %@ %@` | %1$@: de %2$@ a %3$@ | %1$@: %2$@ to %3$@ |
| `bmi.range.from %@ %@` | %1$@: %2$@ ou mais | %1$@: %2$@ or more |
| `bmi.range.above %@ %@` | %1$@: acima de %2$@ | %1$@: above %2$@ |
| `bmi.a11y %@ %@` | Seu IMC é %1$@, %2$@. | Your BMI is %1$@, %2$@. |
| `goal.settings.title` | Minha estimativa | My Estimate |
| `goal.settings.perDay` | Por dia | Per day |
| `goal.settings.value %@ %@` | cerca de %1$@ kcal e %2$@ L | about %1$@ kcal and %2$@ L |
| `goal.settings.waterOnly %@` | sem meta de calorias, %@ L | no calorie goal, %@ L |
| `goal.settings.none` | Sem estimativa. Combine suas metas com um profissional. | No estimate. Set your goals with a professional. |
| `goal.settings.calculate` | Calcular minha estimativa | Calculate My Estimate |
| `goal.settings.redo` | Refazer respostas | Answer Again |
| `goal.delete` | Apagar meus dados | Delete My Data |
| `goal.delete.title` | Apagar seus dados? | Delete your data? |
| `goal.delete.message` | Suas respostas e sua meta saem deste iPhone. Suas refeições continuam aqui. | Your answers and your goal leave this iPhone. Your meals stay here. |
| `goal.delete.failed.title` | Não consegui apagar seus dados. | I couldn't delete your data. |
| `goal.delete.failed.body` (= `account.delete.failed.body`) | Nada foi apagado. Tente de novo. | Nothing was deleted. Try again. |

**Textos atuais que mudam na fatia 1**, com `dailyGoal` ligada:

| Chave | Mudança em pt-BR | Mudança em en |
|---|---|---|
| `account.delete.message` | O nome, o identificador, suas respostas e sua meta saem deste iPhone. Suas refeições não fazem parte da conta e continuam aqui. | Your name, identifier, answers and goal leave this iPhone. Your meals aren't part of the account and stay here. |
| `account.delete.withMeals.message` e as variações `.healthStays` e `.onlyPrato` | Trocar "tira o nome e o identificador" por "tira o nome, o identificador, suas respostas e sua meta". O resto não muda | Trocar "removes your name and identifier" por "removes your name, identifier, answers and goal" |
| `account.signOut.message` | Suas refeições, suas respostas e sua meta continuam neste iPhone. | Your meals, answers and goal stay on this iPhone. |
| `account.deleted.mealsStay` | Suas refeições continuam neste iPhone. Suas respostas e sua meta foram apagadas. | Your meals stay on this iPhone. Your answers and goal were deleted. |

A última frase só aparece se a limpeza deu certo. Se falhar: "Não consegui apagar suas respostas. Elas continuam neste iPhone." / "I couldn't delete your answers. They're still on this iPhone." (`goal.delete.stillHere`), com **Tentar de novo**.

### Como calculamos

| Chave | pt-BR | en |
|---|---|---|
| `how.title` | Como calculamos | How we calculate |
| `how.intro` | São estimativas para referência. O Prato não é um app médico e não substitui um médico ou nutricionista. | These are estimates for reference. Prato is not a medical app and doesn't replace a doctor or dietitian. |
| `how.resting.title` | Seu corpo parado | Your body at rest |
| `how.resting.body` | Fórmula de Mifflin-St Jeor: 10 × peso (kg) + 6,25 × altura (cm) − 5 × idade. Depois soma 5 para o sexo masculino ou tira 161 para o feminino. Sem essa resposta, tira 78, o meio do caminho. | Mifflin-St Jeor formula: 10 × weight (kg) + 6.25 × height (cm) − 5 × age. Then it adds 5 for male or subtracts 161 for female. Without that answer, it subtracts 78, the midpoint. |
| `how.routine.title` | Sua rotina | Your routine |
| `how.routine.body` | Multiplicamos por 1,2 (nenhum dia de exercício), 1,375 (1 ou 2 dias), 1,55 (3 a 5) ou 1,725 (6 ou 7). São fatores de uso comum, sem um estudo único por trás. O exercício já está incluído. | We multiply by 1.2 (no days of exercise), 1.375 (1 or 2 days), 1.55 (3 to 5) or 1.725 (6 or 7). These factors are widely used, without a single study behind them. Exercise is already included. |
| `how.goal.title` | Sua meta | Your goal |
| `how.goal.body` | Para manter o peso, a meta é o gasto com a sua rotina. Para perder, tiramos 20% com IMC de 25 ou mais, ou 15% com IMC de 20 a menos de 25, e nunca mais de 500 kcal. A redução não leva a meta abaixo de 1.200 kcal (feminino) ou 1.500 kcal (masculino ou sem resposta). Se o seu gasto já for menor que isso, a meta é o próprio gasto. O resultado é arredondado de 50 em 50. | To keep your weight, the goal is what you use with your routine. To lose weight, we take off 20% with a BMI of 25 or more, or 15% with a BMI from 20 to less than 25, and never more than 500 kcal. The reduction doesn't bring the goal below 1,200 kcal (female) or 1,500 kcal (male or no answer). If you already use less than that, the goal is what you use. The result is rounded to the nearest 50. |
| `how.noGoal.title` | Quando não damos meta | When we don't set a goal |
| `how.noGoal.body` | Não calculamos meta de calorias para menores de 18 anos, na gestação ou amamentação, com condição de saúde, quando você prefere não responder, com IMC baixo, com IMC de 40 ou mais ou quando o gasto estimado com a sua rotina é menor que 800 kcal por dia. Com IMC abaixo de 20 ou a partir dos 60 anos, não sugerimos comer menos. | We don't calculate a calorie goal for people under 18, during pregnancy or breastfeeding, with a health condition, when you prefer not to answer, with a low BMI, with a BMI of 40 or more or when your estimated use with your routine is less than 800 kcal a day. With a BMI below 20 or from age 60, we don't suggest eating less. |
| `how.bmi.title` (fatia 2) | IMC | BMI |
| `how.bmi.body` (fatia 2) | Peso ÷ altura². De 18 a 59 anos, os limites são 18,5, 25 e 30. A partir dos 60, são 22 e 27. O IMC não separa músculo de gordura. | Weight ÷ height². From 18 to 59, the limits are 18.5, 25 and 30. From age 60, they are 22 and 27. BMI doesn't tell muscle from fat. |
| `how.water.title` | Água | Water |
| `how.water.body` | 1,6 L (feminino), 2,0 L (masculino) ou 1,8 L (sem resposta), em copos de 250 ml. É a parte de bebidas da referência europeia: cerca de 80%, porque o resto vem da comida. Em dia quente ou de treino, beba mais. Se seu médico limitou líquidos, siga o que ele disse. | 1.6 L (female), 2.0 L (male) or 1.8 L (no answer), in 250 ml glasses. This is the drinks part of the European reference: about 80%, because the rest comes from food. On hot or workout days, drink more. If your doctor limited your fluids, follow that advice. |
| `how.margin.title` | O quanto pode errar | How far off it can be |
| `how.margin.body` | A fórmula erra mais de 10% em cerca de 1 a cada 5 pessoas. Em brasileiros, tende a dar um valor maior que o real. Trate o número como ponto de partida. | The formula is off by more than 10% for about 1 in 5 people. For Brazilians, it tends to give a higher number than the real one. Treat it as a starting point. |
| `how.sources.title` | Fontes | Sources |

Fontes, iguais nos dois idiomas, com link que só precisa de internet ao ser tocado: Mifflin et al., 1990 ([PubMed](https://pubmed.ncbi.nlm.nih.gov/2305711/)) · Frankenfield, 2013 ([PubMed](https://pubmed.ncbi.nlm.nih.gov/23631843/)) · Wahrlich et al., 2018, adultos do Rio de Janeiro ([PubMed](https://pubmed.ncbi.nlm.nih.gov/28089617/)) · EFSA, 2010, água ([DOI](https://doi.org/10.2903/j.efsa.2010.1459)) · CDC, faixas de IMC para adultos ([CDC](https://www.cdc.gov/bmi/adult-calculator/bmi-categories.html)) · Lipschitz, 1994, IMC a partir dos 60, citado em [Rev. Bras. Geriatr. Gerontol.](https://scielo.br/j/rbgg/a/qXgVGH3dqzw6cK36qM4RBCD/?lang=en).

Todo este bloco passa pelo nutricionista antes da loja.

### Home

| Chave | pt-BR | en |
|---|---|---|
| `home.greeting.morning` / `.afternoon` / `.evening` | Bom dia. / Boa tarde. / Boa noite. | Good morning. / Good afternoon. / Good evening. |
| `home.greeting.morning.named %@` / `.afternoon.named %@` / `.evening.named %@` | Bom dia, %@. / Boa tarde, %@. / Boa noite, %@. | Good morning, %@. / Good afternoon, %@. / Good evening, %@. |
| `home.need` | Para hoje, você precisa de | For today, you need |
| `home.left` | Para hoje, ainda faltam | For today, you still have |
| `home.kcal %@` / `home.kcal.approx %@` | %@ kcal / ~%@ kcal | %@ kcal / ~%@ kcal |
| `home.near` | Você está perto da sua estimativa de hoje. | You're close to your estimate for today. |
| `home.above` | Hoje ficou acima da estimativa. | Today went over the estimate. |
| `home.above.body` | Um dia não define nada. | One day doesn't define anything. |
| `home.ofGoal %@` | de cerca de %@ kcal | of about %@ kcal |
| `home.total` | Total | Total |
| `home.empty.noGoal` | Fotografe sua primeira refeição de hoje. | Snap your first meal of the day. |
| `home.invite.breakfast` | Fotografe o café da manhã e eu começo a contar. | Snap your breakfast and I'll start counting. |
| `home.invite.lunch` | Fotografe o almoço e eu começo a contar. | Snap your lunch and I'll start counting. |
| `home.invite.snack` | Fotografe o lanche e eu começo a contar. | Snap your snack and I'll start counting. |
| `home.invite.dinner` | Fotografe o jantar e eu começo a contar. | Snap your dinner and I'll start counting. |
| `home.invite.meal` | Fotografe sua refeição e eu começo a contar. | Snap your meal and I'll start counting. |
| `home.water.need %@` | %@ L de água | %@ L of water |
| `home.water.glasses %lld` | cerca de %lld copos | about %lld glasses |
| `home.meal.more %@ %lld` | %1$@ e mais %2$lld | %1$@ and %2$lld more |
| `home.meal.unnamed` | Refeição | Meal |
| `home.meal.range %@ %@ %@` | %1$@ · entre %2$@ e %3$@ | %1$@ · between %2$@ and %3$@ |
| `home.macros %@ %@ %@` | Proteína %1$@ · Carboidrato %2$@ · Gordura %3$@ | Protein %1$@ · Carbs %2$@ · Fat %3$@ |
| `home.previous` / `home.next` | Anterior / Próximo | Previous / Next |
| `home.goalError` | Não consegui abrir sua meta. | I couldn't open your goal. |
| `today.title`, `today.yesterday`, `today.empty.pastTitle`, `today.backToToday`, `today.loadError.*`, `today.cta.camera`, `today.delete*`, `today.undo`, `action.tryAgain`, `action.ok`, `action.cancel` | (existem) | (existem) |

VoiceOver:

| Chave | pt-BR | en |
|---|---|---|
| `home.a11y.ring.need %lld` | Você precisa de cerca de %lld calorias hoje. Nada registrado ainda. | You need about %lld calories today. Nothing logged yet. |
| `home.a11y.ring.goal %lld %lld %lld` | %1$lld de cerca de %2$lld calorias. Refeições: %3$lld. | %1$lld of about %2$lld calories. Meals: %3$lld. |
| `home.a11y.ring.goal.approx %lld %lld %lld` | Cerca de %1$lld de cerca de %2$lld calorias, inclui estimativas pela foto. Refeições: %3$lld. | About %1$lld of about %2$lld calories, includes photo estimates. Meals: %3$lld. |
| `home.a11y.ring.noGoal %lld %lld` | Hoje, %1$lld calorias. Refeições: %2$lld. | Today, %1$lld calories. Meals: %2$lld. |
| `home.a11y.left %lld` / `.approx` | Para hoje, ainda faltam %lld calorias. / …ainda faltam cerca de %lld calorias. | For today, you still have %lld calories. / …you still have about %lld calories. |
| `home.a11y.meal %@ %@ %lld` | %1$@, %2$@, %3$lld calorias. | %1$@, %2$@, %3$lld calories. |
| `home.a11y.meal.photo %@ %@ %lld %lld` | %1$@, %2$@, entre %3$lld e %4$lld calorias, estimativa pela foto. | %1$@, %2$@, between %3$lld and %4$lld calories, photo estimate. |

**Diagnóstico (Dev e QA):** Questionário visto / Questionário concluído / Questionário pulado / Home aberta / Câmera pela home (Questions seen / completed / skipped / Home opened / Camera from home).

## Acessibilidade

**VoiceOver**

| Tela | Ordem |
|---|---|
| Objetivo, Rotina, Saúde | Voltar → "Passo 1 de 4" → título (cabeçalho, recebe o foco) → apoio → cartões → rodapé → botão principal → Pular |
| Consentimento | Voltar → passo → título → texto → "Ficam só neste iPhone." → rodapé → Aceito → Agora não |
| Medidas | Voltar → passo → título → apoio → Idade → Altura → Peso → Sexo → erro, se houver → ajuda e privacidade → botão → Pular |
| Resultado | Voltar → título → "Cerca de 1.650 calorias por dia." → explicação → IMC → gastos → água → estimativa → Como calculamos → Começar |
| Home | Título com a linha pequena → avatar → anel → **câmera** → dia anterior → próximo → convite ou refeições → macros |

- Cartão: um elemento, com título e apoio, traço de botão e "selecionado".
- Célula: "Altura, 165 centímetros". Erro recebe o foco e é lido uma vez; borda âmbar nunca é o único sinal.
- "1,65" convertido é anunciado: "165 centímetros".
- Idade menor de 18: anúncio da mensagem; o foco vai para "Continuar".
- Escala do IMC: um elemento só, "Seu IMC é 24,9, Adequado."
- Anel: um elemento; miniaturas e selos são decorativos, porque a lista traz tudo.
- Na home a câmera vem antes da lista, para não custar dez gestos. O toque duplo com dois dedos também abre a câmera.
- "~" é sempre lido como "cerca de".

**Dynamic Type, até AX5**

- Nada é cortado: textos quebram linha e todas as telas rolam. O botão principal fica fixo; se ele e o que mais estiver fixo passarem de 40% da altura, entra na rolagem.
- Questionário: o cabeçalho vira duas linhas (voltar e Pular; barras). Cartões perdem o ícone e mantêm o `checkmark`. Medidas viram uma coluna.
- Resultado: anel de 160 sem texto; o número vem abaixo, alinhado à esquerda. `ValueRow` empilha. Os limites da escala viram uma lista: "Baixo peso: abaixo de 18,5"…
- Home: anel de 160, com o texto do centro abaixo dele; topo e avatar empilham; na linha da refeição, as calorias vão para baixo do nome; na barra, os lados mostram só o ícone, com o visor de conteúdo grande do sistema.
- Exceção: textos dentro do anel crescem até 1,6×, como em `ConfidenceRing`; a partir dos tamanhos de acessibilidade, saem do anel.

**Contraste** (calculado, WCAG; texto ≥ 4,5:1, gráfico ≥ 3:1)

| Par | Contraste |
|---|---|
| `textPrimary` / `background` · `surfaceRaised` | 17,5 · 15,1 |
| `textSecondary` / `background` · `surfaceRaised` | 7,8 · 6,7 |
| `accent` / `background` · `surfaceRaised` | 12,5 · 10,8 |
| `onAccent` / `accent` (botões) | 12,5 |
| `warning` / `background` · `surfaceRaised` | 10,1 · 8,7 |
| `destructive` / célula `#2C2C2E` | 4,9 |
| `scaleLow` / `surfaceRaised` (gráfico) | 7,9 |
| `scaleHigh` / `surfaceRaised` (gráfico) | 5,8 |
| Arco `accent` / trilho | 7,7 |
| Trilho / `background` | 1,6, decorativo: o texto traz o total e a meta |

As cores vizinhas da escala têm só 1,2 a 1,5 entre si: por isso há 2 pt entre trechos, limites escritos e classificação em texto.

**Toque e controle**

- Alvos de 44 ou mais. As miniaturas do anel não são botões.
- Voice Control: os rótulos são os textos visíveis; a câmera responde a "Fotografar prato".
- Diferenciar sem cor: cartão marcado tem `checkmark`; erro tem ícone e texto.
- **Reduzir Movimento:** sem voo da foto, sem crescimento do arco e sem contagem dos números; tudo por fade de 0,2 s.

## Pontos de integração Apple

Nas fatias 1 a 4, nenhuma nova. As respostas não vão para o Apple Saúde; a gravação das refeições não muda. Widget, Live Activity, Siri e notificações estão fora do PRD.

## Fatias 5 a 11: o que já fica preparado

| Fatia | O que não pode quebrar |
|---|---|
| 5 Conta | O avatar já existe; troca o destino. Usa `ValueRow`, `MeasureCell` e as mesmas mensagens de erro. "Entrou com a Apple" da imagem 08 fica como `account.method`. **Apagar meus dados** entra junto de "Meus dados" |
| 6 Sobre | Linha em Conta com a versão do build. `how.*` é reaproveitado inteiro |
| 7 Água | O cartão da home ganha o botão de 48 e a barra; o título passa a "580 kcal e 3 copos". Sem meta, só "3 copos hoje". Depois das 20h o título volta a falar só de calorias |
| 8 Fala | Nada muda na home. A legenda usa a frase da RN27, e não a da imagem 10 |
| 9 Fim do dia | "Ouvir dia" ocupa o lado direito da barra, vazio hoje. A câmera **continua** na base; "Ouvir meu dia" vai para o conteúdo, diferente da imagem 11 |
| 10 Semana | "Dias" ocupa o lado esquerdo; os dias passados se abrem pelas barras. |
| 11 Sem calorias | `DayRing` já funciona sem número: contorno, pratos em volta e a quantidade de refeições no centro |

A câmera mantém o texto e a pílula de hoje, que volta para a home. As imagens 09 e 10 dependem de `so-a-foto`.

## Checagem 3S

| S | Passa? | Por quê |
|---|---|---|
| **Simples** | Sim, com ressalva | Uma ação por tela; do uso diário à foto, 1 toque. O questionário tem 5 telas e 3 números para digitar, acima do nosso limite de 3 telas; aparece uma vez, tem "Pular", e "Acompanhar" sai na primeira |
| **Sexy** | Sim | O anel do ícone percorre o app inteiro; fotos reais no lugar de gráfico |
| **Surpreende** | **Parcial até a fatia 8** | O voo do prato encanta, mas a fala com o total é o que surpreende. Manter a regra do PRD: sem TestFlight antes dela |

## Teste com 5 pessoas

Adultos que comem fora ou contam calorias; pelo menos 2 que nunca viram o app, 1 com 60 anos ou mais e 1 que usa VoiceOver ou texto grande. Não recrutar pessoas com transtorno alimentar atual sem um profissional. Build Dev, 20 minutos, dados fictícios permitidos.

| Tarefa | Observar | Sucesso |
|---|---|---|
| 1. "Abra o app e chegue à tela principal." | Pula? Lê o consentimento? Digita "1,65"? | 4 de 5 veem o resultado em até 60 s; ninguém trava em um campo |
| 2. "O que são estes números?" (resultado) | Entende "parado" e "rotina"? Sente julgamento no IMC? | 4 de 5 explicam a meta; ninguém se diz avaliado |
| 3. Mostrar a home por 5 s e esconder | De quanto precisa, quanto comeu, onde fotografar | 4 de 5 acertam os três |
| 4. "Registre este prato." | Acha a câmera sem o texto "Fotografar"? Percebe a foto no anel? | 5 de 5 acham em até 3 s; 3 de 5 comentam a foto sem pergunta nossa |
| 5. Mostrar "acima", sem meta e um grupo de 2 fotos | O que sentiu? O que significa o "2"? | Ninguém fala em culpa ou erro; 4 de 5 entendem o selo |
| 6. "Apague seus dados." | Acha? Sabe que as refeições ficam? | 4 de 5 em até 20 s |

Se 2 de 5 se sentirem cobradas, vale o critério de recuo do PRD.

## Mapa critério de aceite → tela

| Cenário do PRD | Onde | Fatia |
|---|---|---|
| Exemplos conferidos; bordas da regra | Resultado, tabela de casos | 1, 2 |
| IMC baixo; IMC ≥ 40 | Resultado, contorno com talheres | 1, 2 |
| Acompanhar o que como | Objetivo, botão "Começar" | 1 |
| Sem meta por saúde | Saúde; Resultado | 1 |
| Menor de 18 | Medidas, "Menor de 18"; Resultado | 1 |
| Pular ou recusar o consentimento | Cabeçalho; Consentimento | 1 |
| Fechar no meio | Fluxo, "Fechou no meio" | 1 |
| Medida inválida | Medidas, "Inválido" e "campo vazio" | 1 |
| Falha ao guardar | Resultado, "Falha ao guardar" | 1 |
| Como calculamos, sem internet | Como calculamos | 1 |
| Mudar ou apagar antes de Conta | Ajustes > Minha estimativa | 1 |
| IMC para 60 anos ou mais | IMC, escala de 60+ | 2 |
| Acessibilidade | Acessibilidade | 1 a 4 |
| Manhã com meta | Home "Vazio" | 3 |
| Durante o dia; perto e acima; com "~" | Home, estados com meta | 3 |
| Sem meta | Home, sem meta | 3 |
| Cada prato no anel; refeição sem miniatura | Geometria do anel | 4 |
| Fotografar em um toque | Botão de câmera; transição | 3 |
| Salvar e desfazer | Salvar e desfazer | 3, 4 |
| O dia virou; meta mudou | Virada do dia; "Dia anterior" | 3 |
| Falha ao ler as refeições | Home, "Erro" | 3 |
| Flags desligadas | Destino conforme as flags | 1, 3 |
| Água, Conta, Sobre, fala, fim do dia, semana, sem calorias | Só preparados; detalhar antes de cada fatia | 5 a 11 |

## Mudanças propostas

Este documento já está escrito com elas. Se o dono recusar alguma, só o trecho citado muda.

| # | PRD ou imagem | Proposta | Motivo |
|---|---|---|---|
| 1 | RN1: conta como decidido "ao ver o resultado" | Ao tocar em **Começar** | As respostas só são guardadas nesse toque. Fechar no resultado deixaria a pessoa sem meta e sem o questionário |
| 2 | Imagem 02: Peso primeiro | **Idade** primeiro | Menor de 18 não chega a digitar peso nem altura (RN9) |
| 3 | RN2: "Pular" em toda tela | No consentimento, só "Agora não" | Dois botões com o mesmo efeito confundem uma decisão que precisa ser clara |
| 4 | Falha ao guardar só oferece "Tentar de novo" | Acrescentar **Seguir sem meta** | Sem saída, a falha prende a pessoa fora do app |
| 5 | RN8 não diz o que fazer com as medidas | Sem meta por saúde, **descartar as medidas**, como no menor de 18, e guardar só o motivo genérico | Nenhuma conta as usa; dado de saúde sem uso não deve ficar |
| 6 | "Hoje, 1.070 kcal" no topo, sem meta | No centro do anel; o topo só saúda | O número apareceria duas vezes, e o centro é o lugar dele em todos os casos |
| 7 | RN22: miniatura no fim de cada trecho | Fotos a menos de 24° viram um grupo com a quantidade | Um café de 10 kcal depois do almoço cobriria a foto do almoço |
| 8 | Imagem 05: "Adequado" em verde | Classificação em cor neutra; as cores ficam na escala | RN16: nenhuma frase avalia o corpo |
| 9 | Imagem 03: "Quase sempre sentado", "ou trabalho pesado" | "Quase não me mexo"; esforço só na ajuda | Serve a todos os gêneros; o trabalho pesado contaria duas vezes com "escolha um nível acima" |
| 10 | Não previsto: explicar por que não há redução | Dois textos: IMC de 18,5 a 19,9 e 60 anos ou mais | Quem pediu para perder peso precisa saber por que recebeu a manutenção |

## Perguntas em aberto

1. **[BLOQUEANTE para a loja]** O nutricionista aprova os textos do resultado, de "Como calculamos" e as faixas de 60 anos ou mais?
2. Quem informou 17 anos faz 18: o app avisa ou espera a pessoa refazer? O desenho espera, porque não guarda a idade.
3. O laranja da escala (`#E07B4F`) está longe o bastante do vermelho para o dono? Se não, `#E59A6B` tem mais contraste, mas fica mais perto do âmbar.
4. A lista de condições de saúde no cartão é longa. Só o teste dirá se as pessoas a leem.

## Notas para o Pilar 3

- Validação, leitura de números, ângulos e grupos do anel, saudação e frase do topo são regras puras: testar sem tela, com as tabelas deste documento.
- As respostas ficam só na memória até "Começar"; gravar tudo de uma vez.
- "Apagar só a conta" sem sucesso na limpeza das respostas precisa de um estado próprio na `AccountDeletedSheet`.
- Conferir em aparelho pequeno e em AX5: Saúde, Medidas com teclado aberto e o anel com 4 fotos.
