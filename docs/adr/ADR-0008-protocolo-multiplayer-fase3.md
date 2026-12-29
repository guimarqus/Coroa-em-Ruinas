# ADR-0008 — Protocolo multiplayer atual: servidor autoritativo WebSocket/JSON, até 4 jogadores e 8 salas por processo

Data: 2026-12-29 · Status: **aceito e implementado na Fase 3, Etapa C**
(2026-12-28, versão `0.5.0-fase3-mvp`); este ADR registra a decisão já em
produção no código. **Sucede o ADR-0006** (protocolo da prova de
2 jogadores da Fase 2) e refina o ADR-0002. Regras oficiais: GDD §15;
operação e limitações: `docs/MULTIPLAYER.md`; medições:
`docs/RELATORIO_FASE_3.md`.

## Contexto

A Etapa C da Fase 3 escalou a prova da Fase 2 (ADR-0006: uma sala por
processo, 2 jogadores em turnos alternados) para o MVP multiplayer: até
4 jogadores cooperando na mesma estrutura, com lobby, escolha de mago e
fase, puzzles coletivos e reconexão — sem custo, sem hospedagem pública
e sem trocar o transporte já provado. O ADR-0006 ficou obsoleto sem
sucessor (achado P2 da auditoria de 2026-12-29); este ADR fecha a lacuna
registrando o protocolo vigente, sem mudar código.

## Decisão

- **Transporte e formato (mantidos do ADR-0006):** `WebSocketPeer` puro
  dos dois lados (servidor headless Godot: `TCPServer.listen` +
  `accept_stream()`; cliente: `connect_to_url()`), mensagens JSON em
  texto, sem `WebSocketMultiplayerPeer`/RPC. Servidor sobe com
  `godot --headless --path game -- --server --port=8910`. Página HTTPS
  exige `wss://` com certificado válido; o procedimento vigente é LAN com
  página por HTTP local + `ws://IP-do-PC:8910`. TLS/autenticação ficam
  para uma eventual exposição fora da LAN, com decisão e autorização
  próprias.
- **Servidor autoritativo:** a simulação física de cada sala roda no
  servidor, em mundo físico isolado (SubViewport próprio). Clientes
  enviam **só intenções** e exibem snapshots de estado a 20 Hz (ações
  discretas replicam na hora; movimento do fantasma vai no snapshot
  periódico); peças no cliente são réplicas visuais interpoladas, sem
  física local autoritativa. O servidor valida turno, mago, cooldown,
  fase, anfitrião, runa e rate limit (90 intenções/s por cliente,
  mensagem até 8 KB); intenção inválida ou tentativa de ditar estado
  recebe `rejected` com motivo legível, sem alterar nada. Coordenadas
  autoritativas fixas 1280×720, independente do viewport (ADR-0007).
- **Salas:** código de 5 caracteres, **até 4 jogadores por sala e até 8
  salas simultâneas por processo** (limite de segurança; sala vazia
  encerra e o código deixa de valer). **Entrada rápida**: entra na sala
  em lobby com vaga mais cheia; se não houver, cria uma sala nova.
- **Lobby:** antes da partida, cada jogador escolhe nome (até 16
  caracteres, sanitizado no servidor) e mago — repetir mago é permitido,
  cooldown é individual. Só o **anfitrião** escolhe a fase (entre as
  3 da floresta) e começa a partida; se o anfitrião cai, o papel passa
  ao próximo conectado. Entrar com a partida em andamento coloca o
  jogador direto na arena e na rotação.
- **Turnos e habilidades:** rotação por peça (J1→J2→J3→J4, pulando
  desconectados); quem está na vez move/gira/solta, fora da vez cada um
  usa a habilidade do próprio mago com cooldown individual (as 4
  habilidades sincronizadas, com eventos visuais/sonoros replicados).
  Sozinho na sala, o jogador controla e também usa a habilidade.
  Qualquer conectado reinicia a mesma fase (trava anti-abuso de 5 s
  durante a partida; imediato na tela de resultado). Após
  vitória/derrota, o anfitrião decide próxima fase, jogar de novo ou
  voltar ao lobby. Pontuação/estrelas são compartilhadas; multiplayer
  não grava no save solo.
- **Puzzles coletivos sem pausa injusta:** *Runas Coletivas* durante a
  fase (abre a 40% da altura, 60 s sincronizados, painel não modal, a
  construção não pausa, qualquer um toca a próxima runa, erro zera o
  progresso; resolver dá +300 pts compartilhados e recarrega as
  habilidades de todos, uma vez por partida) e puzzle entre fases
  cooperativo na tela de resultado (+500 pts de bônus da sala na próxima
  partida; opcional).
- **Desconexão/reconexão:** slot, nome e mago ficam reservados enquanto
  houver alguém na sala; a vez pula o desconectado; reconectar exige o
  **mesmo código e o mesmo nome** e devolve o mesmo slot. Sala cheia com
  slot reservado só aceita o dono do slot.
- **Indicadores:** sala, fase, posição (J1–J4), vez, jogadores com
  nome/mago/conectado e RTT (ping a cada 0,5 s).

## Alternativas consideradas

- Manter uma sala por processo (ADR-0006) e rodar um processo por
  partida: mais simples de isolar, mas multiplica operação em LAN e não
  atende entrada rápida/lobby compartilhado do MVP.
- `WebSocketMultiplayerPeer` + RPC/`MultiplayerSynchronizer`: continua
  descartado pelos motivos do ADR-0006 (validação de turno e
  interpolação de `RigidBody2D` não se resolvem com sincronizador, e o
  protocolo explícito é testável com bots).
- Protocolo binário/delta/compressão: snapshot JSON completo mediu
  ~1.980 B a ~20,5 Hz (~40,5 KB/s por cliente) na suíte com 4 jogadores
  — confortável em LAN; otimizar só se medição futura exigir.

## Consequências

- Sem contas/login/autenticação: o código da sala é a única credencial —
  adequado a LAN, **não** à internet pública. Exposição fora da LAN
  exige antes: WSS com certificado, autenticação mínima e decisão de
  hospedagem com custo medido e autorização do proprietário.
- **Nota 2026-12-29 (correções P1-1/P1-2 da auditoria, sem mudar o
  protocolo)**: entrada externa validada por tipo antes de converter
  (`SafeConvert`; tipo errado = recusa legível, nunca `SCRIPT ERROR`)
  e limites do servidor implementados — teto de 48 conexões, timeout
  de peer sem sala (90 s) e ocioso (10 min lobby / 30 min partida),
  rate-limit de todas as mensagens (90 intenções/s, 10 ping/s,
  10 operações de sala/s, 120/s no total; flood persistente
  desconecta), expiração de sala em lobby parada (10 min) e trava
  contra força bruta de código (4 erros livres por peer, espera
  progressiva até 120 s; 30 erros/10 min por IP bloqueiam 60 s).
  Valores e comportamento em `docs/MULTIPLAYER.md`.
- Queda do servidor encerra as partidas (sem persistência de sala).
- Latência de LAN/localhost não representa internet; partida LAN real
  com pessoas e iPhone XR/Safari continuam pendentes do proprietário
  (gate da Fase 4).
- Modos competitivo, Party e Bênção do Rei, rankings e outros biomas são
  fases futuras e exigirão ADR próprio quando aprovados.
