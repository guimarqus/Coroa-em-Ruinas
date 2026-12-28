# Relatório da Fase 3 — MVP jogável (Etapas A + B + C)

Data: 2026-12-28 · Versão do jogo: **0.5.0-fase3-mvp** · Godot 4.7.2-stable
(GDScript, Compatibility, Web Mobile horizontal, pt-BR)
Aparelho de referência: iPhone XR/Safari (versão do iOS a confirmar pelo usuário)

Este relatório fecha a Fase 3. Relatórios parciais:
`RELATORIO_FASE_3_ETAPA_A.md` (performance + arte v4),
`RELATORIO_FASE_3_ETAPA_B.md` (MVP solo). Regras oficiais: `GDD.md`
§13 (multiplayer), §14 (MVP solo), §15 (multiplayer até 4).
**A Fase 4 (vertical slice) não começa sem aprovação explícita do
usuário neste gate.**

## 1. Feedback do usuário que originou a fase

Ao testar a v3 (assets CC0) no iPhone XR, o usuário relatou **lag
inviável/injogável** e **sprites destoantes** entre si e do padrão
enviado (direção artística + folha de conceito dos 4 magos), e autorizou
a Fase 3 exigindo melhorar e refinar muito. A fase foi executada em três
etapas: **A** performance + coesão visual, **B** conteúdo do MVP solo,
**C** multiplayer até 4 + fechamento. Nenhum custo pago foi feito.

## 2. Performance: antes/depois (v3 → v4 → MVP)

Medições no ambiente do agente (Xvfb/llvmpipe 1280×720, mesma sonda
`game/tests/perf_probe.tscn`, qualidade Baixa). **Não são FPS do iPhone
XR** — o aparelho só o usuário confirma (contador de FPS no menu/F3).

| Métrica (ambiente) | v3 reprovada | Etapa A (v4) | Etapa B | Final (Etapa C) |
|---|---:|---:|---:|---:|
| Draw calls/frame, arena vazia | 632 | 77 | 80 | **80** |
| Draw calls/frame, estresse | 988 | 104 | 105 | **107–111** |
| Frame médio Xvfb, vazia | ~86 ms | ~27 ms | 27–31 ms | 28–29 ms |
| `index.pck` | 1.253.344 B | 712.952 B | 919.464 B | **950.072 B** |

O que sustenta o ganho: fundo assado em 1 sprite, visual de
peças/pedestal/fantasma/mago em cache sem redesenho por frame, HUD com
cache a 10 Hz, qualidade **Baixa padrão** (Alta opcional), sprites no
tamanho real de exibição com importação lossy + mipmaps, e — corrigido
na Etapa C — lobby que só redesenha quando o estado muda (refresh a
20 Hz derrubava o FPS). Evidências 21/22/25/29.

## 3. Coesão visual v4 e origem dos assets

Arte **original gerada por IA a partir da folha de conceito dos magos**
aprovada como referência (fontes em `docs/art/v4-source/`, licenças e
origem em `ASSET_LICENSES.md`): mesma mão em fundo, 4 magos (silhuetas
distintas do conceito), peças, pedestal e UI pergaminho/madeira; paleta
da direção artística; sem pixel art; estado congelado nunca só por cor.
Os assets CC0 da v3 foram removidos na Etapa A. Screenshots finais
conferidas visualmente: `docs/art/menu-fase3.png`,
`multiplayer-menu-fase3.png`, `lobby-fase3.png` (4 jogadores reais no
lobby), `multiplayer-4jogadores-fase3.png` (gameplay em rede com os 4
magos, vez e RTT) — evidência 31. **Aprovação estética no aparelho:
pendente do usuário.**

## 4. Conteúdo do MVP (3.1–3.5)

- **3.1 Loop solo**: menu completo (jogar/mapa/seleção/configurações/
  créditos/multiplayer), seleção funcional dos 4 magos, mapa da
  floresta, 3 fases da Floresta dos Cogumelos Rebeldes — 1 · Clareira
  dos Cogumelos (linha 300 px, pedestal 560), 2 · Bosque Elástico
  (360/480, cogumelo elástico), 3 · Vento na Copa (420/440, vento leve
  oscilante, estabilidade 3,5 s) — vitória/derrota, pontuação com
  estrelas e recordes, progressão sequencial e save JSON versionado
  com validação (corrupção/versão antiga/futura tratados).
