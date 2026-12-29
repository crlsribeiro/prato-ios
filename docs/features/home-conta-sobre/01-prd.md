# Home, Conta e Sobre — PRD

> Slug: `home-conta-sobre` · Pilar 1 (PRD / Refinamento) · iPhone, iOS 18+ · Idiomas: en (base do código) + pt-BR (público principal)
>
> **Pedido original do dono, depois de usar o login no iPhone:**
> - "Após eu fazer o login e entrar, devemos trazer uma tela home, ou pelo menos algo que use os 3s, pois a tela já abre pedindo a foto do prato"
> - "temos que criar aquela tela onde fala do account do user, depois o sobre das licenças e a versão 1.0.0, pois a Apple reclama sobre isso"
>
> Muda decisões de [`foto-prato-peso-falado`](../foto-prato-peso-falado/01-prd.md) e de [`login`](../login/01-prd.md); ver [O que muda nas promessas atuais](#o-que-muda-nas-promessas-atuais).

## Resumo em uma frase

O Prato passa a abrir no dia da pessoa, com o total, as refeições e um botão grande de câmera a um toque; a conta ganha uma tela própria e o "Sobre" reúne versão, fontes, privacidade e contato.

## Problema (quem sofre, quando, quanto dói)

**Quem:** quem acabou de entrar e quem abre o app só para ver como está o dia.

| Dor | Quando | Quanto dói |
|---|---|---|
| O app abre pedindo uma foto (e a permissão da câmera) antes de mostrar o que é | Primeira abertura e logo após o login | Alta: foi a primeira reação do dono |
| Para ver o dia, é preciso passar pela câmera e tocar na pílula "Hoje" | Toda consulta sem prato na frente | Média |
| A conta é uma seção no meio de Ajustes | Ao procurar "minha conta" | Média |
| Não há versão, política de privacidade nem contato dentro do app | Ao pedir ajuda e na revisão da App Store | Alta para a loja: política e contato são exigidos |

**O que não é problema:** a câmera direta é rápida para quem está com o prato na mão. A home não pode estragar isso.

## Objetivo e métrica de sucesso

**Objetivo:** dar ao app um lugar para chegar, sem fazer a pessoa registrar menos.

**North Star:** refeições confirmadas por pessoa ativa por semana, a mesma do produto. A home só vale se esse número **não cair** [PREMISSA: a base ainda precisa ser medida no TestFlight].

**Métricas de apoio** (metas são premissas):

1. **Chegar à câmera:** do toque no botão da home até a câmera pronta para fotografar, ≤ 1 s, com a permissão já dada.
2. **Entender em 5 segundos:** 4 de 5 pessoas dizem, ao ver a home, quanto já registraram hoje e onde tocar para fotografar.
3. **Encontrar:** 4 de 5 pessoas acham "Apagar conta" e a versão do app sem ajuda.

**Como medir sem servidor:**

| Fonte | O que dá |
|---|---|
| Diagnóstico (só Dev e QA, por print) | Contadores novos: "Home aberta", "Câmera pela home" e "Câmera pelo atalho", ao lado das refeições salvas |
| Vídeo de tela e teste com 5 pessoas | Tempo até a câmera, compreensão e achabilidade |
| Xcode Organizer e TestFlight | Abertura, travamentos e falhas |
| App Analytics | Instalações e retenção, só de quem aceita compartilhar |

Em produção não há como saber quantas pessoas usam cada botão. Nenhum contador guarda horário, alimento ou caloria.

**Critério para recuar** [PREMISSA]: se as refeições por semana caírem mais de 10% em duas semanas de TestFlight, ou 2 de 5 pessoas reclamarem do toque extra, a flag volta a desligada e o app abre na câmera.

## Checagem 3S

| S | Como entrega | Risco de não entregar |
|---|---|---|
| **Simples** | Uma tela responde "como está meu dia?" e tem uma ação principal: fotografar. É a tela Hoje evoluída, não uma segunda parecida. | Virar painel com cartões, gráficos e atalhos. Nada entra na home sem responder à pergunta ou levar à câmera. |
| **Sexy** | O anel do ícone, que na entrada se fecha com "Olá, Ana", pousa na home e vira o botão de câmera. Número em destaque com animação e fotos dos pratos na lista. | Lista com número no topo é comum. O anel e as miniaturas precisam carregar a identidade (Pilar 2). |
| **Surpreende** | Perto do horário em que a pessoa costuma comer, a home já diz: **"Você costuma registrar por volta das 12h40."** Ela nunca configurou isso. | Só aparece depois de alguns dias de uso, e hora errada incomoda. Sem hábito claro, nada é mostrado. |

**Veredito 3S:** a home da fatia 1 passa em Simples e Sexy e **falha em Surpreende**. O ajuste é a fatia 4, que deve sair na mesma versão. Conta e Sobre são higiene: basta serem simples.

## O que a home mostra e por quê

**Decisão: evoluir a tela Hoje.** Ela já tem total, lista, dias anteriores, desfazer e erros. Outra home duplicaria o mesmo número em dois lugares.

| Situação | O que aparece | Por quê |
|---|---|---|
| **Primeira vez** (nenhuma refeição salva) | Uma frase que explica o app e o botão grande no centro. Sem total, sem "0 kcal", sem setas de dia | Zero não informa nada; o vazio tem de ensinar o primeiro gesto |
| **Hoje vazio, com histórico** | "Nada registrado hoje.", botão grande e, na fatia 4, uma linha com o último dia: "Ontem · 3 refeições · 1.840 kcal" | O dia começa vazio toda manhã; a linha dá um motivo para olhar, sem cobrar |
| **Hoje com refeições** | Total, macros, refeições da mais nova para a mais antiga e botão fixo embaixo | Responde "quanto já registrei?" sem rolar |
| **Dia anterior** | Mesma tela com a data, "Voltar para hoje" sempre visível e o botão de câmera | Corrige a volta de vários toques; hoje o atalho só existe no dia vazio |
| **Carregando / erro / armazenamento temporário** | Esqueleto, "Tentar de novo" e o aviso que já existe | A câmera continua acessível mesmo se a lista falhar |

Com conta e nome, o topo de hoje cumprimenta: "Boa tarde, Ana". Sem conta, sem nome ou com o login desligado, aparece só "Hoje". Não há diferença de função entre esses casos.

### Meta de calorias: fora, de propósito

O app não tem meta diária e este PRD **não cria uma**. Um número-alvo parece simples, mas depende de corpo, saúde e objetivo, e pode fazer mal a quem tem ou teve transtorno alimentar. Também quebraria a regra de não dar conselho (RN20 do produto).

- O anel da home é um **botão**. Nunca se enche conforme as calorias, para não ser lido como meta.
- Não há "faltam X", vermelho e verde, sequência de dias nem comparação entre dias.
- Se o dono quiser meta, é outro PRD, com estas condições mínimas: opcional, desligada por padrão, digitada pela pessoa, sem valor sugerido, sem alerta por passar e revisada por nutricionista.

## A câmera continua a um toque

| Opção | Ganho | Custo | Decisão |
|---|---|---|---|
| A. Abrir na câmera (hoje) | Zero toques até a foto | Pede foto e permissão antes de se apresentar; consultar o dia custa um toque; é a queixa do dono | Não |
| **B. Abrir na home, câmera a um toque** | Chegada clara, dia visível, permissão pedida em contexto | **Um toque e cerca de 1 s por refeição** [PREMISSA] | **Sim** |
| C. Home com câmera ao vivo dentro | Bonito, sem toque extra | Câmera ligada em toda consulta (bateria, luz verde, permissão): a mesma queixa | Não |
| D. Escolher a tela pela hora | Zero toques no almoço | Imprevisível: a pessoa não sabe o que vai abrir | Não |

**Por que o custo é aceitável:** são cerca de 3 toques por dia. A meta de 15 s do produto conta a partir da câmera, então não muda. Para quem tem pressa, a fatia 5 traz um atalho no ícone que vai direto à câmera.

**O anel:**
1. Na entrada, ele se fecha com "Olá, Ana", como hoje. No fim, vai até o **botão de câmera da home**, em vez do obturador.
2. Ao tocar no botão, o anel vira o obturador. A animação nunca atrasa a câmera; com Reduzir Movimento, é um fade.
3. Com a flag de login desligada, não há entrada: a home aparece direto e o passo 2 continua igual.

**Caminhos:**

| Momento | Para onde vai |
|---|---|
| Abrir o app do zero | Home, em hoje (ou a entrada, se ainda não foi decidida) |
| Entrar ou "Continuar sem conta" | Home |
| Voltar ao app | Para onde estava; se era a home e o dia virou, mostra hoje |
| Confirmar refeição | Home, no dia da refeição, com "Refeição salva" e "Desfazer", como hoje |
| Cancelar no prato | Câmera, como hoje |
| Sair da câmera sem fotografar | Home, pela pílula "Hoje · 1.240 kcal" que já existe |

## Conta, Ajustes e Sobre: cada coisa em um lugar

A home tem um só botão de configurações, que abre Ajustes. Conta e Sobre são telas dentro de Ajustes.

| Onde | O que fica | O que não fica |
|---|---|---|
| **Ajustes** | Linha da conta ("Ana" ou "Iniciar sessão") que abre Conta; Falar resultado; Apple Saúde; linha Sobre; Diagnóstico (só Dev e QA) | Sair, apagar, nota da TACO |
| **Conta** (só com o login ligado) | **Com sessão:** nome, "Usando Iniciar sessão com a Apple", Como chamar você, Sair, Apagar conta, aviso de que as refeições são do iPhone. **Sem sessão:** o benefício e o botão da Apple | Falar resultado, Apple Saúde, e-mail, foto de perfil, estatísticas |
| **Sobre** | Versão, fonte dos números, licenças, política de privacidade, contato | Nada que a pessoa configure |

Apagar conta fica a três toques da home (Ajustes > Conta > Apagar conta). A Apple pede que a opção seja fácil de achar e diz que ela costuma ficar nas configurações da conta.

### O Diagnóstico aparece para o público?

**Não.** São contadores para testadores, sem utilidade para quem usa o app. O código já o esconde em produção; a regra passa a ser fixa (RN14). Para suporte, basta a versão na tela Sobre.

## O que a Apple exige de fato

Páginas oficiais lidas em 28/12/2026.

| Item | Exigido **dentro do app**? | Fonte | Efeito |
|---|---|---|---|
| **Link da política de privacidade** | **Sim**, e também no App Store Connect | [5.1.1(i)](https://developer.apple.com/app-store/review/guidelines/#data-collection-and-storage): "within the app in an easily accessible manner" | Falta hoje. Bloqueia a loja |
| **Forma fácil de contato** | **Sim**, e também na página de suporte | [1.5](https://developer.apple.com/app-store/review/guidelines/#developer-information): "Make sure your app and its Support URL include an easy way to contact you" | Falta hoje. Bloqueia a loja |
| **Apagar a conta** | **Sim**, se o app permite criar conta | [5.1.1(v)](https://developer.apple.com/app-store/review/guidelines/#data-collection-and-storage) e [exclusão de conta](https://developer.apple.com/support/offering-account-deletion-in-your-app/) | Já existe; só muda de tela |
| **Dizer que dados de saúde são usados** | A regra pede que se informe, sem fixar o lugar | [5.1.3(i)](https://developer.apple.com/app-store/review/guidelines/#health-and-health-research) | Já existe em Ajustes; repetir na política |
| **Mostrar a versão** | **Não há regra** nas diretrizes | O [número de versão](https://developer.apple.com/help/glossary/version-number/) é obrigatório no build e deve bater com o App Store Connect | Boa prática, útil no suporte |
| **Ser versão 1.0.0** | **Não há regra** nas diretrizes | O formato são [três inteiros](https://developer.apple.com/help/glossary/version-number/). A [2.2](https://developer.apple.com/app-store/review/guidelines/#beta-testing) recusa betas e demos na loja | 0.1.0 é formato válido, mas pode parecer beta. Usar 1.0.0 na estreia |
| **Tela de licenças** | **Não há regra** geral. Quem usa material de terceiros precisa ter direito de usá-lo | [5.2](https://developer.apple.com/app-store/review/guidelines/#intellectual-property) | A obrigação vem da licença de cada material: aqui, citar a TACO |
| **Termos de uso** | **Não**, para um app gratuito e sem assinatura | [Sem contrato próprio, vale o padrão da Apple](https://developer.apple.com/help/app-store-connect/manage-app-information/provide-a-custom-license-agreement/) | Não criar termos agora. Rever se houver assinatura |

**Em resumo:** o que falta para a Apple é a política e o contato. Versão e licenças valem a pena, mas não são o motivo de recusa que se imaginava.

### Tabela TACO

A 4ª edição (NEPA/UNICAMP, 2011) diz nas páginas iniciais: **"É permitida a reprodução parcial ou total desta obra, desde que citada a fonte."** Conferido no [PDF publicado pelo próprio NEPA](https://www.nepa.unicamp.br/arquivo/uploads/taco-4-edicao-ampliada-e-revisada/taco_4_edicao_ampliada_e_revisada/).

- **A única condição escrita é citar a fonte.** O texto não fala em uso comercial, nem para permitir nem para proibir. O app é gratuito; se houver cobrança, vale confirmar com o NEPA.
- Hoje Ajustes cita só "Tabela TACO (versão …)". Falta a citação completa.
- As porções típicas e as margens são do Prato, não da TACO. O Sobre precisa separar as duas coisas.
- Citar não é parceria: nada de logotipo nem de texto que sugira apoio da UNICAMP.

**Licenças de código:** o app não usa hoje nenhum componente de terceiros. Se um dia usar, a licença entra no Sobre no mesmo PR.

### Quando a versão passa a 1.0.0

- **Agora continua 0.1.0 (1).** O app nunca foi enviado nem passou pelo TestFlight, e o Sobre mostra o número real.
- **Vira 1.0.0 na etapa 5 do [plano de entrega](../so-foto-sem-peso/05-entrega.md#plano-de-release)**, depois do TestFlight externo aprovado e junto com as flags de produção. É uma linha em `Config/Base.xcconfig`; o Sobre acompanha sozinho.
- O número do build sobe a cada envio.

## O que muda nas promessas atuais

| Onde está hoje | Passa a ser |
|---|---|
| Arquitetura e código: o app abre na câmera | Abre na home; a câmera fica a um toque |
| Login, resumo e critérios: "vou para a câmera" ao entrar ou continuar sem conta | Vai para a home |
| Login, RN3: o pedido de câmera vem logo depois da entrada | Vem só ao tocar no botão de câmera pela primeira vez |
| Login, guarda: "Continuar sem conta" até a câmera em ≤ 1 s | Até a **home** em ≤ 1 s, e da home até a câmera em ≤ 1 s |
| Login, RN16: com a flag desligada, vai direto para a câmera | Vai direto para a home, se a flag da home estiver ligada |
| Login, design: o anel vira o obturador | O anel vira o botão da home, que vira o obturador |
| Checklists de aparelho 3-R3, L1 e L9, que esperam a câmera | Reescrever junto com o código da fatia 1 |

Os outros documentos são atualizados no PR que mudar o comportamento, não neste.

## Fora do escopo (agora)

- **Registrar só com a foto**, sem informar o que há no prato ou no copo. É outra feature, com decisão do dono em aberto. A home só entrega a foto ao fluxo que existir.
- Meta de calorias, sequência de dias, notas, conselhos.
- Gráficos, semana, calendário e busca.
- Lembretes e notificações: a home só fala quando é aberta.
- Widget, Live Activity e Apple Watch.
- Barra de abas: com um destino principal, ela só ocupa espaço.
- Backup, servidor, e-mail ou foto da pessoa na conta.
- Termos de uso próprios e formulário de suporte.

## Regras de negócio

**Home**

- **RN1 — Abre na home.** Uma abertura do zero mostra a home em hoje. A entrada do login continua vindo antes, uma única vez.
- **RN2 — Um toque.** Em qualquer estado da home, inclusive com erro ou em dia anterior, um toque leva à câmera. Nenhuma tela ou aviso entra no meio.
- **RN3 — Câmera só quando pedida.** Abrir a home não liga a câmera nem pede permissão.
- **RN4 — Primeira vez é diferente de dia vazio.** Quem nunca salvou refeição vê a apresentação; quem já salvou alguma vê "Nada registrado hoje". Nenhum dos dois mostra "0 kcal".
- **RN5 — Um total só.** O total da home e o da pílula da câmera usam a mesma conta e o mesmo "~" quando há estimativa.
- **RN6 — Virada do dia.** Se o dia mudou enquanto o app estava fechado ou em segundo plano, a home volta para hoje. Prato em andamento não é interrompido.
- **RN7 — Igual com ou sem conta.** A conta muda só o cumprimento. O cumprimento não gasta a fala com o nome no primeiro prato do dia (RN6 do login).
- **RN8 — Sem julgamento.** A home informa o que foi registrado. Não compara, não cobra e não usa cor ou anel para dizer se é muito ou pouco.
- **RN9 — Horário de costume.** A frase aparece só em hoje, quando houver refeições em pelo menos 3 dias diferentes dos últimos 14, em horários a até 45 minutos um do outro, a hora atual estiver a até 45 minutos do horário mediano e nada tiver sido registrado hoje nessa janela [PREMISSA nos números]. O horário é arredondado para 10 minutos. É calculado no iPhone, não vira notificação e não supõe qual é a refeição.
- **RN10 — Flag própria.** A home nasce atrás da flag `home` (Dev ligada; QA e Prod desligadas até o OK do dono). Desligada, o app abre na câmera, como hoje. Desligar não apaga nem esconde refeições.

**Conta, Sobre e Diagnóstico**

- **RN11 — Sem duplicar.** Cada ação existe em um lugar só. Sair, apagar e trocar o nome ficam apenas em Conta. As regras do login (RN9 a RN14 e RN17) não mudam.
- **RN12 — Versão do build.** O Sobre lê versão e build do próprio app, no formato "Versão 0.1.0 (1)". Nenhum número é escrito à mão nos textos.
- **RN13 — Fontes e links verdadeiros.** O Sobre cita a TACO por completo, diz o que é cálculo do Prato e repete que ele não é um app médico. Funciona sem internet, exceto a página da política. Link ou contato não definido não aparece, e nesse caso o build **não pode** ir ao TestFlight externo nem à loja.
- **RN14 — Diagnóstico só em Dev e QA.** Nunca em produção, com qualquer combinação de flags.
- **RN15 — Contato sem dado escondido.** Se o contato for por e-mail, a mensagem pode vir com as versões do app e do iOS, visíveis e editáveis. Nunca inclui refeições, nome ou identificador.

Conta e Sobre não dependem da flag `home`: com ela desligada, são alcançados pelos Ajustes da tela Hoje.

## Critérios de aceite

```gherkin
Funcionalidade: Home

  Cenário: Chegar à home depois de entrar
    Dado que vejo a tela de entrada pela primeira vez
    Quando inicio sessão com a Apple como "Ana"
    Então o anel vai até o botão de câmera da home
    E vejo um cumprimento com "Ana"
    E a permissão da câmera não é pedida

  Cenário: Continuar sem conta
    Dado que vejo a tela de entrada
    Quando toco em "Continuar sem conta"
    Então vou para a home em até 1 segundo
    E não vejo nome nem aviso de que falta uma conta

  Cenário: Login desligado
    Dado que a flag de login está desligada e a da home está ligada
    Quando abro o app
    Então vejo a home direto, sem cumprimento com nome
    E Ajustes não mostra a linha da conta

  Cenário: Primeira vez (vazio)
    Dado que nunca salvei uma refeição
    Quando abro a home
    Então vejo o que o app faz e o botão de câmera em destaque
    E não vejo "0 kcal" nem setas de dia

  Cenário: Hoje vazio com histórico
    Dado que salvei refeições ontem e nenhuma hoje
    Quando abro a home
    Então vejo "Nada registrado hoje." e o botão de câmera em destaque

  Cenário: Hoje com refeições
    Dado que registrei hoje 640 kcal com peso e 590 kcal com peso
    Quando abro a home
    Então vejo "1.230 kcal", os macros e as duas refeições, a mais nova primeiro
    E a pílula da câmera mostra o mesmo total

  Cenário: Total com estimativa
    Dado que uma das refeições de hoje é estimativa pela foto
    Quando abro a home
    Então o total aparece com "~" e "inclui estimativas pela foto"

  Cenário: Fotografar em um toque
    Dado que estou na home e já permiti a câmera
    Quando toco no botão de câmera
    Então a câmera está pronta em até 1 segundo

  Cenário: Permissão da câmera no momento certo
    Dado que nunca respondi ao pedido de câmera
    Quando toco no botão de câmera pela primeira vez
    Então o iPhone pede a permissão
    E, se eu negar, ainda posso escolher uma foto da galeria ou voltar à home

  Cenário: Voltar depois de salvar
    Dado que confirmei uma refeição
    Quando a home aparece
    Então a refeição está na lista e somada no total
    E posso desfazer durante o tempo que já existe hoje

  Cenário: Dia anterior
    Dado que estou vendo um dia da semana passada
    Quando toco em "Voltar para hoje"
    Então vejo hoje com um só toque

  Cenário: O dia virou
    Dado que deixei a home aberta ontem à noite
    Quando volto ao app hoje de manhã
    Então vejo hoje, sem as refeições de ontem no total

  Cenário: Falha ao ler as refeições (erro)
    Dado que o app não consegue ler as refeições
    Quando abro a home
    Então vejo uma mensagem curta com "Tentar de novo"
    E ainda consigo abrir a câmera com um toque

  Cenário: VoiceOver, texto grande e Reduzir Movimento
    Dado que uso VoiceOver, o maior tamanho de texto ou Reduzir Movimento
    Quando abro a home
    Então alcanço o total e o botão de câmera sem texto cortado
    E o anel aparece por fade quando Reduzir Movimento está ligado

  Cenário: Flag da home desligada
    Dado que a flag da home está desligada
    Quando abro o app
    Então ele abre na câmera, como antes
    E todas as minhas refeições continuam na tela Hoje

Funcionalidade: Sobre

  Cenário: Versão real
    Dado que instalei a versão 0.1.0, build 1
    Quando abro Ajustes > Sobre
    Então vejo "Versão 0.1.0 (1)"
    E, em um build 1.0.0 (7), vejo "Versão 1.0.0 (7)" sem mudar nenhum texto

  Cenário: De onde vêm os números
    Quando abro a fonte dos números no Sobre
    Então vejo a citação completa da TACO, com edição, NEPA/UNICAMP e 2011
    E vejo que porções típicas e margens são do Prato
    E vejo que o Prato não é um app médico

  Cenário: Política e contato
    Dado que a política e o contato foram definidos
    Quando toco em cada um
    Então a política publicada abre
    E consigo iniciar uma mensagem de contato sem meus dados de refeição

  Cenário: Sem internet
    Dado que estou sem internet
    Quando abro o Sobre
    Então versão, fontes e contato aparecem normalmente

  Cenário: Política ou contato não definidos (erro de configuração)
    Dado que a política ou o contato ainda não foi definido
    Quando o build é preparado para o TestFlight externo ou a loja
    Então a checagem de entrega reprova o envio
    E nenhum link vazio aparece no app

Funcionalidade: Conta

  Cenário: Com sessão
    Dado que entrei como "Ana"
    Quando abro Ajustes e toco em "Ana"
    Então vejo a tela Conta com nome, Como chamar você, Sair e Apagar conta
    E essas ações não aparecem em Ajustes

  Cenário: Sem sessão
    Dado que continuei sem conta
    Quando abro Ajustes > Iniciar sessão
    Então vejo o benefício da conta e o botão da Apple

  Cenário: Entrar sem internet (erro)
    Dado que estou sem internet na tela Conta
    Quando tento iniciar sessão
    Então vejo a mensagem com "Tentar de novo"
    E posso voltar e usar o app normalmente

  Cenário: Apagar conta
    Dado que estou na tela Conta e tenho refeições salvas
    Quando apago só a conta
    Então a tela Conta volta ao estado sem sessão
    E minhas refeições continuam na home

  Cenário: Diagnóstico em produção
    Dado um build de produção com todas as flags ligadas
    Quando abro Ajustes
    Então não vejo o Diagnóstico

Funcionalidade: A home se antecipa

  Cenário: Horário de costume (momento uau)
    Dado que registrei refeições às 12h30, 12h40 e 12h50 em 3 dias diferentes
    E ainda não registrei nada hoje
    Quando abro a home às 12h20
    Então vejo "Você costuma registrar por volta das 12h40."

  Cenário: Sem hábito claro
    Dado que tenho refeições em só 2 dias, ou em horários muito diferentes
    Quando abro a home
    Então a frase não aparece

  Cenário: Já registrei nesse horário
    Dado que meu costume é 12h40 e registrei uma refeição às 12h15 de hoje
    Quando abro a home às 12h45
    Então a frase não aparece

  Cenário: Último dia com registro
    Dado que hoje está vazio e ontem tem 3 refeições com peso que somam 1.840 kcal
    Quando abro a home
    Então vejo "Ontem · 3 refeições · 1.840 kcal"
    E um toque nessa linha abre o dia de ontem

Funcionalidade: Atalho para a câmera

  Cenário: Ir direto pelo ícone
    Dado que já passei pela entrada
    Quando seguro o ícone do Prato e toco em "Fotografar prato"
    Então o app abre direto na câmera

  Cenário: Entrada ainda não decidida
    Dado que nunca decidi entre entrar e continuar sem conta
    Quando uso o atalho
    Então vejo a entrada e, depois de decidir, vou para a câmera
```

## Fatiamento

| # | Fatia | Valor para o usuário | Tamanho (P/M/G) | Depende de |
|---|---|---|---|---|
| 1 | **Chegar em casa:** o app abre em Hoje, com primeira vez, vazio e dia cheio; câmera a um toque; permissão só ao tocar; anel que pousa no botão e vira o obturador; volta para hoje na virada do dia. Flag `home`. | O app se apresenta e mostra o dia antes de pedir uma foto. | M | — |
| 2 | **Sobre:** versão do build, fontes com a TACO citada, licenças, política e contato. | Saber de onde vêm os números e com quem falar. | P | Política e contato, só para publicar |
| 3 | **Minha conta:** tela própria, com tudo da conta fora de Ajustes. | Achar o nome, sair e apagar sem procurar. | P | — |
| 4 | **A home se antecipa:** horário de costume e último dia com registro. | O momento "como ele sabia disso?". | P | 1 |
| 5 | **Direto para a câmera:** atalho ao segurar o ícone do app. | Quem tem pressa não paga o toque extra. | P | 1 |

**Ordem recomendada:** 1, 2, 3, 4 e 5. As fatias 2 e 3 são independentes da 1. Para a 1.0.0, a **2 é obrigatória**; a 1 e a 4 devem ir juntas.

**Se a fatia 1 crescer no Pilar 3**, a animação do botão para o obturador sai primeiro, trocada por um fade. A chegada do anel da entrada até a home fica: sem ela, a animação de hoje perde o destino.

## Riscos

| Risco | Prob. / Impacto | Como reduzir |
|---|---|---|
| O toque extra faz a pessoa registrar menos | Média / Alto | RN2, atalho da fatia 5, critério para recuar e flag |
| Política e contato não ficam prontos e seguram a loja | Média / Alto | Pendência do dono desde já; o texto da política já tem rascunho nos planos de [login](../login/05-entrega.md#política-de-privacidade) e [Apple Saúde](../salvar-apple-saude/05-entrega.md#revisão-de-app-store-healthkit) |
| Mudar a navegação antes do primeiro TestFlight obriga a refazer testes em aparelho | Alta / Médio | Entregar a fatia 1 antes de começar os checklists, não no meio |
| Duas flags (home e login) dão quatro combinações | Alta / Baixo | Testar as quatro na abertura e remover a flag `home` assim que a versão estabilizar |
| O total do dia incomoda quem tem relação difícil com comida | Baixa / Alto | RN8, sem meta nem cobrança; ouvir isso nas entrevistas |
| O horário de costume parece vigilância | Baixa / Médio | Só dados do iPhone, frase neutra, sem notificação |

## Perguntas em aberto

1. **[BLOQUEANTE para TestFlight externo e loja] Qual é o endereço da política de privacidade e o contato de suporte?** São do dono. Não bloqueiam design nem código.
2. **A home entra já na 1.0.0?** Recomendação: sim, antes dos checklists em aparelho, para testar a navegação que será publicada. Não bloqueia o Pilar 2.
3. **O contato será e-mail ou página?** O endereço ficará público. A recomendação é um e-mail só do Prato, não o pessoal.
4. **Meta diária interessa no futuro?** Se sim, pede PRD próprio, com os cuidados acima.
5. **O app será cobrado algum dia?** Muda duas coisas: termos com assinatura e a confirmação de uso da TACO com o NEPA.

## Premissas assumidas

- "Home" é a tela Hoje evoluída, não um painel novo.
- O toque extra custa cerca de 1 s; a medir em aparelho.
- "Licenças" quer dizer a fonte dos dados e os componentes usados. Hoje são a TACO e nenhum componente de terceiros.
- **[DECISÃO REVERSÍVEL]** Conta e Sobre ficam dentro de Ajustes, com um só botão na home.
- **[DECISÃO REVERSÍVEL]** A home nasce atrás de flag; Conta e Sobre, não.
- **[DECISÃO REVERSÍVEL]** Sem link para o contrato padrão da Apple no Sobre.
- Janela de 45 minutos, 3 dias e 14 dias do horário de costume são chutes iniciais.
- Todas as metas numéricas são premissas, a revisar no TestFlight.
- Só iPhone, retrato e modo escuro, como o app atual.
