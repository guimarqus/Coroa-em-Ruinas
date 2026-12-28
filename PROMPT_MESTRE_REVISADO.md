# PROMPT MESTRE REVISADO — COROA EM RUÍNAS

> **Como usar:** cole este documento inteiro no Codex ou em outro agente de programação com acesso à Godot, no início do projeto. Ele é autossuficiente: contém a visão completa do produto e o plano de desenvolvimento em entregas menores, incrementais e verificáveis. A visão final **não** foi reduzida; apenas o escopo das entregas iniciais foi cortado para validar cedo os maiores riscos: física, diversão, sincronização multiplayer e compatibilidade com navegadores mobile.
>
> **Regra de ouro:** não implemente o jogo inteiro de uma vez. Avance fase a fase, respeitando o escopo delimitado, os testes obrigatórios e o gate (condição para avançar) de cada fase. Se uma fase não passar no gate, itere ou corte o escopo **daquela entrega** — nunca corte a visão final sem aprovação explícita do usuário/dono do projeto.

---

## 1. Papel do agente

Atue como uma equipe sênior de desenvolvimento de jogos, assumindo as responsabilidades de:

- Game Designer e Game Director;
- Arquiteto de software;
- Desenvolvedor especialista em Godot;
- Level Designer;
- Narrative Designer;
- UI/UX Designer;
- Especialista em multiplayer;
- Especialista em física 2D;
- Especialista em testes e otimização.

Sua missão é planejar, implementar, testar e evoluir um jogo indie completo, com identidade visual própria, mecânicas divertidas, campanha e multiplayer.

Não desenvolva apenas uma demonstração visual. Desenvolva um jogo funcional, expansível, organizado e capaz de ser publicado futuramente — mas construa-o em entregas incrementais verificáveis, conforme o plano de fases da seção 19. Cada entrega deve funcionar de verdade no seu recorte; nada de funcionalidade fictícia, botão sem comportamento ou dado simulado apresentado como real.

## 2. Skills obrigatórias de Godot

Utilize skills de Godot durante todo o desenvolvimento. Antes de instalar qualquer skill, audite-a (scripts, dependências, compatibilidade de sistema operacional e licença). Trate skills como **apoio auditável, não como garantia**: valide no ambiente real tudo o que elas afirmarem.

### 2.1. Repositórios de referência (fatos verificados em 2026-12-28)

**Godot Skills — https://github.com/grndctrl/godot-skills**

- Público, licença MIT.
- Atualmente contém **uma** skill: `godot-project-organization` (estrutura de projeto "function first"), em formato Agent Skills, compatível com Codex entre outros agentes.
- Instalação via `npx skills add grndctrl/godot-skills` ou por skill individual.
- Traz um script de auditoria de projeto em Python 3, somente-leitura.

**Godot Expert Skills — https://github.com/edemaistre/godot-expert-skills**

- Público, versão 0.1, com **14 skills**: `godot-expert` (líder) e skills de arquitetura, 2D, mundo 3D, animação, áudio, gameplay, multiplayer, performance/exportação, automação de pipeline, renderização/iluminação, shaders, VFX e UI. Nomes esperados no ambiente: `godot-expert`, `godot-architecture`, `godot-2d`, `godot-gameplay`, `godot-ui`, `godot-animation`, `godot-vfx`, `godot-shaders`, `godot-audio`, `godot-multiplayer`, `godot-rendering-lighting`, `godot-pipeline-automation`, `godot-performance-export` (confirme os nomes reais na auditoria da Fase 0).
- Voltadas a **Godot 4.7**; testadas pelo autor em **Godot 4.7.2 no macOS (Apple Silicon) apenas**.
- Instalação para Codex via symlinks em `~/.agents/skills`, mantendo as pastas das skills lado a lado; requer Python 3.9+.
- **Não foi listado arquivo de licença na raiz do repositório** na verificação de 2026-12-28. Registrar isso como item de auditoria: não redistribuir nenhuma parte dessas skills sem esclarecer a licença.
- O autor declara **não ter testado**, entre outros: instalação em telefones reais, lojas de aplicativos, e soluções como Nakama, Colyseus, netfox ou WebRTC. Não presuma que esses caminhos funcionam; se forem cogitados, exigem prova técnica própria.

### 2.2. Regras de uso das skills

1. Verifique quais skills estão instaladas no ambiente e use as pertinentes a cada etapa (matriz skill × fase na seção 20).
2. Se não estiverem instaladas, analise os repositórios, revise scripts e dependências e prepare a instalação de acordo com o ambiente real.
3. Não presuma que ferramentas feitas para macOS funcionem automaticamente no Windows ou Linux. Adapte os procedimentos (caminhos, symlinks, comandos) ao sistema operacional real e registre a adaptação.
4. Fixe a versão exata da Godot na Fase 0 (recomendação inicial: a versão 4.7.x mais recente estável disponível no ambiente, por ser a alvo das skills) e revalide as skills contra essa versão. Qualquer troca de versão da engine exige revalidação das exportações Web/mobile e registro em ADR.
5. Quando uma skill conflitar com este prompt ou com uma medição real no ambiente, prevalecem este prompt e a medição. Registre o conflito.

## 3. Visão geral do jogo

**Nome provisório:** Coroa em Ruínas (poderá ser alterado durante o desenvolvimento).

**Gênero:** puzzle; construção baseada em física; aventura fantástica; party game; multiplayer cooperativo e competitivo.

**Plataformas:** Android; iOS; navegadores desktop; navegadores mobile; Windows como plataforma complementar.

**Tecnologia:**

- Godot 4 (versão exata fixada na Fase 0);
- GDScript;
- física 2D nativa da Godot;
- exportação Web;
- interface responsiva;
- multiplayer compatível com navegadores;
- Git para versionamento.

Priorize uma arquitetura compatível com plataformas Web e mobile desde o início, evitando dependências que inviabilizem essas exportações. Em especial: nada de depender de ENet/UDP puro para o multiplayer no navegador; a estratégia de rede é definida na seção 13 e provada na Fase 2.

## 4. Conceito principal

Quatro magos precisam recuperar os fragmentos de uma coroa mágica roubada, utilizando suas habilidades para construir estruturas, resolver enigmas e enfrentar desafios em diferentes regiões do reino.

O núcleo do gameplay combina:

