# AGENTS.md — regras de execução do projeto Coroa em Ruínas

Vale para qualquer agente (Muse, Codex ou outro) trabalhando neste repositório.

## Fontes de verdade

1. `PROMPT_MESTRE_REVISADO.md` — visão integral do produto e plano de fases com gates.
2. `docs/GDD.md` — regras oficiais do jogo. Em conflito com outros docs, o GDD prevalece (e o conflito deve ser corrigido).
3. `docs/adr/` — decisões técnicas registradas. Decisão nova relevante = ADR novo.

## Regras inegociáveis

- **Não reduza a visão final** (lore, 4 magos, 4 biomas + Fortaleza, chefes, puzzles, multiplayer até 4, Party Mode). Reduza só o escopo da entrega atual. Cortar visão exige aprovação explícita do usuário.
- **Respeite os gates de fase.** Não implemente conteúdo de fase futura sem aprovação do gate anterior. A Fase 1 só começa após aprovação da Fase 0.
- **Não invente resultados.** Nunca declare teste, FPS, latência, compatibilidade ou playtest sem tê-los executado. Diferencie: automatizado × simulado × navegador × dispositivo físico × playtest com pessoas.
- **Nenhum custo pago** (VPS, nuvem, assets, assinaturas) sem autorização prévia do usuário.
- **Não troque a engine** (Godot 4.7.2, GDScript, Compatibility) sem autorização.
- **Skills de terceiros são apoio auditável, não garantia.** Leia antes de usar; não execute scripts desconhecidos sem revisão; não redistribua o que não tem licença clara (ver `docs/ASSET_LICENSES.md`). Procedimentos feitos para macOS devem ser adaptados e revalidados no SO real.
- **Sem retenção manipulativa nem vantagem paga.** Monetização fora do escopo inicial.

## Convenções de código e projeto

- Estrutura **function-first** em `game/` (skill `godot-project-organization`): pastas por função no jogo (`entities/`, `stages/`, `ui/`), nunca por tipo de arquivo no topo. Uma coisa = uma pasta folha com cena + script + `art/`/`data/`/`sound/` locais.
- Disco em `snake_case`; código e nós em `PascalCase`. Caminhos `res://` são sensíveis a maiúsculas no export — nome errado funciona no editor e quebra na build.
- GDScript **tipado**; definições de dados em Resources tipados (materiais, personagens, peças, habilidades); estado por instância fora do Resource.
- **Simulação separada da apresentação** desde o protótipo (prepara o servidor autoritativo): cliente envia intenções, servidor decide o estado.
- Comunicação por sinais; "call down, signal up". Cenas devem rodar sozinhas para teste.
- `common/` é puro: nada ali referencia código específico do jogo.
- Save é dado, nunca código: JSON versionado com validação, nada de carregar `.tres` de `user://` sem validação.
- Não liste pastas em runtime para montar catálogos (quebra no export); use registros criados em tempo de edição.

## Comandos do ambiente (Linux, Muse; adaptar no Windows)

Linux (ambiente do agente):
```bash
GODOT=~/workspace/tools/godot/Godot_v4.7.2-stable_linux.x86_64
$GODOT --version
$GODOT --headless --path game --import
$GODOT --headless --path game --quit-after 30
$GODOT --headless --path game --check-only --script res://ui/main_menu/main_menu.gd
mkdir -p builds/web
$GODOT --headless --path game --export-release "Web" ../builds/web/index.html
python3 -m http.server 8000 --directory builds/web
```

Windows (computador do usuário, PowerShell; Godot 4.7.2-stable + export templates da mesma versão):
```powershell
$GODOT = "C:\caminho\para\Godot_v4.7.2-stable_win64.exe"
& $GODOT --version
& $GODOT --headless --path game --import
& $GODOT --headless --path game --quit-after 30
New-Item -ItemType Directory -Force builds\web | Out-Null
& $GODOT --headless --path game --export-release "Web" ..\builds\web\index.html
py -m http.server 8000 --directory builds\web
```

