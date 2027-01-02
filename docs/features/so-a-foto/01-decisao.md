# Só a foto: decisão

> Slug: `so-a-foto` · 29/12/2026 · Junta as posições de produto, design e arquitetura.

**Em uma frase:** a pessoa fotografa, o Prato mostra as calorias e ela confirma. Sem peso e sem escolher alimentos.

## Já decidido pelo dono
- Reconhecer comida e bebida só pela foto, com serviço na internet.
- Tirar o peso da comida. O peso do corpo continua no questionário.
- Terminar o mais rápido possível.

## Decisões do debate
| Ponto | Decisão | Por quê |
|---|---|---|
| Caminho | Obturador → analisando → resultado → **Confirmar** | A foto erra e ainda não há como editar uma refeição salva. O voo da foto e o "Desfazer" já partem do Confirmar |
| Número | "Cerca de 640 kcal" grande e a faixa pequena embaixo | Simples de ler, sem esconder a incerteza. Nenhum "±30%": nunca foi medido |
| Origem do número | O serviço diz alimento e gramas; uma tabela local dá os nutrientes. Fora da tabela, valor estimado e marcado | O serviço não inventa a nutrição do que está na tabela |
| Gramas | Só por dentro. **O app nunca mostra nem pede gramas da comida** | Pedido do dono |
| Porção | Pouco · Normal · Bastante = `low` · `mid` · `high` do item | Corrige em um toque, sem novo envio |
| Alternativas | Até 2 por item, com os valores já na resposta. À vista quando a certeza é baixa | Troca em um toque |
| Falhas | Um cartão só. "Escolher da lista" aparece apenas como saída de emergência | Reaproveita a tela que existe |
| Sem internet | Avisa, mantém a foto na tela e tenta de novo com um toque | Sem fila por enquanto |
| Permissão | Uma tela antes do primeiro envio, com o nome da empresa. Dá para desligar em Ajustes | App Store 5.1.2(i) |
| Servidor | Pasta `server/`, neste repositório. A chave nunca entra no app nem no Git | O repositório é público |
| Refeições antigas | Continuam iguais, inclusive as com peso | Nada se perde |
| Flag | `FF_PHOTO_ANALYSIS`: Dev `YES`, QA e Prod `NO`. Ligada, substitui `plateRecognition`, `skipWeight` e `scaleScan` | Dá para voltar atrás |

## Contrato, versão 1
`POST /v1/plate`, com os cabeçalhos do App Attest. Corpo:
```json
{ "locale": "en-US", "image": "<JPEG em base64>" }
```
Resposta:
```json
{ "status": "ok", "tableVersion": "1",
  "items": [
    { "foodID": "cheeseburger", "name": "Cheeseburger", "kind": "food",
      "grams": { "low": 170, "mid": 220, "high": 290 },
      "certainty": "high", "per100g": null,
      "alternatives": [
        { "foodID": null, "name": "Veggie burger",
          "grams": { "low": 150, "mid": 200, "high": 260 },
          "per100g": { "kcal": 180, "protein": 11, "carbs": 18, "fat": 7 } } ] } ] }
```
- `status`: `ok`, `not_food` ou `unclear`. Nos dois últimos, `items` vem vazio.
- `kind`: `food` ou `drink`. `certainty`: `high`, `medium` ou `low`.
- `per100g` é obrigatório quando `foodID` é nulo e nulo quando `foodID` existe.
- Vale sempre: `0 < low ≤ mid ≤ high ≤ 5000`; até 12 itens; `kcal ≤ 900` por 100 g e coerente com os macros.
- Erros, `{ "error": "..." }`: `bad_image` 400, `not_attested` 401, `device_limit` 429, `daily_budget` 503, `provider_failed` 502, `timeout` 504.
- Foto: lado maior de 1.024 px, JPEG 0,7, refeita sem localização, data nem modelo do aparelho.
- Tempo: 15 s no servidor e 20 s no app. Repetir só com toque.

## Alimentos
Um arquivo só, `food-table.json`, usado pelo app e pelo servidor: cerca de 250 alimentos e bebidas do FNDDS (USDA, domínio público) mais os 30 da TACO, com `id` estável, nome em pt-BR e en, e valores por 100 g. Um script no repositório gera o arquivo a partir da fonte oficial, para os números poderem ser conferidos.

## Servidor
Cloudflare Workers. Serviço: Gemini 3.8 Flash, só em conta paga; o modelo é configuração. Começou como 3.5 Flash-Lite e mudou em 02/01/2027, porque o dono preferiu começar com um modelo mais forte. O acerto dos dois com fotos reais ainda não foi medido. Limites: 20 fotos por aparelho por dia e US$ 1 por dia no total, também configuráveis. Foto só na memória, sem log de conteúdo. Sem App Attest funcionando, não se publica.

## Entregas
| PR | Conteúdo | Depende de |
|---|---|---|
| 1 | Core: tipos do contrato, tabela, conta, `SchemaV3`, flag, porta e serviço falso | — |
| 2 | `server/`: contrato, limites, App Attest, testes com provedor falso | — |
| 3 | Telas: analisando, resultado sem peso, correção, permissão, falhas | 1 |
| 4 | Cliente de rede, App Attest no app, manifesto e textos de privacidade | 1, 2 |

O código do peso só é apagado depois que a flag estiver aprovada. Com ela ligada, nada de peso aparece.

## Acerto antes de lançar
30 fotos reais: redes que publicam calorias, produtos com rótulo, bebidas, pratos brasileiros e 5 que não são comida. As fotos ficam fora do repositório. Limites iniciais, a rever: alimento principal certo em 85%; erro do meio até 30%; valor real dentro da faixa em 80%; as 5 sem comida recusadas.

## Riscos
1. **Os gramas são um palpite.** Óleo, molho e recheio não aparecem na foto. A faixa e a correção reduzem o problema, não resolvem.
2. **Confirmar por reflexo** e guardar um erro.
3. **Custo**, porque o app funciona sem conta: por isso os limites no servidor.
