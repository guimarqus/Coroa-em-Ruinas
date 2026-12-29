# Validação Web local da revisão visual — 2026-12-29

- Godot oficial 4.7.2-stable, preset `Web`, Compatibility, exportação de release sem threads.
- Servidor HTTP local `127.0.0.1:8000`: `index.html`, `index.js`, `index.wasm` e `index.pck` responderam HTTP 200 com os MIME esperados.
- Chromium automatizado via Playwright, janela 1280×720: menu carregou, botão Jogar abriu a arena solo, `SOLTAR` posicionou uma peça; a altura passou de 0% a 11% e o contador de peças de 14 a 13. Capturas reais em `docs/art/fase1-revisao-web-{menu,arena,peca-solta}.png`.
- Após resize para 844×390, captura `docs/art/fase1-revisao-web-844x390.png`: área jogável 693×390 com faixas laterais; HUD, botões, pedestal e runa visíveis.
- A primeira inspeção Web encontrou glifos substituídos por caixas. A versão validada usa `game/ui/theme/game_theme.tres` com Noto Sans, Noto Sans Symbols e Noto Sans Symbols 2, além de rótulos textuais para caracteres sem cobertura. As capturas finais mostram os glifos legíveis.
- A tela de créditos recebeu fonte e licença. Uma revisão de layout no Chromium corrigiu o conteúdo que encobria o botão Voltar; captura final `docs/art/fase1-revisao-web-creditos.png`.
- Console do Chromium na interação final: **0 erros**, 18 avisos WebGL `INVALID_OPERATION: bindBuffer/bufferSubData` registrados após a mudança de viewport. A cena continuou visível; origem e impacto no Safari/iPhone XR permanecem por verificar.

Isto é teste de navegador local automatizado, não teste em dispositivo físico nem playtest humano. A renderização no iPhone XR/Safari, toque, áudio, FPS e estética dependem de validação no aparelho.
