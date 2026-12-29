> **Nota de contexto (2026-12-29) — documento histórico, não usar como
> instrução vigente.** Este é o handoff de referência da Fase 1
> (`0.1.0-fase1`) escrito para o Codex CLI em 29/12/2026 e originalmente
> versionado na raiz como `AGENTS (1).md`. Ele foi superado pelas
> aprovações explícitas do proprietário das Fases 2 e 3 (pela regra de
> conflito da própria seção 1.2 deste documento) e pelo `AGENTS.md`
> consolidado na raiz do repositório, que incorporou o que aqui continua
> válido. Preservado apenas como histórico; o conteúdo original segue
> abaixo, sem alterações.

# AGENTS.md — COROA EM RUÍNAS

**Versão do handoff:** 29/12/2026  
**Responsável pelo produto e gates:** Guilherme Guimarães  
**Agente de desenvolvimento principal:** Codex CLI (continuação do trabalho iniciado pela Muse).  
**Repositório indicado pelo proprietário:** https://github.com/guimarqus/Coroa-em-Ruinas  
**Estado de referência:** Fase 1, versão da build auditada `0.1.0-fase1`. Núcleo funcional e divertido segundo o proprietário; redesign visual pendente. Este documento não atesta o estado atual do checkout.

> Este é o contrato de trabalho do Codex para o projeto. Leia-o integralmente antes de modificar código. A missão imediata é continuar a Fase 1 existente, corrigir o visual e a responsividade com qualidade profissional, preservar a mecânica aprovada e produzir evidências verificáveis. Não reinicie o projeto nem avance automaticamente para a Fase 2.

## 1. Missão e regras de execução

Atue como desenvolvedor sênior Godot/GDScript, game designer, arquiteto, designer UI/UX, diretor de arte, especialista em física 2D, testes e Web Mobile. Nas fases previstas, multiplayer e otimização. Entregue incrementos jogáveis, não demonstrações fictícias.

1. Leia integralmente este arquivo (se o contexto automático estiver truncado, leia-o diretamente), as instruções locais aplicáveis, o checkout real, `README.md`, `PROMPT_MESTRE_REVISADO.md`, `FASE_0_PLANEJAMENTO.md`, GDD, ADRs, relatórios e testes. Não invente conteúdo de arquivos ausentes.
2. Pedido atual e decisões explícitas do proprietário prevalecem. GDD é fonte das regras aprovadas; ADRs registram tecnologia; prompt mestre guarda visão e gates; este handoff atualiza prioridade/histórico. Em conflito, esclareça e registre.
3. Preserve código, commits e mudanças do usuário; confirme a versão atual, não restaure código velho nem crie projeto paralelo. Planeje em etapas pequenas, teste, inspecione logs/screenshots, documente.
4. **Gate explícito:** uma fase por vez; Fase 2 só após aprovação expressa da Fase 1. Aprovar mecânica ou conceito artístico não é aprovar gate. Não reduza visão final sem permissão.
5. Nenhum gasto, serviço externo, migração de engine, publicação ou alteração de visibilidade sem autorização. Sem dependências desnecessárias, retenção manipulativa ou vantagem paga.
6. Originalidade: referências não autorizam copiar personagens, UI, assets, músicas ou fases.
7. Nunca invente resultados. Diferencie implementado, testado, validado, parcial, pendente e bloqueado; teste headless/sintético, HTTP, emulação, navegador, aparelho físico e playtest humano não são equivalentes. Relate limitações e decisões.

## 2. Próxima entrega — Fase 1: redesign visual e estabilização

### 2.1. Feedback e objetivo

O proprietário jogou e disse: **"a mecânica está divertida mas a interface está feia"**. Captura real: céu em faixas, árvores planas, mago rudimentar, HUD textual e alguns ícones exibidos como quadrados. A prova funcional existe; o visual não atingiu o padrão pretendido.

Conceito de redesign gerado: floresta de fungos pintada ao crepúsculo, ruínas em parallax, mago expressivo, altar de pedra com musgo/runas, HUD escuro com filetes dourados e controles temáticos. É referência, não build/sprites prontos. Se a imagem for fornecida ao checkout, guardar em `docs/art/referencia-redesign-fase1.png` e registrar origem; senão, siga a especificação textual. Não alegue que a imagem está no repositório sem verificar.

**Objetivo:** protótipo de aparência indie comercial, visual original, leitura clara, mobile first. Preserve geração/quantidade/catálogo, movimentação, rotação, drop, gravidade, massa/colisão/atrito, estabilidade, habilidade/cooldown/contrapartida, vitória/derrota/reinício, controles e testes headless. Não misture alteração de balanceamento com redesign sem decisão, justificativa e testes.

