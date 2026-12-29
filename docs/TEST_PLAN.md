# Plano de testes — Coroa em Ruínas

Regra central: **nunca inventar resultado.** Todo registro diz o tipo de teste: automatizado × simulado × navegador (desktop/mobile) × dispositivo físico × playtest com pessoas. Código de saída 0 não prova ausência de erro: ler o log. Sucesso HTTP **não** é teste de navegador.

Revisão visual de 2026-12-29: relatório e capturas em `RELATORIO_REVISAO_VISUAL_FASE_1.md`. Harness solo 69/69 com verificações novas de peça atual/seguinte, snapshot e resize durante cooldown; render local nas janelas 1280×720, 844×390 e 1024×768. Toque/Safari no iPhone XR e playtest com 5 pessoas continuam pendentes.

Atualizado na correção do gate da Fase 0 (achado A03 da auditoria independente, `docs/auditoria/`).

## Aparelho e navegadores de referência

| Item | Definição | Estado |
|---|---|---|
| Celular de referência | **iPhone XR** (definido pelo usuário em 2026-12-28) | Decidido |
| Tela do iPhone XR | 1792×828 px, proporção ≈19,5:9 | Especificação de referência — **confirmar no aparelho** (resolução lógica, zoom de tela e área segura reais) |
| Navegador mobile alvo | Safari no iOS do iPhone XR | Alvo decidido; **versão exata do iOS/Safari a confirmar pelo usuário** (não presumir) |
| Navegador desktop | A confirmar pelo usuário (Windows: nome e versão) | Pendente do usuário |
| Segundo cliente multiplayer | A definir na Fase 2 (outro aparelho/rede) | Pendente, Fase 2 |
| Ambiente do agente | Ubuntu 24.04.5 LTS, Godot 4.7.2-stable headless, **sem navegador gráfico e sem dispositivo físico** | Verificado 2026-12-28 |

Consequência prática: toda validação em navegador real e em aparelho físico depende do usuário (iPhone XR + Windows) ou de ambiente futuro, seguindo o procedimento passo a passo do `RELATORIO_FASE_0_CORRIGIDO.md`. Emulação de navegador não substitui o aparelho físico.

## Metas numéricas revisáveis — são METAS, não resultados

Nenhum número abaixo foi medido ainda. São hipóteses de gate a confirmar/ajustar com o usuário e com as primeiras medições; registrar o valor medido ao lado da meta em cada relatório de fase.

### Fase 1 — Protótipo

| Meta inicial | Como verificar |
|---|---|
| Estabilidade da estrutura por **3 s** para vencer (hipótese) | Critério documentado e reproduzível: runa/peça mais alta acima da linha de altura, velocidade dos corpos abaixo de tolerância definida no GDD, por 3 s contínuos. Testar base larga, torre alta e ponte |
| **~60 FPS** em aparelho compatível (iPhone XR/Safari como referência) | FPS médio e mínimo/percentis quando possível; registrar cena, modelo, iOS, Safari, resolução, nº de corpos físicos. Alternativa estável de menor qualidade se não atingir |
| **5 playtesters externos; maioria conclui em ≤5 min** | Sessões de até 10 min, sem explicação externa; registrar conclusão, diversão percebida, justiça da física, uso da habilidade e frustrações |
| Objetivo entendido em **≤1 min** | Cronometrar do início até o jogador agir com intenção correta, sem tutorial longo; registrar observações |
| Web Mobile real no iPhone XR | Carregamento (tempo e bytes brutos/comprimidos), erros de console quando acessíveis, rotação/orientação, toque, memória e responsividade |

### Fase 2 — Prova técnica multiplayer (metas a aprovar no gate da Fase 1)

| Meta inicial | Como verificar |
|---|---|
| Até **~10 objetos físicos** sincronizados (hipótese) | Sessões reais com contagem de corpos; registrar divergência de estado entre clientes |
| **10 sessões sem falha** de sincronização/desconexão (hipótese) | Desktop×desktop, desktop×Safari mobile, mobile×mobile; registrar RTT, atraso de entrada, banda, CPU/memória do servidor |
| Latência aceitável | Limite numérico definido **com** as medições da Fase 2, não antes; registrar RTT medido por sessão |

