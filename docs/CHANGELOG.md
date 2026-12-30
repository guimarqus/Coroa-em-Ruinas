# Changelog

## Puzzles MP08–MP11 (lote de variedade) — 2026-12-30
- Versão `0.6.3-puzzles-mp08-mp11`. Quatro tipos novos na seleção anti-repetição (12 tipos), solo + rede autoritativa, marco de 40% e +300/+500 intactos: MP08 Jardim Encantado (grade de canais/comportas, estoque limitado; consumo = demandas das plantas regadas uma vez + canais abertos com água, abrir tudo estoura; recarga elemental), MP09 Labirinto Arcano (BFS posição+inventário, parede não consome movimento; recompensa nova Visão do futuro — revela as 3 próximas peças da fila no HUD/snapshot até serem usadas, sem alterar a fila), MP10 Runas Amaldiçoadas (lights-out 3×3, selecionar mostra a prévia da cruz e tocar de novo confirma; +300) e MP11 Peça Intrusa (3 rodadas, 5 famílias de regras, intrusa única; erro explica a regra e avança a rodada sem perder acertos; +300). Sigilos (seed/solução/regra atual) fora do estado público, testados.
- Validação final (ambiente do agente, headless/Xvfb — não é aparelho real nem navegador): import 2 passadas exit 0 sem `ERROR`; `--check-only` nos 68 scripts exit 0 sem erro de parse (4 avisos conhecidos de recursos no exit); suíte de puzzles **227/227** na 1ª execução (flaky temporal pré-existente do MP06 não apareceu); harness solo **95/95**, 0 `SCRIPT ERROR`; draw calls 79,0 (vazia) / 110,6 (estresse) vs. baseline 79/~111; export Web exit 0 + HTTP local 200 em HTML/JS/WASM/PCK via curl (`index.pck` 1.960.744 B, `index.wasm` 39.514.754 B); screenshots desktop dos 4 tipos conferidas visualmente. Detalhes: `docs/evidencias/43-puzzles-mp08-mp11.md`. Gate da Fase 4 continua aguardando o proprietário; próxima entrega MP12–MP15.

## MP06 Reflexo Arcano — 2026-12-30
- Versão `0.6.2-puzzles-mp06`. MP06 integrado à seleção anti-repetição (8 tipos): preparar o marcador oscilante e conjurar na zona ◇ aceitável/◆ perfeita (glifo+rótulo), 3 acertos em até 9 tentativas, velocidade sobe a cada acerto. Julgamento temporal só pelo relógio da simulação/servidor com tolerância fixa limitada de 75 ms (ADR-0009): payload do cliente nunca é lido, e mirar o centro continua acerto com 0/150/300 ms de atraso artificial em teste — por isso entra na seleção multiplayer. Solo mais lento; modo acessível ("reduzir efeitos") com período maior, zonas maiores e tentativas sem limite; fechar o painel solo pausa a rodada sem consumir tentativa. Recompensa Tempo Arcano: queda lenta por 20 s controlada pela simulação/servidor +300 pontos, uma vez. Evidência 42.

## MP05 Fechadura dos Cristais — 2026-12-30
- Versão `0.6.1-puzzles-mp05`. MP05 integrado à seleção anti-repetição (7 tipos): deduzir combinação secreta de 3 cristais entre 4 símbolos sem repetição, até 8 palpites, feedback de exatos/fora de lugar sem revelar quais (contagem por multiconjunto, duplicatas testadas nos parâmetros de dificuldade). Segredo vive só na sessão da simulação/servidor — estado público/snapshot traz palpite, histórico e contagens, nunca segredo nem seed (teste varre o JSON público); seed de puzzle agora tem entropia do processo, não o relógio da partida. Solo pausa sem limite; rede não modal com prazo do servidor de 120 s, ações idempotentes e recompensa uma vez (baú bônus +300). Recomeçar limpa só o palpite em edição; esgotar tentativas encerra sem prêmio e sem bloquear a campanha.
- Validação (ambiente do agente, headless/Xvfb — não é aparelho real): puzzles 101/101 (seeds 0–99, duplicatas, limite, concorrência, expiração, solo e rede com 4 peers), solo 95/95, import/check-only sem `SCRIPT ERROR`, draw calls 79/107 sem regressão, export Web + HTTP local 200 (`index.pck` 1.880.920 B), screenshots solo e rede conferidas. Detalhes: `docs/evidencias/41-puzzle-mp05-fechadura.md`. Gate da Fase 4 continua aguardando o proprietário; próximo pacote é o MP06 (decisão de justiça em rede/acessibilidade antes de sortear online).

