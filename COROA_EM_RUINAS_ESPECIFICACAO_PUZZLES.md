# COROA EM RUÍNAS — ESPECIFICAÇÃO MESTRE DE PUZZLES

**Documento de design, implementação e validação para agentes de IA**  
Versão da especificação: 1.0 | 30/12/2026 | Idioma do jogo: pt-BR  
Projeto: Coroa em Ruínas | Godot 4.7.2 (versão registrada na Fase 3), GDScript, Compatibility, Web e mobile horizontal, solo e multiplayer cooperativo de até 4 jogadores.

> Este documento é autossuficiente: um agente novo deve conseguir compreender o jogo, auditar o estado presente, planejar a expansão e implementar os puzzles seguindo estas regras. As propostas novas não representam funcionalidades já implementadas. Os valores de tempo, peso, custo e recompensa propostos são parâmetros iniciais de balanceamento, sujeitos a playtests. Não avance fases nem execute gastos sem autorização. Se uma decisão de produto não estiver explicitamente aprovada, registre-a como proposta.

## 1. Missão e identidade do jogo

Coroa em Ruínas é um jogo original de construção de torres, física e fantasia medieval cartunesca. Quatro aprendizes de magia percorrem biomas para recuperar fragmentos rúnicos da coroa e libertar o rei, cristalizado pelo Cavaleiro do Vazio. A construção é o núcleo: o jogador move, gira e solta peças de diferentes formatos e materiais, administra estabilidade, vento e recursos, e utiliza habilidades elementais.

O projeto deve evoluir de um jogo que testa memória para um sistema de puzzles aberto, variado e divertido. Os puzzles devem explorar raciocínio lógico, percepção espacial, equilíbrio, precisão, estratégia, física e cooperação, sem transformar a campanha em um conjunto desconexo de minijogos.

### Princípios obrigatórios

1. **Construção em primeiro lugar:** puzzles de bônus complementam, não substituem, o loop principal.
2. **Soluções abertas:** puzzles físicos devem aceitar qualquer solução válida; nunca exigir uma sequência oculta de posições exatas.
3. **Variedade:** não confundir aumento de dificuldade com reduzir o tempo. Variar mecânicas, regras, materiais e decisões.
4. **Aprendizado:** introduzir uma regra por vez, demonstrar uma interação e só depois combinar mecânicas.
5. **Clareza:** objetivo, condições de falha, ações permitidas e recompensa precisam estar visíveis.
6. **Justiça:** nenhum puzzle gerado pode ser insolúvel. Não punir lag, desconexão, toques acidentais ou a escolha de um mago.
7. **Opcionalidade:** puzzles de bônus entre e durante fases não bloqueiam a campanha normal.
8. **Coerência:** arte, som, nomes e efeitos pertencem ao universo de Coroa em Ruínas.
9. **Desempenho:** preservar qualidade Baixa no mobile Web e não introduzir regressões.
10. **Extensibilidade:** novos tipos de puzzle devem ser adicionáveis sem reescrever arena, save ou protocolo de rede.

## 2. Contexto atual: Fase 3 do MVP

Fonte de contexto: RELATORIO_FASE_3.md, RELATORIO_FASE_3_ETAPA_A.md e RELATORIO_FASE_3_ETAPA_B.md, produzidos em 28/12/2026 e disponibilizados em 29/12/2026. O agente deve verificar o repositório e tratar o código e documentos atuais como fonte da verdade caso tenham evoluído.

### 2.1 Gameplay e fases já registradas

| Fase | Altura-alvo | Pedestal | Fila | Limite de perdas | Estabilidade | Mecânica |
|---|---:|---:|---:|---:|---:|---|
| Clareira dos Cogumelos | 300 px | 560 px | 14 | 4 | 3 s | Introdução |
| Bosque Elástico | 360 px | 480 px | 15 | 4 | 3 s | Cogumelo elástico |
| Vento na Copa | 420 px | 440 px | 16 | 3 | 3,5 s | Vento oscilante |

Pontuação registrada: vitória base 1000; derrota = 4 × percentual de altura; +80 por peça restante; −2 por segundo contabilizado; −150 por peça perdida; + bônus dos puzzles; mínimo zero. Limiar de estrelas definido por fase. Não alterar essa fórmula silenciosamente.

### 2.2 Puzzles já existentes (preservar e melhorar)

- **Memória de Runas:** desbloqueada aos 40% da altura (botão, abertura opcional). Solo: pausa da construção enquanto painel aberto; sequência de 3 runas na primeira fase, 4 nas seguintes, reproduzida pelo jogador. Erro mostra novamente sem punição. Acerto: recarga da habilidade +300 pontos uma vez por partida.
- **Ordem da Floresta:** após vencer fases 1 e 2, ordenar runas pela pista do ciclo. Opcional; +500 pontos para a próxima fase, persistidos no save. Não bloquear progressão.
- **Runas Coletivas em rede:** variante da memória; 60 s sincronizados a partir do marco, painel não modal, construção não pausa; qualquer participante pode contribuir; erro reinicia progresso; recompensa compartilhada +300 e recarga de todos, uma vez. Puzzle pós-fase cooperativo opcional concede +500 à sala.

Arquitetura registrada: `PuzzleDefinition` (Resource), `PuzzleSession` (lógica), `RunePuzzlePanel` (interface reutilizável). Ampliar o que funciona antes de criar abstrações novas.

### 2.3 Magos e habilidades atuais

| Mago | Poder registrado | Parâmetros iniciais existentes | Contrapartida |
|---|---|---|---|
| Fogo | Explosão Controlada | CD 14 s; detona peça mais alta, impulsiona vizinhas em raio 190 px | Pode derrubar a torre; peça não retorna |
| Gelo | Congelar | CD 12 s; fixa peça mais alta por 6 s | Atrito 0,05 durante e 3 s após |
| Natureza | Raízes Ligantes | CD 16 s; conecta duas peças mais altas por 8 s, alcance 260 px | Uma peça pode arrastar a outra |
| Arcano | Teleporte de Retorno | CD 20 s; recupera última peça solta até 6 s | Janela curta |

Não presumir que já existem poderes de levitação, gelo em água, magnetismo ou gravidade invertida: são propostas de expansão. Preservar a habilidade original e seus parâmetros até mudança explicitamente aprovada. Qualquer puzzle de campanha solo precisa poder ser resolvido por qualquer mago.

### 2.4 Multiplayer e tecnologia

- Servidor autoritativo headless; WebSocket + JSON; snapshots a 20 Hz; clientes enviam intenções e exibem réplicas interpoladas. Sem autoridade física local.
- Salas de até 4 pessoas, código de cinco caracteres, anfitrião escolhe fase e começa. Até 8 salas/processo no MVP, mundos isolados.
- Turnos por peça; jogador da vez move/gira/solta; demais podem conjurar a habilidade própria conforme cooldown. Magos repetidos permitidos.
- Reconexão ao mesmo slot conforme protocolo existente (código e mesmo nome no MVP LAN). Não tratar como autenticação segura para internet.
- Save solo JSON versionado em user://progresso.json. Resultado de rede não altera campanha solo.
- Web de referência: iPhone XR/Safari horizontal, gráfico Baixo por padrão. Validação física no dispositivo está pendente nos relatórios.
- Relatório final registrou 65/65 testes solo e sessões de rede 7/7 (Fase 3) e 13/13 (regressão Fase 2) em ambiente do agente; não são comprovação de teste com humanos no iPhone.
- Fase 4 (vertical slice) depende de aprovação explícita do usuário. Esta especificação não ignora o gate.

## 3. Taxonomia, duração e integração

