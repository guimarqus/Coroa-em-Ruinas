# Relatório da Fase 2 — Prova técnica de multiplayer

Data: 2026-12-28 · Godot 4.7.2-stable · Autorizada pelo usuário após o
playtest solo (física aprovada; estética melhorada na Entrega A). O playtest
com 5 pessoas continua pendente e não bloqueou esta prova; segue como
critério antes de conteúdo maior.

## Objetivo e pergunta central

A física sincroniza via servidor autoritativo, com 2 jogadores na mesma
estrutura, latência e consistência aceitáveis? Resposta com evidência
local: **sim no ambiente testado** (clientes reais via WebSocket em
localhost, processos reais). Falta a confirmação em navegador mobile físico
(iPhone XR/Safari) e LAN com 2 pessoas — procedimento no README.

## Arquitetura implementada

- **Servidor autoritativo headless**: mesma Godot, sem HUD/input local,
  rodando a simulação física da arena (`ForestArena` modo `SERVER`).
  Início: `godot --headless --path game -- --server --port=8910`
  (opcional `--room-code=ABCDE`).
- **Cliente** (modo `CLIENT`): envia só intenções, exibe réplicas visuais
  interpoladas (`multiplayer/piece_replica.gd`), sem física local
  autoritativa. Fantasma, HUD, vez, feixe de Congelar e mensagens vêm do
  snapshot. Solo (modo `SOLO`) inalterado nas regras.
- **Sessão de rede** em `game/multiplayer/net_session.gd` (autoload,
  sobrevive à troca de cena): servidor e cliente sobre `WebSocketPeer`
  puro (servidor via `TCPServer` + `accept_stream`), mensagens JSON.
  Decisão e alternativas no ADR-0006. Nada de ENet/UDP.
- **Snapshots a 20 Hz** (+ imediato após intenção aceita), com `seq` e
  `server_time_ms`: peças (id, forma, material, posição, rotação,
  velocidades, congelada/escorregadia), fantasma, fase, HUD, sala, vez e
  jogadores conectados. Coordenadas fixas do espaço de design 1280×720.
- **Sala por código** (5 caracteres): criar/entrar pelo menu; **uma sala
  ativa por processo** nesta prova (criação com sala ativa, código errado
  e sala cheia recusados com erro legível; sala reseta quando os dois
  saem). Indicadores de conexão/sala/vez/RTT na arena.
- **Modelo de controle — turnos alternados por peça** (GDD seção 13): os
  dois constroem a mesma estrutura; jogador da vez move/gira/solta, o
  outro usa Congelar (6 s/cooldown 12 s/escorregadio); qualquer um
  reinicia. Servidor valida vez/regra: intenção inválida recebe
  `rejected` e não altera o estado.
- **Desconexão/reconexão**: queda do jogador da vez transfere a vez e a
  partida continua; slot reservado permite reconectar com o mesmo código
  enquanto o parceiro estiver na sala.
- **UI**: menu com Jogar solo / Criar sala / Entrar com código, campo de
  servidor (padrão `ws://127.0.0.1:8910`), campo de código e status/erro
  legível, na estética pergaminho/madeira da Entrega A. Arena com
  indicador de sala/jogadores/vez/RTT e botão Menu.

Fora do escopo, como combinado: 4 jogadores, puzzles em rede, campanha,
outros magos/biomas, rankings, contas/login, hospedagem pública/paga.

## Protocolo (resumo)

Cliente → servidor: `create_room`, `join_room {code}`,
`intent {intent: move_to|move_by|rotate|drop|freeze|restart, value, seq}`,
`ping {t}`, `leave`. Servidor → cliente: `welcome {slot, code,
reconnected}`, `snapshot {...}`, `pong {t}`, `rejected {intent, reason}`,
`error {message}`. Qualquer outro tipo (ex.: tentar enviar estado) é
recusado. Limites: mensagem ≤ 8 KB, ≤ 90 intenções/s por peer, valores
finitos, `move_to` limitado pela arena.

## Testes executados (reais, evidência em `docs/evidencias/14-*.txt`)

Método: **1 servidor headless + 2 bots reais por sessão** (mesmo cliente do
jogo: `NetSession` + arena `CLIENT` com réplicas, `game/tests/net_bot.gd`),
orquestrados por `game/tests/run_net_tests.py` contra o **mesmo processo
servidor**, rede local real via WebSocket. Tipo: automatizado local —
**não** é navegador nem dispositivo físico.

| Sessões | Roteiro | Resultado |
|---|---|---|
| 10 curtas sequenciais | criar sala (código aleatório), entrar com código, intenções fora de turno + trapaça `set_state` recusadas, congelar do jogador da vez recusado, mover/girar/soltar alternando, congelar do parceiro, reiniciar, soltar de novo, assentar | **10/10 sucesso** (~10,8 s cada; checks 9/9 + 10/10 por sessão) |
| 1 longa | 10 peças soltadas alternando turno + congelar; durante a sessão, 3 probes: entrar em sala cheia, criar com servidor ocupado, código inválido | **Sucesso**; 10 soltadas, 3 perdidas, 7 restantes assentadas; 3 recusas esperadas com mensagens corretas |
| 1 desconexão | convidado cai na sua vez → vez transfere, anfitrião continua, convidado reconecta com o mesmo código ao mesmo slot (J2) com estado preservado e solta peça | **Sucesso** (checks 9/9 + 8/8) |
| 1 latência artificial | sessão curta com **+150 ms** de atraso de saída no convidado (`--latency-ms=150`) | **Sucesso**; RTT do convidado 171,8 ms médio (mín 166, máx 183) × ~16,6 ms do anfitrião; consistência final igual (divergência 0,0 px); responsividade observada: intenções do convidado chegam ~150 ms depois, sem dessincronização |

