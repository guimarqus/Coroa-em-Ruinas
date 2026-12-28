# Relatório da Fase 1 — Protótipo jogável

Data: 2026-12-28 · Godot 4.7.2-stable · Gate da Fase 0 aprovado pelo usuário no mesmo dia (após teste em navegador real funcional e publicação no GitHub).

## Objetivo e pergunta central

Empilhar e construir com física e magia é divertido, intuitivo e desafiador? O protótipo entrega o menor recorte jogável capaz de responder: uma arena, um mago, uma habilidade, dois materiais, vitória/derrota/reinício. A resposta de diversão depende de playtest real (pendente); o que este relatório prova é que o recorte funciona, é reproduzível e está testado automaticamente.

## O que foi implementado

- **Arena da Floresta dos Cogumelos Rebeldes** (placeholder original por formas): céu crepuscular em faixas, lua/estrelas, ruínas e árvores em parallax leve, cogumelos rebeldes com olhinhos, vaga-lumes, pedestal de pedra de 520 px, linha dourada tracejada com runa flutuante a 360 px acima da base.
- **Peças com física:** fila fixa determinística de 14 peças (tábua, tábua longa, bloco, pilar, triângulo, peça em L) em **madeira** (leve, atrito 0,8) e **pedra** (densidade 2,7×, atrito 1,0), definições em Resources tipados (`entities/pieces/data/`). Fantasma controlado com linha guia; ao soltar vira `RigidBody2D` (gravidade, colisão, empilhamento, tombo, sleep).
- **Mago do Gelo** placeholder desenhado (silhueta alta/fina, chapéu com cristal, cachecol, óculos) com **Congelar**: congela a peça solta mais alta por 6 s, cooldown de 12 s, contrapartida de superfície escorregadia (atrito 0,05) durante o efeito e por 3 s após o degelo. Overlay translúcido + floco desenhado + feixe do cajado; HUD mostra cooldown.
- **Vitória/derrota/reinício:** vencer = topo acima da runa com estrutura estável (velocidade linear < 30 px/s e angular < 0,3 rad/s em todas as peças) por 3 s contínuos, com barra de estabilidade no HUD. Perder = 4 peças caídas da arena ou fila esgotada assentada abaixo da linha, com mensagem explicando o motivo. Reinício imediato (R/botão), testado em sequência.
- **Controles:** desktop (mouse move, clique/Espaço solta, Q/E gira, ←/→ move, F congela, R reinicia) e toque (arrastar move; botões grandes ◀ ▶ ⟳ SOLTAR ❄ ↻). HUD: próxima peça, peças restantes/perdidas, objetivo com % de altura, barra de estabilidade, cooldown. Entrada só emite **intenções**; a simulação decide o estado (prepara a Fase 2, sem rede).
- **Feedback:** flash e anel de impacto ao colidir forte, estado congelado com overlay+ícone, mensagens de vitória/derrota. **Áudio: pendente** (não implementado nesta fase; registrado sem travar o protótipo).
- Menu principal atualizado com botão "▶ Jogar protótipo" e instruções.

Fora do escopo, como combinado: multiplayer, puzzles, campanha, outros magos/biomas/chefes, save, rankings, Party Mode, arte/áudio finais.

## Como jogar

Abra o jogo (menu → Jogar protótipo) ou sirva a build Web. Empilhe até passar da linha da runa e segure estável por 3 s. Tabela completa de controles no `README.md`.

**Teste no iPhone XR (usuário):** extraia `coroa-em-ruinas-web-fase1.zip` no Windows, sirva a pasta (`py -m http.server 8000 --directory builds\web` ou na pasta extraída), abra `http://SEU-IP:8000` no Safari com o celular na horizontal. Observar e relatar: tempo de carregamento, se o menu e a arena abrem, arrastar/girar/soltar/congelar pelo toque, legibilidade do HUD, fluidez percebida (FPS se conseguir medir), erros, versão do iOS. Repetir no navegador desktop do Windows (nome/versão).

## Testes e evidências (reais)

