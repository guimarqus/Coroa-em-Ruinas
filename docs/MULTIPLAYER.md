# Multiplayer — até 4 jogadores (Fase 3, Etapa C)

Status: **implementado e testado com clientes reais em rede local**
(2026-12-28, versão 0.5.0-fase3-mvp). Regras oficiais: `GDD.md` §13 e
§15. Medições: `RELATORIO_FASE_3.md` e `evidencias/28-testes-fase3-etapa-c.txt`.
Prova técnica de 2 jogadores foi a Fase 2 (`RELATORIO_FASE_2.md`,
ADR-0006); este documento descreve o estado atual.

## Como funciona

- **Servidor autoritativo headless** (mesma Godot, sem interface) roda a
  simulação física de cada sala em mundo físico isolado (SubViewport
  próprio). Início: `godot --headless --path game -- --server --port=8910`.
- **Salas por código de 5 caracteres, até 4 jogadores por sala, até 8
  salas simultâneas por processo** (limite de segurança; sala vazia
  encerra e o código deixa de valer). **Entrada rápida**: entra na sala
  em lobby com vaga mais cheia; se não houver, cria uma sala nova.
- **Lobby antes da partida**: cada jogador escolhe nome (até 16
  caracteres, sanitizado no servidor) e mago — **repetir mago é
  permitido**, cooldown é individual. Só o **anfitrião** escolhe a fase
  (entre as 3 da floresta) e começa a partida; se o anfitrião cai, o
  papel passa ao próximo conectado. Entrar com a partida em andamento
  coloca o jogador direto na arena e na rotação.
- **Turnos em rotação por peça** (J1→J2→J3→J4, pulando desconectados):
  quem está na vez move/gira/solta; fora da vez, cada um usa a
  **habilidade do próprio mago** com cooldown individual (Fogo/Gelo/
  Natureza/Arcano sincronizadas, com eventos visuais/sonoros replicados).
  Sozinho na sala, o jogador controla e também usa a habilidade.
  Qualquer conectado reinicia a mesma fase (trava anti-abuso de 5 s
  durante a partida; imediato na tela de resultado). Após vitória/
  derrota, o anfitrião decide próxima fase, jogar de novo ou voltar ao
  lobby. Pontuação/estrelas são compartilhadas; multiplayer não grava no
  save solo.
- **Puzzles em rede sem pausa injusta**: a 40% da altura o **servidor**
  sorteia um puzzle do catálogo elegível (bioma/dificuldade da fase/
  modo/jogadores conectados) por bolsa embaralhada sem repetição até
  esgotar (memória de runas ou minipuzzles MP01–MP19 — 20 tipos, ver
  GDD §14.4; cliente não influencia o sorteio; fallback declarado
  relaxa dificuldade → bioma → jogadores → memória, nunca trava).
  Dificuldade por fase: fase 1 fácil, fase 2 média, fase 3 difícil —
  exceto o MP06, sempre fácil em rede (médio/difícil reprovam o
  critério do ADR-0009 a 300 ms); painel/HUD mostram a dificuldade em
  texto e a reconexão preserva tipo/dificuldade/revisão da instância.
  Painel não modal, construção **não
  pausa**, qualquer jogador pode agir, prazo sincronizado do servidor
  (60–120 s por tipo) e recompensa compartilhada uma vez por partida.
  Segredos de puzzle (MP05) vivem só no servidor: o estado público
  traz palpite/histórico/contagens, nunca a combinação nem a seed.
  Puzzle temporal (MP06) é julgado só pelo relógio do servidor com
  tolerância fixa limitada de 75 ms (ADR-0009): o cliente envia só a
  intenção de conjurar, nenhum timestamp/posição do payload é lido,
  e mirar o centro continua acerto com até 300 ms de atraso em teste.
  Sigilos dos tipos MP08–MP19 (seed e solução; regra e alvo da
  rodada atual da intrusa; mapa fragmento→casa do grimório — a
  prévia dele é pública por desenho; trajetória prevista do MP17
  também é pública por desenho) também ficam só na
  simulação/servidor — teste varre o estado público. Protocolo
  inalterado nos lotes MP12–MP15 e MP16–MP19: só ações novas no
  mesmo envelope. A estabilidade de 1 s do MP16 difícil é julgada
  só pelo relógio do servidor (`advance_time`, ADR-0009; o cliente
  só reenvia a intenção `hold`): a resolução por passagem de tempo
  transiciona SOLVED no servidor e a recompensa idempotente é
  concedida no tick ou na ação seguinte. Recompensa nova
  do MP09, **Visão do futuro** (`reveal_next`): o servidor marca as 3
  próximas peças da fila como reveladas e o snapshot do HUD carrega
  essa janela para todos os clientes até as peças serem usadas, sem
  alterar a fila nem revelar além da janela.
  O cliente envia só a intenção `puzzle_action` (versão, instance_id,
  revision, action_id monotônico, ação e payload limitado); o servidor
  valida envelope/tipos/regras, serializa ações concorrentes, nunca
  aceita vitória/recompensa ditada e compacta o tabuleiro no snapshot
  por revisão. Puzzle entre fases cooperativo na tela de resultado
  (+500 pts de bônus da sala na próxima partida; opcional).
