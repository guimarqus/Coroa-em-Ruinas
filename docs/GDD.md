# GDD — Coroa em Ruínas (fonte oficial das regras)

Versão: Fase 0, 2026-12-28, com regras das Fases 1–3 acrescentadas nas
§12–15. Derivado do `PROMPT_MESTRE_REVISADO.md` aprovado. Marcação:
**[aprovado]** requisito confirmado pelo usuário · **[hipótese]** a
validar em protótipo/playtest · **[planejado]** visão futura ainda não
implementada.

**Estado de implementação (2026-12-29):** as Fases 0–3 estão entregues —
MVP `0.5.0-fase3-mvp` + revisão visual `0.5.1` (§12 protótipo, §13 prova
multiplayer de 2 jogadores, §14 MVP solo, §15 multiplayer até 4 estão
implementados; relatórios em `RELATORIO_FASE_1.md` a
`RELATORIO_FASE_3.md` e `RELATORIO_REVISAO_VISUAL_FASE_1.md`). O restante
deste documento (§1–11) continua sendo a visão aprovada das fases
futuras: **nada da Fase 4 em diante está implementado**, e o gate da
Fase 4 aguarda o usuário (iPhone XR real, LAN com pessoas, playtest com
5 pessoas).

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

## 14. Regras do MVP solo — Fase 3, Etapa B [implementado nesta etapa; números são hipóteses de playtest]

Escopo desta etapa: loop solo completo (menu → seleção → mapa → fase →
puzzle → vitória/derrota → progresso salvo), 3 fases da Floresta dos
Cogumelos Rebeldes, 4 magos com 1 habilidade cada, 2 tipos de puzzle,
pontuação, save versionado, áudio sintetizado e configurações.
Multiplayer continua o da Fase 2 (2 jogadores, Mago do Gelo, fase 1);
expandir para 4 jogadores e sincronizar as habilidades novas é a
Etapa C. Qualidade Baixa continua o padrão (iPhone XR/Safari).

### 14.1 Fases da floresta (desbloqueio sequencial)

| # | Fase | Linha da runa | Pedestal | Fila | Perdas p/ derrota | Estável | Evento |
|---|---|---:|---:|---:|---:|---:|---|
| 1 | Clareira dos Cogumelos | 300 px | 560 px | 14 peças | 4 | 3,0 s | — (aprendizado) |
| 2 | Bosque Elástico | 360 px | 480 px | 15 peças | 4 | 3,0 s | Peças de **cogumelo elástico** (material novo: leve, quica muito — bounce 0,55) na fila |
| 3 | Vento na Copa | 420 px | 440 px | 16 peças | 3 | 3,5 s | **Vento leve** oscilante (período 9 s, aceleração máx. 55 px/s²) empurra peças acima de 180 px da base; direção/força no HUD |

Vitória/derrota como na Fase 1 (altura + estabilidade contínua;
derrota por peças perdidas ou fila esgotada assentada abaixo da
linha). Vencer desbloqueia a fase seguinte e grava recorde/estrelas.
Parâmetros vivem em Resources (`StageDefinition`), não em código.

### 14.2 Pontuação e estrelas

`pontos = base + peças_restantes×80 − tempo_s×2 − perdidas×150
+ bônus_puzzle_durante + bônus_entre_fases`, mínimo 0.
Base: vitória 1000; derrota = altura alcançada (%) × 4 (máx. 400).
Tempo conta só até encerrar a partida. Estrelas por fase (limiares no
Resource da fase): 1★ vencer, 2★/3★ por pontuação. Recorde e
estrelas por fase ficam no save; rejogar nunca piora o registro.

### 14.3 Os quatro magos (1 habilidade cada; tecla F ou botão)

Nenhum é obrigatoriamente superior: cada um resolve um problema e
cria outro. Cooldown começa na ativação. No solo, a habilidade é uma
**intenção genérica com o id do mago** (`ability` + `mage_id`) validada
pela simulação — o mesmo formato que o servidor da Etapa C validará.

