# Plano de desenvolvimento — fases e gates (resumo operacional)

Fonte completa: `PROMPT_MESTRE_REVISADO.md` (seção 19). Este resumo não substitui o prompt; em divergência, vale o prompt aprovado. Regra de gate: fase só avança com critérios de aceitação evidenciados e aprovação do usuário nos gates principais. Se um gate falhar: iterar ou cortar escopo **da entrega**, nunca a visão final sem aprovação.

| Fase | Pergunta que responde | Entrega mínima | Gate (resumo) |
|---|---|---|---|
| **0 Planejamento e ambiente** | Conseguimos construir e exportar aqui? | Auditoria, Godot fixada, projeto, Git, build Web mínima, docs essenciais, direção de arte inicial | Relatório da Fase 0 aprovado pelo usuário |
| **1 Protótipo** | Empilhar com física é divertido? | 1 arena, 1 objetivo, Mago do Gelo/1 habilidade, madeira+pedra, mover/rotacionar/soltar, vitória/derrota, toque+desktop, Web | Playtest com pessoas de fora indica diversão e física justa; FPS medido em navegador |
| **2 Prova multiplayer** | A física sincroniza entre clientes reais? | 2 jogadores, servidor autoritativo WebSocket, salas simples, desktop×mobile, medições de rede/custo | Estado consistente sob latência real; desconexão tratada; custo por partida medido |
| **3 MVP** | O loop completo funciona ponta a ponta? | 3.1 menus/seleção/pontuação/save · 3.2 puzzles durante+entre · 3.3 quatro magos/1 habilidade · 3.4 multiplayer 4 jogadores · 3.5 integração e usabilidade | Jogador novo completa o loop sem ajuda; 4 clientes reais jogam |
| **4 Vertical slice** | Conseguimos qualidade final e a que custo? | Bioma 1 completo: 5 fases, Rei Cogumelo, arte/áudio/UI representativos, multiplayer, narrativa | Qualidade representativa aprovada; custo por fase/bioma medido |
| **5 Expansão da campanha** | A visão completa cabe? | Biomas 2→3→4→Fortaleza, um por vez com mini-gate, Espelho Vivo, Cavaleiro do Vazio, final | Cada bioma aprovado antes do próximo |
| **6 Modos e rejogabilidade** | O jogo sustenta retorno? | Competitivo, Party, Bênção do Rei, rankings, conquistas, cosméticos, desafios | Modos testados com jogadores reais |
| **7 Qualidade e lançamento** | Está pronto para publicar? | Testes, otimização, balanceamento, exportações finais, infraestrutura definitiva | Critérios de lançamento e custos aprovados |
| **8 Pós-lançamento** | Como evolui? | Correções, eventos, conteúdos, expansões | — |

## Estado em 2026-12-28

- Fase 0 executada e corrigida após auditoria independente (A01–A13); relatórios em `RELATORIO_FASE_0.md` e `RELATORIO_FASE_0_CORRIGIDO.md`; backlog detalhado em `BACKLOG.md`; **aguardando aprovação explícita para a Fase 1** (teste em navegador real no iPhone XR/Windows pendente do usuário).
- Nenhum gameplay implementado (por desenho). Próxima entrega após aprovação: protótipo da Fase 1.
