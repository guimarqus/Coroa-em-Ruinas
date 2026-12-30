# AGENTS.md — contrato de trabalho do projeto Coroa em Ruínas

Único documento vivo de instruções na raiz. Vale para qualquer agente
(Muse, Codex ou outro) trabalhando neste repositório, sob o mesmo
contrato. O handoff histórico do Codex (referência Fase 1, 29/12/2026)
está aposentado em `docs/historico/AGENTS-handoff-codex-2026-12-29.md` e
**não** é instrução vigente.

## Fontes de verdade

1. **Pedido atual e decisões explícitas do proprietário** prevalecem sobre
   qualquer documento. Em conflito com docs/ADRs/histórico: esclareça,
   registre a decisão (ADR ou relatório) e siga a decisão explícita —
   nunca restaure estado velho nem reverta entrega aprovada por causa de
   documento desatualizado.
2. `PROMPT_MESTRE_REVISADO.md` — visão integral do produto e plano de
   fases com gates.
3. `docs/GDD.md` — regras oficiais do jogo. Em conflito entre docs, o GDD
   prevalece (e o conflito deve ser corrigido).
4. `docs/adr/` — decisões técnicas registradas. Decisão nova relevante =
   ADR novo; ADR substituído é marcado como sucedido, nunca apagado.
5. Relatórios de fase (`docs/RELATORIO_FASE_<N>.md`), `docs/BACKLOG.md`,
   `docs/DECISOES_D1_D12.md`, `docs/TEST_PLAN.md`, `docs/PERFORMANCE.md`,
   `docs/ASSET_LICENSES.md`, evidências em `docs/evidencias/`.

## Estado atual (2026-12-30)

- **Fases 0–3 entregues.** MVP `0.5.0-fase3-mvp` (menus, seleção dos 4
  magos, 3 fases da floresta, puzzles durante/entre fases, 4 habilidades
  com cooldown/contrapartida, pontuação/estrelas, save JSON versionado,
  áudio sintetizado, configurações) + revisão visual `0.5.1-revisao-visual`
  (`f3bf6c3`: HUD por regiões, fontes Noto licenciadas, mundo lógico fixo
  — ADR-0007) + correções pós-auditoria **`0.5.2-pos-auditoria`**
  (2026-12-29: P1-1 a P1-4 fechados — validação de tipos, limites do
  servidor, suíte de rede determinística, arena decomposta; P2/P3
  abertos listados na auditoria). Relatórios: `docs/RELATORIO_FASE_3.md`,
  `docs/RELATORIO_REVISAO_VISUAL_FASE_1.md`; auditoria de código e achados
  abertos: `docs/AUDITORIA_CODIGO_2026-12-29.md`.
