class_name CrownFitView
extends PuzzleView
var _state: Dictionary = {}
var _selected: int = 0
var _rotation: int = 0
var _tray: Array[PuzzleTile] = []
var _cells: Array[PuzzleTile] = []
var _selection: Label


func _ready() -> void:
	_selection = label("Fragmento 1 · canto superior esquerdo", 17)
	add_child(_selection)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	var tray := VBoxContainer.new()
	row.add_child(tray)
	for i: int in 3:
		var tile := PuzzleTile.new()
		tile.custom_minimum_size = Vector2(88, 58)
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
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	row.add_child(grid)
	for i: int in 12:
		var tile := PuzzleTile.new()
		tile.custom_minimum_size = Vector2(76, 76)
		tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tile.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		MedievalUI.style_button(tile, MedievalUI.ICE, 23)
		tile.tooltip_text = "Colocar: linha %d, coluna %d" % [i / 4 + 1, i % 4 + 1]
		tile.accept_piece = true
		tile.pressed.connect(func() -> void: _place(_selected, i))
		tile.dropped.connect(func(data: Dictionary) -> void: _place(int(data["piece"]), i))
		tile.preview_valid = func(data: Dictionary) -> bool: return _valid_preview(int(data["piece"]), i)
		tile.mouse_entered.connect(func() -> void:
			tile.modulate = Color(0.75, 1, 0.75) if _valid_preview(_selected, i) else Color(1, 0.7, 0.7))
		grid.add_child(tile)
		_cells.append(tile)
	add_child(button("Devolver fragmento selecionado", func() -> void:
		action_requested.emit("return", {"piece": _selected}), Vector2(0, 48)))


func _place(piece: int, cell: int) -> void:
	# Arrastar fragmento não selecionado usa giro 0 (o giro guardado é
	# do fragmento selecionado); a prévia usa a mesma regra.
	var rotation: int = _rotation if piece == _selected else 0
	action_requested.emit("place", {"piece": piece, "x": cell % 4, "y": cell / 4, "rotation": rotation})


func _valid_preview(piece: int, cell: int) -> bool:
	# Prévia apenas visual; a sessão autoritativa valida de novo no commit.
	var shapes: Array = SafeConvert.as_array(_state.get("shapes", []))
	var placements: Array = SafeConvert.as_array(_state.get("placements", []))
	if shapes.size() != 3 or placements.size() != 3:
		return false
	var trial := CrownFitSession.new(PuzzleRegistry.DEFINITIONS["crown_fit"])
	trial.shapes = shapes.duplicate(true)
	trial.placements = placements.duplicate(true)
	return trial.apply_action("place", {"piece": piece, "x": cell % 4, "y": cell / 4,
		"rotation": _rotation if piece == _selected else 0})


func _refresh_selection() -> void:
	_selection.text = "Fragmento %d · giro %d° · coloque pelo canto" % [_selected + 1, _rotation * 90]
	var shapes: Array = SafeConvert.as_array(_state.get("shapes", []))
	if shapes.size() != 3:
		return
	for i: int in 3:
		_tray[i].shape = CrownFitSession.rotated_cells(shapes[i], _rotation if i == _selected else 0)
		_tray[i].modulate = Color.WHITE if i == _selected else Color(0.7, 0.7, 0.7)
		_tray[i].queue_redraw()


func set_board(state: Dictionary) -> void:
	_state = state
	var mask: Array = SafeConvert.as_array(state.get("mask", []))
	for i: int in _cells.size():
		_cells[i].disabled = i not in mask
		_cells[i].text = ""
		_cells[i].modulate = Color.WHITE
	var placements: Array = SafeConvert.as_array(state.get("placements", []))
	var shapes: Array = SafeConvert.as_array(state.get("shapes", []))
	if placements.size() == 3 and shapes.size() == 3:
		for i: int in 3:
			if not placements[i] is Dictionary:
				continue
			var p: Dictionary = placements[i]
			for offset: Vector2i in CrownFitSession.rotated_cells(shapes[i], SafeConvert.as_int(p.get("rotation"), 0)):
				var cell: int = (offset.y + SafeConvert.as_int(p.get("y"), 0)) * 4 + offset.x + SafeConvert.as_int(p.get("x"), 0)
				if cell >= 0 and cell < _cells.size():
					_cells[cell].text = str(i + 1)
	_refresh_selection()
