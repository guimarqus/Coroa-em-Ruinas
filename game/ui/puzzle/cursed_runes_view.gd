class_name CursedRunesView
extends PuzzleView
## Apresentação do MP10: grade de runas acesas (◆) e apagadas (◇),
## glifo + legenda + contagem, nunca só cor.
##
## Decisão de prévia (efeito antes da confirmação, sem depender de
## hover): selecionar → confirmar, igual no toque, no mouse e no
## teclado. Passar o mouse ou focar já destaca a cruz que o toque
## alternaria; o primeiro toque/clique/Enter numa runa a seleciona
## (contorno duplo nela, simples nas vizinhas afetadas) e o segundo
## toque na mesma runa confirma a alternância. Tocar em outra runa
## só move a seleção. A seleção é local de cada cliente — em rede,
## só a confirmação vira intenção para o servidor. Ao abrir, a runa
## central vem selecionada como demonstração da cruz (tutorial).

var _tiles: Array[PuzzleTile] = []
var _grid: GridContainer
var _status: Label
var _hint: Label
var _feedback: Label
var _size: int = 0
var _cells: Array = []
var _selected: int = -1
var _hovered: int = -1


func _ready() -> void:
	_status = label("", 17)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_grid)
	add_child(label("◆ acesa · ◇ apagada · contorno = cruz do toque (duplo = runa escolhida)", 13))
	_hint = label("", 15)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_hint)
	_feedback = label("", 15)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_feedback)


func set_board(state: Dictionary) -> void:
	var board_size: int = clampi(SafeConvert.as_int(state.get("size", 3), 3), 3, 5)
	if board_size != _size:
		_size = board_size
		for child: Node in _grid.get_children():
			child.free()
		_tiles.clear()
		_grid.columns = _size
		# Células compactas: a grade cabe no painel solo e no lateral
		# de rede (476 px) também em 5×5, com alvo de toque ≥ 48 px.
		var tile_size: int = clampi(216 / _size, 48, 72)
		for i: int in _size * _size:
			var tile := PuzzleTile.new()
			tile.custom_minimum_size = Vector2.ONE * tile_size
			tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tile.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			MedievalUI.style_button(tile, MedievalUI.WOOD, tile_size / 2)
			tile.pressed.connect(func() -> void: _press_cell(i))
			tile.mouse_entered.connect(func() -> void: _preview_cell(i))
			tile.focus_entered.connect(func() -> void: _preview_cell(i))
			tile.mouse_exited.connect(func() -> void: _preview_cell(-1))
			tile.focus_exited.connect(func() -> void: _preview_cell(-1))
			_grid.add_child(tile)
			_tiles.append(tile)
		# Demonstração inicial da cruz (tutorial): centro selecionado.
		_selected = (_size / 2) * _size + _size / 2
		_hovered = -1
	_cells = SafeConvert.as_array(state.get("cells", []))
	var total: int = SafeConvert.as_int(state.get("total"), _size * _size)
	_status.text = "Acesas: %d/%d · Toques: %d" % [
		SafeConvert.as_int(state.get("lit_count"), 0), total,
		SafeConvert.as_int(state.get("moves_used"), 0)]
	_feedback.text = SafeConvert.as_string(state.get("feedback"), "")
	_feedback.visible = not _feedback.text.is_empty()
	_refresh_tiles()


## Primeiro toque seleciona (mostra a cruz); segundo na mesma runa
## confirma e emite a intenção. Seleção nunca vai para a rede.
func _press_cell(cell: int) -> void:
	if cell == _selected:
		_selected = -1
		action_requested.emit("toggle", {"cell": cell})
	else:
		_selected = cell
	_refresh_tiles()


## Passar o mouse/focar só antecipa a prévia; não arma a confirmação
## (no toque não há hover antes do primeiro toque).
func _preview_cell(cell: int) -> void:
	_hovered = cell
	_refresh_tiles()


func _refresh_tiles() -> void:
	if _tiles.is_empty():
		return
	var preview_center: int = _hovered if _hovered >= 0 else _selected
	var affected: Array[int] = []
	if preview_center >= 0:
		affected = CursedRunesSession.affected_cells(preview_center, _size)
	for i: int in _tiles.size():
		var tile: PuzzleTile = _tiles[i]
		var lit: bool = i < _cells.size() \
			and SafeConvert.as_int(_cells[i], 0) == 1
		tile.mask = -1
		tile.powered = false
		tile.water = false
		tile.walls = 0
		tile.source = false
		tile.target = false
		tile.preview = 2 if i == preview_center else (1 if i in affected else 0)
		tile.text = "◆" if lit else "◇"
		tile.modulate = Color(1.35, 1.12, 0.62) if lit else Color(0.58, 0.58, 0.72)
		tile.tooltip_text = "Runa %s. Toque para selecionar; toque de novo para alternar a cruz." \
			% ("acesa" if lit else "apagada")
		tile.queue_redraw()
	if _selected >= 0:
		_hint.text = "Toque de novo na runa destacada para alternar %d runas." \
			% CursedRunesSession.affected_cells(_selected, _size).size()
	elif preview_center >= 0:
		_hint.text = "Toque para selecionar e ver a cruz antes de confirmar."
	else:
		_hint.text = "Selecione uma runa para ver a cruz do toque."