| Categoria | Momento | Janela inicial | Obrigatoriedade |
|---|---|---|---|
| Minipuzzle rápido | Durante construção | 10–25 s de resolução esperada | Opcional |
| Minipuzzle estratégico | Entre fases | 30–90 s | Opcional |
| Puzzle físico | Fase própria | 2–5 min | Objetivo daquela fase, sem bloquear a campanha sem aprovação |
| Puzzle de chefe | Encontro temático | Variável | Conforme regras da batalha |
| Puzzle cooperativo | Multiplayer | 20–60 s | Opcional inicialmente |

Duração esperada não é automaticamente tempo limite. Para lógica e percepção espacial, oferecer tempo confortável ou modo sem limite solo; o servidor usa prazo configurável em rede. Não aplicar tempo curto indiscriminadamente. Primeira execução do tutorial não deve ter penalidade.

### Durante uma fase normal

1. O servidor/simulação solo identifica que uma peça assentada levou a torre ao marco de 40% (não contar peça ainda no spawn/queda). Dispara o marco uma única vez.
2. Selecionar desafio elegível para bioma, dificuldade, modo e quantidade de jogadores. Usar uma bolsa embaralhada ou histórico recente para evitar repetições entre tipos; não se basear em sorteio independente puro.
3. Mostrar uma chamada compacta ao lado da arena: nome, ícone e benefício; nunca abrir automaticamente.
4. Solo: pausar a construção, não o processamento do painel. Preservar estado físico e cooldown, contabilizar tempo/pontuação conforme regra documentada; não mudar regras atuais silenciosamente.
5. Multiplayer: painel não modal, arena e turnos continuam. Jogador abre/fecha sem reiniciar a sessão. No modo de acessibilidade, permitir ajuda e adaptar janelas, mas sem pausar a sala seletivamente.
6. Ao resolver, validar estado e conceder recompensa única, anunciar visualmente e retomar/continuar a construção.
7. Se falhar ou desistir, fechar sem punição extra; continuar partida. No solo, retomar simulação sempre, inclusive ao abandonar, reiniciar ou desconectar.
8. Encerrar/cancelar a sessão ao terminar a partida. Não aplicar recompensas tardias em outra fase.

### Entre fases

Na tela de vitória, apresentar um baú, porta, fragmento de coroa ou grimório opcional. Permitir jogar, pular e avançar. Mostrar claramente se prêmio vale na próxima fase. Uma recompensa pendente deve ser consumida uma única vez pela próxima fase elegível, de acordo com as regras do save. Não permitir farming infinito via reinício ou repetição do resultado. Manter o +500 existente até aprovação de balanceamento.

### Dificuldades gerais

- Fácil: uma regra, poucos elementos, demonstração interativa.
- Média: dois elementos, mais escolhas, restrições moderadas.
- Difícil: combinação de mecânicas e restrições, objetivos simultâneos.
- Avançada/ lendária: eventos físicos e objetivos múltiplos, introduzidos gradualmente; jamais tornar a solução dependente de sorte extrema.

## 4. Catálogo detalhado: 19 novos minipuzzles

A lista seguinte contém 19 novos tipos, distintos entre si e além dos dois tipos já existentes. Os IDs são sugestões estáveis, não nomes de arquivos obrigatórios. Cada puzzle deve ter tutorial curto, exemplo fixo testável, gerador ou catálogo de níveis validados, feedback imediato, ação de reiniciar quando aplicável, integração de recompensa, suporte a toque e teclado/mouse.

### MP01 — Circuito de Runas (`rune_circuit`) — prioridade P1

**Objetivo:** conduzir energia da fonte ao cristal receptor. Tabuleiro de conectores rotativos.
- Estado: grade, fonte, receptor(es), máscara de conexões de cada célula (N/E/S/O), rotação atual, obstáculos. Peças retas, curvas, T, cruz; peças fixas podem aparecer depois.
- Controle: tocar/clicar gira 90°; teclado seleciona posição e gira. Energia percorre somente conexões recíprocas em células vizinhas; desenhar apenas os conectores energizados.
- Regra de vitória: busca BFS/DFS partindo da fonte encontra todos os receptores obrigatórios. Uma peça horizontal não conecta a vertical sem saída correspondente. Conexões excedentes são permitidas, a menos que nível indique regra adicional.
- Geração: construir caminho válido, atribuir conectores compatíveis, armazenar solução de teste, embaralhar rotações, garantir não estar resolvido inicialmente. Rotações equivalentes são válidas. Incluir limite de tentativas do gerador com fallback de nível fixo.
- Dificuldade: 3×3 com um alvo; 4×4 com curvas/T; 5×5 com obstáculos e dois alvos.
- Feedback: brilho contínuo da origem até interrupção, um indicador por receptor; não depender só de cores.
- Prêmio: recarga elemental ou estabilidade temporária. Duração inicial 20 s (esperada).
- Teste: percurso correto e alternativo vencem; saída sem contraparte não conduz; ciclo não trava; impossível/fonte ausente rejeitado; rotação não altera vizinho.

### MP02 — Balança dos Ancestrais (`ancestral_balance`) — P1

**Objetivo:** equilibrar pratos utilizando pesos de estoque limitado.
- Madeira = 1, pedra = 2, cristal = 3 unidades fictícias (parâmetros do minipuzzle, não massas físicas do jogo).
- Ex.: alvo fixo 6; estoque 3 madeiras, 2 pedras, 1 cristal. Soluções aceitas incluem pedra + pedra + madeira + madeira ou cristal + pedra + madeira.
- Controles: tocar em material para adicionar, botão retirar ou arrastar material de volta. Mostrar peso numérico, estoque e inclinação proporcional.
- Vitória: soma do prato ajustável igual ao alvo; nas versões de duas balanças, ambas simultaneamente equilibradas com estoque conjunto.
- Gerar alvos a partir de subconjuntos válidos; verificar solução com programação dinâmica ou busca limitada. Nunca gerar alvo superior à capacidade do inventário ou exigir combinação indisponível.
- Fácil: um prato fixo, 3 materiais. Média: estoque restrito e peso maior. Difícil: duas balanças, distribuição conjunta; modo avançado com braços de comprimentos indicados (momento = peso × distância, sem surpresa).
- Prêmio: recuperação de perda ou +1 peça. Duração 15–30 s.
- Teste: conservação do estoque, pesos iguais, excesso/insuficiência, soluções alternativas, duplo alvo impossível.

### MP03 — Encaixe da Coroa (`crown_fit`) — P1

**Objetivo:** preencher a silhueta de uma coroa, chave, escudo, runa ou fragmento sem sobreposição.
- Estado: máscara de células de destino, 3–6 fragmentos poliominós originais, posição e rotação. Usar grade lógica, não física contínua.
- Controles: arrastar sobre grade com snap; tocar botão gira 90°; toque seleciona + toque coloca como alternativa. Mostrar prévia válida/inválida e botão devolver à bandeja.
- Vitória: todas as células da máscara preenchidas exatamente uma vez por peças válidas e todas as peças obrigatórias colocadas. Não aceitar célula fora, sobreposição, lacuna ou duplicata.
- Geração: partir de silhueta preenchida, particionar em formas conectadas, embaralhar posições/rotações. Validar por busca de preenchimento (exact cover/backtracking pequeno), ou usar nível fixo com solução conhecida.
- Fácil: 3 peças, forma 4×4; média: 4–5; difícil: 6 peças, silhueta irregular; espelhamento só se regra apresentada.
- Prêmio: escolher próxima peça. Tempo esperado 25–60 s; ideal entre fases nas grades maiores.
- Teste: rotações de todas as formas, borda, snap mobile, sobreposição, solução alternativa, reset.

### MP04 — Alquimia Elemental (`elemental_alchemy`) — P2