| Mago | Habilidade | Efeito | Cooldown | Contrapartida |
|---|---|---|---:|---|
| Fogo | Explosão Controlada | Detona a peça solta mais alta (some da estrutura) e empurra as vizinhas num raio de 190 px para fora e para cima (impulso decrescente com a distância) | 14 s | O empurrão pode derrubar a própria torre; a peça detonada não volta |
| Gelo | Congelar (Fase 1) | Peça solta mais alta fica fixa por 6 s | 12 s | Superfície escorregadia (atrito 0,05) durante e por 3 s após o degelo |
| Natureza | Raízes Ligantes | Liga as duas peças soltas mais altas com uma junta física por 8 s (alcance máx. 260 px entre centros) | 16 s | Se uma cai, arrasta a outra; peças ligadas ficam amortecidas (mais lentas p/ assentar) |
| Arcano | Teleporte de Retorno | A última peça solta (até 6 s após soltar) volta a ser a peça ativa, sem gastar a fila | 20 s | Janela curta de 6 s e cooldown longo; não funciona com peça perdida/congelada nem se já há peça ativa |

### 14.4 Puzzles (arquitetura modular: definição em Resource + painel reutilizável)

Runas distinguíveis por **forma + ícone + nome**, nunca só por cor:
◆ Losango, ▲ Triângulo, ● Círculo, ■ Quadrado, ★ Estrela, ☾ Lua.

- **Durante a fase — "Runas da Clareira"** (memória de sequência):
  botão ✦ Runas no HUD, liberado ao atingir 40% da altura da runa
  (aviso único no marco, sem abrir sozinho). No solo a construção
  pausa enquanto o painel está aberto — ninguém é punido por pensar.
  A sequência (3 runas na fase 1; 4 nas fases 2–3) é mostrada, o
  jogador memoriza e reproduz tocando nas runas. Errar mostra a
  sequência de novo, sem penalidade além do tempo. Acertar:
  **recarrega a habilidade na hora + 300 pontos**, uma vez por partida.
- **Entre fases — "Ordem da Floresta"** (ordenar pelo ciclo):
  após vencer as fases 1 e 2, um enigma de ordenação (pista textual
  do ciclo da floresta; tocar nas runas na ordem certa). Acertar dá
  **+500 pontos de bônus** aplicados à pontuação da próxima fase
  (guardado no save). É opcional: pular não bloqueia o desbloqueio,
  que vem da vitória. Dificuldade inicial gentil (4–5 runas).

Em multiplayer os puzzles ficam desligados nesta etapa (pausa injusta
é proibida pelo GDD §6); a Etapa C decide o momento sincronizado.

