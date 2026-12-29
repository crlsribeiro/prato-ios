# Home, Conta e Sobre — PRD

> Slug: `home-conta-sobre` · Pilar 1 (PRD / Refinamento) · iPhone, iOS 18+ · Idiomas: en (base do código) + pt-BR (público principal)
>
> **Versão 2, com a jornada aprovada pelo dono em 28/12/2026.** Substitui a versão do [PR #80](https://github.com/crlsribeiro/prato-ios/pull/80), que não tinha meta de calorias.
>
> Muda decisões de [`foto-prato-peso-falado`](../foto-prato-peso-falado/01-prd.md) e de [`login`](../login/01-prd.md); ver [O que muda nas promessas atuais](#o-que-muda-nas-promessas-atuais).

## Resumo em uma frase

A pessoa responde quatro perguntas, descobre de quantas calorias e de quanta água precisa por dia, e a home mostra a cada prato quanto ainda falta.

## Problema (quem sofre, quando, quanto dói)

**Quem:** quem quer perder peso ou manter a dieta e não sabe quanto precisa comer; e quem só quer enxergar o que come.

| Dor | Quando | Quanto dói |
|---|---|---|
| "Comi 640 calorias. Isso é muito ou pouco para mim?" O app dá o número do prato, sem referência | Depois de cada refeição | Alta: é a pergunta que o número sozinho não responde |
| Calcular a própria necessidade exige fórmula, tabela e site | Ao começar | Alta: muita gente desiste aqui |
| O app abre pedindo foto e câmera antes de mostrar o que é | Primeira abertura | Alta: foi a primeira reação do dono |
| Ver o dia pede passar pela câmera | Toda consulta | Média |
| Faltam política de privacidade e contato dentro do app | Revisão da App Store | Alta para a loja |

## Objetivo e métrica de sucesso

**Objetivo:** dar sentido ao número de cada prato, sem cobrança e sem atrapalhar o registro.

**North Star:** refeições confirmadas por pessoa ativa por semana, a mesma do produto.

**Métricas de apoio** (metas são premissas):

1. **Chegar ao resultado:** ≥ 70% de quem começa o questionário vê o resultado, em até 60 s.
2. **Entender em 5 segundos:** 4 de 5 pessoas olham a home e dizem de quanto precisam, quanto já comeram e onde tocar para fotografar.
3. **Guarda, chegar à câmera:** do toque no botão até a câmera pronta, ≤ 1 s com a permissão dada.

**Como medir sem servidor:** contadores no Diagnóstico (só Dev e QA): questionário visto, concluído e pulado; home aberta; câmera pela home; copo somado. Nenhum contador guarda resposta, peso, caloria ou motivo de ficar sem meta. O resto vem de teste com 5 pessoas, TestFlight e App Analytics.

**Critério para recuar** [PREMISSA]: refeições por semana caem mais de 10% em duas semanas de TestFlight, ou 2 de 5 pessoas se sentem cobradas. As flags voltam a desligadas.

## Checagem 3S

| S | Como entrega | Risco de não entregar |
|---|---|---|
| **Simples** | Quatro perguntas, um número por dia e uma ação principal: fotografar. "Acompanhar" vai direto para a home, sem perguntas. | O questionário vem antes do primeiro uso. Por isso "Pular" está em todas as telas. |
| **Sexy** | O anel do ícone vira o dia da pessoa: enche conforme a meta e cada prato aparece nele com a própria foto. | Um anel de progresso é comum. São os pratos no anel que o tornam do Prato. |
| **Surpreende** | Depois da foto, o app diz: "Cerca de 480 calorias. Com esta refeição, hoje fica em 1.550." Na semana, percebe algo que a pessoa não perguntou. | Só chega nas fatias 8 e 10. Até a 7, o app é bonito e útil, mas previsível. |

**Veredito:** a jornada completa passa. As fatias 1 a 3 passam em Simples e Sexy e **falham em Surpreende**; o ajuste é não abrir o TestFlight sem a fatia 8.

## A jornada

| Etapa | O que acontece | Tela | Fatia |
|---|---|---|---|
| 1. Entrar | Login com a Apple ou "Continuar sem conta" | já existe | — |
| 2. Objetivo | "O que você busca?" | 01 | 1 |
| 3. Questionário | Medidas, rotina e saúde | 02, 03, 04 | 1 |
| 4. Resultado | Calorias, gastos, água, IMC e "Como calculamos" | 05 | 1 e 2 |
| 5. Home | "Para hoje, você precisa de…" e, depois, quanto falta | 06, 07 | 3, 4 e 7 |
| 6. Registrar | Foto, **escolher os alimentos**, ouvir as calorias e o total do dia, confirmar | fluxo atual | 8 |
| 7. Fim do dia | "Assim foi o seu dia", com resumo falado | 11 | 9 |
| 8. Semana | Média, dias vazios sem cobrança e peso | 12 | 10 |
| 9. Conta e Sobre | Mudar ou apagar respostas; versão, fontes, política e contato | 08 | 5 e 6 |

### O que depende do reconhecimento pela foto (feature `so-a-foto`)

**Fora deste PRD.** Aqui tudo funciona com o registro atual: a pessoa fotografa, escolhe os alimentos e confirma.

| Item | Situação |
|---|---|
| Tela 09, "Só a foto. Eu faço o resto." | **Dependente.** A câmera atual continua, com o texto e a pílula de hoje |
| Tela 10, alimentos e calorias sem a pessoa escolher | **Dependente.** O resultado atual continua |
| "Já guardei no seu dia", salvar sozinho | **Dependente.** Continua valendo "só salva com confirmação" |
| Falar o total do dia | **Não depende.** Fatia 8 |

## Com meta e sem meta

A home é uma só. O que muda é o anel e a frase do topo.

| Situação | Topo da home | Anel | Água |
|---|---|---|---|
| **Com meta**, dia vazio | "Para hoje, você precisa de cerca de 1.650 kcal e 1,6 L de água" | Trilho vazio | Meta em copos |
| **Com meta**, durante o dia | "Para hoje, ainda faltam 580 kcal e 3 copos" | Enche; cada prato fecha um pedaço | "3 de 6 copos" |
| **Acompanhar o que como** | "Hoje, 1.070 kcal" | Contorno fino e fixo, com os pratos em volta. **Nunca enche** | Só conta: "3 copos hoje" |
| **Pulou ou recusou o consentimento** | Igual a "Acompanhar" | Igual | Só conta |
| **Sem meta por segurança** (menor de 18, gestação, saúde, preferiu não responder) | Igual a "Acompanhar" | Igual | Só conta |
| **IMC baixo ou IMC ≥ 40** | Igual a "Acompanhar" | Igual | Com meta de água |

- Sem meta não aparece "faltam", porcentagem, barra nem lembrete de que falta uma meta.
- Dia vazio sem meta: "Fotografe sua primeira refeição de hoje.", sem "0 kcal".
- O motivo de não haver meta aparece uma vez, no resultado, e depois só em Conta.
- Quem pulou ou só acompanha acha "Calcular minha estimativa" em Conta.

## Fora do escopo (agora)

- Reconhecer a comida pela foto e salvar sozinho (`so-a-foto`).
- Previsão de quilos ou datas, histórico ou gráfico de peso, sequência de dias, medalhas.
- Somar calorias de treino, relógio ou app Saúde à meta: a rotina já conta o exercício.
- Água extra por calor ou treino. Fica só o texto "Em dia quente ou de treino, beba mais."
- Meta digitada ("Já tenho uma meta do nutricionista"), cardápio, plano, divisão por refeição.
- Ler ou gravar peso, altura ou água no Apple Saúde. Libras e polegadas.
- Lembretes, notificações, widget, Live Activity e Apple Watch.
- **Adiados da versão anterior:** a frase do horário de costume e o atalho no ícone para a câmera. Continuam boas ideias e voltam depois desta jornada.

## Regras de negócio

As contas vêm da pesquisa de nutrição do projeto, de 28/12/2026. **Todas precisam da revisão de um nutricionista com CRN ativo antes da loja.** Isso não impede programar nem usar em Dev.

### Questionário

- **RN1 — Quando aparece.** Uma vez, depois da entrada, inclusive para quem já usava o app. Só conta como decidido ao ver o resultado, escolher "Acompanhar" ou pular. Se o app fechar no meio, recomeça e nada fica salvo.
- **RN2 — Pular sempre.** Toda tela do questionário tem "Pular" e volta. Pular leva à home sem meta e não salva nenhuma resposta.
- **RN3 — Objetivos.** "Perder peso" e "Manter minha dieta" seguem para as perguntas. "Acompanhar o que como" termina ali e só guarda essa escolha. "Manter minha dieta" calcula a **manutenção do peso**; o texto de apoio diz isso.
- **RN4 — Consentimento antes do primeiro dado.** Antes de pedir medidas: "Uso seu peso, altura, idade e respostas de saúde só para calcular suas estimativas. Você pode apagar quando quiser." **Aceito** / **Agora não**. "Agora não" vale como pular.
- **RN5 — Medidas.** Peso de 30 a 300 kg, com uma casa; altura de 120 a 230 cm ("1,65" vira 165 cm); idade de 1 a 120 anos [PREMISSA nos limites]. Fora disso, uma mensagem curta pede para conferir e nada é calculado. Não há valores já preenchidos.
- **RN6 — Sexo.** Feminino, Masculino ou **Prefiro não dizer**, com a ajuda "A fórmula usa o sexo para estimar o gasto do corpo."
- **RN7 — Rotina.** Quatro níveis: quase sempre sentado, exercício em nenhum dia (1,2); 1 ou 2 dias (1,375); 3 a 5 dias (1,55); 6 ou 7 dias (1,725). Ajuda: "Trabalha em pé ou com esforço? Escolha um nível acima."
- **RN8 — Saúde.** Opções: Nenhuma delas; Gestante ou amamentando; Condição de saúde; **Prefiro não responder**. A lista de condições cita diabetes, rim, coração, fígado, câncer, transtorno alimentar atual ou passado, cirurgia bariátrica, remédio para emagrecer, diurético e limite de líquidos indicado por médico. Só "Nenhuma delas" gera meta. As outras três têm o mesmo efeito, e o app guarda só "sem estimativa por saúde", **nunca qual foi**.
- **RN9 — Menor de 18.** O questionário termina ao informar a idade: sem meta de calorias ou água, sem IMC e sem guardar peso e altura.

### Meta de calorias

- **RN10 — Fórmula.** Mifflin-St Jeor com peso real. TMB = 10 × peso + 6,25 × altura (cm) − 5 × idade, mais **5** (masculino), menos **161** (feminino) ou menos **78** (não informado). GET = TMB × fator da rotina.
- **RN11 — Ajuste por objetivo.**

  | Objetivo e situação | Meta |
  |---|---|
  | Manter | GET |
  | Perder, IMC ≥ 25 e < 40, menos de 60 anos | GET − o menor entre 20% e 500 kcal |
  | Perder, IMC ≥ 20 e < 25, menos de 60 anos | GET − o menor entre 15% e 500 kcal |
  | Perder, IMC ≥ 18,5 e < 20 | GET, sem redução |
  | Perder, 60 anos ou mais | GET, sem redução, com sugestão de acompanhamento |
  | Qualquer objetivo: IMC < 18,5 (< 22 com 60 anos ou mais) ou IMC ≥ 40 | **Sem meta** |

- **RN12 — Piso.** A redução nunca leva a meta abaixo de 1.200 kcal (feminino) ou 1.500 kcal (masculino ou não informado). Se o piso for maior que o GET, a meta é o GET.
- **RN13 — Arredondar só no fim.** A meta vai ao múltiplo de 50 mais próximo, com metade para cima. TMB e GET aparecem na dezena. Sem redução, "Com a sua rotina" mostra o mesmo número da meta, para não haver 1.930 e 1.950 na mesma tela.
- **RN14 — Sempre estimativa.** Usar "cerca de"; nunca "ideal", "exato" ou "plano". O resultado diz que não substitui médico ou nutricionista. "Como calculamos" funciona sem internet e mostra fórmula, fatores, redução, piso, IMC, água, fontes e a margem de erro: a fórmula erra mais de 10% em cerca de 1 a cada 5 pessoas e tende a passar do valor real em brasileiros.

### IMC

- **RN15 — Classificar pelo exato, mostrar truncado.** IMC = peso ÷ altura². Mostra uma casa, truncada: 24,98 aparece como "24,9 · Adequado", nunca "25,0".

  | | Baixo peso | Adequado | Sobrepeso | Obesidade |
  |---|---|---|---|---|
  | 18 a 59 anos | < 18,5 | 18,5 a < 25 | 25 a < 30 | ≥ 30 |
  | 60 anos ou mais ([Lipschitz](https://scielo.br/j/rbgg/a/qXgVGH3dqzw6cK36qM4RBCD/?lang=en)) | < 22 | 22 a 27 | > 27 | não usa |

- **RN16 — Quando não mostrar.** Menores de 18 e gestantes ou lactantes. Também para "Condição de saúde" e "Prefiro não responder" [PREMISSA, cautela]: não sabemos se há gestação ou transtorno alimentar. A escala não usa vermelho e nenhuma frase avalia o corpo.

### Água

- **RN17 — Quantidade para beber.** 1,6 L (feminino), 2,0 L (masculino) ou 1,8 L (não informado). Não usa o peso. Um copo tem 250 ml; a meta em copos é arredondada: 6, 8 e 7. A sugestão nunca passa de 3,0 L.
- **RN18 — Um toque, um copo.** O botão soma um copo em hoje e permite desfazer. O contador segue depois da meta, sem prêmio nem aviso. Dias anteriores são só leitura.
- **RN19 — Sem promessa e sem compensar.** Nenhum texto diz que água emagrece, queima gordura ou acelera o metabolismo. A partir das 20h, o topo não pede mais os copos que faltam. Quem não recebe meta por saúde lê uma vez: "Sua quantidade de água deve ser combinada com seu médico."

### Home e dia

- **RN20 — Abre na home.** Abrir do zero mostra hoje. Um toque leva à câmera em qualquer estado, inclusive com erro ou em dia anterior. A câmera só liga e só pede permissão depois desse toque.
- **RN21 — O que falta.** Falta = meta − total do dia, pela mesma conta da pílula da câmera. Com estimativa pela foto, vale o centro da faixa e aparece "~".

  | Total comparado à meta [PREMISSA na margem de 50] | Frase |
  |---|---|
  | Falta mais de 50 kcal | "Para hoje, ainda faltam 580 kcal" |
  | Diferença de até 50 kcal, para mais ou para menos | "Você está perto da sua estimativa de hoje." |
  | Passou mais de 50 kcal | "Hoje ficou acima da estimativa. Um dia não define nada." |

- **RN22 — Anel.** Cada refeição ocupa a parte dela na meta, em ordem de horário, com a miniatura no fim do trecho. Acima da meta, o anel fica completo, na mesma cor, sem segunda volta, e os trechos se dividem pelo total comido.
- **RN23 — O dia fecha à meia-noite**, no fuso do iPhone. Nada passa para o dia seguinte. Se o dia virou com o app em segundo plano, a home mostra hoje; prato em andamento não é interrompido.
- **RN24 — Meta nova vale de hoje em diante.** Dias passados ficam com a meta que tinham. Dias sem meta continuam sem meta.
- **RN25 — Sem culpa.** Nada de vermelho pela quantidade comida, "compense", "falhou", nota, sequência de dias ou elogio por comer menos.
- **RN26 — Nada morto na tela.** "Dias", "Ouvir dia" e o botão de água só aparecem quando a fatia deles existe. Até lá, as setas de dia continuam e, durante o dia, o topo fala só das calorias que faltam. Apagar, desfazer e macros do dia não se perdem.

### Fala, fim do dia e semana

- **RN27 — Fala com o total.** Ao aparecer o resultado: "Cerca de 480 calorias. Com esta refeição, hoje fica em cerca de 1.550." Só com a foto: "Entre 450 e 830 calorias. Com esta refeição, hoje fica em cerca de 1.710." Na primeira refeição do dia, ou em foto de outro dia, não há a segunda frase. Os macros ficam só na tela. Silencioso, fone, VoiceOver, nome e "Ouvir de novo" seguem as regras atuais.
- **RN28 — Fim do dia.** "Assim foi o seu dia" aparece a partir das 20h se houver refeição registrada depois das 18h, ou a partir das 22h com qualquer refeição [PREMISSA nos horários]. A câmera continua a um toque, para quem janta tarde. O resumo falado dura até 10 s, só toca quando a pessoa pede e não avalia.
- **RN29 — Nome da refeição pelo horário** [PREMISSA]: café da manhã, 5h às 10h59; almoço, 11h às 14h59; lanche, 15h às 17h59; jantar, 18h às 23h59; o resto é só "refeição".
- **RN30 — Semana de segunda a domingo.** Média = soma dos dias já fechados com registro ÷ número desses dias, na dezena. Hoje e dias vazios não entram. Dia vazio aparece tracejado, sem texto. A linha tracejada é a meta em vigor no fim da semana. Sem nenhum dia fechado com registro, abre a semana anterior; se ela também estiver vazia, explica que a média aparece amanhã.
- **RN31 — "O que eu percebi".** Só fatos, com pelo menos 3 dias de registro: "O almoço é sua maior refeição." Sem padrão claro, o cartão não aparece.
- **RN32 — Peso.** "Seu peso mudou?" aparece na semana quando a última informação tem 7 dias ou mais. Atualizar refaz meta e IMC; só o último peso é guardado.
- **RN33 — Registro muito baixo.** Três dias fechados seguidos com registro abaixo de 800 kcal [PREMISSA]: "Faltou registrar algo? Se você está comendo muito pouco, converse com um profissional." Uma vez por semana, sem notificação.

### Conta, dados e Sobre

- **RN34 — Um lugar só.** O avatar da home abre Conta, que substitui Ajustes. Reúne objetivo, dados, IMC, "Falar resultado", Apple Saúde, Sobre, Sair, Apagar conta e, só em Dev e QA, Diagnóstico. Sem sessão, tudo funciona igual, mas o topo oferece o login e "Sair" e "Apagar conta" não aparecem.
- **RN35 — Só neste iPhone.** Peso, altura, idade, sexo, rotina, saúde, objetivo e metas não vão para servidor, iCloud, backup do iPhone, Apple Saúde, log ou Diagnóstico. Num iPhone novo, a pessoa responde de novo.
- **RN36 — Sair e apagar.**

  | Ação | Respostas e metas | Refeições e água |
  |---|---|---|
  | **Sair** ou acesso revogado na Apple | Ficam, e a confirmação avisa | Ficam |
  | **Apagar meus dados** (com ou sem conta) | **Apagadas**; o consentimento é retirado | Ficam |
  | **Apagar só a conta** | **Apagadas** | Ficam |
  | **Apagar conta e refeições** | **Apagadas** | **Apagadas**, com o Apple Saúde como hoje |
  | Remover o app do iPhone | Apagadas | Apagadas |

  Se a limpeza falhar, o app diz e oferece "Tentar de novo"; nunca afirma que apagou sem ter apagado.
- **RN37 — Idade anda sozinha.** O app soma um ano a cada 12 meses desde a resposta e refaz a conta [PREMISSA].
- **RN38 — Sobre.** Lê versão e build do próprio app: "Versão 0.1.0 (1)". Cita a TACO por completo, separa o que é cálculo do Prato, diz que não é um app médico e traz licenças, política e contato. Só a política precisa de internet. Link não definido não aparece, e o build não vai ao TestFlight externo nem à loja.
- **RN39 — Contato sem dado escondido.** Um e-mail pode vir com as versões do app e do iOS, visíveis. Nunca com refeições, medidas ou nome.

### Flags

- **RN40 — Duas flags**, ligadas só em Dev. Assim a home pode ir à loja mesmo que a revisão do nutricionista atrase. Desligar esconde, não apaga.

  | `home` | `dailyGoal` | Comportamento |
  |---|---|---|
  | não | não | Como hoje |
  | sim | não | Home, Conta, Sobre e contador de copos; tudo no modo sem meta e sem questionário |
  | sim | sim | Jornada completa |
  | não | sim | Só enquanto a fatia 3 não existe, em Dev: questionário, resultado e a linha "Minha estimativa" em Ajustes. O app ainda abre na câmera |

## Critérios de aceite

### Fatias 1 e 2: questionário, resultado e IMC

```gherkin
Funcionalidade: Minha estimativa

  Esquema do Cenário: Exemplos conferidos, objetivo "Perder peso" e "Nenhuma delas"
    Dado uma pessoa de sexo <sexo>, <idade> anos, <altura> cm, <peso> kg e rotina <fator>
    Quando ela vê o resultado
    Então a meta é <meta>
    E "Seu corpo gasta parado" mostra <parado> e "Com a sua rotina" mostra <rotina>
    E a água é <agua>
    E o IMC mostra <imc>

    Exemplos:
      | caso | sexo      | idade | altura | peso | fator | meta       | parado     | rotina     | agua           | imc               |
      | a    | feminino  | 30    | 165    | 68   | 1,375 | 1.650 kcal | 1.400 kcal | 1.930 kcal | 1,6 L, 6 copos | 24,9 · Adequado   |
      | b    | masculino | 40    | 178    | 92   | 1,2   | 1.750 kcal | 1.840 kcal | 2.210 kcal | 2,0 L, 8 copos | 29,0 · Sobrepeso  |
      | c    | feminino  | 25    | 160    | 47   | 1,375 | sem meta   | não mostra | não mostra | 1,6 L, 6 copos | 18,3 · Baixo peso |
      | d    | masculino | 43    | 191    | 123  | 1,2   | 2.150 kcal | 2.210 kcal | 2.660 kcal | 2,0 L, 8 copos | 33,7 · Obesidade  |

  Esquema do Cenário: Bordas da regra
    Dado uma pessoa de sexo <sexo>, <idade> anos, <altura> cm, <peso> kg, rotina <fator> e objetivo <objetivo>
    Quando ela vê o resultado
    Então a meta é <meta>

    Exemplos:
      | motivo                       | sexo         | idade | altura | peso  | fator | objetivo | meta       |
      | manter usa o GET             | feminino     | 30    | 165    | 68    | 1,375 | manter   | 1.950 kcal |
      | sexo não informado           | não informou | 30    | 165    | 68    | 1,375 | perder   | 1.750 kcal |
      | IMC exato passa de 25        | feminino     | 30    | 165    | 68,1  | 1,375 | perder   | 1.550 kcal |
      | IMC de 18,5 a 19,9           | feminino     | 30    | 165    | 53    | 1,375 | perder   | 1.700 kcal |
      | piso de 1.200                | feminino     | 45    | 150    | 57    | 1,2   | perder   | 1.200 kcal |
      | 60 anos ou mais, sem redução | feminino     | 65    | 160    | 70    | 1,2   | perder   | 1.450 kcal |
      | 60 anos ou mais, IMC < 22    | feminino     | 65    | 160    | 56    | 1,2   | manter   | sem meta   |
      | mesmo corpo aos 59           | feminino     | 59    | 160    | 56    | 1,2   | manter   | 1.300 kcal |
      | IMC igual a 40               | masculino    | 40    | 170    | 115,6 | 1,2   | perder   | sem meta   |
      | 18 anos já recebe meta       | feminino     | 18    | 165    | 68    | 1,375 | perder   | 1.700 kcal |

  Cenário: IMC baixo
    Dado o caso "c"
    Quando vejo o resultado
    Então leio "Pelos dados informados, não vamos sugerir comer menos. Vale conversar com um nutricionista ou médico."
    E não vejo nenhum valor de calorias

  Cenário: Acompanhar o que como
    Quando escolho "Acompanhar o que como"
    Então o questionário termina sem pedir medidas nem consentimento
    E fico sem meta de calorias e de água

  Esquema do Cenário: Sem meta por saúde
    Quando respondo "<resposta>" na pergunta de saúde
    Então não vejo meta de calorias, meta de água nem IMC
    E leio que as metas devem ser combinadas com um nutricionista ou médico
    E o app não guarda qual foi a resposta

    Exemplos:
      | resposta                |
      | Gestante ou amamentando |
      | Condição de saúde       |
      | Prefiro não responder   |

  Cenário: Menor de 18
    Quando informo 17 anos
    Então o questionário termina sem meta e sem IMC
    E meu peso e minha altura não ficam guardados

  Cenário: Pular ou recusar o consentimento
    Dado que estou em qualquer tela do questionário
    Quando toco em "Pular" ou em "Agora não"
    Então sigo para o app sem meta e sem respostas salvas
    E o questionário não volta sozinho

  Cenário: Fechar no meio
    Dado que preenchi peso e altura e fechei o app
    Quando abro de novo
    Então o questionário recomeça vazio

  Cenário: Medida inválida (erro)
    Quando informo 700 kg ou deixo o peso vazio
    Então vejo um pedido para conferir o peso
    E não sigo adiante

  Cenário: Falha ao guardar (erro)
    Dado que o iPhone não consegue guardar minhas respostas
    Quando toco em "Começar"
    Então vejo "Tentar de novo"
    E o app não finge que a meta foi salva

  Cenário: Como calculamos, sem internet
    Dado que estou sem internet
    Quando toco em "Como calculamos"
    Então vejo a fórmula, a margem de erro, as fontes e o lembrete de procurar um profissional

  Cenário: Mudar ou apagar antes de existir a tela Conta
    Dado que terminei o questionário
    Quando abro Ajustes > Minha estimativa
    Então posso refazer as respostas ou apagá-las

  Cenário: IMC para 60 anos ou mais
    Dado que tenho 65 anos e IMC 27,34
    Quando vejo o resultado
    Então o IMC mostra "27,3 · Sobrepeso" na escala de 60 anos ou mais

  Cenário: Acessibilidade
    Dado que uso VoiceOver ou o maior tamanho de texto
    Quando percorro o questionário e o resultado
    Então o IMC é lido com número e classificação, sem depender da cor
    E nenhum texto ou botão fica cortado
```

### Fatias 3, 4 e 7: home, pratos no anel e água

```gherkin
Funcionalidade: Home

  Cenário: Manhã com meta
    Dado que minha meta é 1.650 kcal e 1,6 L e nada foi registrado hoje
    Quando abro o app
    Então vejo que para hoje preciso de cerca de 1.650 kcal e 1,6 L de água
    E o anel está vazio
    E a câmera não ligou nem pediu permissão

  Cenário: Durante o dia
    Dado que minha meta é 1.650 kcal e registrei 1.070 kcal
    Quando abro a home
    Então vejo "1.070 de cerca de 1.650 kcal" e que faltam 580 kcal
    E o anel está 65% cheio
    E a pílula da câmera mostra o mesmo total

  Esquema do Cenário: Perto e acima da meta
    Dado que minha meta é 1.650 kcal e registrei <total> kcal
    Quando abro a home
    Então a mensagem é de "<mensagem>"
    E o anel não muda de cor

    Exemplos:
      | total | mensagem             |
      | 1.590 | ainda faltam 60 kcal |
      | 1.600 | perto da estimativa  |
      | 1.700 | perto da estimativa  |
      | 1.710 | acima da estimativa  |

  Cenário: Total com estimativa pela foto
    Dado que uma refeição de hoje é estimativa pela foto
    Quando abro a home
    Então o total e o que falta aparecem com "~"

  Cenário: Sem meta
    Dado que escolhi acompanhar, pulei ou não recebi meta
    E registrei 1.070 kcal
    Quando abro a home
    Então vejo "Hoje, 1.070 kcal"
    E o anel é só um contorno que não enche
    E não vejo "faltam", porcentagem nem pedido para criar uma meta

  Cenário: Cada prato no anel
    Dado que minha meta é 1.650 kcal
    E registrei 320, 610 e 140 kcal, nessa ordem
    Quando abro a home
    Então vejo três trechos proporcionais, cada um com a miniatura do prato
    E as refeições aparecem na lista com os alimentos e o horário

  Cenário: Refeição sem miniatura
    Dado que uma refeição não tem foto guardada
    Quando abro a home
    Então ela aparece no anel com o ícone de prato

  Cenário: Fotografar em um toque
    Dado que estou na home e já permiti a câmera
    Quando toco no botão de câmera
    Então a câmera está pronta em até 1 segundo

  Cenário: Salvar e desfazer
    Dado que confirmei uma refeição de 480 kcal
    Quando a home aparece
    Então o anel cresce e o que falta diminui 480 kcal
    E "Desfazer" devolve os dois ao valor anterior

  Cenário: O dia virou
    Dado que ontem fiquei 300 kcal abaixo da meta e deixei a home aberta
    Quando volto ao app hoje
    Então vejo hoje vazio, com a meta normal, sem saldo de ontem

  Cenário: Meta mudou
    Dado que ontem minha meta era 1.650 kcal e hoje passou a 1.550 kcal
    Quando abro o dia de ontem
    Então ele continua com 1.650 kcal

  Cenário: Falha ao ler as refeições (erro)
    Quando o app não consegue ler as refeições
    Então vejo "Tentar de novo", sem total e sem quanto falta
    E a câmera continua a um toque

  Cenário: Flags desligadas
    Dado que `home` e `dailyGoal` estão desligadas
    Quando abro o app
    Então ele abre na câmera, como antes, com todas as minhas refeições

Funcionalidade: Água

  Cenário: Somar e desfazer um copo
    Dado que minha meta é 6 copos e marquei 3
    Quando toco no botão de água
    Então vejo "4 de 6 copos"
    E posso desfazer e voltar a 3

  Cenário: Passar da meta
    Dado que marquei 6 de 6 copos
    Quando somo mais um
    Então vejo 7 copos, sem prêmio e sem aviso

  Cenário: Sem meta de água
    Dado que não tenho meta de água
    Quando somo 3 copos
    Então vejo "3 copos hoje", sem barra

  Cenário: À noite
    Dado que são 20h e marquei 3 de 6 copos
    Quando abro a home
    Então o topo não pede os 3 copos que faltam

  Cenário: Falha ao guardar o copo (erro)
    Quando o copo não pode ser guardado
    Então o contador volta ao valor anterior e vejo um aviso curto
```

### Fatias 5 e 6: conta e Sobre

```gherkin
Funcionalidade: Conta

  Cenário: Ver e mudar meus dados
    Dado que entrei como "Ana" e respondi o questionário
    Quando toco no avatar da home
    Então vejo objetivo, meta por dia, peso, altura, idade, sexo, rotina e IMC
    E, ao mudar o peso de 68 para 68,1 kg, a meta passa a 1.550 kcal a partir de hoje

  Cenário: Sem conta
    Dado que continuei sem conta e respondi o questionário
    Quando abro Conta
    Então vejo e mudo os mesmos dados
    E vejo o login, mas não "Sair" nem "Apagar conta"

  Cenário: Sem meta
    Dado que pulei o questionário
    Quando abro Conta
    Então vejo "Calcular minha estimativa", sem campos vazios

  Cenário: Estimativa para quem acompanha
    Dado que escolhi "Acompanhar o que como"
    Quando peço uma estimativa em Conta e respondo às perguntas
    Então vejo meu gasto com a rotina, IMC e água como referência
    E a home continua sem meta

  Cenário: Sair
    Dado que tenho dados e refeições
    Quando toco em "Sair"
    Então a confirmação avisa que refeições e dados continuam neste iPhone
    E, ao confirmar, minha meta continua na home, sem meu nome

  Cenário: Apagar só a conta
    Quando apago só a conta
    Então minhas respostas, meta e IMC são apagados
    E minhas refeições continuam na home sem meta

  Cenário: Apagar conta e refeições
    Quando apago a conta e as refeições
    Então não resta resposta, meta, refeição ou copo no Prato

  Cenário: Apagar meus dados sem conta
    Dado que não tenho conta
    Quando toco em "Apagar meus dados" e confirmo
    Então fico sem respostas e sem meta, com minhas refeições intactas

  Cenário: Falha ao apagar (erro)
    Quando o iPhone não consegue apagar minhas respostas
    Então o app diz que não apagou e oferece "Tentar de novo"

  Cenário: Nada do que existia se perde
    Quando abro Conta
    Então encontro "Falar resultado" e o estado do Apple Saúde
    E não vejo o Diagnóstico em um build de produção

Funcionalidade: Sobre

  Cenário: Versão real
    Dado o build 0.1.0 (1)
    Quando abro Sobre
    Então vejo "Versão 0.1.0 (1)"
    E, em um build 1.0.0 (7), vejo "Versão 1.0.0 (7)" sem mudar nenhum texto

  Cenário: Fontes, sem internet
    Dado que estou sem internet
    Quando abro Sobre
    Então vejo a citação completa da TACO, o que é cálculo do Prato, as licenças e o contato

  Cenário: Política ou contato não definidos (erro de configuração)
    Quando um build é preparado para o TestFlight externo ou a loja sem um deles
    Então a checagem de entrega reprova o envio
    E nenhum link vazio aparece no app
```

### Fatias 8 a 11: fala, fim do dia, semana e sem calorias

```gherkin
Funcionalidade: Fala com o total do dia

  Cenário: Segunda refeição do dia
    Dado que já registrei 1.070 kcal hoje
    Quando o resultado de um prato de 480 kcal com peso aparece
    Então ouço "Cerca de 480 calorias. Com esta refeição, hoje fica em cerca de 1.550."
    E nada é salvo antes de eu confirmar

  Cenário: Primeira refeição ou foto de outro dia
    Quando o resultado aparece e não há refeições hoje, ou a foto é de ontem
    Então ouço só as calorias do prato

  Cenário: Falha ao ler o total (erro)
    Dado que o app não consegue ler as refeições de hoje
    Quando o resultado aparece
    Então ouço só as calorias do prato

Funcionalidade: Fim do dia

  Cenário: Depois do jantar
    Dado que registrei o jantar às 19h40
    Quando abro a home às 20h30
    Então vejo "Assim foi o seu dia", com total, copos, refeições e a maior refeição
    E a câmera continua a um toque

  Cenário: Quem janta tarde
    Dado que minha última refeição foi às 13h
    Quando abro a home às 20h30
    Então ainda vejo quanto falta

  Cenário: Dia sem registro (vazio)
    Dado que não registrei nada
    Quando abro a home às 22h30
    Então não vejo resumo nem cobrança

  Cenário: Ouvir meu dia
    Quando toco em "Ouvir meu dia"
    Então ouço um resumo de até 10 segundos, sem elogio nem crítica

Funcionalidade: Semana

  Cenário: Média sem os dias vazios
    Dado que registrei 1.600, 1.700 e 1.800 kcal em três dias fechados
    E um dia ficou vazio
    Quando abro a semana
    Então a média é "1.700 kcal"
    E o dia vazio aparece tracejado, sem cobrança

  Cenário: Só hoje tem registro (vazio)
    Quando abro a semana pela primeira vez, só com refeições de hoje
    Então vejo que a média aparece amanhã

  Cenário: Sem meta
    Dado que não tenho meta
    Quando abro a semana
    Então vejo a média e as barras, sem linha de meta

  Cenário: Poucos dias para perceber algo
    Dado que tenho registro em 2 dias
    Então "O que eu percebi" não aparece

  Cenário: Atualizar o peso
    Dado que informei 68 kg há 7 dias
    Quando atualizo o peso na semana
    Então vejo a nova estimativa, válida a partir de hoje
    E não vejo previsão nem comparação de quilos

  Cenário: Peso novo leva ao IMC baixo
    Quando o peso atualizado resulta em IMC abaixo de 18,5
    Então a meta de calorias sai da home
    E vejo o texto de IMC baixo

  Cenário: Registro muito baixo
    Dado três dias fechados seguidos com registro abaixo de 800 kcal
    Quando abro a semana
    Então vejo a pergunta se faltou registrar algo, sem elogio

Funcionalidade: Ver sem calorias

  Cenário: Esconder os números
    Dado que liguei "Ver sem calorias" em Conta
    Quando uso o app
    Então home, resultado, lista, semana, pílula e fala não trazem calorias, meta nem IMC
    E continuo registrando com foto, alimentos e horário
```

## Fatiamento

Todas atrás de flag ligada só em Dev. O próximo pilar pode começar pela 1.

| # | Fatia | Valor para o usuário | Tamanho (P/M/G) | Depende de |
|---|---|---|---|---|
| 1 | **Meu número:** objetivo, consentimento, questionário, regras de meta e segurança, resultado com calorias, gastos e água, "Como calculamos"; guardar, refazer e apagar em Ajustes, inclusive ao apagar a conta | Descobrir de quanto precisa por dia | M | — |
| 2 | **Meu IMC:** número, faixa e classificação no resultado, com a escala de 60 anos ou mais | Saber onde está, sem outro site | P | 1 |
| 3 | **Home com meta:** o app abre no dia; "você precisa de", "faltam", anel que enche, modo sem meta, virada do dia, câmera a um toque | Ver o dia e o que falta em 5 segundos | M | 1 |
| 4 | **Pratos no anel:** cada refeição fecha um trecho com a própria foto; lista com os alimentos | Reconhecer o dia pelos pratos | P | 3 |
| 5 | **Minha conta:** objetivo, dados e IMC para ver, mudar e apagar; Ajustes passa para cá | Controlar os próprios dados | M | 1, 2, 3 |
| 6 | **Sobre:** versão do build, TACO, licenças, política e contato | Saber de onde vêm os números e com quem falar | P | 5; política e contato, só para publicar |
| 7 | **Água:** somar copo, desfazer e meta em copos | Marcar água em um toque | P | 3 |
| 8 | **O prato fala o dia:** calorias e total na fala | O momento "como ele sabia?" | P | 3 |
| 9 | **Fim do dia:** resumo na tela e falado, "Ouvir dia" | Fechar o dia sem fazer conta | P | 3, 7 |
| 10 | **Minha semana:** média, dias vazios, o que percebi, peso e aviso de registro muito baixo | Ver o padrão, não um dia isolado | M | 3, 5 |
| 11 | **Ver sem calorias:** diário sem números | Usar o app sem que o número faça mal | M | 5, 8, 9, 10 |

**Mudanças sobre a sugestão inicial:** o IMC, os pratos no anel e o Sobre viraram fatias próprias, para nenhuma ficar G. A conta vem antes da água porque guarda os controles de privacidade; ela não atrasa nada, pois a fatia 1 já permite mudar e apagar.

**Marcos:** 1 a 4 provam a ideia em Dev. A 8 completa o 3S. Para a loja com meta ligada, 6 e 11 são obrigatórias, além da revisão do nutricionista. Se ela atrasar, a home pode ir com `dailyGoal` desligada.

**Se a fatia 1 crescer:** primeiro as regras de cálculo, com os casos acima como testes, depois as telas. As exclusões de segurança nunca saem da fatia 1.

## O que muda nas promessas atuais

| Onde está hoje | Passa a ser |
|---|---|
| Versão anterior deste PRD: sem meta, anel só como botão, sem "faltam" nem semana | Meta estimada e opcional; o anel mostra o dia |
| Produto, fora do escopo: metas e água | Entram, como estimativa. Dieta e plano alimentar continuam fora |
| Produto, RN9: a fala traz proteína, carboidrato e gordura | Traz calorias e total do dia; macros ficam na tela |
| Produto, RN20: sem conselho de saúde | Continua, com a exceção "você precisa de cerca de…", sempre com "Como calculamos" |
| Arquitetura e código: o app abre na câmera | Abre na home |
| Login, RN2, RN3 e guarda de 1 s: da entrada vai para a câmera, que pede permissão | Vai para o questionário ou a home em ≤ 1 s; a permissão vem no toque da câmera |
| Login, design: o anel da entrada vira o obturador | O anel da entrada leva ao questionário e volta como o anel do resultado e da home |
| Login, RN10 e RN11: sair e apagar só tratam nome e refeições | Passam a tratar as respostas (RN36) |
| Ajustes como tela própria | Conta reúne tudo |

Os outros documentos mudam no PR que mudar o comportamento.

## Exigências da App Store e da lei

| Item | Exigência | Efeito |
|---|---|---|
| Política de privacidade | Link no app e no App Store Connect ([5.1.1(i)](https://developer.apple.com/app-store/review/guidelines/#data-collection-and-storage)) | Falta. **Bloqueia a loja**. Precisa citar peso, altura e respostas de saúde |
| Contato | Fácil, no app ([1.5](https://developer.apple.com/app-store/review/guidelines/#developer-information)) | Falta. **Bloqueia a loja** |
| Método e lembrete médico | Mostrar dados e método por trás do número ([1.4.1](https://developer.apple.com/app-store/review/guidelines/)) | "Como calculamos", fatia 1 |
| Saúde fora do iCloud e da publicidade | [5.1.3](https://developer.apple.com/app-store/review/guidelines/#health-and-health-research) | RN35 |
| Consentimento | Dado de saúde é sensível: específico, destacado e revogável ([LGPD, art. 8º e 11](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm)) | RN4 e RN36 |
| Estimativa não é prescrição | A [Resolução CFN 600/2018](https://cfn.org.br/wp-content/uploads/resolucoes/Res_600_2018.htm) reserva a prescrição dietética ao nutricionista; não achamos norma sobre estimativa automática | Revisão de nutricionista e consulta a advogado antes da loja |
| TACO | "É permitida a reprodução parcial ou total desta obra, desde que citada a fonte" ([NEPA/UNICAMP, 4ª ed., 2011](https://www.nepa.unicamp.br/arquivo/uploads/taco-4-edicao-ampliada-e-revisada/taco_4_edicao_ampliada_e_revisada/)) | Citação completa no Sobre |
| Versão e tela de licenças | Não há regra que as exija dentro do app | Boa prática. Continua 0.1.0 (1) agora e vira 1.0.0 na estreia, pelo [plano de entrega](../so-foto-sem-peso/05-entrega.md#plano-de-release) |

## Riscos

| Risco | Prob. / Impacto | Como reduzir |
|---|---|---|
| A meta faz mal a quem tem ou teve transtorno alimentar | Média / Alto | Pergunta de saúde, sem meta na dúvida, RN25, RN33 e a fatia 11 antes da loja |
| A estimativa passa do valor real em brasileiros | Alta / Médio | "Cerca de", margem de erro à vista, fórmula trocável após a revisão |
| O degrau no IMC 25: de 68 para 68,1 kg, a meta cai de 1.650 para 1.550 kcal | Alta / Médio | Pergunta para o nutricionista |
| O questionário afasta quem só quer fotografar | Média / Alto | "Pular" sempre, "Acompanhar" sem perguntas e a métrica 1 |
| O registro manual cansa, e o dia fica incompleto | Média / Alto | Mostrar o que falta sem cobrar; `so-a-foto` ataca a causa |
| O toque extra até a câmera reduz registros | Média / Médio | RN20 e o critério para recuar |

## Perguntas em aberto

1. **[BLOQUEANTE para a loja] Quem é o nutricionista com CRN que vai revisar?** Ele decide fórmula, fatores, reduções, degrau do IMC 25, regras de 60 anos ou mais, água, condições e textos. Também precisa olhar as metas abaixo do piso: uma mulher de 70 anos, 145 cm, 47 kg e sedentária receberia 1.050 kcal, que é o próprio gasto estimado dela.
2. **[BLOQUEANTE para TestFlight externo e loja] Qual é o endereço da política e o contato de suporte?** Melhor um e-mail só do Prato.
3. **"Manter minha dieta" quer dizer manter o peso?** Assumimos que sim. Se for seguir a dieta de um nutricionista, falta a opção "Já tenho uma meta".
4. **A fala pode deixar de dizer os macros?** É o que a tela aprovada mostra. Bloqueia só a fatia 8.
5. **As respostas devem ficar no iPhone ao "Sair"?** Assumimos que sim, como as refeições. Outra pessoa que use o mesmo iPhone veria esses dados.

## Premissas assumidas

- As telas aprovadas valem como direção. O Pilar 2 acrescenta o que elas não mostram: "Pular", consentimento, "Prefiro não dizer", "Prefiro não responder", estados sem meta e a câmera no fim do dia.
- Faixas de IMC de 60 anos ou mais: Lipschitz (22 e 27), como citado em [artigo da Rev. Bras. Geriatr. Gerontol.](https://scielo.br/j/rbgg/a/qXgVGH3dqzw6cK36qM4RBCD/?lang=en). A OPAS usa 23 e 28; o nutricionista confirma qual vale.
- Limites das medidas, margem de 50 kcal, horários do fim do dia e das refeições, 3 dias para "perceber" e 800 kcal são chutes iniciais.
- **[DECISÃO REVERSÍVEL]** Conta substitui Ajustes. Semana começa na segunda.
- **[DECISÃO REVERSÍVEL]** Duas flags em vez de uma por fatia.
- Os macros do dia continuam na home, discretos; o Pilar 2 decide onde.
- Só iPhone, retrato, modo escuro, quilos e centímetros.