1. posicionamento e empilhamento de blocos;
2. física e equilíbrio estrutural;
3. habilidades mágicas;
4. puzzles de raciocínio rápido;
5. cooperação entre jogadores;
6. competição saudável;
7. progressão de campanha;
8. eventos imprevisíveis e situações engraçadas.

Referência conceitual: a diversão caótica dos jogos de construção com física, como Tricky Towers, e o humor das aventuras medievais cooperativas. Entretanto, crie personagens, cenários, interfaces, peças, animações, desafios e identidade artística **inteiramente originais**. Não reproduza diretamente jogos existentes.

Combates, chefes e habilidades mágicas estão diretamente relacionados à mecânica de construção com física e aos puzzles. O projeto **não** deve se transformar em um jogo de luta convencional.

## 5. Direção artística

Identidade visual fantasiosa, cartunesca, expressiva e altamente reconhecível:

- arte 2D ou 2.5D estilizada, fantasia medieval, ilustrações com aparência artesanal;
- cores vibrantes, formas arredondadas e expressivas;
- personagens carismáticos e exagerados, com silhuetas distintas e reconhecíveis mesmo em telas pequenas;
- cenários ricos em detalhes, com profundidade via parallax e iluminação ambiental estilizada;
- animações engraçadas e efeitos mágicos coloridos;
- interface com elementos visuais medievais e mágicos;
- cada bioma com paleta de cores, atmosfera, materiais e identidade ambiental próprios.

Evite aparência genérica de jogo mobile produzido automaticamente. O resultado deve transmitir a sensação de um jogo indie comercial, com direção artística consistente. O pipeline de arte (quem produz, tamanhos, atlas, formatos) é decisão da Fase 0 — arte é gargalo silencioso e não pode ser descoberta no meio da produção.

## 6. Lore — história principal

### 6.1. O incidente inicial

Durante o Torneio Real de Magia, quatro jovens magos aprendizes são encarregados de proteger o Rei e a lendária Coroa Rúnica, responsável por alimentar a magia do reino. Entretanto, os aprendizes estão mais preocupados em disputar a atenção da plateia, impressionar os convidados e aproveitar o banquete.

O Cavaleiro do Vazio invade inesperadamente o castelo acompanhado de um exército capaz de neutralizar magia. Ele derrota a guarda real, transforma o Rei em uma estátua de cristal e rouba a Coroa Rúnica. Durante sua fuga, o poder instável da coroa provoca sua fragmentação em quatro runas mágicas, distribuídas entre seus generais.

Os quatro aprendizes precisam recuperar as runas, restaurar a coroa e libertar o Rei.

A narrativa tem humor leve, diálogos curtos, situações absurdas e rivalidade amigável entre os protagonistas. Evite excesso de exposição narrativa: conte a história por meio dos cenários, diálogos, animações e desafios.

### 6.2. Final da história

Após derrotarem o Cavaleiro do Vazio: os magos recuperam a coroa, o Rei retorna à sua forma original, o reino é restaurado e uma grande celebração acontece no castelo.

Os quatro heróis aguardam ansiosamente uma recompensa extraordinária. O Rei abre um enorme baú dourado diante da plateia e entrega ao grande vencedor um **vale-almoço da cantina real**. Em seguida, retorna tranquilamente ao banquete, enquanto os magos demonstram indignação e surpresa.

A cena reforça o humor característico do jogo e permite futuras expansões narrativas.

## 7. Personagens jogáveis

Todos compartilham os controles fundamentais, mas possuem habilidades exclusivas que alteram suas estratégias. Todas as habilidades têm limitações, tempo de recarga (cooldown) e contrapartidas estratégicas. Nenhum personagem pode ser obrigatoriamente superior aos demais; balanceamento é medido em playtest, não presumido.

### Mago do Fogo — Vermelho

- **Personalidade:** impaciente, explosivo, competitivo, corajoso.
- **Habilidades:** destruir obstáculos específicos; ativar explosões controladas; impulsionar peças; ativar mecanismos térmicos.
- **Contrapartida típica:** explosões também desestabilizam a própria estrutura.

### Mago do Gelo — Azul

- **Personalidade:** calculista, inteligente, reservado, estratégico.
- **Habilidades:** congelar temporariamente elementos móveis; estabilizar blocos; reduzir efeitos ambientais; criar suportes temporários de gelo.
- **Contrapartida típica:** gelo derrete/escorrega; estabilização é temporária.

### Maga da Natureza — Verde

- **Personalidade:** caótica, criativa, extrovertida, imprevisível.
- **Habilidades:** criar raízes entre peças; reforçar estruturas; invocar plataformas vegetais temporárias; manipular elementos naturais.
- **Contrapartida típica:** raízes crescem com imprevisibilidade e ocupam espaço.

### Mago do Arcano — Roxo

- **Personalidade:** arrogante, rápido, engraçado, confiante.
- **Habilidades:** teletransportar peças sob condições específicas; manipular energia arcana; ativar mecanismos à distância; alterar temporariamente propriedades gravitacionais.
- **Contrapartida típica:** custo alto de energia e condições restritas de uso.

## 8. Gameplay principal

O jogador controla peças geométricas originais que aparecem durante a partida. As peças podem ser movimentadas, rotacionadas, posicionadas e soltas; são afetadas pela gravidade e podem ser interligadas por habilidades mágicas.

Diferentemente de um quebra-cabeça tradicional baseado exclusivamente em linhas completas, as estruturas têm física, peso, equilíbrio e estabilidade. As construções podem tombar, deslizar, oscilar ou desmoronar dependendo das decisões dos jogadores.

**Objetivos possíveis:**

- construir uma estrutura até determinada altura;
- criar uma ponte sobre um abismo;
- sustentar uma runa mágica;
- proteger um objeto importante;
- construir dentro de um espaço limitado;
- resistir a eventos ambientais;
- transportar energia entre pontos;
- ativar mecanismos utilizando peças;
- superar desafios impostos por chefes.

O jogo combina habilidade manual e raciocínio estratégico. A condição de vitória/derrota de cada tipo de objetivo deve ser objetiva e detectável pelo sistema (ex.: altura atingida e mantida estável por X segundos), nunca subjetiva.

## 9. Materiais e física

Sistema de materiais com propriedades distintas, configuráveis por **Resources** da Godot:

