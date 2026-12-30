class_name KnightPathView
extends PuzzleView
## Apresentação do MP18: grade de casas obrigatórias (◆), início
## (○), chegada (★), pedras (▣) e cavaleiro (♞) — glifo + número
## da ordem visitada + nome na legenda, nunca só cor. O caminho
## visitada mostra o número da ordem e as casas do próximo
## passo possível têm contorno simples; o
## cavaleiro, contorno duplo. Entrada equivalente: tocar na
## próxima casa, arrastar o caminho pela grade (arrastar de volta
## desfaz), setas/WASD no passo ortogonal e botão/tecla de
## desfazer (Z/Backspace/U). Na variante de salto em L (parâmetro
## knight_jump) as setas não se aplicam: toca-se numa casa ◆ com
## contorno, e a legenda ensina o salto. A vista só emite
## intenções; quem valida passo/revisita/chegada é a sessão (solo)
## ou o servidor (rede). Toque que nasceu na grade é marcado como
## tratado para não vazar para a torre no painel de rede.

const STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT,
	Vector2i.DOWN, Vector2i.LEFT]

var _tiles: Array[PuzzleTile] = []
var _grid: GridContainer
var _status: Label
var _legend: Label
var _undo_button: PuzzleTile
var _columns: int = 0
var _rows: int = 0
var _tile_size: int = 56
var _path: Array = []
var _next_cells: Array = []
var _knight_jump: bool = false
var _dragging: bool = false
var _drag_cell: int = -1
## Espelho otimista do caminho durante o arraste (o estado
## autoritativo continua mandando na renderização).
var _drag_path: Array[int] = []


func _ready() -> void:
	_status = label("", 16)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	# Grade à esquerda, desfazer e legenda em coluna lateral:
	# empilhar tudo em linhas estourava os 720 px do painel.
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_grid)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 8)
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(side)
	# PuzzleTile tem margem compacta; Button comum com o tema de
	# madeira inflaria a coluna e o rodapé sairia dos 720 px.
	_undo_button = PuzzleTile.new()
	_undo_button.text = "↩ Desfazer passo"
	_undo_button.custom_minimum_size = Vector2(150, 48)
	MedievalUI.style_button(_undo_button, MedievalUI.WOOD, 17)
	_undo_button.pressed.connect(func() -> void:
		action_requested.emit("undo", {}))
	_undo_button.tooltip_text = "Desfazer o último passo, sem penalidade (tecla Z)"
	_undo_button.focus_mode = Control.FOCUS_NONE
	side.add_child(_undo_button)
	_legend = label("", 13)
	_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legend.custom_minimum_size = Vector2(150, 0)
	side.add_child(_legend)
	# Sem rótulo de feedback próprio: ele vai na segunda linha do
	# status e o espaço é do rodapé dentro dos 720 px.


func set_board(state: Dictionary) -> void:
	var columns: int = clampi(SafeConvert.as_int(state.get("columns", 3), 3), 3, 6)
	var rows: int = clampi(SafeConvert.as_int(state.get("rows", 3), 3), 3, 6)
	if columns != _columns or rows != _rows:
		_columns = columns
		_rows = rows
		_rebuild_grid()
	_path = SafeConvert.as_array(state.get("path", []))
	_next_cells = SafeConvert.as_array(state.get("next_cells", []))
	_knight_jump = SafeConvert.as_bool(state.get("knight_jump"), false)
	_status.text = "Casas visitadas: %d de %d\n%s" % [
		SafeConvert.as_int(state.get("visited_count"), 0),
		SafeConvert.as_int(state.get("total"), 0),
		SafeConvert.as_string(state.get("feedback"), "")]
	_legend.text = _legend_text()
	_undo_button.disabled = _path.size() <= 1
	_refresh_tiles(state)


func _legend_text() -> String:
	var movement: String = "salto em L (2+1) para casa com contorno" \
		if _knight_jump else "passo ortogonal ↑ → ↓ ← ou arraste"
	return "♞ cavaleiro · 1 = início\n★ chegada (última casa)\n◆ casa obrigatória\n▣ pedra · nº = ordem\n%s" % movement


