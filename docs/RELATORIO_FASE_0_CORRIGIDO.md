# Relatório da Fase 0 — correções do gate (auditoria independente A01–A13)

Data: 2026-12-28 · Projeto: Coroa em Ruínas · Status: **correções aplicadas e validadas na Godot 4.7.2; gate aguardando aprovação explícita do usuário. Fase 1 NÃO iniciada, nenhum gameplay implementado.**

Base: PDF do usuário em `docs/auditoria/Coroa_em_Ruinas_Direcao_Artistica_Auditoria_e_Fase_1.pdf` — parecer "base aprovável, gate condicional", cinco P1 (A01–A05), sete P2 (A06–A12) e um P3 (A13). Celular de referência definido pelo usuário: **iPhone XR**. Relatório original preservado em `RELATORIO_FASE_0.md`; este documento é a seção de correção.

## Checklist A01–A13

| Item | Estado | Evidência |
|---|---|---|
| **A01 P1 — Build Web ausente do ZIP** | **Corrigido** (pacote) / **pendente** (navegador real, plano B abaixo) | Build reexportada da fonte corrigida (`docs/evidencias/06-export-web.log`, exit 0), servida localmente com HTTP 200 em todos os arquivos (`07-http-build-web.log`). Entregue em ZIP Web separado + manifesto SHA-256/bytes (ver "Pacotes"). **Não é teste de navegador**: este ambiente não tem navegador gráfico |
| **A02 P1 — Orientação como String** | **Corrigido e validado** | `project.godot`: `window/handheld/orientation=0`. Sonda na 4.7.2 (`05-orientacao-uid.log`): valor `0`, tipo `int`, propriedade tipo 2 (int) com enum `Landscape,Portrait,...` — Landscape=0 confirmado na versão fixada, não só na 4.8 da auditoria |
| **A03 P1 — Aparelho e metas** | **Corrigido** (versões pendentes do usuário) | `TEST_PLAN.md`: iPhone XR (1792×828, ≈19,5:9, a confirmar no aparelho), Safari iOS alvo, metas revisáveis Fases 1–2 (estabilidade 3 s hipótese, ~60 FPS, 5 playtesters maioria ≤5 min, objetivo ≤1 min, Fase 2 ~10 objetos físicos e 10 sessões sem falha) e protocolo de medição. Metas ≠ resultados. Versão do iOS e navegador desktop: **pendentes do usuário** |
| **A04 P1 — Decisões D1–D12** | **Corrigido** (D5/D9/D10 aguardam confirmação) | Registro único `DECISOES_D1_D12.md` com estado/responsável/prazo/plano B; ADR-0003 (servidor de teste local/LAN sem custo), ADR-0004 (pipeline arte/áudio IA+placeholders com aprovação), ADR-0005 (iPhone XR). Nada contratado |
| **A05 P1 — Git/recuperabilidade** | **Corrigido** | `git log --oneline` e `git status` abaixo; bundle Git gerado e **restauração testada** em pasta temporária (clone a partir do bundle + log), evidência no manifesto de pacotes |
| **A06 P2 — UID inválido** | **Corrigido e validado** | `uid://coroa_main_menu` removido; novo UID gerado pela engine (`ResourceUID.create_id()`) gravado na cena: `uid://cw0g53l83e1ii`. Sonda: `resource_uid=6369024736231781184`, `has_id=true` (`05-orientacao-uid.log`) |
| **A07 P2 — Status/versão rígidos** | **Corrigido** | `main_menu.gd` exibe "correções do gate aplicadas, aguardando aprovação para a Fase 1" e versão via `Engine.get_version_info()` com alvo 4.7.2 rotulado. Screenshot nova conferida: `docs/art/screenshot-fase0-corrigida.png` |
| **A08 P2 — Texturas mobile/VRAM** | **Corrigido com decisão registrada** | Preset Web: `vram_texture_compression/for_mobile=true` (ETC2/ASTC já importados via `import_etc2_astc=true`). Justificativa e custo em `PERFORMANCE.md`. Reexportação validada (exit 0, HTTP 200) |
| **A09 P2 — Backlog sem estimativas** | **Corrigido** | `BACKLOG.md`: tarefas 1–27 com faixas de esforço, dependências, responsável, critério e estado |
| **A10 P2 — Docs esqueleto** | **Corrigido** | `LORE.md`, `GAMEPLAY_SYSTEMS.md` (derrota, estabilidade/altura 3 s hipótese, gelo/cooldown/contrapartida), `PUZZLE_DESIGN.md`, `PERFORMANCE.md` (orçamento inicial como meta). Sem gameplay implementado |
| **A11 P2 — Reprodução e logs** | **Corrigido** | `README.md` e `AGENTS.md` com instruções Windows (PowerShell) e Linux: versão, templates, criar pasta de saída, import/check/export, servir e testar. Logs em `docs/evidencias/01–08` |
| **A12 P2 — Skills não revalidadas** | **Corrigido** (registro) | `AUDITORIA_SKILLS.md`: commits clonados (`9cbc5ca` MIT; `3f3d5be` sem licença), o que foi lido, scripts **não executados** e por quê (restrição de segurança do ambiente sobre conteúdo recém-clonado; conferência manual). Nada redistribuído |
| **A13 P3 — Conceito ≠ arte final** | **Corrigido** (registro) | `ASSET_LICENSES.md`: conceito dos magos gerado por IA, uso interno como conceito, fora do export, aprovação/pipeline pendentes (ADR-0004) |

