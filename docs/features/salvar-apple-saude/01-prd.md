# Salvar no Apple Saúde — PRD

> Slug: `salvar-apple-saude` · Pilar 1 (PRD / Refinamento) · Fatia 2 do PRD [`foto-prato-peso-falado`](../foto-prato-peso-falado/01-prd.md) · iPhone, iOS 18+
>
> Este documento **não refaz** o PRD do produto. Ele detalha a fatia 2 ("Salvar no Apple Saúde") e herda de lá as regras RN1, RN15, RN16, RN17, RN18 e RN20, além das decisões do Pilar 3 da fatia 1 (D6 SwiftData versionado, D7 snapshot, D12 data da foto, D13 gravar depois do "Desfazer", D14 flags de build). Onde este PRD detalha uma regra herdada, ele cita a origem.

## Resumo em uma frase

Ao confirmar uma refeição, o Prato pede o Apple Saúde **uma única vez** (no primeiro salvamento) e, terminado o "Desfazer", grava calorias, proteína, carboidratos e gordura como uma refeição no Saúde; desfazer não grava nada e apagar no Prato apaga também no Saúde.

## Problema (quem sofre, quando, quanto dói)

**Quem:** o mesmo usuário da fatia 1, especialmente quem já usa o Apple Saúde como "central" (Apple Watch, app de treino, app de jejum, nutricionista que olha o Saúde) ou outro app que lê energia consumida do Saúde.

**Quando:** depois de confirmar o prato no Prato. Hoje (fatia 1a) a refeição fica presa no app: para ver o balanço do dia contra as calorias gastas no Watch, a pessoa precisa copiar os números à mão em outro app, ou desistir.

**Quanto dói:**
- Copiar 4 números por refeição em outro app anula o ganho de "15 segundos por refeição" da fatia 1.
- Quem já tem um app principal de dieta tende a abandonar um segundo app que não conversa com ele. Sem o Saúde, o Prato compete com esses apps em vez de alimentá-los.
- O risco inverso também dói: se o app gravar errado (refeição duplicada, refeição desfeita que fica no Saúde, refeição apagada que continua lá), a confiança nos números cai e outros apps passam a mostrar calorias fantasmas.

## Objetivo e métrica de sucesso

**Objetivo:** toda refeição confirmada no Prato aparece no Apple Saúde de quem autorizou, sem nenhum passo extra e sem nenhuma sobra (desfeita ou apagada).

**North Star da fatia:** % de refeições confirmadas que chegam ao Saúde, entre usuários que autorizaram. Meta: ≥ 99% em até 24 h [PREMISSA].

**Métricas de apoio:**
1. **Aceite da permissão:** % de usuários que autorizam no primeiro salvamento. Meta [PREMISSA]: ≥ 60%. Se ficar abaixo de 40%, revisar o texto e o momento do pedido.
2. **Refeições órfãs:** refeições desfeitas ou apagadas no Prato que continuam no Saúde. Meta: 0 nos testes em aparelho e nenhum relato no TestFlight.
3. **Retenção D7 (do PRD do produto):** comparar quem autorizou com quem negou. Hipótese: quem autoriza retém mais. Só observação, sem meta.

**Como medir (requisito, aprendizado 1 do Pilar 5 da fatia 1):** contadores locais agregados no aparelho, sem envio para fora (RN19). Leitura por tela de Diagnóstico nos builds Dev/QA e por entrevista no TestFlight. Não há backend.

## Checagem 3S

