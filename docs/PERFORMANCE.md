# Performance — orçamentos e medições registradas

Atualizado na correção do gate da Fase 0 (achados A03/A08) e nas Etapas
A–C da Fase 3 e na revisão visual `0.5.1` (2026-12-29). **Estado real:**
há medições registradas abaixo (sonda em ambiente Xvfb/llvmpipe e
Windows/Intel local — draw calls, frame, tamanho de pacote, banda/CPU do
servidor), mas **nenhum FPS de aparelho foi medido ainda**: FPS, toque,
áudio e carregamento no **iPhone XR / Safari** real (aparelho de
referência; versão do iOS a confirmar pelo usuário) e no navegador
desktop a definir continuam pendentes do usuário e fazem parte do gate
da Fase 4. Os orçamentos da tabela seguinte continuam sendo metas a
validar no aparelho, não resultados; cada medição abaixo declara seu
ambiente e não deve ser lida como desempenho do XR. Relatórios:
`RELATORIO_FASE_3.md`, `RELATORIO_REVISAO_VISUAL_FASE_1.md` e
`AUDITORIA_CODIGO_2026-12-29.md`.

## Decisões que ancoram a performance

- Renderer **Compatibility**; export Web **sem threads** (hospedagem estática simples, sem COOP/COEP) — ADR-0001. Reavaliar threads só com medição que justifique.
- Resolução base 1280×720, stretch `canvas_items`/`keep` desde a revisão visual de 2026-12-29 (ADR-0007), orientação horizontal (enum `Landscape=0` em `project.godot`). O histórico até a Fase 3 usou `expand`.
- Física 2D nativa em thread principal inicialmente; mudar só com perfil medido.

## Orçamento inicial [hipótese]

| Item | Meta inicial | Como medir |
|---|---|---|
| FPS | ~60 FPS em aparelho compatível; alternativa estável de menor qualidade em aparelhos modestos | Contador interno + registro de média/mínimo/percentis, com aparelho/SO/navegador/resolução/nº de corpos |
| Corpos físicos ativos | Protótipo: dezenas no máximo; prova de rede (Fase 2): até ~10 sincronizados [hipótese] | Contagem na cena + tempo de passo de física |
| Partículas/efeitos | Limitadas e reduzíveis nas opções (acessibilidade e performance) | Contagem por efeito; FPS com/sem efeitos |
| Carregamento Web | Registrar tempo até jogável e bytes brutos/comprimidos da build a cada exportação | Rede do navegador quando acessível + tamanho dos arquivos (manifesto) |
| Memória | Registrar pico aproximado no aparelho de referência quando a ferramenta permitir | Ferramentas do navegador/SO; declarar limitação se não der para medir |
| Texturas | Tamanhos moderados para mobile; atlas por bioma na produção | Tamanho do `.pck` e das texturas importadas |

## Texturas mobile / VRAM (achado A08 — decisão registrada)

- `project.godot`: `textures/vram_compression/import_etc2_astc=true` (importação gera variantes ETC2/ASTC).
- `export_presets.cfg` (preset Web): `vram_texture_compression/for_desktop=true` e, a partir desta correção, **`for_mobile=true`** — inclui as variantes móveis no pacote para o navegador do iPhone XR (ASTC) e Android (ETC2) usarem compressão de VRAM em vez de descomprimir para RGBA.
- Justificativa: o público prioritário é navegador mobile; sem a variante, texturas maiores da produção futura custariam memória e banda de GPU. Custo: `.pck` um pouco maior (hoje só há o ícone; impacto medido na reexportação registrada no relatório corrigido). Se medições futuras mostrarem prejuízo, reverter com ADR.
- A exportação Web após a mudança foi revalidada nesta correção (evidência em `docs/evidencias/` e no manifesto de pacotes).

## Protocolo

Toda medição registra: commit/build, aparelho, SO, navegador, resolução, rede, cena, nº de corpos e método (ver `TEST_PLAN.md`). Meta sem medição continua meta; resultado sem contexto não vira conclusão.

## Medições da Etapa A da Fase 3 (2026-12-28) — ambiente, não aparelho

Feedback real do usuário na v3: "muito lagado, inviável e injogável"
no iPhone XR/Safari (evidência 20). Causas encontradas por auditoria +
medição (evidências 21/22, sonda reproduzível
`game/tests/perf_probe.tscn`, Xvfb/llvmpipe — **não é iPhone**):

| Métrica (ambiente) | Antes (v3) | Depois (v4) |
|---|---:|---:|
| Draw calls/frame, arena vazia | 631,9 | 77,0 |
| Draw calls/frame, estresse (~10 peças) | 987,9 | 104,3 |
| Frame médio Xvfb, vazia / estresse | 86,0 / 93,3 ms | 26,7 / 31,9 ms |
| Primitivas/frame, estresse | 37.625 | 3.639 |
| Memória de vídeo (monitor), estresse | 33,0 MB | 19,0 MB |
| `index.pck` | 1.253.344 B | 712.952 B |
| Texturas exportadas (RGBA teórico) | 13,8 MB (3 camadas 1440×810) | 6,0 MB (fundo 1280×720 + sprites) |

