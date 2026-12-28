# ADR-0004 — Pipeline de arte e áudio (D9/D10)

Data: 2026-12-28 · Status: **proposto, aguardando confirmação do usuário** (correção do gate da Fase 0, achado A04)

## Contexto

Arte é o gargalo silencioso do projeto (4 biomas, chefes, animações). Quem produz arte/áudio ainda não foi decidido pelo usuário; nenhum custo pode ser assumido sem autorização.

## Decisão proposta

- **Conceito:** imagens geradas por IA com direção do agente, sempre marcadas como conceito e submetidas à aprovação do usuário antes de qualquer produção definitiva (ex.: folha dos 4 magos, `docs/art/conceito-magos.png`).
- **Protótipo/MVP:** placeholders originais estilizados coerentes com `ART_DIRECTION.md`; nada de asset copiado de jogos existentes.
- **Produção:** sprites/UI em PNG transparente, ícones simples em SVG, atlas por bioma, texturas moderadas para mobile; animação com esqueletos 2D/tweens e frame a frame só onde o exagero pedir.
- **Áudio:** original (gerado/produzido para o projeto) ou devidamente licenciado; trilhas por bioma e feedback por material/magia/puzzle; origem e licença de cada recurso em `ASSET_LICENSES.md`.
- **Contratação/compra** de arte, áudio, ferramentas ou assinaturas: somente com autorização prévia e orçamento aprovado.

## Consequências

- Custo de produção por asset/bioma será medido na vertical slice (Fase 4) antes de expandir a campanha.
- Se o usuário preferir outro caminho (desenhar, contratar, licenciar), este ADR é substituído sem retrabalho de código.
- Conceito não é arte final nem sprite; direitos/pipeline aprovados antes de distribuição.
