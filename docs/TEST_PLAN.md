# Plano de testes — Coroa em Ruínas

Regra central: **nunca inventar resultado.** Todo registro diz o tipo de teste: automatizado × simulado × navegador (desktop/mobile) × dispositivo físico × playtest com pessoas. Código de saída 0 não prova ausência de erro: ler o log.

## Ambiente verificado na Fase 0 (2026-12-28)

- Muse (Linux): Ubuntu 24.04.5 LTS x86_64, 4 CPUs, 7,8 GiB RAM, ~149 GiB livres.
- Godot **4.7.2-stable** oficial Linux x86_64, checksum SHA-512 conferido; headless funcional.
- Python 3.12.3, Node v24.22.1, npm 10.9.4, Git 2.43.0, ffmpeg, Xvfb disponíveis.
- Sem navegador gráfico no PATH deste ambiente; sem dispositivo físico. Testes de navegador real e celular dependem do usuário (Windows/celular) ou de ambiente futuro — registrar como pendência, não como aprovado.
- Dispositivo móvel intermediário de referência: **a definir com o usuário** (modelo/SO/navegador). Sem ele, metas de FPS/latência são hipóteses.

## Comandos de validação recorrentes

```bash
godot --version
godot --headless --path game --import
godot --headless --path game --quit-after 30
godot --headless --path game --export-release "Web" ../builds/web/index.html
```

## Testes obrigatórios por fase (resumo; detalhe no prompt mestre)

| Fase | Testes |
|---|---|
| 0 | Import headless sem erros; cena principal roda headless; build Web gerada e arquivos servidos via HTTP local (curl); screenshot quando viável |
| 1 | Física/empilhamento automatizado onde possível; export Web; FPS medido; playtest com pessoas de fora (diversão, justiça da física, controles de toque) |
| 2 | Clientes reais conectados (2), consistência de estado, latência/banda/CPU medidos, desconexão, rede degradada, trapaça simples |
| 3 | Loop completo por jogador novo; save/carregar; puzzles; 4 clientes reais; usabilidade mobile |
| 4 | Bioma 1 ponta a ponta; performance em aparelho de referência; custo de produção medido |
| 5–7 | Regressão por bioma/modo; balanceamento com dados de playtest; exportações finais por plataforma |

## Metas numéricas iniciais [hipóteses a validar]

- 60 FPS em dispositivos compatíveis; alternativa estável de menor qualidade em aparelhos modestos.
- Partida do protótipo compreensível em < 1 min sem tutorial longo.
- Latência aceitável e nº de partidas sem falha: definir com medições da Fase 2, não antes.

## Como registrar

Cada fase gera `docs/RELATORIO_FASE_<N>.md` com comandos, saídas resumidas, evidências (arquivos, screenshots, tamanhos) e critérios aprovados/pendentes.