| S | Como entrega | Risco de não entregar |
|---|---|---|
| **Simples** | Nenhuma tela nova e nenhum botão novo no caminho principal. O usuário continua fazendo só "Confirmar". O único momento novo é o sheet do sistema, uma vez na vida do app. Negou? O app segue igual, sem insistir. | Pedir a permissão na abertura do app ou a cada salvamento. Mitigação: RN2 e RN3 (pedido único e em contexto). Mostrar status de sincronização em cada linha da lista também poluiria; fica fora (ver Fora do escopo). |
| **Sexy** | Quando a gravação termina, o toast de "Desfazer" vira por um instante uma confirmação com coração animado (SF Symbol com `symbolEffect` de bounce) e haptic leve: "No Apple Saúde". No app Saúde a refeição aparece com o **horário da foto** e o **nome dos alimentos** ("Arroz, feijão carioca, frango grelhado"), não como "Energia: 640". | iOS 18 sem Liquid Glass nativo (fallback `pratoGlass()`, já aceito no PRD do produto). Repetir a animação em toda refeição cansa: limitada às 3 primeiras gravações (RN9). |
| **Surpreende** | (1) Quem negou e depois ligou o Saúde nos Ajustes do iPhone volta ao Prato e lê "Mandei suas 5 refeições desta semana para o Apple Saúde": o app percebeu sozinho e completou o que faltava (fatia 2c). (2) Apagar no Prato limpa o Saúde, sem o usuário pensar nisso. | Sem a fatia 2c, a fatia passa em Simples e Sexy, mas fica fraca em Surpreende: gravar no Saúde é esperado. **Ajuste proposto:** manter a 2c logo depois da 2a, com tamanho P, em vez de deixá-la para "um dia". |

**Veredito 3S:** a 2a sozinha passa em Simples e Sexy e é "o mínimo esperado" em Surpreende. A surpresa real vem da 2c (preencher o que faltou quando a permissão é ligada depois). Por isso a ordem recomendada é 2a → 2c → 2b.

## Fora do escopo (agora)

- **Ler** qualquer dado do Saúde (peso corporal, calorias gastas, metas) ou mostrar "balanço do dia" no Prato.
- Importar refeições gravadas por outros apps (já fora do PRD do produto).
- Micronutrientes (fibra, sódio, açúcar), água, cafeína, álcool.
- Indicador de sincronização por refeição na lista do dia (ícone por linha). O status fica só no toast e em Ajustes.
- Editar uma refeição já salva (não existe edição na fatia 1) e, por consequência, atualizar amostras no Saúde.
- Background delivery, observer queries, Apple Watch, iPad.
- Botão "Desligar Saúde" dentro do Prato: quem liga e desliga é o iPhone (Ajustes > Saúde). O Prato só mostra o status e o atalho.
- Apagar do Saúde as refeições já gravadas quando o usuário desliga a permissão ou quando a flag é desligada (ver RN15).
- Sincronização em nuvem/iCloud dos dados do Prato.

## Regras de negócio

**Permissão**

- **RN1 — Só com flag.** Tudo desta fatia vale apenas com a flag `healthKitSync` ligada (`FF_HEALTHKIT_SYNC`). Flag desligada: o app se comporta exatamente como a fatia 1a (não pede permissão, não grava, não mostra nada de Saúde, a confirmação de apagar não cita o Saúde).
- **RN2 — Pedido no primeiro salvamento.** A permissão é pedida no toque em "Confirmar" da primeira refeição, e só se o estado for "não determinado". Nunca na abertura, nunca na câmera (herda RN18 do produto e D13).
- **RN3 — Nunca pedir de novo.** Se o usuário negar, o app não chama o pedido outra vez. O caminho para religar é o atalho "Ajustes" (toast e Ajustes do Prato), que abre os Ajustes do iPhone.
- **RN4 — O que é pedido.** Só **escrita** de 4 tipos: energia consumida, proteína, carboidratos e gordura total. Nenhuma leitura [PREMISSA: apagar as próprias amostras funciona só com escrita; se o teste em aparelho mostrar o contrário, pedir leitura dos mesmos 4 tipos com o texto `NSHealthShareUsageDescription` já definido no design].
- **RN5 — A refeição nunca espera o Saúde.** A refeição entra na lista do dia na hora do "Confirmar", qualquer que seja a resposta da permissão, a disponibilidade do Saúde ou um erro de gravação.
- **RN6 — Saúde indisponível.** Se o Saúde não estiver disponível no aparelho (restrição de MDM/Tempo de Uso), o app não pede nada, não mostra toast de erro e mostra "Não disponível" só em Ajustes.

**Gravação**

