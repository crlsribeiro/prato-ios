# Foto do prato com peso falado — PRD

> Slug: `foto-prato-peso-falado` · Pilar 1 (PRD / Refinamento) · Plataforma: iPhone, iOS 18+ · Idiomas: en (base do código) + pt-BR (público principal)

## Resumo em uma frase

O usuário fotografa o prato, informa o peso da balança do restaurante por quilo (foto do visor ou digitado) e o Prato **fala em voz alta** as calorias e os macros calculados com o peso real; um toque confirma e a refeição vai para o dia e para o Apple Saúde.

## Problema (quem sofre, quando, quanto dói)

**Quem:** brasileiros adultos que querem acompanhar o que comem (perder peso, ganhar massa ou só ter noção) e que almoçam fora, muitas vezes em restaurante por quilo.

**Quando:** no meio do almoço, com o prato na mão, a fila andando e pouco tempo. Depois disso, a motivação some e a refeição não é registrada.

**Quanto dói:**
- Registrar uma refeição em apps tradicionais exige buscar cada alimento numa base, escolher a porção e digitar números. São vários minutos por refeição, e a maioria desiste na primeira ou segunda semana.
- O maior erro não é o alimento, é a **porção**. Quem chuta "uma concha de feijão" erra muito para mais ou para menos. Estimativa só pela foto também erra muito, porque a foto não mostra volume nem densidade.
- No restaurante por quilo, o dado mais preciso possível, **o peso real em gramas**, aparece no visor da balança e é jogado fora. Ninguém usa esse número.

## Objetivo e métrica de sucesso

**Objetivo:** registrar uma refeição em menos de 15 segundos, com número confiável o bastante para a pessoa continuar usando depois da primeira semana.

**North Star:** refeições confirmadas por usuário ativo por semana (meta inicial [PREMISSA]: mediana ≥ 7, ou seja, pelo menos uma refeição por dia).

**Métricas de apoio:**
1. **Tempo até confirmar:** mediana entre abrir a câmera e o toque de confirmação ≤ 15 s (com peso) e ≤ 10 s (só foto).
2. **Uso do peso:** % das refeições confirmadas que têm peso real (meta [PREMISSA]: ≥ 30% entre usuários que almoçam fora). Mostra se o "momento uau" está sendo usado.
3. **Retenção D7:** % dos usuários que confirmam ao menos uma refeição no 7º dia após a primeira (meta [PREMISSA]: ≥ 35%).

**Métrica de qualidade (interna, antes de cada release):** erro absoluto percentual médio de calorias num conjunto de referência de pratos brasileiros pesados e calculados à mão [PREMISSA: 50 pratos]. Meta: ≤ 35% só com foto e ≤ 15% com peso real. Se a meta não for atingida, a faixa mostrada ao usuário (RN3) é alargada até refletir o erro medido.

## Checagem 3S

| S | Como entrega | Risco de não entregar |
|---|---|---|
| **Simples** | Uma ação por tela: apontar a câmera → (opcional) informar o peso → ouvir → um toque para confirmar. Sem busca em base de alimentos. O peso é opcional e entra no mesmo fluxo, sem modo separado. | Se a lista de alimentos reconhecidos errar muito, o usuário vira digitador de correções e o "simples" morre. Mitigação: correção por chips de alimentos comuns, nunca por busca livre como caminho principal. |
| **Sexy** | Câmera em tela cheia com controles em Liquid Glass; o número "cai" com animação numérica e haptic de sucesso; o anel de confiança muda de "estimativa" para "peso real" com transição visível; visual escuro com verde de destaque já definido no DesignSystem. | iOS 18 não tem Liquid Glass nativo; o app usa o fallback `pratoGlass()` do DesignSystem. Em iOS 18 a experiência fica menos rica. |
| **Surpreende** | O app **lê o visor da balança** e **fala** "Cerca de 640 calorias, 38 gramas de proteína" antes que o usuário olhe para a tela. Ninguém espera que o app ouça a balança e responda em voz. | Visor de 7 segmentos é difícil para OCR e o restaurante é barulhento. Se a leitura falhar com frequência, a surpresa vira frustração. Mitigação: o peso lido aparece sempre pré-preenchido para confirmar e o campo digitado está a um toque (RN7). |

