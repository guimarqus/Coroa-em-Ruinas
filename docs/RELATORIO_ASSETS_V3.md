# Relatório — Assets licenciados v3 (2026-12-28)

## Objetivo

Responder ao feedback do usuário que reprovou a estética procedural v2
(`docs/evidencias/18-feedback-usuario-assets-v3.md`): substituir a
apresentação por assets/sprites gratuitos e licenciados de sites de
assets, seguindo a direção artística enviada (fantasia medieval
cartunesca premium, ilustrado artesanal, formas arredondadas, cores
vibrantes, fundo mais escuro/dessaturado, sem pixel art nem realismo 3D,
paleta do PDF). Sem mudar física, regras, fila, habilidade, controles,
multiplayer ou API de testes. Versão do jogo: `0.2.1-assets-v3`.

## Fontes pesquisadas, escolhidas e rejeitadas

### Escolhidas (todas CC0 1.0: comercial + modificação, sem atribuição obrigatória)

| Asset | Autor/fonte | Uso |
|---|---|---|
| Cute painterly characters and forest | GDQuest, OpenGameArt | Copas, troncos e clareira pintados do fundo |
| Big pack of hand-painted tiling textures | Drummyfish, OpenGameArt | Texturas de madeira/pedra/gelo/tijolos, cogumelos, grama |
| Background Elements Remastered | Kenney | Torres/castelo de ruína, lua, nuvens |
| Foliage Sprites | Kenney | Silhuetas de grama em primeiro plano |
| UI Pack - Adventure | Kenney | Painéis de pergaminho/madeira e botões (9-slice) |

Licenças verificadas na página de cada asset e/ou no `License.txt` do
pacote baixado (Kenney) em 2026-12-28. Detalhes e arquivos em
`docs/ASSET_LICENSES.md`; crédito visível na tela inicial.

### Rejeitadas (e por quê)

- **GegX Painterly Backgrounds Free / ColorlessLab 320 Fantasy
  Backgrounds (itch.io):** visual pintado ideal e licença permitiria uso
  comercial com modificação, mas o download direto neste ambiente é
  bloqueado pelo Cloudflare do itch.io (403/desafio). Sem rota legítima
  sem login/navegador, não foram usados nem contornados.
- **Vinish.dev Frost Mage e Forest Background (CC BY 4.0):** download
  livre, mas o mago é render 3D de perfil (sem chapéu pontudo/óculos/
  cachecol) e a floresta é flat — conflita com "evitar realismo 3D" e
  com a silhueta aprovada.
- **Kenney Platformer Art Mushrooms / Toon Characters / Fantasy UI
  Borders:** CC0, mas flat e sem mago; cogumelos pintados do Drummyfish
  casaram melhor com as copas GDQuest.
- **CraftPix freebies:** licença permite uso comercial, mas proíbe
  redistribuir o arquivo-fonte (mesmo modificado) de forma utilizável —
  incompatível com o repositório público do projeto.
- **LuizMelo Evil Wizard, Calciumtrice Animated Wizard, FreeGameSprites
  RPG Characters:** pixel art (direção pede evitar) e/ou identidade
  incompatível com o Mago do Gelo.
- **Arcane Wizard (itch.io):** estilo cartunesco adequado, mas pago
  (US$ 0,50) — nenhum custo sem autorização.
- **OpenGameArt diversos:** fundos fotográficos (rubberduck 40
  backgrounds), CC-BY-SA (Tamara Ramsay forest, DENZI GUI) evitados para
  não impor share-alike ao projeto; óleo JAP CC0 sem floresta adequada.

## O que foi substituído

1. **Fundo/cenário:** 3 camadas pintadas 1440×810 compostas dos sprites
   acima, tingidas para o crepúsculo da paleta (céu noite→arcano→laranja,
   ruínas índigo ao longe, árvores/cogumelos laterais, clareira central
   livre para a torre), parallax sutil + vaga-lumes/névoa/poeira arcana
   animados. Composição reproduzível:
   `game/stages/forest_arena/art/compose_background.py` + `art/source/`
   (fora do export).
2. **Peças:** textura pintada de tábuas de madeira e pedra com contorno
   quente, veios/rachaduras/musgo procedurais por cima; estado congelado
   com textura de gelo + floco (nunca só cor).
3. **Pedestal:** tijolos de pedra pintados com repetição de textura,
   runas arcanas e musgo mantidos.
4. **UI/HUD/menu:** painéis de pergaminho e botões de madeira Kenney em
   StyleBoxTexture 9-slice, tingidos por variante (madeira/gelo/
   natureza) e estado; legibilidade e alvos de toque inalterados.
5. **Mago do Gelo:** sem sprite licenciado compatível (acima); desenho
   próprio mantido com textura pintada de gelo no manto/chapéu/cachecol.
   Continua sendo o elemento mais "procedural" — candidato a arte final
   aprovada/encomenda na vertical slice.

Screenshots conferidas visualmente contra o conceito dos magos e a v2:
`docs/art/fase1-gameplay-v3.png` e `docs/art/menu-v3.png` (1280×720).
Objetivamente: copas/cogumelos/texturas agora têm pincelada e volume;
o centro permanece legível; o mago mantém silhueta azul de chapéu longo,
óculos e cachecol, mas ainda não é um sprite pintado como o conceito.

## Testes e build (evidência real, 2026-12-28)

- Harness solo headless: **16/16 PASS** (mesmos casos da Fase 1).
- Testes multiplayer automatizados locais: ver
  `docs/evidencias/19-validacoes-assets-v3.txt`.
- Import headless e execução headless sem erros de script.
- Export Web (Godot 4.7.2): exit 0; servido localmente e verificado por
  HTTP (não é teste de navegador): `index.html` 200/5.448 B,
  `index.js` 200/279.815 B, `index.wasm` 200/39.514.754 B,
  `index.pck` 200/1.253.344 B (antes 165.224 B na Fase 2; crescimento =
  camadas do fundo). Build total ≈ 41,1 MB (wasm domina, como antes).
- Pacotes: `coroa-em-ruinas-fonte-fase2-v3.zip` e
  `coroa-em-ruinas-web-fase2-v3.zip`, manifesto
  `MANIFESTO_PACOTES_V3.md` (SHA-256/bytes).

## Limitações e pendências

- Aprovação estética da v3 pelo usuário: **pendente** (jogar e comparar).
- Mago do Gelo sem sprite externo (documentado acima); folha de conceito
  continua referência, não arte final.
- Fundos pintados prontos do itch.io (GegX/ColorlessLab) não puderam ser
  baixados neste ambiente; se o usuário baixar manualmente, podem ser
  avaliados como alternativa futura respeitando a licença.
- Teste em navegador real/iPhone XR e partida LAN com 2 pessoas seguem
  pendentes das fases anteriores; nada aqui os substitui.
- Áudio continua não implementado.
