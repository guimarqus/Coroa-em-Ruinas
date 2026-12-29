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
