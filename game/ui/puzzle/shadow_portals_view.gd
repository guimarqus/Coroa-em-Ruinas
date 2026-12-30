class_name ShadowPortalsView
extends PuzzleView
## Apresentação do MP13: grade de portais (glifo+número, nunca só cor)
## e caminhos desenhados como traço colorido com o glifo do par.
## Entrada equivalente: tocar num portal e tocar nas células vizinhas
## (toque-a-toque), arrastar do portal até o gêmeo, ou teclado
## (1–5 seleciona o par, setas/WASD estendem, Z desfaz, Delete limpa).
## Botões grandes desfazem o último segmento ou limpam o par ativo.
## A vista só emite intenções; quem valida ocupação/cruzamento é a
## sessão (solo) ou o servidor (rede). Toque que nasceu na grade é
## marcado como tratado para não vazar para a torre no painel de rede.

## Cor por par (reforço visual; identidade é glifo+número+nome).
const PAIR_COLORS: Array[Color] = [Color(0.72, 0.45, 1.0),
	Color(1.0, 0.78, 0.25), Color(0.35, 0.85, 1.0),
	Color(0.45, 1.0, 0.55), Color(1.0, 0.5, 0.45)]
const STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT,
	Vector2i.DOWN, Vector2i.LEFT]

var _tiles: Array[PuzzleTile] = []
var _grid: GridContainer
var _status: Label
var _legend: Label
var _undo_button: Button
var _clear_button: Button
var _columns: int = 0
var _rows: int = 0
var _tile_size: int = 52
var _pairs: Array = []
var _obstacles: Array = []
var _active_pair: int = -1
var _dragging: bool = false
var _drag_cell: int = -1


func _ready() -> void:
	_status = label("", 16)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	# Grade à esquerda, botões e legenda em coluna lateral: empilhar
	# tudo em linhas estourava os 720 px e cortava o rodapé do painel.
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
	_undo_button = _compact_button("↩ Desfazer", 150,
		func() -> void: action_requested.emit("undo", {}))
	_undo_button.tooltip_text = "Desfazer o último segmento do par ativo"
	_clear_button = _compact_button("Limpar par", 150,
		func() -> void: action_requested.emit("clear", {}))
	_clear_button.tooltip_text = "Limpar o caminho do par ativo"
	side.add_child(_undo_button)
	side.add_child(_clear_button)
	_legend = label("", 13)
	_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legend.custom_minimum_size = Vector2(150, 0)
	side.add_child(_legend)
	# Sem rótulo de feedback próprio: ele vai na segunda linha do
	# status e o espaço é do rodapé dentro dos 720 px.


func _compact_button(caption: String, width: int,
		callback: Callable) -> Button:
	var result := PuzzleTile.new()
	result.text = caption
	result.custom_minimum_size = Vector2(width, 44)
	MedievalUI.style_button(result, MedievalUI.WOOD, 18)
	result.pressed.connect(callback)
	return result


func set_board(state: Dictionary) -> void:
	var columns: int = clampi(SafeConvert.as_int(state.get("columns", 5), 5), 5, 7)
	var rows: int = clampi(SafeConvert.as_int(state.get("rows", 5), 5), 5, 6)
	if columns != _columns or rows != _rows:
		_columns = columns
		_rows = rows
		_rebuild_grid()
	_pairs = SafeConvert.as_array(state.get("pairs", []))
	_obstacles = SafeConvert.as_array(state.get("obstacles", []))
	_active_pair = SafeConvert.as_int(state.get("active_pair"), -1)
	_status.text = "Portais conectados: %d de %d · Segmentos: %d\n%s" % [
		SafeConvert.as_int(state.get("connected_count"), 0),
		SafeConvert.as_int(state.get("total"), 0),
		SafeConvert.as_int(state.get("moves_used"), 0),
		SafeConvert.as_string(state.get("feedback"), "")]
	_legend.text = _legend_text()
	var can_edit: bool = _active_pair >= 0 \
		and _path_of(_active_pair).size() > 1
	_undo_button.disabled = not can_edit
	_clear_button.disabled = not can_edit
	_refresh_tiles()


func _legend_text() -> String:
	var parts: Array[String] = []
	for entry_variant: Variant in _pairs:
		var entry: Dictionary = SafeConvert.as_dict(entry_variant)
		parts.append("%s%d %s%s" % [
			SafeConvert.as_string(entry.get("glyph"), "?"),
			SafeConvert.as_int(entry.get("pair"), 0) + 1,
			SafeConvert.as_string(entry.get("name"), "portal"),
			" ✓" if SafeConvert.as_bool(entry.get("connected"), false) else ""])
	return "\n".join(parts) + "\n▣ pedra não atravessa"