**Expansão de puzzles (2026-12-30, especificação mestre
`COROA_EM_RUINAS_ESPECIFICACAO_PUZZLES.md`)**: o puzzle durante a fase
passou a ser sorteado sem repetição entre memória de runas e os
minipuzzles lógicos MP01 Circuito de Runas (recarga elemental), MP02
Balança dos Ancestrais (+1 peça de madeira na reserva da partida),
MP03 Encaixe da Coroa (escolher a próxima peça entre até 3 da fila,
conservando a contagem), MP04 Alquimia Elemental (recarga elemental),
MP05 Fechadura dos Cristais (deduzir combinação secreta de 3 cristais
em até 8 palpites, com contagem de exatos/fora de lugar sem revelar
quais; segredo só na simulação/servidor, nunca no estado público;
baú bônus +300), MP06 Reflexo Arcano (preparar o marcador oscilante
e conjurar na zona ◇/◆, 3 acertos em até 9 tentativas; julgamento
só pelo relógio da simulação/servidor com tolerância limitada de
75 ms em rede — ADR-0009; solo mais lento e modo acessível com
"reduzir efeitos" sem limite de tentativas; recompensa Tempo
Arcano: queda lenta por 20 s +300), MP07 Espelhos da Lua (+300
pontos compartilhados), MP08 Jardim Encantado (abrir comportas numa
grade de canais e regar todas as plantas sem passar do estoque de
água: o consumo é a demanda de cada planta regada, contada uma vez,
mais 1 por canal aberto com água — abrir tudo estoura; recompensa
recarga elemental), MP09 Labirinto Arcano (conduzir a esfera à
saída; parede não gasta movimento; recompensa **Visão do futuro**:
revela as 3 próximas peças da fila no HUD até serem usadas, sem
alterar a fila), MP10 Runas Amaldiçoadas (lights-out: o toque
alterna a runa e as vizinhas em cruz até acender todas; selecionar
mostra a prévia da cruz e tocar de novo confirma; +300) e MP11 Peça
Intrusa (achar a peça que quebra a regra do conjunto em 3 rodadas,
5 famílias de regras; errar explica a regra e traz rodada nova sem
perder acertos; +300) e MP12 Coroa Simétrica (completar o lado
editável de uma grade 4×4 como espelho da referência fixa, eixo
vertical ou horizontal sorteado; toque alterna vazio/◆/★;
recompensa escolher a próxima peça entre até 3 da fila) e MP13
Portal das Sombras (conectar pares de portais iguais — glifo,
número e nome — desenhando caminhos ortogonais por toque, arraste
ou teclado, sem cruzar caminhos, pedras ou portais alheios; desfazer
segmento e limpar par; preencher a grade não é objetivo; +300) e
MP14 Gravidade Perdida (mudar a direção da gravidade faz o cristal
◆ deslizar até pedra ▣ ou borda; a saída ★ é ponto de parada e
poço ○ devolve o cristal ao início sem falhar; bloqueio imediato
não gasta mudança; +300 — a gravidade da arena não muda sem
aprovação do proprietário) e MP15 Grimório Rasgado (reconstruir
ilustração original 3×2 de fragmentos da bandeja na grade, com
prévia reduzida sempre visível e marcas ▲◆■ nas bordas que
combinam entre vizinhos; fragmentos de conteúdo idêntico são
intercambiáveis; +300 — sem baú/cosmético no jogo) e MP16 Forja
Ancestral (regular Calor ▲, Pressão ● e Fluxo mágico ✦, escala
0–100, com botões −/+ até os três ficarem na faixa dourada ao mesmo
tempo; fácil independente com passo 10 e faixa de largura 20;
acoplamento conhecido, limite de ajustes e estabilidade de 1 s
julgada pelo relógio do servidor são os presets médio/difícil selecionados pela fase; +300 — sem sistema de reforço temporário no
jogo) e MP17 Proteja o Cogumelo (arena lógica 7×5 separada da
torre: esferas ● numeradas seguem a trajetória tracejada até o
cogumelo; montar barreiras verticais/horizontais em células
discretas e confirmar a simulação determinística — barreira
perpendicular bloqueia, paralela passa, diagonal ricocheteia;
falhar mantém a montagem e repetir não custa nada; fácil com uma
trajetória e estoque de 2, duas trajetórias e ricochetes diagonais
são os presets médio/difícil selecionados pela fase; +300 — sem
sistema de escudo no jogo) e MP18 Caminho do Cavaleiro (grade
3×3: passar por todas as casas ◆ uma única vez, só para vizinhas
ortogonais — o nome não impõe regra de xadrez —, terminando na
chegada ★ como última casa; tocar na próxima casa ou arrastar o
caminho, desfazer passo sem penalidade, aviso de beco/corte sem
falhar; médio 4×4, difícil 5×4 com pedras ▣ e desvios e a
variante de salto em L 5×5 ensinada na legenda é parâmetro
testado ainda não selecionado; recompensa escolher a próxima peça entre
até 3 da fila) e MP19 Ordenação Elemental (separar cristais por
elemento em recipientes sem rótulo de capacidade 4: transferir só
o cristal do topo para recipiente vazio ou com o mesmo elemento
no topo; fácil com 3 elementos ▲ Fogo/● Gelo/■ Natureza e 2
recipientes auxiliares, desfazer sem penalidade, beco avisa sem
falhar; médio com 4 elementos, difícil com 5 e 1 auxiliar são os
presets selecionados pela fase; +300). São 20 tipos no **catálogo elegível** — os 19 minipuzzles da
especificação mais a memória de runas. Cada tipo declara na
definição Resource biomas elegíveis, suporte solo/rede, faixa de
jogadores, dificuldades suportadas, teto de dificuldade em rede e
presets médio/difícil; a seleção é por **bolsa embaralhada** com
filtro bioma/dificuldade/modo/jogadores (cada elegível uma vez antes
de repetir; reembaralhar não repete o último) e fallback declarado
quando o filtro esvazia (relaxa dificuldade → bioma → jogadores →
memória; nunca trava a partida). **Dificuldade por fase**: fase 1
fácil, fase 2 média, fase 3 difícil, solo e rede — exceto o MP06
Reflexo, sempre fácil em rede porque médio/difícil reprovam o
critério de justiça do ADR-0009 a 300 ms de atraso (solo
médio/difícil liberado, com parâmetros de acessibilidade). Prazo de
rede e recompensa não variam com a dificuldade (a especificação não
diferencia; decisão registrada na evidência 46). O painel/HUD
mostram a dificuldade em texto.
Solo pausa a
construção com o painel aberto e sem limite de tempo; em rede o painel
é não modal, a construção continua, o prazo é do servidor (60–120 s
por tipo) e qualquer jogador pode agir — o servidor valida cada ação
e concede a recompensa uma única vez. Recompensas/durações são
parâmetros iniciais sujeitos a playtest; +300/+500 e a fórmula de
pontuação não mudaram. Matriz final da expansão e o que resta (só itens do gate da Fase 4):
`docs/PLANO_EXPANSAO_PUZZLES.md` §0.

