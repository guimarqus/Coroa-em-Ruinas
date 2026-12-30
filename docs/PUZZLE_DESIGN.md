# Design de puzzles — especificação proporcional (pré-MVP)

Regras oficiais: `GDD.md` (seções 6 e 14.4). Puzzles são um dos três pilares e **não** são minijogos desconectados: a solução altera a construção. Implementados na Etapa B da Fase 3 (solo): memória de runas durante a fase (recompensa ligada à construção) e ordem da floresta entre fases (bônus de pontuação), em arquitetura modular (`PuzzleDefinition` em Resource + `PuzzleSession` + painel reutilizável). Em multiplayer, o momento sincronizado é decisão da Etapa C — nunca pausa injusta.

**Expansão 2026-12-30** (especificação mestre `COROA_EM_RUINAS_ESPECIFICACAO_PUZZLES.md`): base modular autoritativa (`PuzzleRegistry`/`PuzzleRun`), seleção anti-repetição (20 tipos) e minipuzzles MP01 Circuito, MP02 Balança, MP03 Encaixe, MP04 Alquimia, MP07 Espelhos, MP05 Fechadura, MP06 Reflexo (julgamento temporal do servidor com tolerância limitada, ADR-0009), MP08 Jardim Encantado (consumo = demandas das plantas + canais abertos com água, estoque limitado; recarga), MP09 Labirinto Arcano (BFS posição+inventário, parede não consome; recompensa Visão do futuro — 3 próximas peças no HUD), MP10 Runas Amaldiçoadas (lights-out selecionar-confirmar com prévia da cruz; +300) e MP11 Peça Intrusa (5 famílias de regras, erro explica e avança a rodada; +300), MP12 Coroa Simétrica (espelho 4×4 com eixo sorteado; escolha da próxima peça), MP13 Portal das Sombras (pares sem cruzar, toque/arraste/teclado; +300), MP14 Gravidade Perdida (deslize até pedra/borda, saída é parada, poço volta ao início; +300) e MP15 Grimório Rasgado (bandeja+grade+prévia, marcas de borda, equivalentes intercambiáveis; +300), MP16 Forja Ancestral (3 indicadores na faixa; acoplamento/limite/estabilidade de 1 s pelo relógio do servidor por parâmetros; +300 — sem reforço temporário no jogo), MP17 Proteja o Cogumelo (barreiras com rotação, montar+confirmar simulação determinística, repetir sem custo; +300 — sem escudo no jogo), MP18 Caminho do Cavaleiro (todas as casas uma vez, chegada por último, desfazer livre; escolha da próxima peça) e MP19 Ordenação Elemental (topo sobre topo igual ou vazio, embaralhamento reversível; +300) integrados ao marco de 40% (solo pausa sem limite; rede não modal com prazo do servidor e recompensa idempotente). Matriz especificação × implementação, desvios corrigidos e próximo pacote (dificuldade por fase/catálogo elegível: filtro bioma/dificuldade/modo e bolsa embaralhada): `docs/PLANO_EXPANSAO_PUZZLES.md` §0; evidências `docs/evidencias/40-puzzles-expansao-p1-p2.md`, `41-puzzle-mp05-fechadura.md`, `42-puzzle-mp06-reflexo.md` e `43-puzzles-mp08-mp11.md`, `44-puzzles-mp12-mp15.md` e `45-puzzles-mp16-mp19.md`. Puzzles físicos PF01–PF10 aguardam o gate da Fase 4.

## Puzzles durante as fases [aprovado]

- Desafios rápidos integrados à construção, duração alvo de **10–45 s** conforme dificuldade.
- Tipos candidatos: memorizar sequência de símbolos, completar padrão, enigma visual, conectar circuito mágico, equilibrar objeto, identificar a peça correta, organizar runas, descobrir caminho, reproduzir combinação, achar o elemento diferente.
- **Recompensas ligadas à construção:** estabilizar/reforçar estrutura, peça especial, recuperar energia mágica, ativar mecanismo/plataforma, proteção contra evento ambiental, vantagem temporária, desbloquear habilidade.
- **Ritmo:** não interromper o jogador o tempo todo. Solo pode desacelerar/pausar a construção em momentos definidos; multiplayer usa momentos sincronizados ou objetivos paralelos — **nunca pausa injusta** para os demais.
- Temática por bioma (floresta: memória/cor/símbolos naturais; cidade subterrânea: circuitos/engrenagens/lógica; deserto: sequência/orientação/símbolos/labirintos; cidadela: equilíbrio/peso/espaço/cristais).

## Puzzles entre as fases [aprovado]

Desafios independentes de raciocínio/exploração que desbloqueiam caminhos alternativos, cosméticos, fragmentos de história, recursos mágicos, fases secretas ou benefício na fase seguinte. Dificuldade progressiva e relação temática com o bioma.

## Arquitetura modular [planejado]

- Cada tipo de puzzle é um módulo com contrato comum: entrada (dificuldade, tema, tempo alvo), estado, resolução (sucesso/falha/tempo esgotado) e recompensa aplicada à simulação por interface explícita — puzzle não manipula física diretamente.
- Definições em Resources tipados; geração de instâncias reproduzível (seed registrada) para teste e para sincronização futura no servidor autoritativo.
- Acessibilidade: informação nunca só por cor; tempo ajustável nas opções; alternativa de dificuldade sem bloquear progressão cooperativa.

## Validação [planejado]

Playtest específico no MVP: o puzzle aumenta a tensão/diversão ou só interrompe? Medir tempo real de resolução, taxa de sucesso por dificuldade e efeito percebido na construção. Ajustar duração/frequência com dados, não com opinião.
