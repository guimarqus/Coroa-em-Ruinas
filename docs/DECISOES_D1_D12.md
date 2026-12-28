# Registro único de decisões D1–D12 — Coroa em Ruínas

Consolidado na correção do gate da Fase 0 (achado A04 da auditoria independente). Origem: `FASE_0_PLANEJAMENTO.md` seção 5. Estado em 2026-12-28. "Decidida" = aprovada pelo usuário ou fixada com evidência; "pendente" = aguarda confirmação dele, com proposta padrão assumida e plano B — decisão assumida não é decisão escondida.

| # | Decisão | Estado | Definição / proposta | Responsável | Prazo/fase | Plano B |
|---|---|---|---|---|---|---|
| D1 | Versão da Godot | **Decidida** | 4.7.2-stable fixada (checksum conferido, ADR-0001) | Agente | Fase 0 ✔ | Atualizar só com ADR novo + revalidação de export/skills |
| D2 | Renderer | **Decidida** | Compatibility (aprovado pelo usuário, ADR-0001) | Usuário/agente | Fase 0 ✔ | Efeitos limitados compensados pela direção de arte 2D |
| D3 | Transporte de rede | **Decidida como estratégia** | WebSocket (WSS se a página for HTTPS), sujeito à validação da Fase 2 (ADR-0002) | Agente | Validar Fase 2 | Se WebSocket falhar nas medições, ADR novo com alternativas e aprovação |
| D4 | Autoridade da simulação | **Decidida como estratégia** | Servidor autoritativo headless; clientes enviam intenções (ADR-0002) | Agente | Provar Fase 2 | Se inviável, reavaliar com dados; nunca presumir sincronização por replay de comandos |
| D5 | Onde hospedar o servidor de teste | **Pendente de confirmação** (proposta sem custo) | Fase 2: servidor local/LAN (máquina do agente e/ou Windows do usuário na mesma rede). Hospedagem externa só com autorização e custo medido (ADR-0003) | Usuário confirma; agente executa | Antes da Fase 2 | Testes locais com rede degradada simulada; adiar teste remoto até haver hospedagem autorizada |
| D6 | Orientação da tela | **Decidida** | Horizontal nas partidas; `window/handheld/orientation=0` (Landscape) corrigido e validado na 4.7.2 | Usuário/agente | Fase 0 ✔ | Aviso de orientação no navegador se o aparelho estiver em pé (a testar no iPhone XR) |
| D7 | Mago do protótipo | **Decidida** | Mago do Gelo, 1 habilidade de estabilizar/congelar | Agente (registrado, revisável) | Fase 1 | Trocar de mago não muda o núcleo; decisão reversível antes da Fase 1 |
| D8 | Objetivo do protótipo | **Decidida como hipótese** | Altura da runa estável por 3 s; derrota a especificar no início da Fase 1 (opções em `GAMEPLAY_SYSTEMS.md`) | Agente propõe; playtest valida | Fase 1 | Ajustar tempo/tolerância/derrota com dados de playtest |
| D9 | Pipeline de arte | **Pendente de confirmação** (proposta padrão) | Conceitos por IA + placeholders originais estilizados até a vertical slice; aprovação do usuário antes de arte definitiva; PNG transparente, SVG p/ ícones, atlas por bioma (ADR-0004, `ART_DIRECTION.md`) | Usuário confirma; agente produz conceitos | Confirmar antes da Fase 4; conceitos desde já | Se IA não for aceita para produção, contratar/licenciar com autorização e orçamento |
| D10 | Quem produz arte/áudio | **Pendente do usuário** (proposta padrão) | Combinação: agente gera conceitos/placeholders e áudio original simples; usuário aprova; contratação só com autorização. Licenças registradas em `ASSET_LICENSES.md` | Usuário decide | Antes da Fase 4 (arte) e do MVP (áudio mínimo) | Assets licenciados gratuitos com licença clara registrada; nunca custo sem autorização |
| D11 | Idioma inicial | **Decidida** | Português brasileiro primeiro; estrutura de localização desde o MVP | Usuário/agente | Fase 0 ✔ / MVP | Localização completa na Fase 7 |
| D12 | Monetização | **Decidida** | Fora do escopo inicial; nenhuma vantagem paga nem retenção manipulativa | Usuário | — | Se um dia houver, só cosmética e com aprovação explícita |

## Decisões complementares registradas nesta correção

- **Aparelho de referência:** iPhone XR (usuário, 2026-12-28); Safari iOS como navegador mobile alvo; versão exata do iOS e navegador desktop pendentes de confirmação dele (ADR-0005, `TEST_PLAN.md`).
- **Texturas mobile:** compressão VRAM móvel ativada no preset Web (A08, ver `PERFORMANCE.md`).
- **Skills de terceiros:** orientação auditável, sem redistribuição sem licença (ver `AUDITORIA_SKILLS.md`).

## O que continua dependendo do usuário

Aprovação explícita do gate da Fase 0 para iniciar a Fase 1; teste da build Web no iPhone XR e no Windows; versão do iOS; navegador desktop de referência; confirmação de D5, D9 e D10; aprovação da direção de arte/conceito dos magos.
