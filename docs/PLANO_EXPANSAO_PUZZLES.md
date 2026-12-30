# Auditoria e plano de expansão do sistema de puzzles

Data: 2026-12-30  
Base auditada: branch `main`, HEAD `2ba6461` (`Etapa E: validacao final, fechamento da auditoria e versao 0.5.2-pos-auditoria`)  
Especificação: `COROA_EM_RUINAS_ESPECIFICACAO_PUZZLES.md`, versão 1.0, 2026-12-30

## 0. Estado em 2026-12-30 — expansão de minipuzzles fechada (`0.7.0-puzzles-catalogo`)

**Dificuldade por fase e catálogo elegível entregues** (2026-12-30,
evidência `docs/evidencias/46-puzzles-dificuldade-catalogo.md`):
catálogo orientado a dados (elegibilidade e presets médio/difícil na
definição Resource de cada um dos 20 tipos), seleção por bolsa
embaralhada com filtro bioma/dificuldade/modo/jogadores e fallback
declarado (dificuldade → bioma → jogadores → memória), dificuldade
por fase **fase 1 fácil / fase 2 média / fase 3 difícil** solo e rede
(decisão do pedido do proprietário, divergindo da sugestão anterior
de fase 3 média — presets difíceis completados e testados). MP06
sempre fácil em rede: médio/difícil reprovam o critério do ADR-0009 a
300 ms. Prazo/recompensa não variam com a dificuldade (spec não
diferencia). Validação headless/Xvfb: puzzles 470/470, solo 95/95,
rede fase3 8/8, draw calls 79,0/104,4, export Web + HTTP local 200.
**Resta da especificação só o bloqueado pelo gate da Fase 4**
(PF01–PF10, eventos, materiais novos, combos, coop exclusivo,
biomas/chefes) e a validação real (iPhone XR, LAN com pessoas,
playtest). O histórico dos lotes abaixo fica como registro.

### Lotes anteriores — MP16–MP19 entregue (`0.6.5-puzzles-mp16-mp19`), fecha MP01–MP19

Lote de variedade MP08–MP11 fechado em 2026-12-30 (commits `534df51`
Jardim, `88ad2cc` Labirinto, `955c103` Runas Amaldiçoadas, `48c05a0`
Peça Intrusa; evidência `docs/evidencias/43-puzzles-mp08-mp11.md`).
A seleção anti-repetição tem agora **12 tipos** (memória de runas +
MP01–MP11 exceto numeração da especificação). Decisões do lote:

- **MP08 Jardim Encantado** (`enchanted_garden`, recarga elemental):
  grade de canais/comportas com estoque limitado; o consumo é
  **demandas das plantas regadas (uma vez cada) + canais abertos com
  água** — abrir tudo estoura o estoque, tronco compartilhado
  economiza. Gerador validado por solver (rede mínima conferida com
  força bruta em teste).
- **MP09 Labirinto Arcano** (`arcane_maze`): BFS sobre
  posição+inventário (chave/porta nos parâmetros difíceis); parede
  **não consome** movimento. Recompensa nova **Visão do futuro**
  (`reveal_next`): revela as 3 próximas peças da fila no HUD até
  serem usadas, sem alterar a fila; em rede vai no snapshot do HUD
  (ver `docs/MULTIPLAYER.md`).
- **MP10 Runas Amaldiçoadas** (`cursed_runes`, +300): lights-out
  3×3 (médio/difícil por parâmetros), toque alterna a cruz;
  **selecionar-confirmar** — o primeiro toque mostra a prévia da
  cruz e o segundo na mesma runa confirma, evitando toque acidental
  em rede.
- **MP11 Peça Intrusa** (`odd_piece`, +300): 3 rodadas, 5 famílias
  de regras (lados, preenchimento, alternado ABAB, contagem, curvas
  × retos), intrusa única por construção; **erro explica a regra e
  avança a rodada** sem tirar acertos nem travar (primeira resposta
  válida decide a rodada em rede).