### 2.2. Arte da arena (obrigatório)

- Fantasia medieval 2D/2.5D, câmera lateral 2D, cartunesca e artesanal: pinceladas, contornos quentes, sombras/iluminação suaves, profundidade. Evitar visual corporativo genérico, pixel art e realismo 3D nesta proposta.
- Floresta dos Cogumelos Rebeldes: céu índigo/roxo/rosa, lua, estrelas e vagalumes discretos; árvores ilustradas, ruínas, vegetação e cogumelos gigantes luminescentes nas laterais. 3–4 planos leves de parallax (céu, silhuetas/ruínas, vegetação/cogumelos, arena). Fundo menos saturado; faixa central de construção limpa, iluminação suave sem retângulo escuro abrupto.
- Plataforma/altar de pedra central: cinza-azulada, pedras esculpidas, rachaduras, musgo e runas douradas. Superfície/arte deve coincidir com o collider, sem alterar o espaço físico.
- Madeira com veios/pregos e pedra com rachaduras/juntas; contorno e sombra sutis. Textura respeita forma física (incluindo L/triângulo). Ghost/preview com contorno e guia de queda discreta; linha-alvo tracejada dourada, runa diamante violeta/dourado e pulso moderado. Altura e estabilidade visíveis.
- Gelo: aprendiz alto/fino, chapéu cristal azul, óculos, cabelo claro, cachecol, cajado e manto; ilustrado, expressivo, pequeno junto à lateral da base. Idle, conjuração e reação cômica a vitória/derrota/colapso. Não ocupar zona de colisão nem ocultar blocos.
- Assets originais/licenciados separados (cenário, mago, blocos, plataforma, UI). Nunca usar a imagem do jogo inteiro como fundo estático com peça/HUD embutidos; manter elementos editáveis e representação dinâmica.

### 2.3. Interface e HUD

Usar `Control`, Containers, âncoras, margens, `Theme`, recursos reutilizáveis e tokens de cor/tipografia/espaçamento. Painéis índigo/carvão translúcidos com bordas finas bronze/douradas, madeira/pergaminho/gemas rúnicas discretas. Priorizar ações, não ornamentos.

| Região | Conteúdo funcional |
|---|---|
| Topo esquerdo | "Próxima peça", miniatura forma/material, nome, contagem restante e "Perdidas 0/4" dinâmicos. Verificar diferença entre peça ativa e próxima. |
| Topo central | "Alcance a runa", progresso de altura/estabilidade e tempo restante; objetivo claro. |
| Topo direito | Reiniciar com ícone circular, evitar toque acidental sem burocracia. |
| Rodapé esquerdo | Esquerda/direita e Girar, setas e rotação intuitivas, alvos amplos. |
| Rodapé direito | Congelar (floco, recarga/estado indisponível) e SOLTAR (primário destacado + seta para baixo). |
| Arena | Nada obstruindo construção; avisos úteis e breves, vitória/derrota e reinício claros. |

Tipografia temática nos títulos curtos e sans legível nos valores/corpo, acentos pt-BR e números. Corrigir glifos quebrados com ícones/texturas/SVG próprios, não depender de emoji da fonte. Contraste, normal/hover/pressed/focus/disabled, cooldown real. Botões acionam intenções existentes; sem ações duplicadas por toque em HUD (input capture/foco/multitouch). Menu inicial com coroa e ambiente de castelo/floresta, botão Jogar funcional e tutorial curto quando útil, sem modos fictícios ou relatório de desenvolvimento na UI final.

Mobile first: safe areas, alvos de toque confortáveis (proposta ~44–48 px CSS, medir efetivamente), proporções 16:9, 19,5:9, 4:3 e portrait acidental com orientação recomendada. Desktop mouse/teclado, controle de videogame no roadmap (não declarar sem testar). Toque com arrasto/movimento, direção, girar, congelar e soltar. Acessibilidade: ícone/forma/texto além de cor, foco visível, redução de tremor/partículas/flashes; som/vibração opcionais, nunca único feedback.

### 2.4. Resize sem quebrar física

A arena inicializava para diferentes resoluções, mas centro/base não se reposicionavam em alguns redimensionamentos durante partida. Reproduzir após empilhar e durante cooldown. Preferir mundo lógico fixo 1280×720 e câmera/viewport/letterbox/input responsivos, ou outra solução justificada. Não mover colliders/peças empilhadas a cada resize; plataforma, runa, guia e limites devem permanecer alinhados e preservar estado. Testar orientação, barra do browser, recortes, toque e mouse após resize; guardar screenshots reais.

