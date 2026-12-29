# Licenças de assets e terceiros

Regra: todo asset/skill de terceiros entra aqui com origem, licença e uso permitido antes de entrar no jogo. Nada sem licença clara é redistribuído dentro do repositório. Conceito não é arte final: imagem de conceito fica fora do export e só vira produção após aprovação do usuário e pipeline definido (achado A13, ADR-0004).

| Item | Origem | Licença | Uso no projeto |
|---|---|---|---|
| Skill godot-project-organization | github.com/grndctrl/godot-skills (commit 9cbc5ca) | MIT | Orientação de estrutura; conteúdo não copiado para o repo (ver `AUDITORIA_SKILLS.md`) |
| Skills godot-* (14) | github.com/edemaistre/godot-expert-skills v0.1 (commit 3f3d5be) | **Sem licença na raiz nem em subpastas do clone (verificado 2026-12-28)** | Apenas leitura/orientação local; não copiadas, não redistribuídas |
| Godot Engine 4.7.2 | godotengine.org / GitHub oficial | MIT (engine) | Ferramenta de desenvolvimento e exportação; binários fora do repo |
| Noto Sans Regular, Noto Sans Symbols e Noto Sans Symbols 2 | The Noto Project Authors, [repositório oficial](https://github.com/notofonts/noto-fonts) | SIL Open Font License 1.1; texto em `game/ui/theme/fonts/OFL.txt` | Fontes da interface e dos glifos no Web; arquivos `.ttf` em `game/ui/theme/fonts/`, sem alteração |
| Ícone `game/icon.svg` | Original, criado na Fase 0 | Do projeto | Ícone placeholder |
| Conceito dos magos `docs/art/conceito-magos.png` (1280×960) | **Gerado por IA generativa (Muse), 2026-12-28** | Gerado para o projeto; uso interno como **conceito** | **Aguardando aprovação do usuário; não é arte final, não é sprite, fora do export.** Pipeline/direitos a aprovar antes de qualquer distribuição |
| Screenshot `docs/art/screenshot-fase0.png` e captura da correção do gate | Captura real da cena placeholder (Godot/Xvfb) | Do projeto | Evidência de execução |
| PDF `docs/auditoria/Coroa_em_Ruinas_Direcao_Artistica_Auditoria_e_Fase_1.pdf` | Documento fornecido pelo usuário em 2026-12-28 | Do usuário | Auditoria/direção registrada no repo a pedido do projeto |
| Áudio | Nenhum recurso ainda | — | Produção original ou licenciada, com registro aqui antes do uso (D10 pendente) |

## Assets licenciados integrados na v3 (2026-12-28)

Todos gratuitos, sem login, com uso comercial e modificação permitidos.
Só os arquivos efetivamente usados entraram no repo (nunca o pacote
inteiro). Créditos também na tela inicial do jogo.

| Item | Autor / fonte | Licença | Arquivos no repo | Modificações |
|---|---|---|---|---|
| Cute painterly characters and forest (folhas, tronco, clareira) | GDQuest — https://opengameart.org/content/cute-painterly-characters-and-forest | CC0 1.0 | `game/stages/forest_arena/art/source/folhas_1.png`, `folhas_2.png`, `tronco.png`, `clareira.png` (redimensionados) | Tinte crepuscular, dessaturação, composição em camadas de parallax (`fundo_longe/meio/perto.png` via `art/compose_background.py`) |
| Big pack of hand-painted tiling textures (madeira, pedra, gelo, tijolos, grama, cogumelos) | Drummyfish — https://opengameart.org/content/big-pack-of-hand-painted-tiling-textures | CC0 1.0 | `game/entities/pieces/art/madeira.png`, `pedra.png`, `gelo.png`; `game/stages/forest_arena/art/pedra_tijolos.png`; `game/entities/characters/ice_mage/art/gelo.png`; `art/source/grama.png`, `cogumelo_vermelho.png`, `cogumelo_marrom.png` | Tinte por material/estado; cogumelo roxo por deslocamento de matiz; composição no fundo |
| Background Elements Remastered (torre, castelo, lua, nuvem) | Kenney — https://kenney.nl/assets/background-elements-remastered | CC0 1.0 | `game/stages/forest_arena/art/source/torre.png`, `castelo.png`, `lua.png`, `nuvem.png` | Tinte índigo de ruína distante, desfoque leve, composição em camadas |
| Foliage Sprites (silhuetas de grama) | Kenney — https://kenney.nl/assets/foliage-sprites | CC0 1.0 | `game/stages/forest_arena/art/source/grama_silhueta_00..13.png` (redimensionados) | Tinte verde-escuro, composição em primeiro plano |
| UI Pack - Adventure (painel pergaminho, painel madeira) | Kenney — https://kenney.nl/assets/ui-pack-adventure | CC0 1.0 | `game/ui/theme/art/painel_pergaminho.png`, `painel_madeira.png` | StyleBoxTexture 9-slice; tinte por variante/estado de botão |

Fontes pesquisadas e **não** usadas (detalhes em
`docs/RELATORIO_ASSETS_V3.md`): GegX/ColorlessLab (itch.io, download
bloqueado por Cloudflare neste ambiente; licença permitiria, mas sem
acesso legítimo ao arquivo), Vinish.dev Frost Mage/Forest (CC BY 4.0,
visual 3D/flat incompatível), Kenney Platformer Art Mushrooms/Toon
Characters (flat/sem mago), CraftPix freebies (licença proíbe
redistribuir o arquivo-fonte, incompatível com repo público), LuizMelo/
Calciumtrice/FreeGameSprites (pixel art), Arcane Wizard (pago).

## Assets v4 — arte original gerada por IA (2026-12-28, Fase 3 Etapa A)

O usuário reprovou a coesão dos sprites v3 misturados
(GDQuest/Drummyfish/Kenney) e o desempenho no iPhone XR
(`docs/evidencias/20-feedback-usuario-fase3-etapa-a.md`). A v4 usa
**arte original gerada por IA generativa (Muse)** a partir da folha de
conceito dos magos do próprio projeto, numa única linguagem pintada.
Fontes em `docs/art/v4-source/` (fora do export Web); processamento
reproduzível por `docs/art/v4-source/processar_assets_v4.py`
(recorte, chroma-key magenta com despill, escurecimento/vinheta do
fundo, redimensionamento para o tamanho real de exibição).

| Item | Origem | Arquivos no repo | Uso |
|---|---|---|---|
| Fundo da floresta crepuscular (1792×1008 → 1280×720) | IA generativa (Muse), prompt a partir do conceito/direção de arte | `docs/art/v4-source/fundo-floresta-fonte.webp`; `game/stages/forest_arena/art/fundo_floresta.png` | Fundo assado em 1 camada da arena e do menu |
| Folha dos 4 magos sobre magenta (2048×1024) | IA generativa (Muse), mesma referência de estilo | `docs/art/v4-source/magos-folha-fonte.webp`; `game/entities/characters/art/mago_fogo.png`, `mago_gelo.png`, `maga_natureza.png`, `mago_arcano.png` (altura 384 px, alfa) | Gelo em cena; os 4 na tela de seleção do menu |
| Folha de texturas madeira/pedra/gelo/pergaminho (1024×1024) | IA generativa (Muse), mesma paleta | `docs/art/v4-source/texturas-fonte.webp`; `game/entities/pieces/art/{madeira,pedra,gelo}.png`, `game/ui/theme/art/painel_{pergaminho,madeira}.png` (256×256) | Peças, pedestal e UI |

Direitos: imagens geradas para este projeto, sem personagens ou assets
de jogos existentes; registradas aqui conforme ADR-0004. Aprovação
estética final pelo usuário continua pendente (playtest no aparelho).

**Removidos na v4** (não estão mais no jogo nem no export): camadas de
fundo e fontes CC0 da v3 (GDQuest, Drummyfish, Kenney — seção acima
fica como registro histórico), `pedra_tijolos.png`, textura de gelo do
mago procedural e `compose_background.py`. O crédito na tela inicial
foi atualizado para a arte v4.

## Áudio e textura do cogumelo — Etapa B da Fase 3 (2026-12-28)

| Item | Origem | Arquivos no repo | Uso |
|---|---|---|---|
| Efeitos sonoros (soltar, colisão, magia dos 4 magos, puzzle certo/errado, vitória, derrota, clique de UI) e loop musical da floresta (16 s) | **Síntese original por script** (`game/audio/generate_audio.py`: senoides, ruído filtrado e envelopes; conversão OGG Vorbis com ffmpeg). Nenhum sample ou asset de terceiros | `game/audio/sound/*.ogg` (12 arquivos, ~86 KB no total) | Canais Música/Efeitos/UI via `AudioDirector` |
| Textura do cogumelo elástico (256×256) | Derivada da textura v4 de madeira do próprio projeto (matiz deslocado para vermelho-cogumelo + manchas creme, via Pillow) | `game/entities/pieces/art/cogumelo.png` | Peças de cogumelo das fases 2–3, mesma linguagem pintada v4 |

Sem custo, sem assets pagos. A linha "Áudio | Nenhum recurso ainda" da
tabela inicial fica como registro histórico das Fases 0–2.
