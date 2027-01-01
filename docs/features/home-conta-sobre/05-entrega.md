# Home, Conta e Sobre — Entrega

> Slug: `home-conta-sobre` · Pilar 5 (Entrega, Métricas & Feedback) · Fatias 1 a 4 do [PRD](01-prd.md) · Base: [02-design.md](02-design.md), [03-arquitetura.md](03-arquitetura.md), [04-dev.md](04-dev.md)
>
> **O plano de promoção é um só** e continua em [so-foto-sem-peso/05-entrega.md](../so-foto-sem-peso/05-entrega.md). Aqui fica só o que é das fatias 1 a 4: questionário, resultado com IMC, home e fotos no anel. Situação em 29/12/2026.

## Veredito

| Para onde | Pronto? | O que bloqueia |
|---|---|---|
| **Dev, no seu iPhone** | **Pronto para testar.** Ainda não foi testado | Nada no código. A assinatura no iPhone é sua. Falta fazer o [roteiro de 15 minutos](#roteiro-de-teste-no-iphone) |
| **QA / TestFlight** | **Não** | 1. A regra do PRD: sem TestFlight antes da fatia 8 ([proposta para rever](#proposta-rever-a-regra-do-testflight)). 2. Os testes em aparelho desta entrega e das anteriores. 3. Os passos na Apple e o seu OK, do [plano único](../so-foto-sem-peso/05-entrega.md#gate-de-promoção-develop--qa) |
| **App Store** | **Não** | 1. Revisão por nutricionista com CRN. 2. Política de privacidade e e-mail de contato. 3. Teste em aparelho. 4. Tudo o que bloqueia QA. Com a meta ligada, o PRD também exige as fatias 6 e 11 |

**O que o nutricionista precisa decidir:** a fórmula; o degrau do IMC 25 (de 68 para 68,1 kg, a meta cai de 1.650 para 1.550 kcal); as metas abaixo de 1.200 kcal; o limite de 800 kcal; e as faixas de 60 anos ou mais.

**Nada foi testado em iPhone, em iOS 18 ou com VoiceOver.** Tudo o que se sabe vem de testes automáticos e do simulador com iOS 26.5.

Nenhuma flag foi ligada. Nenhum PR para `qa` ou `main`, tag ou release foi criado. `qa` e `main` continuam no commit inicial.

## Decisões abertas

A 1 já foi respondida; as outras são suas. Este documento não escolhe por você.

| # | Pergunta | Como está hoje | O que ela trava |
|---|---|---|---|
| 1 | ~~A tela de login volta ao sair da conta?~~ | **Resolvida em 29/12/2026: volta, na hora.** Vale também depois de apagar a conta ([RN2 e RN10 do login](../login/01-prd.md#regras-de-negócio)) | Nada |
| 2 | A água fica na home depois da primeira refeição? | Não fica. O cartão só aparece com meta e com o dia vazio | Fatia 7 |
| 3 | O que será desligado: a voz do app ou os testes de VoiceOver? | Nada foi desligado. Os dois continuam no plano | Fatias 8 e 9 e o checklist de acessibilidade |

A 3 tem dois sentidos bem diferentes. **Voz do app** é a fala do resultado; sem ela, as fatias 8 e 9 precisam ser repensadas. **VoiceOver** é o leitor de tela do iPhone, usado por pessoas cegas; sem esses testes, não dá para afirmar que o app funciona para elas.

## Checklist de prontidão (release readiness)

- [x] **Critérios de aceite cobertos por teste.** Os cenários das fatias 1 a 4 têm teste, no [mapa da arquitetura](03-arquitetura.md#estratégia-de-testes). Câmera em até 1 segundo e VoiceOver dependem do aparelho.
- [x] **Build e testes verdes.** O PR #98 passou nos 6 checks, com o mesmo conteúdo de `6188b1e`, o último commit de código. São 707 testes no app (5 pulados), 188 no Core e 96 no DesignSystem.
- [ ] **CI do `develop` nesse commit.** Estava na fila quando este documento foi escrito. Conferir antes de qualquer promoção.
- [x] **Flags com padrão seguro.** `FF_HOME` e `FF_DAILY_GOAL`: Dev `YES`, QA e Prod `NO`. Valor ausente conta como desligado.
- [ ] **Erro, vazio e offline.** Cobertos por teste e vistos em parte no simulador. Falta o aparelho.
- [ ] **Acessibilidade.** Texto grande visto no simulador, com exceções anotadas no [04-dev.md](04-dev.md). VoiceOver nunca foi testado.
- [x] **Privacy Manifest e permissões.** Nada novo: nenhuma permissão, SDK ou envio de dados.
- [ ] **Versão e build.** Hoje `1.0.0 (1)`, nunca enviado. Cada envio pede um número de build maior.
- [ ] **Política e contato.** Preencher `PRIVACY_POLICY_PAGE` e `SUPPORT_EMAIL` em `Config/Base.xcconfig`. Vazios, **não enviar** ao TestFlight externo nem à loja: as linhas não aparecem em Sobre.
- [ ] **Riscos de revisão da Apple.** Levantados [abaixo](#revisão-da-app-store); faltam política, contato e nutricionista.

## Roteiro de teste no iPhone

Cerca de 15 minutos, mais 1 minuto no dia seguinte. A instalação não entra na conta.

### Antes de começar

1. **Não apague o Prato Dev do iPhone.** Apagar o app apaga as refeições.
2. Abra a versão que já está lá e anote: total de hoje, quantas refeições há hoje e quantas há ontem. Se não houver nenhuma, salve uma.
3. Na sua pasta do projeto, com o `develop` atualizado, rode `xcodegen generate` e abra o projeto.
4. Escolha o scheme **Prato-Dev** e o seu iPhone e toque em Run. **Se o Xcode pedir para remover o app antigo, pare e não aceite.**

Se a assinatura falhar, veja a [Parte 1 do login](../login/05-entrega.md#parte-1-dev-no-seu-iphone). Para este roteiro, "Continuar sem conta" basta.

Use os **dados fictícios** do passo 2: a conta já foi conferida para eles.

### Passos

**A. Instalar por cima e responder (4 min)**

1. Abra o app.
   - **Esperado:** se aparecer a entrada, toque em "Continuar sem conta". Depois vem "O que você busca?", com "Suas refeições continuam aqui.". A câmera não liga e nenhuma permissão é pedida.
   - Se a versão antiga já tinha o questionário respondido, a home abre direto. Nesse caso, toque no círculo no alto à direita e em "Refazer respostas".
2. Responda: "Perder peso", "Aceito", 30 anos, altura `1,65`, peso `68`, "Feminino", "Me mexo um pouco", "Nenhuma delas". Avance com o botão verde de cada tela, até "Ver meu resultado".
   - **Esperado:** a altura vira 165. O resultado mostra 1.650 kcal por dia; parado, 1.400; com a rotina, 1.930; água, 1,6 L e 6 copos; IMC 24,9, "Adequado".
3. Toque em "Como calculamos", feche e toque em "Começar".
   - **Esperado:** o texto abre, e "Começar" leva à home.

**B. Home e refeições antigas (2 min)**

4. Olhe a home.
   - **Esperado, sem refeição hoje:** "Para hoje, você precisa de", 1.650 kcal e o cartão de água.
   - **Esperado, com refeição hoje:** o total anotado, a foto de cada prato no anel e quanto falta (1.650 menos o total). Perto ou acima da meta, uma frase no lugar do número. O cartão de água não aparece.
5. Toque em "Anterior" e depois em "Voltar para hoje".
   - **Esperado:** as refeições de ontem são as que você anotou. Nenhuma sumiu.

**C. Câmera, entrando e saindo rápido (2 min)**

6. Toque no botão da câmera. Se o iPhone pedir permissão, aceite.
   - **Esperado:** a imagem aparece em até 1 segundo com a permissão já dada.
7. Dez vezes seguidas, sem esperar: "Hoje", no alto da câmera, e o botão da câmera na home.
   - **Esperado:** na última vez, a imagem se mexe. Nada fica congelado ou preto e o app não fecha. Na home, o ponto verde da câmera, no alto da tela do iPhone, apaga.

**D. Salvar e desfazer (3 min)**

8. Fotografe um prato, escolha dois alimentos, toque em "Informar peso", digite `300`, "Calcular" e "Confirmar".
   - **Esperado:** a foto vai até o anel, o trecho cresce e o que falta diminui pelo valor do prato. Aparece "Refeição salva.". Se o iPhone pedir acesso ao Apple Saúde, qualquer resposta serve.
9. Toque em "Desfazer" em até 5 segundos.
   - **Esperado:** o prato sai do anel e os números voltam ao que eram.
10. Salve outra refeição e não desfaça. Feche o app por completo e abra de novo.
    - **Esperado:** a refeição está lá, e o questionário não aparece.

**E. Toques que não respondem (4 min)**

No simulador, 4 toques não tiveram efeito, e **a causa não é conhecida**: 2 em "Começar", 1 em "Apagar meus dados" e 1 no "Continuar" da rotina. Depois, 294 toques funcionaram, mas nunca em um iPhone.

11. Em Ajustes > Minha estimativa, toque em "Refazer respostas" e vá até "Começar". Faça 3 vezes, em ritmo normal.
    - **Esperado:** cada botão responde no primeiro toque. As respostas vêm preenchidas, menos a de saúde.
12. Toque em "Apagar meus dados" e confirme.
    - **Esperado:** responde no primeiro toque. A home fica sem meta e as refeições continuam.
13. Toque em "Calcular minha estimativa" e responda de novo com os dados do passo 2.
    - **Esperado:** a meta de 1.650 kcal volta.

Se um toque falhar, **não toque de novo na hora**. Espere 2 segundos e anote o botão, a tela, se ele mudou de aparência e se o iPhone estava quente ou em Pouca Energia. Uma gravação de tela ajuda muito.

**F. Dia seguinte (1 min)**

14. À noite, deixe a home aberta e bloqueie o iPhone, sem fechar o app. No dia seguinte, volte a ele.
    - **Esperado:** a home mostra hoje, vazio, com a meta inteira e sem saldo de ontem. Em "Anterior", ontem tem as mesmas refeições e a mesma meta.

### O que anotar

Modelo do iPhone, versão do iOS e o número de cada passo que falhou. Refeição sumida, app que fecha ou câmera congelada **param o teste**: viram correção com teste antes de seguir.

### O que este roteiro não cobre

Fica para antes do TestFlight, com um iPhone em iOS 18 se possível:

- VoiceOver em todo o fluxo, conforme a [decisão 3](#decisões-abertas), e o maior tamanho de texto;
- tela pequena (iPhone SE), Reduzir Movimento e vibração;
- meia-noite com o app aberto e mudança de fuso;
- respostas protegidas com o iPhone bloqueado, fora do backup e da transferência para outro iPhone;
- login real e exclusão da conta com respostas guardadas (L1 a L13 do [login](../login/05-entrega.md#checklist-em-aparelho-ordem-prática)).

## Plano de liberação pelas flags

**As flags são de compilação.** Ligar ou desligar exige um novo build; na loja, exige também nova revisão da Apple. Não há botão remoto, e quem não atualizar continua com a versão que tem.

### Ordem sugerida

Uma flag por build. Se algo quebrar, a causa fica clara.

| Ordem | Build | `FF_HOME` | `FF_LOGIN` | `FF_DAILY_GOAL` | Só liga quando |
|---|---|---|---|---|---|
| 1 | Primeiro, do plano único | NO | NO | NO | Gate do plano único completo e regra do TestFlight resolvida |
| 2 | Home, sem meta | **YES** | NO | NO | Build 1 estável e passos 4 a 10 e 14 feitos no iPhone, primeiro em Dev e, depois do PR da flag, com o `Prato-QA` |
| 3 | Login | YES | **YES** | NO | [Critérios do login](../login/05-entrega.md#plano-da-flag) |
| 4 | Meta e IMC | YES | YES | **YES** | Roteiro completo, forma de apagar as respostas no rollback e, para a loja, nutricionista e fatias 6 e 11 |

- **Por que a home primeiro:** não cria dado de saúde, não muda o banco e não depende do nutricionista nem do portal da Apple.
- **Por que a meta por último:** é a que mais depende de outras pessoas e a única que guarda dado de saúde.
- `FF_LOGIN` também precisa trocar o `APP_ENTITLEMENTS`, como descrito na entrega do login.
- **Nunca** enviar `FF_DAILY_GOAL = YES` com `FF_HOME = NO`: a pessoa responderia e a meta só apareceria em Ajustes. O PRD aceita essa combinação só em Dev.
- A sequência vale primeiro em QA e, depois, em Prod. Em Prod, política e contato vêm antes do primeiro build, mesmo com as três desligadas.

### Passos de cada build

Nenhum foi executado. Todos dependem do seu OK.

1. PR em `develop` que muda a flag só no ambiente certo. Ex.: `chore(flags): turn on home in qa`, em `Config/QA.xcconfig`. Os testes que conferem as flags de cada ambiente mudam junto.
2. PR `develop → qa`: `chore(release): promote home to qa`. O merge é seu.
3. Número de build maior, archive com **Prato-QA** e envio ao TestFlight interno. É seu.
4. Para a loja: a mesma sequência em `Config/Prod.xcconfig`, depois `develop → qa` e `qa → main`, archive com **Prato-Prod** e envio com liberação manual.

### Etapas e critérios

As metas são premissas do PRD e dos planos anteriores, não resultados.

| Etapa | Avançar se | Voltar se |
|---|---|---|
| TestFlight interno, 1 semana por flag | Nenhum crash, refeição perdida ou toque sem resposta | Qualquer um deles |
| TestFlight externo, 2 semanas | Crash-free ≥ 99,5%; 4 de 5 pessoas entendem a home em 5 segundos | Refeições por semana caem mais de 10%, ou 2 de 5 pessoas se sentem cobradas |
| App Store, liberação gradual em 7 dias (1, 2, 5, 10, 20, 50 e 100%) | Crash-free ≥ 99,5% e nenhum relato de dado perdido | Crash-free < 99%, crash novo ou relato confirmado: pausar |

A liberação gradual só vale para atualizações. A primeira versão da loja sai para todos.

### Proposta: rever a regra do TestFlight

**Regra atual do PRD:** não abrir o TestFlight sem a fatia 8, porque até ela o app não surpreende.

**Proposta:** aplicar a regra só aos builds com `FF_HOME` ou `FF_DAILY_GOAL` ligada. O build 1, com as três desligadas, poderia ir antes ao TestFlight **interno**.

- **A favor:** são cinco entregas sem nenhum checklist em aparelho marcado. O build 1 mostra o app de antes, que já fala o resultado, e testa cedo a assinatura, a instalação e a câmera.
- **Contra:** uma rodada a mais de envio, e os testadores conheceriam primeiro uma versão que vai mudar.

A regra continua valendo até você decidir.

## Plano de rollback

| Onde | Como | Tempo |
|---|---|---|
| TestFlight | Expirar o build, ou enviar outro com a flag em `NO` | Minutos para expirar; horas para o novo build |
| App Store | Pausar a liberação gradual e enviar um build com a flag em `NO` | Pausa na hora; o build depende da revisão |

Ordem para desligar: `FF_DAILY_GOAL`, depois `FF_LOGIN`, depois `FF_HOME`. Se o problema for a home, desligue a meta no mesmo build.

| Flag desligada | O que some | O que fica no iPhone | Se ligar de novo |
|---|---|---|---|
| `FF_HOME` | Home e anel; o app abre na câmera | Todas as refeições: o banco não mudou | Volta igual |
| `FF_LOGIN` | Entrada e Ajustes > Conta | Nome e identificador, [sem botão para apagar](../login/05-entrega.md#o-que-acontece-com-quem-já-entrou) | A pessoa volta com a sessão aberta |
| `FF_DAILY_GOAL` | Questionário, meta, IMC e "Minha estimativa" | **As respostas de saúde**, sem uso | A meta volta, sem perguntar de novo |

**A resolver antes de ligar a meta fora de Dev:** com `FF_DAILY_GOAL` desligada, "Apagar meus dados" some. As respostas só saem ao apagar a conta, para quem tem login, ou ao remover o app, o que também apaga as refeições. Mas o app promete "Você pode apagar quando quiser."

**Sugestão:** com a flag desligada, manter em Ajustes só o botão "Apagar meus dados" para quem ainda tem respostas. É um PR pequeno. O mesmo ciclo deve resolver o caso do login, já anotado na entrega dele.

## Notas de versão

Para o build com as três flags ligadas. A primeira versão da loja não mostra "Novidades"; nela, servem de base para a descrição.

**PT-BR**
> Responda quatro perguntas e veja uma estimativa de quantas calorias você precisa por dia.
> Cada prato entra no anel do dia com a própria foto e mostra quanto ainda falta.
> É opcional: pule as perguntas e registre suas refeições do mesmo jeito.

**EN**
> Answer four questions and see an estimate of how many calories you need a day.
> Each plate joins your day's ring with its own photo and shows how much is left.
> It's optional: skip the questions and log your meals just the same.

**Só com a home ligada (build 2):**

> **PT-BR:** O Prato agora abre no seu dia. Cada prato aparece no anel com a própria foto, e a câmera fica a um toque.
>
> **EN:** Prato now opens on your day. Each plate shows on the ring with its own photo, and the camera is one tap away.

**Não prometer:** peso ideal, emagrecimento, contar copos de água, ouvir o total do dia ou reconhecer a comida pela foto. Nada disso existe nas fatias 1 a 4.

**Capturas sugeridas:** a home com três pratos no anel e o resultado com "Como calculamos". Em aparelho, com dados fictícios e sem o selo do ambiente.

**O que testar (TestFlight, build 4):**
> Responda às perguntas ou pule, como preferir. Registre suas refeições por uma semana e conte se a home ajudou ou se você se sentiu cobrado. Mande um print de Ajustes > Diagnóstico no primeiro e no último dia. Não mande suas medidas.

## Revisão da App Store

| Ponto | Situação | Falta |
|---|---|---|
| Método e lembrete médico | "Como calculamos" abre sem internet, com fórmula, margem de erro e fontes | Nutricionista |
| Política de privacidade | Não existe | Publicar, citando peso, altura, idade, sexo, rotina e respostas de saúde; pôr o link no app e no App Store Connect |
| Contato | Não existe | Um e-mail só do Prato |
| Consentimento | Pedido antes do primeiro dado; dá para apagar em Ajustes | O caso do [rollback](#plano-de-rollback) |
| Respostas de privacidade | "Dados não coletados": nada é enviado pelo app | Refazer a conferência no envio |

Os links das regras estão no [PRD](01-prd.md#exigências-da-app-store-e-da-lei). O PRD também recomenda ouvir um advogado sobre os dados de saúde.

## Métricas

**Nada sai do iPhone.** Os contadores ficam em Ajustes > Diagnóstico, só em Dev e QA. Para ler o número de outra pessoa, ela precisa mandar um print. **Na loja, ninguém vê esses contadores.** Ainda não há nenhum resultado de uso real.

| Métrica | Tipo (uso/saúde/negócio) | Evento/fonte | Meta (premissa) | Alerta se (premissa) |
|---|---|---|---|---|
| **North Star:** refeições por pessoa ativa por semana | Negócio | "Refeições com peso" + "Refeições pela foto", diferença entre dois prints | ≥ 7 | Queda de mais de 10% em 2 semanas |
| Ativação: terminou o questionário | Uso | "Questionário concluído" ÷ "Questionário visto" | ≥ 70% | < 50% |
| Pulou o questionário | Uso | "Questionário pulado" ÷ "Questionário visto" | Só observar | > 50% |
| Da home para a câmera | Uso | "Câmera pela home" ÷ "Home aberta" | Só observar | Perto de zero com refeições por semana em queda |
| **Momento uau:** a foto do prato pousa no anel | Uso | Teste com 5 pessoas; **não há contador** | 3 de 5 comentam sem pergunta | 0 ou 1 de 5 |
| Entender a home em 5 segundos | Uso | Teste com 5 pessoas | 4 de 5 | ≤ 2 de 5 |
| Câmera pronta | Saúde | Vídeo de tela em aparelho | ≤ 1 s | > 1 s |
| Crash-free | Saúde | TestFlight e Xcode Organizer | ≥ 99,5% | < 99% |
| Travadas (hangs) | Saúde | Xcode Organizer | Nenhuma > 2 s | Qualquer uma > 2 s |
| Tempo de abertura | Saúde | Instruments e Xcode Organizer | < 1 s | > 2 s |

### Como ler os contadores

- **"Questionário concluído" não quer dizer "tem meta".** Inclui quem escolheu "Acompanhar o que como" e quem terminou sem meta. Separar os casos revelaria dado de saúde; o contador não faz isso de propósito.
- **"Questionário visto" conta de novo** se a pessoa fechar no meio e abrir outra vez. O questionário aberto por Ajustes não entra em nenhum dos três.
- **"Home aberta" soma cada vez que a tela aparece**, inclusive ao voltar da câmera e depois de salvar. Não é número de aberturas do app.
- As refeições são o total guardado: desfeitas e apagadas não contam.
- Remover o app zera tudo.

### O que não dá para medir

- Qualquer uso na loja: quantos responderam, quantos têm meta, quantos voltam à home.
- Em qual pergunta a pessoa desistiu e quanto tempo levou.
- Quantas vezes "Desfazer", "Refazer respostas" ou "Apagar meus dados" foram usados.
- Toques sem resposta. Só o relato e o vídeo mostram.
- Se a meta mudou o que a pessoa come. Isso não deve ser prometido.

Instalações, retenção e parte dos crashes vêm da Apple, só de quem aceita compartilhar.

## Review (roteiro de demo de 5 minutos)

Preparação: iPhone com o build Dev, dados fictícios, duas refeições já salvas hoje e nenhuma resposta guardada.

1. **(0:00–0:30) O problema.** "Comi 640 calorias. Isso é muito ou pouco para mim?"
2. **(0:30–1:45) Quatro perguntas.** Responder com os dados do roteiro. Mostrar "Pular" e o consentimento.
3. **(1:45–2:30) O número.** Resultado, IMC e "Como calculamos", com a margem de erro.
4. **(2:30–3:00) O dia.** "Começar": o anel do resultado vira o anel do dia, com as duas fotos.
5. **(3:00–4:00) Momento uau.** Fotografar e confirmar, em silêncio: a foto voa para o anel e o que falta diminui. "Desfazer" e tudo volta.
6. **(4:00–4:30) Sem meta e sem culpa.** "Apagar meus dados": a mesma home, sem meta, com as refeições.
7. **(4:30–5:00) Fechamento.** Dizer o que falta: aparelho, nutricionista, política e as três decisões.

## Retrospectiva

Os fatos vêm do repositório e do CI. As notas e os prazos são seus, depois do teste no iPhone.

**O que funcionou**

- 18 PRs (#81 a #98), todos com as flags desligadas em QA e Prod.
- A conta em números inteiros achou erros de arredondamento que mudariam a meta.
- A arquitetura achou um caso com meta de 750 kcal, baixa demais. Virou regra de segurança antes de existir tela.
- Ver as animações em vídeo revelou defeitos que os testes não mostravam, como o trecho do anel aparecendo de uma vez.
- Nenhuma falha de CI foi de código. Nas entregas anteriores, o compilador do CI recusava código que passava no Mac.

**O que travou o fluxo (em qual pilar)**

| Pilar | O que travou | Evidência |
|---|---|---|
| 4 Dev | **Falta de máquina macOS no GitHub** | 11 dos 18 PRs tiveram job "not acquired by Runner"; o #86 só rodou na 6ª tentativa. Em 10 dos 18 merges, o job do iOS não rodou no `develop` |
| 4 Dev | **Toques sem efeito, sem causa** | 4 falhas no PR #93, que não se repetiram em 294 toques |
| 4 Dev | PRs grandes | O #90 passou do limite combinado; o 7 e o 10 da arquitetura foram divididos |
| 5 Entrega | **Nada foi testado em iPhone** | Quinta entrega seguida. A do login já pedia "aparelho antes de código novo" |
| 1 PRD | Decisões que apareceram tarde | Login ao sair, água depois da primeira refeição e voz seguem abertas com o código pronto |

**O 3S se manteve?**

| S | Nota | O que observar |
|---|---|---|
| Simples (quatro perguntas, um número, um botão) | _ /5 | Alguém quis pular? O questionário tem 5 telas, com o consentimento |
| Sexy (o anel vira o dia, com as fotos) | _ /5 | Fluidez e vibração no iPhone |
| Surpreende (a foto pousa no anel) | _ /5 | O PRD diz que só passa na fatia 8. O voo da foto basta até lá? |

**Perguntas para conduzir a retro**

1. O que impede, de verdade, 15 minutos com o iPhone a cada entrega?
2. A meta ajudou ou soou como cobrança?
3. O número do questionário pareceu certo para você?
4. Você sentiu falta da água depois da primeira refeição?
5. Vale pagar por máquinas de CI mais previsíveis?

**Ações para o próximo ciclo**

| Ação | Dono | Prazo |
|---|---|---|
| Fazer o roteiro no iPhone | Dono | A definir; antes da próxima fatia |
| Responder às decisões abertas (2 e 3) | Dono | A definir; a 3 antes da fatia 8 |
| Achar o nutricionista com CRN | Dono | A definir; é o que mais demora |
| Definir política de privacidade e e-mail | Dono | A definir; antes da fatia 6 |
| Manter "Apagar meus dados" com a flag desligada | Dev | Antes de ligar a meta fora de Dev |

## Aprendizados para o próximo ciclo (entradas para o Pilar 1 da próxima fatia)

1. **Aparelho antes de código novo.** Cada fatia termina com um roteiro de 15 minutos feito, não só escrito.
2. **Toda flag que guarda dado precisa de um jeito de apagar quando desliga.** O login já tinha esse problema, e a meta repetiu.
3. **Perguntar no PRD "e depois?"** de cada tela: depois de sair da conta, depois da primeira refeição. Foi daí que saíram as decisões 1 e 2.
4. **O que depende de outras pessoas começa no primeiro dia:** nutricionista, política e contato.
5. **Verde no PR não é verde no `develop`.** Conferir o job do iOS no commit que será promovido.

## O que falta: fatias 5 a 11

Nenhuma foi começada.

| Ordem sugerida | Fatia | Por que nesta posição | Antes de começar |
|---|---|---|---|
| 1 | **8. O prato fala o dia** | Pequena, só depende da home, completa o 3S e libera a regra do TestFlight | Decisão 3; confirmar se a fala deixa de dizer os macros |
| 2 | **5. Minha conta** | Junta e deixa à mão os controles de privacidade; a 6, a 10 e a 11 dependem dela | Nada: a decisão 1 foi resolvida |
| 3 | **6. Sobre** | Traz política e contato, que bloqueiam a loja | Endereço da política e e-mail |
| 4 | **7. Água** | Pequena; primeira mudança no banco, então pede teste de migração | Decisão 2 |
| 5 | **9. Fim do dia** | Usa a home e a água | 7; decisão 3 |
| 6 | **10. Minha semana** | Só faz sentido com vários dias registrados | 5 |
| 7 | **11. Ver sem calorias** | Precisa esconder números em tudo o que veio antes. Obrigatória para a loja com a meta ligada | 5, 8, 9 e 10 |

**Se a decisão 3 for desligar a voz do app,** a fatia 8 perde o sentido como está. Nesse caso, comece pela 5 e volte ao Pilar 1 para escolher outro momento que surpreenda e rever a regra do TestFlight.

**Caminho curto até a loja:** a home sem meta precisa da 6, que depende da 5. A meta pode chegar depois, com o nutricionista e a 11.

## Registro

- 2026-12-29 — Pilar 5, plano de entrega das fatias 1 a 4. Branch `docs/home-delivery` · [PR #99](https://github.com/crlsribeiro/prato-ios/pull/99). PR `develop → qa`: **não aberto** (aguarda o teste no iPhone, a regra do TestFlight e o OK do dono).