- **Expansão de puzzles fechada `0.7.0-puzzles-catalogo`** (2026-12-30, pedido
  explícito do proprietário; especificação mestre
  `COROA_EM_RUINAS_ESPECIFICACAO_PUZZLES.md`): base modular autoritativa
  (`PuzzleRegistry`/`PuzzleRun`), seleção anti-repetição com **20 tipos**
  (memória de runas + MP01 Circuito, MP02 Balança, MP03 Encaixe, MP04
  Alquimia, MP05 Fechadura — segredo só na simulação/servidor —, MP06
  Reflexo — julgamento temporal do servidor com tolerância limitada,
  ADR-0009; acessível solo com "reduzir efeitos" —, MP07 Espelhos,
  MP08 Jardim Encantado — consumo = demandas + canais com água —,
  MP09 Labirinto Arcano — BFS posição+inventário, parede não consome;
  recompensa Visão do futuro `reveal_next` no HUD/snapshot —, MP10
  Runas Amaldiçoadas — lights-out selecionar-confirmar —, MP11 Peça
  Intrusa — 5 famílias de regras, erro explica e avança a rodada —,
  MP12 Coroa Simétrica — espelho 4×4, escolha da próxima peça —,
  MP13 Portal das Sombras — pares sem cruzar —, MP14 Gravidade
  Perdida — deslize até pedra/borda, saída é parada —, MP15
  Grimório Rasgado — bandeja+grade+prévia, marcas de borda —, MP16
  Forja Ancestral — 3 indicadores na faixa; +300 no lugar de reforço
  inexistente; estabilidade de 1 s do difícil pelo relógio do
  servidor —, MP17 Proteja o Cogumelo — barreiras com rotação,
  montar+confirmar simulação; +300 no lugar de escudo inexistente —,
  MP18 Caminho do Cavaleiro — todas as casas uma vez, chegada por
  último; escolha da próxima peça — e MP19 Ordenação Elemental —
  topo sobre topo igual ou vazio, embaralhamento reversível)
  integrados ao marco de 40% (solo pausa; rede não modal com
  prazo do servidor; recompensa idempotente; +300/+500 intactos).
  Fecha os 19 minipuzzles da especificação (MP01–MP19) mais a
  memória de runas, com **catálogo elegível** (bioma/dificuldade/
  modo/jogadores declarados na definição Resource), **bolsa
  embaralhada** anti-repetição com fallback declarado e
  **dificuldade por fase** (fase 1 fácil, fase 2 média, fase 3
  difícil; presets médio/difícil selecionáveis solo e rede; MP06
  sempre fácil em rede — médio/difícil reprovam o critério do
  ADR-0009 a 300 ms; prazo/recompensa não variam com a
  dificuldade). Matriz final e o que resta (só itens do gate):
  `docs/PLANO_EXPANSAO_PUZZLES.md` §0; evidência
  `docs/evidencias/40-puzzles-expansao-p1-p2.md`,
  `41-puzzle-mp05-fechadura.md`, `42-puzzle-mp06-reflexo.md`,
  `43-puzzles-mp08-mp11.md`, `44-puzzles-mp12-mp15.md`,
  `45-puzzles-mp16-mp19.md` e `46-puzzles-dificuldade-catalogo.md`
  (fechamento: puzzles 470/470, solo 95/95, rede fase3 8/8, draw
  calls 79,0/104,4, export Web + HTTP local — headless/Xvfb, sem
  aparelho real). Isso **não** abre a
  Fase 4: puzzles físicos PF, bioma completo e Rei Cogumelo aguardam o
  gate.
- **Multiplayer até 4 jogadores**, servidor autoritativo headless
  WebSocket/JSON, até 8 salas por processo, lobby nome/mago, anfitrião,
  rotação de turnos, puzzles coletivos, reconexão código+nome
  (ADR-0008; regras GDD §15; operação em `docs/MULTIPLAYER.md`).
- **Gate da Fase 4 aguarda o proprietário — não iniciar Fase 4 nem
  conteúdo de fase futura sem aprovação explícita.** Pendências do gate:
  FPS/estética/toque/áudio no iPhone XR real (com versão exata de
  iOS/Safari), partida LAN com pessoas (até 4, incluindo reconexão),
  playtest com 5 pessoas, navegador desktop de referência e confirmação
  das decisões D5/D9/D10. Correções e documentação que não são conteúdo
  novo podem ser feitas com o gate fechado, se pedidas.

## Regras inegociáveis

- **Não reduza a visão final** (lore, 4 magos, 4 biomas + Fortaleza,
  chefes, puzzles, multiplayer até 4, Party Mode). Reduza só o escopo da
  entrega atual. Cortar visão exige aprovação explícita do proprietário.
  Não vire luta convencional: chefes se vencem construindo/resolvendo.
- **Respeite os gates de fase.** Uma fase por vez; aprovar mecânica ou
  conceito não é aprovar gate. Não implemente conteúdo de fase futura sem
  aprovação do gate anterior.
