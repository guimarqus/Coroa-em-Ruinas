# Backlog até a Fase 3 (MVP completo) — esforço, dependências, responsável e critério

Correção do gate da Fase 0 (achado A09). Origem das tarefas: `FASE_0_PLANEJAMENTO.md` seção 7 (ordem por dependência). Faixas de esforço são **estimativas grosseiras de planejamento** (horas de trabalho focado do agente, sem contar espera do usuário/playtesters), a revisar ao fim de cada fase — não são prazos prometidos. Responsável: **A** = agente (Muse), **U** = usuário, **A+U** = ambos.

## Fase 0 — Planejamento e ambiente

| # | Tarefa | Esforço (h) | Depende de | Resp. | Critério de conclusão | Estado |
|---|---|---|---|---|---|---|
| 1 | Registrar ambiente e fixar versão da Godot (D1) | 1–2 | — | A | ADR-0001 com versão e checksum | ✔ feito |
| 2 | Export templates + build Web mínima; navegador real ou plano B | 2–4 (+ teste U) | 1 | A+U | Build exportada, manifesto/HTTP; teste no iPhone XR/Windows pelo usuário | Parcial: build ✔, navegador pendente do usuário |
| 3 | Auditar skills (licença, scripts, SO) | 2–3 | — | A | `AUDITORIA_SKILLS.md` completo, nada redistribuído | ✔ feito |
| 4 | Repositório Git + estrutura de docs + bundle restaurável | 1–2 | — | A | Commits, status limpo, bundle testado | ✔ feito nesta correção |
| 5 | GDD a partir da visão aprovada | 2–4 | — | A | `GDD.md` sem contradição com o prompt | ✔ feito |
| 6 | Arquitetura + ADRs D2–D6 | 2–3 | 1, 3 | A | `ARCHITECTURE.md`, ADR-0001/0002 | ✔ feito |
| 7 | Direção de arte, lore, sistemas, puzzles | 3–6 | 5 | A (U aprova arte) | Docs preenchidos; conceito para aprovação | ✔ feito; aprovação de arte pendente |
| 8 | Estratégia multiplayer + plano de testes com metas | 2–3 | 6 | A | `MULTIPLAYER.md`, `TEST_PLAN.md` com aparelho/metas | ✔ feito nesta correção |
| 9 | Decisões D1–D12 consolidadas | 1–2 | 5–8 | A+U | `DECISOES_D1_D12.md`; pendências com proposta/plano B | ✔ feito; D5/D9/D10 aguardam confirmação |
| 10 | Relatório da Fase 0 + aprovação do gate | 1–2 | 1–9 | A+U | Relatório corrigido entregue; **aprovação explícita do usuário** | ✔ feito (aprovado em 2026-12-28) |

## Fase 1 — Protótipo do núcleo (só após o gate)

