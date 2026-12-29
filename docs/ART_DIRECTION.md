# Direção de arte — Coroa em Ruínas (propostas da Fase 0 para aprovação)

Status: **propostas textuais aguardando aprovação do usuário.** Nenhuma arte final produzida. Protótipo usará placeholders estilizados; arte representativa só na vertical slice (Fase 4). Identidade 100% original: inspiração apenas conceitual (caos de construção com física, humor medieval cooperativo), sem copiar personagens, assets, UI ou cenários de jogos existentes.

## Estilo geral

- Arte 2D/2.5D estilizada, fantasia medieval cartunesca, ilustração com aparência artesanal (pincelada visível, contorno irregular e quente, nada de vetor corporativo liso).
- Formas arredondadas e exageradas; silhuetas legíveis em tela pequena de celular; personagens expressivos, animação exagerada e engraçada (squash & stretch, antecipação longa, reações teatrais ao desmoronamento).
- Cores vibrantes com contraste alto entre fundo (mais dessaturado/escuro) e elementos jogáveis (saturados, contorno claro). Informação nunca só por cor: forma, ícone e padrão acompanham.
- Cenários com parallax em 3–4 camadas, iluminação ambiental estilizada por bioma, partículas mágicas coloridas por elemento.
- UI integrada à temática: pergaminho, madeira, metal dourado e gemas rúnicas, mas com legibilidade mobile (botões grandes, texto alto contraste).

## Paleta base (hex de partida, ajustar em conceito aprovado)

| Uso | Cor |
|---|---|
| Céu/noite base | `#241A4D` |
| Roxo arcano | `#7B3FD4` / gema `#C44DF0` |
| Dourado da coroa | `#F4B942` |
| Fogo | `#E64545` / laranja `#F07F2E` |
| Gelo | `#3FA7E0` / claro `#BFE9FF` |
| Natureza | `#3FA34D` / folha `#7ED957` |
| Pergaminho | `#F3E2B8` |
| Madeira | `#8A5A2B` |
| Pedra | `#8D93A6` |

Cada bioma terá paleta própria derivada: floresta (verdes + cogumelos vermelhos/roxos), cidade subterrânea (laranja de fornalha + ferro + vapor), deserto (areia + turquesa de ruína), cidadela gelada (azuis + branco + aurora), fortaleza (cinza anti-magia + violeta do Vazio).

## Personagens — silhuetas propostas

- **Mago do Fogo (vermelho):** baixo e largo, chapéu pontudo torto com chama na ponta, barba curta espetada, mangas curtas, postura inclinada para a frente como quem vai explodir. Silhueta triangular e agressiva.
- **Mago do Gelo (azul):** alto e fino, chapéu longo e reto com cristal de gelo, cachecol comprido, óculos redondos, postura ereta e contida. Silhueta vertical e calma — contraste cômico com o Fogo.
- **Maga da Natureza (verde):** cabelo volumoso com folhas e cogumelinhos, vestido de pétalas/camadas, cajado torto com broto, sempre em movimento. Silhueta orgânica e assimétrica.
- **Mago do Arcano (roxo):** capa dramática grande demais para ele, chapéu com runas brilhantes e aba exagerada, sorriso confiante, flutua levemente ao conjurar. Silhueta de "estrela do show".
- **Cavaleiro do Vazio:** armadura negra angular (único personagem de formas retas/cortantes), visor vazio com brilho violeta, capa rasgada que não obedece ao vento. Contraste visual total com os heróis arredondados.
- **Rei:** redondo, coroa grande demais, manto de arminho, cetro com coxa de frango dourada (piada visual recorrente do banquete). Versão estátua de cristal: mesma silhueta, material translúcido.
- **Rei Cogumelo:** cogumelo gigante irritado, chapéu vermelho com manchas, coroinha de galhos, bochechas infladas, séquito de cogumelinhos com lanças de palito.

## Floresta dos Cogumelos Rebeldes (Bioma 1)

