# Auditoria e plano de expansão do sistema de puzzles

Data: 2026-12-30  
Base auditada: branch `main`, HEAD `2ba6461` (`Etapa E: validacao final, fechamento da auditoria e versao 0.5.2-pos-auditoria`)  
Especificação: `COROA_EM_RUINAS_ESPECIFICACAO_PUZZLES.md`, versão 1.0, 2026-12-30

## 1. Escopo e estado do gate

Esta entrega registra a auditoria do sistema atual e um plano de execução. Não altera código de jogo, regras do GDD nem conteúdo de fase. A Fase 4 continua aguardando aprovação explícita: a especificação nova não substitui o gate definido em `AGENTS.md`, `GDD.md` e `RELATORIO_FASE_3.md`.

O pedido atual autoriza ler, auditar e planejar a expansão. A autorização para começar implementação de conteúdo da Fase 4 ainda é necessária. Até essa aprovação, este documento serve como plano revisável; nenhum pacote P1 ou fase física começa automaticamente.

## 2. Baseline do repositório

- `git status --short`: `.vs/` e `COROA_EM_RUINAS_ESPECIFICACAO_PUZZLES.md` aparecem como não rastreados. Foram preservados. O arquivo da especificação foi lido integralmente; não foi movido nem adicionado ao Git.
- Branch `main`; HEAD `2ba6461`.
- A árvore contém Godot 4.7.2-stable conforme `project.godot` e documentação de fase. A confirmação do executável neste ambiente não foi necessária para esta auditoria documental.
- As evidências já registradas na auditoria pós-Fase 3 indicam harness solo 95/95, suíte de rede Fase 3 8/8 em três execuções consecutivas, regressão de rede Fase 2 13/13 e medições de performance em ambiente de agente. Esses resultados são evidência histórica documentada, não uma nova execução nesta tarefa.
- Pendente do proprietário: gate da Fase 4 (iPhone XR/Safari real, LAN com pessoas e reconexão, playtest com cinco pessoas, navegador desktop de referência e D5/D9/D10). Não há validação física de mobile nem playtest alegados neste plano.

## 3. Inventário da implementação atual

| Área | Implementado e localizado | Limite atual observado |
|---|---|---|
| Definição | `game/puzzles/puzzle_definition.gd`: Resource com id, tipo, título, instrução, pista, sequência e pontos | Modelo específico para puzzles de sequência; não contém dificuldade, elegibilidade, suporte de modo, seed, tentativas, prazo, tutorial ou recompensa tipada |
| Lógica | `game/puzzles/puzzle_session.gd`: sessão pura de sequência, progresso, tentativa e solução | Só compara runas em ordem; não há interface comum de intenção/estado para famílias de regras diferentes |
| Catálogo | `game/puzzles/rune_catalog.gd`: seis glifos, nomes e cores | Registro de tipos e níveis fixos ainda restrito às runas |
| Conteúdo solo | `game/puzzles/data/durante_fase1.tres` a `durante_fase3.tres`, `entre_fase1.tres`, `entre_fase2.tres` | Memória e ordenação são variantes de uma mecânica, não o catálogo de 19 tipos proposto |
| UI | `game/ui/puzzle/rune_puzzle_panel.gd`: painel reutilizável para memória/ordem | Painel orientado a botões de runa; não comporta naturalmente grade, peças arrastáveis ou vários controles distintos |
| Integração solo | `game/stages/forest_arena/forest_arena.gd` coordena abertura, pausa, recompensa e resultado; `ArenaSimulation` contém regra/marco; `StageDefinition` aponta para Resources | Marco e ciclo de vida implementados para puzzle atual. Abrir painel cria nova `PuzzleSession`; ainda falta lifecycle/instance id geral e gerência anti-repetição |
| Multiplayer | `ArenaSimulation` + `NetSession` mantêm Runas Coletivas autoritativas; cliente envia intenção de runa; puzzle entre fases concede bônus da sala | Estado e protocolo são específicos de runa; sem ações genéricas, revisão/instance id, geração multiplayer ou contrato de segredos para os novos tipos |
| Recompensas e save | +300/recarrega habilidade em puzzle durante; +500 pendente uma vez em puzzle entre fases; bônus persistido no save solo | Recompensas adicionais não existem. A fórmula de pontuação e os +300/+500 devem permanecer inalterados até aprovação de balanceamento |
| Testes | `game/tests/test_runner.gd` cobre lógica, pausa/recompensa, bônus, progressão e regressão solo; `game/tests/run_net_tests.py` cobre rede com bots | Não há testes MP01–MP19, geradores, solver de níveis, estados/ações genéricos, performance de painel de puzzle expandido nem capturas desses puzzles |
| Performance | painel atual é oculto fora de uso; HUD existente usa cache; baseline histórica da Fase 3 registra draw calls e PCK por ambiente | Não há comparação de painel expandido aberto/fechado, memória, custo de abertura repetida ou tráfego de novos estados |