Direção artística do PDF incorporada em `ART_DIRECTION.md` (paleta com hex, silhuetas, referências como princípios sem cópia, composição da arena da Fase 1, materiais, UI/HUD/mapa, pipeline), marcada como proposta a confirmar pelo usuário.

## Validações reais executadas (Godot 4.7.2-stable, neste ambiente)

| Validação | Comando (resumo) | Resultado |
|---|---|---|
| Versão | `godot --version` | `4.7.2.stable.official.ed1daf0bf`, exit 0 (`01-versao.log`) |
| Import | `--headless --path game --import` | exit 0, sem erros (`02-import.log`) |
| Execução da cena | `--headless --path game --quit-after 30` | exit 0, cena carregada (`03-execucao-cena.log`) |
| Sintaxe | `--check-only --script res://ui/main_menu/main_menu.gd` | exit 0 (`04-check-only.log`) |
| Orientação + UID | sonda `ProjectSettings`/`ResourceUID` | orientação `0/int`; UID válido `has_id=true` (`05-orientacao-uid.log`) |
| Export Web | `--export-release "Web" ../builds/web/index.html` (pasta criada antes) | exit 0 (`06-export-web.log`) |
| HTTP local | `python3 -m http.server` + curl | todos os arquivos HTTP 200, título correto (`07-http-build-web.log`). **Não é teste de navegador** |
| Screenshot | Godot com janela sob Xvfb 1280×720 | `docs/art/screenshot-fase0-corrigida.png`, conferida visualmente (`08-screenshot.log`; avisos de áudio dummy sem impacto) |

Não executado (declarado): navegador real desktop/mobile, dispositivo físico, toque real, rotação real, playtest, FPS/latência medidos, multiplayer. Tudo isso depende do usuário ou das próximas fases.

## Plano B — teste da build Web pelo usuário (iPhone XR + Windows)