Cogumelos gigantes como plataformas e fundo, árvores com rostos sonolentos, vagalumes, névoa baixa esverdeada, ruínas de pedra cobertas de musgo. Arena de construção sobre clareira com base de pedra; linha de altura marcada por runa flutuante. Parallax: céu crepuscular → copas → cogumelos médios → arena.

## Blocos e materiais

Peças geométricas originais com leitura imediata de material: madeira com veios e pregos, pedra com rachaduras e musgo, gelo translúcido com bolhas, metal rebitado, cristal facetado brilhante, cogumelo macio com manchas, raízes enroladas, bloco arcano com runas pulsantes. Contorno grosso e consistente; estado (congelado, reforçado, instável) mostrado por overlay visual + ícone.

## Interface, menu e mapa

- **Menu principal:** os quatro magos disputando espaço em volta do título, coroa rachada ao centro, fundo de castelo ao entardecer. Botões de pergaminho/madeira com gema do modo.
- **HUD da partida:** mínimo — próxima peça, objetivo (altura/runa), energia/cooldown da habilidade com ícone do mago, indicadores de conexão no multiplayer. Nada cobrindo a arena.
- **Mapa da campanha:** pergaminho ilustrado do reino com os 4 biomas e a fortaleza, caminho tracejado, runas recuperadas brilhando, vale-almoço escondido como easter egg visual no castelo.

## Pipeline (a confirmar com o usuário)

- Quem produz: a decidir (usuário, contratação, IA com direção, ou combinação). Assets gerados por IA são permitidos como conceito e, se aprovados, como base de produção, sempre registrados em `ASSET_LICENSES.md`.
- Formatos: PNG com transparência (sprites/UI), SVG apenas para ícones vetoriais simples; atlas por bioma; tamanhos pensados para tela mobile (texturas moderadas, sem exagero de resolução).
- Animação: esqueletos 2D/tweens na Godot para personagens; frame a frame só onde o exagero pedir.
- Áudio: identidade original (trilhas por bioma, sons por material, feedback de puzzle); origem/licença de cada recurso registradas; nenhum serviço pago sem autorização.

## Conceitos a aprovar antes da produção definitiva

4 magos, Cavaleiro do Vazio, Rei, Rei Cogumelo, floresta, blocos/materiais, UI de partida, menu principal e mapa. Esta Fase 0 entrega as propostas textuais acima (e folha de conceito dos magos, se gerada — ver relatório); produção definitiva só após aprovação.

## Consolidação da direção artística (documento do usuário, 2026-12-28)

Incorporado do PDF `docs/auditoria/Coroa_em_Ruinas_Direcao_Artistica_Auditoria_e_Fase_1.pdf` (páginas 1–4). Continua sendo **proposta a confirmar pelo usuário**; a folha de conceito dos magos foi considerada coerente com esta direção pela auditoria, sem virar arte final.

