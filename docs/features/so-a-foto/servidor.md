# Só a foto: servidor

> Entrega 2 de `so-a-foto` · 29/12/2026 · Código em [`server/`](../../../server) · **Ainda não publicado**

## O que ele faz

Recebe a foto do app, pergunta ao Gemini o que há nela e devolve alimentos e gramas. A chave do Gemini fica só na Cloudflare: nunca no app, nunca no GitHub.

1. O app pede um **desafio**: um código aleatório que vale 5 minutos e uma única vez.
2. Na primeira vez, o iPhone prova com o **App Attest** que é um aparelho real com o nosso app. O servidor guarda a chave pública dele.
3. A cada foto, o iPhone assina o desafio e a foto. O servidor confere a assinatura e o contador.
4. O servidor reserva o custo máximo da foto. Se passar do limite do aparelho ou do dia, recusa sem chamar o Gemini.
5. A resposta do Gemini passa pelas regras do contrato. O que for inválido cai fora. Depois, a reserva vira o custo real.

Sem App Attest válido, a resposta é sempre `not_attested`. **Não existe modo de desenvolvimento** que pule essa etapa: no simulador, o app usa o serviço falso dele.

## Rotas

| Rota | Recebe | Devolve |
|---|---|---|
| `POST /v1/challenge` | nada | `{ "challenge": "..." }` |
| `POST /v1/device` | `{ "keyID", "challenge", "attestation" }` | `{ "status": "ok" }` |
| `POST /v1/plate` | o corpo do contrato e os três cabeçalhos abaixo | a resposta do contrato |

Cabeçalhos: `X-Attest-Key` (o `keyID`), `X-Attest-Challenge` e `X-Attest-Assertion`. Tudo em base64 comum.

Para o app (entrega 4):
- **Registro:** `clientDataHash` = SHA-256 dos bytes do texto do desafio, em UTF-8, sem decodificar o base64.
- **Foto:** `clientDataHash` = SHA-256 do texto do desafio seguido dos bytes exatos do corpo enviado.
- Pedir um desafio novo para cada registro e para cada foto, e mandar **uma foto por vez**: o contador só anda para a frente.
- `not_attested` em uma foto: criar uma chave nova, registrar e tentar mais uma vez. Acontece com aparelho parado há 90 dias.
- Guardar o `keyID` no aparelho. Reinstalar o app exige uma chave nova.

## Limites

| Limite | Valor | Onde muda |
|---|---|---|
| Fotos por aparelho por dia | 20 | `DAILY_PHOTOS_PER_DEVICE` |
| Gasto total por dia | US$ 1 | `DAILY_BUDGET_USD` |
| Modelo e preços | Gemini 3.5 Flash-Lite, US$ 0,30 e US$ 2,50 por milhão de tokens | `MODEL`, `INPUT_USD_PER_MILLION_TOKENS`, `OUTPUT_USD_PER_MILLION_TOKENS` |
| Espera pelo Gemini | 15 s | código |
| Tamanho do pedido | 1,5 MB | código |

- Os quatro primeiros ficam em `server/wrangler.jsonc`. **Quem trocar o modelo precisa trocar os preços**, senão o teto fica errado.
- O dia vira à meia-noite UTC: 19h ou 20h em Nova York, 21h em Brasília.
- Toda tentativa aceita conta nas 20, mesmo que o Gemini falhe.
- Se o Gemini demorar demais ou a conexão cair, a reserva inteira continua gasta, porque não dá para saber se houve cobrança.

## Privacidade