### 14.5 Save e configurações

- Progresso em `user://progresso.json`, **JSON versionado (v1)** com
  validação de tipos/faixas: mago selecionado, maior fase desbloqueada,
  recorde/estrelas/conclusão por fase, bônus pendente e puzzles entre
  fases feitos. Arquivo corrompido ou de versão futura → volta ao
  padrão sem quebrar (cópia `.corrompido` preservada); campos
  ausentes (versão antiga) são preenchidos com padrão. Nunca se
  carrega código nem `.tres` do save.
- Configurações em `user://configuracoes.cfg`: qualidade Baixa/Alta
  (padrão Baixa), contador de FPS, reduzir efeitos/tremor, volumes de
  música/efeitos/UI e mudo geral.

### 14.6 Áudio

Efeitos e música **originais sintetizados por script**
(`game/audio/generate_audio.py`, sem custo nem assets de terceiros;
registro em `ASSET_LICENSES.md`): soltar/encaixe, colisão, magia de
cada mago, puzzle certo/errado, vitória, derrota, clique de UI e um
loop musical simples da floresta. Canais separados (Música/Efeitos/UI)
com volume e mudo nas configurações. Na Web, o áudio só começa após a
primeira interação (regra do navegador).

## 15. Regras do multiplayer até 4 — Fase 3, Etapa C (MVP) [implementado nesta etapa]

Decisões registradas **antes** de codificar a Etapa C (2026-12-28).
Escopo: as 3 fases da floresta do MVP, até 4 jogadores cooperativos na
mesma estrutura, servidor autoritativo WebSocket local/LAN (sem custo,
sem contas, sem hospedagem pública). Fora: outros biomas, chefes,
Party Mode, rankings online.

- **Salas:** código de 5 caracteres; até **4 jogadores** por sala;
  **várias salas por processo** de servidor (limite de segurança:
  8 salas/processo), cada sala com sua própria simulação física
  isolada. Sala vazia (todos desconectados) é encerrada e o código
  deixa de valer.