## Protocolo de medição

Para cada medição registrar: data, fase, build (commit), aparelho, SO e versão, navegador e versão, resolução/orientação, rede (Wi-Fi/dados, local/remota), nº de corpos físicos, método (contador interno, console, cronômetro, observação) e limitação conhecida. Playtest registra ainda: perfil do jogador (novo/conhece o gênero), se recebeu explicação, tempo até entender, tempo até concluir, desistências e comentários literais relevantes.

## Testes obrigatórios por fase (resumo; detalhe no prompt mestre)

| Fase | Testes |
|---|---|
| 0 | Import headless sem erros; cena principal roda headless; `--check-only` nos scripts; ProjectSettings/UID conferidos por script; build Web gerada e arquivos servidos via HTTP local (curl); screenshot quando viável; bundle Git restaurável testado |
| 1 | Regressão automatizada (spawn/remoção, materiais, mover, rotacionar, soltar, colisões, estabilidade, habilidade/cooldown/contrapartida, vitória/derrota, reinícios consecutivos, integridade de cenas); export Web; FPS medido no iPhone XR; playtest com 5 pessoas de fora |
| 2 | Clientes reais conectados (2), consistência de estado, latência/banda/CPU medidos, desconexão, rede degradada, trapaça simples, ~10 objetos físicos, 10 sessões sem falha (metas) |
| 3 | Loop completo por jogador novo; save/carregar; puzzles; 4 clientes reais; usabilidade mobile |
| 4 | Bioma 1 ponta a ponta; performance no aparelho de referência; custo de produção medido |
| 5–7 | Regressão por bioma/modo; balanceamento com dados de playtest; exportações finais por plataforma |

## Comandos de validação recorrentes

```bash
godot --version
godot --headless --path game --import
godot --headless --path game --quit-after 30
godot --headless --path game --check-only --script res://ui/main_menu/main_menu.gd
mkdir -p builds/web
godot --headless --path game --export-release "Web" ../builds/web/index.html
```

Logs das validações da correção do gate: `docs/evidencias/`.

## Como registrar

Cada fase gera `docs/RELATORIO_FASE_<N>.md` com comandos, saídas resumidas, evidências (arquivos, screenshots, tamanhos, hashes) e critérios aprovados/pendentes, separando implementado × testado × validado × parcial × pendente × bloqueado.

## Resultados da Fase 1 (2026-12-28) — medido × pendente

| Item | Tipo | Resultado |
|---|---|---|
| Testes automatizados do protótipo (16 casos: spawn, mover/girar/soltar, colisão, materiais, empilhamento, habilidade/cooldown/contrapartida/degelo, vitória, derrota, reinícios) | Automatizado headless | **16/16 PASS**, exit 0 — `docs/evidencias/11-testes-automatizados-fase1.txt` |
| Import, `--check-only` nos 12 scripts, cena principal e arena isolada | Automatizado headless | Exit 0, sem SCRIPT ERROR — `docs/evidencias/10-validacoes-fase1.txt` |
| Export Web + HTTP local (index.html/js/wasm/pck) | Automatizado (curl) | HTTP 200 em todos; pck 65.396 bytes (50.571 gzip); wasm 39.514.754 bytes (10.142.423 gzip) — `docs/evidencias/12-build-web-fase1.txt`. **Não é teste de navegador** |
| Screenshot de gameplay 1280×720 | Xvfb (ambiente do agente) | `docs/art/fase1-gameplay.png` |
| Navegador real desktop/mobile, FPS no iPhone XR, toque real | Dispositivo físico | **Pendente do usuário** (procedimento no `RELATORIO_FASE_1.md`) |
| Playtest com 5 pessoas (maioria ≤5 min, objetivo ≤1 min) | Playtest | **Pendente** — critério do gate para a Fase 2 |

## Resultados da Fase 2 (2026-12-28) — medido × meta × pendente

