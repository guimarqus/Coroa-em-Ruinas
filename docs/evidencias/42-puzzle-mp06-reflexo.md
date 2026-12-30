# Evidência 42 — MP06 Reflexo Arcano

Data: 2026-12-30. Ambiente do agente (headless/Xvfb, renderização por
software) — **não** é iPhone XR, navegador real nem playtest com pessoas.
Godot 4.7.2-stable. Versão do jogo: `0.6.2-puzzles-mp06`, sobre
`2c0ab8a` (0.6.1).

## O que foi entregue

MP06 Reflexo Arcano (`arcane_reflex`), nível fácil da especificação
§4, integrado ao marco de 40% e à seleção anti-repetição (8 tipos):
preparar o marcador oscilante e conjurar quando ele passar pela zona
◇ aceitável / ◆ perfeita (glifo + rótulo, nunca só cor), 3 acertos
em até 9 tentativas, velocidade +12% a cada acerto (período ×0,88),
centro da zona sorteado por seed a cada acerto. Sessão pura tipada
`game/puzzles/arcane_reflex/reflex_session.gd`, definição
`game/puzzles/data/arcane_reflex.tres`, vista
`game/ui/puzzle/reflex_view.gd` (barra com ColorRects; marcador
extrapolado localmente do estado autoritativo, sem `_draw` por frame).
Recompensa: **Tempo Arcano** — queda lenta (gravity_scale 0,45) por
20 s controlada pela simulação/servidor e replicada no snapshot
(`slow_fall`), +300 pontos, uma única vez.

## Decisão de justiça em rede (ADR-0009)

- Marcador = função determinística do relógio monotônico da
  simulação/servidor, injetado na sessão pelo `PuzzleRun`
  (`advance_time`). O cliente envia só a intenção `arm`/`strike`;
  **nenhum campo do payload é lido** — timestamp/posição/resultado
  forjados são ignorados (teste explícito nos dois sentidos).
- Julgamento pela **hora de chegada** no servidor, com tolerância
  fixa limitada de 75 ms que centra o erro de latência (0 ms →
  −75 ms; 150 ms → +75 ms; 300 ms → +225 ms). Sem prêmio por atraso
  além do teto.
- Parâmetros fáceis: período de rede 3.600 ms, zonas ±0,17/±0,07.
  **Teste de latência artificial: mirar o centro continua acerto com
  0, 150 e 300 ms de atraso; com 150 ms (referência) é perfeito.**
  Por isso o MP06 entra na seleção multiplayer; dificuldades futuras
  precisam revalidar o critério antes de sortear online.
- Rodada armada (preparação de 500 ms, janela de 2 períodos):
  conjuração antecipada não consome tentativa; rodada expirada
  consome uma; prazo total de 90 s do servidor; qualquer jogador
  arma/conjura, concorrência serializada pelo envelope existente.
- Solo: período 4.200 ms sem tolerância (sem latência), construção
  pausa com o painel aberto e fechar pausa a rodada sem consumir
  tentativa. **Acessível solo** ("reduzir efeitos"): período
  5.400 ms, zonas ±0,22/±0,10, tentativas sem limite, sem flashes.

## Validação executada (números próprios)

- Import headless 2 passadas: exit 0; 2ª passada 0 `ERROR`.
- `--check-only` nos scripts novos/alterados: exit 0, sem erro de
  parse (aviso conhecido de recursos em `arena_simulation.gd`).
- Suíte de puzzles: **127/127** (era 101/101). Novos: seeds 0–99
  reproduzíveis/diversas/solucionáveis mirando o centro; bordas de
  zona perfeita/aceitável/fora com feedback de direção; antecipada
  sem consumir; rodada expirada consome; fraude de timestamp/
  posição ignorada; justiça com atraso 0/150/300 ms; tentativas
  esgotadas → FAILED; recomeçar preserva acertos/tentativas;
  acessível sem limite; concorrência de armar serializada; seed fora
  do estado público; recompensa única; prazo do servidor; solo
  (abre/pausa/fecha pausando a rodada/reabre/recompensa Tempo
  Arcano/fecha/reinicia) e rede com 4 peers alternando
  armar/conjurar, replay sem prêmio duplicado e reconexão.
- Harness solo: **95/95**, 0 `SCRIPT ERROR`.
- Sonda de performance (Xvfb): draw calls médios 79,0 (arena vazia)
  e 110,0 (estresse, 2ª execução; 1ª deu 123,0 com contagem de peças
  diferente — variância da cena) — sem regressão vs. baseline 79/111.
- Export Web: exit 0; HTML/JS/WASM/PCK com HTTP 200 via servidor
  local + curl (não é navegador real). `index.pck` 1.893.768 B.
- Screenshots 1280×720 conferidas visualmente:
  `docs/art/puzzles-p2-reflexo-desktop.png` (solo) e
  `docs/art/puzzles-p2-reflexo-rede.png` (layout lateral de rede),
  marcador em movimento dentro da zona aceitável.

## Limitações e próximos passos

- Sensação do marcador, toque e legibilidade no iPhone XR real e
  justiça percebida em LAN com pessoas seguem pendentes do
  proprietário (gate da Fase 4 inalterado). Os números de latência
  são de atraso simulado em teste, não medição de rede real.
- Próximo pacote: variedade MP08–MP11 em lote (plano §0), depois
  MP12–MP15, MP16–MP19 e dificuldade/catálogo elegível.
