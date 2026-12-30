# ADR-0009 — Julgamento temporal de puzzles de reflexo (MP06): relógio do servidor com tolerância limitada

Data: 2026-12-30 · Status: **aceito e implementado** (versão
`0.6.2-puzzles-mp06`). Refina o ADR-0008 (protocolo multiplayer) para
o caso sensível de puzzle dependente de tempo de reação. Regras:
GDD §14.4; operação: `docs/MULTIPLAYER.md`; evidência:
`docs/evidencias/42-puzzle-mp06-reflexo.md`.

## Contexto

O MP06 Reflexo Arcano (especificação mestre de puzzles §4) pede
acertar uma zona com um marcador oscilante. Em rede, três riscos:
(1) cliente ditar o próprio tempo/resultado; (2) latência punir quem
jogou certo na própria tela; (3) compensação generosa premiar atraso
ou abrir fraude. A especificação exige: tolerância limitada validada
pelo servidor, sem confiar em timestamps do cliente; se a rede não
permitir julgamento justo, o tipo fica fora da seleção online.

## Decisão

1. **O marcador é função determinística do relógio monotônico da
   simulação/servidor** (onda triangular, período e centro de zona da
   definição/seed). O estado público traz posição/direção/período/
   zonas para o cliente extrapolar a renderização; extrapolação é só
   visual e nunca decide resultado.
2. **O cliente envia só a intenção** (`arm`/`strike`, envelope
   instance/revision/action_id existente). Nenhum campo do payload é
   lido: timestamp, posição ou resultado forjados são ignorados
   (provado em teste).
3. **O servidor julga pela hora de chegada** da intenção, subtraindo
   uma **tolerância fixa limitada** (`allowance_ms = 75` no nível
   fácil, teto de configuração 150): o erro de latência fica centrado
   — 0 ms de atraso erra −75 ms, 150 ms erra +75 ms, 300 ms erra
   +225 ms. Atraso além de 2× a tolerância volta a prejudicar; não há
   prêmio por atraso nem compensação ilimitada.
4. **Parâmetros fáceis generosos** tornam o critério objetivo
   alcançável: período de rede 3.600 ms (velocidade do marcador
   ≈0,00056 da barra/ms), zona aceitável ±0,17 e perfeita ±0,07 do
   centro. Mirar o centro continua **acerto** com 0, 150 e 300 ms de
   atraso artificial (teste automatizado); com os 150 ms de
   referência o resultado é perfeito. A cada acerto o período cai
   ×0,88 (velocidade sobe), mantendo a margem.
5. **Rodada armada explicitamente** (`arm` → marcador parte após
   500 ms de preparação, janela de 2 períodos): conjuração
   antecipada não consome tentativa; rodada sem conjuração consome
   uma; 9 tentativas para 3 acertos; prazo total do puzzle é do
   servidor (90 s). Qualquer jogador pode armar/conjurar; ações
   concorrentes são serializadas pelo envelope existente.
6. **Solo mais gentil que a rede** (período 4.200 ms, sem tolerância
   porque não há latência); **modo acessível solo** ("reduzir
   efeitos"): período 5.400 ms, zonas ±0,22/±0,10 e tentativas sem
   limite. Zonas se distinguem por glifo (◇/◆) e rótulo, nunca só
   por cor; sem flashes. Fechar o painel solo pausa a rodada sem
   consumir tentativa.

## Consequências

- O MP06 **entra na seleção multiplayer** (8 tipos): o teste de
  latência artificial mostrou justiça estrutural no nível fácil.
  Dificuldades futuras (período menor/zonas estreitas) precisam
  revalidar este critério antes de sortear online; se falharem,
  ficam solo declaradas.
- O relógio da sessão é injetado pelo `PuzzleRun`
  (`PuzzleSession.advance_time`), reutilizável por futuros puzzles
  temporais sem ler relógio do cliente.
- Latência real de LAN/Wi-Fi e sensação no iPhone XR seguem
  pendentes de playtest do proprietário (gate da Fase 4); os números
  acima são de teste automatizado com atraso simulado, não medição
  de aparelho real.
