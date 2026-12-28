# Relatório da Fase 0 — Planejamento e validação do ambiente

Data: 2026-12-28 · Projeto: Coroa em Ruínas · Status: **executada, aguardando aprovação do gate para a Fase 1**

## Objetivo da fase

Auditar capacidades reais do ambiente, verificar/instalar a Godot, auditar as skills, criar os arquivos fundamentais do projeto, configurar Git, validar exportação Web mínima, consolidar documentos essenciais e preparar a direção artística inicial — sem implementar gameplay da Fase 1.

## 1. Auditoria de capacidades (evidências de 2026-12-28)

| Capacidade | Classificação | Evidência |
|---|---|---|
| Sistema operacional | Disponível | Ubuntu 24.04.5 LTS x86_64, kernel 7.0.0-58-generic, 4 CPUs, 7,8 GiB RAM, ~149 GiB livres em `~` |
| Terminal e comandos | Disponível | Shell bash com execução real de todos os comandos deste relatório |
| Instalar e executar a Godot | Disponível | Godot 4.7.2-stable oficial baixada, SHA-512 conferido, `--version` → `4.7.2.stable.official.ed1daf0bf` |
| Python | Disponível | Python 3.12.3 (Pillow 10.2.0 presente) |
| Node.js e npm | Disponível | Node v24.22.1, npm 10.9.4 |
| Git | Disponível | git 2.43.0; repositório criado e commitado (seção 5) |
| Acesso ao GitHub | Disponível | Clones dos 2 repositórios de skills e download da release oficial da Godot concluídos |
| Criar/modificar/armazenar arquivos | Disponível | Projeto, docs, screenshot, conceito e build gravados em `~/workspace/coroa-em-ruinas/` |
| Testes automatizados | Parcialmente disponível | Validações headless executadas (import, execução, check, export). Framework de testes (GUT/gdUnit4) ainda não instalado — entra quando houver código de gameplay (Fase 1) |
| Godot headless | Disponível | `--headless --import`, execução da cena e `--check-only` com saída 0 e logs limpos |
| Export templates | Disponível | `Godot_v4.7.2-stable_export_templates.tpz` (1,2 GB) baixado da release oficial, SHA-512 conferido; templates Web instalados em `~/.local/share/godot/export_templates/4.7.2.stable/` |
| Gerar build Web | Disponível | Build gerada em `builds/web/` (39 MB), seção 4 |
| Executar build em navegador | **Indisponível neste ambiente** | Sem Chromium/Chrome/Firefox no PATH. Verificação feita por HTTP local + curl (não é teste de navegador). Teste real depende do usuário (Windows/celular) |
| Gerar/importar assets visuais | Disponível | Ícone SVG original criado; folha de conceito dos 4 magos gerada por IA (`docs/art/conceito-magos.png`); screenshot real da cena via Xvfb |
| Produzir/importar áudio | Parcialmente disponível | ffmpeg presente; ambiente sem placa de som (Godot caiu para driver dummy no teste com janela). Nenhum áudio produzido nesta fase; produção/licenças a definir |
| Executar servidor multiplayer | Parcialmente disponível | Ambiente roda processos e servidores locais (evidência: servidor HTTP local da build). Servidor Godot headless ainda não provado — é exatamente a Fase 2. Nenhuma hospedagem externa contratada |
| Disponibilizar arquivos para download | Disponível | Zip do projeto gerado (`coroa-em-ruinas-fase0.zip`); build Web em `builds/web/` |
| Preservar progresso entre sessões | Disponível | Workspace persistente + Git local com histórico. Sem remoto configurado (publicação externa exige aprovação) |

Limitações registradas: `/tmp` é tmpfs de 512 MB (extrair templates completos lá falhou com "disk full"; resolvido extraindo só os templates Web direto ao destino). Sem navegador gráfico, sem dispositivo físico, sem áudio de saída neste ambiente.

## 2. Godot fixada

- **Versão exata: Godot 4.7.2-stable** (`4.7.2.stable.official.ed1daf0bf`), build padrão sem C#, Linux x86_64 neste ambiente; no Windows do usuário, usar o editor 4.7.2 da mesma versão.
- Origem: release oficial `godotengine/godot` no GitHub. Checksums SHA-512 do editor e dos templates conferidos contra o `SHA512-SUMS.txt` da release: **OK** nos dois.
- Instalação fora do repositório: `~/workspace/tools/godot/`. Renderer Compatibility, conforme ADR-0001.

## 3. Auditoria das skills

