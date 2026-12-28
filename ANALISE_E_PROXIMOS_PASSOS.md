# Coroa em Ruínas — análise do prompt mestre e próximos passos

Data: 2026-12-28
Status: prompt mestre compartilhado pelo usuário; desenvolvimento ainda não iniciado nesta conversa.

## O que está forte no prompt

- Núcleo claro: construção com física + puzzles + habilidades mágicas, sem virar jogo de luta genérico.
- Chefes e habilidades amarrados à mecânica central (construir, estabilizar, resolver enigmas).
- Decisões técnicas certas desde o início: Godot 4, GDScript, mobile first, touchscreen, exportação Web, multiplayer pensado na arquitetura (WebSocket, não ENet puro no navegador).
- Humor e identidade: quatro magos aprendizes, Coroa Rúnica fragmentada, final do vale-almoço.
- Fases de desenvolvimento, documentação obrigatória e critérios de aceitação explícitos.
- Regras anti-alucinação para o agente: não declarar meta sem medição, não deixar botão sem comportamento, testar multiplayer com clientes reais.

## Riscos principais

1. **O "MVP" do prompt não é um MVP.** A seção 22 exige ao mesmo tempo: física, 4 personagens com habilidades, puzzles durante e entre fases, primeiro bioma, chefe, solo, multiplayer de 4 validado, mobile, Web, save e menus. Isso é uma vertical slice grande / alpha, não o primeiro marco. Sem um corte menor, o agente tende a espalhar esforço e entregar tudo pela metade.
2. **Sincronização de física é o problema mais difícil do projeto.** Física 2D da Godot não é determinística entre clientes. Servidor autoritativo rodando a simulação e replicando estado é a direção certa, mas precisa ser prototipado cedo, com poucas peças, antes de construir campanha em cima.
3. **Escopo de conteúdo enorme para indie:** 4 biomas + região final, 5 chefes, 4 personagens, vários tipos de puzzle, party mode, rankings, skins. Ótimo como visão; precisa de backlog priorizado e cortes explícitos por marco.
4. **Skills de terceiros não verificadas:** os repositórios de skills citados devem ser auditados (scripts, dependências, compatibilidade de SO) antes de instalar qualquer coisa — o próprio prompt já pede isso, manter.
5. **Arte é o gargalo silencioso:** "indie comercial, nada genérico" exige pipeline de arte definido (quem desenha, estilo, tamanhos, atlas, parallax) já na Fase 0, senão o protótipo fica preso em placeholder.

## Corte recomendado: primeiro protótipo jogável (antes do MVP do prompt)

Objetivo: provar que empilhar peças com física é divertido em 2 minutos de partida.

- 1 arena (floresta simples, arte placeholder estilizada).
- Peças geométricas originais: mover, rotacionar, soltar; gravidade, colisão, empilhamento, tombar.
- 1 objetivo: alcançar a altura da runa e manter a estrutura estável por X segundos.
- 1 personagem (ex.: Mago do Gelo) com 1 habilidade (congelar/estabilizar peça) com cooldown.
- 2 materiais (madeira e pedra) via Resources.
- Controles: teclado/mouse e toque; exportação Web validada já aqui.
- Sem multiplayer, sem puzzles, sem campanha neste marco — mas código já separado em simulação x apresentação.

Marco seguinte (prova de multiplayer): 2 jogadores, mesma arena, servidor autoritativo via WebSocket, poucas peças, medir latência e divergência. Só depois escalar para 4 jogadores, puzzles e biomas.

## Fase 0 sugerida (documentos, sem código de gameplay)

1. GDD enxuto: regras do núcleo, vitória/derrota, habilidades e contrapartidas.
2. ADR multiplayer: WebSocket + servidor autoritativo, onde o servidor roda, custo e limites.
3. Arquitetura: pastas, sinais, Resources, separação simulação/apresentação.
4. Direção de arte: referências, paleta do bioma 1, silhuetas dos 4 magos, pipeline de assets.
5. Backlog por dependência com os marcos: protótipo → prova multiplayer → vertical slice (bioma 1 + chefe) → expansão.
6. Auditoria das skills dos dois repositórios citados antes de instalar.

## Decisões que valem confirmar com o usuário

- O prompt será usado no Codex, aqui com a Muse, ou nos dois (um planeja, outro implementa)?
- Existe repositório/projeto Godot já criado ou começamos do zero?
- Arte: você desenha, vai contratar, ou quer assets gerados/licenciados?
- Multiplayer online já no primeiro lançamento ou primeiro solo/local e online depois?
