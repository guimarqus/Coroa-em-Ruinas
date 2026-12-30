# Coroa em Ruínas

Puzzle de construção com física, magia e puzzles de raciocínio. Quatro magos aprendizes (Fogo, Gelo, Natureza e Arcano) recuperam os fragmentos da Coroa Rúnica roubada pelo Cavaleiro do Vazio, atravessando quatro biomas e a Fortaleza Anti-Magia. Campanha individual e cooperativa online, competitivo e Party Mode, até 4 jogadores.

## Estado atual

**Expansão de puzzles fechada em 2026-12-30:** versão `0.7.0-puzzles-catalogo` — catálogo elegível (bioma/dificuldade/modo/jogadores) com bolsa embaralhada anti-repetição e dificuldade por fase (fase 1 fácil, fase 2 média, fase 3 difícil; MP06 sempre fácil em rede pelo critério de justiça do ADR-0009), presets médio/difícil dos 20 tipos selecionáveis em jogo. Validação headless/Xvfb: puzzles 470/470, solo 95/95, rede fase3 8/8, draw calls 79,0/104,4, export Web + HTTP local 200 (não é aparelho real). Detalhes: [`docs/evidencias/46-puzzles-dificuldade-catalogo.md`](docs/evidencias/46-puzzles-dificuldade-catalogo.md). O que resta da especificação (PF01–PF10, eventos, materiais, combos, chefes) aguarda o gate da Fase 4.

**Lotes de variedade em 2026-12-30:** versão `0.6.5-puzzles-mp16-mp19` — 20 tipos de puzzle na seleção anti-repetição do marco de 40% (memória de runas + MP01–MP19: Circuito, Balança, Encaixe, Alquimia, Fechadura, Reflexo, Espelhos, Jardim Encantado, Labirinto Arcano com recompensa Visão do futuro, Runas Amaldiçoadas, Peça Intrusa, Coroa Simétrica com escolha da próxima peça, Portal das Sombras, Gravidade Perdida, Grimório Rasgado, Forja Ancestral, Proteja o Cogumelo, Caminho do Cavaleiro com escolha da próxima peça e Ordenação Elemental), solo com pausa e multiplayer autoritativo não modal. Validação headless/Xvfb: suíte de puzzles 453/453, harness solo 95/95, draw calls 79,0/110,0 sem regressão, export Web + HTTP local 200 (não é aparelho real). Detalhes: [`docs/PLANO_EXPANSAO_PUZZLES.md`](docs/PLANO_EXPANSAO_PUZZLES.md) §0 e [`docs/evidencias/45-puzzles-mp16-mp19.md`](docs/evidencias/45-puzzles-mp16-mp19.md). O gate da Fase 4 continua pendente.

**Correções pós-auditoria em 2026-12-29:** versão `0.5.2-pos-auditoria` — os 4 achados P1 da auditoria de código fechados (validação de tipos de entrada, limites do servidor, suíte de rede determinística, arena decomposta 1.863→886 linhas), sem conteúdo novo. Detalhes e validação final em [`docs/AUDITORIA_CODIGO_2026-12-29.md`](docs/AUDITORIA_CODIGO_2026-12-29.md). Antes, revisão visual `0.5.1-revisao-visual` (HUD, fila, resize; [`docs/RELATORIO_REVISAO_VISUAL_FASE_1.md`](docs/RELATORIO_REVISAO_VISUAL_FASE_1.md)). O gate da Fase 4 continua pendente.

**Fase 3 — MVP completo (versão 0.5.0-fase3-mvp), entregue em 2026-12-28; gate da Fase 4 aguarda o usuário.** Loop solo completo (menu/mapa/seleção dos 4 magos, 3 fases da Floresta dos Cogumelos Rebeldes, puzzles de runas durante/entre fases, 4 habilidades, pontuação/estrelas, save JSON versionado, áudio sintetizado, configurações com qualidade Baixa padrão e contador de FPS) e **multiplayer cooperativo até 4 jogadores** (salas por código, até 8 salas por servidor, entrada rápida, lobby com mago por jogador, anfitrião escolhe a fase, turnos em rotação, habilidades e puzzles sincronizados, reconexão ao mesmo slot). Testes: harness solo 65/65, suíte multiplayer Fase 3 7/7 sessões (1–4 jogadores), regressão Fase 2 13/13, performance sem regressão (draw calls 80/107–111 no ambiente, contra 632/988 da v3 reprovada). Relatório: `docs/RELATORIO_FASE_3.md`. Pendentes: FPS/toque/áudio/estética no iPhone XR/Safari real, partida LAN com pessoas, playtest com 5 pessoas.