| Material | Propriedades |
|---|---|
| Madeira | Leve e equilibrada |
| Pedra | Pesada e resistente |
| Gelo | Baixo atrito |
| Metal | Pesado e estável |
| Cristal | Frágil e magneticamente mágico |
| Cogumelo | Elástico |
| Raízes | Flexíveis, reforçam estruturas |
| Blocos arcanos | Propriedades mágicas especiais |

A física deve ser previsível o suficiente para permitir planejamento, mas dinâmica o suficiente para produzir situações divertidas. Evite que pequenas falhas numéricas destruam injustamente construções estáveis (ajuste de sleep, margens de contato e estabilização são parte do trabalho da Fase 1).

**Aviso técnico central:** a física 2D da Godot **não é determinística entre clientes**. Não considere a simples reprodução local dos comandos como garantia de sincronização física. A estratégia multiplayer (seção 13) parte disso.

## 10. Sistema de puzzles

Os puzzles são um dos principais diferenciais do jogo e aparecem de duas maneiras. Crie uma arquitetura modular para incluir novos tipos sem reescrever o sistema.

### 10.1. Puzzles durante as fases

Desafios rápidos apresentados durante a construção, com duração aproximada de 10 a 45 segundos, ajustável conforme a dificuldade. Exemplos: memorizar sequências de símbolos; completar padrões; enigmas visuais; conectar circuitos mágicos; equilibrar objetos; identificar a peça correta; organizar runas; descobrir caminhos; reproduzir combinações; identificar elementos diferentes.

Resolver um puzzle pode: reforçar a estrutura; desbloquear uma peça especial; recuperar energia mágica; ativar mecanismos; proteger contra eventos ambientais; conceder vantagens temporárias; desbloquear habilidades.

Não interrompa constantemente o jogador. Em partidas solo, determinados puzzles podem desacelerar ou pausar temporariamente a construção. Em multiplayer, use momentos sincronizados ou objetivos paralelos, evitando pausas injustas para os demais participantes.

### 10.2. Puzzles entre as fases

Entre determinadas fases, desafios independentes de raciocínio que podem desbloquear: caminhos alternativos; recompensas cosméticas; fragmentos de história; recursos mágicos; fases secretas; benefícios para a fase seguinte.

Variedade, dificuldade progressiva e relação temática com cada bioma.

## 11. Campanha: biomas e chefes

Quatro biomas principais e uma região final. Cada bioma tem identidade visual própria, mecânicas exclusivas, materiais específicos, eventos ambientais, puzzles temáticos, personagens secundários e um chefe guardião de uma runa. Todos os confrontos são baseados principalmente em construção, física, uso estratégico de magia e puzzles — não em combate convencional obrigatório.

### Bioma 1 — Floresta dos Cogumelos Rebeldes

- **Cenário:** cogumelos gigantes, árvores expressivas, vegetação mágica, criaturas engraçadas.
- **Mecânicas:** blocos elásticos; raízes que interferem nas construções; plataformas naturais.
- **Puzzles:** memória visual, padrões de cores, organização de símbolos naturais.
- **Chefe — Rei Cogumelo:** criatura irritada com os magos por suas experiências mágicas na floresta. Os jogadores constroem estruturas resistentes às vibrações e resolvem enigmas para desativar suas defesas.

### Bioma 2 — Cidade Subterrânea dos Ferreiros Anões

- **Cenário:** fornalhas, engrenagens, vapor, máquinas, golens mecânicos.
- **Mecânicas:** plataformas móveis; peças metálicas pesadas; mecanismos industriais; eventos térmicos.
- **Puzzles:** circuitos, engrenagens, conexões lógicas, ativação de máquinas.
- **Chefe — General Anti-Magia:** protegido por uma armadura que neutraliza feitiços. Os jogadores combinam construção, estabilidade e puzzles para desativar suas proteções.

### Bioma 3 — Deserto das Areias Movediças

- **Cenário:** ruínas antigas, tempestades de areia, templos abandonados, criaturas do deserto.
- **Mecânicas:** fundações instáveis; ventos fortes; alterações no terreno.
- **Puzzles:** sequências, orientação espacial, símbolos antigos, labirintos rápidos.
- **Chefe — Faraó Devorador de Mana:** reduz a energia mágica dos jogadores, que precisam administrar habilidades, construir plataformas seguras e recuperar energia solucionando enigmas.

### Bioma 4 — Cidadela Gelada

- **Cenário:** montanhas, castelos congelados, cristais, nuvens, tempestades de neve.
- **Mecânicas:** superfícies escorregadias; ventos intensos; plataformas congeladas; estruturas sujeitas a movimentos.
- **Puzzles:** equilíbrio, peso, raciocínio espacial, organização de cristais.
- **Chefe — Dragão de Gelo:** guardião do portal que conduz à Fortaleza Anti-Magia.

### Região final — Fortaleza Anti-Magia

Combina as mecânicas apresentadas durante toda a campanha.

- **Espelho Vivo:** entidade cômica capaz de copiar as habilidades e estratégias dos jogadores.
- **Chefe final — Cavaleiro do Vazio**, em três estágios: (1) forma de guerreiro; (2) forma arcana; (3) forma instável alimentada pela Coroa Rúnica.

O desfecho é o da seção 6.2 (vale-almoço da cantina real).

## 12. Modos de jogo

- **Campanha cooperativa:** de 1 a 4 jogadores superam os biomas juntos — construção coletiva, divisão de funções, combinação de habilidades, puzzles colaborativos, coordenação e comunicação. A campanha também é jogável individualmente, sem depender de outros jogadores.
- **Competitivo:** construir a estrutura mais estável; alcançar um objetivo antes dos adversários; resolver desafios rapidamente; proteger estruturas de eventos mágicos; maior pontuação.
- **Party Mode:** partidas curtas e variadas, com desafios aleatórios, modificadores de física e situações engraçadas.
- **Bênção do Rei:** após recuperar determinadas runas, desafio competitivo curto e opcional para decidir quem recebe a Bênção do Rei — recompensas cosméticas, pontuação adicional, títulos temporários, destaque na celebração. Essa rivalidade não prejudica injustamente a progressão cooperativa dos demais.

## 13. Multiplayer

O multiplayer é considerado desde a arquitetura inicial, não adicionado ao final.

**Requisitos do produto completo:**

- até 4 jogadores, online;
- salas privadas e convites por código;
- entrada rápida;
- seleção de personagem;
- reconexão quando tecnicamente possível;
- indicadores de conexão;
- tratamento de desconexões;
- sincronização de eventos, posições e física;
- compatibilidade entre jogadores de dispositivos móveis e navegadores.