- **Clientes enviam só intenções** e exibem **snapshots de estado a
  20 Hz** (JSON sobre WebSocket; ações discretas replicam na hora,
  movimento do fantasma vai no snapshot periódico). Peças no cliente são
  réplicas visuais interpoladas, sem física local autoritativa. O
  servidor valida turno, mago, cooldown, fase, anfitrião, runa e rate
  limit (90 intenções/s por cliente, mensagem até 8 KB); intenção
  inválida ou tentativa de ditar estado recebe `rejected` com motivo
  legível, sem alterar nada.
- **Desconexão/reconexão**: slot, nome e mago ficam reservados enquanto
  houver alguém na sala; a vez pula o desconectado; reconectar exige o
  **mesmo código e o mesmo nome** e devolve o mesmo slot. Sala cheia com
  slot reservado só aceita o dono do slot.
- **Indicadores**: sala, fase, sua posição (J1–J4), vez, jogadores com
  nome/mago/conectado e RTT (ping a cada 0,5 s). Coordenadas
  autoritativas fixas 1280×720, independente do viewport.
- **Validação de tipos (P1-1, 2026-12-29)**: todo campo de mensagem
  recebida (tipo, nome, código, mago, fase, valor/coordenadas, runa,
  ping) é conferido por tipo antes de converter (`SafeConvert` em
  `game/common/`); tipo errado recebe `rejected`/`error` legível, sem
  alterar estado e sem `SCRIPT ERROR` no servidor. O cliente trata o
  snapshot do mesmo jeito. Strings numéricas legítimas ("5") seguem
  aceitas onde já eram.
- **Limites do servidor (P1-2, 2026-12-29)** — constantes em
  `net_session.gd`, comportamento LAN normal inalterado:
  - **Teto de 48 conexões simultâneas** por processo (8 salas × 4 = 32
    + margem); acima disso, erro legível e fechamento limpo.
  - **Timeouts**: peer que não entra em sala cai em **90 s**; sem
    nenhuma mensagem válida, **10 min no lobby** e **30 min em
    partida** (cliente legítimo pinga a cada 0,5 s).
  - **Rate-limit de todas as mensagens** (janela de 1 s por peer):
    intenções **90/s**, ping **10/s**, operações de sala/outras
    **10/s**, total **120/s**. Excedente é descartado (aviso 1× por
    janela fora das intenções); **200 descartes** acumulados
    desconectam o peer (flood persistente).
  - **Sala em lobby expira após 10 min** sem começar e sem atividade
    (criação/entrada/intenções de lobby renovam o relógio; voltar ao
    lobby reinicia): quem estava recebe erro, o código e os slots são
    liberados. Sala em partida não expira por esse relógio.
  - **Força bruta de código**: **4 erros livres** por peer (digitação),
    depois espera progressiva de **10 s dobrando até 120 s**; por IP,
    **30 erros em 10 min** bloqueiam novas tentativas por **60 s**.
    Entrada legítima/reconexão zera a conta do peer.

## Como jogar em LAN (resumo; passo a passo no README)

1. No PC, suba o servidor headless (porta 8910) e sirva a build Web por
   HTTP local (porta 8000).
2. Cada jogador abre `http://IP-do-PC:8000` no navegador (celular na
   mesma rede Wi-Fi, horizontal). No menu **Multiplayer (até 4)**,
   confira nome, mago e endereço `ws://IP-do-PC:8910`.
3. Um clica **Criar sala** (escolhe a fase) e passa o código; os outros
   digitam o código e clicam **Entrar com código** — ou todos usam
   **Entrada rápida** no mesmo servidor. No lobby, o anfitrião começa.

⚠️ **HTTP × HTTPS:** página servida por HTTPS bloqueia `ws://` (conteúdo
misto) e exige `wss://` com certificado válido — fora do escopo atual
(sem custo). O procedimento que funciona em LAN é página por **HTTP
local** + `ws://` para o IP do PC. Firewall do Windows pode pedir
permissão para a Godot/Python na rede privada — autorize só na rede local.

## Limitações declaradas

- Sem contas/login/autenticação: o código da sala é a única credencial —
  adequado a LAN, **não** à internet pública. Os limites acima (P1-2)
  fecham abuso básico, mas exposição fora da LAN continua exigindo
  WSS/autenticação/decisão de hospedagem. Sem hospedagem pública/
  paga, rankings online, Party Mode ou outros biomas (fases futuras).
- Snapshot JSON completo a 20 Hz (sem delta/compressão): medido
  ~1.980 B/snapshot e ~40,5 KB/s de entrada por cliente na suíte com 4
  jogadores — confortável em LAN; otimizar só se medição futura exigir.
- Queda do servidor encerra as partidas (sem persistência de sala).
- Latência de LAN/localhost não representa internet; rede degradada foi
  simulada com atraso artificial de +150 ms no cliente de teste.
- **Partida LAN real com pessoas e iPhone XR/Safari: pendentes do
  usuário** (procedimento no `RELATORIO_FASE_3.md`).

## Requisitos do produto completo [aprovado, fases futuras]

Salas privadas com código ✔, entrada rápida ✔, seleção de personagem ✔,
indicadores de conexão ✔, desconexão/reconexão ✔; pendentes: modos
competitivo, Party e Bênção do Rei, compatibilidade mobile×navegador
validada em aparelho real e, se houver exposição fora da LAN, WSS com
certificado + autenticação mínima + decisão de hospedagem com custo
medido (autorização do usuário antes de qualquer custo).
