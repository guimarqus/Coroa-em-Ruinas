# FASE 0 — PLANEJAMENTO · COROA EM RUÍNAS

Pacote de preparação da Fase 0, derivado do `PROMPT_MESTRE_REVISADO.md`. Esta fase produz **decisões, documentos e verificações de ambiente** — nenhum código de gameplay, nenhuma cena de jogo, nenhuma arte final. O objetivo é entrar na Fase 1 (protótipo) sabendo exatamente o que construir, com quais ferramentas, em quais dispositivos testar e quais números definem "passou no gate".

Data de preparação: 2026-12-28. Fatos sobre as skills verificados nessa data estão na seção 3; revalidar ao executar.

---

## 1. Objetivo e limites da fase

**Objetivo:** transformar a visão do prompt mestre em um plano executável e auditável: ambiente verificado, skills auditadas, documentos-base criados, decisões críticas registradas em ADR, riscos mapeados com fase de teste, backlog ordenado até o fim da Fase 2 e metas numéricas dos gates confirmadas ou ajustadas.

**Dentro do escopo**

- Auditoria das skills dos dois repositórios e do ambiente real de desenvolvimento;
- fixação da versão exata da Godot, renderer e estratégia de rede;
- criação dos documentos da seção 4, versionados em Git;
- registro de riscos, backlog e perguntas ao usuário (seções 6–8);
- verificação de exportação Web com projeto vazio (teste de ambiente, não gameplay).

**Fora do escopo (explicitamente)**

- Qualquer código de gameplay, cena de jogo ou protótipo — isso é a Fase 1, após o gate;
- arte ou áudio finais (apenas direção e pipeline);
- contratação de servidores, contas pagas ou serviços sem aprovação do usuário;
- instalação de skills sem auditoria prévia de scripts, dependências e licença;
- redução da visão final do jogo (biomas, magos, modos) — só com aprovação explícita do usuário.

**Duração:** a estimar após o checklist de ambiente; como referência inicial, tratar como um bloco curto e fechado (dias, não meses) — planejamento infinito é um risco, não uma virtude. Registrar a estimativa e o realizado.

## 2. Checklist de ambiente

Marcar cada item com resultado real (versões e comandos executados), não com suposição. Item que não puder ser verificado vira pendência registrada com plano, não silêncio.

### 2.1. Engine e ferramentas

- [ ] Sistema operacional real do ambiente de desenvolvimento registrado (Windows/macOS/Linux, versão, arquitetura);
- [ ] Versão exata da Godot fixada e registrada em ADR — recomendação padrão: **Godot 4.7.x mais recente estável disponível**, por ser a versão alvo das skills do repositório edemaistre (testadas pelo autor em 4.7.2/macOS). Se o ambiente só tiver outra 4.x, registrar a divergência e revalidar as skills;
- [ ] Godot abre sem erro e cria projeto vazio;
- [ ] Export templates da versão fixada instalados (Web, Android, iOS quando aplicável, Windows);
- [ ] Renderer definido — recomendação padrão: **Compatibility**, pela compatibilidade com Web e dispositivos móveis modestos (decisão na seção 5);
- [ ] Git instalado, repositório criado (local e, se houver, remoto), `.gitignore` adequado à Godot, primeiro commit com os documentos;
- [ ] Python 3 disponível (requerido pelas skills: script de auditoria do grndctrl é Python 3 somente-leitura; skills do edemaistre requerem Python 3.9+);
- [ ] Node/npx disponível **se** a instalação das skills for via `npx skills add` (alternativa: instalação manual auditada);
- [ ] Editor de código e fluxo de trabalho do agente (Codex ou outro) definidos: quem escreve, quem revisa, como os testes rodam.

### 2.2. Dispositivos e navegadores de teste

Definir o **dispositivo móvel intermediário de referência** (modelo, sistema, navegador) — é ele que ancora as metas de FPS e latência. Sem dispositivo de referência, meta numérica é chute.

- [ ] Navegador desktop de teste definido (nome e versão);
- [ ] Navegador mobile real de teste definido (aparelho físico, não só emulador);
- [ ] Segundo cliente para testes multiplayer futuros identificado (outro aparelho/rede);
- [ ] Projeto vazio exportado para Web e executado no navegador desktop;
- [ ] Mesmo projeto vazio executado no navegador mobile real (registrar tempo de carregamento e qualquer erro de console);
- [ ] Se iOS for alvo próximo: verificar requisitos atuais de build/exportação na época (não presumir regras de loja).

