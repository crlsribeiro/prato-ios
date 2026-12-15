# Só foto, sem peso — PRD

> Slug: `so-foto-sem-peso` · Pilar 1 (PRD / Refinamento) · Fatia 3 do PRD [`foto-prato-peso-falado`](../foto-prato-peso-falado/01-prd.md) · iPhone, iOS 18+
>
> Este documento **não refaz** o PRD do produto. Ele detalha a fatia 3 e herda de lá RN1, RN2, RN3, RN9, RN10, RN11, RN13, RN15, RN16, RN17 e RN20; do Pilar 3 da fatia 1, D4 (divisão por porção típica × Pouco/Normal/Bastante), D7 (snapshot) e D14 (flags de build); e do PRD [`salvar-apple-saude`](../salvar-apple-saude/01-prd.md), RN8 (o que gravar no Saúde). Onde detalha uma regra herdada, cita a origem.
>
> **Ponto de partida no código (develop):** boa parte do motor já existe e só não é alcançável pela interface. `NutritionCalculator.estimate(items:weighedGrams: nil)` já devolve confiança `photo`, total por `PortionSplitter.estimatedTotal` e faixa ±30%; `SpokenSummary` já arredonda a faixa; `ConfidenceRing.photo(low:high:)`, `ConfidenceBadge` vazado, `MealRow` com faixa e `DaySummary` com "~" já estão prontos; `HealthMealEntry` já grava o valor central. O que falta é o caminho do usuário: o `PlateViewModel` só calcula com peso e a flag `skipWeight` (`FF_SKIP_WEIGHT`: Dev YES, QA NO, Prod NO) não é lida por ninguém.

## Resumo em uma frase

Sem balança, a pessoa escolhe os alimentos, toca **"Pular peso"** e ouve "Entre 450 e 830 calorias", com o selo **"Estimativa pela foto"**; um toque confirma e a refeição vai para o dia e para o Apple Saúde pelo valor central da faixa.

## Problema (quem sofre, quando, quanto dói)

**Quem:** o mesmo usuário do produto, fora do restaurante por quilo: almoço em casa, jantar, delivery, prato feito, restaurante à la carte, lanche no trabalho.

**Quando:** na maioria das refeições do dia. O restaurante por quilo cobre, no melhor caso, o almoço de dias úteis; as outras 2 ou 3 refeições não têm balança.

**Quanto dói:**
- Hoje (fatia 1a) o Prato **exige** o peso. Sem balança, a pessoa ou inventa um número (e o selo "Com peso real" passa a mentir) ou não registra. Em ambos os casos o app perde.
- A North Star do produto (≥ 7 refeições por semana) é inalcançável se só o almoço por quilo pode ser registrado.
- Quem não registra o jantar vê um dia "incompleto" no Prato e no Apple Saúde, e o total do dia deixa de servir para alguma coisa.

## Objetivo e métrica de sucesso

**Objetivo:** registrar qualquer refeição, com ou sem balança, em menos de 10 s, sem que a estimativa pareça mais precisa do que é.

**North Star da fatia:** refeições confirmadas por usuário ativo por semana (a mesma do produto). Hipótese: sobe porque jantar e delivery passam a contar. Meta [PREMISSA]: mediana passa de < 5 para ≥ 7 entre testadores do TestFlight.

**Métricas de apoio:**
1. **Tempo até confirmar (só foto):** mediana entre a foto e o "Confirmar" ≤ 10 s (meta já prevista no PRD do produto).
2. **Mistura de confiança:** % das refeições confirmadas que são "Estimativa pela foto". Observação, sem meta: se passar de ~90% entre quem almoça em restaurante por quilo, o "Pular peso" está canibalizando o peso real (ver RN4).
3. **Subida para peso real:** % dos resultados "só foto" em que a pessoa toca "Adicionar peso" antes de confirmar (fatia 3b). Mostra se a faixa leva a querer mais precisão.

**Como medir:** contadores locais agregados no aparelho, sem envio para fora, lidos na seção Diagnóstico dos builds Dev/QA e em entrevista no TestFlight (mesmo modelo da RN19 da fatia 2). Não há backend.

## Checagem 3S

