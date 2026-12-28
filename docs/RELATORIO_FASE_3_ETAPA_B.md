# Relatório — Fase 3, Etapa B: MVP solo (2026-12-28)

## Objetivo e escopo

Entregar o MVP solo da Fase 3 (subentregas 3.1, 3.2, 3.3 e parte solo
da 3.5 do plano), sem regredir a performance nem a coesão visual v4 da
Etapa A e sem quebrar o multiplayer de 2 clientes da Fase 2.
Multiplayer até 4, pacotes finais e o relatório/gate da Fase 3 são da
Etapa C. Versão: `0.4.0-fase3-etapa-b`. Regras oficiais: GDD §14
(escritas antes de codificar).

## O que o MVP solo contém

### Loop e fases (3.1)

- **Menu completo v4**, sem botão morto: Jogar (continua na próxima
  fase não vencida), Mapa da floresta, Escolher mago, Multiplayer (2),
  Configurações e Créditos. O mago selecionado guarda o menu.
- **Seleção funcional dos 4 magos**: cards com sprite v4, habilidade,
  contrapartida e destaque do selecionado; escolha salva no progresso.
- **3 fases da Floresta dos Cogumelos Rebeldes** (parâmetros em
  `StageDefinition` Resources, filas determinísticas):

  | Fase | Runa | Pedestal | Fila | Derrota | Estável | Evento |
  |---|---:|---:|---:|---:|---:|---|
  | 1 · Clareira dos Cogumelos | 300 px | 560 px | 14 | 4 perdidas | 3,0 s | aprendizado |
  | 2 · Bosque Elástico | 360 px | 480 px | 15 | 4 perdidas | 3,0 s | **cogumelo elástico** (material leve, bounce 0,55) |
  | 3 · Vento na Copa | 420 px | 440 px | 16 | 3 perdidas | 3,5 s | **vento leve** oscilante (período 9 s, máx. 55 px/s² no topo, indicador no HUD) |

- **Pontuação** (função pura testada): base 1000 na vitória (derrota =
  altura % × 4) + peças restantes×80 − tempo×2 − perdidas×150 +
  bônus de puzzles, mínimo 0. **Estrelas** 1–3 por limiares da fase,
  recorde por fase no mapa.
- **Progressão sequencial**: vencer desbloqueia a próxima fase;
  mapa mostra estrelas/recorde ou cadeado.
- **Save** `user://progresso.json`, **JSON versionado (v1)** com
  validação de tipos/faixas: mago, desbloqueio, recorde/estrelas/
  conclusão por fase, bônus pendente, puzzles entre fases feitos.
  Corrompido ou versão futura → padrão sem quebrar (cópia
  `.corrompido` preservada); versão antiga migra com padrões. Nunca
  carrega código/`.tres` do save.
- **Vitória/derrota** com pontuação detalhada, tempo/perdidas/altura e
  próximos passos: Puzzle da Floresta (quando houver), Próxima fase,
  Jogar de novo, Mapa, Menu.

### Puzzles (3.2) — arquitetura modular

Definição em Resource (`PuzzleDefinition`) + lógica pura
(`PuzzleSession`) + painel reutilizável (`RunePuzzlePanel`). Runas por
**forma + ícone + nome** (◆ Losango, ▲ Triângulo, ● Círculo,
■ Quadrado, ★ Estrela, ☾ Lua), botões grandes de toque.

- **Durante a fase — memória de sequência**: botão ✦ Runas liberado ao
  atingir 40% da altura (aviso único, não abre sozinho); no solo a
  construção **pausa** com o painel aberto. Sequência de 3 runas
  (fase 1) ou 4 (fases 2–3) mostrada e reproduzida; errar mostra de
  novo sem penalidade; acertar **recarrega a habilidade + 300 pts**,
  uma vez por partida.
- **Entre fases — ordem da floresta**: após vencer as fases 1 e 2,
  ordenar as runas pela pista do ciclo; acertar guarda **+500 pts**
  para a próxima fase (no save). Opcional: pular não bloqueia o
  desbloqueio. Em multiplayer os puzzles ficam desligados (pausa
  injusta é proibida; momento sincronizado é da Etapa C).

### Quatro magos (3.3) — intenção genérica com id do mago

`cast_ability(mage_id)` na simulação valida fase/cooldown/condições;
o cliente já envia `{"intent":"ability","mage_id":...}` e o servidor
recusa mago divergente da sala. Nenhum é obrigatoriamente superior:

| Mago | Habilidade | Números | Contrapartida |
|---|---|---|---|
| Fogo | Explosão Controlada | detona a peça mais alta, empurra vizinhas num raio de 190 px para fora/cima, cooldown 14 s | o empurrão pode derrubar a torre; a peça não volta |
| Gelo | Congelar | fixa a peça mais alta por 6 s, cooldown 12 s | superfície escorregadia (atrito 0,05) durante e 3 s após |
| Natureza | Raízes Ligantes | junta física entre as 2 peças mais altas por 8 s (alcance 260 px), cooldown 16 s | se uma cai, arrasta a outra; amortecimento alto |
| Arcano | Teleporte de Retorno | última peça solta volta a ser a ativa (janela 6 s; a próxima volta à fila), cooldown 20 s | janela curta e recarga longa |

### Áudio e configurações (3.5 solo)