### 2.5. Dificuldade

Auditoria: vitória padrão com 5 peças centralizadas sem magia. Tutorial acessível, possível desafio fácil demais; não prova que jogo inteiro é trivial. Primeiro preservar a diversão, depois propor ajustes pequenos via Resources (altura, fila, posicionamento e utilidade/custo da magia) com playtest e aprovação. Não tornar habilidade obrigatória, travar peças ou mascarar falhas com campanha/puzzles.

### 2.6. Aceitação da entrega

- [ ] Cenário, mago, altar, blocos, HUD e menu com qualidade estilizada e coerente; ícones legíveis, estados e textos corretos, sem sobreposição ou distração na arena.
- [ ] Regressão existente + testes novos; início, movimento/rotação/drop, gravidade/colisão, congelar/cooldown/degelo, vitória/derrota padrão e reinício permanecem funcionais.
- [ ] Resize não altera a simulação; screenshots real desktop/mobile, proporções de referência, testes de inputs; Web real testada ou bloqueio/plano B aprovado.
- [ ] Medições antes/depois de FPS/carga/memória/bytes/corpos ativos; resultados de playtest e licenças. Build Web, fonte, Git e instruções reproduzíveis. Excluir testes internos da distribuição.
- [ ] Proprietário aprova visual/diversão, critérios do gate registrados. **Pare e aguarde autorização explícita da Fase 2.**

## 3. Estado histórico comprovado (28/12/2026)

Não é prova do checkout atual. Revalide com o Codex.

**Fase 0:** projeto/estrutura, docs/ADRs, placeholder, 4.7.2-stable fixada (binário informado `4.7.2.stable.official.ed1daf0bf`), Compatibility, 1280×720, pt_BR, landscape, Web sem threads. Primeiro ZIP CRC ok, 39 arquivos, 2.159.623 bytes, sem Git ou Web. Auditoria independente Godot 4.8: import, execução, sintaxe e botão passaram, não houve migração. Checksums/binários/clones originais não revalidados. Web separado entregue depois: 9 arquivos, 10.274.012 bytes compactados/39.871.515 extraídos, PCK indica 4.7.2, WASM válido, 9/9 HTTP 200/hashes corretos, PCK em 4.8 headless. Orientação enum int 0, UID e status/versão corrigidos no PCK; usuário abriu em navegador. Confirmar fonte atual.

**Achados anteriores:** A01 P1 build ausente (entrega resolvida); A02 P1 enum orientação (PCK corrigido); A03 P1 metas/dispositivo/playtest; A04 P1 decisões D1–D12/servidor/pipeline de arte e áudio; A05 P1 Git/recuperação não comprovados; A06 P2 UID da cena principal (PCK corrigido); A07 P2 status/versão estáticos (PCK corrigido); A08 P2 revisar compressão VRAM mobile ETC2/ASTC conforme assets/medição; A09 P2 backlog sem estimativas; A10 P2 docs superficiais; A11 P2 instruções export/pasta/logs; A12 P2 auditoria externa das skills incompleta; A13 P3 conceito não é asset final. Nenhum P0 observado. Remoto indicado pelo proprietário; última consulta histórica mostrava vazio, verificar agora. Não fingir que gate 0 inteiro foi aprovado; resolver/registrar pendências sem reiniciar Fase 1.

**Fase 1:** `coroa-em-ruinas-web-fase1.zip` CRC íntegro, 9 arquivos, 10.312.797 B compactados/39.922.331 B extraídos; SHA-256 `bbadbf6ada9972eaecf2c96aa3ae23cb2cdcd0ba8112380caaf351870a9363c2`. PCK 65.396 B indica 4.7.2; JS sintaxe/WASM validate/HTTP 9/9 hashes corretos. Menu e arena em 4.8 headless (não browser), 16/16 testes do runner + 10/10 verificações adicionais. Partida padrão: vitória com 5 peças centralizadas e 3 s estáveis, sem magia/perdas; derrota com 4 perdas. Mouse/tecla E/drag toque sintéticos confirmados. Layout inicial 1280×720, 844×390 e 1024×768 sem overflow de botões detectado por cálculo; risco no resize. Sem browser/gráfico real independente nesse ambiente. Proprietário jogou, aprovou diversão, criticou interface, enviou screenshot; sem FPS, dispositivo/browser e playtest externo documentados. **Gate 1 pendente.**