- **3.2 Puzzles**: memória de runas durante a fase (marco de 40% da
  altura; no solo pausa a construção; recompensa = recarregar a
  habilidade + 300 pts, uma vez por partida) e ordem da floresta entre
  fases (+500 pts na próxima), arquitetura modular (Resource + painel
  reutilizável), runas por forma+ícone+nome.
- **3.3 Magos**: Fogo — Explosão Controlada (cooldown 14 s, detona a
  peça mais alta e empurra vizinhas); Gelo — Congelar (12 s, 6 s,
  superfície escorregadia); Natureza — Raízes Ligantes (16 s, 8 s, liga
  peças próximas); Arcano — Teleporte de Retorno (20 s, devolve a
  última peça soltada em até 6 s). Intenção genérica `ability + mage_id`
  validada na simulação — a mesma que o multiplayer usa.
- **3.4 Multiplayer até 4**: seção 5 abaixo.
- **3.5 Áudio/configurações**: áudio original sintetizado por script
  (12 OGG, ~86 KB), canais Música/Efeitos/UI com volumes e mudo,
  configurações completas (qualidade, FPS, reduzir efeitos, nome do
  jogador), créditos. Áudio no aparelho: pendente do usuário.

## 5. Multiplayer até 4 (Etapa C)

Modelo: **servidor autoritativo headless** (WebSocket + JSON, snapshots
de estado a 20 Hz; clientes enviam só intenções e exibem réplicas
interpoladas, sem física local). Regras decididas e registradas no
`GDD.md` §15 **antes** de codificar; operação em `MULTIPLAYER.md`.

- **Salas**: código de 5 caracteres, até **4 jogadores/sala** e até **8
  salas simultâneas por processo**, cada uma com mundo físico isolado;
  sala vazia encerra e o código deixa de valer. **Entrada rápida**:
  entra na sala em lobby com vaga mais cheia, senão cria uma nova.
- **Lobby**: nome (até 16 caracteres, sanitizado no servidor) e mago por
  jogador — **repetir mago é permitido**, cooldown individual; lista
  J1–J4 com mago/nome/anfitrião/conectado. Só o **anfitrião** escolhe a
  fase (entre as 3) e começa; se ele cai, o papel passa ao próximo
  conectado. Entrar com partida em andamento vai direto à arena.
- **Turnos**: rotação por peça entre conectados (desconectado é pulado);
  na vez, move/gira/solta; fora da vez, habilidade do próprio mago com
  cooldown individual — as 4 habilidades sincronizadas com eventos
  visuais/sonoros replicados; vento/cogumelo da fase escolhida;
  pontuação/vitória/derrota compartilhadas (não grava no save solo);
  qualquer um reinicia (anti-abuso de 5 s durante a partida); após o
  resultado, o anfitrião decide próxima fase, jogar de novo ou lobby.
- **Puzzle em rede sem pausa injusta**: *Runas Coletivas* durante a fase
  (60 s sincronizados a partir de 40% da altura, painel não modal,
  construção **não pausa**, qualquer um contribui, erro zera o
  progresso; resolver = +300 pts compartilhados e recarga das
  habilidades de todos, uma vez por partida) e puzzle entre fases
  cooperativo na tela de resultado (+500 pts de bônus da sala, opcional).
- **Desconexão/reconexão**: slot/nome/mago reservados enquanto houver
  alguém na sala; reconectar exige mesmo código **e mesmo nome** e
  devolve o mesmo slot; sala cheia com slot reservado só aceita o dono.
- **Indicadores**: sala, fase, sua posição J1–J4, vez, jogadores
  (nome/mago/conectado) e RTT, legíveis no mobile.
- **Validação no servidor**: turno, mago, cooldown, fase, anfitrião,
  runa fora do puzzle, tentativa de ditar estado e rate limit são
  recusados com motivo legível, sem alterar o estado.