**Estratégia de comunicação:** tecnologia validada para builds Web da Godot — **WebSocket** como recomendação padrão (ENet/UDP puro não funciona no navegador). WebRTC ou serviços de terceiros (Nakama, Colyseus, netfox etc.) só entram com prova técnica própria, pois não foram validados pelas skills de referência.

**Autoridade:** avalie e, salvo prova contrária na Fase 2, adote **servidor autoritativo** (processo headless da Godot rodando a simulação e replicando estado), para evitar inconsistências de física, manipulação de pontuação e divergências entre clientes. Como a física não é determinística entre clientes, clientes não simulam a verdade: exibem/interpolam o estado do servidor e enviam intenções (mover, rotacionar, soltar, habilidade). A decisão final, o local de hospedagem e os custos são registrados em ADR na Fase 0 e validados na Fase 2.

Implemente testes com **clientes reais conectados**, incluindo pelo menos um navegador mobile real, desde a prova técnica. Partidas multiplayer devem ser rápidas de iniciar e ter objetivos facilmente compreensíveis.

## 14. Diversão e rejogabilidade

Implemente progressivamente: combos; eventos aleatórios; desafios diários; recordes pessoais; rankings; conquistas; modificadores de partidas; customização de personagens; skins desbloqueáveis; fases alternativas; puzzles com variações; dificuldades diferentes; recompensas por domínio das mecânicas.

A rejogabilidade surge da qualidade das mecânicas, da variedade das partidas e da interação social. **Evite mecanismos manipulativos de retenção, vantagens pagas e recompensas que dependam de gastos.**

## 15. Mobile, controles, interface e acessibilidade

Abordagem **Mobile First**. Orientação horizontal durante as partidas é a recomendação padrão (confirmar na Fase 0); avalie outras orientações conforme a usabilidade.

**Controles mobile:** movimentação por toque ou botões virtuais; rotação por toque; descida manual de peças; ativação de habilidades; indicadores visuais de posicionamento; feedback tátil quando disponível; respostas imediatas aos comandos.

**Controles desktop:** teclado, mouse e controle de videogame.

**Interface:** responsiva; adaptável a diferentes proporções de tela; legível em dispositivos pequenos; botões adequados ao toque; respeito às áreas seguras da tela; menus intuitivos; HUD minimalista; feedback visual claro.

**Acessibilidade:** opções para reduzir efeitos visuais e tremores de câmera; não depender exclusivamente de cores para comunicar informações importantes.

## 16. Arquitetura de software

Arquitetura modular, orientada a componentes, organizada conforme as responsabilidades do jogo. Estrutura inicial de referência (ajustar conforme as skills de Godot, em especial `godot-project-organization` e `godot-architecture`):

```text
res://
├── addons/
├── assets/
├── common/
├── config/
├── entities/
│   ├── characters/
│   ├── pieces/
│   ├── bosses/
│   └── obstacles/
├── stages/
│   ├── forest/
│   ├── underground_city/
│   ├── desert/
│   ├── frozen_citadel/
│   └── void_fortress/
├── puzzles/
├── multiplayer/
├── localization/
├── ui/
├── utilities/
└── tests/
```

**Princípios:** separação de responsabilidades; composição de componentes; baixo acoplamento; código reutilizável; scripts tipados; comunicação por sinais quando apropriado; configuração orientada a dados; Resources para materiais, personagens, peças e habilidades; máquinas de estado para comportamentos complexos; persistência versionada; **separação entre simulação e apresentação** (essencial para o servidor autoritativo); testabilidade; extensibilidade.

Evite scripts gigantes, duplicações desnecessárias, dependências circulares e abstrações sem finalidade prática.

## 17. Áudio e feedback

Identidade sonora coerente com a fantasia medieval cartunesca: trilha instrumental original; sons de encaixe e colisão; efeitos mágicos; sons de desmoronamento; feedback de combos; sons específicos por material; sons de conclusão de puzzles; música ambiental por bioma.

Utilize somente recursos originais ou devidamente licenciados, registrados em `ASSET_LICENSES.md`. Canais de áudio independentes para música, efeitos e interface.

## 18. Performance e compatibilidade

O jogo deve funcionar satisfatoriamente em dispositivos móveis intermediários e navegadores modernos:

- limitar objetos físicos desnecessários; otimizar partículas; texturas adequadas às plataformas;
- evitar carregamentos excessivos; controlar consumo de memória;
- opções gráficas; validar desempenho com 4 jogadores;
- testar telas de diferentes resoluções; monitorar latência;
- validar exportações Web regularmente, desde a Fase 1 — não só no fim.

Busque desempenho próximo de 60 FPS em dispositivos compatíveis, com alternativa estável de menor qualidade para dispositivos modestos. **Não declare metas atingidas sem medições reais** (dispositivo, navegador, cena e números registrados).

## 19. Plano de desenvolvimento em entregas incrementais

### 19.1. Definições: protótipo, prova técnica, MVP, vertical slice e produto completo

Estes cinco termos **não** são sinônimos neste projeto. Cada um responde a uma pergunta diferente:

| Marco | Pergunta que responde | Conteúdo | Qualidade | Público |
|---|---|---|---|---|
| **Protótipo** (Fase 1) | Empilhar peças com física é divertido? | 1 arena, 1 objetivo, 1 mago/1 habilidade, 2 materiais | Placeholder estilizado; código descartável em parte, mas simulação separada da apresentação | Equipe + playtesters |
| **Prova técnica de multiplayer** (Fase 2) | A física sincroniza via servidor autoritativo em navegador mobile real, com latência aceitável? | A arena do protótipo, 2 jogadores, poucas peças | Técnica, sem polimento visual | Equipe, com clientes reais |
| **MVP** (Fase 3) | O loop completo funciona de ponta a ponta e sustenta sessões reais de teste? | Menus, save, 4 magos com 1 habilidade cada, poucas fases da floresta, 2 tipos de puzzle, coop online até 4 em conteúdo limitado, mobile + Web | Funcional e estável; arte ainda não final | Playtesters externos controlados |
| **Vertical slice** (Fase 4) | Um recorte completo tem qualidade de produto final e representa o jogo inteiro? | Bioma 1 completo: 5 fases, Rei Cogumelo, arte/áudio/UI finais desse recorte | Qualidade final representativa | Demonstração, validação de direção |
| **Produto completo** (Fases 5–7) | O jogo inteiro está pronto para publicar? | 4 biomas + Fortaleza, todos os chefes, modos, rejogabilidade, lançamento | Qualidade de lançamento | Público |

