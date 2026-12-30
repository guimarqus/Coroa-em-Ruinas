# Evidência 44 — Puzzles MP12–MP15 (lote de variedade)

Data: 2026-12-30. Ambiente do agente (headless/Xvfb, renderização por
software) — **não** é iPhone XR, navegador real nem playtest com pessoas.
Godot 4.7.2-stable. Versão do jogo: `0.6.4-puzzles-mp12-mp15`, sobre
`bd087ba` (0.6.3, lote MP08–MP11). Commits do lote: `8152d0f` (MP12),
`81b58c9` (MP13), `d571135` (MP14), `8064f6d` (MP15) + commit de
fechamento (docs/versão/esta evidência).

## O que foi entregue

Quatro tipos novos integrados ao marco de 40% e à seleção
anti-repetição, que passa a ter **16 tipos** (memória de runas +
MP01–MP15). Solo pausa a construção sem limite de tempo; em rede o
painel é não modal, o prazo é do servidor (90 s nos quatro tipos), as
ações são idempotentes (action_id monotônico, concorrência
serializada) e a recompensa é única. Protocolo inalterado: só ações
novas no mesmo envelope `puzzle_action`; cliente só envia intenções.
+300/+500 e a fórmula de pontuação intactos. Dificuldades
média/difícil dos quatro tipos são parâmetros testados, ainda não
selecionados em jogo.

- **MP12 Coroa Simétrica** (`symmetric_crown`, escolha da próxima
  peça): grade 4×4 com eixo vertical ou horizontal sorteado pela
  seed, metade de referência fixa e lado editável incompleto que
  alterna vazio/◆ losango/★ estrela ao toque; vitória é o espelho
  exato, com contagem pública de células certas como feedback.
  Decisão: prêmio é **escolha da próxima peça** (`choose_next`, como
  MP03), sem pontos extras. Média (grade irregular, 3 símbolos),
  difícil (dois eixos, setas orientadas que invertem no espelho) e
  eixo central ímpar por parâmetros.
- **MP13 Portal das Sombras** (`shadow_portals`, +300): grade 5×5,
  3 pares de portais (glifo+número+nome), caminho ortogonal por
  toque-a-toque, arraste ou teclado, sem cruzar caminho/obstáculo/
  portal alheio; desfazer segmento e limpar par; seleção do par é
  estado compartilhado da sessão. Decisões: prêmio **+300 pontos**
  (não há moeda de cristais) e preencher todas as células **não** é
  objetivo. Geração por caminhos-solução disjuntos com busca com
  retrocesso e teto de nós. Média (6×6, 5 pares) e difícil (7×6,
  5 pares, obstáculos) por parâmetros.
- **MP14 Gravidade Perdida** (`lost_gravity`, +300): grade 6×5,
  6 pedras ▣ e 1 poço ○; escolher uma seta (cruz de botões,
  setas/WASD ou deslize) faz o cristal ◆ deslizar até pedra ou
  borda, a saída ★ é ponto de parada, poço devolve o cristal ao
  início ◇ sem falhar e bloqueio imediato não gasta mudança.
  Geração validada por BFS sobre posição+gravidade, solução entre
  3 e 8 mudanças. Decisão: prêmio **+300 pontos** — sem aprovação
  para alterar a gravidade da arena e com o Tempo Arcano do MP06
  já cobrindo queda lenta, nenhum efeito novo na simulação. Média
  (7×6) e difícil (7×6 com limite de mudanças) por parâmetros.
- **MP15 Grimório Rasgado** (`torn_grimoire`, +300): ilustração
  original desenhada por formas próprias (lua/estrela/coroa/torre/
  árvore/cogumelo/colina/flor/nuvem/cristal sobre tons de
  céu/meio/chão — nenhuma imagem externa), grade 3×2 com prévia
  reduzida sempre visível e bandeja de fragmentos embaralhados;
  tocar seleciona (contorno duplo), tocar na célula encaixa
  (ocupante volta à bandeja), tocar noutra célula troca, tocar na
  bandeja devolve; botões focáveis (Tab+Enter). Cada fragmento tem
  motivo, tom e marcas de recorte ▲◆■ nas bordas (vizinhos
  partilham a marca do lado comum; borda externa sem marca);
  vitória compara conteúdo, então fragmentos idênticos são
  intercambiáveis. Decisões: prêmio **+300 pontos** (não há baú
  nem cosmético no jogo) e prévia visível em todas as dificuldades
  para não virar puzzle de memória. Média (3×3) e difícil (4×4 com
  rotação de fragmentos — girado não conta como certo, botão ↻/
  tecla R) por parâmetros.