| S | Como entrega | Risco de não entregar |
|---|---|---|
| **Simples** | Nenhuma tela nova. Na fase B aparece um texto secundário "Pular peso" sob o botão "Informar peso". Um toque e o resultado aparece. A pessoa entende "450–830" sem explicação porque é como ela mesma estima. | Duas ações com peso visual parecido na fase B. Mitigação: "Informar peso" continua o botão principal (cápsula); "Pular peso" é texto. A porção (Pouco/Normal/Bastante) pesa muito mais sem balança e hoje está escondida num toque longo: se ninguém achar, a faixa fica sempre no "Normal". Ajuste: RN6. |
| **Sexy** | Anel tracejado com a faixa, selo vazado, macros com "~". Ao tocar "Adicionar peso" depois, o tracejado se fecha num anel contínuo verde e a faixa colapsa no número único (fatia 3b), a transição já desenhada no Pilar 2 do produto. | Sem a 3b, a fatia é correta mas visualmente igual a uma versão "pior" do resultado com peso. Mitigação: 3b logo depois da 3a, tamanho P. |
| **Surpreende** | O Prato **aprende o hábito**: quem pulou o peso nas últimas 3 refeições passa a ver "Ver estimativa" como botão principal e "Informar peso" como texto (fatia 3c). No almoço por quilo, ao informar o peso uma vez, a ordem volta. Ninguém configurou nada. | Pular o peso, sozinho, é esperado (falha em Surpreende). A surpresa real é a 3c. Risco da 3c: o app "esconder" o peso de quem ainda vai ao quilo; mitigação na RN7 (volta na primeira vez que o peso é usado e nunca some). |

**Veredito 3S:** a 3a passa em Simples e Sexy e fica no "mínimo esperado" em Surpreende. Ordem recomendada **3a → 3b → 3c**, todas P, para a fatia chegar ao TestFlight com os três S.

## Fora do escopo (agora)

- Reconhecimento automático dos alimentos pela foto (fatia 1b). Os chips continuam escolhidos à mão; o nome "Estimativa pela foto" se mantém porque é o nome do nível de confiança (RN2 do produto) e a foto é o registro da refeição.
- Estimar o tamanho da porção pela foto (volume, área, profundidade).
- Porções em medidas caseiras ("2 conchas", "1 colher") ou em gramas por alimento.
- Adicionar peso **depois** de confirmar (editar refeição salva). Não existe edição de refeição; fica para quando existir.
- Marcar a estimativa no app Saúde de forma visível ao usuário (sufixo no nome, faixa no Saúde). Ver RN9.
- Mudar a margem de ±30%: ela só muda pela medição no conjunto de 50 pratos (métrica de qualidade do produto).
- Qualquer mudança no fluxo com peso da fatia 1a.

## Regras de negócio

**Entrada**

- **RN1 — "Pular peso" na fase B.** Com pelo menos um alimento escolhido e sem peso, a fase B mostra "Informar peso" (principal) e "Pular peso" (secundário). Sem alimentos (fase A), "Pular peso" não aparece: nenhum número é calculado sem alimento (RN14 do produto).
- **RN2 — Atrás da flag.** "Pular peso" só existe com `skipWeight` ligada (Dev YES, QA NO, Prod NO até o critério do Pilar 5). Desligada, o app é idêntico à 1a. A flag sai do código quando a fatia for para produção (D14).
- **RN3 — Cálculo sem peso.** Total em gramas = soma de porção típica × fator (Pouco 0,5 · Normal 1,0 · Bastante 1,5) de cada alimento (D4). Calorias e macros pela TACO. Faixa = central ±30% (RN3 do produto), arredondada para a dezena (RN9 do produto). O limite inferior nunca é menor que 0.

**Resultado**

- **RN4 — Nunca parecer peso real.** Sem peso, o resultado sempre tem: faixa em vez de número único, anel tracejado, selo vazado "Estimativa pela foto", "~" nos macros e o texto "~640 no centro da faixa". O selo "Com peso real" só aparece com peso válido informado.
- **RN5 — Fala.** Ao aparecer o resultado só foto, a fala segue a RN10 do produto (fone ou fora do silencioso) com o texto "Entre 450 e 830 calorias. Cerca de 38 gramas de proteína, 72 de carboidrato e 21 de gordura." (`speech.photo`). Com VoiceOver, anúncio único.
- **RN6 — Porção ao alcance.** No resultado só foto, mudar a porção de um alimento (Pouco/Normal/Bastante) deve estar a **um toque** a partir do chip, sem depender de toque longo [PREMISSA: forma exata decidida no Pilar 2]. Mudar porção ou chips recalcula a faixa na hora, sem falar de novo (RN11 do produto), com o ponto verde em "Ouvir de novo".
- **RN7 — Subir para peso real (3b).** No resultado só foto, "Adicionar peso" (sob o selo) abre o sheet Peso. Com peso válido, a refeição passa a "Com peso real": número único, anel contínuo, selo cheio, sem "~". Não fala sozinho (RN11 do produto); "Ouvir de novo" ganha o ponto verde. Cancelar o sheet mantém a faixa como estava.
- **RN8 — Hábito (3c).** Se as **3 últimas** refeições confirmadas foram "Estimativa pela foto", a fase B inverte a ordem: principal "Ver estimativa", secundário "Informar peso". Na primeira refeição confirmada com peso, volta ao padrão. "Informar peso" nunca some. Conta só refeições confirmadas (desfeitas não contam), guardadas no aparelho [PREMISSA: 3 refeições].

