# Revisão: salvar-apple-saude (fatia 2)

## Pilar 1 — PRD (2026-12-10)
Status: ✅ ok (PR #24 mergeado)
Arquivo: docs/features/salvar-apple-saude/01-prd.md
Revise:
- [ ] Premissa: no primeiro salvamento, o "Desfazer" só começa a contar quando o pedido de permissão do sistema fecha.
- [ ] Decisão: fatia 2c (completar a semana quando o Saúde é religado) vem antes da 2b (status em Ajustes), para passar em Surpreende.
- [ ] Premissa: coração "No Apple Saúde" só nas 3 primeiras gravações; sem ícone de sincronização por refeição na lista.
- [ ] Ação sua: habilitar a capability HealthKit nos 3 App IDs e publicar a URL de política de privacidade (antes do TestFlight com a flag ligada).
- [ ] Metas iniciais chutadas: ≥ 99% das refeições no Saúde em até 24 h; ≥ 60% aceitam a permissão.

## Pilar 2 — Design (2026-12-10)
Status: ✅ ok (PR #25 mergeado)
Arquivo: docs/features/salvar-apple-saude/02-design.md (+ prototype/, preview "Primeiro salvamento (navegável)")
Revise:
- [ ] Premissa validada: o "Desfazer" só conta com o toast visível e o app ativo (depois que o pedido do sistema fecha).
- [ ] Autorização parcial: gravar só os tipos liberados e mostrar "Ligado em parte" (confirmar em aparelho).
- [ ] Sem tela própria de pré-permissão (variante A); cartão (B) só se o aceite ficar abaixo de 40%.
- [ ] Novo token `healthHeart` rosa (0xFF375F) para o coração; alternativa seria o verde-limão da marca.
- [ ] Com VoiceOver: "Desfazer" de 10 s e toasts sem sumir sozinhos.

## Pilar 3 — Arquitetura (2026-12-10)
Status: ✅ ok (PR #26 mergeado)
Arquivo: docs/features/salvar-apple-saude/03-arquitetura.md
Revise:
- [ ] RN10 muda: em vez de "apagar antes de regravar", o Saúde substitui pela versão mais nova (identificador de sincronização). Se o teste em aparelho mostrar duplicata, volta o apagar e regravar.
- [ ] Refeições salvas antes desta fatia nunca vão para o Saúde, nem no primeiro "Permitir" (mudar custa uma linha).
- [ ] As duas chaves de uso (gravar e ler) entram no Info.plist; se apagar exigir leitura (plano B), o pedido do sistema fica maior.
- [ ] Ação sua: HealthKit nos 3 App IDs e URL de política de privacidade publicada (sem isso, nada de aparelho com perfil de distribuição nem TestFlight com a flag ligada).
- [ ] Avisos do Saúde são fases do aviso de salvar, não erros de tela.
