# Só a foto — Desenvolvimento

> Slug: `so-a-foto` · Pilar 4 (Desenvolvimento & Qualidade Contínua) · Base: [01-decisao.md](01-decisao.md)

O PR 1 da decisão passou do tamanho combinado e virou dois: **1a** (Core e tabela) e **1b** (app).

## 2026-12-29 — PR 1a (Core e tabela de alimentos)

- **Branch / PR:** `feat/plate-analysis-core` · PR #100 · CI verde · mergeado (squash)
- **O que foi feito:** a base, sem mudança de tela. Nada disso é usado pelo app ainda.
  - `food-table.json`: 276 alimentos e bebidas, 246 do FNDDS 2021-2023 (USDA) e os 30 da TACO. Fica em `Packages/Core/Sources/Core/Resources/`, e o servidor deve ler o mesmo arquivo.
  - `tools/food-table/`: `selection.csv` diz quais códigos do USDA entram e o nome em cada idioma; `build_food_table.py` busca os valores no arquivo oficial, conferido por SHA-256, e gera a tabela. O arquivo bruto fica fora do repositório.
  - `PlateAnalysis.decode`: lê e valida a resposta do contrato, versão 1.
  - `AnalyzedPlate`: total com faixa, porção, troca, tirar, devolver e incluir alimento.
  - `PlateAnalyzing`: a porta que o serviço falso (1b) e o cliente de rede (PR 4) cumprem.
  - `MealRecord`: monta a refeição a partir da análise; cada item leva nome, valores por 100 g e origem.
- **Regras que a decisão não detalhava:**
  - Item impossível recusa a resposta inteira. Tirar só ele mostraria menos calorias do que o prato tem. Alternativa ruim só some.
  - Certeza desconhecida vale `low`. Campo novo é ignorado.
  - Alimento da tabela usa o nome da tabela, no idioma do app.
  - `foodID` que o app ainda não conhece só é aceito se vier com `per100g`.
  - A faixa é sempre a soma dos `low` e dos `high`, qualquer que seja a porção escolhida.
  - Trocar por uma alternativa encerra a dúvida, mantém a porção e pode ser desfeito.
  - Alimento incluído à mão usa a porção padrão do USDA ou da TACO, com metade e uma vez e meia como limites.
  - Bebida pode ter mais calorias que os macros, porque o contrato não informa o álcool. Na tabela, o álcool vem do USDA (`alcoholPer100g`).
- **Testes:** `FoodTableTests` (ids e nomes únicos, dois idiomas, calorias e macros, valores oficiais), `PlateAnalysisDecodingTests` (contrato, limites, erros) e `AnalyzedPlateTests` (conta, faixa e correções).
- **Resultado:** Core com 218 testes em 33 suítes, todos passando; `swiftlint --strict` sem violações.
- **Desvios:** o PR 1 foi dividido em dois. As calorias da tabela seguem os fatores do USDA para cada alimento, por isso a folga do teste é de 20%, ou 8 kcal nos vegetais.
- **Débitos criados:** nenhum.
- **Pendências:** PR 1b (`SchemaV3`, serviço falso, foto de envio e flag).

## 2026-12-29 — PR 1b (app: dados, foto de envio, serviço falso e flag)

- **Branch / PR:** `feat/plate-analysis-app` · PR #103 · mergeado (squash)
- **CI:** o job "iOS build and tests" do PR caiu porque o GitHub não entregou uma máquina ("not acquired by Runner"), e o PR entrou assim. O CI do `develop` com o mesmo código (`f27ae13`) passou logo depois.
- **O que foi feito:** ainda sem mudança de tela.
  - `SchemaV3`: cada alimento da refeição ganha nome, valores por 100 g e origem, todos opcionais. A migração é leve, e as refeições antigas ficam iguais, com ou sem peso.
  - `UploadPhotoMaker`: foto com até 1.024 px no lado maior, JPEG 0,7, redesenhada só com os pixels. Nunca vai para o disco.
  - `FakePlateAnalyzer`: respostas prontas para comida, bebida, várias, incerto, sem comida, foto ruim e cada erro, com demora configurável. Passam pelo mesmo leitor das respostas reais.
  - `PlateAnalyzerFactory`: devolve o serviço falso só no Dev com a flag ligada. Em QA e Prod devolve `nil` até o PR 4.
  - Leitor da resposta: o tipo (comida ou bebida) de um item da tabela vem da tabela, como no servidor.
  - `FF_PHOTO_ANALYSIS`: Dev `YES`, QA e Prod `NO`. Nada lê a flag ainda.