### 2.3. Registro

- [ ] Resultados do checklist salvos em `docs/TEST_PLAN.md` (ambiente) e decisões em `docs/adr/`;
- [ ] Pendências de ambiente listadas com responsável e plano B.

## 3. Auditoria das skills

Fatos verificados em 2026-12-28 — incorporar sem inventar além disso; revalidar na execução, pois repositórios mudam.

### 3.1. github.com/grndctrl/godot-skills

- Público, licença **MIT**;
- contém atualmente **uma** skill: `godot-project-organization` (estrutura de projeto "function first"), em formato Agent Skills compatível com Codex entre outros;
- instalação via `npx skills add grndctrl/godot-skills` ou por skill;
- traz script de auditoria de projeto em Python 3, **somente-leitura**.

**Auditoria a fazer:** ler a skill e o script antes de executar; rodar o script em projeto de teste e conferir a saída; confirmar que a estrutura "function first" conversa com a estrutura de pastas do prompt mestre (seção 16 dele) e registrar a estrutura adotada em `ARCHITECTURE.md`.

### 3.2. github.com/edemaistre/godot-expert-skills

- Público, **v0.1**, **14 skills**: `godot-expert` (líder) + arquitetura, 2D, mundo 3D, animação, áudio, gameplay, multiplayer, performance/exportação, automação de pipeline, renderização/iluminação, shaders, VFX e UI;
- voltadas a **Godot 4.7**, testadas pelo autor em **Godot 4.7.2 no macOS (Apple Silicon) apenas**;
- instalação para Codex via **symlinks em `~/.agents/skills`**, mantendo as pastas lado a lado; requer **Python 3.9+**;
- **nenhum arquivo de licença listado na raiz** na verificação de 2026-12-28 → item de auditoria obrigatório: usar localmente conforme os termos que forem esclarecidos; **não redistribuir** nenhuma parte sem licença clara;
- autor declara não ter testado, entre outros: instalação em telefones reais, lojas, Nakama/Colyseus/netfox/WebRTC → qualquer um desses caminhos exige prova técnica própria; não tratar como validado pela skill.

**Auditoria a fazer:** listar as 14 skills reais e seus nomes exatos; ler scripts e dependências de cada skill que for instalada; adaptar o procedimento de symlinks ao sistema operacional real (Windows pode exigir permissões/modo desenvolvedor ou cópia em vez de symlink — registrar a adaptação); testar cada skill instalada com uma tarefa pequena e verificável; registrar conflitos entre skills e o prompt mestre (prevalece o prompt e a medição real).

### 3.3. Resultado esperado da auditoria

Tabela simples em `docs/ARCHITECTURE.md` ou ADR próprio: skill · origem · licença · instalada? · adaptação de SO · validada em quê. Skill não auditada não entra no fluxo.

## 4. Documentos a produzir (conteúdo mínimo de cada um)

Todos versionados em Git. O GDD é a fonte de verdade das regras; os demais não podem contradizê-lo. Diferenciar sempre: aprovado × sugestão × decisão técnica × planejado × implementado.