| Baseline Fase 1 | Valor (revalidar no checkout) |
|---|---|
| Fila e formas | 14; tábua, tábua longa, bloco, pilar, triângulo, L |
| Madeira | densidade 0,6; atrito 0,8; bounce 0,05 |
| Pedra | densidade 1,6; atrito 1,0; bounce 0 |
| Arena | base_width 520; goal_height 360; spawn_height 110 |
| Estabilidade | 3 s; velocidade linear 30/angular 0,3 como limites |
| Derrota | 4 peças perdidas; testar fila esgotada |
| Gelo | congela peça mais alta; 6 s, cooldown 12 s, atrito 0,05, escorregadio 3 s após degelo |
| Controles | mouse/toque move; clique/SOLTAR; Q/E/Girar; F/Congelar; R/Reiniciar; setas HUD |

Cenas/scripts encontrados: `ui/main_menu/main_menu.tscn`, `ui/hud/hud.gd`, `stages/forest_arena/forest_arena.tscn`/.gd, `forest_background.gd`, `regras_arena.tres`, `entities/characters/ice_mage/`, `entities/pieces/`/data, `tests/test_runner.tscn`. Arena tem `apply_intent`, `restart_match`, `drop_ghost`, `cast_freeze`, `debug_state` e helpers de teste na build auditada. Ler fonte e confirmar antes de usar; retirar cenas/helpers internos desnecessários da distribuição sem remover testes do projeto.

## 4. Visão integral do produto

Coroa em Ruínas: puzzle de construção física, aventura fantástica, party game, coop online e competição saudável. Web mobile horizontal sem instalação prioritária, navegador desktop, Android/iOS e Windows complementar. Quatro magos recuperam fragmentos da coroa. Posicionar/empilhar formas originais, equilíbrio, magia, puzzles, cooperação e humor imprevisível. Objetivos mensuráveis: altura estável, ponte, sustentar/proteger runa/objeto, caber em espaço limitado, eventos ambientais, transportar energia, ativar mecanismos, enfrentar chefes. Nunca virar luta convencional.

### 4.1. Lore

No Torneio Real de Magia, quatro aprendizes deveriam proteger Rei e Coroa Rúnica (fonte da magia), mas disputam atenção da plateia e o banquete. O Cavaleiro do Vazio invade com exército anti-magia, petrifica Rei em cristal, rouba a coroa; ela se fragmenta em quatro runas entregues aos generais. Os aprendizes recuperam runas, restauram coroa e Rei. Humor leve, rivalidade, diálogos curtos, narrativa por cenários/animações/desafios. Final: celebração, Rei abre baú dourado e entrega ao vencedor **vale-almoço da cantina real**, depois volta ao banquete. Preservar.

### 4.2. Quatro magos

Controles comuns, habilidades distintas com limites, cooldown e contrapartida; nenhum domina. Balancear em playtest.

| Mago | Silhueta e estratégia |
|---|---|
| Fogo vermelho | Baixo/largo, chapéu torto com chama, barba, impulsivo/competitivo; explosões, destruir obstáculos, impulsionar peças, mecanismos térmicos; desestabiliza a própria torre. |
| Gelo azul | Alto/fino, cristal, óculos, cachecol, calculista; congelar/estabilizar, reduzir efeitos ambientais, suportes temporários; derrete/escorrega. Único jogável da Fase 1. |
| Natureza verde | Cabelo com folhas/cogumelos, pétalas, cajado broto, caótica; raízes, reforços e plataformas; duração/alcance, ocupa espaço/imprevisível. |
| Arcano roxo | Capa grande, chapéu de runas, arrogante/engraçado, flutua; teleporte condicional, energia, mecanismos à distância, gravidade temporária; custo/cooldown/condições restritos. |

Cavaleiro do Vazio: armadura negra angular, visor violeta, capa rasgada; contraste com heróis arredondados. Rei redondo, coroa enorme, arminho, cetro coxa de frango dourada; cristal preserva silhueta. Rei Cogumelo gigante irritado, vermelho manchado, séquito. Folha conceitual AI inicial `docs/art/conceito-magos.png`, provisória.

### 4.3. Biomas e chefes