- **Áudio original sintetizado por script**
  (`game/audio/generate_audio.py`, sem custo/terceiros; registro em
  `ASSET_LICENSES.md`): soltar, colisão, magia de cada mago, puzzle
  certo/errado, vitória, derrota, clique de UI e loop musical da
  floresta de 16 s — 12 OGG, ~86 KB no total.
- **Canais separados** Música/Efeitos/UI (`AudioDirector`), volumes e
  mudo persistidos; na Web o áudio só começa após a primeira
  interação (regra do navegador).
- **Configurações**: qualidade Baixa/Alta (padrão Baixa), contador de
  FPS, reduzir efeitos/tremor (amortece mago/feixe/impactos/vaga-lumes),
  volumes/mudo. **Créditos/atribuições** acessíveis no menu.

## Testes e resultados reais (evidências 24–27)

- **Harness solo expandido: 65/65 PASS** (headless): regressão da
  Fase 1; save roundtrip/corrompido/versão antiga/futura/valores
  inválidos; pontuação e estrelas exatas; catálogos; configurações e
  áudio (3 canais, 12 sons, efeito tocando); lógica de puzzle
  (erro/acerto); habilidades dos 4 magos (efeito/cooldown/
  contrapartida, inclusive janela do Arcano e empurrão do Fogo);
  puzzle durante com pausa e recompensa única; puzzle entre fases com
  bônus no save; **as 3 fases vencíveis por roteiro automatizado**
  (posicionamento assistido do fantasma logo acima do topo — prova
  fila/parâmetros, não habilidade de mira) com progressão real
  desbloqueando as fases em sequência; reinícios consecutivos.
- **Multiplayer 2 clientes: 13/13 sessões** (rede local real, mesmo
  orquestrador da Fase 2), divergência entre réplicas **0,0 px**,
  snapshot médio ~1.260 B a ~21 Hz, servidor CPU média 2,26% de 1
  núcleo e RSS ~129 MB. Nada quebrou; a habilidade genérica já viaja
  no protocolo e o servidor valida o mago da sala.
- **Validações**: import headless exit 0 sem erros; `--check-only`
  nos 34 scripts sem SCRIPT ERROR; menu e arena isolados headless OK.
- **Performance sem regressão relevante** (sonda da Etapa A, Xvfb,
  3 execuções): draw calls 80,0 na arena vazia (Etapa A: 77,0; +3 do
  botão de puzzle) e **105,0 vs 104,3** no estresse em estado
  comparável; física 0,335 ms vs 0,334 ms. Frame do Xvfb/llvmpipe
  varia entre execuções e não prediz o iPhone. Sem `_draw` caro por
  frame novo; HUD com cache; qualidade Baixa continua padrão.
- **Screenshots Xvfb 1280×720 conferidas** (menu, seleção, mapa,
  configurações, gameplay da fase 2 com Natureza/raízes/cogumelo,
  puzzle durante, puzzle entre fases, vitória) com iterações de
  legibilidade registradas na evidência 27.
- **Export Web atualizado** em `builds/web/`: HTTP local 200 em
  html/js/wasm/pck; `index.pck` **919.464 B** (Etapa A: 712.952 B;
  crescimento = áudio + cogumelo + MVP), wasm 39.514.754 B. Sem
  pacotes finais nesta etapa.

## Como o usuário valida no iPhone XR

1. Abrir a build Web atualizada no Safari (paisagem), qualidade
   **Baixa** (padrão), ligar **FPS** nas configurações.
2. Jogar o loop: escolher um mago, vencer a fase 1, fazer os dois
   puzzles, fechar e reabrir (progresso deve persistir).
3. Relatar: FPS típico/mínimo, versão do iOS/Safari, se o áudio toca
   após o primeiro toque, se a arte v4 e os novos elementos (cogumelo,
   runas, mapa) agradam e se algum mago parece forte/fraco demais.

## O que a Etapa C precisa fazer/sincronizar

1. **Multiplayer até 4 jogadores** nas 3 fases do MVP: slots/turnos
   para 4, mago por jogador (escolha no lobby/sala), entrada rápida
   básica, desconexão/reconexão com 4.
2. **Sincronizar habilidades**: o servidor já valida
   `ability + mage_id` e a simulação já executa as 4; falta o estado
   por jogador (cooldown individual), replicar raízes (junta +
   `rooted` já viaja no snapshot), explosão (remoção de peça já
   replica; falta o evento visual/sonoro) e teleporte de retorno
   (remoção + fantasma restaurado já replicam pelo snapshot).
3. **Puzzle durante em rede**: momento sincronizado sem pausa injusta
   (ex.: todos respondem ao mesmo marco, recompensa coletiva) e
   puzzle entre fases cooperativo ou por jogador — decisão de design
   a registrar no GDD antes de codificar.
4. **Fase/vento em rede**: servidor escolher a fase da sala (hoje fixa
   na fase 1/Gelo); vento é função pura do tempo da partida
   (`wind_accel_at`), pronto para o servidor autoritativo.
5. **Medições com 4 jogadores** (latência, banda, CPU/memória),
   sessões reais 1–4, playtest externo, pacotes finais, relatório e
   gate da Fase 3. Pendências herdadas: LAN real com 2 pessoas,
   playtest com 5 pessoas, iOS exato do aparelho.