## Altura da grade ≤ ~300 px e largura + coluna lateral (150 px)
## cabendo no painel de rede (476 px) também em 4×4/5×4.
func _rebuild_grid() -> void:
	for child: Node in _grid.get_children():
		child.free()
	_tiles.clear()
	_grid.columns = _columns
	_tile_size = clampi(mini(276 / _columns, 300 / _rows), 42, 72)
	for cell: int in _columns * _rows:
		var tile := PuzzleTile.new()
		tile.custom_minimum_size = Vector2.ONE * _tile_size
		tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tile.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		tile.focus_mode = Control.FOCUS_NONE
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		MedievalUI.style_button(tile, MedievalUI.WOOD, 24)
		_grid.add_child(tile)
		_tiles.append(tile)


func _refresh_tiles(state: Dictionary) -> void:
	var obstacles: Array = SafeConvert.as_array(state.get("obstacles", []))
	var next_cells: Array = SafeConvert.as_array(state.get("next_cells", []))
	var start_cell: int = SafeConvert.as_int(state.get("start"), -1)
	var finish_cell: int = SafeConvert.as_int(state.get("finish"), -1)
	var head: int = int(_path[-1]) if not _path.is_empty() else -1
	for cell: int in _tiles.size():
		var tile: PuzzleTile = _tiles[cell]
		tile.mask = -1
		tile.powered = false
		tile.water = false
		tile.walls = 0
		tile.source = false
		tile.target = false
		tile.preview = 1 if cell in next_cells else 0
		tile.line_color = Color(0, 0, 0, 0)
		tile.disabled = true
		tile.modulate = Color.WHITE
		tile.add_theme_font_size_override("font_size", 24)
		tile.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
		tile.add_theme_color_override("font_disabled_color",
			Color(1.0, 0.96, 0.86))
		if cell < obstacles.size() \
				and SafeConvert.as_int(obstacles[cell], 0) == 1:
			tile.text = "▣"
			tile.preview = 0
			tile.modulate = Color(0.55, 0.55, 0.65)
			tile.tooltip_text = "Pedra: não é casa do caminho."
		elif cell == head:
			tile.text = "♞"
			tile.preview = 2
			tile.add_theme_font_size_override("font_size", 32)
			tile.modulate = Color(1.5, 1.15, 0.45)
			tile.tooltip_text = "Cavaleiro: casa nº %d do caminho." % _path.size()
		elif cell in _path:
			tile.text = str(_path.find(cell) + 1)
			tile.modulate = Color(0.85, 1.1, 0.8)
			tile.tooltip_text = "Casa nº %d, já visitada uma única vez." \
				% (_path.find(cell) + 1)
		elif cell == finish_cell:
			tile.text = "★"
			tile.modulate = Color(0.6, 1.45, 0.7)
			tile.tooltip_text = "Chegada: só como última casa, depois de todas as ◆."
		elif cell == start_cell:
			tile.text = "○"
			tile.tooltip_text = "Início do caminho (casa nº 1)."
		else:
			tile.text = "◆"
			tile.modulate = Color(0.9, 0.85, 1.1)
			tile.tooltip_text = "Casa obrigatória: passe uma única vez."
	# Sem traço sobre as casas: o número da ordem precisa ficar
	# legível (o traço do PuzzleTile passa pelo centro e o cobre).
	for tile: PuzzleTile in _tiles:
		tile.queue_redraw()


## Toque numa casa: casa anterior desfaz; qualquer outra emite o
## passo e a sessão/servidor explica se for ilegal (pedra,
## revisita, diagonal, chegada cedo) sem alterar o caminho.
func _press_cell(cell: int) -> void:
	if cell < 0 or cell >= _columns * _rows:
		return
	if _path.size() > 1 and cell == int(_path[-2]):
		action_requested.emit("undo", {})
		return
	action_requested.emit("step", {"cell": cell})