Não foram encontrados implementados MP01–MP19, PF01–PF10, eventos emergenciais novos, materiais novos ou combos elementais. Puzzles físicos futuros precisarão continuar usando a simulação autoritativa de arena, não virar minijogos em grade disfarçados.

## 4. Regras que o plano preserva

1. Preservar memória, ordenação, variantes coletivas, pontuação, save, pausa solo atual e comportamento sem pausa injusta da rede. Melhorias não apagam nem substituem esses caminhos.
2. A arquitetura atual já foi decomposta após auditoria: integrar puzzle pela simulação/serviço e por sinais/intenções, sem voltar a concentrar regra em `ForestArena` ou criar um painel monolítico de condicionais.
3. Regras lógicas ficam em sessões puras e testáveis sem cena. UI apresenta estado e envia intenções. Servidor decide estado e recompensa em rede; o cliente nunca envia vitória, recompensa ou estado arbitrário.
4. Catálogos e Resources são explícitos e carregados em tempo de edição. Nenhum path de script/Resource vem de rede ou save. Estado de execução fica na sessão, não em Resource compartilhado.
5. O mundo permanece 1280×720, stretch `canvas_items`/`keep`, Compatibility, Web sem threads, landscape e pt-BR. Painéis não cobrem controles essenciais nem confundem input de arena e puzzle.
6. Tempo proposto não vira deadline automaticamente. Solo deve oferecer tempo confortável ou opção sem limite quando aplicável; deadlines de rede são controlados pelo servidor e tratados com desconexão/reconexão justa.
7. Conteúdo futuro permanece dentro da visão aprovada; escopo pode ser fatiado, não reduzido. Nenhum custo, hospedagem pública ou nova dependência paga.

## 5. Decisões de produto ainda propostas

Os prêmios e durações da especificação são parâmetros iniciais, não decisões aprovadas. Antes de cada pacote, registrar no GDD apenas depois de aprovação ou playtest que sustente a regra.

| Proposta a validar | Tratamento no plano |
|---|---|
| Recompensa do MP01: recarga elemental ou estabilidade por cerca de 20 s | Escolher uma recompensa principal por definição e declarar duração, alvo e expiração; manter recarga existente como candidata até playtest |
| MP02: recuperar uma perda ou adicionar uma peça | Escolher uma por nível; limitar estoque/fila, sem ressuscitar corpo físico e sem alterar pontuação base |
| MP03: escolher a próxima peça | Exibir opções válidas e conservar contagem/seed da fila; não transformar em peça extra |
| Seleção automática e momento de entrada | Preservar o marco 40% já aprovado. Nova bolsa anti-repetição pode ser proposta/configurada sem mudar regra vigente até validação |
| Multiplayer de cada novo tipo | Não anunciar nem sortear como compatível até passar testes de autoridade, justiça, 1–4 participantes e reconexão |
| Catálogo de níveis e geração | Para primeiro incremento, priorizar níveis fixos com solução conhecida; ativar geradores só com validação determinística e fallback provados |

## 6. Plano por pacotes e gates internos

### Pacote 0 — Auditoria e decisão de entrada (este documento)

