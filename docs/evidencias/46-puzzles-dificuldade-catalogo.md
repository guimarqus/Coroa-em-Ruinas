# Evidência 46 — Dificuldade por fase e catálogo elegível de puzzles

Data: 2026-12-30 · Versão: `0.7.0-puzzles-catalogo` (fecha a expansão de
minipuzzles da especificação; bump minor por fechar o arco MP01–MP19 +
seleção, sem conteúdo de Fase 4).

Ambiente: headless/Xvfb no ambiente do agente (Godot 4.7.2-stable).
**Não** é aparelho real, navegador real nem playtest com pessoas.

## O que foi entregue

- **Catálogo elegível orientado a dados** (`PuzzleDefinition`): cada um
  dos 20 tipos declara `eligible_biomes`, `supports_solo`,
  `min_players`/`max_players`, `supported_difficulties`,
  `network_max_difficulty`, `temporal`, `reduce_effects_supported` e os
  presets `difficulty_parameters` (médio/difícil) + instruções por
  dificuldade na própria definição Resource — fonte única de verdade.
  A seleção devolve uma **cópia ajustada** (`duplicate(true)`); a
  definição do catálogo nunca é mutada (teste confere).
- **Bolsa embaralhada** (`PuzzleSelector`): filtro por
  bioma/dificuldade/modo/jogadores; cada tipo elegível sai uma vez
  antes de repetir; ao reembaralhar, o primeiro não repete o último
  sorteado; troca de contexto poda a bolsa sem reiniciar o ciclo.
  Seed com entropia do processo na simulação/servidor — cliente não
  influencia o sorteio. Histórico recente (auditoria) limitado a 40.
- **Fallback documentado** quando o filtro esvazia, nesta ordem:
  estrito → relaxa a dificuldade (mais próxima, preferindo a menor) →
  relaxa o bioma → relaxa a faixa de jogadores → memória de runas
  (legado). Nunca trava a partida e nunca repete o tipo anterior se
  houver alternativa; tipo incompatível com o modo só no último
  recurso (memória).
- **Dificuldade por fase** (`StageDefinition.biome` +
  `puzzle_difficulty`): fase 1 Clareira = **Fácil**, fase 2 Bosque
  Elástico = **Média**, fase 3 Vento na Copa = **Difícil** (decisão do
  pedido do proprietário; o plano §0 sugeria fase 3 média — os presets
  difíceis de todos os tipos foram completados e testados, então a
  progressão fácil/média/difícil foi adotada e registrada aqui).
  Presets médio/difícil agora selecionáveis em jogo, solo e rede:
  circuito 4×4/5×5, balança com exatamente 4 peças e balança dupla
  (2 alvos) no difícil, encaixe 4/5 fragmentos (molduras 5×3/6×3),
  alquimia 3 ingredientes e 2 receitas no difícil, fechadura
  4 posições/5–6 símbolos (repetição no difícil), espelhos 5×5 com
  3/4 espelhos, memória sequência 4/5, e os parâmetros já testados de
  MP08–MP19.
- **Justiça temporal (ADR-0009)**: o critério "mirar o centro continua
  acerto com 0/150/300 ms de atraso" foi revalidado por dificuldade —
  Fácil passa nos três; Média e Difícil **reprovam a 300 ms** (zonas
  menores e período menor). Decisão registrada: MP06 declara
  `network_max_difficulty = 1` — em rede entra sempre **Fácil** (clamp,
  não exclusão; o painel mostra "Dificuldade: Fácil" também nas fases
  2/3); solo médio/difícil selecionável, com parâmetros próprios de
  acessibilidade ("reduzir efeitos"). A estabilidade de 1 s da Forja
  difícil continua julgada só pelo relógio do servidor.
- **Prazo e recompensa não variam com a dificuldade**: a especificação
  não diferencia; mantidos os prazos de rede por tipo (60–120 s) e as
  recompensas (+300/+500 e as especiais), decisão registrada. Mais
  jogadores não encurta o prazo.
