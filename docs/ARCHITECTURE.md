# Arquitetura — Coroa em Ruínas

Fase 0, 2026-12-28. Decisões relacionadas: `adr/ADR-0001-engine-renderer-plataforma.md`, `adr/ADR-0002-multiplayer.md`.

## Princípios

- Modular, orientado a componentes, baixo acoplamento, scripts tipados, sinais para comunicação, configuração orientada a dados (Resources), máquinas de estado para comportamento complexo, persistência versionada, testabilidade.
- **Simulação × apresentação separados desde o protótipo.** A simulação (peças, física, regras, pontuação) não depende de UI nem de rede; a apresentação exibe estado. É o que permite o mesmo núcleo rodar solo, no servidor autoritativo headless e nos clientes.
- Cliente envia **intenções** (mover, rotacionar, soltar, habilidade); servidor mantém autoridade do estado (Fase 2 em diante). Solo roda a simulação localmente pela mesma interface.
- Evitar scripts gigantes, duplicação, dependência circular e abstração sem uso prático.

## Estrutura de pastas (function-first)

Adotada da skill `godot-project-organization` (grndctrl, MIT), compatível com a estrutura do prompt mestre:

```
game/
├── addons/        # plugins de terceiros
├── assets/        # só assets globais (música, fontes)
├── common/        # sistemas reutilizáveis e puros (sem referência ao jogo)
├── config/        # configurações do jogador
├── entities/      # o que existe no mundo: characters/, pieces/, bosses/, obstacles/
├── localization/  # textos traduzidos (pt-BR primeiro)
├── stages/        # biomas/fases: forest_arena/ (Fase 1), underground_city/, desert/, frozen_citadel/, void_fortress/
├── multiplayer/   # sessão de rede (Fase 2): net_session.gd (autoload), piece_replica.gd
├── ui/            # telas: main_menu/ (Fase 0), hud/, lobby/...
├── utilities/     # autoloads e ajudantes específicos do jogo
└── tests/         # testes automatizados
```

Regras: uma coisa = uma pasta folha (cena + script + `art/`/`data/`/`sound/` locais); disco em `snake_case`, código/nós em `PascalCase`; `common/` não referencia código do jogo; catálogos por registro em tempo de edição, nunca varredura de pasta em runtime.

## Configuração fixada na Fase 0

- Godot **4.7.2-stable** (`4.7.2.stable.official.ed1daf0bf`), GDScript, renderer **Compatibility** (`gl_compatibility`, também no mobile).
- Janela base 1280×720, stretch `canvas_items`, aspect `keep` desde a revisão visual de 2026-12-29 (ADR-0007), orientação `landscape`. O registro anterior usava `expand`.
- Locale fallback `pt_BR`. Preset Web sem threads (hospedagem estática simples, sem COOP/COEP) — reavaliar se performance exigir threads.
- Física 2D nativa; thread separada de física 2D desligada inicialmente (simplicidade e previsibilidade; medir antes de mudar).

## Dados e persistência (planejado)

- Resources tipados para materiais, peças, personagens e habilidades (definições somente-leitura; estado por instância fora do Resource).
- Save em JSON versionado (`format`, `version`, `data`) com validação e migração; nunca executar código vindo de save.

## Auditoria das skills (2026-12-28, clones em `~/workspace/tools/skills-audit/`, fora do repo)

| Skill/origem | Licença | Instalada no projeto? | Adaptação | Validada em quê |
|---|---|---|---|---|
| `godot-project-organization` (grndctrl/godot-skills, commit 9cbc5ca) | MIT (LICENSE presente) | Não copiada; orientação aplicada à estrutura | Nenhuma (texto multiplataforma) | Leitura integral do SKILL.md; estrutura criada conforme a skill. Script de auditoria **não executado** nesta sessão (ver relatório) |
| 14 skills `godot-*` (edemaistre/godot-expert-skills, v0.1, commit 3f3d5be) | **Sem arquivo de licença na raiz do clone** | Não copiadas nem redistribuídas | Autor testou só macOS/Godot 4.7.2; procedimentos adaptados ao Linux e revalidados localmente | Leitura de godot-expert, architecture, 2d, gameplay, ui, multiplayer, performance-export; uso como orientação, não como garantia |

Scripts das skills **não foram executados**: a Fase 0 usou a Godot oficial diretamente. Qualquer uso futuro de script de skill exige leitura prévia e registro aqui.

## Multiplayer implementado (Fase 2, 2026-12-28)

`ForestArena` tem modos `SOLO`/`SERVER`/`CLIENT`: o servidor headless roda a
mesma simulação sem HUD/input; o cliente envia intenções e exibe réplicas
interpoladas dos snapshots (20 Hz, JSON sobre `WebSocketPeer`). Sessão de
rede no autoload `NetSession` (`game/multiplayer/`), que sobrevive à troca
de cena. Protocolo, turnos e limites: `MULTIPLAYER.md`, GDD seção 13 e
ADR-0006. Coordenadas autoritativas fixas 1280×720 nos modos de rede.

## Arena decomposta (P1-3 da auditoria, 2026-12-29)

`ForestArena` (1.863 linhas/76 funções) virou orquestradora fina
(886 linhas) sobre módulos na mesma pasta folha
`game/stages/forest_arena/`, sem mudança de comportamento, regras,
protocolo ou visual:

- `arena_simulation.gd` (`ArenaSimulation`, Node2D filho): estado da
  partida, fila/fantasma, peças físicas, habilidades/cooldowns, vento,
  vitória/derrota, pontuação, eventos replicados, puzzle coletivo e
  serialização de snapshot/debug. Não conhece HUD/input/áudio/save;
  avisa a arena por sinais. Mesmo módulo no solo e no servidor; no
  cliente guarda só o espelho do snapshot e nunca avança física.
- `arena_effects.gd`: feixe de magia, explosão e poeira de impacto
  (desenho só com efeito ativo). `arena_ghost_view.gd`: fantasma em
  cache. `arena_client_view.gd`: réplicas, magos por jogador e
  eventos do snapshot no cliente. `arena_hud_presenter.gd`: estado do
  HUD e status da sala.
- `forest_arena.gd` mantém montagem da cena, tradução de
  input em intenções, aplicação de snapshots, puzzle-UI, save/áudio e
  a API pública anterior (delegação + propriedades de encaminhamento
  para a simulação), para testes/menu/rede não mudarem.