## Expansão de puzzles P1/P2 — 2026-12-30
- Versão `0.6.0-puzzles-expansao`. Commit do proprietário/Codex `7db20ba` entregou a base modular de puzzles (`PuzzleRegistry`/`PuzzleRun` autoritativa, seleção anti-repetição, painel solo com pausa e rede não modal) e os minipuzzles P1 MP01 Circuito de Runas, MP02 Balança dos Ancestrais e MP03 Encaixe da Coroa, integrados ao marco de 40% sem alterar +300/+500 nem a fórmula de pontuação.
- Auditoria do commit e continuação (`bd578e4`): MP04 Alquimia Elemental e MP07 Espelhos da Lua (sessões puras, vistas, definições, solo + multiplayer autoritativo com deadline do servidor e recompensa idempotente); correções de concorrência de revisão (ações simultâneas serializadas), painel cabendo nos 720 px lógicos nos dois layouts, prévia de arraste do Encaixe e roteiro party-3.
- Validação (ambiente do agente, headless/Xvfb — não é aparelho real): puzzles 80/80, solo 95/95, import/check-only sem `SCRIPT ERROR`, draw calls 79/101 sem regressão, screenshots dos cinco tipos conferidas. Suíte fase3 deu 7/8 numa execução (party-3 intermitente, sessão isolada verde). Detalhes: `docs/evidencias/40-puzzles-expansao-p1-p2.md`; matriz e próximos pacotes em `docs/PLANO_EXPANSAO_PUZZLES.md` §0. Gate da Fase 4 continua aguardando o proprietário.

## Correções pós-auditoria (P1-1 a P1-4) — 2026-12-29
- Versão `0.5.2-pos-auditoria` (bump de patch sobre `0.5.1-revisao-visual`), sem conteúdo novo e sem iniciar a Fase 4. Fecha os 4 achados P1 da auditoria de código de 2026-12-29 (`docs/AUDITORIA_CODIGO_2026-12-29.md`, seção de fechamento): validação de tipos de entrada externa (`SafeConvert`, nunca `SCRIPT ERROR` por tipo errado), limites do servidor (teto de conexões, timeouts, rate-limit de todas as mensagens, anti-força-bruta de código), suíte de rede determinística (divergência medida após assentamento, ≤0,5 px) e decomposição da arena (`ForestArena` 1.863→886 linhas: simulação/efeitos/vistas/HUD presenter separados, regras inalteradas).
- Consolidação: um único `AGENTS.md` na raiz; handoff do Codex aposentado em `docs/historico/`; ADR-0008 registra o protocolo multiplayer da Fase 3 (ADR-0006 sucedido).
- Validação final (ambiente do agente, headless/Xvfb — não é aparelho/navegador real): import 2ª passada 0 ERROR, `--check-only` 40/40, harness solo 95/95, suíte de rede fase3 8/8 com 0 `SCRIPT ERROR` no servidor e divergência assentada máx. 0,100 px, draw calls 79/111 sem regressão, export Web + HTTP local 200 (`index.pck` 1.816.284 B). Pendências P2/P3 listadas na auditoria; gate da Fase 4 continua aguardando o proprietário (iPhone XR, LAN com pessoas, playtest 5 pessoas, D5/D9/D10).

## Revisão visual da experiência de Fase 1 — 2026-12-29
- Versão `0.5.1-revisao-visual` sobre o MVP existente: HUD de arena índigo/dourado, peça ativa distinta da próxima, progresso de estabilidade em segundos, alvos de toque maiores, foco visível e glifos de menu corrigidos.
- Mundo solo fixo 1280×720 com letterbox no resize (ADR-0007), sem alteração de regras/física. Fonte Noto com símbolos para evitar glifos ausentes no Web; exportação jogada no Chromium local com capturas reais. Regressão solo 70/70; detalhes em `RELATORIO_REVISAO_VISUAL_FASE_1.md`. Validação no iPhone XR e playtest externos pendentes.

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