**Resultado:** inventário acima, matriz de lacunas e plano por incremento.  
**Aceitação:** estado Git registrado; especificação lida integralmente; decisões e dependências explícitas; nenhuma afirmação de teste novo.  
**Gate:** a auditoria não abre a Fase 4. A implementação de conteúdo fica suspensa até aprovação explícita do proprietário para o escopo/gate da Fase 4.

### Pacote 1 — Base modular, sem remover o caminho de runas

**Objetivo:** acomodar famílias de puzzle sem reescrever o painel atual nem o protocolo todo de uma vez.

1. Extrair contrato mínimo tipado para definição, sessão e ação: id/version, categoria, elegibilidade, modo, estado interno, projeção pública, status e recompensa configurada. Manter `PuzzleDefinition` e `PuzzleSession` compatíveis via adaptação ou migração pequena e explícita; decidir após comparar referências reais.
2. Introduzir registro pré-carregado por id e gerenciador de lifecycle (AVAILABLE/ACTIVE/SOLVED/REWARDED/FAILED/SKIPPED/CANCELLED), com idempotência e cancelamento no reinício/fim. Abrir/fechar UI não cria outra instância.
3. Criar adaptador de recompensa para aplicar o resultado validado exatamente uma vez. Não alterar fórmula existente, bônus de memória/ordenação, save nem consumo de bônus pendente.
4. Definir fronteira de rede para intenções discretas pequenas, revisão/instance id, limite de payload e estado público sem segredos. Provar um fluxo simples em harness local antes de expor um tipo novo.
5. Manter UI em componentes de apresentação compartilháveis e vistas específicas por interação (grade, seletor, barra), com acessibilidade de teclado/toque e captura de input.

**Aceitação/testes:** regressão completa de puzzles existentes solo e rede; lifecycle e cancelamento; duplicata de resultado; abrir/fechar repetido; rede rejeita estado arbitrário/ação atrasada; save e pontuação exatos; nenhum modo anunciado sem suporte. Export Web e comparação de performance tornam-se obrigatórios nos pacotes de conteúdo, não assumidos como aprovados por esse pacote.

### Pacote 2 — P1: três puzzles iniciais

Implementar e polir um por vez, cada um com nível fixo reproduzível e tutorial. A ordem Circuito → Balança → Encaixe é proposta pela dependência de UI/algoritmo crescente; fechar testes de um antes de iniciar o seguinte.

| Tipo | Recorte inicial proposto | Regras que devem passar | Recompensa/tempo |
|---|---|---|---|
| MP01 Circuito de Runas | Tabuleiro pequeno 3×3, um receptor, conectores rotativos; exemplo fixo com solução conhecida. BFS/DFS por conexões recíprocas | Vitória com solução conhecida e alternativa equivalente; saída sem contraparte não conduz; ciclo termina; origem/alvo inválido rejeitado; embaralhamento não começa resolvido | Selecionar uma recompensa mecânica da lista proposta; 20 s é expectativa, não deadline solo obrigatório |
| MP02 Balança dos Ancestrais | Um prato ajustável, alvo fixo, estoque limitado de madeira/pedra/cristal lógico | Conservação de estoque, composição alternativa correta, acima/abaixo do alvo, impossível rejeitado; peso lógico separado de massa física | Escolher entre recuperação de perda/+1 peça com teto; 15–30 s é janela de expectativa |
| MP03 Encaixe da Coroa | Máscara lógica pequena e três fragmentos; snap em grade, rotação e devolver à bandeja; nível fixo validado antes de gerador | Sem lacuna/sobreposição/fora da máscara; rotações; solução alternativa; reset/devolver; toque-a-toque equivalente ao drag | Escolha da próxima peça sem alterar tamanho da fila; grades maiores ficam para puzzle entre fases; 25–60 s é expectativa |

**Critério de qualidade comum:** objetivo compreensível sem documentação externa, primeira interação ensinada, solução aberta quando a regra permitir, feedback de erro/progresso/sucesso, recompensa real aplicada uma vez, skip/desistência sem bloquear campanha, visual coerente com floresta/pergaminho/runas e ícones/forma/nome além de cor. Não produzir arte final ou conteúdo de bioma futuro sem aprovação.