## Altura da grade ≤ ~260 px para título/instrução/botões/rodapé
## caberem nos 720 px (captura conferida solo e rede).
func _rebuild_grid() -> void:
	for child: Node in _grid.get_children():
		child.free()
	_tiles.clear()
	_grid.columns = _columns
	# Largura: grade + coluna lateral (150) cabem no painel de rede
	# (476 px) também em 7 colunas; altura ≤ ~260 px.
	_tile_size = clampi(mini(252 / _columns, 240 / _rows), 36, 50)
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


func _path_of(pair: int) -> Array:
	if pair < 0 or pair >= _pairs.size():
		return []
	return SafeConvert.as_array(
		SafeConvert.as_dict(_pairs[pair]).get("path", []))


func _portal_pair_of(cell: int) -> int:
	for entry_variant: Variant in _pairs:
		var entry: Dictionary = SafeConvert.as_dict(entry_variant)
		if cell in SafeConvert.as_array(entry.get("ends", [])):
			return SafeConvert.as_int(entry.get("pair"), -1)
	return -1


func _owner_of(cell: int) -> int:
	for entry_variant: Variant in _pairs:
		var entry: Dictionary = SafeConvert.as_dict(entry_variant)
		if cell in SafeConvert.as_array(entry.get("path", [])):
			return SafeConvert.as_int(entry.get("pair"), -1)
	return -1


func _is_obstacle(cell: int) -> bool:
	return cell >= 0 and cell < _obstacles.size() \
		and SafeConvert.as_int(_obstacles[cell], 0) == 1


func _adjacent(a: int, b: int) -> bool:
	return absi(a % _columns - b % _columns) \
		+ absi(a / _columns - b / _columns) == 1


## Toque numa célula: estende se é o próximo passo válido do par
## ativo; senão seleciona o portal tocado; tocar na célula anterior
## do caminho desfaz um segmento. O resto é ignorado localmente (a
## sessão continua recusando qualquer intenção inválida).
func _press_cell(cell: int) -> void:
	if cell < 0 or cell >= _columns * _rows:
		return
	if _active_pair >= 0:
		var path: Array = _path_of(_active_pair)
		var connected: bool = SafeConvert.as_bool(
			SafeConvert.as_dict(_pairs[_active_pair]).get("connected"),
			false) if _active_pair < _pairs.size() else false
		if not connected and not path.is_empty() \
				and _adjacent(int(path[path.size() - 1]), cell) \
				and not _is_obstacle(cell) and _owner_of(cell) < 0 \
				and _portal_pair_of(cell) in [-1, _active_pair]:
			action_requested.emit("extend", {"cell": cell})
			return
		if path.size() > 1 and cell == int(path[path.size() - 2]):
			action_requested.emit("undo", {})
			return
	if _portal_pair_of(cell) >= 0:
		action_requested.emit("select", {"cell": cell})


## Arraste: emite um "extend" por célula atravessada, interpolando
## passos ortogonais quando o dedo pula células; o servidor/sessão
## valida cada segmento na ordem.
func _drag_to(cell: int) -> void:
	if cell < 0 or cell == _drag_cell or _drag_cell < 0:
		return
	var from := Vector2i(_drag_cell % _columns, _drag_cell / _columns)
	var to := Vector2i(cell % _columns, cell / _columns)
	while from != to:
		if from.x != to.x:
			from.x += signi(to.x - from.x)
		else:
			from.y += signi(to.y - from.y)
		action_requested.emit("extend",
			{"cell": from.y * _columns + from.x})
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
			_press_cell(cell)
			get_viewport().set_input_as_handled()
	elif released and _dragging:
		_dragging = false
		_drag_cell = -1
		get_viewport().set_input_as_handled()


## Teclado: 1–5 seleciona o par, setas/WASD estendem a ponta,
## Z/Backspace desfaz, Delete limpa o par ativo.
func _handle_key(keycode: Key) -> bool:
	if keycode >= KEY_1 and keycode <= KEY_5:
		var pair: int = int(keycode - KEY_1)
		if pair < _pairs.size():
			var ends: Array = SafeConvert.as_array(
				SafeConvert.as_dict(_pairs[pair]).get("ends", []))
			if not ends.is_empty():
				action_requested.emit("select", {"cell": int(ends[0])})
				return true
		return false
	match keycode:
		KEY_Z, KEY_BACKSPACE:
			action_requested.emit("undo", {})
			return true
		KEY_DELETE:
			action_requested.emit("clear", {})
			return true
	var direction: int = -1
	match keycode:
		KEY_UP, KEY_W:
			direction = 0
		KEY_RIGHT, KEY_D:
			direction = 1
		KEY_DOWN, KEY_S:
			direction = 2
		KEY_LEFT, KEY_A:
			direction = 3
	if direction < 0 or _active_pair < 0:
		return false
	var path: Array = _path_of(_active_pair)
	if path.is_empty():
		return false
	var head: int = int(path[path.size() - 1])
	var next: Vector2i = Vector2i(head % _columns, head / _columns) \
		+ STEPS[direction]
	if next.x < 0 or next.x >= _columns or next.y < 0 or next.y >= _rows:
		return true
	action_requested.emit("extend",
		{"cell": next.y * _columns + next.x})
	return true