A pasta de saída precisa existir antes de exportar. Aparelho de referência: iPhone XR/Safari (versão do iOS a confirmar); metas e protocolo em `docs/TEST_PLAN.md`. Decisões em `docs/DECISOES_D1_D12.md`; backlog com estimativas em `docs/BACKLOG.md`; evidências de validação em `docs/evidencias/`. Estado: Fase 0 aprovada pelo usuário em 2026-12-28; **Fase 1 (protótipo) implementada** — relatório em `docs/RELATORIO_FASE_1.md`, testes em `game/tests/test_runner.tscn` (16 casos). Playtest do usuário (1 jogador, `docs/evidencias/13-playtest-usuario-fase1.md`): física aprovada, estética reprovada, **Fase 2 aprovada condicionada à melhoria estética**, entregue na iteração visual de 2026-12-28 (screenshot `docs/art/fase1-gameplay-v2.png`). Playtest com 5 pessoas continua pendente. **Fase 2 (prova multiplayer) implementada em 2026-12-28**: servidor autoritativo headless WebSocket (`-- --server --port=8910`), sala por código 2 jogadores em turnos alternados, 13/13 sessões automatizadas locais, relatório `docs/RELATORIO_FASE_2.md`, ADR-0006. Pendentes: partida LAN real PC×iPhone XR com 2 pessoas e playtest com 5 pessoas. **Fase 3 autorizada pelo usuário** após reprovar lag/estética da v3 no iPhone XR; **Etapa A entregue em 2026-12-28** (performance: fundo assado em 1 sprite, visual em cache sem redesenho por frame, HUD com cache, qualidade Baixa/Alta padrão Baixa, contador de FPS menu/F3 — draw calls 632→77 vazia/988→104 estresse no Xvfb, pck 1,25→0,71 MB; arte v4 original gerada por IA a partir do conceito: fundo, 4 magos sprites com tela de seleção no menu, texturas peças/pedestal/UI; solo 16/16, multiplayer 13/13; relatório `docs/RELATORIO_FASE_3_ETAPA_A.md`, versão 0.3.0-fase3-etapa-a). Pendentes: FPS/aprovação estética no iPhone XR. **Etapa B (MVP solo) entregue em 2026-12-28** (versão 0.4.0-fase3-etapa-b): loop solo completo com menu/mapa/seleção funcional dos 4 magos, 3 fases da floresta (cogumelo elástico, vento), puzzles de runas durante/entre fases (modular), 4 habilidades via intenção genérica com id do mago, pontuação/estrelas, save JSON versionado com validação, áudio sintetizado original com canais/volumes, configurações completas e créditos; harness expandido 65/65, multiplayer 2 clientes 13/13 sem regressão, performance sem regressão relevante no ambiente (draw calls 80 vazia/105 estresse comparável), pck 919.464 B; relatório `docs/RELATORIO_FASE_3_ETAPA_B.md`, regras no GDD §14. **Etapa C e fechamento da Fase 3 entregues em 2026-12-28** (versão 0.5.0-fase3-mvp): multiplayer até 4 (salas por código, até 8 salas/processo com mundos isolados, entrada rápida, lobby nome/mago, anfitrião escolhe fase, rotação de turnos, cooldown individual, 4 habilidades e puzzles sincronizados — Runas Coletivas sem pausa + entre fases cooperativo —, reconexão código+nome; regras GDD §15); suíte Fase 3 7/7 sessões, regressão Fase 2 13/13, solo 65/65, performance sem regressão (draw calls 80/107–111 Xvfb), pacotes fonte/web fase3 + manifesto, relatório `docs/RELATORIO_FASE_3.md`. **Gate da Fase 4 aguarda o usuário**: iPhone XR real (FPS/toque/áudio/estética), LAN com pessoas até 4, playtest 5 pessoas. Não iniciar Fase 4 sem aprovação explícita.

Saída headless é a verdade: código de saída 0 **não** garante ausência de erro de parse — leia o log inteiro.

Atualização 2026-12-29: revisão visual da experiência de Fase 1 sobre o checkout da Fase 3, versão `0.5.1-revisao-visual`. HUD/legibilidade, fontes Noto para glifos Web e resize com mundo lógico fixo; ADR-0007, capturas de Godot e navegador local e auditoria em `docs/RELATORIO_REVISAO_VISUAL_FASE_1.md`. Não altera os gates já registrados. iPhone XR/Safari, playtest com 5 pessoas e aprovação estética continuam pendentes; não iniciar Fase 4 sem aprovação explícita.

## Skills por fase (matriz resumida)

| Fase | Skills orientadoras |
|---|---|
| 0 Planejamento | godot-project-organization, godot-expert, godot-architecture, godot-multiplayer, godot-performance-export |
| 1 Protótipo | godot-2d, godot-gameplay, godot-ui, godot-performance-export |
| 2 Prova multiplayer | godot-multiplayer, godot-expert, godot-performance-export |
| 3 MVP | godot-architecture, godot-ui, godot-gameplay, godot-audio |
| 4 Vertical slice | godot-animation, godot-vfx, godot-shaders, godot-audio, godot-ui |
| 5–8 | conforme domínio, sempre com godot-expert como protocolo de evidência |

## Ao concluir uma fase

Relatório objetivo em `docs/RELATORIO_FASE_<N>.md`: objetivo, atividades, arquivos, funcionalidades, testes com evidência, decisões, problemas, pendências, critérios aprovados/pendentes e próximo passo. Progresso se demonstra com artefato executável, não com documento.