**Testes mínimos:** regras válidas/inválidas e limites; reset; solução conhecida; alternativas; 100 seeds por dificuldade para qualquer gerador introduzido; níveis fixos todos validados. Capturas reais de desktop e mobile paisagem, sucesso/falha, export Web; medições comparáveis arena vazia/estresse/puzzle aberto/fechado e ciclo repetido. Sem aparelho físico, marcar XR pendente e fornecer passos, nunca inferir FPS.

### Pacote 3 — Multiplayer para P1, em paralelo ao desenho dos tipos, integrado um tipo por vez

O contrato de rede começa no Pacote 1; compatibilidade não fica para o final. Antes de incluir um tipo no seletor da sala, implementar estado autoritativo, ações pequenas e validadas, revisão/idempotência, deadline de servidor quando houver, snapshot/eventos sem envio de grade a 20 Hz se não mudou, nenhum segredo no cliente, cleanup de sala, cancelamento de mensagens atrasadas e retomada de estado ao reconectar.

**Teste de aceitação acumulado:** 1/2/3/4 jogadores, sala independente, ações simultâneas e conflitos serializados, magos repetidos, mensagem inválida/replay/rate limit, timeout, reconexão no meio e após prêmio, host desconectado e atraso artificial de 150 ms. A recompensa usa transição idempotente por instância. Se uma mecânica não passar fairness ou depender de timing impreciso, permanece indisponível em rede; não mostrar botão falso.

### Pacote 4 — P2 (MP04–MP07)

Ordem incremental sugerida: MP04 Alquimia (catálogo determinístico), MP07 Espelhos (rastreio de estado/ciclo), MP05 Fechadura (segredo server-side quando rede), MP06 Reflexo por último por depender de julgamento temporal e acessibilidade. Um tipo por vez, aceitação individual antes do próximo. Para MP06, manter solo acessível; omitir da seleção multiplayer se latência de referência não permitir julgamento justo. Não converter tempo esperado em punição automática.

### Pacote 5 — Variedade MP08–MP19 em lotes de 3–4

Lotes são propostas para gerir risco, não cortes de visão. Ordem candidata por dependência: (MP08 Jardim, MP12 Simetria, MP10 Runas Amaldiçoadas); (MP09 Labirinto, MP18 Caminho do Cavaleiro, MP19 Ordenação Elemental); (MP11 Peça Intrusa, MP15 Grimório Rasgado, MP16 Forja); (MP13 Portais, MP14 Gravidade Perdida, MP17 Proteja o Cogumelo). Ajustar ordem por aprendizado e desempenho após playtest, mantendo todas as 12 mecânicas previstas. Cada puzzle deve ter gerador validado ou níveis curados com solução; backtracking/BFS limitado, sem loop ilimitado; lotes bloqueiam avanço até testes, capturas, export e documentação.

### Pacote 6 — Integração de catálogo, seleção e progressão

Adicionar elegibilidade explícita por fase/bioma, solo/co-op, mínimo/máximo de jogadores e dificuldade. Bolsa/histórico anti-repetição deve ser determinístico quando necessário, não depender de sorteio puro. Mostrar chamada ao lado da arena, abrir sob ação do jogador, preservar 40% como marco existente até aprovação de mudança. Lidar com pause/resume solo, painel não modal em rede, skip, fim/reinício, save/migração só se estado realmente persistir e recompensas pendentes consumidas uma vez.

**Aceitação:** nenhum tipo repetido injustamente na sequência curta; nenhuma sessão duplicada por fechar/reabrir; nenhuma recompensa tardia; campanha continua após skip/falha; a memória/ordem antiga continuam testadas.

### Pacote 7 — Puzzles físicos PF01–PF10 (escopo posterior, não liberado por este plano)

Só após P1/P2 e gate de conteúdo correspondente. Implementar um objetivo físico de cada vez como modo configurável de `StageDefinition`/simulação: PF01 Ponte, PF02 Transporte, PF03 Torre Invertida, PF04 Precisão, PF05 Cerco; depois PF06 Templo Inundado, PF07 Balança Física, PF08 Cristais Arcanos, PF09 Tempestade e PF10 Ruínas Vivas. Autoridade na simulação/servidor; aceitar soluções físicas alternativas válidas; testar colisão, carga, estabilidade, derrota/recomposição, desconexão e isolamento de sala. Não alterar as três fases atuais nem o kit dos magos sem decisão aprovada.