| # | Tarefa | Esforço (h) | Depende de | Resp. | Critério de conclusão |
|---|---|---|---|---|---|
| 11 | Preparação: regras fechadas no GDD (derrota, tolerâncias), harness de testes auditado | 3–6 | 10 | A | Critérios mensuráveis escritos; testes rodando headless | ✔ feito (Fase 1) |
| 12 | Arena da floresta + câmera + área útil (placeholder estilizado) | 4–8 | 11 | A | Cena isolável roda desktop e Web | ✔ feito (Fase 1) |
| 13 | Peças madeira/pedra via Resources + geração sequencial | ✔ feito (Fase 1) | 4–8 | 12 | A | ✔ feito (Fase 1) | Propriedades distintas observáveis; próxima peça visível |
| 14 | Mover/rotacionar/soltar (teclado/mouse e toque) com indicador | ✔ feito (Fase 1) | 6–12 | 13 | A | ✔ feito (Fase 1) | Controle legível em 16:9 e 19,5:9; intenções separadas da simulação |
| 15 | Física: colisão, empilhamento, sleep/atrito/margens | ✔ feito (Fase 1) | 6–12 | 14 | A | ✔ feito (Fase 1) | Estruturas estáveis não colapsam por numerics nos cenários de teste |
| 16 | Objetivo altura+estabilidade 3 s, vitória/derrota, reinício imediato | ✔ feito (Fase 1) | 4–8 | 15 | A | ✔ feito (Fase 1) | Detecção reproduzível; reinícios consecutivos sem erro |
| 17 | Mago do Gelo: habilidade, duração/cooldown/contrapartida, feedback | ✔ feito (Fase 1) | 4–8 | 15 | A | ✔ feito (Fase 1) | Efeito útil e limitado; HUD mostra cooldown |
| 18 | HUD mínimo + legibilidade mobile (áreas seguras, toque) | ✔ feito (Fase 1) | 3–6 | 14, 17 | A | ✔ feito (Fase 1) | Nada cobre a arena; testado nas proporções alvo |
| 19 | Export Web + medições (FPS, carregamento) no iPhone XR/desktop | 3–6 (+ teste U) | 16–18 | A+U | Números registrados com contexto (`TEST_PLAN.md`) | Parcial: build exportada e HTTP verificados; FPS/carregamento no iPhone XR pendentes do usuário |
| 20 | Playtest com 5 pessoas de fora + iteração até o gate | 6–16 (+ agenda) | 19 | A+U | Maioria conclui ≤5 min [meta]; relatório de playtest; gate com usuário | Pendente: playtest com 5 pessoas + gate com o usuário |

## Fase 2 — Prova técnica multiplayer (autorizada pelo usuário em 2026-12-28 após playtest solo; playtest com 5 pessoas segue pendente)

| # | Tarefa | Esforço (h) | Depende de | Resp. | Critério de conclusão | Estado |
|---|---|---|---|---|---|---|
| 21 | Servidor autoritativo headless WebSocket com a arena do protótipo | 8–16 | 20, D5 | A | Servidor roda local/LAN e detém o estado | ✔ feito (Fase 2): `-- --server --port=8910`, 1 sala/processo |
| 22 | Cliente envia intenções e exibe estado replicado com interpolação | 8–16 | 21 | A | Dois clientes veem a mesma estrutura | ✔ feito: snapshots 20 Hz, réplicas interpoladas, divergência 0,0 px após assentamento |
| 23 | Sala simples por código (2 jogadores) + indicadores de conexão | 4–8 | 22 | A | Entrada por código funciona desktop e mobile | ✔ feito desktop/local; mobile físico pendente do usuário |
| 24 | Desconexão/reconexão sem travar a partida | 4–8 | 23 | A | Queda de um cliente não derruba a sessão | ✔ feito e testado (vez transfere; reconexão ao mesmo slot por código) |
| 25 | Sessões reais desktop×desktop, desktop×mobile, mobile×mobile | 4–8 (+ aparelhos) | 24 | A+U | ~10 objetos físicos e 10 sessões sem falha [metas] | Parcial: 13 sessões automatizadas locais sem falha + sessão com 10 peças; desktop×mobile e mobile×mobile pendentes do usuário |
| 26 | Rede degradada + trapaça simples no cliente | 3–6 | 25 | A | Cliente não dita estado; degradação registrada | ✔ feito: +150 ms artificial sem dessincronização; fora de turno/`set_state` recusados |
| 27 | Relatório de medições (latência, banda, CPU, custo/partida) + ADR de rede + gate | 3–6 | 25, 26 | A+U | Números com contexto; lista do que muda para 4 jogadores; decisão do usuário | ✔ relatório/ADR-0006 feitos; gate da Fase 3 aguarda usuário + teste LAN real |

## Leitura das estimativas

Somando as faixas: Fase 1 ≈ 43–92 h de agente + testes do usuário e playtesters; Fase 2 ≈ 34–68 h + aparelhos. São ordens de grandeza para priorizar e fatiar entregas, não compromisso de prazo. Cada etapa termina com commit coerente, testes e documentação atualizada.