- **RN7 — Quando gravar.** A gravação acontece **depois** que a janela de "Desfazer" (5 s) termina (D13). Antes disso nada vai para o Saúde. No primeiro salvamento, a janela de 5 s começa quando o sheet do sistema fecha [PREMISSA], para o usuário não perder o "Desfazer" enquanto lê o pedido.
- **RN8 — O que gravar.** Uma refeição (correlação de alimento) com 4 valores: energia em kcal, proteína, carboidratos e gordura em gramas. Valores = snapshot salvo na refeição (D7), sem recalcular. Data de início e fim = horário da foto (D12, RN16 do produto). Identificador = id da refeição no Prato (`HKMetadataKeyExternalUUID`). Nome = alimentos da refeição em pt-BR, separados por vírgula (`HKMetadataKeyFoodType`). Para refeições "Estimativa pela foto" (fatia 3), grava o valor central da faixa [PREMISSA].
- **RN9 — Confirmação visível.** Ao concluir a gravação com o app aberto, o toast mostra "No Apple Saúde" com coração animado e haptic leve por 1,5 s, **apenas nas 3 primeiras gravações bem-sucedidas** [PREMISSA]. Depois disso, a gravação é silenciosa.
- **RN10 — Sem duplicata.** Uma refeição é gravada no máximo uma vez. Antes de gravar de novo (nova tentativa), o app apaga o que houver no Saúde com o mesmo id da refeição. A refeição guarda o estado da sincronização: `pending` (aguardando), `synced` (gravada) ou `skipped` (não gravada por negação ou indisponibilidade).
- **RN11 — Falha e nova tentativa.** Se a gravação falhar com permissão concedida, ou se o app for fechado antes do fim da janela, a refeição fica `pending` e o app tenta de novo na próxima vez que ficar ativo, sem aviso extra. Na primeira falha visível, toast "Não consegui gravar no Apple Saúde agora; tento de novo depois." (texto do design). Pendências com mais de 7 dias são abandonadas e viram `skipped` [PREMISSA].

**Desfazer e apagar**

- **RN12 — Desfazer não toca no Saúde.** "Desfazer" dentro dos 5 s remove a refeição do Prato e cancela a gravação; nada chega ao Saúde (consequência de RN7).
- **RN13 — Apagar no Prato apaga no Saúde.** Apagar uma refeição `synced` remove do Saúde a refeição e os 4 valores identificados pelo id dela. Apagar uma refeição `pending` cancela a gravação. A confirmação de apagar diz "Apagar esta refeição? Ela também sai do Apple Saúde." só quando a refeição está `synced` ou `pending`; nas demais, só "Apagar esta refeição?".
- **RN14 — Apagar nunca trava.** A refeição sai do Prato mesmo que o Saúde falhe ao apagar. Se a falha for por falta de permissão (o usuário desligou o Saúde depois), toast "Apagada no Prato. No Apple Saúde ela continua; apague por lá." Se for falha temporária, o id vai para uma fila e o app tenta apagar de novo na próxima abertura [PREMISSA].
- **RN15 — Desligar não apaga.** Negar a permissão depois, ou desligar a flag, não apaga nada que já esteja no Saúde (05-entrega da fatia 1). Os dados no Saúde são do usuário.

**Religar e completar (fatia 2c)**

- **RN16 — Completar ao religar.** Quando o app fica ativo e percebe que a escrita passou de negada para autorizada, ele grava as refeições `skipped` dos **últimos 7 dias** [PREMISSA] (respeitando RN10) e mostra uma vez: "Mandei suas N refeições desta semana para o Apple Saúde." Com N = 0, nada aparece.

**Status e medição**