| Teste | Tipo | Resultado |
|---|---|---|
| Harness próprio headless, 16 casos (spawn, mover/girar/soltar, colisão/assentamento, materiais/massa, empilhamento de 3 peças, congelar/cooldown/contrapartida/degelo, vitória altura+3 s, derrota por peças perdidas, 3 reinícios consecutivos) | Automatizado | **16/16 PASS**, exit 0, zero SCRIPT ERROR — `docs/evidencias/11-testes-automatizados-fase1.txt`. Rodar: `godot --headless --path game res://tests/test_runner.tscn` |
| Import, `--check-only` nos 12 scripts, menu e arena isolada | Automatizado headless | Exit 0, logs lidos — `docs/evidencias/10-validacoes-fase1.txt` |
| Export Web + HTTP local | Automatizado (curl) | Export exit 0; index.html/js/wasm/pck HTTP 200; pck 65.396 B (50.571 gzip), wasm 39.514.754 B (10.142.423 gzip) — `docs/evidencias/12-build-web-fase1.txt`. **Não é teste de navegador** |
| Screenshot de gameplay 1280×720 (estrutura empilhada, peça congelada com floco, fantasma, HUD) | Xvfb | `docs/art/fase1-gameplay.png` (85 KB), conferida visualmente; corrigiu sobreposição do HUD e detalhes vazando da peça em L |
| Navegador real, toque real, FPS no iPhone XR | Dispositivo físico | **Pendente do usuário** |
| Playtest com 5 pessoas | Playtest | **Pendente** — critério do gate |

Problemas encontrados e corrigidos durante a fase (evidência do harness): peça perdida liberada continuava na lista e gerava erro de acesso a objeto liberado; vitória não disparava enquanto havia fantasma da próxima peça (regra corrigida: fantasma não bloqueia a contagem de estabilidade).

## Critérios de aceitação

Aprovados com evidência: arena única jogável; peças mover/rotacionar/soltar com física e empilhamento; dois materiais distintos via Resources; Mago do Gelo com habilidade, duração, cooldown e contrapartida funcionais; vitória/derrota/reinício detectáveis e testados; controles desktop e botões de toque implementados; HUD mínimo; export Web gerada e servida; testes automatizados verdes; código no GitHub.

Pendentes (gate para a Fase 2): playtest com 5 pessoas de fora (maioria conclui em ≤5 min, objetivo entendido em ≤1 min — metas), teste em navegador real no iPhone XR/Safari e no Windows com FPS/carregamento registrados, versão do iOS e navegador desktop de referência, confirmação da direção de arte e de D5/D9/D10. **A Fase 2 (prova multiplayer) só começa após esse playtest e aprovação explícita do usuário.**

## Decisões e pendências técnicas

- Regras numéricas registradas no GDD seção 12 antes de codificar (360 px, 3 s, tolerâncias 30 px/s e 0,3 rad/s, 14 peças, 4 perdidas, congelar 6 s/12 s/escorregadio 3 s) — hipóteses a ajustar com playtest.
- Harness próprio em vez de GUT: evita dependência não auditada; suficiente para a regressão do protótipo.
- Áudio adiado; arte é placeholder por formas (pipeline final continua pendente de aprovação D9/D10).
- Build Web continua pesada pelo wasm da engine (~10 MB gzip); o pck do jogo é 50 KB gzip. Otimização de carregamento é tema de fases futuras com medição real no aparelho.

## Próximo passo recomendado

Usuário joga no iPhone XR e no Windows, relata o resultado; em seguida playtest com 5 pessoas. Com esses dados, ajustar números (altura, fila, habilidade) se necessário e só então aprovar o gate para a Fase 2.

## Iteração estética pós-playtest (ENTREGA A, 2026-12-28)

O usuário jogou o protótipo e relatou: "A física tá muito boa, mas
esteticamente está ruim. Quero que melhore isso e parta para fase 2"
(evidência `docs/evidencias/13-playtest-usuario-fase1.md` — playtest de
1 jogador; o de 5 pessoas continua pendente). Física, regras, fila de peças,
habilidade (6 s/12 s/escorregadio), controles, intenções e API de teste não
foram alterados; só a apresentação. Tudo desenhado proceduralmente em código
(sem asset gerado novo, sem custo, export continua leve).

O que mudou, item a item:

- **Fundo com profundidade** (`forest_background.gd` reescrito): céu
  crepuscular em gradiente suave por cor de vértice (sem faixas), lua com
  halo/crateras/fase, 110 estrelas variadas com brilho cruzado, duas cristas
  de colinas com copinhas, ruínas com torres afuniladas, fiadas de pedra,
  telhados com bandeira arcana, ameias quebradas, janelas em arco acesas com
  cintilação e trepadeiras; árvores com tronco torto, raízes, ramos, casca,
  copa em cluster de 34 blobs + textura de folhas + frutinhas douradas +
  cipós e rostos sonolentos; cogumelos gigantes completos (chapéu com volume
  em camadas, manchas com sombra, brilho, lamelas, caule com rosto/bochechas,
  cogumelinhos ao pé) em vermelho e roxo; clareira com grama ondulada, 170
  touceiras, flores, pedras, manchas de luz; vaga-lumes com halo, névoa baixa
  translúcida e vinheta sutil. Parallax leve mantido; fundo mais
  escuro/dessaturado que o primeiro plano.
- **Pedestal**: blocos em fiadas com tons variados, juntas, rachaduras, runas
  arcanas esculpidas pulsantes, laje superior com destaque, musgo e grama na
  borda, sombra de contato e pedras caídas ao pé.