- **Painel/HUD**: linha de relógio do painel mostra
  "Dificuldade: Fácil/Média/Difícil" (texto, não só cor); memória solo
  e Runas Coletivas em rede idem. Snapshot carrega
  `difficulty`/`difficulty_label` fora do tabuleiro compactado; sem
  segredo/solução/seed (teste varre o JSON público na dificuldade
  difícil). Reconexão preserva tipo/dificuldade/revisão da instância
  (testado com 4 peers na fase 3).
- Correções de layout no painel de rede (476 px): Portal das Sombras
  difícil (7×6) e Caminho do Cavaleiro médio/difícil (4×4/5×4) —
  célula e fonte escalam descontando a coluna lateral; Fechadura
  difícil (6 símbolos + histórico de 10) — paleta em 3 colunas,
  botões de margem compacta e histórico resumido ao último palpite
  (altura mínima medida 654 px ≤ 668 px úteis, com feedback e
  histórico cheio). Screenshots conferidas.
- Versão exibida no menu estava defasada (`0.6.1`); alinhada a
  `0.7.0-puzzles-catalogo` junto de `project.godot`.

## Validação (headless/Xvfb, não é aparelho real)

- Suíte de puzzles **470/470** (era 453): elegibilidade estrita dos 20
  tipos × dificuldades 1–3 × solo/rede × 1–4 jogadores (MP06 em rede
  aplicado Fácil), bioma/jogadores fora da faixa esvaziam o filtro,
  fallbacks de bioma/jogadores/dificuldade, bolsa 40 sorteios sem
  repetição por ciclo e sem repetir na virada, seed fixa reproduz e
  seed diferente muda a ordem, troca de contexto mantém unicidade,
  presets médio/difícil dos 20 tipos geram e resolvem (seeds 0/1/42),
  justiça MP06 por dificuldade/atraso, sigilo do estado público no
  difícil, integração solo fase 2 (média) completa e rede fase 3
  (difícil, circuito 5×5) com 4 peers + desconexão/reconexão
  preservando dificuldade e revisão.
- Harness solo **95/95**, 0 `SCRIPT ERROR`.
- Suíte de rede fase3 **8/8** sessões (198 s), 0 `SCRIPT ERROR` no
  servidor, divergência assentada máxima 0,0 px. O roteiro quad usa
  `--puzzle-kind=memoria` (argumento do operador do servidor, só para
  teste determinístico; cliente não tem como forçar tipo) e resolve a
  memória **difícil** (sequência 5) da fase 3.
- Import 2 passadas exit 0, segunda sem `ERROR`/`WARNING`.
- `--check-only` nos 85 scripts exit 0 sem erro de parse (aviso de
  recursos no exit em `arena_client_view.gd`, conhecido dos fechamentos
  anteriores).
- Performance (Xvfb): draw calls 79,0 (vazia) / 104,4 (estresse) vs.
  baseline 79/110 — sem regressão. Não é FPS de iPhone XR.
- Export Web exit 0 + HTTP local 200 em HTML/JS/WASM/PCK via curl
  (`index.pck` 2.145.260 B, `index.wasm` 39.514.754 B). Não é teste em
  navegador real.
- Screenshots conferidas: `docs/art/puzzles-dificuldade-dificil-rede.png`
  (Portal das Sombras difícil no painel de rede, rótulo de dificuldade
  legível, sem estouro) e
  `docs/art/puzzles-dificuldade-encaixe-dificil.png` (Encaixe difícil
  solo, 5 fragmentos).

## O que resta da especificação

- PF01–PF10 (puzzles físicos), eventos ambientais, materiais novos,
  combos, coop exclusivo, biomas restantes e chefes: **bloqueados pelo
  gate da Fase 4**.
- Recompensas que exigem sistemas inexistentes (escudo, reforço,
  bênção): só com aprovação/balanceamento.
- Variantes não selecionadas: divisores de espelho, salto em L do
  cavaleiro como preset, dificuldade avançada/lendária; peso de
  seleção não implementado (bolsa uniforme).
- Validação real pendente: iPhone XR (FPS/toque/legibilidade dos
  painéis nas dificuldades novas), LAN com pessoas, playtest de
  compreensão/diversão e ajuste de durações/recompensas com dados.