**Veredito 3S:** passa nos três, com dois ajustes já incorporados: (1) o peso é opcional, para o app servir também fora do restaurante por quilo; (2) a fala respeita o contexto (modo silencioso e fones), para o momento "uau" não virar constrangimento no restaurante.

## Fora do escopo (agora)

- Metas, dietas, planos alimentares, recomendações de saúde ou qualquer conselho médico.
- Busca livre em base de alimentos como fluxo principal e leitura de código de barras.
- Leitura de preço (R$) ou do cupom do restaurante.
- Balanças Bluetooth/inteligentes e integração com sistemas de restaurante.
- Gráficos, tendências e histórico além da lista do dia e da navegação por dias anteriores.
- Sincronização em nuvem ou envio de fotos para servidor. (Conta e login entraram depois, opcionais e só no iPhone: [login](../login/01-prd.md).)
- Apple Watch, iPad, Mac e visionOS.
- Água, micronutrientes (fibra, sódio etc.) e álcool.
- Importar refeições do Apple Saúde gravadas por outros apps.
- Compartilhamento social.

## Regras de negócio

**Estimativa e confiança**

- **RN1 — Sempre estimativa.** Todo número de calorias e macros é apresentado e falado como estimativa ("cerca de", "entre"). Nunca como valor exato.
- **RN2 — Dois níveis de confiança, visíveis.** Cada refeição tem um nível: **"Estimativa pela foto"** (sem peso) ou **"Com peso real"** (com peso). O nível aparece na tela de resultado, na lista do dia e é salvo junto com a refeição.
- **RN3 — Só foto = faixa.** Sem peso, o app mostra uma faixa de calorias (ex.: 520–760 kcal) e o valor central em destaque menor. A faixa padrão é ±30% do valor central [PREMISSA], ajustada pelo erro medido na métrica de qualidade.
- **RN4 — Com peso = número único.** Com peso, o total em gramas é o peso informado; o app distribui esse peso entre os alimentos reconhecidos pela proporção estimada na foto e calcula calorias e macros com a tabela nutricional. Mostra número único com margem de ±15% [PREMISSA] em texto secundário.
- **RN5 — Tabela nutricional.** Valores por 100 g vêm de uma tabela brasileira de composição de alimentos (TACO) [PREMISSA], embarcada no app. A versão da tabela é registrada.

**Peso**

- **RN6 — Peso válido.** Aceito entre 50 g e 2.000 g [PREMISSA]. O usuário pode digitar em gramas ("482") ou quilos ("0,482"): valor menor que 10 é tratado como kg, senão como g. O app mostra sempre a conversão em gramas antes de calcular. Fora da faixa: mensagem pedindo para conferir e nada é calculado.
- **RN7 — Leitura do visor da balança.** O app procura no visor um número de peso (com "kg" ou "g", ou no formato 0,000). Ignora preço (R$) e preço por kg. O peso lido **sempre** aparece pré-preenchido para o usuário ver; nunca é usado sem estar visível. Se a leitura falhar ou houver dois candidatos plausíveis, abre o teclado numérico com o melhor candidato (ou vazio).
- **RN8 — Tara.** O peso informado é considerado **peso líquido da comida** (a balança do restaurante já desconta o prato) [PREMISSA].

**Fala**