Bugs reais encontrados e corrigidos nesta etapa (com teste): altura e
marco do puzzle contavam peça ainda caindo do spawn; derrota por fila
esgotada vencia a vitória por estabilidade; lobby reestilizava botões a
cada snapshot (FPS); painel de rede do HUD com texto invisível.

## 6. Testes e medições reais

Ambiente do agente; bots usam o **mesmo cliente do jogo** contra
servidor headless real em localhost. Detalhes e resumos JSON na
evidência 28.

| Suíte | Resultado |
|---|---|
| Harness solo (regressão completa do MVP) | **65/65 PASS** |
| Multiplayer Fase 3: party 1/2/3 jogadores, entrada rápida, duas salas simultâneas, quad 4 jogadores (lobby, magos distintos, fase 3/vento, rotação, 4 habilidades, Runas Coletivas, desconexão+reconexão, probes sala cheia/código inválido), quad vitória coletiva + puzzle entre fases + avanço de fase | **7/7 sessões** |
| Regressão multiplayer Fase 2 | **13/13 sessões** |
| Import + `--check-only` nos 34 scripts + menu headless | 0 erros |
| Sonda de performance (3 execuções) | draw calls 80 / 107–111 (seção 2) |
| Export Web + HTTP local (curl) | HTTP 200; pck 950.072 B, wasm 39.514.754 B — **não é teste de navegador** |

Medições da suíte com 4 jogadores: divergência entre réplicas após
assentamento **0,000 px** nas sessões quad, duas-salas e party (1,703 px
na entrada rápida); RTT localhost 16,3–18,2 ms (piso de frame de 60 fps)
e 173,0 ms no cliente com **+150 ms de latência artificial**, sem
dessincronização; snapshot médio **1.980 B a 20,5 Hz**, entrada
~40,5 KB/s por cliente, saída ~77 B/s; servidor com **CPU média 3,50%
de 1 núcleo** (máx 9,99%) e **RSS ~134 MB** (método: `/proc` a cada
0,5 s). Na regressão de 2 jogadores: snapshot 1.344 B, ~28,1 KB/s por
cliente, CPU média 2,48%, RSS ~135 MB, divergência 0,000 px em tudo.

## 7. Limitações declaradas

- **Nada aqui é teste em aparelho físico**: FPS, toque, áudio e estética
  no iPhone XR/Safari, partida LAN com pessoas e playtest com 5 pessoas
  são pendentes do usuário (seções 8–9). Latência de localhost/LAN não
  representa internet.
- Sem contas/autenticação (o código da sala é a única credencial —
  adequado a LAN, não à internet pública), sem hospedagem pública/paga,
  rankings online, Party Mode, outros biomas ou chefes (fases futuras,
  visão preservada). Página HTTPS exigiria `wss://` com certificado —
  fora do escopo sem custo; o caminho suportado é HTTP local + `ws://`.
- Snapshot JSON completo a 20 Hz (sem delta/compressão): confortável em
  LAN nas medições acima; otimizar só se medição futura exigir. Queda do
  servidor encerra as partidas (sem persistência de sala).
- Balanceamento dos magos/fases com pessoas ainda não validado; a
  vitória coletiva automatizada usa empilhamento assistido dos bots.

## 8. Como o usuário testa — solo no iPhone XR (FPS/qualidade)

1. No PC (Windows, PowerShell), na raiz do repositório, sirva a build:
   `py -m http.server 8000 --directory builds\web` (a build já está em
   `builds/web/` no pacote Web; para reexportar, ver README/AGENTS).
2. Descubra o IP do PC (`ipconfig`, IPv4 da rede Wi-Fi) e, no iPhone XR
   na **mesma rede**, abra `http://IP-do-PC:8000` no Safari, celular na
   **horizontal**. Se o Firewall do Windows perguntar, autorize o Python
   só na rede privada.
3. No menu, ligue o **contador de FPS** (botão FPS; no desktop, F3) e
   confirme **qualidade Baixa** em Configurações (é o padrão).
4. Jogue uma partida completa (escolha um mago, fase 1) e, se puder, a
   fase 3 (vento). Observe FPS típico e mínimo, resposta do toque
   (arrastar/girar/SOLTAR/habilidade), áudio e legibilidade.
