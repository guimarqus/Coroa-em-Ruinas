# ADR-0002 — Multiplayer: WebSocket + servidor autoritativo headless

Data: 2026-12-28 · Status: **aceito como estratégia, sujeito à validação da Fase 2**

## Contexto

Multiplayer online até 4 jogadores é requisito do produto completo e do primeiro lançamento, incluindo navegador mobile. A física 2D da Godot não é determinística entre clientes; replicar comandos não garante o mesmo estado.

## Decisão

- **Autoridade:** servidor autoritativo headless (Godot sem interface) roda a simulação e decide o estado; clientes enviam intenções e exibem estado replicado com interpolação.
- **Transporte inicial:** WebSocket, por funcionar em navegadores (ENet/UDP puro não funciona na Web).
- **Entrega incremental:** núcleo solo (Fase 1) → prova com 2 jogadores e medições (Fase 2) → 4 jogadores no MVP (Fase 3.4) → modos completos (Fase 6).
- **Custos:** provas locais/gratuitas; nenhuma contratação sem autorização; infraestrutura definitiva só com custo por partida medido.

## Alternativas consideradas

- P2P/host de um jogador: mais barato, mas autoridade fraca, trapaça fácil e problemas de NAT/browser.
- Física determinística própria: controle total, custo de desenvolvimento alto demais para o estágio.
- Serviços multiplayer prontos: possíveis no futuro; exigem avaliação de custo/licença e não foram testados pelas skills auditadas.

## Consequências

- Simulação separada da apresentação desde o protótipo.
- A Fase 2 pode refinar transporte/replicação com base em medições; mudança de estratégia relevante exige ADR novo e aprovação do usuário.