| Documento | Conteúdo mínimo na Fase 0 |
|---|---|
| `AGENTS.md` | Regras de execução dos agentes (seção 22 do prompt mestre), matriz de skills por fase, comandos de teste/exportação do ambiente real |
| `README.md` | O que é o jogo, como rodar o projeto, versão da Godot, estado atual por fase |
| `docs/GDD.md` | Visão, núcleo de gameplay, objetivos e vitória/derrota mensuráveis, 4 magos (habilidades/cooldowns/contrapartidas), materiais, modos, progressão; escopo de cada marco (protótipo → produto completo) |
| `docs/DEVELOPMENT_PLAN.md` | Fases 0–8 com escopo, dependências, entregáveis, testes, critérios e gates (do prompt mestre), backlog ordenado, estimativas grosseiras |
| `docs/ARCHITECTURE.md` | Estrutura de pastas adotada, separação simulação × apresentação, sinais, Resources, máquinas de estado, persistência versionada, tabela de auditoria das skills |
| `docs/ART_DIRECTION.md` | Estilo cartunesco, referências, paleta do Bioma 1, silhuetas dos 4 magos, tamanhos/formatos/atlas, parallax, pipeline de produção e quem produz |
| `docs/LORE.md` | História completa: incidente, biomas, chefes, Espelho Vivo, Cavaleiro do Vazio (3 formas), final do vale-almoço, tom de humor, limites de exposição narrativa |
| `docs/GAMEPLAY_SYSTEMS.md` | Peças, física e ajustes de estabilidade, materiais (tabela de propriedades), habilidades e balanceamento inicial, eventos ambientais, pontuação/combos |
| `docs/PUZZLE_DESIGN.md` | Arquitetura modular de puzzles, tipos durante/entre fases, duração alvo (10–45 s), recompensas, regra de não-pausa injusta em multiplayer |
| `docs/MULTIPLAYER.md` | Estratégia: WebSocket + servidor autoritativo (recomendação padrão), o que o cliente envia (intenções) e recebe (estado), salas/código, desconexão/reconexão, limites e custos estimados |
| `docs/TEST_PLAN.md` | Ambiente e dispositivos de referência, metas numéricas dos gates confirmadas/ajustadas, roteiros de playtest, testes obrigatórios por fase, como registrar medições |
| `docs/PERFORMANCE.md` | Orçamentos iniciais (FPS, peças físicas simultâneas, partículas, memória, carregamento Web) marcados como metas a validar, e como medir |
| `docs/ASSET_LICENSES.md` | Regra de registro de todo asset/skill de terceiros: origem, licença, uso permitido; já incluir as skills auditadas (MIT do grndctrl; licença a esclarecer do edemaistre) |
| `docs/CHANGELOG.md` | Registro por entrega/fase, começando pela Fase 0 |
| `docs/adr/` | ADRs iniciais: versão da Godot; renderer Compatibility; rede WebSocket + servidor autoritativo; orientação horizontal; pipeline de arte; hospedagem do servidor de teste |

## 5. Decisões pendentes (com recomendação padrão)

Para cada decisão: recomendação padrão assumida se o usuário não se manifestar, registrada em ADR como "assumida, revisável". Decisão assumida não é decisão escondida: fica listada aqui e no ADR.

| # | Decisão | Recomendação padrão | Por quê / o que muda se for outra |
|---|---|---|---|
| D1 | Versão da Godot | 4.7.x mais recente estável no ambiente, fixada | É a versão alvo das skills; trocar depois exige revalidar exportações |
| D2 | Renderer | **Compatibility** | Melhor compatibilidade Web/mobile modesto; limita alguns efeitos visuais avançados |
| D3 | Transporte de rede | **WebSocket** | Funciona em navegador; ENet/UDP puro não funciona na Web |
| D4 | Autoridade da simulação | **Servidor autoritativo headless** (Godot sem interface rodando a física e replicando estado) | Física não é determinística entre clientes; evita divergência e trapaça simples. Custo: hospedar servidor |
| D5 | Onde hospedar o servidor (teste) | Máquina/VPS simples do próprio usuário ou serviço barato equivalente, só para teste nas Fases 2–3 | Produção e escala são decisão da Fase 7, com custos medidos antes |
| D6 | Orientação da tela | **Horizontal** nas partidas | Arena de construção e HUD respiram melhor; vertical exigiria redesenhar arena e controles |
| D7 | Mago do protótipo (Fase 1) | Mago do Gelo (estabilizar/congelar) | A habilidade ajuda a sentir e julgar a física, que é o risco da fase |
| D8 | Objetivo do protótipo | Altura da runa mantida estável por X segundos | Objetivo objetivo e detectável; X definido no GDD/test plan |
| D9 | Pipeline de arte | Definir na Fase 0: quem produz, estilo, tamanhos, atlas, formatos; placeholder estilizado até a vertical slice | Arte é o gargalo silencioso; descobrir o pipeline no meio da produção trava o projeto |
| D10 | Quem produz arte/áudio | **Pergunta ao usuário** (seção 8); sem resposta, assumir assets provisórios próprios/licenciados e registrar | Afeta custo, prazo e qualidade da vertical slice |
| D11 | Idioma inicial | Português; estrutura de localização preparada desde o MVP | Localização completa é Fase 7; retrofitar textos depois é caro |
| D12 | Monetização | Nenhuma vantagem paga nem retenção manipulativa (regra do prompt) | Se um dia houver monetização, só cosmética e com aprovação do usuário |