| Item | Tipo | Resultado |
|---|---|---|
| 10 sessões curtas sequenciais (criar/entrar por código, turnos, congelar do parceiro, reinício, inválidas/trapaça recusadas) contra o mesmo servidor | Automatizado, rede local real (2 bots = mesmo cliente do jogo) | **10/10 sem falha** [meta: 10] — `docs/evidencias/14-testes-multiplayer-fase2.txt` |
| Sessão longa com 10 peças soltadas alternando turno | Automatizado local | **10 peças** [meta: ~10 objetos]; 3 perdidas, 7 assentadas; divergência entre réplicas **0,0 px** após assentamento |
| Desconexão + reconexão ao mesmo slot; probes sala cheia/servidor ocupado/código inválido | Automatizado local | Passou; vez transferiu e partida continuou |
| Rede degradada (+150 ms artificial no convidado) | Automatizado local | RTT 171,8 ms médio; sem dessincronização; divergência final 0,0 px |
| RTT localhost / snapshot / banda / CPU / memória do servidor | Medido (método no relatório) | RTT ~16,5–17,4 ms (piso de frame 60 fps); snapshot ~0,9–1,6 KB a ~21,4 Hz; entrada ~19–35 KB/s por cliente; CPU média 2,81% de 1 núcleo; RSS ~123 MB |
| Regressão solo + validações + export Web/HTTP | Automatizado headless/curl | 16/16 PASS; check-only 18 scripts; HTTP 200 — evidências 15/16. **Não é teste de navegador** |
| Desktop×iPhone XR/Safari, mobile×mobile, 2 pessoas em LAN | Dispositivo físico | **Pendente do usuário** (procedimento no README) |
| Playtest com 5 pessoas | Playtest | **Pendente** (herdado da Fase 1) |

## Resultados da Fase 3, Etapa B (2026-12-28) — medido × pendente

| Item | Tipo | Resultado |
|---|---|---|
| Harness solo expandido (regressão Fase 1, save roundtrip/corrompido/versão antiga/futura, pontuação, catálogos, configurações/áudio, lógica de puzzle, habilidades dos 4 magos com cooldown/contrapartida, puzzle durante com pausa e recompensa, puzzle entre fases, 3 fases vencíveis por roteiro automatizado com posicionamento assistido, progressão/desbloqueio, reinícios) | Automatizado headless | **65/65 PASS**, exit 0 — `docs/evidencias/24-testes-fase3-etapa-b.txt` |
| Multiplayer 2 clientes (regressão da Fase 2, sem mudanças de regra) | Automatizado, rede local real | **13/13 sessões**, divergência 0,0 px, snapshot médio ~1.260 B a ~21 Hz, servidor CPU média 2,26% de 1 núcleo, RSS ~129 MB — evidência 24 |
| Import, `--check-only` nos 34 scripts, menu/arena isolados | Automatizado headless | Exit 0, sem SCRIPT ERROR — evidência 24 |
| Sonda de performance (arena vazia/estresse, 3 execuções) | Xvfb/llvmpipe (ambiente) | Draw calls 80,0 vazia (Etapa A: 77,0; +3 do botão de puzzle) e 105,0 no estresse em estado comparável (Etapa A: 104,3); física 0,335 ms (Etapa A: 0,334 ms); frame do Xvfb varia entre execuções e **não prediz o iPhone** — evidência 25 |
| Screenshots menu/seleção/mapa/configurações/gameplay fase 2/puzzles/vitória | Xvfb 1280×720 | Conferidas visualmente, com iterações de legibilidade — evidência 27 |
| Export Web + HTTP local | Automatizado (curl) | HTTP 200; `index.pck` 919.464 B (Etapa A: 712.952 B), wasm 39.514.754 B — evidência 26. **Não é teste de navegador** |
| Loop completo no iPhone XR/Safari, FPS, toque, áudio no aparelho, balanceamento dos magos com pessoas | Dispositivo físico / playtest | **Pendente do usuário** (protocolo no relatório da Etapa B) |

## Resultados da Fase 3, Etapa C e fechamento (2026-12-28) — medido × pendente