5. **Relate**: versão do iOS/Safari, FPS típico/mínimo na qualidade
   Baixa (e Alta, se testar), se o lag da v3 sumiu, estética v4
   aprovada ou não, e qualquer travamento/erro com o passo a passo.

## 9. Como o usuário testa — multiplayer LAN até 4 (Windows + iPhone)

1. No PC, dois terminais na raiz do repositório (PowerShell):
   - Servidor do jogo: `& $GODOT --headless --path game -- --server --port=8910`
     (com `$GODOT` apontando para a Godot 4.7.2-stable do Windows;
     deixe rodando).
   - Página: `py -m http.server 8000 --directory builds\web`.
   - `ipconfig` para anotar o IPv4 do PC. Autorize Godot e Python no
     Firewall **somente na rede privada**, se perguntado.
2. Em cada aparelho (PC e/ou iPhones na mesma Wi-Fi, horizontal), abra
   `http://IP-do-PC:8000`, menu **Multiplayer (até 4)**: confira **nome**
   e **mago** e troque o endereço do servidor para `ws://IP-do-PC:8910`.
3. Um jogador escolhe a **fase** e clica **Criar sala**; passa o código
   de 5 letras aos outros, que digitam o código e clicam **Entrar com
   código** (alternativa: todos clicam **Entrada rápida**). No lobby,
   confiram nomes/magos/fase; o anfitrião clica **Começar partida**.
4. Joguem em rotação: na sua vez, mova/gire/solte; fora da vez, use a
   habilidade do seu mago. Aos 40% da altura, abram **✦ Runas** e
   resolvam as Runas Coletivas juntos (a construção não pausa). Testem
   também: alguém fechar a aba no meio e voltar com o **mesmo código e
   o mesmo nome** (deve retomar o mesmo J), e o anfitrião avançar de
   fase após vencer.
5. **Relate**: quantos jogadores/aparelhos, RTT mostrado no painel,
   sensação de atraso na vez/habilidade, se todos viam a mesma torre,
   reconexão funcionou?, e qualquer erro com passo a passo. Use **HTTP
   local**, não HTTPS (o navegador bloquearia o `ws://`).

## 10. Gate da Fase 4 — critérios e pendências

A Fase 4 (vertical slice) só começa com **aprovação explícita do
usuário**. Critérios propostos para aprovar o gate:

1. **iPhone XR real**: build abre no Safari, FPS jogável na qualidade
   Baixa (relato da seção 8), toque e áudio funcionais, estética v4
   aprovada.
2. **LAN com pessoas**: pelo menos uma partida multiplayer real com 2+
   pessoas (idealmente até 4) concluída sem dessincronização percebida,
   incluindo uma reconexão.
3. **Playtest com 5 pessoas** (herdado das Fases 1–2): maioria conclui
   uma fase em ≤5 min e entende o objetivo em ≤1 min [metas], com
   relatos registrados.
4. Decisões ainda abertas: versão exata do iOS/Safari e navegador
   desktop de referência; confirmação de D5/D9/D10
   (`DECISOES_D1_D12.md`); direção de arte/conceito dos magos aprovados
   formalmente.

Pendências que **não** bloqueiam o gate, mas ficam registradas:
balanceamento fino dos magos com pessoas, otimização de banda
(delta/compressão) se um dia houver hospedagem, WSS/autenticação apenas
se houver exposição fora da LAN (com autorização de custo).

## 11. Artefatos

- Pacotes: `coroa-em-ruinas-fonte-fase3.zip` (git archive do commit
  final) e `coroa-em-ruinas-web-fase3.zip` (build Web), com
  `MANIFESTO_PACOTES_FASE3.md` (bytes + SHA-256).
- Evidências: `docs/evidencias/28-*` (testes/medições + resumos JSON),
  `29-performance-fase3-final.txt`, `30-build-web-fase3.txt`,
  `31-screenshots-fase3.txt`; screenshots em `docs/art/*fase3*.png`.
- Docs atualizados: GDD §15, `MULTIPLAYER.md`, `PERFORMANCE.md`,
  `ART_DIRECTION.md`, `BACKLOG.md`, `TEST_PLAN.md`, `CHANGELOG.md`,
  README e AGENTS.md (estado da fase).
