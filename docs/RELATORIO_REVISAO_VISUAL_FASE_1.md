# Auditoria e revisão visual da experiência de Fase 1

Data: 2026-12-29 · Versão: `0.5.1-revisao-visual` · Base: commit `55b0c7b` (`main`).

## Escopo e estado encontrado

O checkout já continha o MVP da Fase 3; `AGENTS (1).md` descreve a build histórica `0.1.0-fase1` e avisa que não atesta o checkout atual. O pedido foi aplicado à arena, ao HUD e ao menu existentes, preservando as entregas posteriores. Nenhuma funcionalidade de fase nova foi iniciada. O arquivo `AGENTS (1).md` e `.vs/` eram locais/não rastreados antes da revisão; não foram alterados.

Arte de base: sprites pintados v4 de fundo, magos, peças e painéis, com origem registrada em `ASSET_LICENSES.md`. Foram integradas fontes Noto sob OFL 1.1 para corrigir glifos ausentes no Web. Captura anterior do checkout: [`fase3-gameplay-v4.png`](art/fase3-gameplay-v4.png). A revisão busca leitura e operação melhores; a aprovação artística no aparelho continua sendo decisão do proprietário.

## Alterações

- HUD de arena com painéis índigo translúcidos e filete dourado. Distingue **Atual** e **A seguir**, mostra perdas, altura até a runa e segundos de estabilidade. O campo antigo “Próxima” exibia a peça ativa. O servidor replica os dois textos e o tempo de estabilidade no snapshot.
- Botões de controle e reinício com áreas lógicas de 80–84 px de altura, foco visível e estados normal/hover/pressed/disabled preservados. Rótulos de mapa, multiplayer e créditos deixam de usar emojis que renderizavam como quadrados na captura anterior.
- Mundo solo fixo em 1280×720, como o multiplayer; `stretch/aspect=keep` mantém base, runa, peças e entrada alinhadas após resize. Decisão: ADR-0007.
- Versão identificada como `0.5.1-revisao-visual`. Sem mudança em Resources de física, habilidade, fila, altura da meta ou pontuação.
- Tema de fonte com Noto Sans e duas famílias Noto Symbols. Foi necessário após abrir a exportação Web real: o navegador desenhava caixas no lugar de setas, estrelas e ícones, embora o desktop local os exibisse. Emojis e três símbolos não cobertos foram trocados por rótulos legíveis; a ajuda do menu ficou mais curta para não sobrepor o rodapé.
- O runner de regressão multiplayer agora pode executar em Windows sem amostragem de `/proc`; nessa plataforma não inventa métricas de CPU/RSS.

Arquivos de código: `game/project.godot`, `game/stages/forest_arena/forest_arena.gd`, `game/ui/hud/hud.gd`, `game/ui/theme/medieval_ui.gd`, `game/ui/main_menu/main_menu.gd`, `game/tests/test_runner.gd`, `game/tests/run_net_tests.py`. Tema e fontes: `game/ui/theme/game_theme.tres` e `game/ui/theme/fonts/`.

## Capturas reais

Capturas da Godot 4.7.2 em Windows/Intel UHD Graphics 630, Compatibility, pelo runner `game/tests/screenshot.tscn` (não são mockups nem Safari):

| Tela/janela | Arquivo | Área renderizada |
|---|---|---:|
| Menu 1280×720 | [`fase1-revisao-menu.png`](art/fase1-revisao-menu.png) | 1280×720 |
| Arena 1280×720 | [`fase1-revisao-arena.png`](art/fase1-revisao-arena.png) | 1280×720 |
| Arena em janela 844×390 | [`fase1-revisao-844x390.png`](art/fase1-revisao-844x390.png) | 693×390 + faixas laterais |
| Arena em janela 1024×768 | [`fase1-revisao-1024x768.png`](art/fase1-revisao-1024x768.png) | 1024×576 + faixas verticais |

As imagens foram inspecionadas: estrutura e objetivo ficam alinhados; controles e texto permanecem dentro da área renderizada. O aviso de runas foi capturado durante seu aparecimento temporário; pode cobrir parte do alto da arena nesse instante.

Capturas finais da exportação Web no Chromium local (Playwright), após corrigir a fonte:

| Tela | Arquivo | Observação |
|---|---|---|
| Menu | [`fase1-revisao-web-menu.png`](art/fase1-revisao-web-menu.png) | Glifos legíveis, ajuda sem sobreposição. |
| Arena antes da ação | [`fase1-revisao-web-arena.png`](art/fase1-revisao-web-arena.png) | HUD atual/a seguir, objetivo e controles. |
| Arena após soltar peça | [`fase1-revisao-web-peca-solta.png`](art/fase1-revisao-web-peca-solta.png) | Peça apoiada, altura 11%, 13 restantes. |
| Arena 844×390 | [`fase1-revisao-web-844x390.png`](art/fase1-revisao-web-844x390.png) | 693×390 renderizados + faixas laterais. |
| Créditos | [`fase1-revisao-web-creditos.png`](art/fase1-revisao-web-creditos.png) | Fontes creditadas e botão Voltar visível. |

## Testes executados