| Região | Ambiente / mecânicas / puzzles / chefe |
|---|---|
| Floresta dos Cogumelos Rebeldes | Verdes/vermelhos/roxos, cogumelos, árvores sonolentas, vagalumes, raízes/musgo, elasticidade; memória/cor/símbolos; Rei Cogumelo, resistir vibrações e desativar defesas. |
| Cidade Subterrânea dos Ferreiros Anões | Laranja de forja, ferro, vapor, máquinas/golens, plataformas móveis/metal; circuitos/engrenagens/lógica; General Anti-Magia, desativar armadura. |
| Deserto das Areias Movediças | Areia dourada, ruínas turquesa, vento, terreno instável; sequência/orientação/símbolos/labirintos; Faraó Devorador de Mana, recuperar energia e plataformas. |
| Cidadela Gelada | Azuis/branco/aurora, cristais, castelos, vento/neve, gelo; peso/equilíbrio/espaço; Dragão de Gelo guarda portal. |
| Fortaleza Anti-Magia | Negro/cinza/violeta, combina mecânicas; Espelho Vivo cômico copia estratégias; Cavaleiro do Vazio guerreiro → arcano → instável alimentado pela coroa; restaurar reino. |

Puzzles modulares integrados à construção: durante fase ~10–45 s (hipótese), memória, padrões, circuito, equilíbrio, runas, peça correta, caminhos/combinações; recompensas reforço, peça, mana, mecanismo, proteção temporária. Solo pode pausar/desacelerar; coop com momentos sincronizados/objetivos paralelos, sem pausa injusta. Entre fases: caminhos/segredos, cosméticos, lore, recursos/benefícios. Dificuldade progressiva temática; somente fases previstas.

Materiais via Resources: madeira leve/veios/pregos; pedra pesada/rachaduras/musgo; gelo baixo atrito/translúcido; metal pesado/rebitado; cristal frágil/magneticamente mágico/facetado; cogumelo elástico/manchado; raízes flexíveis/fibras; arcano efeito especial/runa pulsante. Propriedades configuráveis e leitura por forma/ícone.

### 4.4. Modos

Solo sempre concluível; campanha coop online até 4, construção coletiva, combinação magia/puzzles. Competitivo estabilidade/corrida/objetivos/pontos/proteção; Party partidas curtas/desafios/modificadores/caos; Bênção do Rei desafio opcional após runas com cosméticos, pontos/títulos/destaque, sem prejudicar coop. Rejogabilidade combos, eventos, desafios diários, recordes, rankings, conquistas, skins/customização, dificuldades, fases secretas e variações de puzzles. Sem retenção manipulativa ou vantagem paga.

## 5. Identidade global e pipeline

Paleta base: noite #241A4D; arcano #7B3FD4/#C44DF0; coroa #F4B942; fogo #E64545/#F07F2E; gelo #3FA7E0/#BFE9FF; natureza #3FA34D/#7ED957; pergaminho #F3E2B8; madeira #8A5A2B; pedra #8D93A6. Paletas derivadas por bioma. Fantasia vibrante artesanal, contornos quentes, parallax, squash & stretch, magia clara. Inspiração **apenas conceitual**: Tricky Towers (física), Overcooked 2 (coop/humor), Rayman Legends (profundidade/pintura), Castle Crashers (humor/silhuetas). Nada copiado.

Produto futuro: menu com quatro magos disputando espaço, coroa rachada e castelo ao entardecer, botões madeira/pergaminho/gema; mapa em pergaminho, caminho tracejado, runas, easter egg vale-almoço. HUD mínima próxima peça/objetivo/recarga/conexão quando houver. Fase 1 só o necessário.

Pipeline: PNG transparentes, atlas por bioma, SVG simples para ícones quando adequado, fontes licenciadas, tamanhos/formatos/importação/compressão moderados. Esqueletos 2D/tweens, frame a frame quando justificar. Separar arte da simulação, não rasterizar HUD inteiro. Definir responsável e origem/direitos de cada asset (próprio, IA, contratação autorizada, licença); registrar `docs/ASSET_LICENSES.md`. Se não houver ferramenta de arte, usar recursos existentes com honestidade e documentar pendências. Conceitos em docs fora do export. Áudio original/licenciado: instrumental por bioma, impactos por material, magia e UI, desmoronamento, combo e puzzles; buses música/SFX/UI, volumes; sem copiar músicas. Arte/áudio finais na Fase 4, exceto melhoria específica solicitada na Fase 1.

## 6. Stack e arquitetura