Sigilos fora do estado público nos quatro tipos, testados varrendo o
JSON público: seed e solução (MP12/MP13/MP14) e seed, solução e mapa
fragmento→casa (MP15; a prévia é pública por desenho) nunca saem da
simulação/servidor.

## Validação executada no fechamento (números próprios)

- Git: `main` local em `8064f6d` antes do fechamento, árvore limpa;
  remoto conferido no push do fechamento.
- Import headless, 2 passadas lidas: exit 0 nas duas, sem `ERROR`
  nem `WARNING`.
- `--check-only` nos **76 scripts** `game/**/*.gd`: exit 0 em todos,
  sem erro de parse/`SCRIPT ERROR`; 4 arquivos da arena emitem os
  avisos conhecidos de recursos vazados no exit (pré-existentes).
- Suíte de puzzles (`puzzle_expansion_tests.tscn`): **333/333**,
  exit 0, na execução de fechamento — inclui, por tipo novo, seeds
  0–99 reproduzíveis/diversas/solucionáveis nas três dificuldades,
  regras e bordas, entrada inválida, concorrência serializada,
  expiração pelo prazo do servidor, recompensa única, sigilo fora
  do JSON público, solo completo com pausa/reabertura e rede com
  4 peers contribuindo fora da vez + replay + reconexão. O flaky
  temporal pré-existente do MP06 **não apareceu** nas execuções
  deste fechamento (a primeira execução da etapa MP15 teve 1 falha
  numa asserção nova do próprio teste da vista — maiúscula em
  "Marcas" — corrigida no teste; as execuções seguintes fecharam
  333/333).
- Harness solo (`test_runner.tscn`): **95/95**, exit 0, sem
  `SCRIPT ERROR` (avisos de recursos no exit como acima).
- Sonda de performance (Xvfb, 300 frames por cena): draw calls
  médios **79,0** (arena vazia) e **110,0** (estresse de peças),
  contra baseline conhecida 79/110,6 — sem regressão. Tempos de
  frame do ambiente de software não são medição de aparelho.
- Export Web (`--export-release "Web"`): exit 0; HTTP local via
  `python3 -m http.server` + curl: `index.html`, `index.js`,
  `index.wasm` e `index.pck` todos **200** (`index.pck`
  2.037.916 B, `index.wasm` 39.514.754 B, MIME do WASM
  `application/wasm`).
- Screenshots conferidas visualmente (solo parcial e layout lateral
  de rede, 1280×720): `docs/art/puzzles-mp12-simetrica-{desktop,rede}.png`,
  `puzzles-mp13-portais-{desktop,rede}.png`,
  `puzzles-mp14-gravidade-{desktop,rede}.png` e
  `puzzles-mp15-grimorio-{desktop,rede}.png`. No MP15 o painel de
  rede inicialmente estourava os 720 px (rodapé cortado); prévia,
  tiles e legenda foram reduzidos e a recaptura mostra o rodapé
  inteiro nos dois layouts.

## Limitações

Headless/Xvfb com renderização por software: não valida FPS, toque,
legibilidade nem áudio no iPhone XR/Safari real, nem partida LAN com
pessoas ou compreensão/diversão em playtest. Dificuldades
média/difícil estão testadas por parâmetros, mas não são
selecionadas em jogo (dificuldade por fase/catálogo elegível é a
entrega seguinte ao lote MP16–MP19). Gate da Fase 4 inalterado:
aguarda o proprietário (iPhone XR real, LAN com pessoas até 4
incluindo reconexão, playtest com 5 pessoas, navegador desktop de
referência, decisões D5/D9/D10).