- **RN9 — O que é falado.** Em pt-BR (ou no idioma do app): calorias arredondadas para a dezena e proteína, carboidrato e gordura em gramas inteiros. Exemplo com peso: "Cerca de 640 calorias. 38 gramas de proteína, 72 de carboidrato e 21 de gordura." Sem peso: "Entre 520 e 760 calorias…". Duração alvo ≤ 7 s.
- **RN10 — Quando falar.** Fala automaticamente quando o resultado aparece **se** houver fone conectado **ou** o aparelho não estiver em modo silencioso [PREMISSA]. Em silêncio e sem fone, não fala e dá só haptic. Botão "Ouvir de novo" sempre disponível. Com VoiceOver ativo, o resultado é anunciado pelo VoiceOver, sem fala duplicada. Ajuste "Falar resultado" (liga/desliga) nas preferências.
- **RN11 — Edição não fala sozinha.** Se o usuário corrigir alimentos ou peso, os números são recalculados na tela; a fala só repete se ele tocar "Ouvir de novo".

**Reconhecimento e correção**

- **RN12 — Processamento no aparelho.** Reconhecimento, leitura do visor e cálculo acontecem no iPhone. Nenhuma foto sai do aparelho.
- **RN13 — Alimentos editáveis por chips.** O resultado lista os alimentos reconhecidos como chips. O usuário pode remover um chip ou adicionar um alimento de uma lista curta de itens comuns de restaurante por quilo (arroz, feijão, farofa, salada, frango grelhado, carne, macarrão, batata etc.). A busca livre fica como último recurso, fora do caminho principal.
- **RN14 — Nada reconhecido.** Se nenhum alimento for reconhecido, não há número inventado: o app mostra o estado vazio com "Tentar de novo" e "Escolher alimentos".

**Salvar**

- **RN15 — Só salva com confirmação.** Nada é gravado no dia ou no Saúde sem o toque de confirmação. Um toque basta.
- **RN16 — Dia da refeição.** A refeição entra no dia (fuso local) e horário em que a foto foi tirada.
- **RN17 — Desfazer.** Após confirmar, um "Desfazer" fica disponível por 5 s. Apagar uma refeição no app apaga também as amostras que o app gravou no Saúde.
- **RN18 — Apple Saúde.** O app grava energia consumida, proteína, carboidratos e gordura total como uma refeição (correlação de alimento). A permissão é pedida **no primeiro salvamento**, não na abertura. Se negada ou indisponível, a refeição é salva só no app, sem erro bloqueante, e o app não pede de novo (mostra um atalho discreto para os Ajustes).
- **RN19 — Foto guardada.** Uma miniatura da foto fica salva só no aparelho, para identificar a refeição na lista do dia [PREMISSA].

**Linguagem**

- **RN20 — Sem promessa de saúde.** Nenhum texto ou fala usa "saudável", "ruim", "você deveria" ou termos médicos. No primeiro uso aparece uma nota curta: "Os valores são estimativas para referência. O Prato não é um app médico."

## Critérios de aceite