- Godot **4.7.2-stable** editor/templates, GDScript tipado, física 2D, Compatibility (`gl_compatibility`), 1280×720, Web sem threads, pt-BR, landscape. Verificar versão e settings; não migrar sem ADR/aprovação. Outra versão somente para inspeção rotulada. Web Mobile prioritária.
- Function-first: `game/entities/`, `stages/`, `ui/`, `common/`, `utilities/`, `config/`, `localization/`, `assets/`, `addons/`, `tests/`; puzzles/network quando previstos. Uma funcionalidade/pasta folha com cena/script/data/art/sound locais; globais só compartilhados. Disco snake_case, classes/nós PascalCase, funções/vars snake_case; paths res:// case-sensitive.
- Resources tipados para definições de materiais/peças/magos/habilidades/regras; estado por instância separado, não mutar Resource compartilhado. IDs estáveis, sem valores mágicos; catálogos explícitos, sem varredura runtime. Editor gera UIDs válidos.
- Separar simulação × input × apresentação × rede: solo usa simulação local; entrada/HUD enviam intenções; mundo processa regras/publica estado; visual renderiza, não altera resultado físico. Sinais ("call down, signal up"), componentes coesos, cenas testáveis, common puro, sem abstração/autoload gigante/circular. Save futuro JSON versionado, validado/migrável, sem executar dados externos ou carregar Resources arbitrários de user://.
- Git fontes/cenas/metadados .uid/.import pertinentes/assets autorizados; caches/builds/binários/logs temporários fora. Dependências mínimas e auditadas.

### 6.1. Multiplayer (somente após gate 1)

Objetivo final até 4 online no primeiro lançamento; prova Fase 2 com 2. Física Godot não presumidamente determinística entre clientes, não basta repetir comandos. Servidor autoritativo Godot headless simula, valida intenções e replica estado/eventos; cliente interpola. WebSocket padrão, WSS em HTTPS; ENet/UDP puro não atende browser. WebRTC/Nakama/Colyseus/netfox etc. exigem prova própria/ADR antes de adotar.

Fase 2: arena anterior, sala por código simples, indicadores, desconexão sem travar, dois clientes reais (incluindo browser mobile), limite hipótese até 10 corpos ativos, 10 sessões sem falha. Medir RTT, entrada, atualização, divergência, banda, CPU/memória, custo por partida; rede degradada e tentativa de manipulação cliente não ditam estado. Registrar local/custos do servidor. Escalar 4, reconexão viável, entrada rápida, seleção/modos só depois. Não hospedar/publicar produção sem autorização.

## 7. Skills e ferramentas no Codex CLI

Confirmar skills instaladas/compatíveis e ler antes de usar. Nunca executar scripts recém-clonados sem revisão; adaptar Windows/PowerShell/Linux; não pressupor ambiente Muse.

- grndctrl/godot-skills: godot-project-organization, MIT, commit histórico 9cbc5ca; script Python auditor não executado antes.
- edemaistre/godot-expert-skills: v0.1, commit histórico 3f3d5be, 14 skills; licença não localizada no clone anterior. Não copiar/redistribuir sem licença clara; orientação local, autor testou macOS/4.7.2. Revalidar.
- Fase 1/redesign: godot-2d, gameplay, ui, animation, vfx, performance-export; godot-expert e architecture para qualidade. Fase 2 multiplayer; 3–4 UI/animation/audio/shaders/rendering; 5–8 pipeline/performance/testes. Usar apenas disponíveis/licenciadas. Ausência = procedimento manual seguro e limitação registrada. Navegador/Playwright quando disponível, sem inventar captura/resultados.

## 8. Rotina Codex CLI

Na raiz, antes de editar: `git rev-parse --show-toplevel`, `git status --short`, `git branch --show-current`, `git remote -v`, `git log -5 --oneline`. Conferir mudanças locais; não reset/clean/force-push, nem sobrescrever trabalho. Se checkout/origem incerto ou só PCK/ZIP Web, pedir fonte atualizado.

### 8.1. Baseline e testes

Exemplos, confirme caminhos reais/engine:
```sh
godot --version
godot --headless --path game --import
godot --headless --path game --quit-after 30
godot --headless --path game --check-only --script res://stages/forest_arena/forest_arena.gd
godot --headless --path game res://tests/test_runner.tscn
```
Runner termina por si ou timeout adequado, não truncar suite com quit-after curto. Ler logs completos. Harness atual ou GUT/gdUnit4 compatível/auditado se necessário. Não remover testes para passar; preservar 16 cenários baseline e ampliar. Teste fixtures e regras padrão.

### 8.2. Web