**MP12 Coroa Simétrica entregue** (2026-12-30, primeira etapa do
lote MP12–MP15 aprovado; sem bump de versão nem fechamento do lote):
grade 4×4 com eixo vertical ou horizontal sorteado pela seed,
metade de referência fixa e lado editável incompleto que alterna
vazio/◆ losango/★ estrela ao toque; vitória é o espelho exato da
referência. Decisões (ambiguidade da especificação "escolha próxima
peça ou pontos" e do lado incompleto): prêmio é **escolha da
próxima peça** (`choose_next`, como MP03, sem pontos extras);
editável começa com células já certas e pelo menos 4 erradas, com
contagem pública de células certas como feedback; prazo de rede
90 s. Média (grade irregular simétrica, 3 símbolos), difícil (dois
eixos — referência no canto superior esquerdo, editável no
inferior direito — e setas orientadas que invertem o sentido no
espelho, regra mostrada na vista) e eixo central ímpar são só
parâmetros testados, ainda não selecionados em jogo. Seleção
anti-repetição com **13 tipos**. Restam MP13–MP15 neste lote.

**MP13 Portal das Sombras entregue** (2026-12-30, segunda etapa do
lote MP12–MP15 aprovado; sem bump de versão nem fechamento do lote):
grade 5×5 com 3 pares de portais (glifo+número+nome), caminho
ortogonal desenhado por toque-a-toque, arraste ou teclado, sem
cruzar caminho/obstáculo/portal alheio; desfazer segmento e limpar
par; seleção do par é estado compartilhado da sessão (rede
serializada pelo servidor). Decisões (ambiguidade da especificação
"cristais/pontos" e do preenchimento): prêmio é **+300 pontos**
(`points`, como MP10/MP11 — não há moeda de cristais no jogo), sem
pontos extras; preencher todas as células **não** é objetivo (a
especificação só pede com objetivo explícito), vence conectar todos
os pares; prazo de rede 90 s. Geração por caminhos-solução
disjuntos (busca com retrocesso e teto de nós, extremos a distância
≥ 3), solução/seed fora do estado público. Média (6×6, 5 pares) e
difícil (7×6, 5 pares, obstáculos ▣) são só parâmetros testados,
ainda não selecionados em jogo. Seleção anti-repetição com **14
tipos**. Restam MP14–MP15 neste lote.

**MP14 Gravidade Perdida entregue** (2026-12-30, terceira etapa do
lote MP12–MP15 aprovado; sem bump de versão nem fechamento do
lote): grade 6×5 com 6 pedras ▣ e 1 poço ○; escolher uma seta faz
o cristal ◆ deslizar até pedra ou borda, a saída ★ é ponto de
parada (regra explícita da especificação), poço devolve o cristal
ao início ◇ sem falhar e bloqueio imediato não gasta mudança
(feedback sincronizado, como a parede do MP09). Geração por seed
validada por BFS sobre posição+gravidade, solução entre 3 e 8
mudanças, solução/seed fora do estado público; prazo de rede 90 s.
Decisão (ambiguidade "benefício arcano, não alterar gravidade da
arena sem aprovação"): prêmio é **+300 pontos** (`points`, como
MP10/MP11/MP13) — sem aprovação para mexer na gravidade da arena
e com o Tempo Arcano do MP06 já cobrindo queda lenta, nenhum
efeito novo na simulação. Média (7×6, 9 pedras, 2 poços) e difícil
(7×6, 11 pedras, 3 poços, limite de mudanças = 150% da solução +
folga, nunca abaixo de solução + 4) são só parâmetros testados,
ainda não selecionados em jogo. Seleção anti-repetição com **15
tipos**. Resta MP15 neste lote.

**MP15 Grimório Rasgado entregue** (2026-12-30, quarta e última
etapa do lote MP12–MP15 aprovado; fechamento do lote no commit
seguinte): ilustração original desenhada por formas próprias
(lua/estrela/coroa/torre/árvore/cogumelo/colina/flor/nuvem/cristal
sobre tons de céu/meio/chão — nenhuma imagem externa), grade 3×2
com prévia reduzida sempre visível e bandeja de fragmentos
embaralhados; tocar seleciona, tocar na célula encaixa (ocupante
volta à bandeja), tocar noutra célula troca e tocar na bandeja
devolve. Cada fragmento tem motivo, tom e marcas de recorte
▲◆■ nas bordas (vizinhos partilham a marca do lado comum, borda
externa sem marca); vitória compara conteúdo, então fragmentos
idênticos são intercambiáveis. Decisões (ambiguidade da
especificação "baú, fragmento cosmético ou pontos" e da referência
nos níveis maiores): prêmio é **+300 pontos** (`points`, como
MP10/MP11/MP13/MP14 — não há baú nem cosmético no jogo) e a
prévia fica visível em todas as dificuldades para não virar
puzzle de memória; prazo de rede 90 s. Média (3×3) e difícil
(4×4 com rotação de fragmentos — girado não conta como certo,
botão ↻/tecla R) são só parâmetros testados, ainda não
selecionados em jogo. Seleção anti-repetição com **16 tipos**.

**Fechamento do lote MP12–MP15** (2026-12-30, versão
`0.6.4-puzzles-mp12-mp15`, evidência
`docs/evidencias/44-puzzles-mp12-mp15.md`): os quatro tipos
integrados ao marco de 40% (solo pausa sem limite; rede não modal
com prazo do servidor de 90 s, ações idempotentes, recompensa
única; protocolo inalterado, só ações novas no mesmo envelope).
**Fechamento do lote MP16–MP19** (2026-12-30, versão
`0.6.5-puzzles-mp16-mp19`, evidência
`docs/evidencias/45-puzzles-mp16-mp19.md`): os quatro tipos
integrados ao marco de 40% nos mesmos termos (prazo de rede de
90 s, ações idempotentes, recompensa única; protocolo inalterado,
só ações novas no mesmo envelope — a única mudança de núcleo é a
resolução por passagem de tempo do MP16 difícil: `PuzzleRun.expire`
transiciona SOLVED pelo relógio da simulação/servidor e a recompensa
idempotente é concedida no tick ou na ação seguinte). Seleção
anti-repetição com **20 tipos**: os 19 minipuzzles da especificação
(MP01–MP19) mais a memória de runas. Decisões do lote: +300 no
lugar de reforço temporário (MP16) e escudo (MP17) inexistentes no
jogo; escolha da próxima peça no MP18; estabilidade de 1 s do MP16
julgada só pelo relógio do servidor (ADR-0009).
**MP16 Forja Ancestral entregue** (2026-12-30, primeira etapa do
lote MP16–MP19 aprovado; sem bump de versão nem fechamento do
lote): três indicadores 0–100 (Calor ▲, Pressão ●, Fluxo mágico
✦) com botões grandes −/+ (teclas Q/A, W/S, E/D), faixa-alvo
dourada hachurada e estado nomeado abaixo ↓/na faixa ✓/acima ↑ —
nunca só cor. Fácil independente (passo 10, faixa de largura 20,
4–8 ajustes líquidos, pelo menos dois fora da faixa ao nascer);
geração a partir de estado alcançável (centros menos a solução
líquida, conferida por simulação discreta sem clamp e por BFS nos
testes), seed/solução fora do estado público. Decisão
(ambiguidade da especificação "reforço temporário"): prêmio é
**+300 pontos** (`points`, como MP13/MP14/MP15) — não há sistema
de reforço de estabilidade no jogo e criar um mexeria na
simulação sem aprovação/balanceamento; prazo de rede 90 s. Média
(acoplamento conhecido de 5: Calor empurra a Pressão, Pressão
estrangula o Fluxo, Fluxo esfria o Calor; inverter o ajuste
inverte o efeito) e difícil (passo 5, faixa de largura 10,
acoplamento de 5, limite de ajustes de 150% da solução + folga e
estabilidade de 1 s com os três na faixa, julgada só pelo relógio
da simulação/servidor via `advance_time` — ADR-0009; o cliente só
reenvia a intenção `hold`) são só parâmetros testados, ainda não
selecionados em jogo. Para a estabilidade fechar o ciclo, o
`PuzzleRun.expire` passou a transicionar SOLVED por passagem de
tempo e a simulação concede a recompensa (idempotente) no tick ou
na ação seguinte. Seleção anti-repetição com **17 tipos**.
**MP17 Proteja o Cogumelo entregue** (2026-12-30, segunda etapa do
lote MP16–MP19; sem bump de versão nem fechamento do lote): arena
lógica independente 7×5 (nunca o mundo físico da torre), esferas ●
numeradas com trajetória prevista tracejada com setas rumo ao
cogumelo de chapéu vermelho desenhado por formas, pedras ▣ fora da
prévia e estoque de barreiras em células discretas com rotação
vertical/horizontal (toque coloca, toque na barreira gira, modo
Remover retira; setas/WASD + Espaço/R/X/Enter no teclado). Regra
explícita na vista: barreira é um segmento — perpendicular bloqueia,
paralela passa ao lado, diagonal ricocheteia invertendo a
componente perpendicular; paredes do topo/base ricocheteiam e as
laterais são abertas. O jogador monta e confirma a simulação
lógica determinística julgada na sessão/servidor; falhar mantém a
montagem para ajustar e confirmar de novo sem custo. Fácil: uma
trajetória ortogonal, estoque de 2 barreiras; geração a partir de
solução de referência conferida por simulação (sozinha e em
conjunto, sem interferência) e por busca independente de
subconjuntos nos testes, seed/solução fora do estado público
(prévia é pública por desenho). Decisão (ambiguidade da
especificação "escudo"): prêmio é **+300 pontos** (`points`, como
MP13–MP16) — não há sistema de escudo no jogo e criar um mexeria
na simulação sem aprovação/balanceamento; prazo de rede 90 s.
Média (duas trajetórias ortogonais, estoque de 2) e difícil (duas
trajetórias diagonais com ricochete nas paredes, estoque de 3) são
só parâmetros testados, ainda não selecionados em jogo. Seleção
anti-repetição com **18 tipos**. Restam MP18–MP19 neste lote.
**MP18 Caminho do Cavaleiro entregue** (2026-12-30, terceira etapa
do lote MP16–MP19; sem bump de versão nem fechamento do lote):
grade 3×3 em que todas as casas livres ◆ são obrigatórias —
passar por cada uma exatamente uma vez, só para vizinhas
ortogonais (o nome não impõe regra de xadrez), terminando na
chegada ★ como última casa (pisar cedo é recusado com
explicação); tocar na próxima casa, arrastar o caminho (arrastar
de volta desfaz), setas/WASD e botão/tecla de desfazer sem
penalidade; casa visitada mostra o número da ordem, próximo passo
possível tem contorno e passo que corta casas restantes ou entra
em beco avisa para desfazer sem falhar. Geração constrói um
percurso simples válido cobrindo todas as casas livres (busca com
Warnsdorff, poda de conexão e orçamento de nós; fallback em
serpentina) e apresenta as casas correspondentes, com início e
chegada nas pontas do percurso; solução/seed fora do estado
público. Decisão (ambiguidade da especificação "próxima peça/
pontos"): prêmio é **escolha da próxima peça** (`choose_next`,
como MP03/MP12 — o mecanismo já existe no jogo), sem pontos
extras; prazo de rede 90 s. Médio (4×4), difícil (5×4 com 4
pedras ▣ e desvios) e a variante de salto em L (5×5,
`knight_jump`, ensinada na legenda e por contorno das casas
alcançáveis; sem arraste/setas) são só parâmetros testados, ainda
não selecionados em jogo. Seleção anti-repetição com **19
tipos**. Resta MP19 neste lote.
**MP19 Ordenação Elemental entregue** (2026-12-30, quarta e última
etapa do lote MP16–MP19; sem bump de versão nem fechamento do
lote — fechamento é a etapa seguinte): recipientes sem rótulo de
capacidade 4, 3 elementos no fácil (▲ Fogo, ● Gelo, ■ Natureza —
glifo+nome+cor) e 2 recipientes auxiliares; tocar na origem
(marcador ▼, destinos legais ◇) e no destino transfere só o
cristal do topo (regra exibida) para recipiente vazio ou com o
mesmo elemento no topo, teclas 1–7 equivalentes, desfazer sem
penalidade e beco sem movimentos avisa sem falhar; vitória é cada
elemento agrupado num único recipiente (✓), cristais conservados.
Geração por embaralhamento reversível a partir do estado agrupado
(cada passo só tira topo cujo segundo cristal é igual, logo a
sequência inversa é solução legal garantida; exige recipientes
mistos e nenhum já completo), solução/seed fora do estado público
e seleção de origem compartilhada serializada pelo servidor.
Decisão (ambiguidade da especificação "pontos ou escolha da
próxima peça"): prêmio é **+300 pontos** (`points`, como
MP13–MP17 — a escolha da próxima peça já foi o prêmio do MP18);
prazo de rede 90 s. Médio (4 elementos ★ Arcano, 2 auxiliares),
difícil (5 elementos ☾ Lua, 1 auxiliar — menos espaço livre) e
capacidade 3 são só parâmetros testados, ainda não selecionados
em jogo. Seleção anti-repetição com **20 tipos** — fecha os 19
minipuzzles da especificação (MP01–MP19) mais a memória de runas.

Validação final no ambiente do agente (headless/Xvfb — não é
aparelho real): import 2 passadas limpas, `--check-only` nos 84
scripts sem erro de parse, suíte de puzzles **453/453**, harness
solo **95/95**, draw calls 79,0/110,0 sem regressão vs. baseline
79/110,6, export Web + HTTP local 200, screenshots desktop/rede
dos quatro tipos geradas nas etapas do lote. Próxima entrega:
**dificuldade por fase/catálogo elegível** (detalhe abaixo). Gate
da Fase 4 inalterado.

Sigilos fora do estado público testados nos tipos MP08–MP19
(seed, solução, regra/alvo da rodada atual, mapa fragmento→casa).
Suíte de puzzles **227/227** e harness solo **95/95** no fechamento
do lote MP08–MP11 (evidência 43), **333/333** + **95/95** no
fechamento do lote MP12–MP15 (evidência 44) e **453/453** + **95/95**
no fechamento do lote MP16–MP19 (evidência 45; limitações:
headless/Xvfb, sem aparelho real nem playtest).

### Próxima entrega detalhada — dificuldade por fase/catálogo elegível

Conforme spec §3 ("selecionar desafio elegível para bioma,
dificuldade, modo e quantidade de jogadores; bolsa embaralhada ou
histórico recente, não sorteio independente puro") e o Pacote 6
deste plano. Escopo da entrega, sem mudar o marco de 40%, +300/+500
nem a fórmula de pontuação:

1. **Metadados de elegibilidade na definição** de cada um dos 20
   tipos: biomas elegíveis, modos (solo/rede), mínimo/máximo de
   jogadores e dificuldades suportadas (fácil/média/difícil — os
   parâmetros médio/difícil já testados por tipo passam a ser
   selecionáveis). Registro explícito em tempo de edição, sem listar
   pastas em runtime.
2. **Filtro de seleção**: dado (bioma da fase, modo, nº de
   jogadores, dificuldade-alvo), o catálogo elegível é o subconjunto
   que satisfaz todos os filtros; tipo sem suporte a rede ou a uma
   dificuldade nunca é sorteado fora do seu suporte. Fallback
   declarado se o filtro esvaziar o catálogo (relaxar dificuldade
   antes de bioma/modo; nunca sortear tipo incompatível com o modo).
3. **Dificuldade por fase**: fase 1 → fácil; fases 2–3 sobem para
   média (e difícil só onde os parâmetros já estão testados),
   escalando também circuito/balança/encaixe; em rede, considerar o
   nº de jogadores (mais jogadores não encurta prazo sem teste de
   justiça). Duração esperada da spec §3 não vira deadline solo.
4. **Bolsa embaralhada anti-repetição**: substituir o ciclo
   determinístico por histórico por uma bolsa embaralhada dos tipos
   elegíveis (semente da partida/servidor, reproduzível em teste):
   cada tipo elegível aparece uma vez antes de repetir; ao
   reembaralhar, o primeiro da bolsa nova não repete o último da
   anterior. Histórico recente continua registrado para auditoria.
5. **Testes**: elegibilidade por filtro (nenhum tipo fora do
   suporte), bolsa sem repetição até esgotar e sem repetição na
   virada, fallback de filtro vazio, dificuldade aplicada por fase
   (parâmetros médios/difíceis gerando níveis solucionáveis nas
   seeds), regressão solo/rede dos 20 tipos e recompensa idempotente
   inalterada. Screenshot/evidência do fechamento como nos lotes.
6. **Fora do escopo**: PF01–PF10, eventos, materiais, combos e
   qualquer conteúdo de fase nova (gate da Fase 4); recompensas
   novas (escudo/reforço/bênção) só com aprovação/balanceamento.

### Histórico do §0 — auditoria do commit 7db20ba e entrega MP04/MP07

O proprietário pediu explicitamente continuar a expansão de puzzles
("Analise o estado atual do novo commit e veja o que já foi feito e o
que falta e continue"). Pela regra de que decisões explícitas do
proprietário prevalecem, a expansão de puzzles prossegue **sem** abrir
a Fase 4: bioma completo, Rei Cogumelo e demais conteúdo de fase
continuam aguardando o gate (iPhone XR real, LAN com pessoas, playtest
5 pessoas, D5/D9/D10). Puzzles físicos PF01–PF10 são conteúdo de fase
nova e também aguardam o gate; minipuzzles lógicos integrados às fases
existentes são o escopo autorizado desta expansão.

### O que o commit 7db20ba entregou (auditado, evidência 40)

Base modular (`PuzzleRegistry`/`PuzzleRun` autoritativa com
instance/revision/action_id idempotente/deadline do servidor/
recompensa uma vez), MP01 Circuito, MP02 Balança, MP03 Encaixe,
seleção anti-repetição por histórico, painel solo com pausa e rede não
modal, snapshot com tabuleiro compactado por revisão, suíte
`puzzle_expansion_tests`. Conformidade: sessões puras tipadas,
simulação × apresentação separados, cliente só envia intenções
validadas (SafeConvert/limites do servidor herdados), sem `_draw` por
frame, mundo lógico 1280×720, glifos das fontes embutidas, nenhuma
funcionalidade removida, +300/+500 e fórmula de pontuação intactos.
Desvios corrigidos em `bd578e4`: revisão estrita punia concorrência
legítima; painel estourava os 720 px (rodapé cortado); prévia de
arraste do Encaixe com giro incoerente; fragilidade intermitente do
roteiro party-3 (7/8 na suíte fase3, sessão isolada verde).

### Matriz especificação × implementação (2026-12-30)

| Requisito (spec) | Estado | Observação |
|---|---|---|
| Base modular, lifecycle, recompensa idempotente (§8–§9) | Feito | Sem LOCKED/AVAILABLE formais; estados ACTIVE→SOLVED→REWARDED/FAILED/SKIPPED/CANCELLED |
| Seleção anti-repetição (§3) | Feito | 20 tipos (MP01–MP19 + memória); catálogo elegível + bolsa embaralhada com filtro bioma/dificuldade/modo/jogadores e fallback declarado (evidência 46) |
| MP01 Circuito P1 | Feito (fácil/médio/difícil por fase) | Gerador validado 3×3/4×4/5×5 em teste; em jogo só 3×3, sem obstáculos |
| MP02 Balança P1 | Feito (fácil/médio/difícil por fase) | Estoque/pesos fixos, alvo solucionável por construção; sem balança dupla/braços, sem gráfico de inclinação |
| MP03 Encaixe P1 | Feito (fácil/médio/difícil por fase) | Nível fixo 3 fragmentos; sem variantes 4–6 peças/espelho |
| MP04 Alquimia P2 | Feito (fácil/médio/difícil por fase) | 4 receitas comutativas, pista, erro sem punição; sem receita de 3 ingredientes/intermediária |
| MP07 Espelhos P2 | Feito (fácil/médio/difícil por fase) | 3 níveis curados 4×4; sem divisores/canais múltiplos |
| MP05 Fechadura P2 | Feito (fácil/médio/difícil por fase) | 3 posições/4 símbolos sem repetição, 8 tentativas, segredo só na simulação/servidor (teste varre o JSON público); média/difícil só por parâmetros |
| MP06 Reflexo P2 | Feito (fácil/médio/difícil por fase) | Julgamento do servidor com tolerância de 75 ms (ADR-0009); justo com 0/150/300 ms em teste, entra na seleção online; acessível solo sem limite de tentativas |
| MP08 Jardim Encantado | Feito (fácil/médio/difícil por fase) | Grade 5×4, 1 fonte/3 plantas, consumo = demandas + canais com água, estoque com folga 2; médio/difícil por parâmetros (2 fontes testadas) |
| MP09 Labirinto Arcano | Feito (fácil/médio/difícil por fase) | 7×5 sem limite de movimentos no fácil; chave/porta e limite só nos parâmetros médio/difícil, BFS posição+inventário |
| MP10 Runas Amaldiçoadas | Feito (fácil/médio/difícil por fase) | Lights-out 3×3 selecionar-confirmar com prévia; 4×4/5×5 por parâmetros |
| MP11 Peça Intrusa | Feito (fácil/médio/difícil por fase) | 3 rodadas × 6 peças, 5 famílias curadas, erro explica e avança; 7–8 peças por parâmetros |
| MP12 Coroa Simétrica | Feito (fácil/médio/difícil por fase) | 4×4, eixo vertical/horizontal pela seed, escolha da próxima peça; irregular/dois eixos/setas orientadas por parâmetros |
| MP13 Portal das Sombras | Feito (fácil/médio/difícil por fase) | 5×5, 3 pares, toque/arraste/teclado, desfazer/limpar, +300; 6×6/5 pares e 7×6 com obstáculos por parâmetros |
| MP14 Gravidade Perdida | Feito (fácil/médio/difícil por fase) | 6×5, deslize até pedra/borda, saída é parada, poço volta ao início, +300; 7×6 e limite de mudanças por parâmetros |
| MP15 Grimório Rasgado | Feito (fácil/médio/difícil por fase) | 3×2 bandeja+grade+prévia, marcas de borda, equivalentes intercambiáveis, +300; 3×3 e 4×4 com rotação por parâmetros |
| MP16 Forja Ancestral | Feito (fácil/médio/difícil por fase) | 3 indicadores independentes, passo 10, faixa 20, +300; acoplamento/limite/estabilidade 1 s (relógio do servidor) por parâmetros |
| MP17 Proteja o Cogumelo | Feito (fácil/médio/difícil por fase) | Arena lógica 7×5, 1 trajetória ortogonal, estoque de 2 barreiras com rotação, montar+confirmar simulação, repetir sem custo, +300; 2 trajetórias e ricochetes diagonais por parâmetros |
| MP18 Caminho do Cavaleiro | Feito (fácil/médio/difícil por fase) | 3×3 todas as casas uma vez, chegada por último, desfazer livre, escolha da próxima peça; 4×4, 5×4 com pedras e salto em L 5×5 por parâmetros |
| MP19 Ordenação Elemental | Feito (fácil/médio/difícil por fase) | 3 elementos, capacidade 4, 2 auxiliares, topo sobre topo igual ou vazio, embaralhamento reversível, +300; 4/5 elementos e capacidade 3 por parâmetros |
| Dificuldade por fase/jogadores (§3) | Feito | Fase 1 fácil, fase 2 média, fase 3 difícil (solo e rede); presets médio/difícil selecionáveis; MP06 fácil em rede (ADR-0009); prazo/recompensa não variam (spec não diferencia) |
| Recompensas novas (§10) | Parcial | Recarga/reserva/escolha da próxima/+300/Tempo Arcano (MP06)/Visão do futuro (MP09); sem escudo, bênção de equilíbrio etc. |
| Multiplayer autoritativo 1–4 (§9) | Feito p/ tipos atuais | 4 peers testados por tipo; reconexão no meio do puzzle testada; latência artificial de puzzle não medida isolada |
| PF01–PF10 físicos, eventos, materiais, combos, coop exclusivo, chefes (§5–§7) | Falta | Conteúdo de fase nova: aguarda gate da Fase 4 / aprovação de escopo |
| Performance mobile (§8/§11) | Parcial | Draw calls sem regressão em Xvfb; painel aberto/fechado e iPhone XR real pendentes |

### Próximas entregas (ordem e critérios)

1. ~~**MP05 Fechadura dos Cristais**~~ — feito em 2026-12-30
   (`0.6.1-puzzles-mp05`, evidência 41): segredo só na
   simulação/servidor, feedback exato/fora com duplicatas, 8
   tentativas, seed de puzzle com entropia do processo.
2. ~~**MP06 Reflexo Arcano**~~ — feito em 2026-12-30
   (`0.6.2-puzzles-mp06`, ADR-0009, evidência 42): janela julgada só
   pelo relógio do servidor com tolerância fixa de 75 ms, justo com
   0/150/300 ms de atraso artificial em teste (entra na seleção
   online), modo acessível solo sem limite de tentativas.
3. ~~**Variedade MP08–MP11**~~ — feito em 2026-12-30
   (`0.6.3-puzzles-mp08-mp11`, evidência 43): Jardim, Labirinto
   (+ Visão do futuro), Runas Amaldiçoadas e Peça Intrusa; seleção
   anti-repetição com 12 tipos.
   ~~**Variedade MP12–MP15**~~ — feito em 2026-12-30
   (`0.6.4-puzzles-mp12-mp15`, evidência 44): Coroa Simétrica,
   Portal das Sombras, Gravidade Perdida e Grimório Rasgado;
   seleção anti-repetição com 16 tipos.
   ~~**Variedade MP16–MP19**~~ — feito em 2026-12-30
   (`0.6.5-puzzles-mp16-mp19`, evidência 45): Forja Ancestral,
   Proteja o Cogumelo, Caminho do Cavaleiro e Ordenação Elemental;
   seleção anti-repetição com 20 tipos (fecha MP01–MP19).
4. ~~**Dificuldade e catálogo**~~ — feito em 2026-12-30
   (`0.7.0-puzzles-catalogo`, evidência 46): catálogo elegível, bolsa
   embaralhada com fallback, fase 1 fácil/fase 2 média/fase 3
   difícil, MP06 fácil em rede (ADR-0009); marco de 40% e +300/+500
   intactos. Fecha a expansão de minipuzzles.
5. **Validação real** (gate): iPhone XR (FPS/toque/legibilidade dos
   painéis), LAN com pessoas resolvendo puzzle cooperativo, playtest
   de compreensão/diversão; ajustar recompensas/durações com dados.

Cada entrega mantém: código funcional integrado (solo + rede quando a
spec exige), testes novos verdes sem remover os existentes, screenshot
conferida, evidência em `docs/evidencias/`, GDD/BACKLOG/CHANGELOG
atualizados, commits lógicos e push verificado.

## 1. Escopo e estado do gate

As seções 1–9 registram a auditoria e o plano originais (base `2ba6461`); a seção 0 registra o estado após o commit `7db20ba` e a entrega MP04/MP07. A Fase 4 continua aguardando aprovação explícita: a especificação nova não substitui o gate definido em `AGENTS.md`, `GDD.md` e `RELATORIO_FASE_3.md`.

O pedido atual autoriza ler, auditar e planejar a expansão. A autorização para começar implementação de conteúdo da Fase 4 ainda é necessária. Até essa aprovação, este documento serve como plano revisável; nenhum pacote P1 ou fase física começa automaticamente.

## 2. Baseline do repositório

- `git status --short`: `.vs/` e `COROA_EM_RUINAS_ESPECIFICACAO_PUZZLES.md` aparecem como não rastreados. Foram preservados. O arquivo da especificação foi lido integralmente; não foi movido nem adicionado ao Git.
- Branch `main`; HEAD `2ba6461`.
- A árvore contém Godot 4.7.2-stable conforme `project.godot` e documentação de fase. A confirmação do executável neste ambiente não foi necessária para esta auditoria documental.
- As evidências já registradas na auditoria pós-Fase 3 indicam harness solo 95/95, suíte de rede Fase 3 8/8 em três execuções consecutivas, regressão de rede Fase 2 13/13 e medições de performance em ambiente de agente. Esses resultados são evidência histórica documentada, não uma nova execução nesta tarefa.
- Pendente do proprietário: gate da Fase 4 (iPhone XR/Safari real, LAN com pessoas e reconexão, playtest com cinco pessoas, navegador desktop de referência e D5/D9/D10). Não há validação física de mobile nem playtest alegados neste plano.

## 3. Inventário da implementação atual

| Área | Implementado e localizado | Limite atual observado |
|---|---|---|
| Definição | `game/puzzles/puzzle_definition.gd`: Resource com id, tipo, título, instrução, pista, sequência e pontos | Modelo específico para puzzles de sequência; não contém dificuldade, elegibilidade, suporte de modo, seed, tentativas, prazo, tutorial ou recompensa tipada |
| Lógica | `game/puzzles/puzzle_session.gd`: sessão pura de sequência, progresso, tentativa e solução | Só compara runas em ordem; não há interface comum de intenção/estado para famílias de regras diferentes |
| Catálogo | `game/puzzles/rune_catalog.gd`: seis glifos, nomes e cores | Registro de tipos e níveis fixos ainda restrito às runas |
| Conteúdo solo | `game/puzzles/data/durante_fase1.tres` a `durante_fase3.tres`, `entre_fase1.tres`, `entre_fase2.tres` | Memória e ordenação são variantes de uma mecânica, não o catálogo de 19 tipos proposto |
| UI | `game/ui/puzzle/rune_puzzle_panel.gd`: painel reutilizável para memória/ordem | Painel orientado a botões de runa; não comporta naturalmente grade, peças arrastáveis ou vários controles distintos |
| Integração solo | `game/stages/forest_arena/forest_arena.gd` coordena abertura, pausa, recompensa e resultado; `ArenaSimulation` contém regra/marco; `StageDefinition` aponta para Resources | Marco e ciclo de vida implementados para puzzle atual. Abrir painel cria nova `PuzzleSession`; ainda falta lifecycle/instance id geral e gerência anti-repetição |
| Multiplayer | `ArenaSimulation` + `NetSession` mantêm Runas Coletivas autoritativas; cliente envia intenção de runa; puzzle entre fases concede bônus da sala | Estado e protocolo são específicos de runa; sem ações genéricas, revisão/instance id, geração multiplayer ou contrato de segredos para os novos tipos |
| Recompensas e save | +300/recarrega habilidade em puzzle durante; +500 pendente uma vez em puzzle entre fases; bônus persistido no save solo | Recompensas adicionais não existem. A fórmula de pontuação e os +300/+500 devem permanecer inalterados até aprovação de balanceamento |
| Testes | `game/tests/test_runner.gd` cobre lógica, pausa/recompensa, bônus, progressão e regressão solo; `game/tests/run_net_tests.py` cobre rede com bots | Não há testes MP01–MP19, geradores, solver de níveis, estados/ações genéricos, performance de painel de puzzle expandido nem capturas desses puzzles |
| Performance | painel atual é oculto fora de uso; HUD existente usa cache; baseline histórica da Fase 3 registra draw calls e PCK por ambiente | Não há comparação de painel expandido aberto/fechado, memória, custo de abertura repetida ou tráfego de novos estados |

Não foram encontrados implementados MP01–MP19, PF01–PF10, eventos emergenciais novos, materiais novos ou combos elementais. Puzzles físicos futuros precisarão continuar usando a simulação autoritativa de arena, não virar minijogos em grade disfarçados.

## 4. Regras que o plano preserva

1. Preservar memória, ordenação, variantes coletivas, pontuação, save, pausa solo atual e comportamento sem pausa injusta da rede. Melhorias não apagam nem substituem esses caminhos.
2. A arquitetura atual já foi decomposta após auditoria: integrar puzzle pela simulação/serviço e por sinais/intenções, sem voltar a concentrar regra em `ForestArena` ou criar um painel monolítico de condicionais.
3. Regras lógicas ficam em sessões puras e testáveis sem cena. UI apresenta estado e envia intenções. Servidor decide estado e recompensa em rede; o cliente nunca envia vitória, recompensa ou estado arbitrário.
4. Catálogos e Resources são explícitos e carregados em tempo de edição. Nenhum path de script/Resource vem de rede ou save. Estado de execução fica na sessão, não em Resource compartilhado.
5. O mundo permanece 1280×720, stretch `canvas_items`/`keep`, Compatibility, Web sem threads, landscape e pt-BR. Painéis não cobrem controles essenciais nem confundem input de arena e puzzle.
6. Tempo proposto não vira deadline automaticamente. Solo deve oferecer tempo confortável ou opção sem limite quando aplicável; deadlines de rede são controlados pelo servidor e tratados com desconexão/reconexão justa.
7. Conteúdo futuro permanece dentro da visão aprovada; escopo pode ser fatiado, não reduzido. Nenhum custo, hospedagem pública ou nova dependência paga.

## 5. Decisões de produto ainda propostas

Os prêmios e durações da especificação são parâmetros iniciais, não decisões aprovadas. Antes de cada pacote, registrar no GDD apenas depois de aprovação ou playtest que sustente a regra.

| Proposta a validar | Tratamento no plano |
|---|---|
| Recompensa do MP01: recarga elemental ou estabilidade por cerca de 20 s | Escolher uma recompensa principal por definição e declarar duração, alvo e expiração; manter recarga existente como candidata até playtest |
| MP02: recuperar uma perda ou adicionar uma peça | Escolher uma por nível; limitar estoque/fila, sem ressuscitar corpo físico e sem alterar pontuação base |
| MP03: escolher a próxima peça | Exibir opções válidas e conservar contagem/seed da fila; não transformar em peça extra |
| Seleção automática e momento de entrada | Preservar o marco 40% já aprovado. Nova bolsa anti-repetição pode ser proposta/configurada sem mudar regra vigente até validação |
| Multiplayer de cada novo tipo | Não anunciar nem sortear como compatível até passar testes de autoridade, justiça, 1–4 participantes e reconexão |
| Catálogo de níveis e geração | Para primeiro incremento, priorizar níveis fixos com solução conhecida; ativar geradores só com validação determinística e fallback provados |

## 6. Plano por pacotes e gates internos

### Pacote 0 — Auditoria e decisão de entrada (este documento)

**Resultado:** inventário acima, matriz de lacunas e plano por incremento.  
**Aceitação:** estado Git registrado; especificação lida integralmente; decisões e dependências explícitas; nenhuma afirmação de teste novo.  
**Gate:** a auditoria não abre a Fase 4. A implementação de conteúdo fica suspensa até aprovação explícita do proprietário para o escopo/gate da Fase 4.

### Pacote 1 — Base modular, sem remover o caminho de runas

**Objetivo:** acomodar famílias de puzzle sem reescrever o painel atual nem o protocolo todo de uma vez.

1. Extrair contrato mínimo tipado para definição, sessão e ação: id/version, categoria, elegibilidade, modo, estado interno, projeção pública, status e recompensa configurada. Manter `PuzzleDefinition` e `PuzzleSession` compatíveis via adaptação ou migração pequena e explícita; decidir após comparar referências reais.
2. Introduzir registro pré-carregado por id e gerenciador de lifecycle (AVAILABLE/ACTIVE/SOLVED/REWARDED/FAILED/SKIPPED/CANCELLED), com idempotência e cancelamento no reinício/fim. Abrir/fechar UI não cria outra instância.
3. Criar adaptador de recompensa para aplicar o resultado validado exatamente uma vez. Não alterar fórmula existente, bônus de memória/ordenação, save nem consumo de bônus pendente.
4. Definir fronteira de rede para intenções discretas pequenas, revisão/instance id, limite de payload e estado público sem segredos. Provar um fluxo simples em harness local antes de expor um tipo novo.
5. Manter UI em componentes de apresentação compartilháveis e vistas específicas por interação (grade, seletor, barra), com acessibilidade de teclado/toque e captura de input.

**Aceitação/testes:** regressão completa de puzzles existentes solo e rede; lifecycle e cancelamento; duplicata de resultado; abrir/fechar repetido; rede rejeita estado arbitrário/ação atrasada; save e pontuação exatos; nenhum modo anunciado sem suporte. Export Web e comparação de performance tornam-se obrigatórios nos pacotes de conteúdo, não assumidos como aprovados por esse pacote.

### Pacote 2 — P1: três puzzles iniciais

Implementar e polir um por vez, cada um com nível fixo reproduzível e tutorial. A ordem Circuito → Balança → Encaixe é proposta pela dependência de UI/algoritmo crescente; fechar testes de um antes de iniciar o seguinte.

| Tipo | Recorte inicial proposto | Regras que devem passar | Recompensa/tempo |
|---|---|---|---|
| MP01 Circuito de Runas | Tabuleiro pequeno 3×3, um receptor, conectores rotativos; exemplo fixo com solução conhecida. BFS/DFS por conexões recíprocas | Vitória com solução conhecida e alternativa equivalente; saída sem contraparte não conduz; ciclo termina; origem/alvo inválido rejeitado; embaralhamento não começa resolvido | Selecionar uma recompensa mecânica da lista proposta; 20 s é expectativa, não deadline solo obrigatório |
| MP02 Balança dos Ancestrais | Um prato ajustável, alvo fixo, estoque limitado de madeira/pedra/cristal lógico | Conservação de estoque, composição alternativa correta, acima/abaixo do alvo, impossível rejeitado; peso lógico separado de massa física | Escolher entre recuperação de perda/+1 peça com teto; 15–30 s é janela de expectativa |
| MP03 Encaixe da Coroa | Máscara lógica pequena e três fragmentos; snap em grade, rotação e devolver à bandeja; nível fixo validado antes de gerador | Sem lacuna/sobreposição/fora da máscara; rotações; solução alternativa; reset/devolver; toque-a-toque equivalente ao drag | Escolha da próxima peça sem alterar tamanho da fila; grades maiores ficam para puzzle entre fases; 25–60 s é expectativa |

**Critério de qualidade comum:** objetivo compreensível sem documentação externa, primeira interação ensinada, solução aberta quando a regra permitir, feedback de erro/progresso/sucesso, recompensa real aplicada uma vez, skip/desistência sem bloquear campanha, visual coerente com floresta/pergaminho/runas e ícones/forma/nome além de cor. Não produzir arte final ou conteúdo de bioma futuro sem aprovação.

**Testes mínimos:** regras válidas/inválidas e limites; reset; solução conhecida; alternativas; 100 seeds por dificuldade para qualquer gerador introduzido; níveis fixos todos validados. Capturas reais de desktop e mobile paisagem, sucesso/falha, export Web; medições comparáveis arena vazia/estresse/puzzle aberto/fechado e ciclo repetido. Sem aparelho físico, marcar XR pendente e fornecer passos, nunca inferir FPS.

### Pacote 3 — Multiplayer para P1, em paralelo ao desenho dos tipos, integrado um tipo por vez

O contrato de rede começa no Pacote 1; compatibilidade não fica para o final. Antes de incluir um tipo no seletor da sala, implementar estado autoritativo, ações pequenas e validadas, revisão/idempotência, deadline de servidor quando houver, snapshot/eventos sem envio de grade a 20 Hz se não mudou, nenhum segredo no cliente, cleanup de sala, cancelamento de mensagens atrasadas e retomada de estado ao reconectar.

**Teste de aceitação acumulado:** 1/2/3/4 jogadores, sala independente, ações simultâneas e conflitos serializados, magos repetidos, mensagem inválida/replay/rate limit, timeout, reconexão no meio e após prêmio, host desconectado e atraso artificial de 150 ms. A recompensa usa transição idempotente por instância. Se uma mecânica não passar fairness ou depender de timing impreciso, permanece indisponível em rede; não mostrar botão falso.

### Pacote 4 — P2 (MP04–MP07)

Ordem incremental sugerida: MP04 Alquimia (catálogo determinístico), MP07 Espelhos (rastreio de estado/ciclo), MP05 Fechadura (segredo server-side quando rede), MP06 Reflexo por último por depender de julgamento temporal e acessibilidade. Um tipo por vez, aceitação individual antes do próximo. Para MP06, manter solo acessível; omitir da seleção multiplayer se latência de referência não permitir julgamento justo. Não converter tempo esperado em punição automática.

### Pacote 5 — Variedade MP08–MP19 em lotes de 3–4

Lotes são propostas para gerir risco, não cortes de visão. Ordem candidata por dependência: (MP08 Jardim, MP12 Simetria, MP10 Runas Amaldiçoadas); (MP09 Labirinto, MP18 Caminho do Cavaleiro, MP19 Ordenação Elemental); (MP11 Peça Intrusa, MP15 Grimório Rasgado, MP16 Forja); (MP13 Portais, MP14 Gravidade Perdida, MP17 Proteja o Cogumelo). Ajustar ordem por aprendizado e desempenho após playtest, mantendo todas as 12 mecânicas previstas. Cada puzzle deve ter gerador validado ou níveis curados com solução; backtracking/BFS limitado, sem loop ilimitado; lotes bloqueiam avanço até testes, capturas, export e documentação.

### Pacote 6 — Integração de catálogo, seleção e progressão

Adicionar elegibilidade explícita por fase/bioma, solo/co-op, mínimo/máximo de jogadores e dificuldade. Bolsa/histórico anti-repetição deve ser determinístico quando necessário, não depender de sorteio puro. Mostrar chamada ao lado da arena, abrir sob ação do jogador, preservar 40% como marco existente até aprovação de mudança. Lidar com pause/resume solo, painel não modal em rede, skip, fim/reinício, save/migração só se estado realmente persistir e recompensas pendentes consumidas uma vez.

**Aceitação:** nenhum tipo repetido injustamente na sequência curta; nenhuma sessão duplicada por fechar/reabrir; nenhuma recompensa tardia; campanha continua após skip/falha; a memória/ordem antiga continuam testadas.

### Pacote 7 — Puzzles físicos PF01–PF10 (escopo posterior, não liberado por este plano)

Só após P1/P2 e gate de conteúdo correspondente. Implementar um objetivo físico de cada vez como modo configurável de `StageDefinition`/simulação: PF01 Ponte, PF02 Transporte, PF03 Torre Invertida, PF04 Precisão, PF05 Cerco; depois PF06 Templo Inundado, PF07 Balança Física, PF08 Cristais Arcanos, PF09 Tempestade e PF10 Ruínas Vivas. Autoridade na simulação/servidor; aceitar soluções físicas alternativas válidas; testar colisão, carga, estabilidade, derrota/recomposição, desconexão e isolamento de sala. Não alterar as três fases atuais nem o kit dos magos sem decisão aprovada.

### Pacote 8 — Eventos, materiais, combos, coop exclusivo e chefes

Conteúdo da visão completa, após pacotes anteriores e autorização da fase correspondente. Introduzir um evento por vez, anunciado, contramedível e sem combinação inicial com evento/puzzle difícil. Materiais e habilidades expandidas ficam atrás de aprovação de escopo; os poderes atuais não mudam. Coop exclusivo não pode exigir voz nem magos únicos e precisa adaptar papel a 1–4 pessoas ou não ser elegível solo. Chefes vencidos por construção/resolução, sem migrar para combate convencional.

### Pacote 9 — Fechamento por entrega

Para cada tipo/pacote autorizado: harness automatizado, import/check-only e logs inteiros; testes de rede quando anunciado; capturas desktop/mobile paisagem; export Web e inspeção em browser disponível; medição comparável de draw calls/frame, tempo médio/p95, RAM, PCK, CPU e tráfego; revisão de licença/arte; atualização de GDD, arquitetura, TEST_PLAN, BACKLOG, CHANGELOG, MULTIPLAYER, PERFORMANCE e relatório da fase. Separar evidência sintética, navegador, aparelho e playtest. Apresentar pendências e parar no gate seguinte.

## 7. Riscos e mitigação

| Risco | Nível inicial | Mitigação/gatilho |
|---|---|---|
| Tentar generalizar a arquitetura antes de conhecer ações dos tipos | P1 | Contrato mínimo, preservar implementações atuais e validar em MP01 antes de ampliar |
| Puzzle multiplayer revelar segredo ou aceitar estado do cliente | P0 | Autoridade do servidor, projeção pública separada, testes de payload e reconexão antes de anunciar compatibilidade |
| Conteúdo opcional pausar a construção cooperativa | P1 | Painel não modal em rede; só o puzzle pode ter deadline compartilhado conforme regra aprovada |
| Gerador insolúvel, resolvido por padrão ou caro | P1 | Solução conhecida/solver limitado, 100 seeds por dificuldade, fallback fixo e limite de tentativas |
| Recompensas alterarem score, fila ou save silenciosamente | P1 | Reward adapter idempotente, tetos e teste de valores exatos; qualquer semântica nova é decisão de produto |
| Regressão de Safari/mobile por UI, efeitos ou draw calls | P1 | Controles grandes, Compatibility, cache e atualização por mudança; comparar arena fechada/aberta; XR físico continua gate |
| Variabilidade temporal tornar reflexo injusto em rede | P1 | Servidor julga tempo com protocolo explícito; se não houver justiça medida, não anunciar esse tipo em rede |
| Conteúdo novo contaminar o monólito ou snapshots completos crescerem sem controle | P2 | Manter regras em sessões/simulação; evento incremental, medir tráfego, enviar estado apenas quando necessário |
| Silhuetas/ícones dependentes só de cor ou glifos sem cobertura | P2 | Forma, ícone e nome, fontes licenciadas já embutidas ou SVG próprio e revisão em captura |

## 8. Evidências e definição de pronto

Plano não equivale a implementação nem validação. Um pacote só será declarado concluído quando houver código funcional, regras testadas, integração e recompensa real, níveis reproduzíveis, evidências visuais, medidas comparáveis, docs atualizados e limitações explicitadas. Para multiplayer, também requer validação autoritativa e reconexão. Para gate de fase, requer as validações do proprietário previstas no projeto. O relatório final classificará cada item como implementado, testado, validado, parcial, pendente ou bloqueado e identificará o tipo de evidência.

## 9. Próximo passo

Revisar este plano e aprovar explicitamente o gate/escopo de implementação da Fase 4 quando as pendências do gate atual forem resolvidas. A primeira implementação autorizada deve ser o Pacote 1, seguida por MP01, MP02 e MP03 em incrementos separados. Até então, não iniciar conteúdo da Fase 4 nem os pacotes P1.