Clones shallow em `~/workspace/tools/skills-audit/` (fora do repo; nada redistribuído dentro do projeto).

**grndctrl/godot-skills** (commit `9cbc5ca`, licença **MIT** com arquivo LICENSE): contém uma skill, `godot-project-organization`. SKILL.md lido integralmente; estrutura function-first aplicada ao projeto. O script de auditoria Python **não foi executado** nesta sessão por restrição de segurança do ambiente sobre executar conteúdo de repositório recém-clonado; a estrutura foi conferida manualmente contra as regras da skill. Alternativa: rodar o script após revisão, em sessão futura ou no Windows do usuário.

**edemaistre/godot-expert-skills** (v0.1, commit `3f3d5be`): 14 skills `godot-*` confirmadas no clone. **Confirmado: não há arquivo de licença na raiz** (nem em subpastas, na busca feita). Consequência: uso apenas como leitura/orientação local; nenhum arquivo copiado para o projeto; redistribuição proibida até licença clara. Autor testou em macOS/Godot 4.7.2; procedimentos foram adaptados ao Linux e revalidados com a Godot oficial. Scripts das skills não executados.

Skills que orientaram cada etapa desta fase:

| Etapa | Skill orientadora | Como foi usada |
|---|---|---|
| Estrutura do projeto | godot-project-organization | Pastas function-first, snake_case no disco, `common/` puro |
| Protocolo de validação | godot-expert | Headless como verdade, ler log (não só exit code), evidência antes de declarar pronto, screenshot com janela (Xvfb) |
| Arquitetura/docs | godot-architecture | Resources tipados, simulação × apresentação, save como dado, sem varredura de pasta em runtime |
| Cena inicial/UI | godot-ui, godot-2d | Control com âncoras/containers, stretch canvas_items/expand |
| Estratégia de rede | godot-multiplayer | WebSocket para Web, autoridade no servidor, plano de prova da Fase 2 |
| Exportação | godot-performance-export | Preset Web sem threads, templates oficiais, verificação de artefatos |

## 4. Projeto criado e validações executadas

Projeto em `game/` (function-first: `addons/ assets/ common/ config/ entities/ localization/ stages/ ui/ utilities/ tests/`), `project.godot` com nome "Coroa em Ruínas", Compatibility, 1280×720 horizontal, stretch adequado, locale pt-BR, cena principal `ui/main_menu/main_menu.tscn` (tela inicial placeholder estilizada, script GDScript tipado, botão funcional de status — sem gameplay), ícone SVG original (coroa rachada), `export_presets.cfg` com preset Web.

Testes executados (automatizados/headless, neste ambiente):

| Teste | Comando (resumo) | Resultado |
|---|---|---|
| Versão da engine | `godot --version` | `4.7.2.stable.official.ed1daf0bf`, saída 0 |
| Import do projeto | `godot --headless --path game --import` | Saída 0, ícone importado, sem erros no log |
| Execução da cena principal | `godot --headless --path game --quit-after 30` | Saída 0; log: `[Coroa em Ruínas] Cena principal carregada. Versão 0.0.1-fase0` |
| Checagem de script | `godot --headless --check-only --script ui/main_menu/main_menu.gd` | Saída 0, sem erros |
| Screenshot real | Godot com janela sob Xvfb 1280×720 + captura do viewport | `docs/art/screenshot-fase0.png` (46 KB), conferido visualmente |
| Exportação Web | `godot --headless --export-release "Web" ../builds/web/index.html` | Saída 0; build de 39 MB (index.html, index.wasm 38 MB, index.pck 15 KB, index.js e ícones) |
| Servir a build | `python3 -m http.server` + curl | `index.html`, `index.wasm`, `index.pck`, `index.js` todos **HTTP 200**; título da página "Coroa em Ruínas" |

**Não executado (declarado, não presumido):** abertura da build em navegador real (desktop ou mobile), teste em dispositivo físico, playtest com pessoas, FPS/latência medidos, servidor multiplayer. A build Web está gerada e servível; falta o teste de navegador, que depende do usuário ou de ambiente com navegador.

Procedimento reproduzível para o usuário (Windows): instalar Godot 4.7.2 + export templates, abrir `game/project.godot`, F5 para rodar; para a Web, usar o preset Web já configurado ou servir a pasta `builds/web/` do zip com um servidor estático e abrir no navegador do PC e do celular, registrando carregamento e erros de console.

## 5. Git

Repositório inicializado em `~/workspace/coroa-em-ruinas/` (branch `main`, identidade local do agente), incluindo documentos de planejamento aprovados, docs essenciais e `game/`. Builds, binários da Godot e zips fora do versionamento via `.gitignore`. Commits e status final registrados na entrega desta fase (ver `git log --oneline`).