Linux:
```sh
mkdir -p builds/web
godot --headless --path game --export-release "Web" ../builds/web/index.html
python3 -m http.server 8000 --bind 127.0.0.1 --directory builds/web
```
Windows PowerShell:
```powershell
New-Item -ItemType Directory -Force builds/web | Out-Null
godot --headless --path game --export-release "Web" ../builds/web/index.html
python -m http.server 8000 --bind 127.0.0.1 --directory builds/web
```
Abrir http://localhost:8000; templates exatos. Verificar arquivos HTML/JS/WASM/PCK, MIME WASM, console, carga e gameplay. Mobile: servir na LAN privada autorizada, acessar IP local/porta, nunca expor na internet; HTTPS/WSS quando exigidos. Registrar modelo, SO/browser, resolução, data, interação. Emulação não substitui real.

### 8.3. Git e entrega

Remoto informado: https://github.com/guimarqus/Coroa-em-Ruinas.git. Verificar antes de mudar; manter commits. Commit coerente por entrega autorizada; não push automático/forçado sem permissão no contexto do CLI. Conferir segredos/credenciais/licenças. Builds separadas, fora do Git. Log/status/hash entregue; bundle privado se necessário `git bundle create coroa-em-ruinas.bundle --all` (refs/commits, não worktree não commitada), verificar recuperação. Entregar fonte, ZIP Web, SHA-256/bytes, instruções Win/Linux, relatórios/testes/performance/playtest, capturas reais, bugs e gate. Conceito não é captura.

## 9. Qualidade, metas e gates

P0 bloqueio crítico; P1 relevante para gate; P2 melhoria/defeito não crítico; P3 observação. Corrigir ou obter aceite explícito de plano B/responsável/prazo. Metas/hipóteses **não são medições**:

- ~60 FPS em intermediário a definir com proprietário, alternativa estável menor qualidade. Medir modelo/SO/browser/resolução, FPS médio/mínimo e frame time/percentis quando possível, bytes brutos/comprimidos/transferidos, carga, memória, corpos/partículas, input.
- Fase 1: proposta 5 playtesters externos, sessões ≤10 min, maioria conclui primeiro jogo ≤5 min e entende objetivo ≤1 min, magia útil com contrapartida, física justa/divertida. Registrar data, plataforma, conclusão, observações/frustração, compreensão e feedback visual. Usuário gostou = uma pessoa, não toda amostra.
- Regressão: torre alta, ponte/base larga, colisão/atrito/sleep, sobreposição, movimentos rápidos, perda/fila esgotada, cooldown/degelo, reinício, vitória só com estabilidade. Sem colapso numérico injusto nas estruturas estáveis testadas. Testar redimensionamento dentro de partida, HUD/inputs sem ação duplicada, safe areas, contraste e glifos.
- Fase 2 RTT/input/replicação/limites/custos separados, hipóteses antes e medições após autorização.

Evidências em `docs/RELATORIO_FASE_<N>.md`: tipo (unitário/integração/headless/sintético/emulação/browser/dispositivo/playtest), ambiente/comando/fluxo, resultado, commit, evidência, limitação. Atualizar TEST_PLAN, PERFORMANCE e checklist. Não aprovar gate só com exit code/screenshot.

## 10. Roadmap preservado — não implementar fora da fase

| Fase | Escopo | Gate mínimo |
|---|---|---|
| 0 Planejamento | Ambiente/versão/skills, Git, GDD/ADRs, direções, build mínima e dispositivos/metas | Base reproduzível, decisões/riscos/backlog, browser real ou plano B explicitamente aprovado, pendências documentadas. |
| 1 Protótipo (ATUAL) | 1 arena floresta, Mago Gelo/1 poder, madeira/pedra, mover/girar/soltar, física e estabilidade, objetivo/vitória/derrota, Web toque+desktop. Iteração UI/arte solicitada | Núcleo divertido/justo, redesign aprovado, testes e playtests reais, FPS medido, build reproduzível, autorização do proprietário. |
| 2 Prova multiplayer | 2 jogadores, arena anterior, servidor autoritativo WebSocket, sala simples, desconexão e medição | Sincronização e responsividade reais incluindo navegador mobile, teste rede ruim e custos; iterar se falhar. |
| 3 MVP | Loop completo menus/seleção/save/pontuação, 4 magos com 1 habilidade, poucas fases floresta (proposta 3), 2 puzzles (durante/entre), madeira/pedra/cogumelo, coop até 4 em conteúdo limitado, solo, acessibilidade | Jogador externo completa loop sem ajuda; testes 1–4 jogadores reais, save/reconexão, balanceamento e desempenho. Sem chefe ou outros biomas. |
| 4 Vertical slice | Floresta em qualidade final: 5 fases, >=3 categorias de puzzle, raízes/blocos elásticos/plataformas, Rei Cogumelo, primeira runa, arte/animação/áudio/UI e lore finais do recorte, 4 magos/coop | Qualidade visual/sonora aprovada, bioma jogável completo e custo/tempo por fase/puzzle/chefe medidos. |
| 5 Campanha | Um bioma por vez: anões → deserto → gelado → fortaleza, chefes, materiais específicos, Espelho Vivo/Vazio em 3 formas, final vale-almoço, solo/coop | Mini-gate de cada bioma, regressão e performance; campanha inteira concluível; chefes baseados em construção/puzzle. |
| 6 Modos/rejogabilidade | Competitivo, Party, Bênção do Rei, desafios, rankings, conquistas, skins e fases alternativas | Quatro jogadores reais, balanceamento, rankings autoritativos, sem vantagem paga. |
| 7 Qualidade/lançamento | Regressão, otimização, balanceamento, localização, builds Android/iOS/Web/Windows complementar, infraestrutura e requisitos de loja | Sem bloqueios conhecidos, métricas e custos aprovados, autorização explícita para publicar. |
| 8 Pós-lançamento | Correções, eventos, puzzles/cosméticos, expansão opcional | Mini-gates, regressão, save compatível, feedback real. |

