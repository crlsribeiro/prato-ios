# Login — PRD

> Slug: `login` · Pilar 1 (PRD / Refinamento) · iPhone, iOS 18+ · Idiomas: en (base do código) + pt-BR (público principal)
>
> Este documento **muda uma decisão** do PRD do produto [`foto-prato-peso-falado`](../foto-prato-peso-falado/01-prd.md), que colocava "Conta, login, sincronização em nuvem" fora do escopo e assumia "sem servidor, sem conta". O que muda e o que continua valendo está em [O que muda nas promessas atuais](#o-que-muda-nas-promessas-atuais).
>
> **Pedido original:** "uma tela de login com aquela tela padrão". Finalidade da conta: **identidade só no iPhone, sem servidor (opção A), decidida em 27/12/2026**. "Tela padrão" é lida aqui como **logo + uma frase + botões de entrar** [PREMISSA].
>
> **Nome do botão:** em pt-BR, o nome oficial de Sign in with Apple é **"Iniciar sessão com a Apple"**. O texto do botão é o do sistema.

## Resumo em uma frase

Na primeira abertura, a pessoa vê a tela do Prato, toca em **"Iniciar sessão com a Apple"** (ou em "Continuar sem conta") e o app passa a chamá-la pelo nome quando fala o resultado do prato; as refeições continuam só no iPhone.

## Problema (quem sofre, quando, quanto dói)

**Quem:** quem abre o Prato pela primeira vez e quem usa todo dia.

**Quando:** na chegada (o app abre direto na câmera, sem se apresentar) e quando a pessoa espera encontrar uma conta sua em Ajustes.

**Quanto dói:**
- **Hoje, pouco.** Foto, cálculo, fala, diário e Apple Saúde funcionam sem saber quem é a pessoa. Nenhuma função atual precisa de conta.
- **A dor que justificaria uma conta completa** é perder o diário ao trocar ou perder o iPhone, ou querer vê-lo em outro aparelho. Isso exige guardar as refeições fora do iPhone, e hoje nada no Prato faz isso.
- **O custo de errar é alto:** um login obrigatório antes da câmera atrasa a primeira refeição, que acontece com o prato na mão e a fila andando.

## Para que serve a conta: opções

| | A. Identidade só no iPhone (**decidida em 27/12/2026**) | B. Sincronizar pelo iCloud (CloudKit) | C. Conta em servidor próprio |
|---|---|---|---|
| **O que é** | Iniciar sessão com a Apple; nome e identificador ficam no aparelho | Refeições no banco privado do iCloud da pessoa | Refeições no servidor, ligadas à conta (backend próprio ou gerenciado) |
| **Valor** | Pequeno e real: o app fala com a pessoa pelo nome; tela de entrada e conta em Ajustes | Médio: diário em outro iPhone | Alto: backup, troca de aparelho, vários aparelhos |
| **Precisa de tela de login?** | Sim, é a própria função | **Não.** Usa a conta já ativa no iPhone; o botão seria enfeite | Sim, é onde o login faz falta de verdade |
| **Custo** | M, sem servidor | M/G: hoje o store é `cloudKitDatabase: .none` de propósito; exige rever o schema e tratar conflitos | G: servidor, segurança, custo mensal, suporte, LGPD |
| **Privacidade** | Nada chega ao desenvolvedor. "Dados não coletados" pode continuar | As refeições saem do iPhone para o iCloud da pessoa | Muda tudo: identificador e dados de alimentação coletados e ligados à pessoa |
| **App Store** | Risco baixo a médio: exclusão de conta e revogação (RN12) | **Risco alto:** a 5.1.3(ii) proíbe guardar "personal health information in iCloud"; um diário de calorias ligado ao Apple Saúde pode ser lido assim | Risco médio: exclusão no servidor, revogação de token, política completa |
| **O que não pode prometer** | Backup, sincronização, recuperar refeições | Funcionar para quem não usa iCloud | Nada antes de o servidor existir |

**Decisão (27/12/2026): A, desenhada para não impedir a C.** É a única que entrega o login pedido sem servidor e sem quebrar "a foto fica só no seu iPhone". A **B** fica descartada: não precisa de login e tem o maior risco de reprovação.

**Limite honesto da A:** o nome também poderia vir de um campo de texto, sem conta. O login da A vale pela entrada sem formulário, pela identidade do app e por preparar a C; **não resolve a perda do diário**. Se o objetivo for backup ou vários aparelhos, a resposta certa é a C, com PRD próprio.

### A escolha bloqueia os próximos pilares?

**Resolvido em 27/12/2026: opção A.** Os Pilares 3 e 4 estão liberados deste ponto. Fica o registro de por que a escolha importava:

- **Por que bloqueava a arquitetura e o código:** A e C diferem no que é difícil de desfazer: existir ou não servidor, onde as refeições moram, a quem pertencem, o rótulo de privacidade e o que "apagar conta" apaga.
- **O que é igual nas duas (Pilar 2):** tela de entrada, botão da Apple, "Continuar sem conta", cancelamento, sem internet, seção Conta em Ajustes, sair e apagar. A estrutura é a mesma em A e C; mudam a frase de benefício e os textos de sair e apagar. O design segue a A.

## O que muda nas promessas atuais

| Onde está hoje | Com a opção A | Se virar a opção C |
|---|---|---|
| PRD do produto, fora do escopo: "Conta, login, sincronização em nuvem ou envio de fotos" | Conta e login **entram**; sincronização e envio de fotos continuam fora | Sincronização também entra |
| PRD do produto, premissa: "sem servidor, sem conta, sem envio de fotos" | Passa a "sem servidor, **conta opcional**, sem envio de fotos" | Cai "sem servidor"; fotos dependem de decisão própria |
| RN12 e RN19 do produto (processamento e miniatura só no aparelho) | Sem mudança | A RN19 precisa ser revista se a miniatura subir |
| "A foto fica só no seu iPhone." e texto de permissão da câmera | Continuam verdadeiros | Só continuam se a foto ficar fora do servidor |
| Diagnóstico: "Contadores só deste iPhone. Nada é enviado." | Continua verdadeiro | Continua, se os contadores não forem enviados |
| Política de privacidade, item 1: "O Prato **não tem conta**, servidor nem SDK de terceiros" (rascunho, sem publicação registrada) | **Fica falso.** Trocar por: "A conta é opcional. O nome e o identificador que a Apple entrega ficam só no iPhone. O Prato não tem servidor nem SDK de terceiros." Explicar também como apagar | Reescrever: o que é coletado, para quê, onde, por quanto tempo, quem processa, direitos da LGPD |
| Nota ao revisor: "there is no account and no server" | **Fica falsa.** Trocar por: "Sign in with Apple is optional; the app works fully without it. There is no server." | Reescrever e dar acesso de teste |
| Rótulo da App Store "Dados não coletados" e `NSPrivacyCollectedDataTypes` vazio | **Podem continuar.** Para a Apple, [coletar](https://developer.apple.com/app-store/app-privacy-details/) é transmitir para fora do aparelho de modo que o desenvolvedor ou um parceiro tenha acesso. Na A isso não acontece. Conferir de novo antes do envio | **Deixam de valer.** Declarar, ligados à pessoa: identificador, dados de saúde informados e, se usados, nome, e-mail e fotos |
| Roteiro de demonstração: "Mostrar que não há login" | Trocar por "Mostrar que dá para usar sem conta" | Igual à A |

## Objetivo e métrica de sucesso

**Objetivo:** dar ao Prato uma entrada com identidade e um tratamento pessoal, sem atrasar a primeira refeição.

**North Star da feature:** % das pessoas que viram a tela de entrada e estão com a conta ativa após 7 dias. Meta [PREMISSA]: ≥ 40%.

**Métricas de apoio:**
1. **Não atrapalhar (guarda):** do toque em "Continuar sem conta" até a tela da câmera ≤ 1 s. A meta de registrar em menos de 15 s não muda.
2. **Primeira refeição (guarda):** % que confirma uma refeição no dia da primeira abertura não cai em relação a testadores sem a tela [PREMISSA: a base de comparação ainda precisa ser medida no TestFlight].
3. **Login que funciona:** tentativas concluídas ÷ (concluídas + com erro) ≥ 95%, sem contar cancelamentos.

**Critério para recuar** [PREMISSA]: se menos de 15% entrarem ou a primeira refeição cair, a tela sai da abertura e o login fica só em Ajustes.

**Como medir:** contadores locais (vista, entrou, continuou sem conta, cancelou, erro, saiu, apagou) no Diagnóstico dos builds Dev/QA, lidos por print no TestFlight. Em produção não há medição, como nas fatias anteriores.

## Checagem 3S

| S | Como entrega | Risco de não entregar |
|---|---|---|
| **Simples** | Uma tela, uma vez só: logo, uma frase, um botão principal e "Continuar sem conta". Sem formulário, senha ou confirmação de e-mail. | É um passo a mais antes da câmera. Mitigação: um toque para pular e só volta se a pessoa sair da conta (RN2). Vários botões (Apple, Google, e-mail) piorariam este S. |
| **Sexy** | Fundo escuro com o verde do Prato, botão nativo da Apple, Face ID, haptic de sucesso e transição do logo para a câmera. | Logo + botões é uma tela comum e não dá vontade de mostrar. O Pilar 2 precisa de uma assinatura visual própria. |
| **Surpreende** | No primeiro prato do dia, o app fala: **"Ana, cerca de 640 calorias."** | Login padrão, sozinho, **falha neste S.** O ajuste é a fala com o nome já na fatia 1. Se ela sair do escopo, o login vira só um passo a mais. |

**Veredito 3S:** login puro passa em Simples e falha em Surpreende. Com a fala pelo nome, passa nos três, com valor ainda modesto.

## Regras da App Store que se aplicam

Textos conferidos no site da Apple em 27/12/2026.

| Regra | O que diz (resumo) | Efeito no Prato |
|---|---|---|
| [5.1.1(v), Account Sign-In](https://developer.apple.com/app-store/review/guidelines/) | "If your app doesn't include significant account-based features, let people use it without a login." Quem permite criar conta precisa oferecer a exclusão dentro do app. | Login **opcional**. Na opção A, obrigar o login iria contra esse texto. |
| [Exclusão de conta](https://developer.apple.com/support/offering-account-deletion-in-your-app/) | Opção fácil de achar; apagar a conta inteira e os dados pessoais associados; só desativar não basta; pedir confirmação é permitido; com assinatura ativa, avisar que a cobrança continua pela Apple. | "Apagar conta" em Ajustes, sem e-mail nem suporte (RN11, RN12, RN15). |
| [4.8, Login Services](https://developer.apple.com/app-store/review/guidelines/) | Quem usa login de terceiros (ex.: Google) na conta principal precisa oferecer outro serviço equivalente que limite os dados a nome e e-mail, permita esconder o e-mail e não colete interações para anúncios sem consentimento. | Se entrar Google, é preciso oferecer também uma opção com essas características; a da Apple cumpre esse papel. |
| [TN3194, revogação de token](https://developer.apple.com/documentation/technotes/tn3194-handling-account-deletions-and-revoking-tokens-for-sign-in-with-apple) | `/auth/revoke` é o único jeito de revogar por programa e pede um token válido. Sem token: apagar os dados, orientar a pessoa a revogar manualmente e reagir ao aviso de credencial revogada. | Na A não há servidor para guardar a chave e os tokens; vale o **caminho manual** (RN12). A Apple orienta usar a API de revogação, então há **risco residual na revisão**. Na C, a revogação passa pelo servidor. |
| [5.1.3(ii), saúde](https://developer.apple.com/app-store/review/guidelines/) | Apps "may not store personal health information in iCloud". | Principal motivo para descartar a opção B. |
| [HIG, Sign in with Apple](https://developer.apple.com/design/human-interface-guidelines/sign-in-with-apple) | Pedir login só em troca de valor e adiá-lo o quanto possível. | A tela na abertura **vai contra a segunda recomendação**. É uma escolha para atender ao pedido; ver pergunta 3. |

## Fora do escopo (agora)

- Backup, sincronização, recuperar refeições em outro iPhone e qualquer servidor (opção C, PRD próprio).
- Sincronização por iCloud/CloudKit (opção B).
- **Entrar com Google:** traz um terceiro para o app e não acrescenta nada sem servidor.
- **E-mail com senha ou código:** precisa de um servidor para verificar.
- Pedir o e-mail da pessoa: não há uso para ele na opção A.
- Vários perfis no mesmo iPhone, foto de perfil, metas e dados corporais.
- Assinatura e cobrança. A assinatura pela App Store não depende deste login.
- Migrar as refeições locais para uma conta em servidor.

## Regras de negócio

**Entrada**

- **RN1 — Sempre opcional.** Todas as funções do diário funcionam sem conta. Nenhuma tela, número, fala ou gravação no Apple Saúde é bloqueada por falta de login.
- **RN2 — A tela aparece até a pessoa escolher.** A tela de entrada aparece antes da câmera na primeira abertura com a feature ligada, inclusive para quem já usava o app. Depois de entrar ou de "Continuar sem conta", só volta se a pessoa sair ou apagar a conta (RN10, RN11). Fechar o app sem decidir não conta como decisão. O login fica sempre disponível em Ajustes > Conta.
- **RN3 — O que a tela tem.** Logo, uma frase, o botão oficial da Apple e **"Continuar sem conta"**, visível sem rolar no tamanho de texto padrão e alcançável em qualquer tamanho. Uma linha diz: "Entrar não envia suas refeições para lugar nenhum." (o Apple Saúde pode sincronizar pelo iCloud, então "só neste iPhone" seria impreciso). A tela não cita backup, sincronização nem nuvem. O pedido de câmera só vem depois dela.
- **RN4 — Dados pedidos.** Só o nome. O app guarda no aparelho o identificador da Apple e o primeiro nome, em armazenamento seguro que não sincroniza com outros aparelhos. Nada é enviado ao desenvolvedor nem escrito em log.
- **RN5 — Sem nome.** O nome pode não vir, por exemplo quando a pessoa já autorizou o Prato antes. O login vale do mesmo jeito: Ajustes mostra "Conta Apple", a fala não usa nome e a pessoa pode escolher um (RN17).

**Uso do nome**

- **RN6 — Fala com o nome.** Com conta e nome, a **primeira fala automática do dia** começa pelo primeiro nome: "Ana, cerca de 640 calorias…" ou "Ana, entre 450 e 830 calorias…". As demais falas do dia não mudam. Continuam valendo as regras de silencioso, fone e VoiceOver (RN10 do produto).

- **RN17 — Escolher como ser chamado.** Com sessão, Ajustes > Conta permite trocar o nome por outro nome ou apelido, de até 30 caracteres, sem internet. Vale a partir da próxima primeira fala do dia. Espaços sobrando são removidos; nome vazio é aceito e a fala fica sem nome. O nome escolhido fica no mesmo lugar seguro do nome da Apple e sai com "Sair" e "Apagar conta". Se não der para guardar, o nome anterior continua e a pessoa é avisada.

**Falhas**

- **RN7 — Cancelar não é erro.** Cancelar a folha da Apple volta à tela de origem, sem mensagem e com os botões prontos.
- **RN8 — Sem internet ou falha.** Se o login falhar, uma mensagem curta oferece "Tentar de novo", e "Continuar sem conta" segue disponível. Depois de entrar, falta de internet nunca encerra a sessão.

**Refeições, sair e apagar**

- **RN9 — As refeições são do iPhone, não da conta.** Entrar, sair ou trocar de conta **não** apaga, move, duplica nem esconde refeições, e não mexe no Apple Saúde. Outra pessoa que entre no mesmo iPhone vê as mesmas refeições; Ajustes > Conta diz isso.
- **RN10 — Sair.** Ajustes > Conta > "Sair" pede confirmação e remove nome e identificador do aparelho. Texto: "Suas refeições continuam neste iPhone." Se der certo, Ajustes fecha e a tela de entrada aparece na hora, sem reabrir o app. Ela continua nas próximas aberturas até a pessoa entrar ou tocar em "Continuar sem conta"; dali, o caminho é o mesmo da primeira vez. Se falhar, nada muda e um alerta oferece tentar de novo. _(Regra mudada em 29/12/2026; antes, a tela não voltava.)_
- **RN11 — Apagar conta.** "Apagar conta" fica visível em Ajustes > Conta, sem depender de suporte, e pede uma confirmação. Funciona sem internet, pois só há dados locais. Depois da confirmação "Conta apagada do Prato", a pessoa vai para a tela de entrada, como em "Sair" (RN10).
  - **Fatia 1:** apaga nome e identificador. O texto diz que as refeições não fazem parte da conta e continuam no iPhone.
  - **Fatia 2:** a confirmação oferece "Apagar só a conta" e "Apagar conta e refeições". A segunda remove todas as refeições, as miniaturas e as amostras gravadas pelo Prato no Apple Saúde (RN17 do produto), e diz isso antes. Se o Saúde não puder apagar na hora, a remoção entra na fila que já existe e a pessoa é avisada.
- **RN12 — Revogar na Apple.** Depois de apagar, o app explica que falta parar de usar o login no Prato e mostra o caminho: Ajustes do iPhone > [seu nome] > "Iniciar sessão com a Apple" > Prato ([suporte da Apple](https://support.apple.com/pt-br/102571)). O app **não diz** que revogou o acesso.
- **RN13 — Acesso revogado por fora.** Se a pessoa revogar o Prato na Conta Apple, o app encerra a sessão quando souber (na abertura ou por aviso do sistema), apaga nome e identificador e mostra um aviso discreto, sem mudar de tela. As refeições continuam. Se não conseguir verificar, mantém a sessão.
- **RN14 — Reinstalar.** Depois de reinstalar, o app começa sem sessão, mesmo que o iPhone ainda guarde dados antigos do login.
- **RN15 — Assinatura futura.** Se houver assinatura, "Apagar conta" deve avisar que a cobrança continua pela Apple e levar ao gerenciamento. Assinar não pode exigir conta.
- **RN16 — Atrás de flag.** A feature nasce em uma flag própria (Dev ligada, QA e Prod desligadas), como as anteriores. Desligada, o app é idêntico ao atual.

## Critérios de aceite

```gherkin
Funcionalidade: Login

  Cenário: Entrar na primeira abertura (caminho feliz)
    Dado que abro o Prato pela primeira vez, com internet
    Quando toco em "Iniciar sessão com a Apple" e autorizo com o nome "Ana"
    Então vou para a câmera
    E Ajustes > Conta mostra "Ana"
    E nenhum dado é enviado ao desenvolvedor

  Cenário: Continuar sem conta
    Dado que vejo a tela de entrada
    Quando toco em "Continuar sem conta"
    Então vou para a tela da câmera em até 1 segundo
    E consigo fotografar, calcular, ouvir, confirmar e gravar no Apple Saúde
    E a tela de entrada não aparece nas próximas aberturas

  Cenário: Fechar o app sem decidir
    Dado que vejo a tela de entrada
    Quando fecho o app sem escolher e abro de novo
    Então vejo a tela de entrada outra vez

  Cenário: Ouvir o resultado com o nome (momento uau)
    Dado que entrei com o nome "Ana" e não ouvi nenhum resultado hoje
    E o iPhone não está em modo silencioso
    Quando o resultado de 640 kcal com peso real aparece
    Então o app fala "Ana, cerca de 640 calorias" e os macros
    E o segundo resultado do dia é falado sem o nome

  Cenário: O nome não vem (vazio)
    Dado que já autorizei o Prato no passado
    Quando faço login de novo e a Apple não entrega o nome
    Então o login é concluído
    E Ajustes > Conta mostra "Conta Apple"
    E a fala continua sem nome

  Cenário: Escolher um nome quando a Apple não entregou
    Dado que entrei na conta e Ajustes > Conta mostra "Conta Apple"
    Quando escolho ser chamado de "Ana" e salvo
    Então Ajustes > Conta mostra "Ana"
    E o primeiro resultado falado do próximo dia começa por "Ana"

  Cenário: Trocar o nome por um apelido
    Dado que entrei com o nome "Ana"
    Quando troco para "  Aninha " e salvo, mesmo sem internet
    Então Ajustes > Conta mostra "Aninha"
    E a fala seguinte com nome usa "Aninha"

  Cenário: Apagar o nome e continuar com a conta
    Dado que entrei com o nome "Ana"
    Quando apago o texto do nome e salvo
    Então continuo com a conta ativa
    E Ajustes > Conta mostra "Conta Apple"
    E a fala continua sem nome

  Cenário: Desistir de trocar o nome
    Dado que estou editando o nome "Ana"
    Quando cancelo
    Então o nome continua "Ana"

  Cenário: O nome novo não pôde ser guardado (erro)
    Dado que entrei com o nome "Ana"
    Quando troco para "Aninha" e o iPhone não consegue guardar
    Então o nome continua "Ana"
    E vejo uma mensagem para tentar de novo

  Cenário: Cancelar
    Dado que abri a folha da Apple a partir da tela de entrada
    Quando cancelo
    Então volto à tela de entrada sem mensagem de erro
    E os dois botões continuam disponíveis

  Cenário: Sem internet ao entrar (erro)
    Dado que estou sem internet na tela de entrada
    Quando tento iniciar sessão e o login falha
    Então vejo uma mensagem curta com "Tentar de novo"
    E posso tocar em "Continuar sem conta"

  Cenário: Sem internet já com conta
    Dado que entrei na conta e agora estou sem internet
    Quando abro o app
    Então continuo com a conta ativa e registro refeições normalmente

  Cenário: Entrar com refeições já salvas
    Dado que uso o app sem conta e tenho 12 refeições salvas
    Quando inicio sessão em Ajustes > Conta
    Então as mesmas 12 refeições continuam na lista, sem duplicar
    E nada muda no Apple Saúde

  Cenário: Sair
    Dado que entrei como "Ana" e tenho 12 refeições
    Quando toco em "Sair" e confirmo
    Então o nome e o identificador saem do aparelho
    E Ajustes fecha e vejo a tela de entrada na hora
    E as 12 refeições continuam no app e no Apple Saúde

  Cenário: Reabrir depois de sair
    Dado que saí da conta e não escolhi nada na tela de entrada
    Quando fecho o app e abro de novo
    Então vejo a tela de entrada outra vez

  Cenário: Continuar sem conta depois de sair
    Dado que saí da conta e vejo a tela de entrada
    Quando toco em "Continuar sem conta"
    Então vou para a home, ou para a câmera com a home desligada
    E o questionário só aparece se eu ainda não o decidi
    E a tela de entrada não aparece nas próximas aberturas

  Cenário: Não consegui sair (erro)
    Dado que entrei como "Ana"
    Quando confirmo "Sair" e o iPhone não consegue apagar a conta
    Então continuo em Ajustes, com a conta ativa
    E vejo um alerta para tentar de novo

  Cenário: Outra pessoa entra no mesmo iPhone
    Dado que "Ana" saiu e deixou 12 refeições no aparelho
    Quando "Bruno" entra
    Então as 12 refeições continuam visíveis
    E Ajustes > Conta informa que as refeições são deste iPhone

  Cenário: Apagar só a conta
    Dado que entrei na conta e tenho refeições salvas
    Quando toco em "Apagar conta" e confirmo só a conta
    Então nome e identificador são apagados, mesmo sem internet
    E as refeições continuam no iPhone
    E vejo como remover o acesso do Prato na minha Conta Apple
    E, ao fechar essa explicação, vejo a tela de entrada

  Cenário: Desistir de apagar
    Dado que vejo a confirmação de "Apagar conta"
    Quando cancelo
    Então nada é apagado e continuo com a conta ativa

  Cenário: Apagar conta e refeições (fatia 2)
    Dado que tenho 12 refeições, também gravadas no Apple Saúde
    Quando escolho "Apagar conta e refeições" e confirmo
    Então a conta, as refeições e as miniaturas são apagadas do iPhone
    E as amostras gravadas pelo Prato saem do Apple Saúde
    E dados de outros apps no Apple Saúde não são tocados

  Cenário: Apple Saúde não apaga na hora (fatia 2, erro)
    Dado que o Apple Saúde não consegue apagar agora
    Quando apago a conta e as refeições
    Então as refeições somem do Prato
    E a remoção no Apple Saúde fica na fila e sou avisado

  Cenário: Acesso revogado na Conta Apple
    Dado que removi o acesso do Prato na minha Conta Apple
    Quando abro o Prato e a Apple confirma a revogação
    Então a sessão termina com um aviso discreto, sem mudar de tela
    E minhas refeições continuam no iPhone

  Cenário: Reinstalar o app
    Dado que entrei na conta e apaguei o app sem sair
    Quando instalo e abro o Prato de novo
    Então vejo a tela de entrada, sem sessão ativa

  Cenário: VoiceOver e texto grande
    Dado que uso VoiceOver ou o maior tamanho de texto
    Quando vejo a tela de entrada
    Então alcanço a frase, o botão da Apple e "Continuar sem conta", nessa ordem

  Cenário: Flag desligada
    Dado que a flag de login está desligada
    Quando abro o app
    Então vou direto para a câmera e Ajustes não mostra a seção Conta
```

## Fatiamento

| # | Fatia | Valor para o usuário | Tamanho (P/M/G) | Depende de |
|---|---|---|---|---|
| 1 | **Entrar e ser chamado pelo nome:** tela de entrada, login com a Apple, "Continuar sem conta", fala com o nome no primeiro prato do dia, Ajustes > Conta com sair e apagar conta. | A tela pedida, com o momento "ele falou meu nome". | M | — |
| 2 | **Apagar conta e refeições:** a segunda opção na confirmação, com limpeza do Apple Saúde. | Sair sem deixar rastro, em um passo. | P | 1 |
| 3 | **Escolher como ser chamado:** editar o nome em Ajustes > Conta; útil para apelido ou quando a Apple não entrega o nome. **Entra na primeira entrega, junto com a fatia 1** [DECISÃO REVERSÍVEL]. | O app fala do jeito que a pessoa quer. | P | 1 |

Notas:
- **A fatia 3 vai com a fatia 1** [DECISÃO REVERSÍVEL, 27/12/2026]: a Apple só manda o nome na primeira autorização. Sem a edição, quem sai e entra de novo perde o nome e não ouve mais o momento uau.
- Sair e apagar entram na fatia 1 porque a App Store exige a exclusão de quem permite criar conta.
- **Fazer a fatia 2 antes do envio à App Store** reduz o risco de o revisor entender as refeições como dado da conta.
- Se a fatia 1 crescer no Pilar 3, a fala com o nome pode vir logo em seguida, mas a frase da tela não pode prometê-la antes.
- A opção C não é uma fatia deste PRD: é G e precisa ser fatiada em documento próprio.

## Perguntas em aberto

1. ~~Para que serve a conta?~~ **Decidida em 27/12/2026: (A) identidade só no iPhone, sem servidor.** Backup e vários aparelhos (C) ficam fora e, se voltarem, pedem PRD próprio.
2. **"Tela padrão" inclui Google e e-mail?** A recomendação é só Apple. Os outros dois só fazem sentido com a C.
3. **A tela aparece na abertura ou só depois?** Este PRD propõe uma vez na abertura, com pulo em um toque. A Apple sugere adiar; a alternativa é convidar depois da primeira refeição confirmada.
4. **Aceitar a revogação manual na fatia 1?** A alternativa é um serviço mínimo só para revogar, o que já quebra "sem servidor".
5. **Quando ligar em QA e Prod?** A primeira promoção das fatias anteriores ainda está pendente; a sugestão é não colocar o login nela.

## Premissas assumidas

- "Tela padrão" = logo + frase + botões de entrar, com só um método (Apple) na primeira versão.
- O login é desejado; este PRD discute a finalidade, não a existência.
- **Decidido em 27/12/2026, não é mais premissa:** finalidade A, sem servidor e sem dado enviado ao desenvolvedor.
- A tela aparece uma vez, também para quem já usa o app.
- O nome é falado só na primeira fala automática do dia (dia local).
- **[DECISÃO REVERSÍVEL]** A fatia 3 entra na primeira entrega (RN17).
- **[DECISÃO REVERSÍVEL]** A tela de entrada diz "Entrar não envia suas refeições para lugar nenhum." em vez de "Suas refeições continuam só neste iPhone." (RN3).
- As refeições pertencem ao iPhone; o schema atual não tem dono e não precisa mudar na opção A.
- O diário pode voltar numa troca de iPhone pelo backup do próprio iOS, sem ação do Prato. A conferir em aparelho; não prometer na interface.
- Metas numéricas são chutes iniciais, a revisar no TestFlight.
- Ações manuais do usuário: ativar Sign in with Apple nos três App IDs (Dev, QA, Prod), regenerar os perfis e publicar a política de privacidade já com o texto novo.
