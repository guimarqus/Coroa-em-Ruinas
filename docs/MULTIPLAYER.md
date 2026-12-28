# Multiplayer — implementado na Fase 2 (prova técnica, 2 jogadores)

Status: **implementado e testado com clientes reais em rede local**
(2026-12-28). Relatório e medições: `RELATORIO_FASE_2.md`. Decisões:
`adr/ADR-0002-multiplayer.md` (estratégia) e
`adr/ADR-0006-protocolo-multiplayer-fase2.md` (protocolo). Regras de jogo:
`GDD.md` seção 13.

## Como funciona

- **Servidor autoritativo headless** (mesma Godot, sem interface) roda a
  simulação física da arena da floresta. Início:
  `godot --headless --path game -- --server --port=8910`
  (opcional `--room-code=ABCDE` fixa o código da sala).
- **Clientes enviam só intenções** (mover/girar/soltar/congelar/reiniciar)
  e exibem **snapshots de estado a 20 Hz** (mais um imediato após intenção
  aceita), com sequência e timestamp do servidor. Peças no cliente são
  réplicas visuais interpoladas, sem física local autoritativa; fantasma,
  HUD, vez e feixe de Congelar vêm do snapshot.
- **Transporte:** WebSocket (`WebSocketPeer`; servidor via
  `TCPServer` + `accept_stream`), mensagens JSON em texto. Nada de
  ENet/UDP (não funciona no navegador).
- **Sala por código:** um jogador cria (código de 5 caracteres), o outro
  entra com o código. **Uma sala ativa por processo de servidor** nesta
  prova: criação com sala ativa, código errado e sala cheia são recusados
  com erro legível; quando os dois saem, a sala reseta.
- **Turnos alternados por peça** na mesma estrutura: jogador da vez
  move/gira/solta; o outro usa Congelar; qualquer um reinicia. O servidor
  valida a vez — intenção fora de turno/fora de regra ou tentativa de
  ditar estado recebe `rejected` e não altera nada (testado).
- **Desconexão/reconexão:** se o jogador da vez cai, a vez transfere e a
  partida continua; o slot fica reservado e ele reconecta com o mesmo
  código enquanto o parceiro estiver na sala (testado). Indicadores na
  arena: sala, seu jogador, vez, conectados e RTT.
- **Ping/RTT** medido no cliente a cada 0,5 s (`ping`/`pong` do protocolo).
- **Coordenadas** autoritativas fixas do espaço de design 1280×720,
  independente do viewport de servidor/cliente.

## Como jogar em LAN (resumo; passo a passo no README)

1. No PC, suba o servidor headless (porta 8910) e sirva a build Web por
   HTTP local (porta 8000).
2. Cada jogador abre `http://IP-do-PC:8000` no navegador (celular na mesma
   rede Wi-Fi, horizontal). No menu, confira o endereço do servidor
   `ws://IP-do-PC:8910`.
3. Um clica **Criar sala** e passa o código; o outro digita o código e
   clica **Entrar com código**.

⚠️ **HTTP × HTTPS:** se a página for servida por HTTPS, o navegador bloqueia
`ws://` (conteúdo misto) e exige `wss://` com certificado válido — fora
desta prova (sem custo). O procedimento que funciona em LAN é página por
**HTTP local** + `ws://` para o IP do PC. Firewall do Windows pode pedir
permissão para a Godot/Python na rede privada — autorize só na rede local.

## Limitações desta prova (declaradas)

- 2 jogadores, 1 sala por processo, sem contas/login/autenticação (o código
  é a única credencial — adequado a LAN, não a internet pública).
- Sem hospedagem pública/paga; servidor local/LAN (D5). Latência de LAN não
  representa internet; rede degradada foi simulada com atraso artificial
  configurável no cliente (`--latency-ms=`).
- Sem 4 jogadores, puzzles em rede, campanha, rankings ou seleção de mago.
- Snapshot JSON completo a 20 Hz (sem delta/compressão): banda medida no
  relatório; otimizar só se a medição de 4 jogadores exigir.

## O que muda para escalar a 4 jogadores (Fase 3)

1. Turnos/roles para 4 (quem controla, quem usa habilidade) e HUD de vez.
2. Múltiplas salas por processo (mundos físicos separados) ou processo por
   partida, com medição de CPU/memória/banda por sala.
3. Reconexão mais robusta (janela de tempo; queda do servidor não tem
   retomada sem persistência) e tratamento de jogador ausente prolongado.
4. Se houver exposição fora da LAN: WSS com certificado, autenticação
   mínima, limites por IP e decisão de hospedagem com custo medido
   (autorização do usuário antes de qualquer custo).
5. Revalidar consistência/latência com 4 clientes reais, incluindo
   navegador mobile físico (iPhone XR/Safari).

## Requisitos do produto completo [aprovado, fases futuras]

Até 4 jogadores; salas privadas com código de convite; entrada rápida;
seleção de personagem; indicadores de conexão; desconexão/reconexão;
compatibilidade mobile×navegador; modos coop, competitivo, Party e Bênção
do Rei.