- **O serviço falso não chega à loja:** o arquivo inteiro está em `#if DEBUG`, e QA e Prod são builds de release. Um teste confere as duas coisas, e o build Prod local não tem o código.
- **Testes (critério coberto):**
  - `SchemaMigrationTests`: bancos V1 e V2 em disco abrem na V3, com peso, sem peso e com o estado do Apple Saúde.
  - `SwiftDataMealRepositoryTests`: nome, valores e origem são salvos e lidos.
  - `UploadPhotoMakerTests`: tamanho e ausência de local, data e aparelho, nos campos e nos bytes.
  - `FakePlateAnalyzerTests` e `PlateAnalyzerFactoryTests`: cada resposta, cada erro, demora, cancelamento e ambientes.
  - `FeatureFlagsTests` e `SigningConfigurationTests`: a flag em cada ambiente.
- **Resultado:** testes do app no simulador iOS 26.5: 715 passaram, 5 pulados (já eram), nenhum falhou. Build Prod sem erros. `swiftlint --strict` sem violações.
- **Desvios:** nenhum na decisão. `HomeMotionTests` caiu uma vez no CI porque esperava 1,2 s fixos pela animação; agora espera a chegada da refeição, até 10 s.
- **Débitos criados:** nenhum.
- **Pendências para o PR 3:**
  - Chamar `UploadPhotoMaker` na câmera e levar o resultado até a tela; hoje a foto original é descartada depois da miniatura.
  - Mostrar `item.name` na home e no Apple Saúde: `foodNames` só conhece os 30 alimentos antigos.
  - A frase "Photos stay on your iPhone" do pedido da câmera muda no PR 4, com os textos de privacidade.

## 2026-12-29 — PR 3a (regras da tela da foto)

- **Branch / PR:** `feat/photo-rules` · PR #104 · CI verde · mergeado (squash)
- **O que foi feito:** as regras do PR 3, ainda sem tela. O PR 3 passaria do tamanho combinado e virou dois: **3a** (regras) e **3b** (telas).
  - `PhotoSender`: a única porta que chama `PlateAnalyzing`. Sem a permissão, nenhuma foto sai. A permissão é lida a cada envio.
  - `PhotoPlateViewModel`: permissão, espera (textos em 0, 4 e 8 s, erro aos 20 s), resultado, correções, voz e Confirmar.
  - `PlateAnalyzing.isExample`: o serviço falso responde `true`. Um exemplo confirmado não vira refeição, então não chega ao diário nem ao Apple Saúde. Um cliente de verdade não precisa declarar nada.
  - A câmera entrega também a foto de até 1.024 px, só na memória e só com a flag.
  - Home e Apple Saúde usam o nome guardado com a refeição. As antigas continuam pela lista de 30.
- **Testes (critério coberto):**
  - `PhotoSenderTests`: sem permissão nada é enviado, retirar a permissão vale na hora, cada erro tem o seu cartão, e só o cliente de rede do PR #105, atrás dela, fala com o servidor.
  - `PhotoPlateWaitTests`: permitir, recusar, textos por tempo, demora, cancelar, sem internet.
  - `PhotoPlateResultTests`: dúvida primeiro, correções sem novo envio, salvar com nomes e sem peso, exemplo que não grava, voz e VoiceOver.
  - `CameraViewModelTests`, `HomeContentTests`, `HealthSyncCoordinatorTests`, `MealRecordTests`, `AnalyzedPlateTests` e `SpokenTextTests`: casos novos.
- **Resultado:** 793 testes do app e 223 do Core, já com o PR #105, todos passando no simulador iOS 26.5. `swiftlint --strict` sem violações.
- **Desvios:**
  - Aos 4 s o texto é "Procurando cada comida e bebida…". "Calculando as calorias…" não seria verdade: a conta é feita no iPhone depois da resposta.
  - `daily_budget` mostra "Não consegui analisar agora", porque quem esgotou o limite não foi a pessoa.
- **Débitos criados:** nenhum.
- **Pendências:** PR 3b (telas, Ajustes e textos sem peso).

## 2026-12-29 — PR 3b (telas da foto)

