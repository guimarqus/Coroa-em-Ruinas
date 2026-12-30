# Evidência 45 — Puzzles MP16–MP19 (lote de variedade, fecha MP01–MP19)

Data: 2026-12-30. Ambiente do agente (headless/Xvfb, renderização por
software) — **não** é iPhone XR, navegador real nem playtest com pessoas.
Godot 4.7.2-stable. Versão do jogo: `0.6.5-puzzles-mp16-mp19`, sobre
`e0c1d1e` (0.6.4, lote MP12–MP15). Commits do lote: `5eff876` (MP16),
`d6f9188` (MP17), `d38effc` (MP18), `4169936` (MP19) + commit de
fechamento (docs/versão/esta evidência).

## O que foi entregue

Quatro tipos novos integrados ao marco de 40% e à seleção
anti-repetição, que passa a ter **20 tipos** (memória de runas +
MP01–MP19 — fecha os 19 minipuzzles da especificação). Solo pausa a
construção sem limite de tempo; em rede o painel é não modal, o prazo
é do servidor (90 s nos quatro tipos), as ações são idempotentes
(action_id monotônico, concorrência serializada) e a recompensa é
única. Protocolo inalterado: só ações novas no mesmo envelope
`puzzle_action`; cliente só envia intenções. +300/+500 e a fórmula de
pontuação intactos. Dificuldades média/difícil dos quatro tipos são
parâmetros testados, ainda não selecionados em jogo (dificuldade por
fase/catálogo elegível é a próxima entrega).

- **MP16 Forja Ancestral** (`ancestral_forge`, +300): três indicadores
  0–100 (Calor ▲, Pressão ●, Fluxo mágico ✦) com botões −/+ (teclas
  Q/A, W/S, E/D), faixa-alvo dourada hachurada e estado nomeado
  abaixo ↓/na faixa ✓/acima ↑ — nunca só cor. Fácil independente
  (passo 10, faixa de largura 20, 4–8 ajustes líquidos, pelo menos
  dois fora da faixa ao nascer); geração a partir de estado
  alcançável (centros menos a solução líquida, conferida por
  simulação discreta sem clamp e por BFS nos testes), seed/solução
  fora do estado público. Média (acoplamento conhecido de 5: Calor
  empurra a Pressão, Pressão estrangula o Fluxo, Fluxo esfria o
  Calor; inverter o ajuste inverte o efeito) e difícil (passo 5,
  faixa de largura 10, acoplamento de 5, limite de ajustes de 150%
  da solução + folga e estabilidade de 1 s com os três na faixa) por
  parâmetros.
- **MP17 Proteja o Cogumelo** (`protect_mushroom`, +300): arena
  lógica independente 7×5 (nunca o mundo físico da torre), esferas ●
  numeradas com trajetória prevista tracejada com setas rumo ao
  cogumelo desenhado por formas, pedras ▣ fora da prévia e estoque de
  barreiras em células discretas com rotação vertical/horizontal
  (toque coloca, toque na barreira gira, modo Remover retira;
  setas/WASD + Espaço/R/X/Enter). Regra explícita na vista: barreira
  é um segmento — perpendicular bloqueia, paralela passa ao lado,
  diagonal ricocheteia invertendo a componente perpendicular; paredes
  do topo/base ricocheteiam e as laterais são abertas. O jogador
  monta e confirma a simulação lógica determinística julgada na
  sessão/servidor; falhar mantém a montagem para ajustar e confirmar
  de novo sem custo. Fácil: uma trajetória ortogonal, estoque de 2
  barreiras; geração a partir de solução de referência conferida por
  simulação (sozinha e em conjunto, sem interferência) e por busca
  independente de subconjuntos nos testes, seed/solução fora do
  estado público (a prévia é pública por desenho). Média (duas
  trajetórias ortogonais, estoque de 2) e difícil (duas trajetórias
  diagonais com ricochete nas paredes, estoque de 3) por parâmetros.
- **MP18 Caminho do Cavaleiro** (`knight_path`, escolha da próxima
  peça): grade 3×3 em que todas as casas livres ◆ são obrigatórias —
  passar por cada uma exatamente uma vez, só para vizinhas ortogonais
  (o nome não impõe regra de xadrez), terminando na chegada ★ como
  última casa (pisar cedo é recusado com explicação); tocar na
  próxima casa, arrastar o caminho (arrastar de volta desfaz),
  setas/WASD e desfazer sem penalidade; casa visitada mostra o número
  da ordem, próximo passo possível tem contorno e passo que corta
  casas restantes ou entra em beco avisa para desfazer sem falhar.
  Geração constrói um percurso simples válido cobrindo todas as casas
  livres (busca com Warnsdorff, poda de conexão e orçamento de nós;
  fallback em serpentina), início e chegada nas pontas do percurso;
  solução/seed fora do estado público. Médio (4×4), difícil (5×4 com
  4 pedras ▣ e desvios) e a variante de salto em L (5×5,
  `knight_jump`, ensinada na legenda e por contorno das casas
  alcançáveis; sem arraste/setas) por parâmetros.