1. Baixe `coroa-em-ruinas-web-fase0.zip`, extraia numa pasta do Windows (ex.: `C:\coroa-web\`).
2. Instale Python 3 se ainda não tiver (python.org) — ou use qualquer servidor estático.
3. No PowerShell, dentro da pasta extraída: `py -m http.server 8000`
4. **Desktop:** abra `http://localhost:8000` no navegador. Anote nome/versão do navegador.
5. **iPhone XR:** conecte na mesma rede Wi-Fi do PC; no PC rode `ipconfig` e anote o IPv4; no Safari abra `http://SEU-IP:8000` com o celular na **horizontal**. Se o Windows perguntar, permita o Python na rede privada.
6. Observe e relate: a página carrega até a tela "COROA EM RUÍNAS"? Quanto tempo leva (aprox.)? O botão **"Status do projeto"** responde ao toque/clique e troca o texto? Girar o celular mostra aviso ou quebra o layout? Alguma mensagem de erro na tela? Versão do iOS (Ajustes → Geral → Sobre)?
7. Console (opcional, desktop): F12 → aba Console; copie qualquer erro em vermelho. No Safari do iPhone, console exige Mac/Web Inspector — se não tiver, relate só o comportamento visível.

Qualquer falha aqui é dado de gate, não vergonha: relate o passo e a mensagem exata.

## Git (A05)

```
$ git log --oneline
b7e2aa7 Fase 0: correcoes do gate A01-A13 (orientacao, UID, iPhone XR, decisoes, backlog, docs, evidencias)
94ab9f6 Fase 0: relatorio com auditoria, evidencias de build Web e criterios do gate
ad2c0d5 Fase 0: projeto Godot 4.7.2, documentacao essencial e direcao de arte inicial

$ git status --short
(vazio — árvore limpa após o commit das correções; este relatório entra no commit seguinte,
cujo hash consta no manifesto de pacotes junto ao bundle restaurável testado)
```

## Pacotes de entrega (raiz do repositório, fora do Git)

- `coroa-em-ruinas-fonte-fase0-corrigido.zip` — fonte + docs (sem builds, sem `.git`).
- `coroa-em-ruinas-web-fase0.zip` — build Web reexportada da fonte corrigida.
- `coroa-em-ruinas.bundle` — histórico Git completo e restaurável (`git clone coroa-em-ruinas.bundle coroa-em-ruinas`), restauração testada.
- `MANIFESTO_PACOTES_FASE0.md` — SHA-256 e bytes de cada arquivo dos pacotes, tamanhos, evidência da restauração do bundle e hash do commit final.

## Critérios do gate atualizados

- [x] Engine/templates/build Web com evidência e plano B de navegador (A01/A02/A06/A07/A08 corrigidos e validados na 4.7.2).
- [x] Skills auditadas e registradas com licenças e limites (A12); nada redistribuído.
- [x] Documentos versionados e coerentes, sem esqueletos nos itens apontados (A10/A11); Git comprovado com bundle restaurável (A05).
- [x] D1–D12 consolidadas com estado e plano B (A04); D5/D9/D10 aguardam confirmação do usuário.
- [x] Aparelho de referência definido (iPhone XR) e metas Fases 1–2 registradas como metas (A03); backlog com estimativas (A09).
- [ ] Teste da build em navegador real (iPhone XR/Safari e Windows) pelo usuário — plano B acima.
- [ ] Versão do iOS e navegador desktop de referência informados pelo usuário.
- [ ] Aprovação da direção de arte/conceito e confirmação de D5/D9/D10.
- [ ] **Aprovação explícita do usuário para iniciar a Fase 1.**

## Limitações restantes

Sem navegador gráfico nem dispositivo físico neste ambiente; script de auditoria da skill grndctrl não executado (restrição de segurança; conferência manual); áudio de saída indisponível (driver dummy); framework de testes (GUT/gdUnit4 ou harness próprio) entra na preparação da Fase 1; servidor multiplayer é Fase 2. Nenhum custo, nenhuma publicação externa, nenhuma troca de engine, nenhum gameplay de Fase 1 nesta correção.

**Próximo passo:** usuário testa a build (plano B), confirma pendências e, se aprovar, autoriza explicitamente a Fase 1 — protótipo de 1 arena, Mago do Gelo, madeira/pedra, empilhar com física. Até lá, o projeto para aqui.
