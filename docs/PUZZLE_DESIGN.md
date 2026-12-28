# Design de puzzles — especificação proporcional (pré-MVP)

Regras oficiais: `GDD.md` (seções 6 e 14.4). Puzzles são um dos três pilares e **não** são minijogos desconectados: a solução altera a construção. Implementados na Etapa B da Fase 3 (solo): memória de runas durante a fase (recompensa ligada à construção) e ordem da floresta entre fases (bônus de pontuação), em arquitetura modular (`PuzzleDefinition` em Resource + `PuzzleSession` + painel reutilizável). Em multiplayer, o momento sincronizado é decisão da Etapa C — nunca pausa injusta.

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