- **Não invente resultados.** Nunca declare teste, FPS, latência,
  compatibilidade, export ou playtest sem tê-los executado. Diferencie
  sempre: implementado × testado × validado × parcial × pendente ×
  bloqueado; e o tipo de teste — unitário/harness × headless/sintético ×
  HTTP × emulação × navegador real × dispositivo físico × playtest com
  pessoas. Metas e hipóteses não são medições. Saída headless é a
  verdade: exit code 0 **não** garante ausência de erro — leia o log
  inteiro.
- **Nenhum custo pago** (VPS, nuvem, assets, assinaturas, ferramentas
  comerciais) nem publicação/hospedagem pública sem autorização prévia.
- **Não troque a engine**: Godot **4.7.2-stable** (editor e templates da
  mesma versão), GDScript, renderer **Compatibility**, Web sem threads,
  pt-BR, landscape. Outra versão só para inspeção rotulada.
- **Originalidade e licenças:** referências são conceituais; nunca copie
  personagens, UI, assets, músicas ou fases. Arte/áudio/fontes só
  originais ou licenciados, com origem e licença registradas em
  `docs/ASSET_LICENSES.md` (e arquivo de licença junto ao asset quando
  houver, ex.: OFL das fontes). Conceitos principais são apresentados
  para aprovação antes da produção definitiva. Skills de terceiros são
  apoio auditável, não garantia: leia antes de usar, não execute scripts
  desconhecidos sem revisão, não redistribua o que não tem licença
  clara, adapte procedimentos de outro SO e revalide no SO real.
- **Sem retenção manipulativa nem vantagem paga.** Monetização fora do
  escopo inicial.
- **Preserve o trabalho existente:** confira branch/status/log antes de
  editar; não faça reset/clean/force-push nem sobrescreva mudanças
  alheias; se o remoto avançar, rebaseie sem sobrescrever. O projeto deve
  permanecer recuperável/continuável fora de qualquer agente (Godot/Codex).

## Identidade resumida (detalhe no GDD e em `docs/ART_DIRECTION.md`)

Fantasia medieval 2D cartunesca e artesanal, câmera lateral, contornos
quentes, profundidade, squash & stretch, magia legível. Paleta base:
noite `#241A4D`, arcano `#7B3FD4`/`#C44DF0`, coroa `#F4B942`, fogo
`#E64545`/`#F07F2E`, gelo `#3FA7E0`/`#BFE9FF`, natureza
`#3FA34D`/`#7ED957`, pergaminho `#F3E2B8`, madeira `#8A5A2B`, pedra
`#8D93A6`; paletas derivadas por bioma. Assets em camadas editáveis
(cenário, magos, peças, plataforma, UI separados) — nunca imagem única do
jogo com HUD/peça embutidos. Fundo assado em 1 sprite é decisão de
performance registrada (lag reprovado no XR), não atalho visual livre.
Separar arte da simulação; não rasterizar o HUD inteiro.

## HUD, glifos e fontes

- `Control`, Containers, âncoras, margens, `Theme` e tokens
  reutilizáveis. Painéis índigo/carvão translúcidos com filete
  bronze/dourado; priorizar ações, não ornamentos; nada obstruindo a
  arena.
- Regiões: topo esquerdo peça **Atual** e **A seguir** (distinguir peça
  ativa de próxima) + perdas dinâmicas; topo central objetivo
  ("Alcance a runa"), progresso de altura/estabilidade; topo direito
  reiniciar/menu; rodapé esquerdo mover/girar; rodapé direito habilidade
  (ícone+nome, cooldown real, estado disabled) e SOLTAR destacado.
  Avisos breves; vitória/derrota e reinício claros; sem modos fictícios
  nem relatório de desenvolvimento na UI.
- **Glifos:** nunca dependa de emoji da fonte do sistema. Ícones próprios
  (textura/SVG) ou símbolos tipográficos cobertos pelas fontes embutidas
  licenciadas (hoje Noto Sans + Noto Sans Symbols/Symbols 2, OFL — ver
  `docs/ASSET_LICENSES.md`). Título temático curto + sans legível em
  valores/corpo, acentos pt-BR e números conferidos em captura real.
