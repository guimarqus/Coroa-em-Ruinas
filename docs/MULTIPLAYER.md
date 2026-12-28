# Multiplayer — estratégia e plano da Fase 2

Status: **estratégia aprovada, nada implementado ainda.** A prova técnica é a Fase 2, após o protótipo validar o núcleo solo. Decisão registrada em `adr/ADR-0002-multiplayer.md`.

## Por que servidor autoritativo

A física 2D da Godot não é determinística entre clientes: rodar a mesma simulação em cada aparelho diverge. Reproduzir comandos localmente **não** garante sincronização. Portanto:

- **Servidor autoritativo headless** (Godot sem interface) roda a simulação e é dono do estado da partida.
- **Clientes enviam intenções** (mover, rotacionar, soltar, usar habilidade, resolver puzzle) com carimbo de tempo/sequência.
- **Servidor valida e replica estado** (peças, pontuações, eventos); clientes interpolam para exibição suave.
- Transporte inicial: **WebSocket** (funciona em navegador mobile/desktop; ENet/UDP puro não funciona na Web). Sujeito à validação da Fase 2.

## Requisitos do produto completo [aprovado]

Até 4 jogadores; salas privadas com código de convite; entrada rápida; seleção de personagem; indicadores de conexão; tratamento de desconexão e reconexão quando tecnicamente possível; compatibilidade mobile×navegador; modos coop, competitivo, Party e Bênção do Rei.

## Plano da Fase 2 (prova técnica, 2 jogadores)

1. Servidor headless rodando a arena do protótipo com poucas peças.
2. Cliente enviando intenções e exibindo estado replicado com interpolação.
3. Sala simples por código; indicadores de conexão; desconexão sem travar a partida.
4. Sessões reais: desktop×desktop, desktop×navegador mobile, mobile×mobile (dispositivos físicos, quando disponíveis; declarar o que foi simulado).
5. Medições obrigatórias: latência (RTT), atraso de entrada percebido, divergência de estado, banda, CPU/memória do servidor, nº de objetos físicos, estimativa de custo por partida.
6. Teste de rede degradada e de trapaça simples no cliente (cliente não pode ditar estado).
7. Relatório com evidências e lista do que muda para escalar a 4 jogadores; gate com o usuário.

Não considerar multiplayer "funcional" só porque dois clientes conectaram: validar consistência, jogabilidade, desconexões e sincronização da física.

## Custos e hospedagem

Provas em ambiente local/gratuito. **Nenhuma contratação sem autorização.** Estimativa de infraestrutura só com medições reais da Fase 2; decisão de produção na Fase 7.