- **RN17 — Status em Ajustes (fatia 2b).** Ajustes do Prato mostra "Apple Saúde: Ligado / Desligado / Não disponível". Desligado mostra o botão "Abrir Ajustes do iPhone". Textos já definidos no design (`settings.health*`).
- **RN18 — Toast de "Saúde desligado" uma vez por sessão.** Com permissão negada, o toast de salvar ganha a segunda linha "O Apple Saúde está desligado para o Prato." + **Ajustes** na primeira refeição da sessão; nas seguintes, toast normal (design, estado "Salvo, Saúde negado").
- **RN19 — Contadores locais.** O app soma no aparelho, sem enviar para lugar nenhum: permissão concedida, permissão negada, gravações ok, gravações com falha, apagamentos no Saúde, refeições completadas ao religar. Os valores aparecem numa seção "Diagnóstico" dos Ajustes, visível só nos builds Dev e QA [PREMISSA].
- **RN20 — Linguagem.** Nenhum texto desta fatia fala em "saúde" como benefício ("melhore sua saúde"). Só "Apple Saúde" como nome do app (herda RN20 do produto).

## Critérios de aceite

```gherkin
Funcionalidade: Salvar no Apple Saúde

  Contexto:
    Dado que a flag healthKitSync está ligada

  Cenário: Primeiro salvamento pede a permissão (RN2, RN5, RN7)
    Dado que nunca respondi ao pedido do Apple Saúde
    Quando confirmo minha primeira refeição
    Então a refeição aparece na lista de hoje
    E o sheet do sistema do Apple Saúde aparece pedindo escrita de energia, proteína, carboidratos e gordura
    E o contador de 5 segundos do "Desfazer" só começa quando o sheet fecha

  Cenário: Gravação depois do Desfazer (caminho feliz, RN7, RN8, RN9)
    Dado que autorizei o Apple Saúde
    E esta é uma das 3 primeiras refeições gravadas
    Quando confirmo uma refeição de 640 kcal, 38 g de proteína, 72 g de carboidratos e 21 g de gordura, com foto tirada às 12:47
    E os 5 segundos do "Desfazer" terminam
    Então o Apple Saúde tem uma refeição às 12:47 com esses 4 valores e o nome dos alimentos
    E o toast mostra "No Apple Saúde" com o coração animado e um haptic leve
    E a refeição fica marcada como sincronizada

  Cenário: Gravações seguintes são silenciosas (RN9)
    Dado que já tive 3 gravações bem-sucedidas
    Quando a quarta refeição é gravada
    Então nenhum "No Apple Saúde" aparece e nenhum haptic extra toca

  Cenário: Desfazer não grava nada (RN12)
    Dado que autorizei o Apple Saúde e acabei de confirmar uma refeição
    Quando toco em "Desfazer" antes dos 5 segundos
    Então a refeição sai da lista de hoje
    E nenhuma amostra dessa refeição existe no Apple Saúde

  Cenário: Permissão negada não bloqueia (RN3, RN5, RN18)
    Dado que neguei o Apple Saúde
    Quando confirmo a primeira refeição desta sessão
    Então a refeição é salva no Prato
    E o toast mostra "O Apple Saúde está desligado para o Prato." com o link "Ajustes"
    E o pedido de permissão não aparece de novo
    E a refeição fica marcada como não gravada (skipped)

  Cenário: Segundo salvamento negado na mesma sessão (RN18)
    Dado que neguei o Apple Saúde e já vi o aviso nesta sessão
    Quando confirmo outra refeição
    Então vejo só o toast normal "Refeição salva." com "Desfazer"

  Cenário: Saúde indisponível (RN6)
    Dado que o Apple Saúde não está disponível neste iPhone
    Quando confirmo uma refeição
    Então a refeição é salva no Prato sem pedido de permissão e sem aviso de erro

  Cenário: Falha ao gravar com permissão (erro, RN11)
    Dado que autorizei o Apple Saúde
    E o Apple Saúde devolve erro ao gravar
    Quando os 5 segundos do "Desfazer" terminam
    Então a refeição continua na lista do Prato
    E vejo "Não consegui gravar no Apple Saúde agora; tento de novo depois."
    E a refeição fica pendente

  Cenário: App fechado durante o Desfazer (RN11)
    Dado que confirmei uma refeição e fechei o app antes dos 5 segundos
    Quando abro o app de novo
    Então a refeição pendente é gravada no Apple Saúde uma única vez, sem aviso

  Cenário: Nova tentativa não duplica (RN10)
    Dado que uma refeição pendente chegou a ser gravada parcialmente no Apple Saúde
    Quando o app tenta de novo
    Então o Apple Saúde fica com exatamente uma refeição com aquele id e os 4 valores

  Cenário: Apagar uma refeição sincronizada (RN13)
    Dado que uma refeição já está no Apple Saúde
    Quando deslizo para apagar
    Então a confirmação diz "Apagar esta refeição? Ela também sai do Apple Saúde."
    E ao tocar em "Apagar" a refeição sai da lista e do Apple Saúde (refeição e os 4 valores)

  Cenário: Apagar uma refeição que não foi para o Saúde (RN13)
    Dado que a refeição foi salva com o Apple Saúde negado
    Quando deslizo para apagar
    Então a confirmação diz só "Apagar esta refeição?"

  Cenário: Apagar depois de desligar o Saúde (erro, RN14)
    Dado que uma refeição está no Apple Saúde e depois desliguei a permissão de escrita do Prato
    Quando apago a refeição no Prato
    Então ela sai da lista do Prato
    E vejo "Apagada no Prato. No Apple Saúde ela continua; apague por lá."

  Cenário: Religar o Saúde completa a semana (fatia 2c, RN16)
    Dado que neguei o Apple Saúde e salvei 5 refeições nos últimos 7 dias e 2 refeições antes disso
    E liguei o Prato nos Ajustes do iPhone > Saúde
    Quando volto para o Prato
    Então as 5 refeições dos últimos 7 dias são gravadas no Apple Saúde com o horário de cada foto
    E vejo uma única vez "Mandei suas 5 refeições desta semana para o Apple Saúde."
    E as 2 refeições mais antigas não são gravadas

  Cenário: Religar sem nada para completar (caso vazio, RN16)
    Dado que neguei o Apple Saúde e não salvei nenhuma refeição nos últimos 7 dias
    Quando ligo o Saúde e volto para o Prato
    Então nenhum aviso aparece

  Cenário: Status em Ajustes (fatia 2b, RN17)
    Dado que neguei o Apple Saúde
    Quando abro Ajustes do Prato
    Então vejo "Apple Saúde: Desligado" e o botão "Abrir Ajustes do iPhone"

  Cenário: Flag desligada (RN1)
    Dado que a flag healthKitSync está desligada
    Quando confirmo, desfaço ou apago uma refeição
    Então o app não pede permissão, não grava nem apaga nada no Apple Saúde
    E a confirmação de apagar não cita o Apple Saúde
```