| Tipo | Método | Resultado |
|---|---|---|
| Versão/importação | Godot oficial 4.7.2, `--headless --path game --import` | Importou; sem erro de script. O sandbox precisou redirecionar `APPDATA`/`LOCALAPPDATA` para `builds/`. |
| Sintaxe | `--check-only --script` nos cinco scripts GDScript alterados | 5/5 exit 0, sem `SCRIPT ERROR`/`Parse Error`. |
| Menu | `--headless --path game --quit-after 30` | Carregou versão `0.5.1-revisao-visual`. |
| Regressão solo | `--headless --path game res://tests/test_runner.tscn` | **70/70 PASS**. Inclui fila/preview, campos de snapshot, intervalo entre peças e resize com peça ativa e peça congelada durante cooldown, além de física, poderes, puzzles, save, vitória/derrota e reinícios. |
| Regressão multiplayer | `run_net_tests.py --suite fase3` com servidor/bots Godot em loopback | Execução final **7/7 sessões PASS**, 1–4 jogadores, duas salas, entrada rápida, reconexão, puzzle e vitória coletiva. Divergência máxima medida entre réplicas **1,612 px**; amostragem CPU/RSS indisponível no Windows. |
| Render local | `res://tests/screenshot.tscn`, com janelas nas três proporções acima | Capturas gravadas e conferidas visualmente. |
| Exportação Web | `--headless --path game --export-release Web ../builds/web/index.html` | Concluída sem erro de parse. `index.pck` 1.783.260 B com fontes integradas; `--main-pack` carregou o menu. |
| Navegador local | Playwright/Chromium com servidor HTTP local | Menu e arena abriram, SOLTAR posicionou peça, resize 844×390 preservou enquadramento. 0 erros de console; 18 avisos WebGL após resize (ver evidência). |
| Sonda gráfica local | `res://tests/perf_probe.tscn`, 300 quadros/cena, vsync desligado, qualidade Baixa | Antes das fontes: vazia **81** e estresse (9 peças/3 perdas) **109 draw calls**. Na versão final com fontes: vazia **79** (1,926 ms médio, p95 3,236 ms) e estresse comparável **137,4** (2,759 ms médio, p95 4,881 ms). O aumento de chamadas no estresse é custo visual observado; monitorar no iPhone. É Windows/Intel local, não FPS de iPhone nem navegador. |

Evidência versionada: [`32-testes-revisao-visual.txt`](evidencias/32-testes-revisao-visual.txt), [`33-performance-revisao-visual.txt`](evidencias/33-performance-revisao-visual.txt), [`34-validacao-web-revisao-visual.md`](evidencias/34-validacao-web-revisao-visual.md), [`35-multiplayer-primeira-execucao.json`](evidencias/35-multiplayer-primeira-execucao.json), [`36-multiplayer-execucao-final.json`](evidencias/36-multiplayer-execucao-final.json), [`37-multiplayer-vitoria-isolada.json`](evidencias/37-multiplayer-vitoria-isolada.json), [`38-performance-fontes-primeira.txt`](evidencias/38-performance-fontes-primeira.txt) e [`39-performance-fontes-comparavel.txt`](evidencias/39-performance-fontes-comparavel.txt). A primeira execução multiplayer passou **6/7**: a vitória coletiva falhou por derrota física da pilha após 14 peças e 4 perdas; o mesmo cenário passou isoladamente e a suíte completa passou 7/7 com o código estável. Uma tentativa intermediária foi interrompida após uma edição de script durante a execução causar erro de parse nos bots; ela não é contada como regressão válida. Essa sensibilidade de cenário e ambiente ainda recomenda repetir o teste em LAN real. A primeira sonda final caiu em derrota e abriu outro painel; sua cena de estresse não é comparável. Logs locais adicionais: `builds/import.log`, `builds/check-only.log`, `builds/main-headless.log`, `builds/screenshot-*.log`, `builds/web-export-final.log`. O teste de save corrompido gera `Parse JSON failed` de propósito. Ao sair, a Godot informa 4 recursos ainda em uso no harness; houve `exit 0` e nenhum caso falhou. A leitura do repositório de certificados do Windows falhou no sandbox e não afetou as cenas.

## Auditoria de aceitação e pendências

| Prioridade | Item | Estado |
|---|---|---|
| P1 | FPS, carregamento, toque, áudio, safe areas e estética no iPhone XR/Safari físico | Pendente de teste com o aparelho e aprovação do proprietário. As capturas de janela não substituem esse teste. |
| P1 | Playtest com 5 pessoas externas e aprovação visual | Pendente; não há resultado inventado. |
| P2 | Modo retrato acidental | A orientação da exportação é horizontal; ainda falta verificar aviso/recorte no Safari real. |
| P2 | Miniatura gráfica da próxima peça | O HUD mostra forma e material por texto, sem miniatura dedicada. Acrescentar após validar espaço e leitura no aparelho. |
| P3 | Aviso transitório de runas | Cobre parte superior da clareira por alguns segundos; revisar em playtest se distrai. |

O gate da Fase 4 continua pendente conforme `RELATORIO_FASE_3.md`. Esta revisão da apresentação de Fase 1 não reabre nem apaga os gates já aprovados e não autoriza iniciar fase posterior. O próximo passo é testar a build no iPhone XR/Safari e colher a decisão visual do proprietário; as medições e o playtest devem ser anexados a este relatório.
