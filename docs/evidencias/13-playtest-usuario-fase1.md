# Evidência 13 — Playtest do usuário na Fase 1 (1 jogador)

Data: 2026-12-28 · Tipo: **playtest com 1 pessoa (o próprio usuário)**, relatado
diretamente ao agente. Não substitui o playtest com 5 pessoas, que continua
pendente como critério do gate.

## Relato literal do usuário

> "A física tá muito boa, mas esteticamente está ruim. Quero que melhore isso e
> parta para fase 2"

## Leitura registrada

- **Física aprovada** pelo usuário após jogar o protótipo da Fase 1
  (empilhamento, tombo e assentamento das peças considerados "muito bons").
- **Estética reprovada**: o visual placeholder por formas chapadas
  (`docs/art/fase1-gameplay.png`) não atingiu a identidade pretendida.
- **Aprovação para a Fase 2 condicionada à melhoria estética**: o usuário
  autorizou partir para a Fase 2 (prova multiplayer) após a iteração visual
  desta entrega (ENTREGA A), sem alterar física, regras ou controles.
- Pendências que este playtest **não** resolve: playtest com 5 pessoas de fora
  (metas de compreensão/conclusão), FPS e legibilidade no iPhone XR/Safari com
  medição registrada, versão do iOS, navegador desktop de referência e
  confirmação de D5/D9/D10 e da direção de arte definitiva.

## Resposta a esta evidência

Iteração estética completa (fundo, pedestal, peças, mago, runa/feixe/impactos,
HUD e menu) desenhada proceduralmente em código, mantendo parâmetros de
física, fila de peças, habilidade (6 s/12 s/escorregadio), controles e API de
teste intactos. Screenshot resultante: `docs/art/fase1-gameplay-v2.png`
(1280×720, Xvfb) e `docs/art/menu-v2.png`. Detalhes e testes na seção
"Iteração estética pós-playtest" de `docs/RELATORIO_FASE_1.md`.
