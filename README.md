# Coroa em Ruínas

Puzzle de construção com física, magia e puzzles de raciocínio. Quatro magos aprendizes (Fogo, Gelo, Natureza e Arcano) recuperam os fragmentos da Coroa Rúnica roubada pelo Cavaleiro do Vazio, atravessando quatro biomas e a Fortaleza Anti-Magia. Campanha individual e cooperativa online, competitivo e Party Mode, até 4 jogadores.

## Estado atual

**Fase 0 — Planejamento e validação do ambiente: executada em 2026-12-28, aguardando aprovação do gate para a Fase 1.**
O que existe hoje: projeto Godot executável com tela inicial placeholder, documentação essencial, exportação Web validada localmente (ver `docs/RELATORIO_FASE_0.md`). Ainda **não** há gameplay: o protótipo é a Fase 1.

## Tecnologia (decisões aprovadas)

| Item | Definição |
|---|---|
| Engine | Godot **4.7.2-stable** (versão fixada na Fase 0) |
| Linguagem | GDScript tipado |
| Renderer | Compatibility |
| Plataforma prioritária | Web Mobile (navegador do celular, sem instalação) |
| Complementares | Android, iOS, Windows |
| Orientação | Horizontal |
| Multiplayer | WebSocket + servidor autoritativo headless (a validar na Fase 2) |
| Idioma inicial | Português brasileiro |
| Monetização | Fora do escopo inicial; nenhuma vantagem paga |

## Como abrir e rodar

1. Instale a Godot 4.7.2-stable (https://godotengine.org/download) — no Windows, o editor padrão da mesma versão.
2. Abra `game/project.godot` no editor e pressione F5, ou por linha de comando:
   `godot --path game`
3. Validação headless: `godot --headless --path game --import` e `godot --headless --path game --quit-after 30`

## Como exportar para Web

1. Instale os export templates da 4.7.2 (Editor → Manage Export Templates, ou baixe `Godot_v4.7.2-stable_export_templates.tpz` da release oficial).
2. O preset **Web** já está em `game/export_presets.cfg` (sem threads, para hospedagem simples sem cabeçalhos COOP/COEP).
3. `godot --headless --path game --export-release "Web" ../builds/web/index.html`
4. Sirva a pasta `builds/web/` com qualquer servidor estático e abra no navegador.

## Estrutura do repositório

```
├── PROMPT_MESTRE_REVISADO.md   # visão oficial e plano de fases com gates
├── FASE_0_PLANEJAMENTO.md      # pacote de preparação aprovado
├── docs/                       # GDD, arquitetura, multiplayer, testes, arte, ADRs, relatório da Fase 0
└── game/                       # projeto Godot (function-first)
    ├── addons/ assets/ common/ config/ entities/
    ├── localization/ stages/ ui/ utilities/ tests/
    ├── project.godot
    └── export_presets.cfg
```

## Documentos

Comece por `docs/RELATORIO_FASE_0.md` (o que foi feito e evidências), `docs/GDD.md` (regras oficiais) e `docs/DEVELOPMENT_PLAN.md` (fases e gates). Regras para agentes: `AGENTS.md`.