func _refresh_tiles() -> void:
	for cell: int in _tiles.size():
		var tile: PuzzleTile = _tiles[cell]
		tile.mask = -1
		tile.powered = false
		tile.water = false
		tile.walls = 0
		tile.source = false
		tile.target = false
		tile.preview = 0
		tile.line_color = Color(0, 0, 0, 0)
		tile.disabled = true
		tile.modulate = Color(0.75, 0.75, 0.85)
		tile.text = ""
		tile.tooltip_text = ""
		tile.add_theme_font_size_override("font_size", 24 if _tile_size >= 42 else 18)
		tile.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
		tile.add_theme_color_override("font_disabled_color",
			Color(1.0, 0.96, 0.86))
		if _is_obstacle(cell):
			tile.text = "▣"
			tile.modulate = Color(0.55, 0.55, 0.65)
			tile.tooltip_text = "Pedra: o caminho não atravessa."
	# Caminhos: traço na cor do par ligando vizinhos do caminho.
	for entry_variant: Variant in _pairs:
		var entry: Dictionary = SafeConvert.as_dict(entry_variant)
		var pair: int = SafeConvert.as_int(entry.get("pair"), 0)
		var path: Array = SafeConvert.as_array(entry.get("path", []))
		var color: Color = PAIR_COLORS[pair % PAIR_COLORS.size()]
		for i: int in path.size():
			var cell: int = int(path[i])
			if cell < 0 or cell >= _tiles.size():
				continue
			var tile: PuzzleTile = _tiles[cell]
			var mask: int = 0
			for neighbor_index: int in [i - 1, i + 1]:
				if neighbor_index >= 0 and neighbor_index < path.size():
					var other: int = int(path[neighbor_index])
					var delta := Vector2i(other % _columns - cell % _columns,
						other / _columns - cell / _columns)
					var direction: int = STEPS.find(delta)
					if direction >= 0:
						mask |= 1 << direction
			tile.mask = mask
			tile.line_color = color
			tile.text = ShadowPortalsSession.pair_glyph(pair)
			tile.modulate = Color.WHITE
			tile.add_theme_color_override("font_color", color.lightened(0.35))
			tile.add_theme_color_override("font_disabled_color",
				color.lightened(0.35))
			tile.tooltip_text = "Caminho do par %s %d (%s)." % [
				ShadowPortalsSession.pair_glyph(pair), pair + 1,
				ShadowPortalsSession.pair_name(pair)]
			if pair == _active_pair:
				tile.preview = 2 if i == path.size() - 1 else 1
	# Portais por cima: glifo+número, contorno duplo no par ativo.
	for entry_variant: Variant in _pairs:
		var entry: Dictionary = SafeConvert.as_dict(entry_variant)
		var pair: int = SafeConvert.as_int(entry.get("pair"), 0)
		var color: Color = PAIR_COLORS[pair % PAIR_COLORS.size()]
		for end_variant: Variant in SafeConvert.as_array(entry.get("ends", [])):
			var cell: int = int(end_variant)
			if cell < 0 or cell >= _tiles.size():
				continue
			var tile: PuzzleTile = _tiles[cell]
			tile.text = "%s%d" % [ShadowPortalsSession.pair_glyph(pair),
				pair + 1]
			tile.add_theme_font_size_override("font_size", 26 if _tile_size >= 42 else 19)
			tile.add_theme_color_override("font_color", color.lightened(0.45))
			tile.add_theme_color_override("font_disabled_color",
				color.lightened(0.45))
			tile.modulate = Color(1.15, 1.15, 1.15)
			if pair == _active_pair and tile.preview == 0:
				tile.preview = 2
			tile.tooltip_text = "Portal %s %d (%s)%s. Toque para desenhar o caminho." % [
				ShadowPortalsSession.pair_glyph(pair), pair + 1,
				ShadowPortalsSession.pair_name(pair),
				" · conectado ✓" if SafeConvert.as_bool(
					entry.get("connected"), false) else ""]
	for tile: PuzzleTile in _tiles:
		tile.queue_redraw()
