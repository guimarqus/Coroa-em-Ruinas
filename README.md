# Coroa em Ruínas

Puzzle de construção com física, magia e puzzles de raciocínio. Quatro magos aprendizes (Fogo, Gelo, Natureza e Arcano) recuperam os fragmentos da Coroa Rúnica roubada pelo Cavaleiro do Vazio, atravessando quatro biomas e a Fortaleza Anti-Magia. Campanha individual e cooperativa online, competitivo e Party Mode, até 4 jogadores.

## Estado atual

**Fase 0 — Planejamento e validação do ambiente: executada em 2026-12-28; correções do gate (auditoria independente A01–A13) aplicadas no mesmo dia. Aguardando aprovação explícita do usuário para a Fase 1.**
O que existe hoje: projeto Godot executável com tela inicial placeholder, documentação essencial, build Web exportada e servida localmente com evidências. Ainda **não** há gameplay: o protótipo é a Fase 1. Teste em navegador real (iPhone XR/Safari e Windows) é pendência do usuário, com procedimento no relatório corrigido — HTTP 200 não é teste de navegador.

## Tecnologia (decisões aprovadas)

| Item | Definição |
|---|---|
| Engine | Godot **4.7.2-stable** (versão fixada; não usar outra sem ADR) |
| Linguagem | GDScript tipado |
| Renderer | Compatibility |
| Plataforma prioritária | Web Mobile (navegador do celular, sem instalação) |
| Aparelho de referência | iPhone XR / Safari (versão do iOS a confirmar) |
| Complementares | Android, iOS, Windows |
| Orientação | Horizontal |
| Multiplayer | WebSocket + servidor autoritativo headless (a validar na Fase 2) |
| Idioma inicial | Português brasileiro |
| Monetização | Fora do escopo inicial; nenhuma vantagem paga |

## Reproduzir no Windows

Pré-requisitos: Godot **4.7.2-stable** (editor padrão, sem C#) de https://godotengine.org/download/archive/4.7.2-stable/ e, para exportar, os export templates da mesma versão (no editor: *Editor → Manage Export Templates → Download and Install*, ou o arquivo `Godot_v4.7.2-stable_export_templates.tpz` da release oficial). Python 3 só é necessário para servir a build Web localmente.

```powershell
# Na raiz do repositório (ajuste o caminho do executável da Godot)
$GODOT = "C:\caminho\para\Godot_v4.7.2-stable_win64.exe"
& $GODOT --version
& $GODOT --headless --path game --import
& $GODOT --headless --path game --quit-after 30
& $GODOT --headless --path game --check-only --script res://ui/main_menu/main_menu.gd
New-Item -ItemType Directory -Force builds\web | Out-Null
& $GODOT --headless --path game --export-release "Web" ..\builds\web\index.html
py -m http.server 8000 --directory builds\web
# Abra http://localhost:8000 no navegador desktop.
# Para o iPhone XR na mesma rede Wi-Fi: descubra o IP do PC (ipconfig) e abra
# http://SEU-IP:8000 no Safari, com o celular na horizontal.
```

Ou abra `game/project.godot` no editor e pressione F5.

## Reproduzir no Linux

```bash
GODOT=/caminho/para/Godot_v4.7.2-stable_linux.x86_64   # 4.7.2-stable oficial
$GODOT --version
$GODOT --headless --path game --import
$GODOT --headless --path game --quit-after 30
$GODOT --headless --path game --check-only --script res://ui/main_menu/main_menu.gd
mkdir -p builds/web
$GODOT --headless --path game --export-release "Web" ../builds/web/index.html
python3 -m http.server 8000 --directory builds/web
# Abra http://localhost:8000 (desktop) ou http://SEU-IP:8000 (celular na mesma rede)
```

Notas: o preset **Web** em `game/export_presets.cfg` é sem threads (hospedagem estática simples, sem cabeçalhos COOP/COEP) e com compressão VRAM móvel ativada. A pasta de saída `builds/web/` precisa existir antes de exportar. Código de saída 0 não garante ausência de erro: leia o log. Logs das validações da Fase 0: `docs/evidencias/`.

## Pacotes de entrega da Fase 0 (correção do gate)

Gerados fora do Git, na raiz do repositório: `coroa-em-ruinas-fonte-fase0-corrigido.zip` (fonte+docs), `coroa-em-ruinas-web-fase0.zip` (build Web), `coroa-em-ruinas.bundle` (histórico Git restaurável: `git clone coroa-em-ruinas.bundle coroa-em-ruinas`) e `MANIFESTO_PACOTES_FASE0.md` (SHA-256 e bytes de cada arquivo).

## Estrutura do repositório

```
├── PROMPT_MESTRE_REVISADO.md   # visão oficial e plano de fases com gates
├── FASE_0_PLANEJAMENTO.md      # pacote de preparação aprovado
├── docs/                       # GDD, arquitetura, testes, arte, decisões, backlog, ADRs,
│                               # relatórios, auditoria, evidências
└── game/                       # projeto Godot (function-first)
    ├── addons/ assets/ common/ config/ entities/
    ├── localization/ stages/ ui/ utilities/ tests/
    ├── project.godot
    └── export_presets.cfg
```

## Documentos

Comece por `docs/RELATORIO_FASE_0_CORRIGIDO.md` (correções A01–A13 e evidências), `docs/GDD.md` (regras oficiais), `docs/DECISOES_D1_D12.md` e `docs/BACKLOG.md`. Regras para agentes: `AGENTS.md`.
