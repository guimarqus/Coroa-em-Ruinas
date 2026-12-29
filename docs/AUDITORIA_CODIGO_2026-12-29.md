# Auditoria de código — Coroa em Ruínas (2026-12-29)

Auditoria pedida pelo usuário ("Análise o código atual e siga o
agent.md"), executada seguindo o `AGENTS.md` do repositório como fonte
de regras. Não chegou nenhum arquivo separado "AGENTS.md(01)" no
workspace; a fonte usada foi `~/workspace/coroa-em-ruinas/AGENTS.md`.
Auditoria é leitura + verificação executável: nenhum código do jogo foi
alterado, nenhuma Fase 4 foi iniciada (gate aguarda o usuário).

Estado auditado: `main` em `55b0c7b`, versão `0.5.0-fase3-mvp`
(durante a auditoria o remoto avançou para `fd1594f` com dois commits
novos — `f3bf6c3` "Revisar apresentação da arena e validar build Web"
e `fd1594f` "feat: agent codex", incluindo fontes/tema de UI — que
**não** fazem parte do estado auditado e precisam de conferência
própria, em especial origem/licença das fontes adicionadas),
Godot 4.7.2-stable, 34 scripts GDScript, 7.853 linhas em `game/`.
Fontes lidas: `AGENTS.md`, `PROMPT_MESTRE_REVISADO.md`, `docs/GDD.md`
(§12–15), `docs/adr/` (ADR-0001 a 0006), `docs/RELATORIO_FASE_3.md`,
`docs/PERFORMANCE.md`, `docs/MULTIPLAYER.md`, `docs/ASSET_LICENSES.md`,
`docs/BACKLOG.md`, `docs/DECISOES_D1_D12.md`.

## Veredito

O código está **conforme no essencial** e o MVP da Fase 3 é real:
simulação autoritativa separada por modo, cliente só envia intenções,
tipagem sintática completa, catálogos em tempo de edição, save JSON
validado, performance corrigida e medida, licenças registradas, sem
segredos no repo e sem conteúdo de fase futura. Os problemas são de
**robustez de entrada** (tipos inválidos geram `SCRIPT ERROR`), de
**limites do servidor** (conexões sem teto/timeout) e de
**crescimento** (arena monolítica de 1.820 linhas), além de uma
**falha intermitente** na reexecução da suíte de rede (6/7 hoje contra
7/7 relatado na entrega). Nada bloqueia o gate; três itens devem ser
resolvidos antes de conteúdo novo da Fase 4.

Contagem de achados: **P0: 0 · P1: 4 · P2: 7 · P3: 6**.

## Testes executados nesta auditoria (números de hoje)

| Verificação | Resultado |
|---|---|
| Import headless (log inteiro lido) | exit 0, sem erros/warnings |
| `--check-only` nos 34 scripts | 34/34 sem erro/warning |
| Harness solo `tests/test_runner.tscn` | **65/65 PASS**, exit 0 (warnings esperados do teste de save corrompido; vazamento de 8 objetos/4 recursos no encerramento do harness — achado P3-5) |
| Cena principal isolada (`--quit-after 60`) | exit 0, menu carrega, versão 0.5.0 |
| Arena isolada (`forest_arena.tscn`) | exit 0, modo SOLO, fila de 14 peças |
| Sonda de performance (Xvfb, qualidade Baixa) | draw calls **80,0** arena vazia / **113,2** estresse (11 peças); física média 0,14/1,14 ms; frame médio Xvfb 26,7/38,0 ms (**ambiente, não é iPhone XR**) |
| Suíte de rede fase3 (`run_net_tests.py`, 4 clientes reais locais) | **6/7 sessões** em 141,9 s (ver P1-4); divergência máx. entre réplicas 1,50 px (entrada rápida, peças ainda assentando); RTT médio 25,3 ms (inclui cliente com +150 ms artificiais); snapshot médio 1.929 B a ~20,4 Hz; servidor CPU média 3,19% de 1 núcleo, RSS ~134,8 MB |
| Sonda adversarial de tipos (GDScript isolado) | `int([])` → `SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor` e aborta a função (base do P1-1) |

Não verificável neste ambiente: FPS/toque/áudio no iPhone XR real,
partida LAN com pessoas, playtest com 5 pessoas, comportamento no
Safari/Web real. Nada disso é afirmado aqui.

## Achados P1 — corrigir antes de conteúdo novo da Fase 4

### P1-1. Entrada externa sem validação de tipo aborta funções com SCRIPT ERROR

Conversões `int()`/`float()`/`bool()` aplicadas direto sobre valores de
JSON/ConfigFile. Se o valor for array/objeto, a conversão não existe em
GDScript: gera `SCRIPT ERROR` e **aborta a função no meio** (provado
com sonda isolada nesta auditoria).

- Save: `game/progression/save_game.gd:54` (`int(raw.get("version"))`),
  `:79-80`, `:90-92`. Um save com `{"version": []}` quebra
  `load_data()` em vez de cair no padrão com cópia `.corrompido`,
  contrariando a promessa do GDD §14.5.
- Servidor: `game/multiplayer/net_session.gd:222`
  (`int(msg.get("t"))` no ping) e `:464`
  (`float(msg.get("value"))` nas intenções). Cliente bugado/malicioso
  gera erro no servidor e a intenção some sem `rejected` legível.
- Configurações: `game/config/game_settings.gd:37-47` (mesmo padrão
  sobre `cfg.get_value`).

Correção: helpers `_as_int/_as_float/_as_bool` com `typeof` antes de
converter — o padrão correto já existe em
`net_session.gd:243` (`_valid_stage_index`). Adicionar casos
adversariais ao harness (save e mensagens com tipos errados).
Esforço estimado: 1–2 h + testes.

### P1-2. Servidor sem teto de conexões, sem timeout e sem rate-limit fora das intenções

- `game/multiplayer/net_session.gd:144-160`: `_poll_server` aceita
  conexões WebSocket sem limite de peers. Há teto de salas (8) e de
  jogadores/sala (4), mas não de conexões ociosas.
- O rate-limit de 90/s (`net_session.gd:452-460`) vale só para
  `intent`. `create_room`/`join_room`/`join_quick`/`ping` não têm
  limite: força bruta do código de 5 caracteres (alfabeto de 31 →
  31⁵ ≈ 28,6 milhões) sem trava, flood de ping/erro e peers que nunca
  entram em sala nunca expiram.
- Salas em lobby nunca expiram: `created_msec` é gravado
  (`net_session.gd:268`) e nunca lido.

Impacto hoje é baixo (LAN, sem exposição pública, limitação declarada
em `MULTIPLAYER.md`), mas é pré-requisito antes de qualquer exposição
fora da LAN e barato de fechar agora: `MAX_PEERS`, timeout de
peer ocioso/lobby, rate-limit por tipo de mensagem e backoff em
tentativas de código. Esforço estimado: 2–4 h.

### P1-3. Arena monolítica mistura simulação, apresentação, input, rede, save e puzzle

`game/stages/forest_arena/forest_arena.gd` tem **1.820 linhas e 76
funções**: simulação física, habilidades, puzzles solo e em rede,
snapshot/réplicas do cliente, HUD, input, áudio, pontuação e save.
Funcionalmente a separação simulação×apresentação existe por modo
(SOLO/SERVER/CLIENT, cliente não simula física — conforme), mas a
Fase 4 (vertical slice: chefe, animações, mais eventos) vai crescer
exatamente neste arquivo. Refatorar depois, com o chefe dentro, custa
muito mais.

Correção recomendada como **primeira tarefa da Fase 4, antes de
conteúdo novo** (não agora, gate fechado): extrair a simulação pura
(estado + intenções + regras) de `ForestArena`, deixando apresentação/
input/rede como camadas que a consomem, com o harness 65/65 e a suíte
de rede como rede de segurança. Esforço estimado: 6–12 h incrementais.

### P1-4. Suíte de rede não é determinística: reexecução deu 6/7

Na entrega da Fase 3 a suíte fase3 passou 7/7; reexecutada nesta
auditoria, **6/7**: a sessão `quad-vitoria` perdeu em vez de vencer
(`fase=2 altura_max=100% soltadas=10 perdidas=4` — a torre do roteiro
derrubou 4 peças). Divergência máxima entre réplicas também foi
1,50 px na sessão de entrada rápida (peças ainda assentando na
medição), contra 0,000 px relatado.

Não é evidência de dessincronização (réplicas concordaram entre si;
foi a física/roteiro que divergiu), mas uma suíte que falha
intermitentemente perde o valor de gate. Correção: roteiro de vitória
mais robusto (esperar assentamento, margem maior, repetir a sessão uma
vez antes de declarar falha) e critério de divergência medido após
assentamento confirmado. Esforço estimado: 2–4 h.

## Achados P2 — corrigir durante a Fase 4

- **P2-1. `net_session.gd` (983 linhas) acumula servidor + cliente +
  estatísticas** e `main_menu.gd` (920 linhas, 7 telas) acumula todas
  as telas. Funcionam, mas cada tela/modo novo aumenta o custo de
  mudança. Separar por responsabilidade quando forem tocados.
- **P2-2. ADR-0006 ficou obsoleto sem sucessor.** Ele registra "uma
  sala por processo" (Fase 2); a Etapa C mudou para até 8 salas,
  lobby, entrada rápida e puzzle coletivo sem ADR novo. O AGENTS.md
  pede ADR para decisão relevante. Escrever ADR-0007 registrando o
  protocolo atual (1 h).
- **P2-3. Cabeçalhos de docs de estado desatualizados.** `GDD.md:3`
  diz "Nada neste documento está implementado além da tela inicial
  placeholder da Fase 0"; `PERFORMANCE.md:1` diz "nada medido ainda";
  `DECISOES_D1_D12.md` termina pedindo aprovação do gate da Fase 0.
  Como o GDD prevalece em conflito (AGENTS.md), cabeçalho errado é
  risco real de leitura. Atualizar os três cabeçalhos (30 min).
- **P2-4. Escrita do save não é atômica** (`save_game.gd:108-116`):
  `FileAccess.WRITE` trunca e grava; queda no meio corrompe o
  progresso (o fallback existe, mas perde tudo). Gravar em temporário
  e renomear. Leitura também não limita tamanho do arquivo
  (`save_game.gd:46-49`). Esforço: 1 h.
- **P2-5. Protocolo interno baseado em Dictionary sem tipo.**
  Tipagem sintática é 100% (391/391 funções com retorno tipado,
  891/891 variáveis tipadas ou inferidas, 0 parâmetros sem tipo), mas
  as fronteiras são dicionários: 150 referências a `Dictionary` no
  código, 57 só na arena e 45 no `net_session` (snapshot, estado do
  HUD, salas, slots). Erro de chave só aparece em runtime. Migrar
  gradualmente snapshot/estado para classes `RefCounted` tipadas
  durante a refatoração do P1-3.
- **P2-6. Lacunas de teste.** Cobertura atual é forte no caminho feliz
  (solo 65 casos, rede 7 sessões), mas não há: testes adversariais de
  entrada (P1-1/P1-2), teste de export Web automatizado além de
  HTTP/curl, nem teste de regressão de performance com limiar (a sonda
  mede, ninguém falha se regredir). Adicionar os três é barato e
  protege a Fase 4.
- **P2-7. Localização é só pasta vazia.** D11 previa estrutura de
  localização desde o MVP; `game/localization/` tem só `.gitkeep`,
  `locale/fallback="pt_BR"` está no `project.godot:35`, mas há 0
  chamadas `tr()` e todas as strings estão hardcoded em pt-BR.
  Aceitável para o MVP; decidir na Fase 4 se entra `tr()` nas strings
  novas para não aumentar a dívida.

## Achados P3 — cosméticos / higiene

- **P3-1.** Pastas placeholder vazias (`addons/`, `assets/`,
  `common/`, `localization/`, `utilities/` só com `.gitkeep`) e
  `.gitkeep` residual em pastas já povoadas (`config/`, `entities/`,
  `stages/`, `tests/`). `common/` puro está conforme (vazio). Limpar
  ou justificar.
- **P3-2.** Cena do menu carrega esqueleto morto da Fase 0:
  `main_menu.tscn` traz `InfoLabel` "Fase 0" e botão de status,
  escondidos em `main_menu.gd:53`. Remover da cena.
- **P3-3.** Versão duplicada: `project.godot:18` e
  `main_menu.gd:9` (`GAME_VERSION`) — hoje iguais
  (`0.5.0-fase3-mvp`), risco de divergir. Ler de
  `ProjectSettings.get_setting("application/config/version")`.
- **P3-4.** Duplicações menores: `MAGE_IDS` em `net_session.gd:35` e
  `save_game.gd:11`; `INTENT_NAMES` espelha o enum `Intent` da arena
  manualmente; helpers `_make_button/_make_label` duplicados entre
  HUD e menu. Hooks de teste em código de produção
  (`set_goal_height_for_test`, `force_spawn_next`, `debug_state` na
  arena) — úteis, mas documentar como API de teste.
- **P3-5.** Harness solo encerra com vazamento: "8 ObjectDB instances
  leaked / 4 resources still in use" no exit. Não afeta o jogo;
  limpar para o log de teste ficar limpo e erros reais aparecerem.
- **P3-6.** 43 `print()` em `net_session.gd` (log do servidor é
  intencional e útil em LAN, mas sem nível/verbosidade). Considerar
  flag de log quando houver hospedagem.

## Conforme e forte (verificado com evidência)

- **Visão/gates:** nenhum conteúdo de fase futura no código — busca
  por Rei Cogumelo, outros biomas, Fortaleza, Party Mode, Bênção do
  Rei e rankings só encontra o nome de cenário de teste "party"
  (1–4 jogadores). Escopo é exatamente o MVP do GDD §14–15.
- **Convenções:** estrutura function-first (`entities/`, `stages/`,
  `ui/`, `multiplayer/`, `puzzles/`, `progression/`); disco 100%
  `snake_case` (0 arquivos/pastas fora do padrão); 53 referências
  `res://` únicas conferidas contra o disco com caixa exata — nenhuma
  quebrada (as 3 "diferenças" são prefixos de diretório concatenados
  em runtime, todos existentes).
- **GDScript tipado:** 391/391 funções com retorno tipado, 891/891
  variáveis tipadas/inferidas, 0 parâmetros sem tipo. `Variant` só nas
  fronteiras de JSON (11 ocorrências). Dados em Resources tipados
  (`MageDefinition`, `StageDefinition`, `PieceDefinition`,
  `MaterialDefinition`, `PuzzleDefinition`); estado por instância fora
  do Resource (arena faz `duplicate()` da fase; nenhuma mutação de
  definição compartilhada encontrada).
- **Simulação × apresentação:** cliente envia só intenções
  (`net_session.gd:778-810`), servidor valida turno, mago, cooldown,
  anfitrião, fase e runa antes de aplicar (`net_session.gd:442-597`),
  recusa tentativa de ditar estado (`net_session.gd:223-225`), limita
  mensagem a 8 KB e intenções a 90/s. HUD só emite sinais
  (`hud.gd:12-14`) e exibe estado; nenhuma regra de gameplay na UI
  encontrada. Espelho local de regra no cliente é só anti-spam
  (`forest_arena.gd:359`), quem decide é o servidor.
- **Sinais / cenas isoladas:** comunicação por sinais, sem
  `get_parent()` nem caminhos `../` no código; menu e arena rodam
  sozinhos headless (verificado hoje).
- **Save como dado:** JSON versionado v1 com validação de tipos/faixas
  e clamp (`save_game.gd:72-105`), corrompido/versão futura preserva
  cópia `.corrompido` e volta ao padrão, nenhum `load()` de `user://`
  no projeto inteiro.
- **Catálogos:** registros em tempo de edição
  (`mage_catalog.gd`, `stage_catalog.gd`, `rune_catalog.gd`); nenhum
  `DirAccess` listando pastas para catálogo (só cópia do save
  corrompido e teste).
- **Performance:** fundo assado em 1 sprite 1280×720, peças/fantasma/
  réplicas em cache sem `_draw`, `_draw` restante só em efeitos
  transitórios com `queue_redraw` condicionado a timer ativo
  (`forest_arena.gd:1086-1097`) e ambientes limitados a 12–15 Hz só na
  qualidade Alta (`fireflies.gd:27-29`, `arena_static.gd:40-42`);
  HUD com cache a 10 Hz; texturas no tamanho real (magos 384 px de
  altura, peças/UI 256×256, fundo 1280×720) com importação lossy +
  mipmaps; testes fora do export (`export_presets.cfg`
  `exclude_filter="tests/*"`); qualidade Baixa padrão. Sonda de hoje
  confirma a ordem de grandeza (80/113 draw calls contra 632/988 da
  v3 reprovada).
- **Segurança/segredos:** varredura por padrões de token/chave e por
  nomes de arquivo sensíveis no repo: nada encontrado. `.gitignore`
  cobre `.godot/`, builds, zips, bundles e manifestos. Nome de jogador
  sanitizado e limitado a 16 caracteres no servidor
  (`net_session.gd:227-237`); código de sala gerado com RNG
  randomizado (`net_session.gd:711-717`).
- **Licenças:** todo asset presente no jogo consta em
  `ASSET_LICENSES.md` com origem — fundo e 4 magos e texturas v4
  (IA original), cogumelo derivado, 12 OGG sintetizados por script,
  ícone original. Assets CC0 da v3 foram removidos do jogo e do
  export; a seção deles no documento é registro histórico declarado.
  Nada sem licença clara é redistribuído.
- **Git:** `main` sincronizada com `origin/main` (`55b0c7b`), status
  limpo antes desta auditoria, histórico íntegro e legível por etapa.
- **Versão consistente:** `project.godot`, tela do menu, README e
  relatório da Fase 3 dizem `0.5.0-fase3-mvp`.

## Recomendação objetiva

**Antes do gate/conteúdo da Fase 4** (pode ser feito já, sem abrir a
fase, por ser correção e não conteúdo): P1-1 (validação de tipos +
testes adversariais), P1-2 (limites do servidor) e P1-4 (suíte de rede
determinística). Somados: ~5–10 h estimadas.

**Como primeira tarefa da Fase 4, se aprovada:** P1-3 (extrair a
simulação da arena) antes de chefe/animações, aproveitando para
P2-5 (snapshot tipado).

**Durante a Fase 4:** P2-1 a P2-4, P2-6, P2-7 e os P3 quando os
arquivos forem tocados.

**Não verificável aqui e continua com o usuário:** FPS/estética/toque/
áudio no iPhone XR real, LAN com pessoas até 4, playtest com 5
pessoas, iOS/Safari exato, navegador desktop de referência e
confirmação de D5/D9/D10. O gate da Fase 4 continua aguardando essas
validações e a aprovação explícita do usuário.

---

## Adendo 2026-12-29 (noite) — auditoria pelo `AGENTS (1).md` e commits `f3bf6c3`/`fd1594f`

O proprietário esclareceu que o documento é o **`AGENTS (1).md`** na raiz
do repo (254 linhas, commit `fd1594f` "feat: agent codex"), lido
integralmente para este adendo. Estado auditado agora: `main` em
`81d84e5`, versão `0.5.1-revisao-visual`, incluindo `f3bf6c3`
"Revisar apresentação da arena e validar build Web" (44 arquivos) e o
próprio `fd1594f` (só adiciona o handoff, 254 linhas, nenhum código).

### Conflito de estado e resolução (regra 1.2 do próprio handoff)

O `AGENTS (1).md` é um handoff de 29/12/2026 para o Codex CLI com
estado de referência **Fase 1 (`0.1.0-fase1`)**, missão de redesign
visual da Fase 1 e proibição de avançar à Fase 2 sem aprovação
(seções 1.4, 2.6, 10, 11.6, 12). O checkout real é posterior: o
proprietário aprovou explicitamente a Fase 2 (após o playtest "física
muito boa, estética ruim") e a Fase 3 ("passe para fase 3 mas melhore
e refine muito", após reprovar lag/sprites no iPhone XR), o MVP
`0.5.0-fase3-mvp` foi entregue em `55b0c7b` e depois entraram a revisão
visual `0.5.1` e o handoff. Pela seção 1.2 do próprio documento
("Pedido atual e decisões explícitas do proprietário prevalecem... Em
conflito, esclareça e registre") e pela 1.3 ("confirme a versão atual,
não restaure código velho"), **Fase 2/3 não são violação de gate** e
nada deve ser revertido. O que está desatualizado no handoff é o
estado/fase/agente principal (Codex CLI como principal; na prática
Muse e Codex alternaram) e a missão imediata. O relatório da revisão
visual (`docs/RELATORIO_REVISAO_VISUAL_FASE_1.md`) já registrou esse
conflito corretamente ao aplicar o pedido sobre o checkout da Fase 3
sem apagar entregas posteriores. A consolidação dos dois documentos é
proposta no fim deste adendo e **aguarda aprovação** — não foi feita.

### Commit `f3bf6c3` — o que mudou e conformidade

Mudanças de código (5 scripts + projeto + tema/fontes + testes):

- **Mundo lógico fixo também no solo** (`forest_arena.gd:129-141`):
  centro/base fixos 640/640 em todos os modos, fundo em 1280×720;
  `project.godot` stretch `canvas_items`/`keep` (era `expand`) e tema
  customizado. **ADR-0007** registra a decisão e é coerente com a
  implementação (letterbox, sem mover colliders/peças/runa/guia;
  entrada convertida pelo viewport). Ressalva: o número 0007 foi usado
  aqui, então o ADR do protocolo de rede recomendado no P2-2 desta
  auditoria passa a ser o **ADR-0008** quando escrito.
- **HUD por regiões** (`hud.gd`): painéis índigo translúcidos com
  filete dourado (`MedievalUI.dark_panel()`), topo esquerdo distingue
  **Atual** e **A seguir** (o campo antigo "Próxima" exibia a peça
  ativa — correção real), perdas dinâmicas; topo central "Alcance a
  runa · altura %" + "Estável X / 3,0 s" + barra; reiniciar/menu topo
  direito; esquerda/direita/Girar rodapé esquerdo; habilidade com
  ícone+nome, cooldown real em segundos e `disabled`
  (`hud.gd:353-366`) e SOLTAR destacado no rodapé direito. Snapshot
  replica `following_piece`/`stability_text` ao cliente
  (`forest_arena.gd` `snapshot_state`), sem quebrar o protocolo
  (campos aditivos). Não há "tempo restante" no topo central porque
  não existe timer de partida nas regras — desvio apenas textual da
  tabela da seção 2.3, sem regra inventada. **Miniatura gráfica da
  peça continua ausente** (forma/material só em texto; já registrado
  como P2 no relatório da revisão).
- **Glifos quebrados**: emojis removidos dos rótulos (mapa,
  multiplayer, créditos, sons, cadeado, coroa do anfitrião, cogumelo do
  mapa virou ✦) e tema `game/ui/theme/game_theme.tres` com Noto Sans +
  Noto Sans Symbols + Symbols 2 como fallbacks. Restam apenas símbolos
  tipográficos (✦ ❄ ✹ ❀ ★ ☆ ⚠ ⚙ ➜ ⚡ ✔ ◀ ▶ ↓) cobertos pelas fontes
  embutidas — verificado por varredura de código e pela captura Web
  `docs/art/fase1-revisao-web-arena.png` (glifos legíveis, HUD nas
  regiões da seção 2.3). Não depende mais de emoji da fonte do sistema.
- **Licenças das fontes**: `game/ui/theme/fonts/OFL.txt` presente
  (SIL OFL 1.1, "Copyright 2018 The Noto Project Authors"), registro em
  `docs/ASSET_LICENSES.md:10` confere (origem, licença, uso, sem
  alteração) e créditos no jogo citam as fontes
  (`main_menu.gd:539`). Conforme AGENTS.md do repo e seção 5 do
  handoff.
- **Acessibilidade**: foco visível dourado e `FOCUS_ALL` nos botões
  (`medieval_ui.gd`), estados normal/hover/pressed/disabled
  preservados, ícone+texto nas ações, reduzir efeitos já existente
  (partículas/vaga-lumes/movimento do mago) e som com mudo/volumes.
  Botões de controle com 80–84 unidades lógicas de altura.
- **Menu sem modos fictícios**: Jogar, Mapa, Escolher mago,
  Multiplayer (até 4), Configurações e Créditos são todos funcionais
  no MVP; nenhum relatório de desenvolvimento na UI.
- **Testes novos**: harness solo ganhou resize com peça ativa
  (844×390 preserva centro/base/ghost), resize durante cooldown com
  peça congelada (1024×768 preserva posição/freeze/recarga), preview
  ativa≠seguinte, snapshot com os campos novos e estado entre peças.
  Runner de rede passou a funcionar no Windows sem `/proc` (sem
  inventar métricas). Evidências 32–39 e 9 capturas versionadas,
  incluindo Web/Chromium local com 0 erros de console e 18 avisos
  WebGL após resize declarados.
- **Docs**: AGENTS.md do repo, README, CHANGELOG, PERFORMANCE,
  ART_DIRECTION, TEST_PLAN, ARCHITECTURE e ADR-0001 atualizados de
  forma coerente; versão `0.5.1-revisao-visual` consistente em
  `project.godot:18`, `main_menu.gd:9` e README (a duplicação de
  versão do P3-3 continua existindo, hoje sincronizada).

### Seção 2 do handoff aplicada ao estado atual

- **Arte em camadas editáveis**: fundo, pedestal/linha da runa
  (`ArenaStatic`), peças, magos, ghost e HUD são elementos separados e
  dinâmicos; nenhuma imagem única com HUD/peça embutidos. **Desvio
  justificado**: o fundo é uma imagem pintada assada única
  (`forest_background.gd:3-12`), sem os 3–4 planos de parallax da
  seção 2.2 — foi a correção do lag reprovado pelo proprietário no
  iPhone XR (draw calls 988→~110 em estresse no ambiente), decisão
  posterior que prevalece pela regra 1.2. Vaga-lumes só na qualidade
  Alta.
- **Proporções/resize**: mundo lógico 1280×720 com letterbox cobre
  16:9 sem faixas, 19,5:9 (844×390 → 693×390 + faixas laterais) e 4:3
  (1024×768 → 1024×576 + faixas verticais), com capturas reais e
  testes de resize em partida/cooldown executados. **Portrait
  acidental não tem aviso de orientação** (só letterbox pequeno) e
  **safe areas não são tratadas explicitamente** (nenhum uso de
  `DisplayServer.get_display_safe_area`; o letterbox lateral em
  19,5:9 mitiga notch, mas não foi verificado no XR real).
- **Alvos de toque**: 80–84 unidades lógicas de altura ≈ 45–48 px CSS
  em janela 844×390 (escala 0,542) e ≈ 46–48 px CSS no XR paisagem
  (896×414, escala 0,575) — dentro da proposta de ~44–48 px; a
  **largura** dos botões ◀ ▶ (76 unidades ≈ 41–44 px CSS) fica no
  limite inferior. Medição efetiva no aparelho continua pendente.

### Seções 6/8/9 — conformidade

- **Seção 6 (stack/arquitetura)**: conforme — Godot 4.7.2-stable,
  GDScript tipado, Compatibility, 1280×720, Web sem threads, pt-BR,
  landscape, function-first, Resources tipados, simulação × input ×
  apresentação × rede separados, save JSON versionado validado.
  Multiplayer autoritativo WebSocket até 4 já existe (Fase 3),
  adiantado em relação ao handoff, com as aprovações registradas.
- **Seção 8 (rotina)**: baseline/testes/Web/Git seguidos na revisão
  visual com evidências versionadas e limitações declaradas (Chromium
  local ≠ Safari físico; Windows/Intel ≠ iPhone). Builds fora do Git,
  `.playwright-cli/` ignorado.
- **Seção 9 (metas/gates)**: metas continuam metas — FPS/carga/toque/
  áudio/safe areas no iPhone XR real, playtest com 5 pessoas e
  aprovação estética **continuam pendentes do usuário**; nada disso é
  afirmado. O gate da Fase 4 segue aguardando aprovação explícita.

### Verificações executadas neste adendo (números de hoje)

| Verificação | Resultado |
|---|---|
| Import headless, 1ª vez neste checkout (log inteiro lido) | exit 0, **mas com ERRORs**: tema customizado tentou carregar as fontes Noto antes de importadas (`game_theme.tres` Parse Error, "Error loading custom project theme"); a importação concluiu e se autocorrigiu |
| Import headless, 2ª vez | exit 0, **0 ERROR** no log |
| `--check-only` nos 5 scripts alterados por `f3bf6c3` | 5/5 exit 0, sem erro/warning |
| Harness solo (inclui testes novos de resize/preview/snapshot) | **70/70 PASS**, exit 0, 0 `SCRIPT ERROR`; vazamento de 8 objetos/4 recursos no encerramento persiste (P3-5) |
| Suíte de rede | **não reexecutada** neste adendo: `f3bf6c3` só adiciona campos ao snapshot e torna o sampler Windows-safe; a fragilidade do roteiro (6/7 na auditoria principal, 7/7 na execução final da revisão, divergência máx. 1,612 px) continua valendo como P1-4 |

### Novos achados

- **P2-8. Fontes Noto custam tamanho e draw calls.** Os três `.ttf`
  somam 1,48 MB; o `index.pck` foi de 950.072 B (Fase 3) para
  1.783.260 B (+88%) e a sonda da revisão mediu draw calls de estresse
  109→137,4 no mesmo ambiente. Para Web mobile é custo de carga real:
  subsetting das fontes aos glifos usados (latim pt-BR + símbolos da
  UI) deve recuperar a maior parte sem perder cobertura. Esforço
  estimado: 1–3 h + revalidação visual/Web.
- **P2-9. Portrait sem aviso e safe area implícita.** Sem tela/aviso
  "gire o aparelho" em retrato e sem leitura de safe area; depende só
  do letterbox. Resolver junto da validação no XR (se o letterbox
  bastar, registrar em ADR; senão, aviso em portrait + margens de
  safe area). Esforço estimado: 1–2 h.
- **P3-7. Primeiro import em checkout limpo polui o log com ERRORs do
  tema/fontes** (reproduzido hoje; exit 0 e autocorreção no import).
  Confunde a baseline da seção 8.1 ("ler o log inteiro") e pode
  mascarar erro real. Mitigar documentando "rode o import duas vezes
  em checkout limpo" no README/AGENTS ou adiando o tema customizado.
- **P3-8. Dois documentos de agentes com nomes quase iguais**
  (`AGENTS.md` × `AGENTS (1).md`) e estados conflitantes na superfície
  — risco real de um agente futuro seguir o handoff desatualizado e
  tentar "voltar à Fase 1". Consolidação proposta abaixo.

Nenhum P0/P1 novo. Os P1-1 a P1-4 da auditoria principal continuam
abertos e inalterados por estes commits.

### Proposta de consolidação dos AGENTS (aguarda aprovação do proprietário)

1. Manter **um único `AGENTS.md`** na raiz como contrato vivo,
   incorporando do handoff o que ele traz de novo e ainda não está no
   AGENTS atual: regra de conflito 1.2 explícita, critérios de
   HUD/regiões e glifos da seção 2.3, resize/mundo lógico da 2.4
   (já ADR-0007), rotina de baseline da seção 8, classificação
   P0–P3 e formato de evidências da seção 9, e a identidade/paleta da
   seção 5 como referência rápida (sem duplicar o GDD).
2. Atualizar o estado no documento consolidado: Fase 3 MVP entregue
   (0.5.1), gate da Fase 4 aguardando o usuário, pendências reais
   (XR/FPS/playtest), agentes alternando Muse/Codex sob o mesmo
   contrato.
3. Aposentar o `AGENTS (1).md`: mover para
   `docs/historico/AGENTS-handoff-codex-2026-12-29.md` (preserva o
   histórico, some o nome duplicado da raiz) ou removê-lo após a
   consolidação, conforme preferência do proprietário.
4. Não consolidar sem aprovação: esta auditoria só propõe; nenhum dos
   dois arquivos foi alterado neste adendo.

---

## Fechamento 2026-12-29 (noite) — P1 corrigidos, validação final e push

As correções abaixo foram executadas em etapas (A–E) após aprovação do
proprietário, sem conteúdo novo e sem iniciar a Fase 4 (gate continua
aguardando o proprietário). Versão resultante: **`0.5.2-pos-auditoria`**
(bump de patch sobre `0.5.1-revisao-visual`; registros históricos das
seções acima e dos relatórios antigos não foram alterados).

### Consolidação dos AGENTS (resolve P3-8; proposta do adendo aprovada)

- Commit `afe6421`: um único `AGENTS.md` na raiz como contrato vivo
  (regra de conflito, HUD/glifos, resize/mundo lógico ADR-0007, rotina
  de baseline, classificação P0–P3, formato de evidências, estado real
  Fase 3/gate Fase 4); handoff aposentado em
  `docs/historico/AGENTS-handoff-codex-2026-12-29.md` (não é instrução
  vigente). No mesmo commit: **ADR-0008** registra o protocolo
  multiplayer da Fase 3 (até 8 salas, lobby, entrada rápida, puzzle
  coletivo) e o ADR-0006 foi marcado como sucedido — fecha o **P2-2**.
  Cabeçalhos de estado de `GDD.md` e `PERFORMANCE.md` atualizados —
  fecha a maior parte do **P2-3** (resta conferir `DECISOES_D1_D12.md`).

### P1-1 — Validação de tipos de entrada externa ✔ corrigido (`11cd0d4`)

`SafeConvert` em `game/common/` valida `typeof` antes de converter;
save, configurações, mensagens de cliente no servidor e snapshot no
cliente caem no padrão seguro ou recebem recusa legível, nunca
`SCRIPT ERROR`. Strings numéricas legítimas seguem aceitas; JSON
externo via parse silencioso. Evidência: harness solo 70→94 casos com
adversariais de save/config/rede/cliente/snapshot; sessão
`adversarial` na suíte fase3 com 0 `SCRIPT ERROR` no `server.log`
(o orquestrador conta e reprova).

### P1-2 — Limites do servidor ✔ corrigido (`11cd0d4`)

Teto de 48 conexões com recusa legível (fechamento gracioso com
flush), timeout sem sala 90 s / ocioso 10 min no lobby / 30 min em
partida, rate-limit de todas as mensagens (90 intenções/s, 10 ping/s,
10 ops de sala/s, 120/s total; 200 descartes desconectam), expiração
de sala em lobby parada (10 min) e trava anti-força-bruta de código
(4 erros livres por peer, espera progressiva até 120 s; 30 erros/10
min por IP bloqueiam 60 s). Valores em `docs/MULTIPLAYER.md` e nota
no ADR-0008. Evidência: casos de limites com relógio injetável e teto
com WebSocket real no harness; sessão adversarial verde.

### P1-4 — Suíte de rede determinística ✔ corrigido (`3692fc9`)

Diagnóstico: `quad-vitoria` soltava sobre torre balançando e continuava
soltando acima da runa; a divergência de 1,50–2,90 px media réplicas
interpolando em instantes diferentes. Correção: soltura só com
estrutura assentada (linear+angular sustentados) e fantasma confirmado
no snapshot, construção estável por desenho (para ao alcançar a runa),
barreiras de término e esperas por estado observável; critério de
divergência **após assentamento confirmado** (≤0,5 px/0,5°) reprova a
sessão, lag de interpolação em movimento é só reportado. Limpeza de
peça ejetada pós-partida + caso no harness. Evidência na etapa:
fase3 **8/8 em três execuções completas consecutivas** (divergência
assentada 0,000 px, 0 `SCRIPT ERROR`), regressão fase2 **13/13**,
harness solo 95/95.

### P1-3 — Decomposição da arena ✔ corrigido (`d90d231`..`7d2836c`)

`ForestArena` de **1.863 → 886 linhas**, extraindo sem mudar regras:
`ArenaSimulation` (estado+intenções+regras, `d90d231`), `ArenaEffects`
(`1ad256c`), vistas do cliente/fantasma e snapshot na simulação
(`25b5002`), `ArenaHudPresenter` (`89c933c`); correção de regressão do
presenter sem setup no servidor (`a75f7eb` — snapshot quebrava com
`SCRIPT ERROR` a cada broadcast; setup agora incondicional).
Arquitetura registrada em `docs/ARCHITECTURE.md` (`f2bca74`) e
evidência visual em `docs/art/etapa-d-arena.png` (`7d2836c`, Xvfb).
Harness solo 95/95 ao fim da etapa e suíte de rede revalidada.

### Validação final (Etapa E, 2026-12-29 — números desta execução)

Ambiente: Linux do agente, Godot 4.7.2-stable headless/Xvfb
(llvmpipe). **Não é** navegador real, iPhone XR nem playtest.

| Verificação | Resultado |
|---|---|
| Import headless, 2 passadas (log inteiro lido) | exit 0 nas duas; 2ª passada com **0 ERROR** |
| `--check-only` em todos os scripts `.gd` de `game/` (excl. `.godot`) | **40/40** sem erro/warning |
| Harness solo completo | **95/95 PASS**, 0 `SCRIPT ERROR` (persiste o vazamento de encerramento do P3-5: 8 objetos/4 recursos) |
| Suíte de rede fase3 (1 execução nesta etapa; 3× na etapa C + 1× na D) | **8/8 sessões** em 192,7 s, **0 `SCRIPT ERROR` no servidor**, divergência assentada máx. **0,100 px** (tolerância 0,5), todas as sessões assentadas; snapshot médio 2.013 B a ~20,2 Hz; servidor CPU média 3,38% de 1 núcleo, RSS ~136,4 MB |
| Sonda de performance (Xvfb, qualidade Baixa) | draw calls **79,0** arena vazia / **111,0** estresse (10 peças assentadas + fantasma) — sem regressão vs. auditoria (80/113) e revisão (estresse até 137); frame médio Xvfb 29,0/37,3 ms é do ambiente, **não é FPS de aparelho** |
| Export Web release p/ `builds/web/` (fora do Git) + HTTP local | export exit 0; `curl` 200 em HTML/JS/WASM/PCK (WASM `application/wasm`); `index.pck` **1.816.284 B** (baseline pós-fontes 1.783.260 B, +1,9% pelos scripts novos — P2-8 segue aberto), `index.wasm` 39.514.754 B (inalterado). **Não é teste de navegador** |
| Screenshot de gameplay final (Xvfb) | `docs/art/etapa-e-gameplay.png` (1280×720), conferida visualmente: HUD por regiões, torre, fantasma congelado, mago do Gelo, linha da runa legíveis; banner de runas com texto cortado na captura (observação visual menor, sem impacto de regra) |

Regressão fase2 13/13 não repetida nesta etapa (provada na etapa C;
nada falhou que a exigisse).

### O que restou aberto (P2/P3 — para a Fase 4 ou quando os arquivos forem tocados)

- **P2-1** `net_session.gd`/`main_menu.gd` grandes (separar por responsabilidade ao tocar).
- **P2-3** (resto) cabeçalho de `DECISOES_D1_D12.md` ainda pede aprovação do gate da Fase 0.
- **P2-4** escrita do save não atômica + leitura sem limite de tamanho.
- **P2-5** protocolo interno em `Dictionary` sem tipo (migrar snapshot/estado p/ classes tipadas).
- **P2-6** (parcial) testes adversariais entraram com P1-1/P1-2; faltam teste de export Web além de HTTP/curl e regressão de performance com limiar.
- **P2-7** localização só pasta vazia (0 chamadas `tr()`).
- **P2-8** fontes Noto: subsetting para recuperar tamanho do `.pck`/draw calls.
- **P2-9** portrait sem aviso de orientação; safe area só implícita via letterbox (decidir com a validação no XR).
- **P3-1** pastas placeholder/`.gitkeep` residuais. **P3-2** esqueleto morto da Fase 0 na cena do menu. **P3-3** versão duplicada (`project.godot` × `GAME_VERSION`, hoje sincronizadas em 0.5.2). **P3-4** duplicações menores e hooks de teste em produção. **P3-5** vazamento no encerramento do harness (confirmado nesta etapa). **P3-6** `print()` do servidor sem nível de log. **P3-7** 1º import em checkout limpo polui o log com ERRORs do tema/fontes (mitigado: AGENTS manda importar 2×).

Fechados além dos P1: P2-2 (ADR-0008), P2-3 parcial (GDD/PERFORMANCE),
P3-8 (AGENTS único).

### Gate da Fase 4 — continua com o proprietário

Nada de conteúdo novo foi iniciado. Pendências do gate: FPS/estética/
toque/áudio no iPhone XR real (com versão exata de iOS/Safari),
partida LAN com pessoas (até 4, incluindo reconexão), playtest com 5
pessoas, navegador desktop de referência e confirmação de D5/D9/D10.