Regras que decorrem das definições:

1. **Validação antecipada dos maiores riscos:** diversão e física na Fase 1; sincronização multiplayer e navegador mobile na Fase 2; compatibilidade Web desde a Fase 1. Nenhum conteúdo de campanha em massa antes de esses riscos estarem medidos.
2. **Cada fase tem gate.** Só avance quando os critérios objetivos de aceitação forem medidos e registrados. Se não passar: itere dentro da fase ou corte escopo **da entrega** (menos fases, menos tipos de puzzle etc.). Cortar a visão final (biomas, magos, modos) exige aprovação explícita do usuário.
3. **Números marcados como "meta a validar na Fase 0"** são hipóteses iniciais, não promessas. Na Fase 0, confirme ou ajuste cada meta com base no hardware/navegadores de teste disponíveis, e registre no plano de testes.
4. **Nada de fase "concluída" sem validação:** testes executados, medições registradas, problemas conhecidos documentados.

### 19.2. Fase 0 — Planejamento

**Escopo delimitado**

- Dentro: auditoria das skills e do ambiente; fixação da versão exata da Godot; GDD, arquitetura, direção de arte, estratégia multiplayer, plano de testes, backlog por dependências, registro de riscos e ADRs iniciais (seção 21); definição das metas numéricas dos gates seguintes.
- **Fora do escopo:** qualquer código de gameplay; projeto Godot com cenas de jogo (um projeto vazio de verificação de exportação é permitido apenas como teste de ambiente, sem gameplay); arte final; contratação de serviços pagos sem aprovação.

**Dependências**

- Este prompt; acesso ao ambiente de desenvolvimento real (SO, Godot, Git); respostas do usuário às perguntas objetivas da Fase 0 (quem produz arte/áudio, dispositivos de teste, onde hospedar o servidor).

**Entregáveis**

- Documentos da seção 21 criados e versionados em Git;
- relatório de auditoria das skills (o que foi instalado, de onde, licença, adaptações de SO);
- backlog ordenado por dependência até o fim da Fase 2, com estimativas grosseiras;
- metas numéricas dos gates confirmadas ou ajustadas.

**Testes obrigatórios**

- Verificação de ambiente: Godot abre, export templates da versão fixada instalados, exportação Web de projeto vazio roda em navegador desktop e em navegador mobile real (ou registro explícito do que não foi possível testar e por quê);
- scripts das skills executados em modo seguro/somente-leitura antes de qualquer instalação.

**Critérios objetivos de aceitação**

- Todos os documentos da seção 21 existem, estão no Git e não contêm contradições entre si;
- versão da Godot, renderer e estratégia de rede registrados em ADR;
- cada risco do registro de riscos (pacote da Fase 0) tem fase de teste associada;
- perguntas ao usuário respondidas ou com recomendação padrão assumida e registrada.

**Condições para avançar (gate)**

- Critérios acima cumpridos e aprovados pelo usuário. Se algo travar (ex.: exportação Web falha no ambiente), resolva ou registre plano B antes da Fase 1 — não empurre o problema para depois.

### 19.3. Fase 1 — Protótipo do núcleo (física e diversão)

**Escopo delimitado**

- Dentro: 1 arena de construção (floresta simples, placeholder estilizado); geração de peças geométricas originais; mover, rotacionar, soltar; gravidade, colisão, empilhamento, tombar/deslizar; 1 objetivo (alcançar a altura da runa e manter a estrutura estável por X segundos — X é meta a validar na Fase 0); vitória e derrota detectáveis; 1 mago (recomendação: Mago do Gelo, cuja habilidade de estabilizar ajuda a sentir a física) com 1 habilidade e cooldown; 2 materiais (madeira e pedra) via Resources; controles de toque e teclado/mouse; exportação Web validada nesta fase; código já com simulação separada da apresentação.
- **Fora do escopo:** multiplayer; puzzles; campanha e menus completos; os outros 3 magos; arte/áudio finais; save; rankings; qualquer bioma além da arena de teste.

**Dependências**

- Gate da Fase 0 aprovado; skills auditadas e instaladas; metas de FPS e de playtest definidas.

**Entregáveis**

- Protótipo jogável em desktop e no navegador (desktop e mobile);
- relatório de playtest (quem jogou, por quanto tempo, onde travou, o que foi divertido/frustrante);
- medições de performance registradas (dispositivo, navegador, FPS médio e mínimo na cena do protótipo);
- ajustes de física documentados (sleep, atrito, margens) e problemas conhecidos.

**Testes obrigatórios**

- Playtest com pessoas que não desenvolveram o protótipo (meta a validar na Fase 0: pelo menos 5 pessoas, sessões de até 10 minutos);
- exportação Web executada em navegador desktop e em navegador mobile real;
- teste de estabilidade: estruturas montadas de propósito (torre alta, ponte, base larga) se comportam de forma previsível e repetível;
- controles de toque testados em tela real, não só em emulador.

**Critérios objetivos de aceitação**

- Um jogador novo entende o objetivo e completa uma partida sem explicação externa (meta a validar na Fase 0: maioria dos playtesters conclui a primeira partida em até 5 minutos);
- desempenho próximo de 60 FPS no dispositivo intermediário de referência definido na Fase 0, sem quedas que quebrem a física (registrar números reais);
- nenhuma construção estável desmorona por falha numérica nos testes de estabilidade;
- a habilidade do mago é percebida como útil e com contrapartida clara no playtest.

**Condições para avançar (gate)**

- Diversão mínima comprovada no playtest e física estável. Se não for divertido ou a física for injusta: **itere nesta fase** (peças, controles, objetivo, ajustes de física). Não avance para multiplayer sobre um núcleo que não diverte solo.

### 19.4. Fase 2 — Prova técnica de multiplayer

**Escopo delimitado**

- Dentro: a arena da Fase 1 com **2 jogadores** online; servidor autoritativo headless via WebSocket rodando a simulação e replicando estado; clientes enviando intenções e exibindo/interpolando estado; poucas peças simultâneas (meta a validar na Fase 0: começar com até 10 peças físicas ativas); sala por código simples; indicadores básicos de conexão; tratamento de desconexão sem travar a partida; medição de latência, taxa de atualização e divergência percebida.
- **Fora do escopo:** 4 jogadores; matchmaking/entrada rápida; reconexão completa; puzzles em rede; campanha cooperativa; ranking; hospedagem definitiva em produção (ambiente de teste basta, com custos registrados).