Total: **13/13 sessões**, 161,4 s, 13 salas criadas/encerradas/resetadas no
mesmo servidor, 5.595 snapshots enviados, 59 intenções recusadas, nenhum
`SCRIPT ERROR`/`ERROR` nos logs. Metas da Fase 2: ~10 sessões sem falha
(**13 executadas**) e ~10 objetos físicos (**10 peças soltadas** na sessão
longa).

## Medições (método declarado)

| Medição | Valor medido | Método |
|---|---|---|
| RTT localhost | média por cliente ~16,5–17,4 ms nas sessões curtas (mín 15–16, máx 17; uma sessão com média 31,4 ms no anfitrião sob carga); sessão longa 16,8–18,0 ms | `ping`/`pong` do protocolo a cada 0,5 s no cliente; inclui quantização de frame (processos a 60 fps), por isso o piso ~16,7 ms mesmo em localhost |
| RTT com +150 ms artificial | 171,8 ms médio (166–183) no convidado | atraso de saída configurável no cliente de teste |
| Taxa de snapshot | ~21,4 Hz recebidos (20 Hz periódicos + imediato após intenção); 14,8 Hz na sessão de desconexão (intervalo desconectado conta no denominador) | contagem de snapshots/tempo no cliente |
| Tamanho de snapshot | ~896–901 B (1 peça) · ~1.630 B (sessão longa, até 10 peças) · ~1.164–1.223 B (desconexão, 4 peças) | bytes das mensagens WebSocket no cliente |
| Banda por cliente | entrada ~19,2 KB/s (curtas) a ~35,0 KB/s (longa); saída ~0,09 KB/s (intenções + ping) | bytes/tempo de sessão no cliente; JSON completo sem delta/compressão |
| CPU do servidor | média **2,81% de 1 núcleo**; maior amostra de 0,5 s: 42,0% (transições de sessão) | `/proc/<pid>/stat` a cada 0,5 s, 318 amostras, durante as 13 sessões |
| Memória do servidor | RSS médio **123,0 MB**, máx 123,1 MB | `/proc/<pid>/status` (VmRSS), mesmo período |
| Divergência de estado | **0,0 px / ~0,0°** entre réplicas dos dois clientes em todas as sessões, e 0,0 px réplica×snapshot | posições interpoladas após assentamento (vel. máx. < 35 px/s por 0,8 s) + 0,6 s; tolerância adotada: poucos px. Divergência **durante** o movimento não foi medida |
| Duração das sessões | curtas ~10,8 s; longa 17,4 s; desconexão 9,5 s; latência 11,4 s | orquestrador |

Custo por partida: **R$ 0** nesta prova (servidor local/LAN, D5). CPU/
memória acima permitem estimar hospedagem futura, mas nenhuma contratação
sem autorização e medição com 4 jogadores.

## Regressão e build

- Solo: **16/16 PASS** (harness da Fase 1, sem regressão); import,
  `--check-only` nos 18 scripts, menu e arena isolados sem erros —
  `docs/evidencias/15-validacoes-fase2.txt`.
- Export Web atualizado + HTTP local 200 (index/js/wasm/pck; pck 165.224 B)
  — `docs/evidencias/16-build-web-fase2.txt`. **Não é teste de navegador.**
- Screenshots Xvfb conferidas: menu multiplayer e cliente conectado
  (sala/vez/estrutura) — `docs/art/fase2-menu.png`,
  `docs/art/fase2-multiplayer.png`, `docs/evidencias/17-screenshots-fase2.txt`.

## Problemas encontrados e corrigidos durante a fase

1. **Viewport headless ≠ 1280×720**: a arena do servidor calculava
   centro/base pelo viewport e a peça assentava em y≈1182. Corrigido com
   coordenadas autoritativas fixas 1280×720 nos modos SERVER/CLIENT.
2. **Taxa de snapshot**: acumulador zerado perdia o resto (18,6 Hz);
   corrigido para subtrair o intervalo (~21,4 Hz com os imediatos).
3. **Indicador de sala cortado** pelos botões no HUD: texto encurtado
   (`Sala FASE2 · Você: J2 · Vez: J1 · ● 2/2 · RTT …`) e painel ajustado.
4. Roteiro da screenshot dependia do timing de entrada do 2º jogador
   (vez podia passar antes do drop do anfitrião); tornado determinístico.

## Pendências e limitações declaradas

- **Navegador mobile físico**: partida desktop×iPhone XR/Safari e
  mobile×mobile **não executadas** (sem aparelho no ambiente do agente).
  Procedimento LAN no README; depende do usuário.
- Playtest com 5 pessoas (Fase 1) e diversão do modelo de turnos com
  pessoas reais: pendentes.
- 1 sala por processo; sem autenticação (código é a credencial); sem WSS
  (página HTTPS exige certificado — fora da prova); snapshot JSON completo
  sem delta; divergência em movimento e perda de pacotes (UDP não se
  aplica; WebSocket/TCP retransmite) não medidas.
- Áudio continua pendente (desde a Fase 1).

## Gate para a Fase 3 (MVP) — critérios

Avançar exige aprovação explícita do usuário e, como evidência mínima
recomendada antes de conteúdo maior:

1. Partida LAN real com 2 pessoas (PC + iPhone XR/Safari) concluída sem
   dessincronização, com relato de latência percebida e legibilidade.
2. Playtest com 5 pessoas do núcleo solo (critério herdado da Fase 1).
3. Decisão sobre o modelo de turnos para 4 jogadores e sobre múltiplas
   salas/processo por partida, com medição de 4 clientes antes de
   qualquer hospedagem (custo só com autorização).
