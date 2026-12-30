class_name MazeView
extends PuzzleView
## Apresentação do MP09: grade do labirinto (paredes como traço
## grosso nas bordas, nunca só cor) ao lado de botões de direção
## grandes — o caminho acessível mínimo. Setas/WASD e deslize na
## grade também emitem a mesma intenção "move": a arena já ignora
## teclas com o painel aberto, e o deslize só é capturado (e marcado
## como tratado) quando começa dentro da grade, para não vazar para
## os controles da torre no layout de rede não modal.
## Glifos das fontes embutidas: ● esfera, ★ saída, ⚷ chave,
## ▣ porta, ○ entrada, · caminho já percorrido.

const ARROWS: Array[String] = ["↑", "→", "↓", "←"]
const DIRECTION_NAMES: Array[String] = ["cima", "direita", "baixo", "esquerda"]
const SWIPE_MIN_PIXELS: float = 24.0

var _tiles: Array[PuzzleTile] = []
var _grid: GridContainer
var _status: Label
var _feedback: Label
var _columns: int = 0
var _rows: int = 0
var _swipe_start: Vector2 = Vector2.INF


func _ready() -> void:
	_status = label("", 17)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 3)
	_grid.add_theme_constant_override("v_separation", 3)
	_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_grid)
	row.add_child(_direction_pad())
	var legend: Label = label(
		"● esfera · ★ saída · ⚷ chave · ▣ porta · traço grosso = parede", 13)
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(legend)
	_feedback = label("", 15)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_feedback)


## Cruz de direções com alvos de toque grandes (48 px lógicos).
func _direction_pad() -> GridContainer:
	var pad := GridContainer.new()
	pad.columns = 3
	pad.add_theme_constant_override("h_separation", 4)
	pad.add_theme_constant_override("v_separation", 4)
	pad.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# Posições da cruz: direção ou -1 (espaçador).
	for slot: int in [-1, 0, -1, 3, -1, 1, -1, 2, -1]:
		if slot < 0:
			var spacer := Control.new()
			spacer.custom_minimum_size = Vector2.ONE * 48
			pad.add_child(spacer)
			continue
		var direction: int = slot
		# PuzzleTile tem margem de conteúdo compacta; um Button comum
		# com o tema de madeira inflaria a cruz além do painel de rede.
		var pad_button := PuzzleTile.new()
		pad_button.text = ARROWS[direction]
		pad_button.custom_minimum_size = Vector2.ONE * 48
		MedievalUI.style_button(pad_button, MedievalUI.WOOD, 28)
		pad_button.pressed.connect(func() -> void:
			action_requested.emit("move", {"direction": direction}))
		pad_button.tooltip_text = "Mover a esfera para %s" % DIRECTION_NAMES[direction]
		# Sem foco: as setas do teclado movem a esfera, não o foco.
		pad_button.focus_mode = Control.FOCUS_NONE
		pad.add_child(pad_button)
	return pad


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey:
		var key: InputEventKey = event
		if not key.pressed or key.echo:
			return
		var direction: int = direction_for_key(key.keycode)
		if direction >= 0:
			action_requested.emit("move", {"direction": direction})
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		var pressed: bool = event.pressed
		var position: Vector2 = event.position
		if pressed and _grid.get_global_rect().has_point(position):
			_swipe_start = position
			get_viewport().set_input_as_handled()
		elif not pressed and _swipe_start != Vector2.INF:
			var direction: int = direction_for_swipe(position - _swipe_start)
			_swipe_start = Vector2.INF
			if direction >= 0:
				action_requested.emit("move", {"direction": direction})
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _swipe_start != Vector2.INF:
		# Deslize que nasceu na grade não move a peça da torre.
		get_viewport().set_input_as_handled()


static func direction_for_key(keycode: Key) -> int:
	match keycode:
		KEY_UP, KEY_W:
			return 0
		KEY_RIGHT, KEY_D:
			return 1
		KEY_DOWN, KEY_S:
			return 2
		KEY_LEFT, KEY_A:
			return 3
	return -1


## Direção dominante do deslize; -1 se curto demais (toque, não
## deslize — toque na grade não move a esfera).
static func direction_for_swipe(delta: Vector2) -> int:
	if delta.length() < SWIPE_MIN_PIXELS:
		return -1
	if absf(delta.x) >= absf(delta.y):
		return 1 if delta.x > 0.0 else 3
	return 2 if delta.y > 0.0 else 0