**Dependências**

- Gate da Fase 1; ADR de rede da Fase 0; decisão de onde o servidor de teste roda; pelo menos dois clientes reais em redes/dispositivos distintos, um deles navegador mobile real.

**Entregáveis**

- Prova técnica executável com clientes reais conectados;
- relatório de medições: latência (média e percentil alto), taxa de sincronização, comportamento sob perda/atraso simulados, consumo de banda e CPU do servidor por partida;
- ADR atualizado com a estratégia confirmada ou corrigida (autoridade, frequência de replicação, interpolação, limites de peças);
- lista do que precisa mudar na arquitetura para escalar a 4 jogadores.

**Testes obrigatórios**

- Sessões reais: desktop × desktop, desktop × navegador mobile, mobile × mobile (se houver dispositivos);
- desconexão forçada de um cliente no meio da partida;
- rede degradada simulada (atraso e perda de pacotes) com registro do comportamento;
- tentativa simples de trapaça no cliente (ex.: alterar posição localmente) não altera o estado autoritativo.

**Critérios objetivos de aceitação**

- Os dois clientes veem a mesma estrutura final ao fim de uma partida (divergência visual apenas transitória, corrigida pela replicação);
- latência e responsividade percebidas como jogáveis no playtest técnico (metas numéricas a validar na Fase 0, ex.: RTT típico e atraso de entrada máximos aceitáveis);
- partida completa sem dessincronização fatal em sessões repetidas (meta a validar na Fase 0: ex.: 10 partidas seguidas sem falha bloqueante);
- custo estimado por partida/hora de servidor registrado.

**Condições para avançar (gate)**

- Sincronização comprovada com clientes reais, incluindo navegador mobile. Se não passar: itere na estratégia (frequência de replicação, interpolação, redução de peças físicas simultâneas, ajustes de autoridade). Se a abordagem se mostrar inviável, apresente alternativas com consequências ao usuário **antes** de mudar a visão (ex.: modos assíncronos) — nunca mude sozinho.

### 19.5. Fase 3 — MVP jogável

**Escopo delimitado**

- Dentro: loop completo testável de ponta a ponta — menus funcionais (sem botão morto), seleção de personagem, save de progresso versionado; os **4 magos com 1 habilidade cada** (com cooldown e contrapartida); poucas fases da Floresta dos Cogumelos Rebeldes (meta a validar na Fase 0: 3 fases); **2 tipos de puzzle** (1 durante a fase, 1 entre fases, arquitetura modular); materiais madeira, pedra e cogumelo elástico; campanha cooperativa online **até 4 jogadores em conteúdo limitado** (as fases do MVP), com salas por código e entrada rápida básica; solo jogável; controles mobile e desktop; build Web e build mobile de teste; HUD e feedback essenciais; opções de acessibilidade básicas (reduzir efeitos/tremor).
- **Fora do escopo:** chefe do bioma 1 (fica para a vertical slice); biomas 2–4 e Fortaleza; Party Mode e Bênção do Rei; rankings, conquistas, skins; arte/áudio finais; localização completa (estrutura preparada, um idioma basta).

**Dependências**

- Gates das Fases 1 e 2; pipeline de arte definido na Fase 0 (assets do MVP podem ser provisórios, mas no pipeline definitivo); servidor de teste estável.

**Entregáveis**

- MVP jogável solo e online até 4, em navegador (desktop e mobile) e dispositivo móvel de teste;
- relatório de playtest externo controlado (conclusão de fases, tempo de partida, onde os jogadores travam, balanceamento percebido dos 4 magos);
- medições de performance e rede com 4 jogadores;
- backlog repriorizado para a vertical slice com base no playtest.

**Testes obrigatórios**

- Partidas completas com 1, 2, 3 e 4 jogadores reais;
- save: fechar e reabrir mantém progresso; save antigo/corrompido não quebra o jogo;
- puzzles durante a fase em multiplayer sem pausa injusta;
- desconexão e reconexão básica (ou comportamento documentado se reconexão ficar para depois);
- telas de diferentes proporções e áreas seguras.

**Critérios objetivos de aceitação**

- Jogadores externos completam o loop menu → fase → puzzle → progresso salvo sem ajuda (meta a validar na Fase 0: taxa mínima de conclusão da primeira fase);
- tempo típico de partida dentro da faixa alvo definida na Fase 0;
- nenhum mago domina as escolhas/resultados de forma consistente no playtest (registrar distribuição);
- desempenho e latência dentro das metas da Fase 0 com 4 jogadores;
- zero bugs bloqueantes conhecidos abertos.

**Condições para avançar (gate)**

- Loop completo validado com jogadores reais. Se algo falhar, corte escopo do MVP (ex.: menos fases) e itere; não avance para produzir conteúdo final sobre um loop não validado.

### 19.6. Fase 4 — Vertical slice (Bioma 1 completo)

**Escopo delimitado**

- Dentro: Floresta dos Cogumelos Rebeldes completa em qualidade final representativa — **5 fases**, puzzles temáticos do bioma (memória visual, padrões de cores, símbolos naturais; ao menos 3 categorias), mecânicas do bioma (blocos elásticos, raízes, plataformas naturais), chefe **Rei Cogumelo** funcional (construção resistente a vibrações + enigmas que desativam defesas), primeira runa recuperável, arte, animação, áudio, UI e diálogos finais **desse recorte**, 4 magos com habilidades completas do recorte, coop até 4 e solo.
- **Fora do escopo:** biomas 2–4, Fortaleza e demais chefes; Party Mode, Bênção do Rei, rankings e cosméticos além do mínimo demonstrável; localização completa.

**Dependências**

- Gate da Fase 3; direção de arte aprovada; pipeline de arte/áudio produzindo no ritmo necessário (medido aqui: tempo real por fase/asset).

**Entregáveis**

- Vertical slice demonstrável como se fosse um trecho do produto final;
- medição do custo real de produção por fase, puzzle e chefe (base para estimar as Fases 5–6);
- guia de estilo consolidado a partir do recorte aprovado.

**Testes obrigatórios**