- A foto fica só na memória durante o pedido. O servidor não escreve nenhum log, e os da Cloudflare estão desligados na configuração.
- Ficam guardados: desafio (5 minutos), chave pública e contador (apagados após 90 dias sem uso), número de fotos e gasto do dia (apagados no dia seguinte). A limpeza roda de hora em hora.
- O pedido vai ao Gemini com `store: false`. Mesmo assim, o Google [guarda pedidos e respostas por 55 dias](https://aistudio.google.com/docs/usage-policies) para investigar abuso. O texto de privacidade do app precisa dizer isso.

## Tabela de alimentos

O servidor usa por enquanto um exemplo de 6 itens, `server/src/food-table.json`. Quando a tabela do app entrar, troque o caminho em `server/src/food-table.ts` e apague o exemplo. **Só publique depois dessa troca.**

## Rodar no computador

Precisa do Node 22 ou mais novo. Nada disso usa conta, chave ou internet, fora a instalação.

```bash
cd server
```
```bash
npm ci
```
```bash
npm test
```
```bash
npm run dev
```

O último comando abre o servidor em `http://localhost:8787`. Sem um iPhone de verdade, ele só entrega desafios e recusa o resto, como deve ser.

## Passo a passo do dono

Rode os comandos no seu Terminal, um por vez. Nunca cole a chave em conversa, arquivo ou GitHub.

### 1. Conta na Cloudflare
Crie em <https://dash.cloudflare.com/sign-up>. O plano grátis basta.

### 2. Conta paga no Gemini
1. Entre em <https://aistudio.google.com> e crie um projeto só para o Prato.
2. Em **Billing**, ligue o faturamento no modelo **Prepay** (pré-pago) e compre o crédito mínimo, em geral US$ 5.
3. Deixe **auto-reload** (recarga automática) **desligado**.
4. Em **Spend → Monthly spend cap**, defina um teto mensal. Sugestão: US$ 10.
5. Confira se o projeto aparece como pago. Na conta grátis, o Google pode usar as fotos para treinar.
6. Em **API Keys**, crie a chave nesse projeto. Deixe a página aberta para o passo 6.

O bloqueio do Google pode atrasar uns 10 minutos. O limite de US$ 1 por dia do nosso servidor age antes.

### 3. App Attest no site da Apple
1. Abra <https://developer.apple.com/account/resources/identifiers/list>.
2. Clique em `app.carlosribeiro.prato.dev`, marque **App Attest** e salve.
3. Anote o **Team ID**: 10 letras e números, em **Membership details**.

### 4. Entrar na Cloudflare pelo Terminal
```bash
cd ~/iOS-Projetos/prato-ios/server
```
```bash
npm ci
```
```bash
npx wrangler login
```

### 5. Publicar
```bash
npx wrangler deploy
```
Na primeira vez, ele pede um nome para o seu endereço `workers.dev`. No fim, mostra o endereço do servidor: anote. Nesse momento ele ainda recusa tudo, porque faltam o Team ID e a chave.

### 6. Guardar o Team ID e a chave
Cada comando pede o valor. Cole e aperte Enter.
```bash
npx wrangler secret put APPLE_TEAM_ID
```
```bash
npx wrangler secret put PROVIDER_KEY
```

### 7. Conferir
Troque `ENDERECO` pelo endereço do passo 5.
```bash
curl -X POST https://ENDERECO/v1/challenge
```
Deve mostrar `{"challenge":"..."}`.
```bash
curl -X POST https://ENDERECO/v1/plate
```
Deve mostrar `{"error":"not_attested"}`: quem não é o app fica de fora.

No painel da Cloudflare, abra `prato-server` → **Settings → Observability** e confirme que os logs estão desligados.

### Desligar em emergência
```bash
npx wrangler secret delete PROVIDER_KEY
```
O servidor para de chamar o Gemini na hora. Para voltar, repita o segundo comando do passo 6. Se a chave vazou, apague-a também no Google AI Studio: é isso que corta o uso por outra pessoa.

### Trocar a chave
1. Crie a chave nova no Google AI Studio.
2. Rode o comando abaixo e cole a nova.
```bash
npx wrangler secret put PROVIDER_KEY
```
3. Tire uma foto no app para conferir. Só então apague a chave antiga no Google.

### Liberar QA e App Store, mais tarde
Marque App Attest nos outros App IDs e acrescente os apps em `ATTESTED_APPS`, com `"environment": "production"`. Depois, publique de novo.

## Pontos em aberto

1. **Reinstalar o app zera as 20 fotos** daquele aparelho. O teto de US$ 1 por dia continua valendo.
2. Um aparelho verdadeiro mal-intencionado pode reinstalar várias vezes e gastar o US$ 1 do dia, deixando os outros sem o serviço até o dia seguinte.
3. `/v1/challenge` é aberto. Alguém pode gastar a cota grátis da Cloudflare com pedidos. O serviço para, mas não há cobrança.
4. O recibo de fraude da Apple não é guardado nem consultado. A versão do app também não é conferida.

## Conferido na documentação oficial (29/12/2026)

- Apple: [validação no servidor](https://developer.apple.com/documentation/devicecheck/validating-apps-that-connect-to-your-server) e [exemplo oficial](https://developer.apple.com/documentation/devicecheck/attestation-object-validation-guide), usado em um teste.
- Google: [API](https://aistudio.google.com/api-reference/interactions-api/create-interaction), [saída estruturada](https://aistudio.google.com/docs/structured-output), [preços](https://aistudio.google.com/docs/pricing), [cobrança](https://aistudio.google.com/docs/billing).
- Cloudflare: [armazenamento](https://developers.cloudflare.com/durable-objects/api/sqlite-storage-api/), [logs](https://developers.cloudflare.com/workers/observability/logs/workers-logs/), [segredos](https://developers.cloudflare.com/workers/configuration/secrets/), [limites](https://developers.cloudflare.com/workers/platform/limits/).
