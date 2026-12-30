# Evidência 40 — Expansão de puzzles P1/P2 (auditoria do commit 7db20ba + MP04/MP07)

Data: 2026-12-30. Ambiente do agente (headless/Xvfb, renderização por
software) — **não** é iPhone XR, navegador real nem playtest com pessoas.
Godot 4.7.2-stable (`~/workspace/tools/godot/Godot_v4.7.2-stable_linux.x86_64`).

## Auditoria do commit 7db20ba ("feat: atualizancao dos puzlles")

Implementado sobre `2ba6461` (0.5.2): base modular de puzzles
(`PuzzleRegistry`, `PuzzleRun` autoritativa com instance/revision/
action_id idempotente/deadline do servidor/recompensa uma vez),
MP01 Circuito de Runas, MP02 Balança dos Ancestrais e MP03 Encaixe da
Coroa (sessões puras + vistas + definições `.tres`), seleção
anti-repetição por histórico, painel de construção (solo pausa; rede
não modal), integração solo + multiplayer autoritativo (cliente só
envia `puzzle_action`; servidor valida envelope/tipos/regras e concede
a recompensa), compactação do tabuleiro no snapshot por revisão,
suíte `puzzle_expansion_tests` e screenshot do Encaixe.

Verificações executadas nesta auditoria (números próprios):

- Import headless 2 passadas: exit 0, 0 `SCRIPT ERROR`.
- `--check-only` nos 22 scripts novos/alterados: sem erro de parse;
  `arena_simulation.gd` emite aviso de vazamento de recursos na saída
  do modo check-only (sem `SCRIPT ERROR`).
- Suíte de puzzles: **53/53** (geradores seeds 0–99, alternativas,
  lifecycle, solo e rede local com 4 peers por tipo).
- Harness solo: **95/95**.
- Suíte de rede fase3: **7/8** na execução completa — `party-3-jogadores`
  falhou no check "habilidade do próprio mago (fogo)" (recusada por
  recarga/sem alvo após Congelar+Raízes na fase de vento); a mesma
  sessão isolada passou em seguida (30,4 s, divergência assentada
  0,000 px). Fragilidade intermitente do roteiro, anterior ao commit de
  puzzles; mitigada nesta passada (Fogo conjura antes de Natureza).
  Divergência assentada máxima da execução completa: 0,0 px; snapshot
  médio 2.172 B a ~20,2 Hz; 0 `SCRIPT ERROR` no servidor.
- Sonda de performance (Xvfb): draw calls médios 79,0 (arena vazia) e
  101,2 (estresse) — sem regressão vs. baseline 79/111 pós-auditoria.

Desvios encontrados e corrigidos nesta passada (commit `bd578e4`):

1. Revisão estrita rejeitava ações concorrentes legítimas (dois
   jogadores com o mesmo snapshot, cliques rápidos antes do próximo
   snapshot). Agora revisão antiga é serializada; só revisão futura é
   recusada. Idempotência continua pelo `action_id` monotônico.
2. Painel de construção estourava os 720 px lógicos (rodapé cortado no
   solo e no layout lateral de rede): margens de conteúdo/textura do
   tema de botão inflavam as células de grade e labels com quebra
   inflavam a altura mínima. Painel com altura fixa dentro do mundo
   lógico, células compactas, feedback/opções vazios sem altura.
3. Prévia de arraste do Encaixe usava o giro do fragmento selecionado
   mesmo arrastando outro fragmento.

## Entrega desta passada — MP04 + MP07 (pacote P2, ordem do plano)

- **MP04 Alquimia Elemental** (`elemental_alchemy`): pista do grimório,
  4 receitas comutativas do universo (Vapor, Raízes cristalizadas,
  Flora flutuante, Energia concentrada), selecionar 2 ingredientes e
  misturar; erro dá feedback sem punir nem destruir recurso; a receita
  nunca vai no estado público. Recompensa: recarga elemental de todos.
- **MP07 Espelhos da Lua** (`moon_mirrors`): grade lógica 4×4, 3 níveis
  curados com solução conhecida, feixe recalculado só ao alternar
  espelho, ciclo/obstáculo tratados, fonte ● e cristal ◆ (não só cor).
  Recompensa: +300 pontos compartilhados.
- Ambos entram na seleção anti-repetição (6 tipos no total), solo com
  pausa e rede autoritativa não modal com deadline do servidor
  (90 s), recompensa idempotente uma vez por partida.

Validação após a entrega:

- Suíte de puzzles: **80/80** (inclui seeds 0–99 de Alquimia/Espelhos,
  comutatividade, ciclo de feixe, obstáculo, concorrência de revisão,
  solo e rede com 4 peers resolvendo os 5 tipos novos + memória).
- Harness solo: **95/95**, 0 `SCRIPT ERROR`.
- Export Web: exit 0; HTML/JS/WASM/PCK servidos localmente com HTTP 200
  via curl (não é teste em navegador real).
- `--check-only` nos scripts novos/alterados: 0 erros.
- Screenshots conferidas visualmente (1280×720, Xvfb):
  `docs/art/puzzles-p2-alquimia-desktop.png`,
  `docs/art/puzzles-p2-espelhos-rede.png`,
  `docs/art/puzzles-p1-circuito-rede.png`,
  `docs/art/puzzles-p1-balanca-rede.png`,
  `docs/art/puzzles-p1-encaixe-desktop.png` (recapturada após a
  correção do painel). O banner "Runas da Clareira disponível" nas
  capturas de rede é artefato do roteiro de captura (dispara o marco
  antes de trocar o tipo exibido); em jogo a mensagem usa o título do
  puzzle sorteado.

## Limitações declaradas

- Sem validação em iPhone XR/Safari, LAN com pessoas ou playtest:
  toque, legibilidade e diversão dos painéis novos aguardam o gate.
- Recompensas/durações dos tipos novos são parâmetros iniciais da
  especificação, sujeitos a playtest (não alteram +300/+500 nem a
  fórmula de pontuação).
- Dificuldades variantes (circuito 4×4/5×5 em jogo, balança dupla,
  encaixe 4–6 peças), MP05/MP06, MP08–MP19, PF01–PF10, eventos,
  materiais novos e combos seguem no plano
  (`docs/PLANO_EXPANSAO_PUZZLES.md`).
