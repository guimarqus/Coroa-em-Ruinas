# Coroa em Ruínas

Puzzle de construção com física, magia e puzzles de raciocínio. Quatro magos aprendizes (Fogo, Gelo, Natureza e Arcano) recuperam os fragmentos da Coroa Rúnica roubada pelo Cavaleiro do Vazio, atravessando quatro biomas e a Fortaleza Anti-Magia. Campanha individual e cooperativa online, competitivo e Party Mode, até 4 jogadores.

## Estado atual

**Fase 3 — MVP: Etapa A (performance + coesão visual v4) implementada em 2026-12-28.** O usuário autorizou a Fase 3 após testar a v3 no iPhone XR ("muito lagado, inviável e injogável; sprites destoantes"). A Etapa A corrigiu as causas do lag (fundo assado em 1 sprite, visual em cache sem redesenho por frame, HUD com cache, qualidade Baixa/Alta com padrão Baixa, contador de FPS ligável no menu ou F3) e unificou a arte numa linguagem pintada original gerada por IA a partir do conceito dos magos (fundo, 4 magos como sprites — Gelo jogável, tela de seleção no menu —, peças/pedestal/UI). Draw calls no ambiente: 632→77 (arena vazia), 988→104 (estresse); `index.pck` 1,25 MB→0,71 MB. Relatório: `docs/RELATORIO_FASE_3_ETAPA_A.md`. Pendentes: FPS real e aprovação estética no iPhone XR/Safari, conteúdo do MVP (etapa seguinte: fases, puzzles, 4 magos jogáveis, multiplayer até 4), partida LAN com 2 pessoas e playtest com 5 pessoas.
## Como jogar o protótipo

Objetivo: empilhe as peças até passar da linha dourada da runa e mantenha a estrutura estável por 3 segundos. Você perde se 4 peças caírem da arena ou se as 14 peças acabarem abaixo da linha.

| Ação | Desktop | Toque |
|---|---|---|
| Mover a peça | Mouse ou ←/→ (A/D) | Arrastar na tela ou botões ◀ ▶ |
| Girar | Q / E ou clique direito | Botão ⟳ Girar |
| Soltar | Clique esquerdo ou Espaço | Botão ⬇ SOLTAR |
| Congelar (peça mais alta, 6 s; recarga 12 s; superfície escorregadia) | F | Botão ❄ Congelar |
| Reiniciar | R | Botão ↻ Reiniciar |
| Contador de FPS (para relatar desempenho) | F3 ou menu | Botão FPS no menu |

## Como jogar com 2 jogadores (Fase 2, mesma rede)

Um PC roda o **servidor** e serve a página; os dois jogadores abrem a página
no navegador. Turnos alternados: na sua vez você move/gira/solta a peça;
fora da vez, você pode **Congelar**. Os dois constroem a mesma estrutura.

**No PC (Windows, PowerShell)** — dois terminais na raiz do repositório:

```powershell
$GODOT = "C:\caminho\para\Godot_v4.7.2-stable_win64.exe"
# Terminal 1: servidor do jogo (deixe rodando)
& $GODOT --headless --path game -- --server --port=8910
# Terminal 2: página do jogo
py -m http.server 8000 --directory builds\web
# Descubra o IP do PC na rede local:
ipconfig   # anote o IPv4, ex.: 192.168.0.10
```

**No PC (Linux):**

```bash
GODOT=/caminho/para/Godot_v4.7.2-stable_linux.x86_64
$GODOT --headless --path game -- --server --port=8910   # terminal 1
python3 -m http.server 8000 --directory builds/web      # terminal 2
hostname -I                                             # IP na rede local
```

**Nos dois aparelhos** (PC e/ou iPhone XR na mesma rede Wi-Fi, celular na
horizontal): abra `http://IP-do-PC:8000` no navegador. No menu, troque o
endereço do servidor para `ws://IP-do-PC:8910`. Um jogador clica **Criar
sala** e passa o código de 5 letras; o outro digita o código e clica
**Entrar com código**. Na arena, o indicador embaixo mostra sala, quem é
você (J1/J2), de quem é a vez e o RTT. Se alguém cair, a vez passa ao
outro; quem caiu volta pelo menu entrando com o mesmo código.

⚠️ **Use HTTP local, não HTTPS:** se a página vier de um endereço HTTPS, o
navegador bloqueia a conexão `ws://` (conteúdo misto) e exigiria `wss://`
com certificado — fora desta prova. O caminho que funciona em LAN é a
página servida pelo PC em `http://IP-do-PC:8000` + servidor
`ws://IP-do-PC:8910`. Se o Firewall do Windows perguntar, autorize a Godot
e o Python **somente na rede privada**. Um servidor aceita **uma sala por
vez** nesta prova; quando os dois saem, ele libera para uma nova sala.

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
| Multiplayer | WebSocket + servidor autoritativo headless (implementado e medido na Fase 2; 1 sala/processo, 2 jogadores) |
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

## Pacotes de entrega da Fase 2

Gerados fora do Git, na raiz do repositório: `coroa-em-ruinas-fonte-fase2.zip` (fonte+docs), `coroa-em-ruinas-web-fase2.zip` (build Web) e `MANIFESTO_PACOTES_FASE2.md` (SHA-256 e bytes). Para testar no iPhone XR, extraia o ZIP Web no Windows, sirva a pasta e siga "Como jogar com 2 jogadores" acima (o servidor roda a partir do fonte com a Godot).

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
    ├── localization/ multiplayer/ stages/ ui/ utilities/ tests/
    ├── project.godot
    └── export_presets.cfg
```

## Documentos

Comece por `docs/RELATORIO_FASE_0_CORRIGIDO.md` (correções A01–A13 e evidências), `docs/GDD.md` (regras oficiais), `docs/DECISOES_D1_D12.md` e `docs/BACKLOG.md`. Regras para agentes: `AGENTS.md`.