**Objetivo:** deduzir receita a partir de pista do grimório; combinar ingredientes para chegar ao resultado pedido.
- Receitas iniciais configuráveis: Fogo + Gelo = Vapor; Natureza + Gelo = Raízes cristalizadas; Natureza + Arcano = Flora flutuante; Fogo + Arcano = Energia concentrada. São componentes fictícios, não instruções químicas reais.
- Ex.: pista "O calor desperta aquilo que o frio aprisionou" indica Vapor. Jogador seleciona ingredientes, confirma mistura. Mostrar resultado e permitir desfazer/experimentar sem destruir recursos da campanha.
- Regra: catálogo de receitas determinístico; se ordem não importa, normalizar ingredientes antes de comparar. Receitas ordenadas só em níveis que ensinam essa diferença.
- Geração: selecionar receita cadastrada e incluir todos ingredientes necessários + distratores plausíveis. Não usar pistas contraditórias nem exigir conhecimento externo.
- Fácil: dois ingredientes e pistas diretas. Média: três ingredientes. Difícil: resultado intermediário usado na próxima mistura.
- Prêmio: efeito mágico temporário relacionado à receita. 15–25 s.
- Teste: receita certa, reversão quando comutativa, resultado de mistura errada, ingrediente ausente, ordem avançada, sem recompensa duplicada.

### MP05 — Fechadura dos Cristais (`crystal_lock`) — P2

**Objetivo:** descobrir combinação secreta por dedução, não por memória.
- Exibir 3–4 posições, paleta de símbolos (formas + nomes além da cor), tentativas anteriores e feedback.
- Após confirmar palpite, informar quantos símbolos estão no lugar correto e quantos existem na combinação em outra posição. Não revelar quais símbolos geraram contagem. Calcular primeiro correspondências exatas; depois multiconjunto restante para impedir dupla contagem em repetições.
- Vitória: todas as posições corretas. Oferecer 6–10 tentativas conforme nível; permitir desistir sem bloquear campanha.
- Fácil: 3 posições, 4 símbolos, sem repetição. Média: 4 posições, 5 símbolos. Difícil: repetições permitidas, 6 símbolos.
- Geração: segredo e paleta coerentes; servidor mantém segredo privado, nunca enviar solução ao cliente online. Pode incluir uma pista inicial para reduzir tentativas.
- Prêmio: baú bônus. 30–90 s, preferencialmente entre fases.
- Teste: exatos e fora de posição, duplicatas, palpite inválido, limite de tentativas, não vazamento de segredo.

### MP06 — Reflexo Arcano (`arcane_reflex`) — P2

**Objetivo:** acertar uma zona de precisão em uma barra com marcador oscilante.
- Controle: botão grande/toque/tecla; marcador segue função determinística do tempo. Zona verde/perfeita, zona dourada/aceitável, restante erro. Usar também marcadores gráficos diferentes.
- Regras: 3 acertos aceitáveis/perfeitos em rodada; erros permitem tentar novamente dentro de prazo/tentativas. Velocidade aumenta a cada acerto. Mostrar resultado e progresso sem exigir toques rápidos repetidos.
- Fácil: zona ampla, movimento lento. Média: mais estreita. Difícil: mudar posição da zona ou padrão do marcador de forma previsível.
- Acessibilidade: velocidade reduzida e zona maior em modo solo; em rede, configuração compartilhada e tolerância limitada validada pelo servidor, sem confiar em timestamps arbitrários do cliente. Se rede não permite julgamento justo, oferecer puzzle não dependente de reflexo.
- Prêmio: queda temporariamente mais lenta. Duração 10–20 s.
- Teste: limites de zona, clock monotônico, pausa/resume, inputs duplicados, atraso artificial, modo acessível.

### MP07 — Espelhos da Lua (`moon_mirrors`) — P2

**Objetivo:** dirigir um feixe mágico até um ou mais cristais usando espelhos.
- Grade com fonte (direção), receptor(es), obstáculos e espelhos diagonais / e \\. Tocar alterna diagonais; reflexão muda direção conforme tabela de transição. Feixe percorre células ortogonalmente.
- Percorrer estados (célula, direção, canal) até sair da borda, absorver, atingir receptor ou repetir estado. Marcar ciclos para evitar loop infinito.
- Vitória: todos os receptores exigidos são atingidos; em níveis com cores, canal correto. Desenhar segmentos somente quando configuração muda.
- Geração: construir percurso com solução, embaralhar espelhos e verificar alcance. Fácil: um alvo e 2–3 espelhos; médio: obstáculos; difícil: divisores e canais múltiplos, com regras explícitas.
- Prêmio: proteção de um evento ambiental. 20–45 s.
- Teste: reflexão nos quatro sentidos, bloqueios, ciclo, múltiplos alvos, divisores e solução válida.

### MP08 — Jardim Encantado (`enchanted_garden`)

**Objetivo:** irrigar todas as plantas com um estoque limitado de água.
- Grade com fonte, caminhos de canais, plantas com demanda e obstáculos. Tocar em canal abre/fecha comporta; em variação, escolher segmentos limitados. Água só chega por caminho contínuo.
- Cada planta conectada consome demanda uma única vez; evitar contagem por dois caminhos. Se demanda total supera capacidade, não vence.
- Gerar rede válida com capacidade suficiente e opções distratoras; mostrar consumo previsto. Fácil: fonte única, 3 plantas; médio: estoque limitado; difícil: duas fontes e demandas diferentes.
- Vitória: todas plantas recebem água suficiente, sem ultrapassar capacidade. Prêmio: raízes temporárias ou recarga. Testar ciclos, demandas, capacidade e planta isolada.

### MP09 — Labirinto Arcano (`arcane_maze`)

**Objetivo:** conduzir uma esfera à saída de uma grade.
- Controle de quatro direções por swipe, setas ou botões; um movimento por célula. Paredes impedem avanço sem consumir ação.
- Fácil: caminho simples; médio: limite de movimentos; difícil: chaves, portas e caminhos alternativos. Exibir recursos restantes.
- Gerar labirinto conectado, verificar caminho por BFS; com chaves, validar estados posição+inventário. Usar orçamento compatível com comprimento da solução.
- Vitória: alcançar saída com objetivos obrigatórios coletados. Prêmio: revelar próximas peças. Testar colisão, saída, limite, chaves e reset.

### MP10 — Runas Amaldiçoadas (`cursed_runes`)

**Objetivo:** acender todas as runas. Cada toque alterna a própria célula e vizinhas ortogonais.
- Grade 3×3 inicialmente, depois 4×4/5×5. Indicar efeito do toque antes da confirmação no tutorial.
- Gerar configuração partindo de estado resolvido e aplicando movimentos legais, garantir que não terminou resolvida. Aceitar quaisquer sequências que atinjam todas acesas.
- Vitória: todas acesas. Prêmio: pontos/recarga. Testar bordas, comutatividade, toggles duplos, solução de geração e vitória.

### MP11 — Peça Intrusa (`odd_piece`)

**Objetivo:** identificar o símbolo que viola uma regra visível ou dedutível.
- Mostrar sequência/conjunto simultaneamente, sem ocultar. Ex.: todos têm quatro lados exceto um triângulo, ou padrão ABAB com uma violação.
- Tocar no intruso. Feedback explica a regra em uma frase, mesmo após erro.
- Banco de regras curado; assegurar exatamente um intruso em relação à regra apresentada. Evitar ambiguidades perceptuais ou culturais; dificuldade aumenta por atributos e padrões, não só tempo.
- Vitória: acertar 2–3 rodadas. Prêmio: pontos. Testar unicidade do alvo e pistas legíveis.

### MP12 — Coroa Simétrica (`symmetric_crown`)

**Objetivo:** completar metade de figura espelhada.
- Grade com eixo vertical/horizontal indicado. Uma metade fixa é referência; lado editável começa incompleto. Tocar alterna célula ou símbolo.
- Validar por coordenadas espelhadas e tipo de símbolo, sem espelhar indevidamente símbolos direcionais (mostrar regra). Fácil 4×4, médio figuras irregulares, difícil dois eixos ou símbolos orientados.
- Vitória: lado editável reproduz reflexão da referência. Prêmio: escolha próxima peça ou pontos. Testar eixo central, bordas, símbolo orientado e célula fixa.