## Fatiamento

| # | Fatia | Valor para o usuário | Tamanho (P/M/G) | Depende de |
|---|---|---|---|---|
| 2a | **Refeição no Saúde, ida e volta:** permissão no primeiro "Confirmar"; gravação dos 4 valores (com horário da foto e nome dos alimentos) depois do "Desfazer"; desfazer não grava; apagar remove do Saúde; negado/indisponível não bloqueiam (toast com "Ajustes" uma vez por sessão); pendente tenta de novo ao abrir; confirmação "No Apple Saúde" nas 3 primeiras; contadores locais + Diagnóstico Dev/QA. | A refeição aparece no app Saúde (e nos apps que leem dele) sem nenhum passo extra, e nunca fica sobrando lá. | M | 1a (em `develop`) |
| 2c | **Religou? Completei a semana:** ao perceber que a escrita foi autorizada depois de negada, grava as refeições `skipped` dos últimos 7 dias e avisa uma vez. | O momento "como ele sabia?": quem mudou de ideia não perde a semana. | P | 2a |
| 2b | **Status do Saúde em Ajustes:** "Ligado / Desligado / Não disponível" e atalho para os Ajustes do iPhone. | Saber, a qualquer hora, se o Prato está mandando para o Saúde e como religar. | P | 2a |

