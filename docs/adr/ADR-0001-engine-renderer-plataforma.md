# ADR-0001 — Engine, versão, renderer e plataforma prioritária

Data: 2026-12-28 · Status: **aceito** (decisões aprovadas pelo usuário; versão fixada na auditoria da Fase 0)

## Contexto

Jogo indie 2D de construção com física, mobile first, jogável no navegador do celular sem instalação, com multiplayer online até 4 jogadores. O usuário aprovou Godot 4 + GDScript e proibiu troca de engine sem autorização.

## Decisão

- **Engine:** Godot **4.7.2-stable** (build oficial, sem C#), versão exata fixada. É a versão alvo/testada das skills godot-expert e estava disponível oficialmente para Linux/Windows/Web templates.
- **Linguagem:** GDScript tipado.
- **Renderer:** Compatibility (`gl_compatibility`), pela compatibilidade com Web e aparelhos modestos.
- **Plataforma prioritária:** Web Mobile (horizontal, 1280×720 base, stretch `canvas_items`; aspect inicial `expand`, alterado para `keep` pelo ADR-0007 em 2026-12-29). Complementares: Android, iOS, Windows.
- **Export Web sem threads** inicialmente: hospedagem estática simples, sem cabeçalhos COOP/COEP; reavaliar com medições de performance.

## Evidência da Fase 0

Download oficial de `Godot_v4.7.2-stable_linux.x86_64.zip` com SHA-512 conferido contra `SHA512-SUMS.txt` da release; `godot --version` → `4.7.2.stable.official.ed1daf0bf`; import e execução headless do projeto com saída 0 e sem erros no log. Build Web: ver `RELATORIO_FASE_0.md`.

## Consequências

- Atualizar a versão da Godot exige ADR novo e revalidação de exportações e skills.
- Compatibility limita alguns efeitos visuais avançados; a direção de arte cartunesca 2D não depende deles.
- No Windows do usuário, usar o editor 4.7.2 da mesma versão para abrir `game/project.godot`.