**Fora do escopo imediato:** multiplayer implementado, puzzles, outros magos, biomas/chefes, save, ranking, modo competitivo/Party, campanha completa, produção em massa de arte/áudio, publicação. Planejar não é implementar. A visão final não é reduzida pela limitação do recorte; só muda com autorização de Guilherme.

## 11. Documentação viva e decisão final

Manter conforme existência/necessidade: `README.md`, `AGENTS.md`, `PROMPT_MESTRE_REVISADO.md`, `FASE_0_PLANEJAMENTO.md`, `docs/GDD.md`, `ARCHITECTURE.md`, `DEVELOPMENT_PLAN.md`, `MULTIPLAYER.md`, `TEST_PLAN.md`, `ART_DIRECTION.md`, `LORE.md`, `GAMEPLAY_SYSTEMS.md`, `PUZZLE_DESIGN.md`, `PERFORMANCE.md`, `ASSET_LICENSES.md`, `CHANGELOG.md`, `docs/adr/`, relatórios por fase. Decisões significativas geram ADR. Registro de riscos com mitigação e fase de teste, backlog ordenado com estimativas em faixas, responsáveis e próximas verificações. Conteúdo proporcional à fase mas preserve decisões e regras aprovadas.

Ao concluir tarefa, apresente:
1. O que foi mudado, arquivos, impacto e decisões tomadas.
2. Comparação visual antes/depois com captura real e, quando possível, vídeo curto de gameplay.
3. Testes realmente executados, resultados e métricas/limitações, separando headless de navegador e dispositivo.
4. Artefatos e Git (commit, estado, fonte/build Web).
5. Problemas restantes classificados, próximos passos e gate.
6. **Pare após entregar a Fase 1 melhorada. Aguarde aprovação explícita para Fase 2.**

## 12. Primeiro comando de trabalho para o Codex CLI

Ao receber autorização de execução do proprietário, trabalhe nesta ordem:

1. **Reconhecer o projeto**: ler checkout/docs, registrar branch/versão, estado, assets/licenças, reproduzir build e regressão da Fase 1. Se só existir PCK/ZIP Web, obter código-fonte atualizado antes de implementar.
2. **Auditar UI e jogo existente**: mapear as intenções e estados, reproduzir glifos quebrados e layout/resize, obter screenshot baseline em execução real.
3. **Tema e HUD**: criar tema/componentes/ícones legíveis, melhorar menu e HUD responsivos, manter todas as ações ligadas à lógica/testes.
4. **Cenário e personagens**: integrar arte original por camadas, mago, altar, peças e feedback de magia/estabilidade. Não mudar colisões e geometria.
5. **Validar redimensionamento**: solução estável de câmera/viewport/input; testar resoluções e resize durante partida.
6. **Regressão e performance**: suite existente e novos testes, partida padrão, desktop/browser/mobile real; comparar performance antes/depois e corrigir P0/P1.
7. **Entregar**: atualizar direção artística e relatório da Fase 1, apresentar screenshots reais, pacote Web, código-fonte e checklist; solicitar revisão visual e aprovação. Sem Fase 2 até autorização.

**Prioridade máxima agora: elevar a beleza, a identidade e a clareza da interface mantendo a diversão e a física existentes.**