### MP13 — Portal das Sombras (`shadow_portals`)

**Objetivo:** conectar pares de portais sem cruzar caminhos.
- Pares numerados/com símbolos, grade ortogonal, caminhos ocupam células; tocar início e arrastar até par, com alternativa toque-a-toque. Permitir desfazer segmento.
- Não atravessar obstáculo, outro portal ou caminho já ocupado. Preencher todas as células apenas se objetivo explícito.
- Gerar pares a partir de caminhos não cruzados ou usar níveis curados; validar solução com busca limitada. 3 pares fáceis, 4–5 médios, obstáculos nos difíceis.
- Vitória: todos pares conectados, regras de ocupação satisfeitas. Prêmio: cristais/pontos. Testar cruzamento, reinício, pares incorretos, toque fora.

### MP14 — Gravidade Perdida (`lost_gravity`)

**Objetivo:** levar cristal à saída mudando a direção da gravidade em um tabuleiro.
- Grade com paredes, cristal e alvo; tocar setas gira direção em 90° ou escolhe direção disponível. Cristal desliza até obstáculo, com animação puramente visual; resultado é lógico e consistente.
- Se houver poços, indicar perigo e oferecer reinício; alvo precisa ser atingido conforme regra explícita (parada no alvo por padrão). Limite de mudanças apenas níveis avançados.
- Gerar níveis verificáveis via BFS em estado posição+gravidade+objetos quando aplicável. Nenhuma dependência da física de frame para vitória.
- Prêmio: benefício arcano, não alterar gravidade da arena sem aprovação. Testar borda, bloqueio, poço, parada, solução.

### MP15 — Grimório Rasgado (`torn_grimoire`)

**Objetivo:** reconstruir uma ilustração original do jogo por peças.
- Mostrar bandeja de fragmentos e grade. Arrastar/tocar para trocar ou encaixar. Prévia reduzida visível no fácil; manter referência opcional nos demais para não virar outro puzzle de memória.
- Fácil 2×3; médio 3×3; difícil 4×4, rotação opcional ensinada previamente.
- Gerar a partir de imagem única aprovada; evitar regiões indistinguíveis que criem soluções visualmente equivalentes não reconhecidas. Aceitar equivalências verificadas, ou usar recortes marcados nas bordas.
- Vitória: imagem reconstruída corretamente. Prêmio: baú, fragmento cosmético ou pontos. Testar troca, borda, imagens equivalentes, reset.

### MP16 — Forja Ancestral (`ancestral_forge`)

**Objetivo:** regular três indicadores em faixas-alvo simultaneamente.
- Indicadores fictícios de calor, pressão e fluxo mágico, escala 0–100. Botões +/− grandes; mudar um controle ajusta valores conforme regra explícita. Ex.: calor sobe ao ativar fogo, fluxo pode cair por uma unidade.
- Mostrar faixa aceitável e regras de interação no tutorial. Modo fácil independente; médio e difícil com acoplamento conhecido, limites de ações ou estabilidade por 1 s.
- Gerar a partir de estado alcançável e verificar por busca discreta/nível fixo. Não usar tarefas de precisão frustrante nem cálculos escondidos.
- Vitória: todos os indicadores nas faixas. Prêmio: reforço temporário. Testar clamps, acoplamento, estabilidade e acessibilidade.

### MP17 — Proteja o Cogumelo (`protect_mushroom`)

**Objetivo:** posicionar pequenas barreiras para bloquear trajetórias de esferas e proteger criatura.
- Pequena arena independente. Mostrar trajetória prevista; estoque de 2–5 barreiras, posições discretas e rotações permitidas. Jogador monta, depois confirma simulação.
- Usar trajetória lógica simples e determinística no minipuzzle ou simulação isolada autoritativa com configuração fixa; não misturar mundo físico da torre.
- Vitória: todos os projéteis da sequência são desviados/bloqueados e cogumelo intacto. Possibilidade de repetir sem perda de recursos da campanha.
- Fácil: uma trajetória; médio: duas; difícil: ricochetes previsíveis. Prêmio: escudo. Testar colisões, múltiplos projéteis, solução de referência e isolamento.

### MP18 — Caminho do Cavaleiro (`knight_path`)

**Objetivo:** visitar todas as células requeridas uma única vez e alcançar a chegada.
- Grade, início e fim, células obrigatórias, obstáculos. Movimento por vizinhança ortogonal por padrão. Variante de salto em L só quando ensinada; não confundir nome com regra implícita de xadrez.
- Tocar próxima célula ou arrastar caminho. Desfazer último passo sem penalidade.
- Geração: construir percurso simples válido e apresentar as células correspondentes, ou banco de mapas validados. Fácil 3×3, médio 4×4, difícil obstáculos e desvios.
- Vitória: caminho legal, cada célula obrigatória exatamente uma vez, chegada atingida. Prêmio: próxima peça/ pontos. Testar revisita, salto ilegal, caminho incompleto e undo.

### MP19 — Ordenação Elemental (`elemental_sort`)

**Objetivo:** separar cristais e pedras por elemento em recipientes.
- Recipientes com capacidade de 3 ou 4 símbolos; tocar origem e destino transfere topo (ou grupo contíguo conforme regra exibida), para recipiente vazio ou topo compatível.
- Gerar estado por embaralhamento reversível que preserve uma solução de regras reais, ou validar com busca; não embaralhar arbitrariamente.
- Fácil 3 elementos + recipientes auxiliares; médio 4; difícil 5 e menos espaço livre. Usar forma/ícone/nome, além da cor.
- Vitória: cada recipiente não vazio contém somente o elemento indicado, todos cristais conservados; se recipientes sem rótulo, cada elemento agrupado conforme objetivo.
- Prêmio: pontos ou escolha da próxima peça. Testar capacidade, movimentação ilegal, invariantes de inventário, sequência válida/alternativa.

## 5. Puzzles físicos: fases de jogo

Reutilizar o mundo físico autoritativo e materiais existentes. Diferenciar fase especial de minipuzzle em grade. A validação deve acontecer na simulação, nunca por animação ou posição informada pelo cliente. Criar modos/objetivos configuráveis em StageDefinition ou equivalente atual. Usar objetivos claros e pequenas arenas inicialmente, com teto de corpos ativos. Não alterar a vitória/derrota das três fases atuais.

### PF01 — Ponte do Abismo

- Arena com plataformas em lados opostos, precipício, 8–15 peças propostas; encaixe livre, sustentar estrutura. Avisar quando ponte está pronta para teste; qualquer caminho físico válido pode passar.
- Fase de construção → botão testar (quando condições mínimas atendidas) → cristal/carga atravessa por movimento controlado e colide com a estrutura → estabilidade final.
- Vitória: carga alcança área de destino sem cair, ponte mantém conexão física útil e estabilidade por 3 s; avaliar suporte real pelo movimento, não exigir formato específico.
- Derrota: esgotar limite de peças perdidas, carga cair ou falhar após tentativas configuradas. Permitir reinício fácil.
- Mago: Fogo remove peça superior conforme habilidade existente; Gelo fixa; Natureza conecta; Arcano recupera última peça. Ajuste de alvos para ponte é mudança de design e deve ser aprovado.
- Dificuldade: distância maior, carga pesada, vento, plataforma móvel.
- Testes: ponte válida/alternativa, carga caída, peça no ar não conta, estabilidade, recomposição; rede replica mesma travessia.

### PF02 — Transporte do Cristal Real

