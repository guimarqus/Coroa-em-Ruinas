# Relatório — Fase 3, Etapa A: performance + coesão visual v4 (2026-12-28)

## Objetivo e feedback

O usuário autorizou a Fase 3 após testar a v3 no iPhone XR/Safari:
"O jogo está muito lagado, inviável e injogavel. Os sprites ainda
estão destoantes e indesejáveis, passe para fase 3 mas melhore e
refine muito" (`docs/evidencias/20-feedback-usuario-fase3-etapa-a.md`).
Esta etapa trata só de (1) performance e (2) coesão visual v4, com os
4 magos como sprites prontos. Conteúdo do MVP (fases, puzzles, 4 magos
jogáveis, multiplayer até 4, save, áudio) é a etapa seguinte.
Versão: `0.3.0-fase3-etapa-a`.

## Causas do lag (auditoria + medição antes)

Sonda reproduzível criada para medir: `game/tests/perf_probe.tscn`
(arena vazia e estresse com ~10 peças; Xvfb/llvmpipe, vsync off,
`max_fps=0`; **ambiente do agente, não é iPhone** — evidência 21).

1. **Fundo:** 3 camadas fullscreen 1440×810 redesenhadas a cada frame
   (parallax + névoa + 22 vaga-lumes + 26 brilhos + vinheta), com
   importação **lossless** (`compress/mode=0`) apesar das flags de
   compressão VRAM do preset — ~13,4 MB de texturas RGBA e overdraw
   de 3 telas cheias por frame.
2. **Arena:** `_draw()` reconstruído a cada frame com pedestal
   (dezenas de blocos/rachaduras/musgo), linha da runa, fantasma com
   pintura procedural completa e partículas — centenas de comandos,
   muitos com antialiasing (tesselação cara em WASM).
3. **Mago procedural** redesenhado a cada frame; **peças** com
   dezenas de comandos cada via `PiecePainter`.
4. **HUD:** todos os textos reatribuídos a cada frame
   (`_push_hud()` no `_process`), forçando relayout/redesenho.
5. Resultado medido na v3: **632 draw calls** na arena vazia e
   **988** no estresse; frame médio de 86/93 ms no Xvfb (software).
   Física era inocente: ~0,2–0,3 ms (monitor de física).

## Otimizações aplicadas

- Fundo **assado em 1 sprite** 1280×720; vaga-lumes só na qualidade
  Alta, redesenhados a 12 Hz (`forest_background.gd`, `fireflies.gd`).
- Pedestal + linha da runa desenhados **uma vez** (`arena_static.gd`;
  pulso só na Alta, a 15 Hz). Arena só desenha feixe/impactos quando
  ativos — zero `queue_redraw` por frame em repouso.
- Peças, fantasma e réplicas multiplayer como **`PieceVisual` em
  cache** (polígono texturizado + contorno + sombra = 3 draw calls/
  peça, sem `_draw`/`_process`); `piece_painter.gd` removido.
- Mago do Gelo como **sprite**; idle/conjurar são só transformações.
- HUD com **cache de valores** (só toca no controle quando muda) e
  atualização periódica a 10 Hz; réplicas param o `_process` ao
  assentar; coroa do menu estática na Baixa.
- Texturas no tamanho real de exibição, **importação lossy + mipmaps**
  (fundo q0,85; sprites/texturas q0,92), filtro linear-mipmap;
  testes fora do export Web. Resolução/stretch mantidos
  (1280×720, `canvas_items`/`expand`, canvas do export em política
  de projeto — renderização limitada à resolução do projeto).
- **Qualidade Baixa (padrão, pensado para o iPhone XR) / Alta**
  persistida em `user://configuracoes.cfg`, alternável no menu;
  **contador de FPS** ligável no menu ou com **F3** (arena e menu).

## Antes/depois (mesmo método, ambiente — evidências 21/22)