## Como jogar (MVP solo)

No menu: escolha seu mago, abra o mapa da floresta e jogue as 3 fases em sequência. Objetivo de cada fase: empilhe as peças até passar da linha dourada da runa e mantenha a estrutura estável pelo tempo da fase (3 s; 3,5 s na fase 3). Você perde se peças demais caírem da arena ou se a fila acabar abaixo da linha. Ao atingir 40% da altura, o botão ✦ Runas libera o puzzle de memória (recompensa: recarregar a habilidade + 300 pts); vencendo, o Puzzle da Floresta dá +500 pts na fase seguinte.

| Ação | Desktop | Toque |
|---|---|---|
| Mover a peça | Mouse ou ←/→ (A/D) | Arrastar na tela ou botões ◀ ▶ |
| Girar | Q / E ou clique direito | Botão ⟳ Girar |
| Soltar | Clique esquerdo ou Espaço | Botão ↓ SOLTAR |
| Habilidade do mago escolhido | F | Botão da habilidade (ícone + nome) |
| Puzzle de runas (após 40% da altura) | P | Botão ✦ Runas |
| Reiniciar | R | Botão ↻ Reiniciar |
| Contador de FPS (para relatar desempenho) | F3 ou menu | Botão FPS no menu |

## Como jogar com até 4 jogadores (mesma rede)

Um PC roda o **servidor** e serve a página; até 4 jogadores abrem a página
no navegador e constroem a mesma estrutura. Turnos em rotação por peça:
na sua vez você move/gira/solta; fora da vez, usa a habilidade do seu
mago. No lobby, cada um escolhe nome e mago (pode repetir) e o anfitrião
escolhe a fase e começa a partida.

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

**Nos aparelhos** (PC e/ou iPhone XR na mesma rede Wi-Fi, celular na
horizontal): abra `http://IP-do-PC:8000` no navegador. No menu, abra
**Multiplayer (até 4)**, confira seu nome e mago e troque o endereço do
servidor para `ws://IP-do-PC:8910`. Um jogador escolhe a fase e clica
**Criar sala**, passando o código de 5 letras; os outros digitam o
código e clicam **Entrar com código** (ou todos usam **Entrada rápida**
no mesmo servidor). No lobby, o anfitrião clica **Começar partida**. Na
arena, o painel embaixo mostra sala, fase, quem é você (J1–J4), de quem
é a vez, os jogadores e o RTT. Se alguém cair, a vez pula essa pessoa;
quem caiu volta entrando com o **mesmo código e o mesmo nome**.

⚠️ **Use HTTP local, não HTTPS:** se a página vier de um endereço HTTPS, o
navegador bloqueia a conexão `ws://` (conteúdo misto) e exigiria `wss://`
com certificado — fora desta prova. O caminho que funciona em LAN é a
página servida pelo PC em `http://IP-do-PC:8000` + servidor
`ws://IP-do-PC:8910`. Se o Firewall do Windows perguntar, autorize a Godot
e o Python **somente na rede privada**. Um servidor aceita até **8 salas
simultâneas** de até 4 jogadores; sala vazia encerra e o código deixa de
valer.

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
| Multiplayer | WebSocket + servidor autoritativo headless (até 4 jogadores/sala, até 8 salas/processo, entrada rápida, lobby) |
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

O mundo mantém coordenadas 1280×720 ao redimensionar; em telas fora de 16:9 aparecem faixas para preservar a física. Há capturas reais da Godot e da exportação Web jogada no Chromium local no relatório de revisão. A validação no iPhone XR/Safari físico continua pendente.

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