## Arraste ortogonal: emite um passo por casa atravessada,
## interpolando quando o dedo pula casas; arrastar de volta sobre
## a casa anterior desfaz. No salto em L não há arraste.
func _drag_to(cell: int) -> void:
	if cell < 0 or cell == _drag_cell or _drag_cell < 0 or _knight_jump:
		return
	var from := Vector2i(_drag_cell % _columns, _drag_cell / _columns)
	var to := Vector2i(cell % _columns, cell / _columns)
	while from != to:
		if from.x != to.x:
			from.x += signi(to.x - from.x)
		else:
			from.y += signi(to.y - from.y)
		var next: int = from.y * _columns + from.x
		if _drag_path.size() > 1 and next == _drag_path[-2]:
			action_requested.emit("undo", {})
			_drag_path.pop_back()
		elif next not in _drag_path:
			action_requested.emit("step", {"cell": next})
			# Só espelha passo plausível (vizinha da ponta): passo
			# ilegal é explicado pela sessão e não entra no espelho.
			if not _drag_path.is_empty() and absi(next % _columns
					- _drag_path[-1] % _columns) + absi(next / _columns
					- _drag_path[-1] / _columns) == 1:
				_drag_path.append(next)
	_drag_cell = cell


func _cell_at(position: Vector2) -> int:
	var rect: Rect2 = _grid.get_global_rect()
	if not rect.has_point(position) or _columns == 0:
		return -1
	var local: Vector2 = position - rect.position
	var stride: float = float(_tile_size + 4)
	var x: int = clampi(int(local.x / stride), 0, _columns - 1)
	var y: int = clampi(int(local.y / stride), 0, _rows - 1)
	return y * _columns + x


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey:
		var key: InputEventKey = event
		if key.pressed and not key.echo and _handle_key(key.keycode):
			get_viewport().set_input_as_handled()
		return
	var pressed: bool = false
	var released: bool = false
	var position: Vector2 = Vector2.INF
	if event is InputEventScreenTouch:
		pressed = event.pressed
		released = not event.pressed
		position = event.position
	elif event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		released = not event.pressed
		position = event.position
	elif event is InputEventScreenDrag and _dragging:
		_drag_to(_cell_at(event.position))
		get_viewport().set_input_as_handled()
		return
	elif event is InputEventMouseMotion and _dragging \
			and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag_to(_cell_at(event.position))
		get_viewport().set_input_as_handled()
		return
	else:
		return
	if pressed:
		var cell: int = _cell_at(position)
		if cell >= 0:
			_dragging = true
			_drag_cell = cell
			_drag_path.clear()
			for visited: Variant in _path:
				_drag_path.append(int(visited))
			_press_cell(cell)
			# Espelho do toque inicial para o arraste continuar dele.
			if _drag_path.size() > 1 and cell == _drag_path[-2]:
				_drag_path.pop_back()
			elif cell in _next_cells:
				_drag_path.append(cell)
			get_viewport().set_input_as_handled()
	elif released and _dragging:
		_dragging = false
		_drag_cell = -1
		_drag_path.clear()
		get_viewport().set_input_as_handled()


## Teclado: setas/WASD dão o passo ortogonal a partir do
## cavaleiro; Z/Backspace/U desfazem. No salto em L, só desfazer.
func _handle_key(keycode: Key) -> bool:
	match keycode:
		KEY_Z, KEY_BACKSPACE, KEY_U:
			action_requested.emit("undo", {})
			return true
	if _knight_jump or _path.is_empty():
		return false
	var direction: int = direction_for_key(keycode)
	if direction < 0:
		return false
	var head: int = int(_path[-1])
	var next: Vector2i = Vector2i(head % _columns, head / _columns) \
		+ STEPS[direction]
	if next.x < 0 or next.x >= _columns or next.y < 0 or next.y >= _rows:
		return true
	action_requested.emit("step", {"cell": next.y * _columns + next.x})
	return true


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