| Métrica | Antes (v3) | Depois (v4) |
|---|---:|---:|
| Draw calls/frame, arena vazia | 631,9 | **77,0** (−88%) |
| Draw calls/frame, estresse | 987,9 | **104,3** (−89%) |
| Frame médio Xvfb, vazia / estresse | 86,0 / 93,3 ms | **26,7 / 31,9 ms** |
| Primitivas/frame, estresse | 37.625 | 3.639 |
| Memória de vídeo (monitor), estresse | 33,0 MB | 19,0 MB |
| Nós na cena, vazia / estresse | 26 / 42 | 39 / 102 (visuais em cache) |
| `index.pck` | 1.253.344 B | **712.952 B** (−43%) |
| Texturas (RGBA teórico) | 13,8 MB | 6,0 MB |

Limitações: Xvfb/llvmpipe renderiza por software e o vsync não pôde
ser desligado no driver (p95 quantizado); os tempos absolutos não
predizem o iPhone. O que transfere é a redução de comandos de
desenho/overdraw/CPU por frame, que era o gargalo em WASM/Safari.
**FPS no iPhone XR só o aparelho confirma** (protocolo abaixo).

## Coesão visual v4

Arte **original gerada por IA (Muse)** a partir da folha de conceito
dos magos, numa única linguagem pintada (pincelada, contorno quente,
paleta da direção, fundo mais escuro/dessaturado que o primeiro
plano). Fontes e processamento reproduzível em `docs/art/v4-source/`
(chroma-key magenta com despill, recorte, vinheta assada);
origem/licença em `docs/ASSET_LICENSES.md`. Assets CC0 misturados da
v3 (GDQuest/Drummyfish/Kenney) removidos do jogo e do export.

- Fundo da floresta crepuscular com castelo em ruínas, cogumelos nas
  bordas e clareira central livre para a torre.
- **4 magos como sprites coerentes** com as silhuetas do conceito
  (Fogo baixo/largo, Gelo alto/fino de óculos/cachecol, Natureza
  verde assimétrica, Arcano roxo dramático). Gelo em cena; os quatro
  na **tela de seleção do menu** ("Os 4 magos"), pronta para a etapa
  seguinte ligar habilidades/seleção funcional.
- Peças madeira/pedra/gelo, pedestal de pedra com musgo e runas, HUD/
  botões/menu em pergaminho/madeira da mesma folha de texturas;
  congelado = textura de gelo + contorno claro.
- Screenshots 1280×720 conferidas contra conceito e v3:
  `docs/art/fase3-gameplay-v4.png`, `docs/art/fase3-magos-v4.png`,
  `docs/art/menu-v4.png`. Aprovação estética do usuário: pendente.

## Testes (evidência 23)

- Import headless e `--check-only` nos 23 scripts: sem erros.
- Harness solo: **16/16 PASS**. Multiplayer local 2 clientes:
  **13/13 sessões** (160,7 s, divergência 0,0 px, snapshots ~982 B a
  ~21 Hz) — cenas compartilhadas tocadas e revalidadas.
- Export Web exit 0 + HTTP local 200 em html/js/wasm/pck; build
  atualizada em `builds/web/` (sem pacotes finais da Fase 3).

## Como o usuário valida no iPhone XR

1. Abrir a build Web atualizada no Safari (paisagem), qualidade
   **Baixa** (padrão) e ligar **FPS** no menu (ou F3 no desktop).
2. Jogar uma partida completa e relatar: FPS típico e o menor valor
   percebido, versão do iOS/Safari, e se a arte v4 agrada.
3. Opcional: repetir na qualidade **Alta** para comparar.

## O que resta (etapas seguintes do MVP)

Menus/seleção funcional com os 4 magos e 1 habilidade cada, 3 fases
da floresta, 2 tipos de puzzle, material cogumelo elástico, save de
progresso versionado, multiplayer até 4 nas fases do MVP, áudio
básico e configurações, playtests e medições com 4 jogadores
(`PROMPT_MESTRE_REVISADO.md` §19.5). Pendências herdadas: partida LAN
real com 2 pessoas, playtest com 5 pessoas, iOS exato do aparelho.