- **Princípio:** indie premium de fantasia medieval, artesanal e legível no celular. Câmera lateral 2D, pinceladas visíveis, contornos quentes e irregulares; evitar pixel art e realismo 3D. Referências são princípios, nunca cópia: clareza da construção física e caos divertido (Tricky Towers), cooperação e reações caricatas (Overcooked 2), profundidade/composição de cenários ilustrados (Rayman Legends), humor medieval e força de silhuetas (Castle Crashers).
- **Paleta base confirmada como referência inicial:** noite `#241A4D`, arcano `#7B3FD4`, gema arcana `#C44DF0`, coroa `#F4B942`, fogo `#E64545`, laranja `#F07F2E`, gelo `#3FA7E0`, gelo claro `#BFE9FF`, natureza `#3FA34D`, folha `#7ED957`, pergaminho `#F3E2B8`, madeira `#8A5A2B`, pedra `#8D93A6`. Cada bioma deriva uma subpaleta (floresta: verdes/vermelhos/roxos; cidade subterrânea: fornalha/ferro/vapor; deserto: areia dourada/ruínas turquesa; cidadela: azuis/branco/aurora; fortaleza: cinza anti-magia/violeta do Vazio).
- **Silhuetas:** Fogo baixo/largo triangular; Gelo alto/fino vertical (primeiro placeholder do protótipo); Natureza orgânica assimétrica; Arcano "estrela do show" que flutua ao conjurar. Cavaleiro do Vazio angular/cortante contra heróis arredondados; Rei redondo de coroa enorme (versão cristal mantém a silhueta); Rei Cogumelo gigante irritado com coroinha de galhos.
- **Arena da Fase 1 (composição):** céu crepuscular ao fundo → copas e ruínas (plano distante) → cogumelos e vegetação (plano médio) → arena e peças (primeiro plano). Clareira com base firme de pedra e linha de altura por runa flutuante. Parallax sutil e reduzível nas opções; fundo menos saturado/escuro, jogáveis destacados com contorno claro.
- **Materiais:** leitura imediata do comportamento físico (madeira veios/pregos, pedra rachaduras/musgo, gelo translúcido com bolhas, metal rebitado, cristal facetado, cogumelo macio manchado, raízes fibradas, arcano com runas pulsantes). Fase 1: só madeira e pedra. Estados (congelado/reforçado/instável) por overlay + ícone, nunca só cor.
- **UI/HUD/mapa:** menu com os quatro magos ao redor do título e coroa rachada; HUD mínimo (próxima peça, objetivo/altura, estabilidade, cooldown com ícone, reinício; conexão só quando houver rede); mapa em pergaminho com biomas, rotas tracejadas, runas recuperadas e vale-almoço escondido. Mobile: áreas seguras, alvos de toque grandes, contraste, testar 16:9, 19,5:9 (iPhone XR) e 4:3; opções de reduzir efeitos/tremor.
- **Pipeline:** PNG transparente (sprites/UI), SVG (ícones simples), atlas por bioma, texturas moderadas; esqueletos 2D/tweens, frame a frame quando necessário. Áudio original por bioma/material/magia/puzzle. Responsável, licenças e atribuição em `ASSET_LICENSES.md`; nenhum custo sem autorização (ADR-0004). Critério de produção: aprovar conceitos, simplificar silhuetas, testar leitura em tela pequena, preparar vistas/sprites/atlas só conforme a fase.
- **Limite do protótipo:** uma arena da floresta. Não produzir todos os biomas, chefes, puzzles, mapa completo nem arte final durante a Fase 1.

## Pipeline de assets licenciados (v3, 2026-12-28)

