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

- **Branch / PR:** `feat/plate-analysis-app` · PR #103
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

## 2026-12-29 — PR 4 (app ligado ao servidor)

- **Branch:** `feat/plate-remote-analyzer`
- **O que foi feito:**
  - `RemotePlateAnalyzer`: desafio, registro pelo App Attest, assinatura, envio e erros do contrato. Uma foto por vez, 20 s no total. Só um `not_attested` faz a foto sair de novo, uma vez.
  - `PlateServer`: só HTTPS, sem cache, sem cookies e sem seguir redirecionamento. O sistema não consegue repetir o envio sozinho.
  - `AppAttesting` e `DeviceKeyStoring`: portas do App Attest e do Keychain (item próprio, separado da conta).
  - `PlateAnalyzerFactory`: serviço real só com `PLATE_SERVER_HOST` preenchido e App Attest disponível. Sem isso, exemplos no Dev e nada em QA e Prod.
  - `PlateAnalyzing.isExample`: diz se a resposta é de exemplo. As telas usam isso para avisar e não gravar.
  - Pedido da câmera sem as promessas antigas, e manifesto de privacidade com a foto e a chave do aparelho.
  - Tabela: 13 nomes da TACO mais claros, porque o serviço só vê o nome. Os `id` e os valores não mudaram.
  - Servidor: aceita os dois nomes que a Apple documenta para o ambiente de testes (`appattestdevelop` e `appattestsandbox`).
- **Testes:** `RemotePlateAnalyzerTests` (servidor simulado), `PlateServerTests` e `server/test/server.test.ts` (o mesmo pedido, byte a byte, nos dois lados), `PlateAnalyzerFactoryTests`, `DeviceKeyStoreTests`, `InfoPlistTests`, `SigningConfigurationTests`.
- **Desvios:** sem entitlement do App Attest por padrão. A Apple diz que o app de desenvolvimento usa os servidores de teste sem ele, e com ele o app pararia de instalar em quem não ligou o recurso.
- **Pendências:** testar em um iPhone com o servidor publicado; os textos de `Localizable.xcstrings` que falam da foto só no iPhone mudam com as telas.