Causas do lag na v3: 3 camadas de fundo fullscreen 1440×810 sem
compressão (import lossless, `compress/mode=0`, apesar das flags de
VRAM do preset) redesenhadas a cada frame com névoa/vaga-lumes/
vinheta; arena redesenhando pedestal+meta+fantasma (~centenas de
comandos, linhas antialiased) a cada frame; mago procedural
redesenhado a cada frame; peças com dezenas de comandos cada;
HUD reatribuindo todos os textos a cada frame. Em WASM de thread
única no Safari, esse custo de CPU/canvas + overdraw explica o lag.

Correções v4: fundo assado em 1 sprite 1280×720; pedestal/meta
desenhados 1× (`arena_static.gd`); peças/fantasma/réplicas como
`PieceVisual` em cache (3 draw calls/peça, zero `_draw`); mago sprite
(só transformação); HUD com cache de valores e atualização periódica
a 10 Hz; importação lossy + mipmaps; testes fora do export Web;
qualidade **Baixa (padrão, iPhone XR) / Alta** persistida em
`user://configuracoes.cfg` (Alta = vaga-lumes a 12 Hz, pulso da runa
a 15 Hz, puffs de impacto, brilho da coroa); contador de FPS ligável
(menu ou F3) para o usuário medir no aparelho.

**O que só o aparelho confirma:** FPS real no iPhone XR/Safari
(versão do iOS a informar), toque e carregamento. Nenhum FPS de
aparelho é afirmado aqui. Protocolo: abrir a build, ligar FPS no menu
(ou F3), jogar 1 partida na qualidade Baixa e relatar FPS típico/
mínimo percebido + iOS/Safari.

## Medições da Etapa B da Fase 3 (2026-12-28) — ambiente, não aparelho

Mesma sonda da Etapa A (`game/tests/perf_probe.tscn`, Xvfb/llvmpipe,
qualidade Baixa), 3 execuções (evidência 25):

| Métrica (ambiente) | Etapa A | Etapa B |
|---|---:|---:|
| Draw calls/frame, arena vazia | 77,0 | 80,0 (+3: botão do puzzle) |
| Draw calls/frame, estresse comparável (9 peças/3 perdidas) | 104,3 | 105,0 |
| Física média no estresse | 0,334 ms | 0,335 ms |
| Frame médio Xvfb, vazia | 26,7 ms | 26,9–30,7 ms (varia entre execuções) |
| `index.pck` | 712.952 B | 919.464 B (áudio OGG ~86 KB + cogumelo + MVP) |

Sem redesenho por frame novo: HUD com cache a 10 Hz, painéis de
resultado/puzzle ocultos não desenham, linha de raízes é 1 Line2D
enquanto ativa, vento é força física na fase 3. O tempo de frame do
Xvfb/llvmpipe não prediz o iPhone XR — **FPS no aparelho continua
pendente do usuário** (contador no menu/F3, qualidade Baixa padrão).

## Medições finais da Fase 3 — Etapa C (2026-12-28) — ambiente

Mesma sonda, 3 execuções (evidência 29): draw calls **80,0** na arena
vazia e **107–111** no estresse (Etapa B: 80/105; v3 reprovada:
632/988). Física média 0,15–0,21 ms (vazia) e 0,37–0,99 ms (estresse,
varia com a contenção de CPU do ambiente). `index.pck` 950.072 B.
Multiplayer não adiciona desenho por frame: réplicas são sprites em
cache e o lobby só redesenha quando o estado muda (cache por chave —
refresh a 20 Hz derrubava o FPS e foi corrigido nesta etapa). Banda em
rede: snapshot médio ~1.980 B a 20,5 Hz, ~40,5 KB/s por cliente;
servidor CPU média 3,50% de 1 núcleo e RSS ~134 MB na suíte com 4
jogadores (evidência 28). **FPS no iPhone XR continua pendente do
usuário** (contador no menu/F3, qualidade Baixa padrão).

## Revisão visual 0.5.1 (2026-12-29) — Windows/Intel local

Sonda `perf_probe.tscn`, 300 quadros por cena, Compatibility e qualidade
Baixa. Após integrar fontes Noto, arena vazia: **79,0 draw calls**,
**1,926 ms** médio / **3,236 ms** p95. Estresse comparável com 9 peças e
3 perdas: **137,4 draw calls**, **2,759 ms** médio / **4,881 ms** p95.
Antes das fontes neste mesmo ambiente, foram 81/109 draw calls; o custo
de glifos adicionais no estresse precisa ser observado no iPhone XR.
`index.pck` da exportação final: **1.783.260 B**. Evidências 33, 38 e 39;
tempos de Windows/Intel não estimam FPS do Safari físico.
