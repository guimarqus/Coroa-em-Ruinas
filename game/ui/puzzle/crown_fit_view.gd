class_name CrownFitView
extends PuzzleView
## Bandeja + grade reconstruídas conforme o layout da dificuldade
## (3 fragmentos 4×3, 4 em 5×3, 5 em 6×3); células encolhem para
## caber no painel lateral de rede sem estourar os 720 px.
var _state: Dictionary = {}
var _selected: int = 0
var _rotation: int = 0
var _tray: Array[PuzzleTile] = []
var _cells: Array[PuzzleTile] = []
var _selection: Label
var _row: HBoxContainer
var _width: int = 0
var _height: int = 0
var _piece_count: int = 0


func _ready() -> void:
	_selection = label("Fragmento 1 · canto superior esquerdo", 17)
	add_child(_selection)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_row)
	add_child(button("Devolver fragmento selecionado", func() -> void:
		action_requested.emit("return", {"piece": _selected}), Vector2(0, 48)))


func _rebuild(width: int, height: int, piece_count: int) -> void:
	_width = width
	_height = height
	_piece_count = piece_count
	_selected = clampi(_selected, 0, maxi(0, piece_count - 1))
	for child: Node in _row.get_children():
		child.free()
	_tray = []
	_cells = []
	var tray := VBoxContainer.new()
	_row.add_child(tray)
	var tray_height: int = 58 if piece_count <= 3 else 50
	for i: int in piece_count:
		var tile := PuzzleTile.new()
		tile.custom_minimum_size = Vector2(88, tray_height)
		MedievalUI.style_button(tile)
		tile.tooltip_text = "Selecionar fragmento %d; pode arrastar até a grade." % (i + 1)
		tile.drag_data = {"piece": i}
		tile.pressed.connect(func() -> void:
			_selected = i
			_rotation = 0
			_refresh_selection())
		tray.add_child(tile)
		_tray.append(tile)
	tray.add_child(button("Girar", func() -> void:
		_rotation = (_rotation + 1) % 4
		_refresh_selection(), Vector2(88, 54)))
	var grid := GridContainer.new()
	grid.columns = width
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	_row.add_child(grid)
	var cell_size: int = 76 if width <= 4 else (62 if width == 5 else 54)
	for i: int in width * height:
		var tile := PuzzleTile.new()
		tile.custom_minimum_size = Vector2.ONE * cell_size
		tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tile.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		MedievalUI.style_button(tile, MedievalUI.ICE, 23)
		tile.tooltip_text = "Colocar: linha %d, coluna %d" % [i / width + 1, i % width + 1]
		tile.accept_piece = true
		tile.pressed.connect(func() -> void: _place(_selected, i))
		tile.dropped.connect(func(data: Dictionary) -> void: _place(int(data["piece"]), i))
		tile.preview_valid = func(data: Dictionary) -> bool: return _valid_preview(int(data["piece"]), i)
		tile.mouse_entered.connect(func() -> void:
			tile.modulate = Color(0.75, 1, 0.75) if _valid_preview(_selected, i) else Color(1, 0.7, 0.7))
		grid.add_child(tile)
		_cells.append(tile)


func _place(piece: int, cell: int) -> void:
	# Arrastar fragmento não selecionado usa giro 0 (o giro guardado é
	# do fragmento selecionado); a prévia usa a mesma regra.
	var rotation: int = _rotation if piece == _selected else 0
	action_requested.emit("place", {"piece": piece, "x": cell % _width, "y": cell / _width, "rotation": rotation})


func _valid_preview(piece: int, cell: int) -> bool:
	# Prévia apenas visual; a sessão autoritativa valida de novo no commit.
	var shapes: Array = SafeConvert.as_array(_state.get("shapes", []))
	var placements: Array = SafeConvert.as_array(_state.get("placements", []))
	if shapes.size() != _piece_count or placements.size() != _piece_count:
		return false
	var trial := CrownFitSession.new(PuzzleRegistry.DEFINITIONS["crown_fit"])
	trial.width = _width
	trial.height = _height
	trial.mask = []
	for mask_cell: Variant in SafeConvert.as_array(_state.get("mask", [])):
		trial.mask.append(SafeConvert.as_int(mask_cell, -1))
	trial.shapes = shapes.duplicate(true)
	trial.placements = placements.duplicate(true)
	return trial.apply_action("place", {"piece": piece, "x": cell % _width, "y": cell / _width,
		"rotation": _rotation if piece == _selected else 0})


func _refresh_selection() -> void:
	_selection.text = "Fragmento %d · giro %d° · coloque pelo canto" % [_selected + 1, _rotation * 90]
	var shapes: Array = SafeConvert.as_array(_state.get("shapes", []))
	if shapes.size() != _piece_count:
		return
	for i: int in _piece_count:
		_tray[i].shape = CrownFitSession.rotated_cells(shapes[i], _rotation if i == _selected else 0)
		_tray[i].modulate = Color.WHITE if i == _selected else Color(0.7, 0.7, 0.7)
		_tray[i].queue_redraw()


func set_board(state: Dictionary) -> void:
	_state = state
	var width: int = clampi(SafeConvert.as_int(state.get("width", 4), 4), 4, 6)
	var height: int = clampi(SafeConvert.as_int(state.get("height", 3), 3), 3, 3)
	var shapes: Array = SafeConvert.as_array(state.get("shapes", []))
	if width != _width or height != _height or shapes.size() != _piece_count:
		_rebuild(width, height, shapes.size())
	var mask: Array = SafeConvert.as_array(state.get("mask", []))
	for i: int in _cells.size():
		_cells[i].disabled = i not in mask
		_cells[i].text = ""
		_cells[i].modulate = Color.WHITE
	var placements: Array = SafeConvert.as_array(state.get("placements", []))
	if placements.size() == _piece_count and shapes.size() == _piece_count:
		for i: int in _piece_count:
			if not placements[i] is Dictionary:
				continue
			var p: Dictionary = placements[i]
			for offset: Vector2i in CrownFitSession.rotated_cells(shapes[i], SafeConvert.as_int(p.get("rotation"), 0)):
				var cell: int = (offset.y + SafeConvert.as_int(p.get("y"), 0)) * _width + offset.x + SafeConvert.as_int(p.get("x"), 0)
				if cell >= 0 and cell < _cells.size():
					_cells[cell].text = str(i + 1)
	_refresh_selection()
