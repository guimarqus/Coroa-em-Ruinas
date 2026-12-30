# Evidência 41 — MP05 Fechadura dos Cristais

Data: 2026-12-30. Ambiente do agente (headless/Xvfb, renderização por
software) — **não** é iPhone XR, navegador real nem playtest com pessoas.
Godot 4.7.2-stable (`~/workspace/tools/godot/Godot_v4.7.2-stable_linux.x86_64`).
Versão do jogo: `0.6.1-puzzles-mp05`, sobre `982c6cd` (0.6.0).

## O que foi entregue

MP05 Fechadura dos Cristais (`crystal_lock`), nível fácil da
especificação §4, integrado ao marco de 40% e à seleção anti-repetição
(7 tipos: memória, MP01, MP02, MP03, MP04, MP05, MP07):

- Sessão pura tipada `game/puzzles/crystal_lock/crystal_lock_session.gd`,
  definição `game/puzzles/data/crystal_lock.tres` (parâmetros:
  3 posições, 4 símbolos, 8 tentativas, sem repetição), vista
  `game/ui/puzzle/crystal_lock_view.gd` no painel de construção
  (posições tocáveis, paleta glifo+nome, histórico com contagens).
- Mecânica: montar palpite posição a posição e confirmar; feedback
  "N no lugar certo · M fora do lugar" sem revelar quais símbolos;
  contagem primeiro exatos, depois multiconjunto restante (duplicatas
  nunca contam duas vezes). Sem repetição, escolher símbolo já usado
  move-o de posição. Recomeçar limpa só o palpite em edição —
  histórico, tentativas e segredo permanecem. Esgotar as 8 tentativas
  encerra como FAILED sem prêmio e sem bloquear a campanha; fechar o
  painel (desistir por ora) não pune.
- Recompensa: baú bônus +300 pontos compartilhados, uma única vez
  (transição idempotente existente). Solo pausa sem limite de tempo;
  rede não modal, prazo do servidor de 120 s, qualquer jogador age,
  ações com instance/revision/action_id e validação SafeConvert.
- Média/difícil da especificação (4 posições/5 símbolos; repetições
  com 6 símbolos) existem como parâmetros da definição e são testados,
  mas ainda não são selecionados em jogo — seleção por dificuldade é
  pacote futuro do plano.

## Garantia do segredo (só simulação/servidor)

- O segredo é campo privado da sessão (`_secret`); `board_state()` e
  `PuzzleRun.public_state()` expõem apenas paleta, palpite atual,
  histórico de palpites com contagens, tentativas e feedback. Nenhum
  campo `secret`/`seed`/`solution` no estado público.
- A seed de puzzle deixou de ser o relógio da partida
  (`Time.get_ticks_msec()`, estimável pelo cliente) e passou a ter
  entropia do processo (`RandomNumberGenerator.randomize()` em
  `ArenaSimulation._open_net_puzzle`), valendo para todos os tipos.
- Teste explícito serializa o estado público em JSON (o mesmo formato
  do snapshot) antes do palpite e após o prazo expirar e verifica a
  ausência das chaves de segredo/seed e da sequência secreta.

## Validação executada (números próprios)

- Import headless 2 passadas: exit 0; 2ª passada 0 `ERROR`.
- `--check-only` nos 8 scripts novos/alterados: exit 0, 0 erros de
  parse (`arena_simulation.gd` mantém o aviso conhecido de recursos
  em uso na saída do modo check-only, sem `SCRIPT ERROR`).
- Suíte de puzzles: **101/101** (era 80/80). Novos: gerador seeds
  0–99 reproduzível/diverso/solucionável; contagem com duplicatas
  (4 casos); entrada inválida recusada; mover símbolo sem repetição;
  recomeçar sem apagar histórico; limite de tentativas → FAILED;
  parâmetros de dificuldade; segredo/seed ausentes do JSON público;
  concorrência de dois atores serializada; expiração pelo prazo do
  servidor; recompensa uma vez; solo (abre/pausa/reabre/recompensa/
  fecha/reinicia) e rede com 4 peers resolvendo, replay sem prêmio
  duplicado e reconexão mantendo slot/recompensa.
- Harness solo: **95/95**, 0 `SCRIPT ERROR`.
- Sonda de performance (Xvfb): draw calls médios 79,0 (arena vazia) e
  107,4 (estresse) — sem regressão vs. baseline 79/111 pós-auditoria.
- Export Web: exit 0; HTML/JS/WASM/PCK com HTTP 200 via servidor local
  + curl (não é teste em navegador real). `index.pck` 1.880.920 B.
- Screenshots 1280×720 conferidas visualmente:
  `docs/art/puzzles-p2-fechadura-desktop.png` (solo) e
  `docs/art/puzzles-p2-fechadura-rede.png` (layout lateral de rede).
  A primeira captura de rede estourou a largura do painel; grade da
  paleta e quebra de texto corrigidas e recapturadas.

## Limitações e próximos passos

- Legibilidade/toque dos painéis no iPhone XR real e diversão do
  limite de 8 tentativas seguem pendentes de playtest do proprietário
  (gate da Fase 4 inalterado).
- Próximo pacote: MP06 Reflexo Arcano, registrando antes a decisão
  de justiça em rede (janela julgada pelo servidor, sem timestamps do
  cliente) e o modo acessível solo; só sortear online se o teste com
  latência artificial for justo, senão fica solo declarado.
