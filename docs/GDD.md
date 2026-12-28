# GDD — Coroa em Ruínas (fonte oficial das regras)

Versão: Fase 0, 2026-12-28. Derivado do `PROMPT_MESTRE_REVISADO.md` aprovado. Marcação: **[aprovado]** requisito confirmado pelo usuário · **[hipótese]** a validar em protótipo/playtest · **[planejado]** visão futura ainda não implementada. Nada neste documento está implementado além da tela inicial placeholder da Fase 0.

## 1. Visão [aprovado]

Puzzle de construção com física + aventura fantástica + party game. Quatro magos aprendizes recuperam os fragmentos da Coroa Rúnica roubada pelo Cavaleiro do Vazio. Plataforma prioritária: navegador mobile, sem instalação. Partidas rápidas de iniciar, objetivos óbvios, caos engraçado entre amigos. Identidade visual original, cartunesca e medieval — inspiração conceitual na diversão de jogos de construção com física, sem copiar nenhum jogo existente.

## 2. Os três pilares [aprovado]

1. **Construção com física** — peças geométricas originais são movidas, rotacionadas, posicionadas e soltas; gravidade, peso, atrito e equilíbrio decidem se a estrutura fica de pé, oscila, desliza ou desmorona.
2. **Puzzles de raciocínio** — integrados à construção, nunca minijogos desconectados: resolver estabiliza, reforça, devolve energia, ativa mecanismos ou concede peças especiais.
3. **Habilidades mágicas** — cada mago altera a física/estratégia de um jeito próprio, com cooldown e contrapartida.

A identidade do jogo nasce da união: habilidade manual + raciocínio + criatividade + física + interação social.

## 3. Núcleo de gameplay [aprovado; números são hipóteses]

- Peças aparecem em sequência; o jogador move, rotaciona e solta. Após solta, a peça é corpo físico.
- Objetivos por fase, combináveis: alcançar altura, construir ponte, sustentar a runa, proteger objeto, caber em espaço limitado, resistir a evento ambiental, transportar energia, ativar mecanismo, superar desafio de chefe.
- Vitória/derrota mensuráveis por fase (ex.: runa acima da linha de altura, estrutura estável por X segundos — X definido por fase e testado). **[hipótese: X inicial 3 s no protótipo]**
- Pontuação por altura/estabilidade/tempo/combos; recordes pessoais. **[planejado: fórmula no MVP]**
- A física deve ser previsível o bastante para planejar e caótica o bastante para rir; falhas numéricas não podem derrubar construções estáveis injustamente (sleep, margens e atrito ajustados no protótipo).

## 4. Materiais [aprovado; propriedades via Resources]

| Material | Propriedade dominante |
|---|---|
| Madeira | Leve e equilibrada |
| Pedra | Pesada e resistente |
| Gelo | Baixo atrito |
| Metal | Pesado e estável |
| Cristal | Frágil, magneticamente mágico |
| Cogumelo | Elástico |
| Raízes | Flexíveis, reforçam estruturas |
| Arcano | Propriedades mágicas especiais por fase |

Protótipo usa só madeira e pedra. Os demais entram com os biomas.

## 5. Os quatro magos [aprovado]

Controles fundamentais idênticos; habilidade exclusiva muda a estratégia. Nenhum é obrigatoriamente superior.

| Mago | Cor/personalidade | Habilidades | Contrapartida típica [hipótese] |
|---|---|---|---|
| Fogo | Vermelho; impaciente, explosivo, competitivo | Destruir obstáculos, explosões controladas, impulsionar peças, mecanismos térmicos | Explosão também desestabiliza a própria estrutura |
| Gelo | Azul; calculista, reservado, estratégico | Congelar elementos móveis, estabilizar blocos, reduzir efeitos ambientais, suportes temporários de gelo | Suporte derrete; congelar tem duração curta |
| Natureza | Verde; caótica, criativa, imprevisível | Raízes entre peças, reforçar estrutura, plataformas vegetais temporárias, manipular natureza | Raízes têm alcance e duração limitados |
| Arcano | Roxo; arrogante, rápido, engraçado | Teletransportar peças sob condições, energia arcana, mecanismos à distância, alterar gravidade temporariamente | Condições restritas e cooldown longo |

Mago do protótipo: **Gelo** (estabilizar ajuda a julgar a física). MVP: 1 habilidade funcional por mago.

## 6. Puzzles [aprovado]