```gherkin
Funcionalidade: Foto do prato com peso falado

  Cenário: Resultado com peso digitado (caminho feliz, momento uau)
    Dado que tirei a foto de um prato com arroz, feijão e frango
    E o app reconheceu os três alimentos
    Quando digito "482" no peso
    Então vejo "482 g" e um número único de calorias com o selo "Com peso real"
    E vejo proteína, carboidrato e gordura em gramas
    E o app fala as calorias e os macros em pt-BR, se não estiver em modo silencioso ou se houver fone conectado

  Cenário: Peso em quilos
    Dado que estou na tela de peso
    Quando digito "0,482"
    Então o app mostra "482 g" antes de calcular

  Cenário: Peso fora da faixa
    Dado que estou na tela de peso
    Quando digito "5000"
    Então vejo a mensagem pedindo para conferir o peso
    E nenhum valor é calculado nem falado

  Cenário: Leitura do visor da balança com sucesso
    Dado que fotografo o visor da balança mostrando "0,482 kg" e "R$ 33,74"
    Quando a leitura termina
    Então o campo de peso aparece preenchido com "482 g", não com o preço
    E posso confirmar com um toque ou corrigir

  Cenário: Leitura do visor falha
    Dado que fotografo o visor, mas o número está ilegível
    Quando a leitura termina sem um peso confiável
    Então o teclado numérico abre para eu digitar o peso
    E nenhum valor é calculado até eu informar um peso válido

  Cenário: Só foto, sem peso
    Dado que tirei a foto do prato e pulei o peso
    Quando o resultado aparece
    Então vejo uma faixa de calorias (ex.: "520–760 kcal") com o selo "Estimativa pela foto"
    E a fala diz "Entre 520 e 760 calorias"

  Cenário: Nenhum alimento reconhecido (estado vazio)
    Dado que fotografei algo que não é comida
    Quando o reconhecimento termina
    Então vejo "Não encontrei comida nesta foto" com "Tentar de novo" e "Escolher alimentos"
    E nenhum número é mostrado nem falado

  Cenário: Corrigir alimentos
    Dado que o app reconheceu "macarrão" por engano
    Quando removo o chip "macarrão" e adiciono "batata"
    Então calorias e macros são recalculados na hora
    E o app não fala de novo até eu tocar em "Ouvir de novo"

  Cenário: Modo silencioso sem fone
    Dado que o iPhone está em modo silencioso e sem fone
    Quando o resultado aparece
    Então o app não fala, faz um haptic de sucesso
    E o botão "Ouvir de novo" está visível

  Cenário: VoiceOver ativo
    Dado que o VoiceOver está ativo
    Quando o resultado aparece
    Então o resultado é anunciado uma única vez pelo VoiceOver, sem fala duplicada

  Cenário: Confirmar e salvar com Saúde autorizado
    Dado que vejo o resultado e o acesso ao Apple Saúde está autorizado
    Quando toco em "Confirmar"
    Então a refeição aparece na lista de hoje com miniatura, horário, calorias e selo de confiança
    E energia, proteína, carboidrato e gordura são gravados no Apple Saúde

  Cenário: Primeiro salvamento pede permissão do Saúde
    Dado que nunca autorizei o Apple Saúde
    Quando confirmo minha primeira refeição
    Então o app pede a permissão do Saúde nesse momento
    E a refeição é salva no app independentemente da resposta

  Cenário: Saúde negado (erro não bloqueante)
    Dado que neguei o acesso ao Apple Saúde
    Quando confirmo uma refeição
    Então a refeição é salva no app
    E vejo um aviso discreto com atalho para os Ajustes, sem novo pedido de permissão

  Cenário: Desfazer
    Dado que acabei de confirmar uma refeição
    Quando toco em "Desfazer" em até 5 segundos
    Então a refeição sai da lista de hoje e do Apple Saúde

  Cenário: Câmera negada (erro)
    Dado que neguei acesso à câmera
    Quando abro o app
    Então vejo explicação curta com atalho para os Ajustes
    E posso escolher uma foto da galeria

  Cenário: Dia vazio
    Dado que ainda não registrei nada hoje
    Quando abro a lista de hoje
    Então vejo um estado vazio convidando a fotografar o prato, com o botão da câmera em destaque
```

## Fatiamento

| # | Fatia | Valor para o usuário | Tamanho (P/M/G) | Depende de |
|---|---|---|---|---|
| 1 | **Prato por quilo falado (peso digitado):** foto do prato → chips dos alimentos reconhecidos (lista curta de itens de restaurante por quilo) → digita o peso → app calcula com a TACO e **fala** → confirma → entra na lista de hoje (local). | O momento "uau" completo pelo caminho mais barato: número com peso real, falado, em um toque. Prova a ideia no restaurante. | M | — |
| 2 | **Salvar no Apple Saúde:** permissão no primeiro salvamento, gravação dos 4 valores, desfazer e apagar sincronizados. | A refeição aparece no app Saúde e em outros apps que a pessoa já usa. | P | 1 |
| 3 | **Só foto, sem peso:** pular o peso e receber a faixa com selo "Estimativa pela foto". | Serve em casa, no delivery e em qualquer restaurante, não só no por quilo. | P | 1 |
| 4 | **Ler o visor da balança:** fotografar o visor e ter o peso pré-preenchido, ignorando o preço. | Tira a última digitação do fluxo; é a parte "como ele sabia?" | M | 1 |
| 5 | **Uma foto só (prato + visor):** se a foto do prato mostrar o visor da balança, o peso é lido da mesma foto, sem segundo passo. | Fluxo de uma foto, um toque. Surpresa máxima. | M | 4 |
| 6 | **Resumo do dia fora do app:** widget de tela de início com calorias e macros de hoje. | Ver o total do dia sem abrir o app. | P | 1 |