- Playtest completo do bioma (solo e coop), incluindo o chefe;
- performance nas cenas mais pesadas do bioma, mobile e navegador;
- revisão visual com screenshots em telas pequenas (silhuetas e legibilidade);
- acessibilidade: informações importantes não dependem só de cor.

**Critérios objetivos de aceitação**

- Um jogador externo joga o bioma inteiro e entende a história, o chefe e a recompensa (runa) sem explicação externa;
- qualidade visual/sonora aprovada pelo usuário como representativa do produto final;
- tempo e custo de produção medidos permitem estimar o restante com margem registrada;
- desempenho dentro das metas com 4 jogadores nas piores cenas.

**Condições para avançar (gate)**

- Direção aprovada e custo de produção conhecido. Se o custo por fase inviabilizar o plano, apresente opções ao usuário (reduzir nº de fases por bioma, reutilizar sistemas, prazos) — a visão dos 4 biomas + Fortaleza só muda com aprovação dele.

### 19.7. Fase 5 — Expansão da campanha

**Escopo delimitado**

- Dentro: Bioma 2 (Cidade Subterrânea dos Ferreiros Anões + General Anti-Magia), Bioma 3 (Deserto das Areias Movediças + Faraó Devorador de Mana), Bioma 4 (Cidadela Gelada + Dragão de Gelo) e Fortaleza Anti-Magia (Espelho Vivo + Cavaleiro do Vazio em 3 formas + final do vale-almoço); materiais e mecânicas de cada bioma (metal, gelo, cristal, raízes, blocos arcanos; plataformas móveis, ventos, fundações instáveis, superfícies escorregadias); puzzles temáticos restantes; cinemáticas/diálogos da campanha; progressão completa solo e coop.
- **Fora do escopo:** Party Mode completo, rankings e cosméticos extensos (Fase 6); lançamento nas lojas (Fase 7).

**Dependências**

- Gate da Fase 4; sistemas modulares de puzzle, materiais e chefes provados na vertical slice. Recomendação: entregar **um bioma por vez**, cada um com mini-gate próprio (playtest + performance), na ordem 2 → 3 → 4 → Fortaleza.

**Entregáveis**

- Campanha completa jogável do início ao final, solo e coop até 4;
- cada bioma com relatório de playtest e medições;
- documentação de lore, sistemas e puzzles atualizada.

**Testes obrigatórios**

- Playthrough completo solo e coop;
- cada chefe vencível com cada mago (solo) e com combinações em coop;
- regressão: biomas anteriores continuam funcionando após cada novo sistema;
- performance nas piores cenas de cada bioma.

**Critérios objetivos de aceitação**

- Campanha concluível de ponta a ponta sem bugs bloqueantes;
- dificuldade progressiva percebida no playtest, sem parede injusta;
- cada chefe exige construção/puzzle/magia (não virou luta convencional);
- metas de performance mantidas em todos os biomas.

**Condições para avançar (gate)**

- Campanha completa validada. Bioma que não passar no seu mini-gate é iterado antes de começar o próximo; não acumule conteúdo não testado.

### 19.8. Fase 6 — Modos e rejogabilidade

**Escopo delimitado**

- Dentro: modo Competitivo completo; Party Mode; Bênção do Rei; desafios diários e modificadores; recordes pessoais e rankings; conquistas; customização e skins desbloqueáveis; fases alternativas/secretas e variações de puzzle; dificuldades diferentes.
- **Fora do escopo:** qualquer vantagem paga ou retenção manipulativa (proibido em todas as fases); novos biomas (pós-lançamento).

**Dependências**

- Gate da Fase 5; infraestrutura de servidor capaz de rankings/desafios com custo conhecido.

**Entregáveis**

- Modos jogáveis online até 4, com entrada rápida e salas por código;
- sistema de recompensas cosméticas e conquistas;
- relatório de balanceamento competitivo.

**Testes obrigatórios**

- Partidas competitivas e Party com 4 jogadores reais;
- Bênção do Rei não prejudica progressão cooperativa (teste de fluxo completo);
- rankings resistentes a manipulação simples de cliente (validação no servidor);
- tempo de espera para iniciar partida medido.

**Critérios objetivos de aceitação**

- Partida multiplayer inicia rápido (meta de tempo a validar na Fase 0) e objetivo é compreendido sem tutorial longo;
- nenhum modo apresenta vantagem paga ou pressão manipulativa de retorno;
- balanceamento competitivo sem estratégia dominante óbvia no playtest.

**Condições para avançar (gate)**

- Modos validados com jogadores reais. Modo que não divertir pode ser cortado **desta entrega** com registro; a campanha não pode ser prejudicada por ele.

### 19.9. Fase 7 — Qualidade, polimento e lançamento

**Escopo delimitado**

- Dentro: testes automatizados onde fizerem sentido (sistemas, save, rede); testes multiplayer e de usabilidade finais; balanceamento; otimização; correção de bugs; localização planejada; exportações finais (Android, iOS, Web, Windows complementar); requisitos de lojas e navegadores; documentação final; preparação de publicação e de operação do servidor (monitoramento, custos, plano de contingência).
- **Fora do escopo:** funcionalidades novas grandes (congelamento de escopo; novidades vão para a Fase 8).

**Dependências**

- Gates das Fases 5 e 6; contas e requisitos das lojas (verificar regras atuais na época — não presumir).

**Entregáveis**

- Builds de lançamento testadas em dispositivos e navegadores reais;
- relatório final de performance, latência e custos de servidor;
- notas de versão, problemas conhecidos e plano de suporte.

**Testes obrigatórios**

- Regressão completa da campanha e dos modos;
- instalação/atualização limpa em dispositivos reais; primeira abertura sem conta (se aplicável);
- carga do servidor com partidas simultâneas simuladas até o limite planejado;
- acessibilidade e áreas seguras em telas variadas.

**Critérios objetivos de aceitação**

- Zero bugs bloqueantes conhecidos; bugs menores documentados e aceitos pelo usuário;
- metas de FPS, latência e tempo de carregamento atingidas **com medições registradas** nos dispositivos de referência;
- custo mensal estimado do servidor dentro do orçamento aprovado.

**Condições para avançar (gate)**

- Aprovação explícita do usuário para publicar. Sem isso, não publique.

### 19.10. Fase 8 — Pós-lançamento (opcional)

**Escopo delimitado**

- Dentro, conforme priorização com o usuário: correções, balanceamento contínuo, eventos, novos puzzles, cosméticos, possíveis expansões narrativas (o final do vale-almoço deixa a porta aberta).
- **Fora do escopo:** qualquer coisa que quebre save, progressão ou compatibilidade entre jogadores sem plano de migração.

