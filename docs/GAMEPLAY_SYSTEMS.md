# Sistemas de gameplay — especificação proporcional (pré-Fase 1)

Fonte oficial das regras: `GDD.md` (seções 2–6). Este documento especifica o suficiente para a Fase 1 começar sem ambiguidade, sem implementar nada agora. Valores numéricos são **[hipótese]** até medição em protótipo/playtest.

## Núcleo: construir com física [aprovado]

- Peças geométricas originais aparecem em sequência; o jogador **move, rotaciona e solta**. Após solta, a peça é corpo físico (gravidade, colisão, atrito, peso por material).
- Estruturas podem tombar, deslizar, oscilar ou desmoronar conforme as decisões do jogador. A física deve ser previsível para planejar e caótica para rir; falhas numéricas não podem derrubar construções estáveis injustamente (ajustar sleep, margens de colisão e atrito no protótipo e registrar os valores usados).
- Entrada separada da simulação: desktop (teclado/mouse) e toque produzem **intenções** (mover/rotacionar/soltar/habilidade); a simulação decide o estado. Solo roda local; na Fase 2 o servidor autoritativo recebe as mesmas intenções.

## Objetivo, vitória e derrota do protótipo (Fase 1)

- **Arena:** uma clareira da Floresta dos Cogumelos Rebeldes, base firme, linha de altura marcada por runa flutuante.
- **Vitória [hipótese]:** a peça mais alta (ou a runa sustentada) acima da linha de altura com a estrutura **estável por 3 s contínuos**. "Estável" precisa de critério reproduzível definido antes de codificar: velocidade linear/angular dos corpos relevantes abaixo de tolerância registrada, sem peça caindo da arena nesse intervalo.
- **Derrota [a especificar no início da Fase 1, opções registradas]:** esgotar o número de peças da tentativa sem atingir a altura; ou estrutura colapsar abaixo de um piso mínimo após X peças; ou tempo limite da tentativa. A derrota deve ser detectável, explicada em uma frase e seguida de **reinício imediato** (um toque/clique).
- **Geração de peças:** sequência definida por regras/Resource (não sorteio opaco na primeira versão), para playtest comparável entre jogadores. Próxima peça sempre visível no HUD.

## Materiais do protótipo: madeira e pedra

Propriedades via **Resources tipados** (definição somente-leitura; estado por instância fora do Resource):

| Material | Leitura visual | Propriedade dominante [hipótese de ajuste] |
|---|---|---|
| Madeira | Veios e pregos | Leve e equilibrada; atrito médio |
| Pedra | Rachaduras e musgo | Pesada e resistente; atrito maior, derruba o que estiver embaixo se mal apoiada |

Demais materiais da visão completa (gelo, metal, cristal, cogumelo, raízes, arcano) entram com os biomas — ver `GDD.md` seção 4 e `ART_DIRECTION.md`.

## Habilidade do protótipo: Mago do Gelo

- **Efeito [hipótese]:** congelar/estabilizar temporariamente um bloco (ou pequeno grupo) já solto, reduzindo movimento e ajudando a segurar a estrutura.
- **Cooldown e contrapartida [hipótese]:** duração curta, cooldown visível no HUD com ícone; o gelo derrete (efeito expira) e o bloco congelado fica mais escorregadio para peças colocadas sobre ele — usar cedo demais ou no lugar errado cobra preço.
- Limites a definir antes de codificar: alvo válido (só peças soltas?), alcance, se pode mirar durante a queda, feedback visual/sonoro de início/fim e o que acontece se a estrutura cair durante o efeito.
- Os outros três magos e suas habilidades são visão aprovada para o MVP (Fase 3.3), não para o protótipo.

## Estados e feedback

Estados de peça (congelado, reforçado, instável) comunicados por **overlay + ícone + forma**, nunca só por cor. HUD mínimo: próxima peça, objetivo/altura, indicador de estabilidade, cooldown com ícone, reinício. Nada cobrindo a arena; áreas seguras e alvos de toque grandes no iPhone XR (19,5:9) e em 16:9/4:3.

## Pontuação e eventos [planejado, fora do protótipo]

Pontuação por altura/estabilidade/tempo/combos, eventos ambientais e recordes entram do MVP em diante, com fórmula registrada no GDD quando existirem. O protótipo mede diversão, não pontos.
