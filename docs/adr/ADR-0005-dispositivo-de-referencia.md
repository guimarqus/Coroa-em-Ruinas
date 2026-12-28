# ADR-0005 — Dispositivo e navegadores de referência (A03)

Data: 2026-12-28 · Status: **aceito** (aparelho definido pelo usuário; versões pendentes de confirmação dele)

## Contexto

Metas de FPS, carregamento e usabilidade precisam de um aparelho real de referência. O ambiente do agente não tem navegador gráfico nem dispositivo físico.

## Decisão

- **Celular de referência: iPhone XR** (definido pelo usuário em 2026-12-28). Tela 1792×828, proporção ≈19,5:9 — especificação de referência a confirmar no aparelho (resolução lógica, área segura).
- **Navegador mobile alvo: Safari no iOS** desse aparelho. Versão exata do iOS/Safari: **pendente de confirmação do usuário** — não presumir.
- **Navegador desktop:** a confirmar pelo usuário no Windows (nome e versão).
- Layouts testados também em 16:9 e 4:3; áreas seguras e alvos de toque grandes são requisito, não enfeite.
- Metas numéricas das Fases 1–2 e protocolo de medição em `TEST_PLAN.md` — metas revisáveis, não resultados.

## Consequências

- Validação em navegador/aparelho real depende do usuário seguindo o procedimento do relatório corrigido; o agente não declara esse teste como feito.
- Se o aparelho de referência mudar, metas são reancoradas e este ADR é atualizado.