- **Durante as fases:** desafios rápidos de ~10–45 s (memória de símbolos, padrões, circuitos mágicos, equilíbrio, peça correta, runas, caminhos, combinações). Recompensas ligadas à construção. Não interromper o jogador o tempo todo; em multiplayer, momentos sincronizados ou objetivos paralelos — nunca pausa injusta para os outros.
- **Entre as fases:** desafios independentes que desbloqueiam caminhos alternativos, cosméticos, fragmentos de história, recursos, fases secretas ou vantagem na fase seguinte.
- Arquitetura modular para novos tipos; temática por bioma; dificuldade progressiva.
- MVP: 1 puzzle durante + 1 entre fases, integrados à construção.

## 7. Campanha [aprovado; planejado]

Quatro biomas + região final, cada um com identidade visual, mecânicas, materiais, eventos, puzzles, NPCs e chefe guardião de uma runa. Chefes são vencidos construindo/resolvendo, não em combate convencional.

1. **Floresta dos Cogumelos Rebeldes** — blocos elásticos, raízes, plataformas naturais; puzzles de memória/cor/símbolos; chefe **Rei Cogumelo** (vibrações + enigmas que desativam defesas).
2. **Cidade Subterrânea dos Ferreiros Anões** — plataformas móveis, metal pesado, mecanismos, calor; puzzles de circuitos/engrenagens/lógica; chefe **General Anti-Magia** (armadura que neutraliza feitiços).
3. **Deserto das Areias Movediças** — fundações instáveis, vento, terreno mutável; puzzles de sequência/orientação/símbolos/labirintos; chefe **Faraó Devorador de Mana**.
4. **Cidadela Gelada** — superfícies escorregadias, ventos, plataformas congeladas; puzzles de equilíbrio/peso/espaço/cristais; chefe **Dragão de Gelo**.
5. **Fortaleza Anti-Magia** — combina todas as mecânicas; **Espelho Vivo** (copia habilidades/estratégias, cômico) e **Cavaleiro do Vazio** em 3 formas (guerreiro, arcana, instável alimentada pela Coroa).

Lore: no Torneio Real de Magia, os aprendizes negligenciam a guarda; o Cavaleiro do Vazio petrifica o Rei em cristal e rouba a Coroa Rúnica, que se fragmenta em quatro runas entregues aos generais. Final: coroa restaurada, Rei libertado e a recompensa heroica é um **vale-almoço da cantina real**. Humor leve, diálogos curtos, história contada por cenário/animação/desafio, sem excesso de exposição.

## 8. Modos [aprovado; planejado]

- **Campanha individual** (sempre jogável solo) e **cooperativa online** até 4: construção coletiva, divisão de funções, combinação de habilidades, puzzles colaborativos.
- **Competitivo:** estrutura mais estável, objetivo primeiro, puzzles rápidos, defesa contra eventos, maior pontuação.
- **Party Mode:** partidas curtas variadas, modificadores de física, situações engraçadas.
- **Bênção do Rei:** desafio competitivo curto e opcional após runas; vencedor ganha cosmético/pontos/título/destaque, sem prejudicar a progressão coop dos demais.

Multiplayer online é requisito do produto completo e do primeiro lançamento, entregue incrementalmente (núcleo solo → 2 jogadores → 4 → modos).

## 9. Rejogabilidade e ética [aprovado]

Combos, eventos aleatórios, desafios diários, recordes, rankings, conquistas, modificadores, customização/skins, fases alternativas, variações de puzzle, dificuldades. **Proibido:** retenção manipulativa, vantagem paga, recompensa dependente de gasto.

## 10. Controles e acessibilidade [aprovado]

Mobile first, horizontal: toque para mover/rotacionar/soltar, descida manual, habilidade, indicadores de posicionamento, feedback tátil quando disponível. Desktop: teclado, mouse e controle. UI responsiva, áreas seguras, botões de toque grandes, HUD mínimo. Opções de reduzir efeitos/tremor; informação nunca só por cor.

## 11. Marcos [aprovado]

Protótipo (Fase 1) responde "empilhar com física é divertido?". Prova multiplayer (Fase 2) valida sincronização com 2 jogadores. MVP (Fase 3) é o menor loop completo testável. Vertical slice (Fase 4) é o Bioma 1 em qualidade final. Produto completo (Fases 5–7) é a visão integral. Detalhes e gates: `DEVELOPMENT_PLAN.md`.

## 12. Regras do protótipo — Fase 1 [implementado nesta fase; números são hipóteses de playtest]

