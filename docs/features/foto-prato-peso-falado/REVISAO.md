# Revisão — foto-prato-peso-falado

Pontos para você validar, por pilar. Marque [x] quando revisar.

## Pilar 1 — PRD (05/12/2026 12:34)
Status: ⚠️ precisa de decisão (resolvida no Pilar 3)
Arquivo: docs/features/foto-prato-peso-falado/01-prd.md · PR #6 mergeado
Revise:
- [ ] Modelo de reconhecimento de comida brasileira no aparelho com iOS 18 ainda não definido. Isso decide se a fatia 1 vira 1a (escolher alimentos por chips) + 1b (foto sugere chips). O Pilar 3 decide; o Pilar 2 já desenha a correção por chips.
- [ ] Premissa: o peso do visor já vem sem o prato (sem tara).
- [ ] Premissa: a fala respeita o modo silencioso, mas fala com fone. Pode enfraquecer o "uau" no restaurante.
- [ ] Margens (±30% só foto, ±15% com peso), faixa de 50 g a 2 kg e tabela TACO são chutes iniciais. Validar a licença e a cobertura da TACO.
- [ ] Sem backend: como medir a North Star (refeições confirmadas por semana)? Afeta o Pilar 5.

## Pilar 2 — Design (05/12/2026 12:51)
Status: ⚠️ precisa de decisão (defaults assumidos no Pilar 3)
Arquivo: docs/features/foto-prato-peso-falado/02-design.md + prototype/ · PR #7 mergeado
Revise:
- [ ] Dividir o peso sem reconhecimento: default assumido = proporção típica por alimento, ajustável com Pouco / Normal / Bastante no chip. Alternativa: partes iguais.
- [ ] Fala x modo silencioso: default assumido = categoria de áudio que respeita o silencioso, mas toca com fone. Precisa testar no aparelho.
- [ ] O app abre direto na Câmera, e não em Hoje.
- [ ] Quais 12 alimentos aparecem de saída na grade (depende da TACO).
- [ ] Faltam cenários no PRD: foto ruim, offline, apagar, ajuste de fala, nota de primeiro uso. O item "light mode" do template de PR vale para um app só escuro?

## Pilar 3 — Arquitetura (05/12/2026 13:09)
Status: ✅ ok (nada bloqueante)
Arquivo: docs/features/foto-prato-peso-falado/03-arquitetura.md · PR #8 mergeado
Decisões: fatia 1a só com chips; 1b com Vision ClassifyImageRequest atrás de flag; Foundation Models com imagem só no iOS 27; TACO 4ª ed. embutida em JSON com citação; SwiftData; HealthKit na fatia 2.
Revise:
- [ ] O iOS não informa se o silencioso está ligado: a dica aparece uma vez, com texto condicional ("Se estiver no silencioso, eu não falo…").
- [ ] Fatores Pouco/Normal/Bastante (0,5 / 1,0 / 1,5) são premissa. Quem monta o conjunto de 50 pratos de referência?
- [ ] VoiceOver: só o anúncio, sem mover o foco para o número (diverge do design).
- [ ] Curadoria dos ~30 alimentos da TACO fica com o Pilar 4. Itens sem TACO (talvez farofa pronta) ficam fora.
- [ ] Para a fatia 2 (ação sua): habilitar a capability HealthKit nos 3 App IDs no portal Apple e publicar uma URL de política de privacidade.

## Pilar 4 — Dev, bloco 1 (domínio, 1a-01 a 1a-04) (05/12/2026 13:49)
Status: ✅ ok · PRs #9, #10, #11, #12 mergeados · 60 testes no Core
Arquivo: docs/features/foto-prato-peso-falado/04-dev.md
Revise:
- [ ] "Macarrão" usa os valores de macarrão à bolonhesa (TACO 542), porque a TACO só tem macarrão cru. Aceita ou tira da grade?
- [ ] Mandioca cozida substituiu Purê nos 12 de acesso rápido (a TACO não tem purê).
- [ ] Porções típicas (30 a 120 g por alimento) são premissa: precisam ser calibradas com pratos reais.
- [ ] Teste de calorias com tolerância de 15% ou 5 kcal. A feijoada ficou fora do catálogo porque a diferença dela passa disso.
- [ ] Débito: SwiftFormat e SwiftLint discordam sobre a vírgula final. Proposta: um PR chore ajustando o .swiftformat.