- Cristal é corpo físico com peso/frágil; objetivo é levá-lo do berço inicial à zona de recepção construindo rampas, plataformas, usando cogumelos e poderes disponíveis.
- Dano por impacto definido por velocidade/impulso relativo com limiar e cooldown por colisão; UI mostra resistência. Pequenos contatos não punem.
- Jogador pode testar trajetória e reiniciar; não exigir peça ou mago único. Vitória quando cristal inteiro alcança receptor e permanece estável por tempo configurado.
- Derrota: cristal destruído ou perdido; fila/perdas esgotadas conforme regras da fase.
- Variações: gelo escorregadio, cogumelo elástico, vento, dois cristais de pesos distintos.
- Teste: dano leve/pesado, sem dano múltiplo no mesmo contato, objetivo único, cristal fora, solução alternativa, reconexão.

### PF03 — Torre Invertida

- Pedestal superior e gravidade invertida; spawn e movimento coerentes com direção, peças sobem; runa alvo abaixo. Ensinar em fase sem evento.
- Vitória: atingir alvo em eixo de construção invertido, peças assentadas, estabilidade pelo tempo proposto. Ajustar medição de altura, limites de perda, câmera e feedback para novo referencial.
- Avançado: mudanças anunciadas de gravidade, nunca troca inesperada que torne perda inevitável. Parâmetros controlados por simulação/servidor e separados do cooldown do Arcano.
- Teste: posição do spawn, perdas na borda correta, altura inversa, estabilidade, mudança de direção, isolamento de salas.

### PF04 — Torre de Precisão

- Construir até altura exigida respeitando uma faixa vertical de largura visível; fila de formatos variados. Avaliar contorno de peças assentadas, não apenas centro geométrico.
- Peças em queda não violam regra por cruzar temporariamente o limite. Quando assentadas fora, oferecer sinal e intervalo de correção antes da falha ou exigir correção para validar vitória.
- Vitória: altura-alvo, limites respeitados, estabilidade; bônus por economia de peças. Difícil: faixa estreita, materiais escorregadios e vento.
- Teste: contorno fora com centro dentro, peça caindo, tolerância de borda, solução válida, resultado com estabilidade.

### PF05 — Cerco dos Cogumelos

- Construir proteção em torno de cristal/núcleo. Separar fase de preparação e ondas; 3 ondas iniciais propostas. Entre ondas, repor peças limitadas.
- Cogumelos hostis lançam projéteis previsíveis, sinalizados. Materiais têm resistência/aderência, colisões causam dano à proteção e núcleo. Não incluir inimigos complexos além da necessidade do MVP.
- Solo: mesma pessoa constrói e usa magia. Rede: turnos de construção; demais podem usar habilidade própria. Não exigir quatro magos distintos.
- Vitória: núcleo permanece intacto ou com HP > 0 ao fim da última onda. Derrota: HP zero. Feedback de dano, próxima onda, recursos restantes.
- Teste: ataque bloqueado, dano do núcleo, reposição única, vitória, derrota, reconexão no meio da onda.

### PF06 — Templo Inundado

Água sobe em taxa anunciada. Construir plataformas para elevar carga/personagem até saída; na implementação inicial usar carga/cristal para evitar criar plataforma de personagem desnecessária. Gelo pode congelar água apenas após mecânica aprovada; solo deve ser solúvel sem Gelo por construção normal. Vitória: objetivo seco na saída; falha se carga submergir além de tolerância. Testar nível de água, colisão, caminho alternativo e reset.

### PF07 — Balança Física Ancestral

Versão física da MP02. Plataforma rotativa em eixo, blocos com massa real e braço de alavanca. Distribuir pesos para ficar no intervalo de inclinação e velocidade angular por 3 s. Mostrar limites e não requerer equilíbrio matemático exato; nível tem exemplos solúveis. Recompensa: abrir passagem. Testar massas, torque, tolerância, peças em movimento.

### PF08 — Cristais Arcanos

Construir posições e espelhos que direcionam energia a runas, unindo construção física e rastreamento lógico/geométrico de feixe. Só considerar peças estabilizadas como espelhos válidos; atualizar feixe quando transformação muda significativamente. Aceitar qualquer percurso válido. Vitória: receptores corretos iluminados por intervalo curto. Testar obstrução, ciclos, espelhos posicionados, custo de atualização.

### PF09 — Torre da Tempestade

Construir durante vento anunciado, plataformas móveis e relâmpagos representados por áreas de impacto sinalizadas. Começar com vento existente; introduzir eventos um a um. Vitória: altura e estabilidade; não criar desastres inevitáveis. Testar período/fase do vento, aviso, mitigação possível, estabilidade e configuração de efeitos reduzidos.

### PF10 — Ruínas Vivas

Construir uma passagem ou torre sobre suportes orgânicos que crescem/mudam em momentos sinalizados. Usar raízes para reforçar/conectar; jogadores sem Natureza dispõem de pontos de ancoragem equivalentes ou suporte padrão da fase. Vitória: estrutura sustenta carga por tempo-alvo. Testar apoios, ligações, retirada de suporte, alternativa sem Natureza.

## 6. Eventos emergenciais durante o gameplay

Não são o mesmo que puzzles de painel. Eventos devem ser sinalizados com antecedência, ter contramedidas, respeitar limites de frequência e não coincidir inicialmente com outro evento ou puzzle difícil. Duração proposta 10–45 s. Não forçar o uso de um mago específico.

| Evento | Objetivo e regras principais |
|---|---|
| Peça amaldiçoada | Destacar peça assentada que precisa ser removida/neutralizada sem derrubar torre; oferecer ação alternativa à explosão |
| Sobrecarga | Carga temporária deve ser suportada pela torre por intervalo curto |
| Terremoto | Vibração moderada anunciada; construir ou reforçar antes/depois; efeitos visuais reduzíveis |
| Gravidade invertida | Aviso e preparação, troca limitada; apenas após ensino de PF03 |
| Resgate | Sustentar/proteger pequena criatura/carga contra queda |
| Carga preciosa | Transportar cristal frágil até zona segura |
| Peça proibida | Durante alguns turnos, forma específica indisponível; fila deve continuar solúvel |
| Maldição do silêncio | Período curto sem magia, com alternativa física e sem perder cooldown injustamente |

Prêmios: conforme evento, pontos, uma peça ou recarga. Eventos que falhem não devem encerrar uma fase normal automaticamente, salvo objetivo explícito. Validar estado, temporização, interação com turno e término.

## 7. Materiais e interações elementais

### 7.1 Materiais

Madeira, pedra, gelo e cogumelo já são registrados no MVP. Os demais requerem protótipo separado e autorização de escopo. Usar Resources de definição, centralizar parâmetros e distinguir massa do peso lógico de MP02.

| Material | Comportamento proposto | Contrapartida e notas |
|---|---|---|
| Madeira | Leve, boa aderência | Resistência menor; inflamabilidade somente após sistema de dano |
| Pedra | Pesada/resistente | Sobrecarga estruturas |
| Gelo | Escorregadio | Atrito reduzido; derretimento futuro |
| Cogumelo | Leve, elástico (bounce 0,55 registrado) | Pode lançar peças vizinhas |
| Borracha | Amortece impactos | Deformação/bounce ajustados para não duplicar cogumelo |
| Metal/magnético | Resistente, atrai/repele quando previsto | Peso alto; força com limite de raio e intensidade |
| Cristal | Conduz energia | Vulnerável a impacto forte |
| Raízes | Conectam estruturas | Resistência/alcance/duração limitados |
| Nuvem mágica | Sustentação/levitação temporária | Expiração anunciada |
| Pedra fantasma | Alterna sólido/intangível | Transição segura; nunca materializar dentro de outro corpo sem tratamento |
| Explosivo | Remove obstáculos próximos | Raio limitado, aviso, não confundir com item real |
| Pedra gravitacional | Campo local de gravidade | Limites, indicador e isolamento por sala |

