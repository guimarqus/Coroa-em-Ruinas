# Evidência 43 — Puzzles MP08–MP11 (lote de variedade)

Data: 2026-12-30. Ambiente do agente (headless/Xvfb, renderização por
software) — **não** é iPhone XR, navegador real nem playtest com pessoas.
Godot 4.7.2-stable. Versão do jogo: `0.6.3-puzzles-mp08-mp11`, sobre
`6d08814` (0.6.2, MP06). Commits do lote: `534df51` (MP08), `88ad2cc`
(MP09), `955c103` (MP10), `48c05a0` (MP11) + commit de fechamento
(docs/versão/esta evidência).

## O que foi entregue

Quatro tipos novos integrados ao marco de 40% e à seleção
anti-repetição, que passa a ter **12 tipos** (memória de runas +
MP01–MP11). Solo pausa a construção sem limite de tempo; em rede o
painel é não modal, o prazo é do servidor (90 s nos quatro tipos) e a
recompensa é idempotente, uma única vez. +300/+500 e a fórmula de
pontuação intactos.

- **MP08 Jardim Encantado** (`enchanted_garden`, recarga elemental
  compartilhada): grade 5×4 de canais/comportas, 1 fonte, 3 plantas
  com demanda 1–2, 3 pedras, estoque com folga de 2. Decisão de
  consumo: **demandas das plantas regadas (uma vez cada, mesmo com
  dois caminhos) + 1 por canal aberto com água** — abrir tudo estoura
  o estoque e tronco compartilhado economiza. Sessão pura
  `game/puzzles/garden/garden_session.gd`, vista `garden_view.gd`.
- **MP09 Labirinto Arcano** (`arcane_maze`): grade 7×5, conduzir a
  esfera à saída por botões/setas/WASD/deslize; **parede e borda não
  consomem movimento**. Gerador validado por BFS sobre
  posição+inventário (chave/porta e limite de movimentos nos
  parâmetros médio/difícil; fácil sem limite). Recompensa nova
  **Visão do futuro** (`reveal_next`): revela as 3 próximas peças da
  fila no HUD até serem usadas (janela encolhe ao nascer peça), sem
  alterar a fila; em rede a janela vai no snapshot do HUD para todos.
- **MP10 Runas Amaldiçoadas** (`cursed_runes`, +300 compartilhados):
  lights-out 3×3 (4×4/5×5 por parâmetros), toque alterna a cruz
  (canto/borda/centro = 3/4/5). Decisão de interação:
  **selecionar-confirmar** — primeiro toque mostra a prévia da cruz
  destacada, segundo toque na mesma runa confirma; evita alternância
  acidental, sobretudo em rede.
- **MP11 Peça Intrusa** (`odd_piece`, +300 compartilhados): 3 rodadas
  × 6 peças (7–8 por parâmetros), banco curado com **5 famílias de
  regras** (número de lados, preenchido/vazado, padrão alternado
  ABAB, contagem de símbolos, curvas × lados retos), intrusa única
  por construção, família nunca repete a da rodada anterior. Decisão
  de erro: **errar explica a regra em uma frase e avança a rodada**,
  sem tirar acertos nem travar; a primeira resposta válida decide a
  rodada (concorrência em rede serializada, resposta antiga recusada).

Sigilos fora do estado público nos quatro tipos, testados varrendo o
JSON público: seed e solução (MP08/MP09/MP10) e seed, família, regra,
explicação da rodada atual e índice da intrusa (MP11) nunca saem da
simulação/servidor; o feedback da intrusa só explica a rodada já
respondida.

## Validação executada no fechamento (números próprios)

- Git: `main` local em `48c05a0`, 4 commits à frente de
  `origin/main` `6d08814` após `fetch` (remoto não avançou), árvore
  limpa antes do fechamento.
- Import headless, 2 passadas lidas por inteiro: exit 0 nas duas,
  0 `ERROR` (3ª passada após o bump de versão, também exit 0/0 erro).
- `--check-only` em **todos os 68 scripts** `.gd` do jogo: exit 0 nos
  68, sem erro de parse; 4 scripts (`arena_client_view`,
  `arena_ghost_view`, `arena_hud_presenter`, `arena_simulation`)
  imprimem o aviso conhecido de ObjectDB/recursos no exit — mesmo
  padrão registrado nas evidências anteriores, sem `SCRIPT ERROR`.
- Suíte de puzzles (`puzzle_expansion_tests.tscn`): **227/227 na 1ª
  execução**, exit 0, 0 `SCRIPT ERROR`. O flaky temporal
  pré-existente do MP06 neste ambiente (que também falha na baseline)
  **não apareceu** nesta execução; nenhum teste foi removido ou
  mascarado. Cobertura do lote inclui seeds 0–99 por dificuldade
  (reproduzíveis/diversas/solucionáveis), solver do jardim conferido
  com força bruta, BFS do labirinto, cruz do lights-out, intrusa
  única e 5 famílias, sigilos, concorrência, prazo do servidor,
  recompensa única, solo (abre/pausa/reabre/recompensa/fecha/reinicia)
  e rede com 4 peers por tipo (contribuição fora da vez, replay sem
  prêmio duplicado, reconexão; Visão do futuro no snapshot do HUD).
- Harness solo (`test_runner.tscn`): **95/95**, exit 0,
  0 `SCRIPT ERROR` (aviso conhecido de recursos no exit).
- Sonda de performance (`perf_probe.tscn`, Xvfb/llvmpipe 1280×720,
  300 quadros/cena): draw calls médios **79,0** (arena vazia) e
  **110,6** (estresse, 11 peças/1 perdida) — sem regressão vs.
  baseline 79,0/~111. Frame médio 31,4/39,3 ms é custo de
  renderização por software do ambiente, **não** FPS de aparelho.
  Áudio caiu para o driver dummy (sem ALSA no Xvfb), registrado.
- Export Web (`--export-release Web`, saída criada antes): exit 0,
  0 `ERROR` no log. HTTP local (servidor Python + curl — **não é
  navegador**): `index.html`, `index.js`, `index.wasm` e `index.pck`
  com HTTP 200 e MIME do WASM `application/wasm`. Tamanhos finais já
  com a versão nova: `index.pck` **1.960.744 B** (era 1.893.768 B no
  MP06), `index.wasm` **39.514.754 B**.
- Screenshots conferidas visualmente (1280×720, legíveis, sem
  recaptura necessária): `docs/art/puzzles-p3-jardim-desktop.png`,
  `puzzles-p3-labirinto-desktop.png`, `puzzles-p3-runas-desktop.png`
  e `puzzles-p3-intrusa-desktop.png` (versões `-rede` também no repo).

## Limitações e próximos passos

- Legibilidade/toque dos painéis novos, FPS e áudio no iPhone XR
  real, partida LAN com pessoas resolvendo os tipos novos e playtest
  de compreensão/diversão seguem pendentes do proprietário — gate da
  Fase 4 inalterado (iPhone XR, LAN até 4 com reconexão, playtest 5
  pessoas, desktop de referência, D5/D9/D10). Nada aqui é validação
  em navegador real, aparelho físico ou com pessoas.
- Dificuldades média/difícil dos quatro tipos existem por parâmetros
  e são testadas em seeds, mas a seleção em jogo ainda sorteia o
  nível fácil; escalar por fase/jogadores é o pacote de
  dificuldade/catálogo.
- Próxima entrega: **MP12–MP15**, depois MP16–MP19 e
  dificuldade/catálogo elegível (plano §0). Puzzles físicos PF01–PF10
  aguardam o gate.