- Estados normal/hover/pressed/focus/disabled, foco visível, contraste,
  ícone+forma+texto além de cor. Botões acionam intenções existentes, sem
  ação duplicada por toque em HUD (input capture/foco/multitouch).
  Alvos de toque confortáveis (referência ~44–48 px CSS, medir no
  aparelho). Acessibilidade: redução de tremor/partículas/flashes, som
  opcional nunca como único feedback.

## Resize e mundo lógico (ADR-0007)

Mundo lógico **fixo 1280×720** em todos os modos (solo, servidor e
cliente), stretch `canvas_items` com aspect `keep` (letterbox). Resize
**não** move colliders, peças empilhadas, plataforma, runa nem guia, e
não altera simulação, cooldown ou estado; a entrada é convertida pelo
viewport para as coordenadas lógicas. Testar resize em partida (peças
empilhadas e durante cooldown), proporções 16:9, 19,5:9, 4:3 e portrait
acidental, com screenshots reais. Safe areas e tamanho CSS efetivo só se
confirmam no aparelho de referência (iPhone XR/Safari).

## Convenções de código e projeto

- Estrutura **function-first** em `game/`: pastas por função no jogo
  (`entities/`, `stages/`, `ui/`, `multiplayer/`, `puzzles/`,
  `progression/`, `common/`, `tests/`), nunca por tipo de arquivo no
  topo. Uma coisa = uma pasta folha com cena + script + `art/`/`data/`/
  `sound/` locais.
- Disco em `snake_case`; classes e nós em `PascalCase`; funções/variáveis
  em `snake_case`. Caminhos `res://` são sensíveis a maiúsculas no export
  — nome errado funciona no editor e quebra na build.
- GDScript **tipado**; definições de dados em Resources tipados
  (materiais, personagens, peças, habilidades, regras); estado por
  instância fora do Resource, sem mutar definição compartilhada. IDs
  estáveis, sem valores mágicos soltos.
- **Simulação separada de input/apresentação/rede** desde o protótipo:
  cliente envia intenções, servidor (ou simulação local no solo) decide
  o estado; visual renderiza, não altera resultado físico. Física Godot
  não é presumidamente determinística entre clientes — não basta repetir
  comandos.
- Comunicação por sinais; "call down, signal up". Cenas devem rodar
  sozinhas para teste. `common/` é puro: nada ali referencia código
  específico do jogo. Sem autoload gigante nem dependência circular.
- Save é dado, nunca código: **JSON versionado com validação** de
  tipo/faixa, migração quando houver, cópia `.corrompido` e retorno ao
  padrão em caso inválido; nada de carregar `.tres`/Resources arbitrários
  de `user://`.
- **Não liste pastas em runtime** para montar catálogos (quebra no
  export); use registros criados em tempo de edição.
- Entrada externa (rede, save, config) é validada por tipo antes de
  converter/usar; cliente nunca dita estado. Dependências mínimas e
  auditadas; caches/builds/binários/logs temporários fora do Git.

## Rotina: baseline, testes, Web e Git

Antes de editar, na raiz do repo: `git status --short`,
`git branch --show-current`, `git log -5 --oneline` (e `git remote -v`
se for mexer com remoto). Confirme a versão atual do checkout; se só
houver PCK/ZIP Web, peça a fonte atualizada antes de implementar.

Linux (ambiente do agente):
```bash
GODOT=~/workspace/tools/godot/Godot_v4.7.2-stable_linux.x86_64
$GODOT --version
$GODOT --headless --path game --import   # checkout limpo: rode 2× (tema/fontes)
$GODOT --headless --path game --quit-after 30
$GODOT --headless --path game --check-only --script res://ui/main_menu/main_menu.gd
$GODOT --headless --path game res://tests/test_runner.tscn
$GODOT --headless --path game -- --server --port=8910   # servidor multiplayer
python3 game/tests/run_net_tests.py                     # suíte de rede
mkdir -p builds/web
$GODOT --headless --path game --export-release "Web" ../builds/web/index.html
python3 -m http.server 8000 --bind 127.0.0.1 --directory builds/web
```