## Fase 3 — Etapa A: performance + coesão visual v4 — 2026-12-28
- Feedback do usuário no iPhone XR (lag inviável; sprites v3 destoantes) registrado em `docs/evidencias/20-feedback-usuario-fase3-etapa-a.md`; Fase 3 autorizada com Etapa A antes do conteúdo do MVP.
- Performance medida antes/depois no ambiente (Xvfb/llvmpipe, não é aparelho): draw calls 632→77 (arena vazia) e 988→104 (estresse), frame médio 86→27 ms e 93→32 ms, pck 1.253.344→712.952 bytes. Fundo assado em 1 sprite, peças/pedestal/fantasma/mago em cache sem redesenho por frame, HUD com cache e atualização a 10 Hz, qualidade Baixa/Alta persistida (padrão Baixa) e contador de FPS ligável (menu/F3).
- Arte v4 original gerada por IA a partir do conceito: fundo da floresta, 4 magos como sprites coerentes (Gelo em cena; tela de seleção no menu), texturas madeira/pedra/gelo/pergaminho para peças/pedestal/UI. Assets CC0 da v3 removidos. Relatório: `RELATORIO_FASE_3_ETAPA_A.md`.
- Pendentes: FPS real no iPhone XR/Safari (contador incluído), aprovação estética v4, conteúdo do MVP (etapa seguinte).

## Fase 3 — Etapa B: MVP solo — 2026-12-28
- Loop solo completo: menu (jogar/mapa/seleção/configurações/créditos/multiplayer), seleção funcional dos 4 magos salva, 3 fases da Floresta dos Cogumelos Rebeldes (Clareira 300 px/560; Bosque Elástico 360/480 com cogumelo elástico; Vento na Copa 420/440 com vento leve), pontuação com estrelas/recordes, progressão sequencial, save JSON versionado com validação/corrupção, telas de vitória/derrota com próximos passos e mapa da floresta. Regras no GDD §14.
- Puzzles modulares (Resource + painel reutilizável): memória de runas durante a fase (marco de 40% da altura, construção pausada no solo, recompensa = recarregar habilidade + 300 pts) e ordem da floresta entre fases (+500 pts na próxima fase), runas por forma+ícone+nome.
- 4 magos jogáveis via intenção genérica com id do mago: Fogo Explosão Controlada (14 s), Gelo Congelar (12 s), Natureza Raízes Ligantes (16 s), Arcano Teleporte de Retorno (20 s), cada um com contrapartida. Multiplayer segue 2 jogadores/Gelo/fase 1; sincronizar o resto é a Etapa C.
- Áudio original sintetizado por script (12 OGG, ~86 KB), canais Música/Efeitos/UI com volumes/mudo; configurações com qualidade/FPS/reduzir efeitos; créditos no menu.
- Testes: harness expandido 65/65, multiplayer 13/13 sessões sem regressão, sonda de performance sem regressão relevante (draw calls 80 vazia/105 estresse comparável), screenshots conferidas, export Web atualizado (pck 919.464 B). Relatório: `RELATORIO_FASE_3_ETAPA_B.md`. Pendentes: iPhone XR real (FPS/toque/áudio/estética), playtests, Etapa C (multiplayer até 4 + fechamento).

## Fase 3 — Etapa C: multiplayer até 4 + fechamento do MVP — 2026-12-28
- Salas por código com até 4 jogadores e até 8 salas simultâneas por processo (mundos físicos isolados), entrada rápida, lobby com nome/mago por jogador (repetição permitida, cooldown individual), anfitrião escolhe a fase entre as 3 e começa; entrada em partida em andamento vai direto à arena.
- Rotação de turno por peça entre conectados; fora da vez, habilidade do próprio mago (4 magos sincronizados com eventos visuais/sonoros replicados); vento/cogumelo da fase escolhida; pontuação/vitória/derrota compartilhadas; qualquer um reinicia (anti-abuso 5 s); anfitrião decide próxima fase/jogar de novo/lobby.
- Puzzles em rede: Runas Coletivas durante a fase (60 s sincronizados, sem pausar a construção, +300 e recarga geral) e puzzle entre fases cooperativo (+500 de bônus da sala). Regras no GDD §15.
- Desconexão/reconexão com slot reservado (mesmo código+nome), vez pula desconectado, sala reseta quando vazia; indicadores sala/fase/posição/vez/jogadores/RTT.
- Bugs corrigidos: altura/puzzle só contam peça que já tocou algo; derrota por fila esgotada não vence mais a vitória por estabilidade; lobby sem refresh a 20 Hz; painel de rede do HUD legível.
- Testes: suíte Fase 3 7/7 sessões (1–4 jogadores, duas salas, entrada rápida, quad completo, vitória coletiva com +150 ms), regressão Fase 2 13/13, solo 65/65, performance sem regressão (draw calls 80/107–111 vs 632/988 da v3), screenshots conferidas, export Web final (pck 950.072 B), versão 0.5.0-fase3-mvp. Relatório: `RELATORIO_FASE_3.md`. Pendentes: LAN real com pessoas, iPhone XR real, playtest com 5 pessoas, gate da Fase 4.