- **Peças** (novo `entities/pieces/piece_painter.gd`, compartilhado entre peça
  física e fantasma): madeira com bandas de tom, veios ondulados (inclusive
  cruzados em peças "gordas"), emendas de tábuas, nós com anéis e pregos com
  brilho; pedra com facetas, rachaduras ramificadas, speckles e musgo nas
  bordas superiores; bevel luz/sombra por borda, contorno quente grosso e fio
  de luz interno. **Todo detalhe é recortado por checagem
  ponto-no-polígono com margem** (`Geometry2D.is_point_in_polygon` + distância
  às bordas), então nada vaza da silhueta — inclusive peça em L e triângulo.
  Fantasma com o mesmo acabamento translúcido, contorno pulsante, guia
  pontilhada com brilho e sombra projetada no pedestal. Congelado mantém
  overlay + flocos (grande + menores) e faixas de brilho de gelo.
- **Mago do Gelo**: rosto expressivo (olhos com íris/brilho e piscar,
  sobrancelhas, nariz, boca que abre ao conjurar, bochechas), barba longa em
  camadas com fios, óculos com ponte/hastes, chapéu longo curvado com ponta
  caída, faixa dourada com gema, estrelas bordadas e cristal pendurado;
  cachecol segmentado ondulando com franja; manto em camadas com bainha
  dourada, estrelas, cinto com fivela-gema e botinhas; braços com mangas e
  mãos com dedos; cajado torcido de dois fios com cluster de cristais, halo
  pulsante e motes; sombra no chão, idle de flutuação/respiração e reação ao
  conjurar (inclinação, escala, brilho). `staff_tip()` acompanha bob,
  inclinação e escala do desenho.
- **Objetivo e efeitos**: linha da runa com halo, traços dourados em marcha,
  núcleo claro e partículas mágicas; runa com anel girando, facetas e motes
  orbitando; feixe de congelar em três camadas com flocos viajando e explosão
  de estilhaços no alvo; impactos com poeirinha, anel e raios proporcionais à
  força.
- **HUD sem sobreposição** (novo tema compartilhado `ui/theme/medieval_ui.gd`):
  painéis de pergaminho com borda de madeira e sombra para próxima
  peça/contagem e para objetivo + barra de estabilidade estilizada
  (trilho de madeira, preenchimento verde com borda dourada); mensagem de
  vitória/derrota em painel de pergaminho; botões medievais com estados
  hover/pressed/disabled distintos e variantes de cor (madeira, gelo para
  congelar, verde para soltar), alvos de toque grandes mantidos.
- **Menu inicial coerente**: fundo da floresta (reusa `ForestBackground`),
  Mago do Gelo ao lado, painel central de pergaminho com moldura dourada,
  coroa rachada desenhada proceduralmente com gemas dos elementos
  (`ui/main_menu/crown_icon.gd`), título com contorno dourado e sombra, botão
  Jogar no mesmo estilo do HUD. Textos e versão fiéis aos anteriores.

Comparação objetiva v1 → v2 (screenshots 1280×720 via Xvfb, mesmo roteiro de
captura): céu de 5 faixas chapadas → gradiente contínuo com lua/estrelas/
ruínas/colinas; árvores "pirulito" de 3 círculos → troncos tortos com copa
texturizada; cogumelos cortados nas bordas → gigantes completos com rosto;
peças lisas com 2–3 linhas → materiais texturizados recortados pela silhueta;
mago de formas simples → personagem detalhado e animado; HUD com textos
sobrepostos e barra preta → painéis de pergaminho sem sobreposição e barra
estilizada; menu com `ColorRect` chapado → floresta + pergaminho + coroa
desenhada. Arquivos: `docs/art/fase1-gameplay-v2.png` e `docs/art/menu-v2.png`
(captura parametrizada em `game/tests/screenshot.gd`; sem argumentos mantém o
comportamento original).

Testes desta iteração (reais, logs lidos): import exit 0; `--check-only` nos
10 scripts alterados/novos sem erros; harness headless **16/16 PASS** exit 0
(sem SCRIPT ERROR; um erro de triangulação do polígono da barba foi detectado
no log e corrigido antes da entrega); screenshots de gameplay e menu geradas
e conferidas visualmente. Performance: desenho procedural com posições
pré-calculadas determinísticas (ordem de poucos milhares de primitivas por
frame); **nenhum FPS foi medido** — medição real continua pendente no iPhone
XR do usuário. Limitações restantes: arte continua procedural/placeholder
estilizado (pipeline final depende de D9/D10), áudio pendente, playtest com
5 pessoas pendente. Com esta melhoria entregue, vale a aprovação do usuário
para partir para a Fase 2.