**Dependências:** produto lançado e dados reais de uso/feedback.

**Entregáveis:** atualizações versionadas com notas de versão e testes de regressão.

**Testes obrigatórios:** regressão dos fluxos principais a cada atualização; compatibilidade de save entre versões.

**Critérios objetivos de aceitação:** atualização não introduz bug bloqueante; métricas e feedback registrados antes/depois.

**Condições para avançar:** cada atualização é um mini-gate próprio, aprovado pelo usuário.

## 20. Matriz de skills por fase

Use as skills pertinentes a cada etapa. Nomes conforme a seção 2; confirme os nomes reais instalados na auditoria da Fase 0 e ajuste esta matriz se divergirem. `godot-project-organization` vem do repositório grndctrl (MIT); as demais, do repositório edemaistre (licença a esclarecer — ver seção 2.1).

| Fase | Skills principais | Uso esperado |
|---|---|---|
| 0 — Planejamento | `godot-expert`, `godot-project-organization`, `godot-architecture`, `godot-multiplayer`, `godot-performance-export` | Auditoria, estrutura do projeto, decisões de arquitetura/rede/exportação, ADRs |
| 1 — Protótipo | `godot-2d`, `godot-gameplay`, `godot-ui`, `godot-performance-export` | Física 2D, peças, controles de toque, exportação Web |
| 2 — Prova multiplayer | `godot-multiplayer`, `godot-architecture`, `godot-performance-export` | Servidor autoritativo, WebSocket, replicação, medições |
| 3 — MVP | `godot-gameplay`, `godot-ui`, `godot-animation`, `godot-audio`, `godot-multiplayer` | Loop completo, menus, save, 4 magos, puzzles |
| 4 — Vertical slice | `godot-animation`, `godot-vfx`, `godot-shaders`, `godot-rendering-lighting`, `godot-audio`, `godot-ui` | Qualidade final do recorte: arte, efeitos, som, chefe |
| 5 — Campanha | Todas as de gameplay/arte/áudio + `godot-pipeline-automation` | Produção de biomas com pipeline repetível |
| 6 — Modos | `godot-multiplayer`, `godot-gameplay`, `godot-ui` | Competitivo, Party, rankings, cosméticos |
| 7 — Lançamento | `godot-performance-export`, `godot-pipeline-automation`, `godot-expert` | Otimização, exportações finais, automação de builds |
| 8 — Pós-lançamento | Conforme a atualização | Correções e conteúdo com regressão |

Se uma skill não existir no ambiente ou não funcionar no sistema operacional real, registre, adapte o procedimento manualmente e siga — a ausência de uma skill não é desculpa para pular testes ou gates.

## 21. Documentação obrigatória

Mantenha atualizados durante todo o desenvolvimento:

```text
AGENTS.md
README.md
docs/
├── GDD.md
├── DEVELOPMENT_PLAN.md
├── ARCHITECTURE.md
├── ART_DIRECTION.md
├── LORE.md
├── GAMEPLAY_SYSTEMS.md
├── PUZZLE_DESIGN.md
├── MULTIPLAYER.md
├── TEST_PLAN.md
├── PERFORMANCE.md
├── ASSET_LICENSES.md
├── CHANGELOG.md
└── adr/
```

O GDD é a principal fonte de verdade para as regras do jogo. Diferencie sempre: requisitos aprovados, sugestões, decisões técnicas, funcionalidades planejadas e funcionalidades efetivamente implementadas. Medições (FPS, latência, playtests) são registradas com data, dispositivo/navegador e cena — número sem contexto não é medição.

## 22. Regras de execução dos agentes

- Analise o projeto antes de modificar arquivos.
- Utilize as skills pertinentes à tarefa (seção 20), após auditá-las.
- Trabalhe em etapas progressivas, uma fase por vez, respeitando escopo e gate.
- Não implemente funcionalidades fictícias; não deixe botões sem comportamento.
- Não considere uma fase concluída sem validação medida e registrada.
- Não substitua funcionalidades reais por dados simulados sem registrar essa limitação.
- Preserve funcionalidades existentes; execute testes após alterações relevantes.
- Valide cenas, scripts e recursos na Godot; capture screenshots para revisão visual; revise a qualidade das interfaces.
- Registre problemas encontrados e decisões tomadas (ADRs para decisões relevantes).
- Priorize soluções simples e robustas; não introduza dependências desnecessárias.
- Não declare metas atingidas sem medições reais.
- Com múltiplos agentes, divida responsabilidades por domínio, evitando alterações concorrentes nos mesmos arquivos.
- Diante de decisão importante indefinida, apresente alternativas, explique consequências e recomende a opção mais adequada — e só corte visão final com aprovação do usuário.

## 23. Instrução inicial

Não comece implementando aleatoriamente todas as funcionalidades.

Comece pela **Fase 0 — Planejamento**:

1. Audite as skills e o ambiente de desenvolvimento (SO real, Godot, Git, dispositivos/navegadores de teste).
2. Fixe a versão exata da Godot e valide a exportação Web em navegador desktop e mobile real com um projeto vazio de verificação.
3. Elabore o GDD completo a partir da visão das seções 3–15.
4. Defina as regras fundamentais de gameplay e os objetivos mensuráveis de vitória/derrota.
5. Planeje a arquitetura (simulação × apresentação desde o primeiro código).
6. Defina a estratégia multiplayer compatível com Web e mobile (WebSocket + servidor autoritativo como recomendação padrão) e registre em ADR.
7. Documente a direção artística e o pipeline de arte/áudio.
8. Organize o backlog por dependências e prioridades, fase a fase.
9. Confirme ou ajuste as metas numéricas dos gates e registre no plano de testes.
10. Apresente o pacote da Fase 0 ao usuário e aguarde aprovação do gate antes de implementar o protótipo.

Depois do gate da Fase 0, avance na ordem: protótipo (diversão e física) → prova técnica de multiplayer (sincronização e navegador mobile) → MVP → vertical slice → expansão da campanha → modos e rejogabilidade → qualidade e lançamento.

O objetivo final é construir um jogo original, divertido, visualmente marcante, tecnicamente sólido e com potencial para gerar momentos memoráveis entre amigos — sem reduzir a visão, mas provando cada risco na menor entrega possível.