### 7.2 Evolução dos magos (não substituir o kit atual sem aprovação)

| Mago | Expansões futuras |
|---|---|
| Fogo | Derreter obstáculos de gelo, ativar mecanismos térmicos, explosões controladas |
| Gelo | Congelar água/superfícies, imobilizar peças, estabilizar estruturas |
| Natureza | Raízes de ancoragem, pontos de apoio, reforço de estruturas |
| Arcano | Teleporte de peças, levitação, alterações locais de gravidade |

### 7.3 Combos elementais opcionais

| Combo | Resultado de design |
|---|---|
| Fogo + Gelo | Vapor impulsiona plataforma ou carga por força limitada |
| Gelo + Natureza | Raízes cristalizadas, reforço temporário |
| Fogo + Natureza | Destruição controlada de obstáculo orgânico |
| Arcano + Gelo | Plataforma levitada e estabilizada |
| Arcano + Fogo | Propulsão direcionada |
| Arcano + Natureza | Movimento de estrutura interligada |

Definir cada combo como interação validada de estados/efeitos com janela temporal configurável, custo/cooldown claros, duração e limites. O servidor identifica combinação, aplica uma vez e replica evento. Não depender de um jogador controlar dois magos ou exigir combinações na campanha solo; disponibilizar mecanismo de fase equivalente se obrigatório. Testar ordem, expiração, duplicação, empate, magos repetidos e latência. Começar somente após sistemas básicos estáveis.

## 8. Biomas e puzzles de chefes

| Bioma | Puzzles e modificadores temáticos | Chefe e objetivo |
|---|---|---|
| Floresta dos Cogumelos Rebeldes | Raízes móveis, irrigação, cogumelos trampolim, estruturas orgânicas, vento leve | Rei Cogumelo: construir até ponto fraco ou proteger cristal de ondas |
| Reino Subterrâneo | Cristais energéticos, pressão, desmoronamentos, blocos pesados | General Anti-Magia: desafios de física sem magia durante janelas anunciadas |
| Deserto | Areia movediça, espelhos solares, tempestades e plataformas que afundam | Faraó: direcionar feixes a receptores para desativar proteções |
| Reino Gelado | Superfícies escorregadias, gelo quebradiço, avalanches e temperatura | Dragão de Gelo: construção de abrigos e mecanismos térmicos acessíveis a todos |
| Fortaleza do Vazio | Portais, gravidade invertida, peças ilusórias | Espelho Vivo: simetria; Cavaleiro do Vazio: três etapas com gravidade/portais/combinação de desafios |

Chefes são futuro escopo. Puzzles de chefe devem ser objetivos visíveis de batalha; não esperar sequências exatas de ataque ou magias obrigatórias. Estrutura proposta: apresentar regra, permitir construção/resolução, abrir vulnerabilidade, repetir com uma complexidade nova e finalizar. Não implementar sistemas de combate inteiros no pacote de minipuzzles.

## 9. Multiplayer: puzzles cooperativos e fairness

| Puzzle cooperativo | Papéis/ações |
|---|---|
| Portal duplo | Acionar runas complementares com janela tolerante à latência |
| Torre compartilhada | Materiais distribuídos por jogador; transferência autorizada |
| Circuito dividido | Cada jogador controla uma região, visão compartilhada do circuito |
| Grimório incompleto | Pistas complementares por jogador; solução cooperativa, sem necessidade de voz |
| Cristal instável | Um mantém energia, outro resolve mecanismo; alternar papéis |
| Ritual dos elementos | Ativar símbolos em ordem comunicada; não depende de magos únicos |
| Caminho secreto | Um vê mapa, outro guia; ícones/pings ou pistas internas |

Adaptar a 1, 2, 3 ou 4 participantes conectados. Se alguém desconecta, redistribuir papéis/regiões ou pausar somente o puzzle para todos quando justo; nunca congelar a torre para só um cliente. Registrar algoritmo de redistribuição e comportamento do deadline antes de codificar. Para modo solo, substituir papéis por interação sequencial ou não sortear esses tipos.

### Protocolo e autoridade

- Servidor cria puzzle com instance_id exclusivo por partida, definition_id, dificuldade, seed (privada se revela segredo), estado público, status, revisões e deadline de clock monotônico.
- Cliente envia intenção pequena e validável: puzzle_action com instance_id, action_id único/monotônico por sessão, ação enum e payload limitado. Ex.: rotate_cell, place_piece, select_ingredient. Não enviar "ganhei", pontuação, solução secreta ou estado arbitrário.
- Não usar client_id como identidade confiável; associar ação à sessão conectada e às regras de papel/turno do servidor.
- Validar tipo, limites de tamanho/índices, versão, partida, status, prazo, rate limit, propriedade da peça/região e idempotência. Rejeições retornam motivo e estado autoritativo quando necessário.
- Serializar conflitos: ações de rotação concorrentes são aplicadas sequencialmente; peças arrastadas têm reserva/posicionamento autoritativo ou commit atômico. Mostrar feedback de conflitos sem travar.
- Estado público sincroniza mudanças de puzzle, aproveitando snapshots/eventos existentes; evitar enviar tabuadas completas a 20 Hz quando nada mudou. Não expor respostas secretas.
- Deadline é do servidor. Reconectar ao mesmo slot obtém estado público atual, papéis, prazo restante e status/recompensa. Revisões antigas podem ser rejeitadas quando ação depende de estado desatualizado; não perder conexões por erro de UI.
- Recompensa compartilhada concedida em transição atômica OPEN → SOLVED → REWARDED, guardada por (match_id, puzzle_instance_id) no estado da sala. Duplicatas nunca recarregam/pontuam novamente.
- Cancelar sessão em fim/reinício de partida; mensagens atrasadas são inválidas. Separar mundos e puzzles de salas.
- Manter compatibilidade de protocolo ou versionar mudanças com documentação. Não prometer internet pública: WSS/autenticação/hospedagem são fora do escopo atual sem autorização.

## 10. Recompensas e progressão

Não alterar os atuais +300/+500 da memória/ordenação sem aprovação. Recompensas novas são configurações por puzzle e fase. Sugestão inicial: uma recompensa mecânica principal por puzzle concluído; pontos adicionais somente se configurados, com teto por partida. Nunca empilhar efeitos indefinidamente.

| Recompensa | Semântica sugerida |
|---|---|
| Segunda chance | Recupera uma perda contabilizada (mínimo 0); não ressuscita corpo físico automaticamente |
| Reserva mágica | Acrescenta uma peça válida à fila, teto configurável |
| Visão do futuro | Revela até 3 próximas peças, sem mudar fila |
| Escudo real | Neutraliza um evento ambiental elegível; não ignora condição de derrota |
| Recarga elemental | Zera cooldown de habilidade elegível; em coop, regra compartilhada explícita |
| Bênção do equilíbrio | Reforço limitado e anunciado de estabilidade por alguns segundos; não aprova vitória falsa |
| Tempo arcano | Queda mais lenta das próximas peças por duração definida; servidor controla efeito |
| Escolha do rei | Escolher próxima peça entre opções válidas da fila/estoque; conservar contagem |
| Pontuação | Adicionar valor configurado pelo servidor/solo uma vez |
| Runa dourada | Colecionável cosmético da campanha, se coleção for aprovada |

Exemplos de parâmetros para prototipar, não regras finais: estabilidade 4–6 s; tempo arcano 1–2 peças; uma carga de escudo; recuperação de uma perda; fila +1. Efeitos devem expirar, não acumular infinitamente, tratar reinício e fim de partida. Documentar se iniciam imediatamente ou próxima fase. Persistir apenas o necessário, validar save e migrar versão conforme estrutura real.

### Estrelas