Após o usuário reprovar a estética procedural v2 ("Não gostei da estética
nova, com os padrões que te mandei. Procura por algum site com assets e
sprites gratuitos com licenciamento e coloca"), a apresentação passou a
usar assets gratuitos licenciados (CC0), sempre registrados em
`docs/ASSET_LICENSES.md` antes de entrar no jogo:

- **Fundo:** camadas pintadas compostas de sprites GDQuest (copas/troncos/
  clareira), Drummyfish (cogumelos/grama) e Kenney (ruínas/lua/nuvens/
  silhuetas), tingidas para o crepúsculo da paleta (fundo mais escuro e
  dessaturado que o primeiro plano), com parallax sutil em 3 camadas.
  Composição reproduzível por `game/stages/forest_arena/art/compose_background.py`
  a partir de `art/source/` (fora do export Web).
- **Peças/pedestal:** texturas pintadas Drummyfish (madeira/pedra/gelo/
  tijolos) com contorno quente e detalhes procedurais por cima; leitura
  de material imediata sem mudar forma/física.
- **UI/menu:** painéis e botões Kenney UI Pack - Adventure em 9-slice,
  tingidos por variante (madeira/gelo/natureza), alvos grandes e texto
  de alto contraste mantidos.
- **Mago do Gelo:** nenhum sprite gratuito licenciado compatível com a
  silhueta aprovada foi encontrado (busca documentada no relatório v3);
  mantém desenho próprio, agora com textura pintada de gelo no
  manto/chapéu/cachecol. Substituir por sprite/encomenda quando houver
  arte final aprovada — a folha de conceito continua sendo referência,
  não sprite.
- Regras permanentes: só asset grátis com licença clara (comercial +
  modificação), sem login/pagamento; incluir só arquivos usados;
  registrar autor/fonte/licença/modificações; crédito no jogo mesmo
  quando a licença não exige; nunca executar scripts de pacotes.

## Linguagem v4 (2026-12-28, Fase 3 Etapa A)

Após o usuário reprovar os sprites v3 misturados ("destoantes e
indesejáveis") e o desempenho ("muito lagado, inviável e injogável"),
a apresentação foi unificada numa **única linguagem pintada original**,
gerada por IA a partir da folha de conceito dos magos
(`docs/ASSET_LICENSES.md`, fontes em `docs/art/v4-source/`):

- **Mesma mão em tudo:** pincelada visível, contorno quente marrom,
  formas arredondadas, paleta da direção (noite `#241A4D`, arcano
  `#7B3FD4`, coroa `#F4B942`, fogo/gelo/natureza) e mesmo nível de
  detalhe em fundo, magos, peças, pedestal e UI. Sem pixel art.
- **Fundo assado em 1 imagem** 1280×720 (floresta crepuscular, castelo
  em ruínas, cogumelos nas bordas, clareira central livre), escurecido
  e dessaturado em relação ao primeiro plano, vinheta assada. Nada de
  camadas fullscreen redesenhadas por frame.
- **Os 4 magos como sprites coerentes** com as silhuetas do conceito:
  Fogo baixo/largo vermelho, Gelo alto/fino azul de óculos e cachecol,
  Natureza verde orgânica assimétrica, Arcano roxo dramático de capa
  grande. Gelo joga nesta etapa; os quatro aparecem na tela de seleção
  do menu (habilidades jogáveis são a etapa seguinte do MVP).
- **Peças/pedestal/UI** com as texturas pintadas da mesma folha
  (madeira com veios/pregos, pedra com musgo, gelo translúcido,
  pergaminho), contorno quente consistente; estado congelado =
  textura de gelo + contorno claro (nunca só cor).
- **Leveza é direção de arte:** sprites no tamanho real de exibição,
  importação lossy com mipmaps, efeitos ambientes só na qualidade
  Alta (padrão Baixa para o iPhone XR). Screenshots:
  `docs/art/fase3-gameplay-v4.png`, `docs/art/fase3-magos-v4.png`,
  `docs/art/menu-v4.png`. Aprovação do usuário pendente.

## Fechamento da Fase 3 (Etapa C, 2026-12-28)

A arte v4 é a arte do MVP: os 4 magos aparecem juntos no lobby e na
arena multiplayer (sprites coerentes, slots laterais espelhados, nome +
ícone + marcador de vez), telas de multiplayer/lobby na mesma linguagem
pergaminho/madeira. Screenshots finais conferidas:
`docs/art/menu-fase3.png`, `multiplayer-menu-fase3.png`,
`lobby-fase3.png`, `multiplayer-4jogadores-fase3.png` (evidência 31).
Nenhum asset novo de terceiros nesta etapa; origem/licenças em
`ASSET_LICENSES.md`. Aprovação estética no iPhone XR segue pendente do
usuário.

## Revisão de leitura da arena (2026-12-29)

Sem trocar a arte pintada v4, o HUD da arena passou a usar índigo translúcido com filete dourado sobre a floresta, separando peça atual/próxima e exibindo segundos de estabilidade. Madeira pintada permanece nos botões, agora com alvos maiores e foco visível. Fontes Noto licenciadas foram integradas para exibir os glifos no Web; emojis sem cobertura viraram rótulos textuais. Capturas reais, proporções e pendências de validação no iPhone XR constam de `RELATORIO_REVISAO_VISUAL_FASE_1.md`.