- **Lobby:** ao criar/entrar, o jogador vai para o lobby da sala (não
  direto para a arena). Cada jogador escolhe **nome** (até 16
  caracteres, sanitizado no servidor) e **mago** antes de entrar;
  **repetição de mago é permitida** (flexibilidade de festa; o
  cooldown é individual por jogador, então dois Gelo não compartilham
  recarga). O lobby mostra código, jogadores (nome, mago, anfitrião,
  conectado/desconectado) e a fase escolhida. Só o **anfitrião**
  (quem criou; se ele desconectar, o anfitrião passa ao próximo
  jogador conectado e ele volta como convidado ao reconectar) escolhe a fase entre as 3 da floresta e inicia a
  partida. Entrar numa sala com partida em andamento coloca o jogador
  direto na arena (ele entra na rotação de turnos).
- **Entrada rápida:** botão que entra na sala em lobby com vaga mais
  cheia do servidor; se não houver nenhuma, cria uma sala nova (e o
  jogador vira anfitrião). Sem matchmaking público/contas.
- **Turnos:** rotação por peça entre os jogadores **conectados**
  (J1→J2→J3→J4→J1…); desconectado é pulado. Quem está na vez move,
  gira e solta. Fora da vez, cada jogador pode usar a habilidade do
  **seu** mago, com **cooldown individual** (mesmos números do solo,
  §14.3); o servidor recusa habilidade de outro mago, em cooldown ou
  do jogador da vez (quando há ≥2 conectados; sozinho na sala, o
  jogador controla e também usa a habilidade). Efeitos e eventos
  visuais/sonoros das 4 habilidades são replicados a todos.
- **Reiniciar:** qualquer jogador conectado pode reiniciar a partida
  (volta à mesma fase, vez do primeiro jogador conectado), com trava
  anti-abuso de 5 s entre reinícios durante a partida (na tela de
  resultado, imediato). Após vitória/derrota, o anfitrião decide:
  próxima fase, jogar de novo ou voltar ao lobby (trocar fase/magos);
  o resultado (pontuação/estrelas pela mesma fórmula do solo, §14.2)
  é compartilhado. Multiplayer **não** grava no save solo.
- **Puzzle durante a fase em rede — "Runas Coletivas" (sem pausa
  injusta):** ao atingir 40% da altura, o servidor abre um momento
  sincronizado de **60 s**: a sequência de runas da fase aparece para
  todos num painel **não modal** e a construção **não pausa** (quem
  está na vez continua construindo). Qualquer jogador conectado pode
  tocar na próxima runa; o progresso é **coletivo** (cada toque certo
  avança para todos; toque errado zera o progresso coletivo, sem
  outra penalidade). Resolver dá **+300 pontos compartilhados e
  recarrega as habilidades de todos**, uma vez por partida. Se o
  tempo acabar, o momento fecha sem recompensa.
- **Puzzle entre fases em rede — cooperativo:** após vencer as fases
  1–2, o Puzzle da Floresta (§14.4) fica disponível na tela de
  resultado compartilhada, com a mesma regra coletiva (progresso
  comum, qualquer jogador toca, erro zera). Resolver guarda **+500
  pontos de bônus da sala** para a próxima partida da sala. É
  opcional: o anfitrião pode avançar sem resolver.
- **Desconexão/reconexão:** o slot (nome + mago) fica reservado
  enquanto houver alguém na sala; a vez pula o desconectado e, se era
  a vez dele, passa ao próximo conectado. Reconectar com o mesmo
  código **e o mesmo nome** devolve o mesmo slot/mago e o estado
  atual da partida. Sala cheia com slot reservado só aceita a
  reconexão do dono do slot. Se todos saem, a sala encerra.
- **Indicadores:** sala, fase, sua posição (J1–J4), vez, jogadores
  (nome/mago/conectado) e RTT, legíveis em tela mobile horizontal.
- **Validação do servidor:** intenções fora de turno/regra, mago ou
  fase inválidos, não-anfitrião tentando iniciar/trocar fase, runa
  fora do momento do puzzle e tentativas de ditar estado são
  recusados sem alterar o estado; limite de intenções por segundo
  por conexão continua valendo.