- **MP19 Ordenação Elemental** (`elemental_sort`, +300): recipientes
  sem rótulo de capacidade 4, 3 elementos no fácil (▲ Fogo, ● Gelo,
  ■ Natureza — glifo+nome+cor) e 2 recipientes auxiliares; tocar na
  origem (marcador ▼, destinos legais ◇) e no destino transfere só o
  cristal do topo (regra exibida) para recipiente vazio ou com o
  mesmo elemento no topo, teclas 1–7 equivalentes, desfazer sem
  penalidade e beco sem movimentos avisa sem falhar; vitória é cada
  elemento agrupado num único recipiente (✓), cristais conservados.
  Geração por embaralhamento reversível a partir do estado agrupado
  (cada passo só tira topo cujo segundo cristal é igual, logo a
  sequência inversa é solução legal garantida; exige recipientes
  mistos e nenhum já completo), solução/seed fora do estado público e
  seleção de origem compartilhada serializada pelo servidor. Médio
  (4 elementos ★ Arcano, 2 auxiliares), difícil (5 elementos ☾ Lua,
  1 auxiliar — menos espaço livre) e capacidade 3 por parâmetros.

## Decisões registradas

- **+300 no lugar de reforço/escudo inexistentes**: a especificação
  sugeria "reforço temporário" (MP16) e "escudo" (MP17); não há
  sistema de reforço de estabilidade nem de escudo no jogo, e criar
  um mexeria na simulação sem aprovação/balanceamento. Prêmio dos
  dois é **+300 pontos** (`points`, como MP13–MP15 e MP19).
- **Escolha de peça no MP18**: a especificação dizia "próxima
  peça/pontos"; o mecanismo de escolha da próxima peça (`choose_next`,
  como MP03/MP12) já existe no jogo, então é o prêmio do MP18, sem
  pontos extras. No MP19 ("pontos ou escolha"), prêmio é +300 — a
  escolha já foi o prêmio do MP18.
- **Estabilidade do MP16 pelo relógio do servidor**: no difícil, os
  três indicadores precisam ficar na faixa por 1 s contínuo, julgado
  só pelo relógio da simulação/servidor via `advance_time`
  (ADR-0009); o cliente só reenvia a intenção `hold`, nenhum
  timestamp do payload é lido. Para fechar o ciclo, o
  `PuzzleRun.expire` passou a transicionar para SOLVED também por
  passagem de tempo e a simulação concede a recompensa (idempotente,
  `take_reward`) no tick ou na ação seguinte — inclusive se a ação
  chegou depois da resolução temporal e foi recusada.

Sigilos fora do estado público nos quatro tipos, testados varrendo o
JSON público: seed e solução (MP16/MP17/MP18/MP19) nunca saem da
simulação/servidor; a prévia de trajetória do MP17 é pública por
desenho.

## Validação executada no fechamento (números próprios)

- Git: `main` local em `4169936` antes do fechamento, árvore limpa,
  4 commits à frente de `origin/main` (`e0c1d1e`); remoto conferido
  no push do fechamento.
- Import headless, 2 passadas lidas: exit 0 nas duas, sem `ERROR`
  nem `WARNING`.
- `--check-only` nos **84 scripts** `game/**/*.gd`: exit 0 em todos,
  sem erro de parse/`SCRIPT ERROR`; 4 arquivos da arena emitem os
  avisos conhecidos de recursos vazados no exit (pré-existentes).
- Suíte de puzzles (`puzzle_expansion_tests.tscn`): **453/453**,
  exit 0, na execução de fechamento — inclui, por tipo novo, seeds
  0–99 reproduzíveis/diversas/solucionáveis nas três dificuldades,
  regras e bordas, entrada inválida, concorrência serializada,
  expiração pelo prazo do servidor, recompensa única, sigilo fora do
  JSON público, solo completo com pausa/reabertura e rede com
  4 peers contribuindo fora da vez + replay + reconexão. O flaky
  temporal pré-existente do MP06 **não apareceu** nesta execução.
- Harness solo (`test_runner.tscn`): **95/95**, exit 0, sem
  `SCRIPT ERROR`.
- Sonda de performance (Xvfb, 300 frames por cena): draw calls
  médios **79,0** (arena vazia) e **110,0** (estresse de peças),
  contra baseline conhecida 79/110,6 — sem regressão. Tempos de
  frame do ambiente de software não são medição de aparelho.
- Export Web (`--export-release "Web"`): exit 0; HTTP local via
  `python3 -m http.server` + curl: `index.html`, `index.js`,
  `index.wasm` e `index.pck` todos **200** (`index.pck`
  2.118.528 B, `index.wasm` 39.514.754 B, MIME do WASM
  `application/wasm`).
- Screenshots dos quatro tipos (solo desktop e layout lateral de
  rede, 1280×720) geradas nas etapas do lote:
  `docs/art/puzzles-mp16-forja-{desktop,rede}.png`,
  `puzzles-mp17-cogumelo-{desktop,rede}.png`,
  `puzzles-mp18-cavaleiro-{desktop,rede}.png` e
  `puzzles-mp19-ordenacao-{desktop,rede}.png`.

## Limitações

Headless/Xvfb com renderização por software: não valida FPS, toque,
legibilidade nem áudio no iPhone XR/Safari real, nem partida LAN com
pessoas ou compreensão/diversão em playtest. Dificuldades
média/difícil estão testadas por parâmetros, mas não são selecionadas
em jogo — dificuldade por fase/catálogo elegível (seleção com filtro
bioma/dificuldade/modo e bolsa embaralhada) é a próxima entrega. Gate
da Fase 4 inalterado: aguarda o proprietário (iPhone XR real, LAN com
pessoas até 4 incluindo reconexão, playtest com 5 pessoas, navegador
desktop de referência, decisões D5/D9/D10).