**Salvar**

- **RN9 — Apple Saúde: valor central.** A refeição só foto grava no Saúde os 4 valores **centrais** do snapshot (kcal central, proteína, carboidratos, gordura), como na RN8 da fatia 2: o Saúde não aceita faixas e somar limites distorceria o total do dia. O nome dos alimentos vai sem sufixo. A confiança e a faixa vão em metadados próprios do app nas amostras e na correlação (`PratoConfidence = photo`, `PratoKcalLow`, `PratoKcalHigh`), invisíveis no app Saúde, para que um uso futuro (editar, reler) saiba que era estimativa [PREMISSA].
- **RN10 — Lista de Hoje.** A linha mostra a faixa ("450–830 kcal") e o selo compacto "Pela foto"; o VoiceOver lê "estimativa pela foto, entre 450 e 830 calorias". O total do dia soma os **valores centrais** (o mesmo que foi ao Saúde), com "~" e "inclui estimativas pela foto" quando houver pelo menos uma refeição só foto. Já implementado em `MealRow`/`DaySummary`; a fatia só precisa garantir que continue assim.
- **RN11 — Resto igual.** Confirmar, "Desfazer" em 5 s, apagar (inclusive do Saúde), permissão no primeiro salvamento, backfill e fila de apagar funcionam igual para refeições só foto (RN15 a RN18 do produto e fatia 2 inteira).

## Critérios de aceite

```gherkin
Funcionalidade: Só foto, sem peso

  Cenário: Pular o peso (caminho feliz)
    Dado que a flag "skipWeight" está ligada
    E escolhi arroz, feijão e frango grelhado com porção Normal
    Quando toco em "Pular peso"
    Então vejo a faixa de calorias (ex.: "450–830 kcal"), o anel tracejado e o selo "Estimativa pela foto"
    E vejo os macros com "~" e "~640 no centro da faixa"
    E o app fala "Entre 450 e 830 calorias…", se houver fone ou o iPhone não estiver em modo silencioso

  Cenário: Flag desligada
    Dado que a flag "skipWeight" está desligada
    Quando escolho os alimentos
    Então não vejo "Pular peso" e só consigo calcular informando o peso

  Cenário: Sem alimentos (vazio)
    Dado que ainda não escolhi nenhum alimento
    Então não vejo "Pular peso"
    E nenhum número é calculado nem falado

  Cenário: Mudar a porção recalcula a faixa
    Dado que vejo a faixa de um prato com arroz em porção Normal
    Quando mudo o arroz para "Bastante"
    Então a faixa aumenta na hora
    E o app não fala de novo até eu tocar em "Ouvir de novo"

  Cenário: Remover todos os alimentos no resultado
    Dado que vejo a faixa de um prato
    Quando removo todos os chips
    Então volto para "O que tem no prato?", sem número

  Cenário: Erro de cálculo
    Dado que um alimento escolhido não tem valor na tabela
    Quando toco em "Pular peso"
    Então vejo "Não consegui calcular este prato." com o alimento marcado
    E nenhuma faixa é mostrada nem falada

  Cenário: Adicionar peso depois da faixa (3b)
    Dado que vejo a faixa "450–830 kcal" com o selo "Estimativa pela foto"
    Quando toco em "Adicionar peso" e informo "482"
    Então vejo um número único com o selo "Com peso real" e o anel contínuo
    E o app não fala sozinho, e "Ouvir de novo" indica resultado novo

  Cenário: Peso inválido ao adicionar depois
    Dado que vejo a faixa de um prato
    Quando toco em "Adicionar peso" e informo "5000"
    Então vejo a mensagem pedindo para conferir o peso
    E a faixa e o selo "Estimativa pela foto" continuam como estavam

  Cenário: Confirmar refeição só foto com Saúde autorizado
    Dado que vejo a faixa 449–833 kcal com centro 641 kcal, 38 g de proteína, 72 g de carboidratos e 21 g de gordura
    Quando toco em "Confirmar" e o "Desfazer" termina
    Então a lista de hoje mostra "450–830 kcal" com o selo "Pela foto"
    E o Apple Saúde recebe 641 kcal, 38 g, 72 g e 21 g no horário da foto
    E as amostras levam os metadados de confiança "photo" e da faixa

  Cenário: Total do dia com estimativa
    Dado que hoje tenho um almoço de 640 kcal com peso real e um jantar 450–830 kcal pela foto
    Quando abro a lista de hoje
    Então o total mostra "~1.280 kcal" com "inclui estimativas pela foto"

  Cenário: Desfazer refeição só foto
    Dado que acabei de confirmar uma refeição só foto
    Quando toco em "Desfazer" em até 5 segundos
    Então ela sai da lista de hoje e nada é gravado no Apple Saúde

  Cenário: Hábito de pular o peso (3c)
    Dado que minhas 3 últimas refeições confirmadas foram "Estimativa pela foto"
    Quando escolho os alimentos de uma nova refeição
    Então o botão principal é "Ver estimativa" e "Informar peso" aparece como texto
    E, depois que eu confirmar uma refeição com peso, a ordem volta ao padrão
```