- **Branch / PR:** `feat/photo-screens` · PR #106
- **O que foi feito:** com `photoAnalysis` ligada, o caminho é câmera → permissão (só antes do primeiro envio) → analisando → resultado → Confirmar → a foto voa até o anel. Com a flag desligada, tudo continua como antes.
  - `PhotoPlateScreen`: a foto fica sempre no topo. Grande enquanto analisa, com o arco girando; pequena no resultado, com o arco fechado, o número rolando e os alimentos entrando um a um.
  - Resultado: "Cerca de X kcal", a faixa embaixo, a dúvida primeiro com as alternativas à vista. Tocar no nome abre as opções e "Tirar".
  - "Faltou algo" e "Escolher da lista" abrem a mesma lista de 276 itens, com busca.
  - Um cartão só para as sete falhas, com uma saída principal e uma secundária.
  - Ajustes: "Enviar fotos para análise" dá e retira a permissão, com o mesmo texto do pedido.
  - Textos sem peso: dica da câmera, câmera negada, "Sobre os valores" e Diagnóstico.
  - Textos que ficariam falsos com o envio: "A foto fica só no seu iPhone" agora só aparece com a flag desligada, e o rodapé do Diagnóstico diz que os contadores não são enviados. O README não fala mais em balança nem em IA no aparelho.
  - **Exemplo:** enquanto a resposta vier do serviço falso, a tela avisa "Exemplo: esta não é a sua comida." e explica que Confirmar não guarda nada. Confirmar volta à home. O aviso some com o serviço de verdade.
- **Para ver cada estado no simulador (só Dev):** argumento `-fakePlate` com `drink`, `uncertain`, `notFood`, `unclear`, `offline`, `down` ou `dayLimit`.
- **Testes (critério coberto):**
  - `PhotoRouteTests`: a flag troca a tela, o exemplo volta à home sem refeição e sem "Desfazer", a refeição confirmada vai para o seu dia, sair da conta no meio da espera não deixa nada.
  - `PhotoWiringTests`: flag desligada, saídas de cada falha, texto da permissão, nenhum texto com peso, balança ou gramas, nos dois idiomas.
  - `FoodSearchTests`: ordem, acentos, ordem das palavras e nada encontrado.
  - `MainFlowScreenshots` (só local): cada estado, em pt-BR.
- **Resultado:** 806 testes do app, 223 do Core e 96 do DesignSystem, todos passando no simulador iOS 26.5. Build Prod sem erros. `swiftlint --strict` sem violações. Cada estado visto no iPhone 17 e no SE; o resultado também em AX5. Não testado: iPhone de verdade, câmera, VoiceOver com voz ligada, Reduzir Movimento e envio real.
- **Desvios:**
  - "Escolher da lista" usa a lista de 276 itens com busca, e não a grade de 30 alimentos, que não pode mais aparecer.
  - O texto da permissão não tem o link "Política de privacidade": ainda não existe um endereço publicado.
- **Débitos criados:** nenhum.
- **Pendências:** ligar o serviço de verdade (PR 4 e publicação do servidor) e repetir o caminho em um iPhone com a câmera.

## 2027-01-01 — Correção: o resultado passava por baixo do relógio

- **Branch / PR:** `fix/photo-status-bar` · PR #107 · CI verde · mergeado (squash)
- **O que foi feito:** ao rolar o resultado da foto, o conteúdo some em um degradê de 12 pt logo abaixo da barra de status. Nada é lido atrás do relógio.
- **Arquivos:** `App/Sources/Features/Photo/{StatusBarCover (novo), PhotoPlateScreen}.swift`.
- **Testes:** `StatusBarCoverTests` (regressão) desenha uma tela rolada e mede a cor atrás do relógio e abaixo dele. Falha sem a correção.
- **Visto no simulador:** iPhone 17, iOS 26.5, resultado parado e rolado. Não testado em iPhone de verdade.
- **Desvios, débitos e pendências:** nenhum.

## 2027-01-01 — Ajustes: o texto da foto foi para Sobre

- Com `home` ligada, o texto completo do envio (Google, até 55 dias) fica em "Sobre". Em Ajustes, a permissão tem um rodapé curto que aponta para lá. O pedido antes do primeiro envio não mudou. Detalhes no [04-dev.md da conta](../home-conta-sobre/04-dev.md).

## 2027-01-02 — Servidor com o Gemini 3.8 Flash

- **Branch:** `feat/server-stronger-model`
- **O que foi feito:** o servidor usa `gemini-3.8-flash` no lugar de `gemini-3.5-flash-lite`. O nível de raciocínio virou configuração (`THINKING_LEVEL`), porque este modelo recusa `minimal`. Os preços mudaram junto. O teto de US$ 1 por dia é o mesmo.
- **Testes:** configuração publicada e pedido enviado ao Gemini. 69 testes do servidor passando.
- **Não testado:** Gemini real, acerto e tempo de resposta.
