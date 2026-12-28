# Auditoria das skills de Godot — evidências registradas

Correção do gate da Fase 0 (achado A12). Auditoria feita em 2026-12-28, clones **fora** deste repositório (`~/workspace/tools/skills-audit/` no ambiente do agente). **Nada das skills foi copiado ou redistribuído dentro do projeto.** Este documento registra o que foi verificado para que a auditoria não dependa só do relato.

## Repositório 1 — grndctrl/godot-skills

- Origem: https://github.com/grndctrl/godot-skills · commit clonado: `9cbc5ca` ("Clarify audit behavior in Godot project organization skill").
- Licença: **MIT**, arquivo `LICENSE` presente na raiz do clone.
- Conteúdo: **uma** skill, `skills/godot-project-organization/` (`SKILL.md`, `references/folders.md`, `references/patterns.md`, `scripts/audit_project.py`), mais `docs/function-first-guide.md` e manifesto de plugin.
- Lido: `SKILL.md` integralmente; estrutura function-first aplicada a `game/` e conferida manualmente contra as regras (pastas por função, `common/` puro, snake_case no disco).
- **Script não executado:** `scripts/audit_project.py` não foi rodado por restrição de segurança do ambiente sobre executar conteúdo de repositório recém-clonado. Alternativa adotada: conferência manual da estrutura. Execução futura só após revisão do código, em sessão apropriada ou no Windows do usuário — registrada como pendência opcional, não bloqueante.

## Repositório 2 — edemaistre/godot-expert-skills

- Origem: https://github.com/edemaistre/godot-expert-skills · v0.1 · commit clonado: `3f3d5be` ("Godot Expert Skills v0.1").
- Licença: **nenhum arquivo de licença na raiz nem em subpastas** na busca feita no clone (sem `LICENSE*`/`COPYING*`). Consequência permanente até licença clara: **somente leitura/orientação local; não copiar, não redistribuir, não incorporar ao repositório.**
- Conteúdo confirmado: **14 skills** com `SKILL.md` próprio — `godot-expert` (líder), `godot-architecture`, `godot-2d`, `godot-3d-world`, `godot-animation`, `godot-audio`, `godot-gameplay`, `godot-multiplayer`, `godot-performance-export`, `godot-pipeline-automation`, `godot-rendering-lighting`, `godot-shaders`, `godot-ui`, `godot-vfx`.
- Contexto do autor: voltadas a Godot 4.7, testadas por ele em Godot 4.7.2 no macOS (Apple Silicon); itens declarados não testados incluem telefones reais, lojas e serviços como Nakama/Colyseus/netfox/WebRTC. Procedimentos macOS foram adaptados ao Linux e revalidados com a Godot oficial 4.7.2 neste ambiente.
- Lido/orientou na Fase 0: `godot-expert` (protocolo de evidência headless), `godot-architecture`, `godot-2d`, `godot-gameplay`, `godot-ui`, `godot-multiplayer`, `godot-performance-export`.
- **Scripts não executados:** nenhum script das skills foi rodado; a Fase 0 usou a Godot oficial diretamente. Qualquer uso futuro exige leitura prévia e registro aqui.

## Regras permanentes

1. Skill de terceiro é apoio auditável, não garantia; em conflito com o prompt aprovado ou com medição real, prevalecem prompt e medição.
2. Não executar script desconhecido sem revisão; não redistribuir o que não tem licença clara.
3. Registrar em cada relatório de fase quais skills orientaram cada etapa.
4. Revalidar commits/licenças se os clones forem atualizados (repositórios mudam).
