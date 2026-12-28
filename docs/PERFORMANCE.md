# Performance — orçamentos iniciais [metas a validar, nada medido ainda]

Atualizado na correção do gate da Fase 0 (achados A03/A08). Nenhum número abaixo é resultado: são orçamentos de partida a confirmar com medições no **iPhone XR / Safari** (aparelho de referência; versão do iOS a confirmar pelo usuário) e no navegador desktop a definir.

## Decisões que ancoram a performance

- Renderer **Compatibility**; export Web **sem threads** (hospedagem estática simples, sem COOP/COEP) — ADR-0001. Reavaliar threads só com medição que justifique.
- Resolução base 1280×720, stretch `canvas_items`/`expand`, orientação horizontal (enum `Landscape=0` em `project.godot`).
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