Definidas antes de codificar, conforme auditoria independente. Gate da Fase 0 aprovado pelo usuário em 2026-12-28.

- **Arena:** clareira da Floresta dos Cogumelos Rebeldes, base firme de pedra de 520 px de largura (coordenadas de design 1280×720), linha de altura da runa a **360 px acima da base**.
- **Peças:** fila fixa e determinística de **14 peças** (sequência registrada em Resource de regras, para playtest comparável), formas geométricas originais (tábua, bloco, pilar, triângulo, peça em L) em madeira e pedra. Próxima peça sempre visível no HUD. A peça ativa é um fantasma controlado (mover/rotacionar em passos de 15°); ao soltar, vira `RigidBody2D`.
- **Materiais:** madeira leve (densidade baixa, atrito médio) e pedra pesada (densidade ~2,7× a da madeira, atrito maior), propriedades em Resources tipados.
- **Vitória:** o topo da peça mais alta acima da linha da runa **e** estrutura estável por **3 s contínuos**. "Estável" = toda peça solta não perdida com velocidade linear < 30 px/s e velocidade angular < 0,3 rad/s durante todo o intervalo.
- **Derrota:** **4 peças perdidas** (caíram fora da arena) **ou** fila esgotada com a estrutura assentada abaixo da linha. Mensagem explica o motivo; reinício imediato em um toque/clique/tecla.
- **Habilidade — Congelar (Mago do Gelo):** congela a **peça solta mais alta** por **6 s** (fica fixa no lugar), **cooldown de 12 s** a partir da ativação. **Contrapartida:** a superfície congelada é escorregadia (atrito quase zero) durante o efeito e por 3 s após o degelo — peças apoiadas sobre ela deslizam fácil. Estado comunicado por overlay translúcido + símbolo de floco, nunca só por cor.
- **Controles:** desktop — mouse move, clique/Espaço solta, Q/E ou setas rotacionam/movem, F congela, R reinicia. Toque — arrastar move, botões grandes rotacionam, soltam, congelam e reiniciam.
- Fora do protótipo: multiplayer, puzzles, campanha, outros magos/biomas/chefes, save, rankings, Party Mode, arte/áudio finais.

## 13. Regras do multiplayer — Fase 2 (prova técnica, 2 jogadores) [implementado nesta fase]

Autorizada pelo usuário em 2026-12-28 após o playtest solo (física aprovada;
estética melhorada na Entrega A). O playtest com 5 pessoas continua pendente e
não bloqueia esta prova técnica; ele segue como critério antes de conteúdo
maior. Fora desta fase: 4 jogadores, puzzles em rede, campanha, outros
magos/biomas, rankings, contas/login e hospedagem pública ou paga.

- **Autoridade:** servidor Godot headless roda a mesma simulação da arena;
  clientes enviam só intenções (mover/girar/soltar/congelar/reiniciar) e
  exibem snapshots interpolados. Cliente nunca dita posição/estado.
- **Sala:** código curto de 5 caracteres gerado ao criar; o segundo jogador
  entra com o código. Nesta prova há **uma sala ativa por processo de
  servidor** (limitação documentada em `MULTIPLAYER.md` e ADR-0006); novas
  criações são recusadas enquanto a sala existe e a sala reseta quando os
  dois jogadores saem.
- **Modelo de controle — turnos alternados por peça:** os dois constroem a
  **mesma estrutura**. O jogador da vez move, gira e solta a peça ativa; ao
  nascer a próxima peça, a vez passa ao outro. O jogador fora da vez pode
  usar **Congelar** (mesmos 6 s/cooldown 12 s/escorregadio da Fase 1). Com
  apenas um jogador conectado, ele controla e também pode congelar.
  Reiniciar pode ser pedido por qualquer jogador conectado e devolve a vez
  ao Jogador 1. O servidor valida a vez: intenção fora de turno ou fora de
  regra é ignorada/recusada, sem alterar o estado.
- **Desconexão/reconexão:** se o jogador da vez cai, a vez transfere ao
  outro e a partida continua; o slot fica reservado e ele pode reconectar
  com o mesmo código enquanto o parceiro estiver na sala. Se os dois saem,
  a sala é encerrada e o código deixa de valer.
- **Transporte:** WebSocket (nada de ENet/UDP, que não funciona no
  navegador). Em LAN, página servida por HTTP local + `ws://IP-do-PC:8910`;
  página HTTPS exige `wss://` com certificado (fora desta prova, sem custo).