Preservar classificação existente de 1–3 estrelas por limiares. Para fases especiais, propor objetivos adicionais exibidos previamente, por exemplo: concluir; usar até 12 peças; finalizar em até 60 s ou manter estabilidade extra. Não alterar sistema atual global nem criar moedas monetárias sem aprovação. Moedas/cosméticos, caso aprovados, não devem ser exigidos para acessar puzzles básicos.

## 11. UX, arte e acessibilidade

- Usar arte original de direção v4: fantasia cartunesca pintada, pergaminho, madeira e pedra, cristais e runas. Manter proporções dos quatro magos, contorno e paleta coerentes. Não copiar assets ou interfaces de outros jogos. Registrar fontes, licenças e processo em ASSET_LICENSES.md.
- Painel de puzzle: nome funcional, objetivo curto, ilustração da ação quando necessária, tabuleiro com foco, indicador de progresso/tempo/tentativas, recompensa prevista, reiniciar/fechar quando permitidos. Sem textos decorativos que confundem.
- Mobile 1280×720 lógico com stretch existente, validar áreas seguras, orientação horizontal e resoluções menores. Controles grandes e espaçados; evitar gestos que conflitam com mover/girar/soltar na arena.
- Em multiplayer, painel lateral não modal deve deixar arena, turno e comunicação visíveis. Entrada do puzzle não vaza para controles da torre. Distinguir foco da arena e foco do painel.
- Mouse, teclado e toque: seleção, rotação, desfazer e confirmação acessíveis sem depender de hover. Drag-and-drop com alternativa toque-a-toque; cancelar ao sair sem consumir ação.
- Distinguir runas por forma + ícone + nome; usar textura/padrão/contorno, não apenas cor. Legibilidade, contraste, configurações de reduzir movimento, som, cronômetro flexível solo.
- Feedback: acertos com brilho/ícone/som discreto; erros explicando regra sem flashes intensos ou mensagens punitivas; sucesso mostra recompensa real e ação de continuar. Sons originais/ativos licenciados, volumes de UI existentes, respeitar mudo.
- Animações rápidas e interruptíveis; estado lógico não depende de conclusão de animação. Priorizar fluidez sobre partículas, especialmente na qualidade Baixa.

## 12. Arquitetura Godot e contrato de implementação

Antes de editar, ler AGENTS.md, GDD.md, BACKLOG.md, TEST_PLAN.md, MULTIPLAYER.md, PERFORMANCE.md, ART_DIRECTION.md, CHANGELOG.md, README e ADRs aplicáveis; executar testes existentes e conferir estrutura real. Não sobrescrever outras mudanças do usuário.

### 12.1 Estrutura sugerida (adaptar ao repositório)

```text
puzzles/
  core/
    puzzle_definition.gd
    puzzle_session.gd
    puzzle_manager.gd
    puzzle_registry.gd
    puzzle_reward.gd
  types/
    memory/
    circuit/
    balance/
    shape_matching/
    alchemy/
    logic_lock/
    reflex/
    mirror/
    ... (um módulo por tipo necessário)
  definitions/
  ui/
  rewards/
```

Não mover arquivos antigos nem introduzir camadas sem necessidade. Reutilizar Resource, sessões e painel atual. Separar vistas específicas somente quando controles são realmente diferentes.

### 12.2 Definição e sessão

**PuzzleDefinition** configurável (Resource ou equivalente): id estável, nome, descrição, versão da configuração, categoria/tipo, dificuldade, biomas elegíveis, suportes solo/co-op, jogadores mínimos/máximos, duração esperada e deadline opcional, tentativas, parâmetros de geração, recompensa, tutorial, peso de seleção (não confundir com peso físico).

**PuzzleSession:** estado em execução com instance_id, definition_id, match_id, seed, estado interno e projeção pública, start/deadline, status, tentativas e revisão. Métodos conceituais (preferir nomes reais do projeto): gerar(seed, definição), validar ação(estado, intenção), aplicar ação, verificar vitória/falha, resetar quando permitido, serializar estado público. Lógica pura testável sem cena e sem chamadas de rede.

**PuzzleRegistry/Manager:** resolução de tipo por id via catálogo pré-carregado autorizado, filtro de elegibilidade, bolsa de seleção, ciclo de vida e encaminhamento de ações. Não carregar scripts ou paths vindos de rede/save.

**Painéis:** apresentadores recebem estado e emitem intenções. Componentes compartilhados para cabeçalho, status, prêmio, ações. Evitar painel genérico gigante de ifs e código de regra duplicado no frontend.

**RewardService/adaptador:** traduz resultado validado em ações autorizadas sobre simulação e pontuação. Não conceder prêmio em clique, animação ou cálculo do cliente.

### 12.3 Ciclo de vida

```text
LOCKED → AVAILABLE → ACTIVE
ACTIVE → SOLVED → REWARDED
ACTIVE → FAILED / SKIPPED / CANCELLED
Em fim/reinício: qualquer sessão não terminal → CANCELLED
```

Transições válidas por regra de negócio, idempotência, cleanup de timers e sinais. Abrir/fechar painel não cria nova instância. No solo, pause/unpause sempre restaurado; em rede, temporização compartilhada. Não tomar estado de animação por estado de jogo.

### 12.4 Geração e dificuldade

- Seed reproduzível por partida para puzzles públicos; manter dados secretos privados online.
- Gerar a partir de solução conhecida ou validar com solver limitado. Para quebra-cabeças combinatórios, selecionar banco de níveis curados inicialmente se solver for caro.
- Testar múltiplas seeds; garantir solução, estado inicial não trivial, diversidade e limites de tempo. Fallback fixo se geração falha; nunca loop infinito.
- Expor configuração via Resources, não números dispersos. Validar limites de grade, tipos, estoques e recompensa antes de iniciar.
- Registrar métricas sem informação sensível: tipo, dificuldade, conclusão, tempo, desistência, erros, FPS. Usar playtest para ajustar dificuldade, não implementar telemetria online sem aprovação.

### 12.5 Performance

Baseline registrado em Xvfb/llvmpipe: 80 draw calls em arena vazia e 107–111 em estresse, PCK 950.072 bytes final Fase 3. Não usar esses números como FPS real de iPhone.
- UI atualiza quando estado muda; relógio visual em cadência moderada (ex. 10 Hz), não redesenhar todo painel por frame. Cache de sprites/peças; feixes recalculados sob demanda. Físicas em minipuzzles lógicos desnecessárias.
- Não adicionar efeitos fullscreen caros ou muitos nós animados. Reusar textura, atlas e componentes; descarregar cenas ausentes e limpar timers/sinais.
- Medir antes/depois no mesmo ambiente, resolução, configuração e cenários comparáveis: arena vazia, estresse, puzzle aberto, coop 4 jogadores e repetição de abertura/fechamento. Registrar média/p95 de frame quando possível, draw calls, RAM, PCK, CPU e tráfego.
- Critério proposto: sem regressão material sustentada na arena quando painel fechado; explicar custos medidos do painel aberto. Validar qualidade Baixa no iPhone XR real pelo usuário, sem alegar teste físico inexistente.
- Usar Godot Compatibility/export Web existente; nenhuma dependência que exija recursos indisponíveis no Safari.

## 13. Plano executável de entregas

Trabalhar em pequenas entregas verificáveis e registrar decisões. Não iniciar a Fase 4 automaticamente: se gate ainda pendente, entregar plano e solicitar aprovação da fase/escopo. Quando houver autorização, usar ordem sugerida abaixo.