## 6. Registro de riscos

| Risco | Impacto | Mitigação | Fase em que é testado |
|---|---|---|---|
| Física 2D não determinística → clientes divergem | Multiplayer inviável ou injusto | Servidor autoritativo; clientes enviam intenções e interpolam estado; poucas peças na prova técnica | **Fase 2** (prova com clientes reais) |
| Núcleo de empilhar não é divertido / física injusta | Jogo inteiro perde a base | Protótipo mínimo antes de qualquer conteúdo; playtest com gente de fora; ajustes de sleep/atrito/margens | **Fase 1** |
| Performance em navegador mobile (CPU, memória, carregamento) | Público mobile/Web excluído | Renderer Compatibility; orçamentos de peças/partículas; exportação Web validada desde a Fase 1 em aparelho real | **Fases 1–2**, revalidado a cada fase |
| Latência torna o controle das peças frustrante | Coop/competitivo injogável | Medir RTT e atraso de entrada na Fase 2; interpolação; desenhar habilidades tolerantes a latência | **Fase 2** |
| Escopo de arte (4 biomas, chefes, animações) maior que a capacidade | Projeto trava em placeholder ou atrasa anos | Pipeline e custo por asset medidos na vertical slice; um bioma por vez; placeholders estilizados até lá | **Fase 0** (pipeline) e **Fase 4** (custo real) |
| Skills de terceiros não funcionarem no SO/versão real | Tempo perdido, decisões erradas | Auditoria prévia; tratar como apoio, não garantia; adaptar procedimentos macOS; licença do edemaistre a esclarecer | **Fase 0** |
| Custos de servidor autoritativo | Conta mensal inviável para indie | Medir custo por partida na Fase 2; limites de peças/partidas; decisão de produção só na Fase 7 com números | **Fase 2** (medição) e **Fase 7** (decisão) |
| Escopo total (campanha + modos) grande demais | Nada termina | Entregas incrementais com gate; cortar escopo da entrega, nunca a visão sem aprovação | Todas as fases |
| Puzzles interrompem o ritmo ou geram pausa injusta em multiplayer | Frustração, abandono | Duração 10–45 s; momentos sincronizados/objetivos paralelos; playtest específico | **Fase 3** (primeiros puzzles) |
| Balanceamento entre os 4 magos | Um mago domina, outros somem | Cooldowns e contrapartidas desde o desenho; distribuição de escolhas/resultados medida em playtest | **Fase 3** em diante |
| Requisitos de lojas (Android/iOS) mudarem | Lançamento travado | Verificar regras atuais na época do lançamento, não presumir; Web como canal sempre disponível | **Fase 7** |

## 7. Backlog inicial ordenado por dependência (até o fim da Fase 2)

Ordem = dependência: um item só começa quando os anteriores dos quais depende estão prontos. Estimativas grosseiras são preenchidas na execução da Fase 0, não inventadas aqui.

**Fase 0 — Planejamento**

1. Registrar ambiente real (SO, ferramentas) e fixar versão da Godot (ADR D1);
2. instalar export templates e validar exportação Web de projeto vazio em navegador desktop e mobile real;
3. auditar skills dos dois repositórios (scripts, dependências, licença, adaptação de SO) e instalar as aprovadas;
4. criar repositório Git com estrutura de documentos;
5. escrever GDD a partir da visão do prompt mestre;
6. escrever arquitetura (pastas, simulação × apresentação) e ADRs D2–D6;
7. escrever direção de arte e pipeline (D9), lore, sistemas, puzzles;
8. escrever estratégia multiplayer e plano de testes com metas numéricas confirmadas/ajustadas;
9. coletar respostas do usuário (seção 8) ou registrar recomendações padrão assumidas;
10. apresentar o pacote da Fase 0 e obter aprovação do gate.

**Fase 1 — Protótipo do núcleo** (só após o gate da Fase 0)

