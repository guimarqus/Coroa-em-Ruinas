# Changelog

## Fase 0 — 2026-12-28
- Auditoria de ambiente e das skills; Godot 4.7.2-stable fixada e validada headless.
- Projeto Godot criado (`game/`) com tela inicial placeholder e preset Web.
- Documentação essencial e ADRs 0001/0002; repositório Git iniciado.
- Build Web mínima gerada e verificada localmente (detalhes em RELATORIO_FASE_0.md).
- Aguardando aprovação do gate para a Fase 1 (protótipo). Nenhum gameplay ainda.

## Fase 0 — correção do gate (auditoria independente A01–A13) — 2026-12-28
- Orientação handheld corrigida para enum inteiro (Landscape=0) e UID da cena principal tornado válido, validados na Godot 4.7.2.
- Tela inicial exibe estado fiel do gate e versão real da engine.
- iPhone XR fixado como aparelho de referência; metas numéricas das Fases 1–2 e protocolo de medição em TEST_PLAN.
- Decisões D1–D12 consolidadas; ADR-0003/0004/0005; backlog com estimativas; docs LORE/GAMEPLAY_SYSTEMS/PUZZLE_DESIGN/PERFORMANCE preenchidos.
- Direção artística do documento do usuário incorporada; auditoria das skills registrada; licenças atualizadas.
- Build Web reexportada e entregue em ZIP separado com manifesto SHA-256; bundle Git restaurável testado.
- Fase 1 continua NÃO autorizada: aguarda aprovação explícita do usuário.

## Fase 1 — Protótipo jogável + iteração estética — 2026-12-28
- Arena da floresta, peças madeira/pedra com física, Mago do Gelo (Congelar 6 s/cooldown 12 s/escorregadio), vitória altura+estabilidade 3 s, derrota/reinício, controles desktop/toque, HUD e menu; testes headless 16/16.
- Playtest do usuário: física aprovada, estética reprovada → iteração visual completa (fundo, peças, mago, HUD, menu) sem mudar física/regras. Relatório: `RELATORIO_FASE_1.md`.

## Fase 2 — Prova técnica de multiplayer — 2026-12-28
- Servidor autoritativo headless WebSocket (JSON sobre `WebSocketPeer`, ADR-0006), sala por código (1 sala/processo), 2 jogadores em turnos alternados na mesma estrutura, Congelar do jogador fora da vez, desconexão com transferência de vez e reconexão ao mesmo slot.
- Menu Solo/Criar sala/Entrar com código; arena com indicador sala/vez/RTT; réplicas interpoladas a partir de snapshots de 20 Hz.
- Testes reais em rede local: 13/13 sessões (10 curtas, 10 peças, desconexão/reconexão, +150 ms artificial), divergência 0,0 px após assentamento, RTT ~16,5–17,4 ms localhost, CPU média do servidor 2,81% de 1 núcleo, RSS ~123 MB. Regressão solo 16/16; export Web atualizado.
- Pendentes: partida LAN PC×iPhone XR com 2 pessoas, playtest com 5 pessoas, gate da Fase 3. Relatório: `RELATORIO_FASE_2.md`.
