# ADR-0003 — Servidor de teste sem custo (D5)

Data: 2026-12-28 · Status: **proposto, aguardando confirmação do usuário** (correção do gate da Fase 0, achado A04)

## Contexto

A prova multiplayer (Fase 2) precisa de um servidor autoritativo headless acessível a dois clientes reais. O usuário proibiu qualquer custo (VPS, nuvem, serviço pago) sem autorização prévia.

## Decisão proposta

- Fase 2 roda **local/LAN**: servidor Godot headless na máquina do agente e/ou no Windows do usuário, clientes na mesma rede (desktop + iPhone XR/Safari).
- Nenhuma hospedagem externa é contratada. Teste remoto (internet) só depois de medições locais e com autorização explícita, com custo por partida estimado a partir de CPU/memória/banda medidos.
- Servidor de gameplay **não** é necessário na Fase 1 (protótipo solo).

## Consequências

- Latência de LAN não representa internet; registrar essa limitação e simular rede degradada nos testes.
- A decisão de infraestrutura definitiva fica para a Fase 7, com números reais.
- Plano B se LAN não for possível entre os aparelhos: dois clientes no mesmo computador + um no celular via rede local do usuário, documentando o que foi simulado.