func set_board(state: Dictionary) -> void:
	var columns: int = clampi(SafeConvert.as_int(state.get("columns", 7), 7), 5, 8)
	var rows: int = clampi(SafeConvert.as_int(state.get("rows", 5), 5), 4, 6)
	if columns != _columns or rows != _rows:
		_columns = columns
		_rows = rows
		for child: Node in _grid.get_children():
			child.free()
		_tiles.clear()
		_grid.columns = columns
		# Grade + cruz cabem no painel lateral de rede (476 px):
		# grade ≤ ~270 px + separação + cruz de 152 px.
		var tile_size: int = clampi(252 / columns, 30, 40)
		for i: int in columns * rows:
			var tile := PuzzleTile.new()
			tile.custom_minimum_size = Vector2.ONE * tile_size
			tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tile.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			tile.focus_mode = Control.FOCUS_NONE
			tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
			MedievalUI.style_button(tile, MedievalUI.WOOD, 24)
			_grid.add_child(tile)
			_tiles.append(tile)
	var walls: Array = SafeConvert.as_array(state.get("walls", []))
	var visited: Array = SafeConvert.as_array(state.get("visited", []))
	var player: int = SafeConvert.as_int(state.get("player"), -1)
	var start: int = SafeConvert.as_int(state.get("start"), -1)
	var exit_cell: int = SafeConvert.as_int(state.get("exit"), -1)
	var key_cell: int = SafeConvert.as_int(state.get("key"), -1)
	var door_cell: int = SafeConvert.as_int(state.get("door"), -1)
	var has_key: bool = SafeConvert.as_bool(state.get("has_key"), false)
	for i: int in _tiles.size():
		var tile: PuzzleTile = _tiles[i]
		tile.mask = -1
		tile.powered = false
		tile.water = false
		tile.source = false
		tile.target = false
		tile.walls = clampi(SafeConvert.as_int(
			walls[i] if i < walls.size() else 15, 15), 0, 15)
		tile.disabled = true
		tile.modulate = Color.WHITE
		tile.add_theme_font_size_override("font_size", 24)
		tile.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
		tile.add_theme_color_override("font_disabled_color", Color(1.0, 0.96, 0.86))
		if i == player:
			tile.text = "●"
			tile.add_theme_font_size_override("font_size", 30)
			tile.modulate = Color(1.5, 1.15, 0.45)
			tile.tooltip_text = "Esfera arcana"
		elif i == exit_cell:
			tile.text = "★"
			tile.modulate = Color(0.6, 1.45, 0.7)
			tile.tooltip_text = "Saída do labirinto"
		elif i == key_cell and not has_key:
			tile.text = "⚷"
			tile.modulate = Color(1.5, 1.25, 0.4)
			tile.tooltip_text = "Chave da porta"
		elif i == door_cell:
			tile.text = "▣"
			tile.modulate = Color(0.65, 1.3, 0.75) if has_key \
				else Color(1.35, 0.6, 0.5)
			tile.tooltip_text = "Porta aberta com a chave" if has_key \
				else "Porta trancada: pegue a chave ⚷"
		elif i == start:
			tile.text = "○"
			tile.modulate = Color(0.85, 0.9, 1.1)
			tile.tooltip_text = "Entrada do labirinto"
		elif i in visited:
			tile.text = "·"
			tile.modulate = Color(0.8, 0.85, 1.1)
			tile.tooltip_text = "Caminho já percorrido"
		else:
			tile.text = ""
			tile.tooltip_text = ""
		tile.queue_redraw()
	var moves_used: int = SafeConvert.as_int(state.get("moves_used"), 0)
	var move_limit: int = SafeConvert.as_int(state.get("move_limit"), 0)
	var status_text: String = "Movimentos: %d" % moves_used
	if move_limit > 0:
		status_text += "/%d · restam %d" % [move_limit,
			maxi(0, move_limit - moves_used)]
	else:
		status_text += " · sem limite"
	if SafeConvert.as_int(state.get("keys_total"), 0) > 0:
		status_text += " · ⚷ chave: %s" % ("coletada ✓" if has_key else "não coletada")
	_status.text = status_text
	_status.add_theme_color_override("font_color",
		Color(1.0, 0.55, 0.45) if move_limit > 0 \
			and move_limit - moves_used <= 3 else MedievalUI.PARCHMENT)
	_feedback.text = SafeConvert.as_string(state.get("feedback"), "")
	_feedback.visible = not _feedback.text.is_empty()