## 6. Documentos consolidados

`README.md`, `AGENTS.md`, `docs/GDD.md`, `docs/ARCHITECTURE.md`, `docs/DEVELOPMENT_PLAN.md`, `docs/MULTIPLAYER.md`, `docs/TEST_PLAN.md`, `docs/ART_DIRECTION.md`, `docs/adr/ADR-0001` (engine/renderer/plataforma) e `ADR-0002` (multiplayer), estruturas mínimas de `LORE.md`, `GAMEPLAY_SYSTEMS.md`, `PUZZLE_DESIGN.md`, `PERFORMANCE.md`, `ASSET_LICENSES.md` e `CHANGELOG.md`. Documentação proporcional: o GDD resume as regras oficiais; o prompt mestre revisado continua sendo a visão completa.

## 7. Direção artística inicial

Propostas detalhadas em `docs/ART_DIRECTION.md`: estilo cartunesco artesanal, paleta base com hex, silhuetas dos 4 magos, Cavaleiro do Vazio, Rei e Rei Cogumelo, Floresta dos Cogumelos Rebeldes, blocos/materiais, UI/menu/mapa e pipeline a confirmar. Folha de conceito dos 4 magos gerada por IA em `docs/art/conceito-magos.png` (1280×960) — **conceito aguardando aprovação, não é arte final**. Screenshot da tela placeholder em `docs/art/screenshot-fase0.png`.

## 8. Decisões técnicas registradas

Godot 4.7.2 fixada; Compatibility; Web Mobile prioritário horizontal; WebSocket + servidor autoritativo headless como estratégia (validação na Fase 2); export Web sem threads; pt-BR; Git local sem remoto; skills como orientação auditável, sem cópia/redistribuição; nenhum custo pago; monetização fora do escopo. Detalhes: ADR-0001 e ADR-0002.

## 9. Problemas encontrados e correções

1. Extração dos templates em `/tmp` falhou (tmpfs de 512 MB, "disk full") → extraídos apenas os templates Web direto ao diretório oficial de templates. Templates de outras plataformas ficam no `.tpz` guardado, para instalar quando necessário.
2. Sem navegador no ambiente → build verificada por HTTP/curl; teste de navegador registrado como pendência do usuário, não como aprovado.
3. Sem áudio de saída → Godot usou driver dummy no teste com janela; sem impacto nesta fase.
4. Skill sem licença (edemaistre) → uso restrito a leitura/orientação; nada copiado ao repo.
5. Script de auditoria do grndctrl não executado por restrição de segurança do ambiente → conferência manual da estrutura; execução futura após revisão.

## 10. Critérios de aceitação da Fase 0

Aprovados com evidência:

- [x] Ambiente auditado com evidências; Godot 4.7.2 instalada, checksum conferido e executada headless.
- [x] Skills auditadas (licenças, conteúdo, compatibilidade) e uso por etapa registrado.
- [x] Projeto Godot criado na estrutura adotada, cena principal executável, sem gameplay prematuro.
- [x] Git configurado com commit inicial e builds fora do versionamento.
- [x] Export templates instalados (Web) e build Web mínima gerada e servida localmente (HTTP 200 nos arquivos principais).
- [x] Documentos essenciais e ADRs consolidados e versionados.
- [x] Direção artística inicial proposta, com folha de conceito dos magos para aprovação.
- [x] Screenshot real da cena capturado e conferido.
- [x] Zip do projeto gerado para download.
- [x] Nenhum custo pago, nenhuma publicação externa, nenhuma redistribuição sem licença.

Pendentes (dependem do usuário ou de ambiente futuro):

- [ ] Abrir a build Web em navegador desktop real e em navegador mobile real; registrar carregamento/erros.
- [ ] Definir dispositivo móvel intermediário de referência para metas de performance.
- [ ] Aprovar (ou ajustar) a folha de conceito dos magos e a direção de arte proposta.
- [ ] Decidir quem produz arte e áudio nas próximas fases.
- [ ] **Aprovar o gate da Fase 0 para iniciar a Fase 1 (protótipo).**

## 11. Próxima etapa recomendada

Com a aprovação do gate: Fase 1 — protótipo de 1 arena, Mago do Gelo com 1 habilidade, madeira e pedra, mover/rotacionar/soltar com física, objetivo de altura estável, controles de toque e desktop, export Web validada e playtest para responder: **empilhar com física é divertido?**