Notas:
- Os estados vazio e de erro de cada tela entram na fatia em que a tela nasce (não são fatia separada).
- A fatia 1 só é M se o reconhecimento for limitado aos ~30 alimentos mais comuns de restaurante por quilo e a correção por chips estiver incluída. Se o Pilar 3 concluir que o reconhecimento sozinho é G, quebrar em 1a (escolher alimentos por chips + peso + fala + salvar, sem reconhecimento) e 1b (sugestão automática dos chips pela foto). A 1a já entrega o "uau" do peso falado.

## Perguntas em aberto

1. **Qual modelo reconhece os alimentos no aparelho, no iOS 18?** O Foundation Models exige iOS 26 e aparelhos com Apple Intelligence, e a entrada de imagem ainda precisa ser confirmada. Para iOS 18 provavelmente é preciso um modelo Core ML próprio (pratos brasileiros) ou o classificador genérico do Vision, que conhece pouca comida brasileira. Decisão do Pilar 3, mas define se a fatia 1 é M ou precisa ser quebrada.
2. **Como estimar a proporção de cada alimento na foto** (área ocupada? segmentação?) para distribuir o peso? Afeta diretamente o erro "com peso real".
3. **A balança dos restaurantes alvo já desconta o prato?** Se não, é preciso um ajuste de tara (ex.: "descontar prato: 300 g").
4. **A fala deve ignorar o modo silencioso?** A premissa é respeitar (RN10); o "uau" pode exigir falar sempre na primeira vez.
5. **Como medir as métricas sem backend nem conta?** (App Analytics da App Store, telemetria anônima opt-in ou só testes com usuários.) Define o que o Pilar 5 consegue acompanhar.
6. **A TACO tem licença e cobertura suficientes** para pratos de restaurante (preparações, molhos, frituras)? Precisaremos de uma tabela complementar?
7. **Se o deployment target vai subir para iOS 26** para usar Liquid Glass nativo e Foundation Models, ou se fica iOS 18 com fallback.

## Premissas assumidas

- Público principal brasileiro, interface em pt-BR; código, chaves e idioma base em inglês (String Catalog en + pt-BR).
- Só iPhone, retrato, modo escuro (como no `project.yml` atual). Deployment target iOS 18.
- Tudo no aparelho: sem servidor, [conta opcional](../login/01-prd.md), sem envio de fotos.
- Persistência local da lista do dia (SwiftData, conforme o README); decisão final no Pilar 3.
- Tabela nutricional TACO embarcada, valores por 100 g.
- O peso da balança é peso líquido da comida (tara já descontada).
- Faixa de peso válida 50 g–2.000 g; número < 10 interpretado como kg.
- Margem padrão: ±30% sem peso, ±15% com peso, até ser substituída pelo erro medido no conjunto de referência (50 pratos).
- A fala respeita o modo silencioso, exceto com fone conectado.
- Miniatura da foto guardada só no aparelho.
- Metas da North Star e das métricas de apoio são chutes iniciais, a revisar após o primeiro TestFlight.
- As telas usam `ViewState` (idle, loading com skeleton, loaded, empty, failed) e `AppError` do pacote Core; novos erros (câmera negada, peso inválido, nada reconhecido, Saúde negado) entram no `AppError` no Pilar 3.