## Fase 3 — MVP jogável (autorizada pelo usuário em 2026-12-28 após reprovar lag/estética da v3)

| # | Tarefa | Depende de | Resp. | Critério de conclusão | Estado |
|---|---|---|---|---|---|
| 28 | Etapa A: performance (fundo assado, cache visual, qualidade/FPS) + arte v4 coesa | 27 | A | Draw calls/frame medidos antes/depois; screenshots conferidas | ✔ feito: 988→104 draw calls no estresse (Xvfb), relatório `RELATORIO_FASE_3_ETAPA_A.md`; FPS/estética no iPhone XR pendentes do usuário |
| 29 | Etapa B (3.1): loop solo — menu completo, seleção de mago, 3 fases da floresta, pontuação, progressão, save JSON versionado, vitória/derrota, mapa | 28 | A | Loop menu→fase→resultado→progresso salvo; testes de save/progressão/pontuação | ✔ feito: 65/65 no harness expandido; relatório `RELATORIO_FASE_3_ETAPA_B.md` |
| 30 | Etapa B (3.2): puzzles durante (memória de runas, recompensa na construção) e entre fases (ordem do ciclo, bônus), arquitetura modular | 29 | A | Acerto/erro/recompensa/desbloqueio testados | ✔ feito (solo; em rede é da Etapa C) |
| 31 | Etapa B (3.3): 4 magos com 1 habilidade cada (cooldown/contrapartida), intenções genéricas com id do mago | 29 | A | Efeito/cooldown/contrapartida testados; multiplayer 2 clientes sem regressão | ✔ feito: 13/13 sessões; sincronização das habilidades novas é da Etapa C |
| 32 | Etapa B (3.5 solo): áudio sintetizado original, canais/volumes/mudo, configurações completas, créditos | 29 | A | Sons carregam/tocam; configurações persistem | ✔ feito; áudio no aparelho pendente do usuário |
| 33 | Etapa C: multiplayer até 4 nas fases do MVP (magos por jogador, habilidades e puzzles sincronizados), medições com 4, pacotes finais e relatório da Fase 3 | 29–32 | A | Sessões 1–4 jogadores; gate da Fase 3 com o usuário | ✔ feito: suíte fase3 7/7 sessões (1–4 jogadores, duas salas, entrada rápida, quad com puzzle/habilidades/reconexão, vitória coletiva + puzzle entre fases), regressão fase2 13/13, solo 65/65; relatório `RELATORIO_FASE_3.md`; gate da Fase 4 aguarda usuário |
| 34 | Playtests reais: loop no iPhone XR, LAN com até 4 pessoas, 5 pessoas, balanceamento dos magos | 29, 33 | A+U | Relatos registrados com aparelho/iOS/FPS | Pendente do usuário |

## Pós-auditoria 2026-12-29 — correções P1 (sem conteúdo novo; gate da Fase 4 fechado)