| Item | Tipo | Resultado |
|---|---|---|
| Suíte multiplayer Fase 3: party 1/2/3 jogadores, entrada rápida, duas salas simultâneas, quad 4 jogadores (lobby/magos/fase 3/vento/rotação/habilidades dos 4/Runas Coletivas/desconexão+reconexão/probes sala cheia e código inválido), quad vitória coletiva + puzzle entre fases + avanço de fase com cliente a +150 ms | Automatizado, rede local real (bots = mesmo cliente do jogo, servidor headless) | **7/7 sessões**; divergência entre réplicas 0,000 px nas sessões quad/duas-salas/party e 1,703 px na entrada rápida; RTT localhost 16,3–18,2 ms (173,0 ms com atraso artificial); snapshot ~1.980 B a 20,5 Hz; ~40,5 KB/s por cliente; servidor CPU média 3,50% de 1 núcleo, RSS ~134 MB — evidência 28 |
| Regressão multiplayer Fase 2 (13 sessões) + harness solo | Automatizado local/headless | **13/13** sessões, divergência 0,000 px; solo **65/65** — evidência 28 |
| Import, `--check-only` nos 34 scripts, menu headless | Automatizado headless | 0 erros; versão 0.5.0-fase3-mvp — evidência 28 |
| Sonda de performance final (3 execuções) | Xvfb/llvmpipe (ambiente) | Draw calls 80,0 vazia / 107–111 estresse (v3: 632/988); sem regressão relevante — evidência 29 |
| Screenshots menu/multiplayer/lobby 4/gameplay 4 jogadores | Xvfb 1280×720, servidor+bots reais | Conferidas visualmente — evidência 31 |
| Export Web final + HTTP local | Automatizado (curl) | HTTP 200; `index.pck` 950.072 B, wasm 39.514.754 B — evidência 30. **Não é teste de navegador** |
| LAN real com até 4 pessoas, iPhone XR/Safari (FPS/toque/áudio), playtest com 5 pessoas | Dispositivo físico / playtest | **Pendente do usuário** — critérios do gate da Fase 4 no `RELATORIO_FASE_3.md` |

## Correção P1-4 — suíte de rede determinística (2026-12-29)

Diagnóstico (reproduzido antes da correção: fase3 7/8, `quad-vitoria`
perdeu com 4 peças derrubadas): o roteiro soltava de y=110 sobre torre
ainda balançando (espera fraca: velocidade < 25 px/s, sem angular, sem
sustentação, teto de 4 s), sem confirmar a posição do fantasma no
snapshot, e continuava soltando pilar/triângulo sobre a torre já acima
da runa. A "divergência" de 1,50–2,90 px media bots terminando em
instantes diferentes com réplicas interpolando, não dessincronização.

Critério vigente: divergência entre réplicas **após assentamento
confirmado** (velocidade < 10 px/s, |angular| < 0,06 rad/s, réplicas
convergidas < 0,15 px, total de peças estável, 1,5 s sustentado) com
tolerância de **0,5 px / 0,5°** como aprovação no orquestrador; sem
assentamento confirmado a sessão reprova. O atraso réplica×snapshot
durante o movimento (interpolação de snapshots a ~20 Hz; dezenas de px
na queda) é reportado como `max_replica_lag_px`, nunca critério.
Roteiros: soltura só com estrutura assentada e fantasma confirmado,
construção estável por desenho (quad-vitoria para de soltar ao
alcançar a runa; longa-10-pecas centro/lados; pilar girado), ordem
determinística de habilidades (Fogo por último) e barreiras de término
por estado observável. Correção de robustez encontrada pela suíte:
peça ejetada para fora da arena após o fim da partida não era removida
(caía para sempre no snapshot); a limpeza agora roda também pós-partida.

Resultados (headless local, bots = mesmo cliente do jogo; não é
dispositivo real nem playtest): suíte fase3 **8/8 em três execuções
completas consecutivas** (195,9 s / 190,9 s / 197,1 s), 0 SCRIPT ERROR
no servidor, divergência assentada **0,000 px** em todas as sessões,
lag máximo em movimento 86–232 px, RTT médio por cliente 16,3–26,8 ms
(170,9–175,8 ms no cliente com +150 ms artificiais); regressão fase2 **13/13** (167,3 s,
divergência assentada 0,000 px); harness solo **95/95**.