### Pacote 8 — Eventos, materiais, combos, coop exclusivo e chefes

Conteúdo da visão completa, após pacotes anteriores e autorização da fase correspondente. Introduzir um evento por vez, anunciado, contramedível e sem combinação inicial com evento/puzzle difícil. Materiais e habilidades expandidas ficam atrás de aprovação de escopo; os poderes atuais não mudam. Coop exclusivo não pode exigir voz nem magos únicos e precisa adaptar papel a 1–4 pessoas ou não ser elegível solo. Chefes vencidos por construção/resolução, sem migrar para combate convencional.

### Pacote 9 — Fechamento por entrega

Para cada tipo/pacote autorizado: harness automatizado, import/check-only e logs inteiros; testes de rede quando anunciado; capturas desktop/mobile paisagem; export Web e inspeção em browser disponível; medição comparável de draw calls/frame, tempo médio/p95, RAM, PCK, CPU e tráfego; revisão de licença/arte; atualização de GDD, arquitetura, TEST_PLAN, BACKLOG, CHANGELOG, MULTIPLAYER, PERFORMANCE e relatório da fase. Separar evidência sintética, navegador, aparelho e playtest. Apresentar pendências e parar no gate seguinte.

## 7. Riscos e mitigação

| Risco | Nível inicial | Mitigação/gatilho |
|---|---|---|
| Tentar generalizar a arquitetura antes de conhecer ações dos tipos | P1 | Contrato mínimo, preservar implementações atuais e validar em MP01 antes de ampliar |
| Puzzle multiplayer revelar segredo ou aceitar estado do cliente | P0 | Autoridade do servidor, projeção pública separada, testes de payload e reconexão antes de anunciar compatibilidade |
| Conteúdo opcional pausar a construção cooperativa | P1 | Painel não modal em rede; só o puzzle pode ter deadline compartilhado conforme regra aprovada |
| Gerador insolúvel, resolvido por padrão ou caro | P1 | Solução conhecida/solver limitado, 100 seeds por dificuldade, fallback fixo e limite de tentativas |
| Recompensas alterarem score, fila ou save silenciosamente | P1 | Reward adapter idempotente, tetos e teste de valores exatos; qualquer semântica nova é decisão de produto |
| Regressão de Safari/mobile por UI, efeitos ou draw calls | P1 | Controles grandes, Compatibility, cache e atualização por mudança; comparar arena fechada/aberta; XR físico continua gate |
| Variabilidade temporal tornar reflexo injusto em rede | P1 | Servidor julga tempo com protocolo explícito; se não houver justiça medida, não anunciar esse tipo em rede |
| Conteúdo novo contaminar o monólito ou snapshots completos crescerem sem controle | P2 | Manter regras em sessões/simulação; evento incremental, medir tráfego, enviar estado apenas quando necessário |
| Silhuetas/ícones dependentes só de cor ou glifos sem cobertura | P2 | Forma, ícone e nome, fontes licenciadas já embutidas ou SVG próprio e revisão em captura |

## 8. Evidências e definição de pronto

Plano não equivale a implementação nem validação. Um pacote só será declarado concluído quando houver código funcional, regras testadas, integração e recompensa real, níveis reproduzíveis, evidências visuais, medidas comparáveis, docs atualizados e limitações explicitadas. Para multiplayer, também requer validação autoritativa e reconexão. Para gate de fase, requer as validações do proprietário previstas no projeto. O relatório final classificará cada item como implementado, testado, validado, parcial, pendente ou bloqueado e identificará o tipo de evidência.

## 9. Próximo passo

Revisar este plano e aprovar explicitamente o gate/escopo de implementação da Fase 4 quando as pendências do gate atual forem resolvidas. A primeira implementação autorizada deve ser o Pacote 1, seguida por MP01, MP02 e MP03 em incrementos separados. Até então, não iniciar conteúdo da Fase 4 nem os pacotes P1.