Windows (computador do proprietário, PowerShell; Godot 4.7.2-stable +
export templates da mesma versão):
```powershell
$GODOT = "C:\caminho\para\Godot_v4.7.2-stable_win64.exe"
& $GODOT --version
& $GODOT --headless --path game --import
& $GODOT --headless --path game --quit-after 30
& $GODOT --headless --path game res://tests/test_runner.tscn
& $GODOT --headless --path game -- --server --port=8910
New-Item -ItemType Directory -Force builds\web | Out-Null
& $GODOT --headless --path game --export-release "Web" ..\builds\web\index.html
py -m http.server 8000 --bind 127.0.0.1 --directory builds\web
```

- A pasta de saída precisa existir antes de exportar. Testes em
  `game/tests/` (harness solo, suíte de rede, sonda de performance) ficam
  fora do export. Não remova testes para passar; preserve a baseline e
  amplie. Runner termina por si ou com timeout adequado — não trunque a
  suíte com `--quit-after` curto.
- Web: abrir `http://localhost:8000`; conferir HTML/JS/WASM/PCK, MIME do
  WASM, console, carga e gameplay. Mobile em LAN privada autorizada pelo
  IP local, nunca exposto à internet; página HTTPS exige `wss://` (ver
  ADR-0008). Registrar modelo, SO/browser, resolução, data e interação.
  Emulação não substitui aparelho real.
- Git: commits coerentes por entrega autorizada, sem push
  automático/forçado sem permissão no contexto; conferir segredos e
  licenças antes de commitar; builds separadas, fora do Git. Entregar
  hash, status e, quando aplicável, fonte/build Web com SHA-256/bytes e
  instruções Linux/Windows. Conceito não é captura.

## Qualidade, classificação e evidências

- **P0** bloqueio crítico · **P1** relevante para o gate · **P2**
  melhoria/defeito não crítico · **P3** observação/higiene. P0/P1 são
  corrigidos ou aceitos explicitamente com plano B, responsável e prazo.
- Metas (ex.: ~60 FPS em aparelho intermediário a definir, alternativa
  estável de menor qualidade) são hipóteses até medir: aparelho, SO,
  browser, resolução, FPS médio/mínimo e frame time, bytes, carga,
  memória, corpos/partículas, latência de entrada. Protocolo em
  `docs/TEST_PLAN.md` e `docs/PERFORMANCE.md`.
- Evidência registra: tipo de teste, ambiente/comando/fluxo, resultado,
  commit/build, artefato (log/captura/medição) e limitação. Não aprove
  gate só com exit code ou screenshot.
- Skills orientadoras por fase (usar só as disponíveis/licenciadas;
  ausência = procedimento manual seguro e limitação registrada):
  Fase 0 organização/arquitetura/multiplayer/performance; 1
  2D/gameplay/UI/performance; 2 multiplayer; 3
  arquitetura/UI/gameplay/áudio; 4 animação/VFX/shaders/áudio/UI; 5–8
  conforme domínio, sempre com protocolo de evidência.

## Ao concluir uma tarefa ou fase

Apresente, nesta ordem:
1. O que mudou: arquivos, impacto e decisões tomadas (ADR novo se houve
   decisão relevante).
2. Comparação visual antes/depois com captura real, quando aplicável.
3. Testes realmente executados, resultados, métricas e limitações,
   separando headless de navegador, aparelho e playtest.
4. Artefatos e Git: commit, status, fonte/build Web quando aplicável.
5. Problemas restantes classificados (P0–P3), pendências, próximos
   passos e estado do gate. **Pare no gate e aguarde aprovação explícita
   da fase seguinte.**

Relatório de fase em `docs/RELATORIO_FASE_<N>.md`: objetivo, atividades,
arquivos, funcionalidades, testes com evidência, decisões, problemas,
pendências, critérios aprovados/pendentes e próximo passo. Progresso se
demonstra com artefato executável, não com documento.
