# ADR-0007 — Mundo lógico fixo na revisão visual

Data: 2026-12-29 · Status: aceito para a revisão da apresentação existente.

## Contexto

O solo calculava o centro e a altura da base a partir do viewport ao entrar na arena. Um redimensionamento posterior não movia os corpos já criados; a apresentação podia deixar de corresponder à geometria da partida. O multiplayer já usava coordenadas autoritativas 1280×720.

## Decisão

Usar 1280×720 também no solo (`center_x=640`, `base_top_y=640`) e `canvas_items` com aspect `keep`. A Godot escala o quadro inteiro e acrescenta faixas quando a janela não é 16:9. Não se move collider, peça, runa nem guia após resize. A entrada continua convertida pelo viewport da Godot para as mesmas coordenadas lógicas.

## Consequências

- Gameplay e rede usam o mesmo espaço; resize não modifica simulação, cooldown ou posição das peças.
- Em 19,5:9 e 4:3 há faixas. A captura via `Viewport.get_texture()` contém apenas a área renderizada, não as faixas da janela.
- A área jogável fica menor em janelas estreitas. Os controles da arena foram ampliados para 80–84 unidades lógicas; validar tamanho CSS, safe area e toque no iPhone XR/Safari real antes de aprovar a apresentação.
- É uma mudança de apresentação, sem ajuste dos Resources de física, fila ou dificuldade.