| # | Tarefa | Depende de | Resp. | Critério de conclusão | Estado |
|---|---|---|---|---|---|
| 35 | Consolidar AGENTS.md único, aposentar handoff, ADR-0008 do protocolo Fase 3 | 33 | A | Um contrato vivo na raiz; histórico preservado | ✔ feito (`afe6421`); fecha P2-2/P3-8 e parte do P2-3 |
| 36 | P1-1 validação de tipos de entrada externa + P1-2 limites do servidor | 35 | A | Adversariais sem `SCRIPT ERROR`; teto/timeout/rate-limit/anti-força-bruta testados | ✔ feito (`11cd0d4`): harness 94/94, sessão adversarial verde |
| 37 | P1-4 suíte de rede determinística (divergência assentada ≤0,5 px) | 36 | A | fase3 repetível 8/8; fase2 sem regressão | ✔ feito (`3692fc9`): 8/8 ×3, fase2 13/13, solo 95/95 |
| 38 | P1-3 decompor a arena (simulação/efeitos/vistas/HUD presenter) | 37 | A | `ForestArena` reduzida sem mudar regras; harness+rede verdes | ✔ feito (`d90d231`..`7d2836c`): 1.863→886 linhas |
| 39 | Etapa E: validação final, fechamento documental, versão 0.5.2 e push | 38 | A | Números reais registrados na auditoria; `origin/main` = HEAD | ✔ feito em 2026-12-29 (ver seção de fechamento da auditoria) |
| 40 | Pendências P2/P3 restantes (P2-1, P2-3 resto, P2-4 a P2-9, P3-1 a P3-7) | gate Fase 4 | A | Cada item fechado ou aceito com plano | Aberto — durante a Fase 4 ou ao tocar os arquivos; lista na auditoria |
| 41 | Gate da Fase 4: iPhone XR real, LAN com pessoas, playtest 5 pessoas, desktop de referência, D5/D9/D10 | 34, 39 | U (+A) | Relatos com aparelho/iOS/FPS + aprovação explícita | Pendente do usuário — Fase 4 não inicia sem isso |

## Expansão de puzzles (especificação mestre, 2026-12-30)

| # | Tarefa | Depende de | Resp. | Critério de conclusão | Estado |
|---|---|---|---|---|---|
| 42 | Base modular + MP01 Circuito + MP02 Balança + MP03 Encaixe (solo + rede autoritativa) | 39 | A | Suíte de puzzles verde; seleção anti-repetição; recompensa idempotente | ✔ feito (`7db20ba`, auditado na evidência 40) |
| 43 | MP04 Alquimia + MP07 Espelhos + correções de concorrência/painel | 42 | A | Puzzles 80/80, solo 95/95, screenshots conferidas | ✔ feito (`bd578e4`, versão 0.6.0) |
| 44 | MP05 Fechadura dos Cristais (segredo só no servidor) | 43 | A | Sem vazamento de segredo em snapshot; contagem exato/fora com duplicatas testada | ✔ feito (versão 0.6.1, evidência 41) |
| 45 | MP06 Reflexo Arcano (decisão de justiça em rede + acessibilidade) | 43 | A | Teste com latência artificial justo ou tipo restrito ao solo, declarado | ✔ feito (versão 0.6.2, ADR-0009, evidência 42) |
| 46 | Variedade MP08–MP11 (Jardim, Labirinto + Visão do futuro, Runas Amaldiçoadas, Peça Intrusa) | 44, 45 | A | Lote com testes/screenshot/evidência; marco 40% e +300/+500 intactos | ✔ feito (versão 0.6.3, evidência 43; seleção com 12 tipos) |
| 47 | PF01–PF10, eventos, materiais novos, combos, coop exclusivo | gate Fase 4 | A | Aprovação explícita de escopo/fase antes de implementar | Bloqueado pelo gate |
| 48 | Variedade MP12–MP15 (Coroa Simétrica, Portal das Sombras, Gravidade Perdida, Grimório Rasgado) | 46 | A | Lote com testes/screenshot/evidência; marco 40% e +300/+500 intactos | ✔ feito (versão 0.6.4, evidência 44; seleção com 16 tipos) |
| 49 | Variedade MP16–MP19 (Forja Ancestral, Proteja o Cogumelo, Caminho do Cavaleiro, Ordenação Elemental) | 48 | A | Lote com testes/screenshot/evidência; marco 40% e +300/+500 intactos | ✔ feito (versão 0.6.5, evidência 45; seleção com 20 tipos, fecha MP01–MP19) |
| 50 | Dificuldade por fase/catálogo elegível (filtro bioma/dificuldade/modo/jogadores + bolsa embaralhada) | 49 | A | Elegibilidade e bolsa testadas; parâmetros médio/difícil selecionáveis; marco 40% e +300/+500 intactos | ✔ feito (versão 0.7.0, evidência 46; fase1 fácil/fase2 média/fase3 difícil, MP06 fácil em rede pelo ADR-0009) |