## Pilar 4 — Dev, bloco 2 (1a-05 a 1a-08) (05/12/2026 14:44)
Status: ✅ ok · PRs #13, #14, #15, #16 mergeados · DesignSystem 42 testes, app 31 testes
Arquivo: docs/features/foto-prato-peso-falado/04-dev.md
Revise:
- [ ] Se o banco em disco não abrir, o app sobe com banco em memória e perde o que for salvo, sem avisar. Prefere travar ou mostrar um erro?
- [ ] O anel em estado de erro usa âmbar (warning) no lugar do "vermelho-neutro" do design.
- [ ] Os textos do DesignSystem vêm do String Catalog do app (o pacote não compila .xcstrings no Linux).
- [ ] O CI do GitHub roda Xcode 16.4, e você usa um Xcode mais novo localmente. Pode esconder diferenças de SDK.
- [ ] Ação sua no App Store Connect: App Privacy como "Dados não coletados".

## Pilar 4 — Dev, bloco 3 (1a-09 a 1a-11) (05/12/2026 15:30)
Status: ✅ ok · PRs #17, #18, #19 mergeados · app 95 testes
Arquivo: docs/features/foto-prato-peso-falado/04-dev.md
Revise:
- [ ] Nomes dos alimentos e traduções em inglês: 18 são proposta do agente.
- [ ] A câmera não tem o corte de 3 s para iniciar. É preciso medir em aparelho se ela abre em menos de 1 s.
- [ ] Pílula "Hoje" e flash foram adiados, e a data "Ontem, 12:47" para fotos antigas ainda é premissa: entram na 1a-14 ou saem?
- [ ] Nenhuma tela foi testada em aparelho, nem com VoiceOver, nem com Dynamic Type grande.
- [ ] Ainda faltam algumas animações do "uau": queda dos macros, voo do peso e transição da foto.

## Pilar 4 — Dev, bloco 4 (1a-12 a 1a-14) (07/12/2026 06:02)
Status: ⚠️ código completo, falta teste em iPhone físico · PRs #20, #21, #22 mergeados · 152 testes no app
Arquivos: 04-dev.md (checklist de aparelho com 11 itens) · screenshots/
Revise:
- [ ] **[BLOQUEANTE para QA]** Rodar o checklist de áudio, VoiceOver e abertura num iPhone físico (seção "Checklist de aparelho físico" do 04-dev.md).
- [ ] A sessão da câmera é compartilhada por um @unchecked Sendable (exigência do Swift 6.1 do CI). Aceita esse débito?
- [ ] Animações do "uau" (foto voando, macros caindo, peso voando) ficaram como débito. Entram antes do TestFlight?
- [ ] Target local PratoUITests (só para as capturas, fora do CI): mantém ou coloca no pipeline?
- [ ] "Desfazer" com 5 s fixos também com VoiceOver, e confirmação de apagar sem a frase do Saúde até a fatia 2.

## Pilar 5 — Entrega (07/12/2026 06:15)
Status: ❌ NÃO PRONTO para QA até o checklist em aparelho · PR #23 mergeado
Arquivo: docs/features/foto-prato-peso-falado/05-entrega.md
Revise:
- [ ] **[BLOQUEANTE]** Rodar o checklist A1–A10 e B1–B3 no iPhone e marcar no 05-entrega.md. Depois disso, dar o OK para abrir o PR develop → qa.
- [ ] A fatia 1a vai sem flag própria: o rollback é expirar o build ou tirar da venda, mais o ajuste "Falar resultado".
- [ ] Métricas medidas no próprio aparelho, com uma tela "Diagnóstico" só em Dev/QA (sem telemetria).
- [ ] Primeira versão só no Brasil, liberação manual. A versão de loja será 1.0.0?
- [ ] Ações suas: App IDs no portal Apple, App Privacy "Dados não coletados", URL de política de privacidade, decidir os PRs #2 a #5 do Dependabot.

