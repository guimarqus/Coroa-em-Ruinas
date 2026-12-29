# ADR-0006 — Protocolo multiplayer da Fase 2: JSON sobre WebSocketPeer, uma sala por processo

Data: 2026-12-28 · Status: **sucedido pelo ADR-0008** (2026-12-29) —
o protocolo vigente é o do ADR-0008 (até 4 jogadores, até 8 salas por
processo, lobby, puzzles coletivos, reconexão código+nome). Este ADR
fica preservado como registro histórico da prova de 2 jogadores da
Fase 2; não usar como referência do estado atual.
Status original: aceito e implementado na Fase 2 (refina o ADR-0002).

## Contexto

A Fase 2 precisava provar, com clientes reais, o servidor autoritativo
headless via WebSocket (ADR-0002) para 2 jogadores na arena do protótipo, sem
custo e sem hospedagem pública (D5/ADR-0003). Era preciso escolher a API de
transporte, o formato das mensagens, o modelo de controle e o escopo de
salas por processo.

## Decisão

- **Transporte:** `WebSocketPeer` puro dos dois lados. Servidor:
  `TCPServer.listen(porta, "*")` + `accept_stream()` por conexão. Cliente:
  `connect_to_url()`. Não usamos `WebSocketMultiplayerPeer`/RPC da Godot:
  o protocolo explícito é mais simples de validar, registrar e testar com
  bots, e não acopla a simulação à replicação automática de nós.
- **Mensagens:** JSON em texto. Cliente → servidor: `create_room`,
  `join_room {code}`, `intent {intent, value, seq}`, `ping {t}`, `leave`.
  Servidor → cliente: `welcome {slot, code, reconnected}`, `snapshot`
  (20 Hz + imediato após intenção aceita; com `seq` e `server_time_ms`),
  `pong {t}`, `rejected {intent, reason}`, `error {message}`. Qualquer outro
  tipo (ex.: cliente tentando enviar estado/posição) é recusado.
- **Modelo de controle:** turnos alternados por peça na mesma estrutura;
  jogador da vez move/gira/solta, o outro usa Congelar; reinício por
  qualquer um (GDD seção 13). O servidor valida vez e regra antes de aplicar
  a intenção na simulação.
- **Salas:** uma sala ativa por processo de servidor nesta prova. Código de
  5 caracteres gerado na criação (opção `--room-code=` fixa o código, útil
  em teste/LAN). Criação com sala ativa, código errado e sala cheia são
  recusados com erro legível. Slot de quem cai fica reservado para
  reconexão com o mesmo código enquanto o parceiro estiver na sala; se os
  dois saem, a sala reseta e o processo aceita uma nova.
- **Coordenadas:** espaço de design fixo 1280×720 no servidor e nos
  clientes, independente do viewport (headless/navegador/19,5:9).
- **WSS:** página HTTPS exige `wss://` com certificado válido (conteúdo
  misto bloqueia `ws://`). Nesta prova LAN usa-se página por HTTP local +
  `ws://IP-do-PC:8910`. TLS no servidor (`accept_stream` com
  `TLSOptions.server`) fica para quando houver hospedagem autorizada.

## Alternativas consideradas

- `WebSocketMultiplayerPeer` + RPC/`MultiplayerSynchronizer`: menos código
  de transporte, mas replicação de `RigidBody2D` por sincronizador não
  resolve interpolação/validação de turno e esconde o protocolo dos testes.
- Protocolo binário próprio: banda menor, mas JSON mediu ~19 KB/s por
  cliente nesta prova (relatório da Fase 2) — suficiente; otimizar só com
  medição que justifique.
- Múltiplas salas por processo com `World2D` separados: viável depois;
  nesta prova adicionaria risco à física sem responder à pergunta central.

## Consequências

- Escalar para 4 jogadores (Fase 3) exige: turnos/roles para 4, múltiplas
  salas ou processo por partida, e revalidar banda/CPU com 4 clientes.
- Sem autenticação: código da sala é a única credencial (adequado a LAN/
  prova; produção exige decisão própria antes de exposição pública).
- Limite anti-spam simples por peer e tamanho máximo de mensagem no
  servidor; cliente fora de regra recebe `rejected` e nada muda no estado.