11. Criar projeto Godot na estrutura adotada, com simulação separada da apresentação;
12. arena de construção e geração de peças geométricas originais;
13. mover, rotacionar e soltar peças (teclado/mouse e toque);
14. física: gravidade, colisão, empilhamento, ajustes de estabilidade (sleep, atrito, margens);
15. objetivo mensurável (altura da runa estável por X segundos) com vitória/derrota;
16. materiais madeira e pedra via Resources;
17. Mago do Gelo com 1 habilidade, cooldown e contrapartida;
18. exportação Web validada em navegador desktop e mobile real, com medições de FPS;
19. playtest com pessoas de fora e relatório; iterar até o gate.

**Fase 2 — Prova técnica de multiplayer** (só após o gate da Fase 1)

20. Servidor autoritativo headless via WebSocket rodando a simulação da arena;
21. cliente enviando intenções (mover/rotacionar/soltar/habilidade) e exibindo estado replicado com interpolação;
22. sala por código simples para 2 jogadores e indicadores de conexão;
23. tratamento de desconexão sem travar a partida;
24. sessões reais: desktop × desktop, desktop × navegador mobile, mobile × mobile;
25. testes de rede degradada e de trapaça simples no cliente;
26. relatório de medições (latência, sincronização, banda, CPU e custo por partida) e ADR de rede atualizado;
27. lista do que muda para escalar a 4 jogadores; decisão de gate com o usuário.

## 8. Critérios de saída da Fase 0 (gate para a Fase 1)

A Fase 1 só começa quando **todos** os itens abaixo estiverem verdadeiros e registrados:

- [ ] Ambiente verificado: versão da Godot fixada, export templates instalados, exportação Web de projeto vazio rodando em navegador desktop **e** em navegador mobile real (ou pendência explícita com plano B aprovado);
- [ ] Skills auditadas: tabela de auditoria preenchida, licenças registradas, adaptações de SO documentadas;
- [ ] Documentos da seção 4 criados, versionados em Git e sem contradições entre si;
- [ ] Decisões D1–D12 respondidas pelo usuário ou assumidas pela recomendação padrão e registradas em ADR;
- [ ] Dispositivo móvel intermediário de referência e navegadores de teste definidos;
- [ ] Metas numéricas dos gates das Fases 1 e 2 confirmadas ou ajustadas no plano de testes (FPS, tempo de partida, nº de playtesters, latência aceitável, nº de partidas sem falha);
- [ ] Registro de riscos com fase de teste para cada risco;
- [ ] Backlog até o fim da Fase 2 ordenado por dependência, com estimativas grosseiras;
- [ ] **Aprovação explícita do usuário** para iniciar o protótipo.

Se algum item travar (ex.: exportação Web falha no ambiente, licença de skill impede o uso), resolva ou apresente alternativas com consequências ao usuário **nesta fase** — não empurre o problema para a implementação.

## 9. Perguntas objetivas para o usuário decidir

Respostas curtas bastam; onde não houver resposta, vale a recomendação padrão da seção 5, registrada como assumida.

1. **Onde o desenvolvimento vai rodar?** (sistema operacional e máquina; é nela que Godot, Codex/agente e testes vão viver)
2. **Já existe repositório ou projeto Godot criado**, ou começamos do zero?
3. **Quem produz a arte?** Você desenha, vai contratar, ou prefere assets gerados/licenciados com direção de arte definida aqui?
4. **Quem produz o áudio** (música e efeitos), nos mesmos termos da pergunta anterior?
5. **Quais aparelhos você tem para teste real?** (celular Android/iPhone, modelo aproximado; é o que ancora as metas de performance)
6. **Onde o servidor de teste pode rodar** nas Fases 2–3: uma máquina sua, uma VPS barata, ou prefere que a gente pesquise opções com custos?
7. **Multiplayer online já é requisito do primeiro lançamento**, ou aceita lançar solo/coop primeiro e online depois, se os custos apertarem? (A visão completa mantém online; isto é só ordem de lançamento.)
8. **Orientação horizontal** nas partidas está aprovada, ou faz questão de vertical em algum modo?
9. **O nome "Coroa em Ruínas"** fica por enquanto como provisório oficial do projeto?
10. **Quem aprova os gates de fase** e com que frequência você quer relatórios de playtest/medições: a cada fase ou também no meio delas?
