# Só a foto — Desenvolvimento

> Slug: `so-a-foto` · Pilar 4 (Desenvolvimento & Qualidade Contínua) · Base: [01-decisao.md](01-decisao.md)

O PR 1 da decisão passou do tamanho combinado e virou dois: **1a** (Core e tabela) e **1b** (app).

## 2026-12-29 — PR 1a (Core e tabela de alimentos)

- **Branch:** `feat/plate-analysis-core`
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