Notas:
- A ordem é por valor: a 2c vem antes da 2b porque é ela que dá o "Surpreende" da fatia; o atalho para Ajustes já existe no toast da 2a.
- A 2a é M e não deve crescer. Se o Pilar 3 avaliar que fica G, quebrar em **2a-1** (permissão + gravar depois do "Desfazer" + desfazer não grava + negado não bloqueia) e **2a-2** (apagar sincronizado + pendentes na abertura). Nesse caso, a 2a-1 vai para produção só com a 2a-2 já pronta ou com a flag desligada em Prod, porque sem apagar sincronizado o app deixaria refeições órfãs no Saúde (métrica de apoio 2).
- Estados vazio e de erro de cada fatia já estão nos critérios de aceite dela.
- Pré-requisitos manuais (fora do código, ação do usuário, herdados do 05-entrega da fatia 1): capability HealthKit nos três App IDs e regeneração dos perfis; URL de política de privacidade publicada. Não impedem o Pilar 2 nem o desenvolvimento com fake, mas impedem testar em aparelho e enviar ao TestFlight com a flag ligada.

## Perguntas em aberto

1. **Apagar as próprias amostras exige permissão de leitura?** A premissa (RN4) é que não. Precisa ser confirmado em aparelho logo na primeira tarefa da 2a (pergunta 6 do 03-arquitetura da fatia 1). Se exigir, o pedido passa a incluir leitura dos 4 tipos.
2. **Correlação ou 4 amostras soltas?** A correlação de alimento agrupa os valores como "uma refeição", mas nem todo app que lê do Saúde mostra correlações. Confirmar em aparelho como a refeição aparece no app Saúde (nome do alimento visível?) e em pelo menos um app popular de dieta.
3. **Janela de 7 dias para completar (2c) e para abandonar pendências (RN11)** é o número certo? Mais tempo completa mais, mas pode surpreender mal ("de onde vieram essas refeições de 20 dias atrás?").
4. **A confirmação "No Apple Saúde" nas 3 primeiras gravações** é suficiente para o usuário confiar que está funcionando, ou ele vai querer um sinal permanente (ícone por linha)? Validar no TestFlight.
5. **O "Desfazer" deve começar a contar só depois do sheet do sistema no primeiro salvamento** (RN7)? Alternativa: pedir a permissão antes de a refeição entrar na lista. Decisão de design (Pilar 2).

## Premissas assumidas

- **[PREMISSA]** Escrita sem leitura basta para apagar as amostras que o próprio app gravou (RN4).
- **[PREMISSA]** No primeiro salvamento, o contador do "Desfazer" começa quando o sheet do sistema fecha (RN7).
- **[PREMISSA]** Refeições "Estimativa pela foto" (fatia 3) gravam o valor central da faixa (RN8).
- **[PREMISSA]** "No Apple Saúde" aparece só nas 3 primeiras gravações bem-sucedidas (RN9).
- **[PREMISSA]** Pendências com mais de 7 dias viram `skipped`; a 2c completa só os últimos 7 dias (RN11, RN16).
- **[PREMISSA]** Falha temporária ao apagar no Saúde entra numa fila e é tentada de novo na próxima abertura (RN14).
- **[PREMISSA]** Diagnóstico com os contadores locais só em Dev e QA (RN19); em Prod não há tela nem envio.
- **[PREMISSA]** Metas: entrega ≥ 99% em até 24 h; aceite da permissão ≥ 60%. Chutes iniciais, revisar após o primeiro TestFlight com a flag ligada.
- O estado da sincronização entra na refeição via `SchemaV2` com migração leve (`healthSyncRaw`, `healthSyncedAt`), como previsto no 03-arquitetura da fatia 1; a fila de apagamentos pendentes fica fora do schema (detalhe do Pilar 3).
- A flag `healthKitSync` continua ligada só em Dev e desligada em QA e Prod até o checklist em aparelho passar; ela é removida quando a fatia estiver estável em produção (D14).
- Textos e estados de tela já definidos no 02-design da fatia 1 (`today.healthOff`, `today.healthWriteFailed`, `today.delete.confirm`, `settings.health*`, `NSHealthUpdateUsageDescription`) são reaproveitados; os novos ("No Apple Saúde", "Mandei suas N refeições…", "Apagada no Prato…", seção Diagnóstico) entram no Pilar 2.