| Ordem | Pacote | Resultado verificável |
|---:|---|---|
| 0 | Auditoria | Inventário do código atual, GDD atualizado, riscos, baseline de testes/performance, autorização/gate |
| 1 | Base modular | Registro, sessões, seleção, lifecycle, recompensa idempotente; memória/ordenação preservadas |
| 2 | P1 | MP01 Circuito, MP02 Balança, MP03 Encaixe, tutoriais e testes |
| 3 | P2 | MP04 Alquimia, MP05 Fechadura, MP06 Reflexo, MP07 Espelhos |
| 4 | Variedade | MP08–MP19 em lotes de 3–4; cada lote testado antes de avançar |
| 5 | Integração | Recompensas configuradas, seleção anti-repetição, catálogo por fase, save e UX |
| 6 | Multiplayer | Adaptar P1 primeiro, validar até 4 jogadores, reconexão, latência, idempotência; integrar demais compatíveis |
| 7 | Física | PF01 Ponte, PF02 Transporte, PF03 Invertida, PF04 Precisão, PF05 Cerco, um de cada vez |
| 8 | Expansão | PF06–PF10, eventos emergenciais, materiais novos, coop exclusivo, chefes e combos conforme escopo aprovado |
| 9 | Validação | Regressão, export Web, screenshots, performance comparável, dispositivo real e playtest |

**Não adiar a compatibilidade de rede até o final:** definir contrato e testar fluxo autoritativo a partir da base/P1; o pacote 6 amplia e fecha testes. Não criar as 19 mecânicas em uma alteração gigante nem implementar todo o plano antes de validar os primeiros três. Se um tipo ainda não suporta multiplayer, excluí-lo da seleção de rede até testes e não oferecer botão funcionalmente falso.

### Prioridades de impacto

| Item | Impacto esperado | Complexidade conceitual |
|---|---|---|
| Circuito, Balança, Encaixe | Muito alto | Baixa a média |
| Mais materiais | Muito alto | Média |
| Combos e eventos emergenciais | Muito alto | Média/alta |
| Puzzles de equilíbrio | Alto | Baixa/média |
| Eventos ambientais | Alto | Média |
| Puzzles de chefes | Muito alto | Alta |
| Portais/gravidade | Alto | Alta |
| Editor comunitário futuro | Muito alto | Muito alta; fora do MVP |

## 14. Testes, critérios de aceitação e gates

### 14.1 Testes automatizados mínimos

- Testes unitários de regras por puzzle: ação válida/inválida, limites, acerto/erro, derrota, vitória, reset, alternativas e invariantes descritos no catálogo.
- Geração: no mínimo 100 seeds reproduzíveis por dificuldade de cada gerador inicial (meta proposta), validando existência de solução, estado inicial, tamanho e recursos. Níveis fixos: validar todos.
- Integração solo: marco aos 40% de peça assentada, seleção não repetitiva, abertura/fechamento, pausa/resume, recompensa única, skip, reinício, fim de fase, save carregado/corrompido e migração pertinente.
- Pontuação: conservar fórmula existente e testar valores exatos; não dobrar +300/+500 nem incrementar perdas negativas.
- Integração rede: 1/2/3/4 jogadores, salas independentes, ação simultânea, magos repetidos, puzzle fora da vez permitido conforme regra, mensagem inválida, replay, rate limit, timeout, reconexão no meio do puzzle e após prêmio, host desconectado, atraso artificial de referência 150 ms e comportamento de prazo.
- Testes de simulação física: caminhos válidos, alternativos e falhos, estabilidade, colisões, carga fora, medição do objetivo em peças assentadas, condições de vitória/derrota sem corrida.
- Importação Godot headless, check-only de scripts e harness existentes. Não remover testes que falham para obter aprovação. Testar reabertura repetida de painéis, vazamento de sinais, export Web e servidor local.

### 14.2 Aceitação individual de puzzle

- [ ] Objetivo e primeira interação entendidos sem documentação externa.
- [ ] Solução alcançável e validada; alternativas legítimas aceitas.
- [ ] Interface pronta para toque, mouse e teclado; ícones + forma/nome.
- [ ] Feedback de erro, progresso, conclusão e recompensa real.
- [ ] Geração configurável ou nível fixo validado; nenhuma execução infinita.
- [ ] Não altera a arena/save/rede fora do contrato.
- [ ] Recompensa aplicada uma vez; desistência não bloqueia a campanha.
- [ ] Testes, screenshots e limite de performance documentados.
- [ ] Se anunciado em multiplayer: estado autoritativo, sincronização e reconexão testados.

### 14.3 Playtest e gate do pacote

Metas propostas: maioria dos cinco participantes entende o objetivo em até um minuto e conclui fase normal em até cinco minutos (metas herdadas); minipuzzles iniciais compreendidos em poucos segundos com tutorial. Registrar conclusão, desistência, tentativas, confusão e opinião de diversão. Ajustar em resposta ao feedback, não apenas por preferência do agente.

Validação com iPhone XR/Safari real: registrar modelo, iOS, browser, FPS típico/mínimo, toque, layout, áudio, estabilidade e desempenho com painel aberto/fechado; na qualidade Baixa e opcionalmente Alta. Partida LAN real com 2+ humanos, ideal 4, testar reconexão, puzzle e resultado. Testes headless e HTTP 200 não substituem browser/dispositivo real. Não declarar feito sem evidência.

Aprovação final do usuário decide continuidade. Sem acesso a aparelho ou repositório, documentar limitação e fornecer passos, não inventar resultados.

## 15. Entregáveis exigidos de qualquer agente

Antes de código: diagnóstico do repositório, diferenças entre este documento e estado atual, decisões pendentes, riscos e plano por pacote. Se conflito com regras existentes, preservar o que está aprovado e pedir decisão para mudança material.

Após cada pacote autorizado:
1. Código funcional e integrado, sem botões mortos ou mocks apresentados como produto.
2. Resources/catálogo configurado e níveis de demonstração reproduzíveis.
3. Testes automatizados + relatório com comandos, saídas, resultados e seeds.
4. Screenshots reais de cada puzzle em mobile paisagem e desktop, incluindo sucesso/falha quando aplicável.
5. Atualização de GDD, arquitetura, TEST_PLAN, BACKLOG, CHANGELOG, documentação multiplayer e de desempenho, sem remover decisões anteriores.
6. Build/export Web verificado no ambiente disponível; informar procedimento para testar no iPhone e limites.
7. Arquivos alterados e resumo de riscos, limitações, decisões de design não aprovadas e próximos passos.
8. Preservar trabalho pré-existente e regras de Git do repositório; não publicar, hospedar, gastar, instalar dependências pagas ou alterar serviços sem autorização.

### Definição de pronto

Um minipuzzle está pronto quando é jogável, compreensível, solucionável, integrado ao loop, premiado corretamente, visualmente coerente, testado e não causa regressão relevante. Um pacote está pronto quando os tipos incluídos cumprem essa definição e o agente apresenta evidências reais e pendências. Não confundir conceito ilustrativo, teste simulado e produto final.

## 16. Próxima ação para o agente leitor

1. Inspecione o projeto atual e confirme se o gate da Fase 4 foi aprovado.
2. Compare o estado real com a Seção 2. Identifique tipos já implementados e evite duplicação.
3. Produza plano para expansão da arquitetura e três puzzles P1: Circuito de Runas, Balança dos Ancestrais e Encaixe da Coroa.
4. Valide proposta de recompensa e tempo de cada um; registre critérios e casos de teste antes de codificar.
5. Quando autorizado, implemente em incrementos pequenos, com regressão e verificação Web após cada incremento.
6. Somente após P1 polido, siga os demais pacotes. Se o usuário autorizar todos, ainda preserve gates internos de teste e não pule etapas.
7. Entregue relatório honesto. Pergunte apenas decisões que bloqueiem trabalho ou modifiquem escopo/regras já aprovadas.

**Objetivo final:** Coroa em Ruínas deve se tornar um jogo de puzzles físicos e magia elemental com identidade própria. O jogador precisa improvisar, raciocinar, construir, cooperar e resolver desafios de maneiras diferentes — não apenas decorar runas.