## Fatiamento

| # | Fatia | Valor para o usuário | Tamanho (P/M/G) | Depende de |
|---|---|---|---|---|
| 3a | **Pular peso → faixa → confirmar:** "Pular peso" na fase B (flag `skipWeight`), resultado só foto (faixa, anel tracejado, selo, "~", fala "Entre…"), porção a um toque (RN6), confirmar para a lista de hoje e o Saúde (valor central + metadados). | Registrar jantar, delivery e casa. É o que move a North Star. | P | 1a, 2 |
| 3b | **Adicionar peso depois da faixa:** link "Adicionar peso" no resultado só foto e a transição animada tracejado → contínuo, faixa → número. | Quem tem balança perto não precisa recomeçar; o momento "Sexy" da fatia. | P | 3a |
| 3c | **O app aprende o hábito:** inverte a ordem dos botões na fase B depois de 3 refeições só foto seguidas e volta ao usar o peso. | O "como ele sabia?": o caminho certo já vem na frente, sem configuração. | P | 3a |

Notas:
- Estados vazio e de erro entram na 3a (reaproveitam os da fase A e o erro de cálculo da 1a).
- Os contadores locais das métricas (refeições por confiança, "Adicionar peso" usado) entram na fatia que cria o gesto medido (3a e 3b).

## Perguntas em aberto

1. **Metadados próprios no Saúde (RN9):** vale gravar `PratoConfidence` e a faixa, mesmo sem efeito visível hoje? A alternativa é não gravar nada além do valor central (como a fatia 2 já faz) e decidir quando existir edição.
2. **Porção a um toque (RN6):** segmentado sob a grade para o chip selecionado, ciclo no próprio chip (Normal → Bastante → Pouco) ou outra forma? Decisão do Pilar 2; afeta o tamanho da 3a se pedir componente novo.
3. **±30% é honesto sem reconhecimento?** A margem do produto pressupõe a foto estimando proporções. Com porções típicas fixas, o erro real pode ser maior. Medir no conjunto de 50 pratos antes de ligar a flag em QA; se for maior, alargar (como prevê a métrica de qualidade do produto).
4. **Hábito (RN8):** 3 refeições seguidas é o gatilho certo? Considerar horário (ex.: só no jantar) quando houver dados do TestFlight.
5. **Critério para ligar `skipWeight` em QA:** junto com a promoção da 1a + fatia 2 (ainda não feita) ou num upload seguinte?

## Premissas assumidas

- Sem reconhecimento (1b não feita): os alimentos são escolhidos por chips e o tamanho vem de porção típica × Pouco/Normal/Bastante (D4).
- O nível continua se chamando "Estimativa pela foto" (RN2 do produto), mesmo sem leitura da foto, para não criar um terceiro nível.
- Margem ±30% e arredondamento na dezena, como já implementado em `EstimateMargins` e `SpokenSummary`.
- Saúde recebe o valor central sem arredondar (snapshot, D7); a lista mostra a faixa arredondada; o total do dia soma os centrais arredondados, como já faz `DaySummary`.
- Metadados próprios no Saúde (`PratoConfidence`, `PratoKcalLow`, `PratoKcalHigh`): chaves de texto/número aceitas pelo HealthKit, sem efeito visível e sem nova permissão.
- "Adicionar peso" depois da faixa não fala sozinho (RN11 do produto vale para qualquer edição).
- Hábito: 3 refeições confirmadas seguidas, contadas no aparelho; nenhuma configuração exposta ao usuário.
- Flag `skipWeight` com defaults atuais (Dev YES, QA NO, Prod NO), sem mudança neste pilar.
- Sem conflito com a fatia 4 (visor): quando ela chegar, "Informar peso" ganha a leitura do visor e "Pular peso" continua igual.
- Os exemplos usam ±30% de verdade (centro 640 → 450–830). O "520–760" dos documentos da fatia 1 era ilustrativo e não bate com a margem implementada.
