class_name CircuitView
extends PuzzleView
var _tiles: Array[PuzzleTile] = []
var _grid: GridContainer
var _progress: Label


func _ready() -> void:
	_progress = label("Fonte ● → cristal ◆", 19)
	add_child(_progress)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_grid)


func set_board(state: Dictionary) -> void:
	var size: int = clampi(SafeConvert.as_int(state.get("size", 3), 3), 3, 5)
	var cells: Array = SafeConvert.as_array(state.get("cells", []))
	if cells.size() != size * size:
		return
	if _tiles.size() != cells.size():
		for child: Node in _grid.get_children():
			child.free()
		_tiles.clear()
		_grid.columns = size
		for i: int in cells.size():
			var tile := PuzzleTile.new()
			tile.custom_minimum_size = Vector2.ONE * (80 if size == 3 else 62)
			tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tile.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			MedievalUI.style_button(tile)
			tile.tooltip_text = "Girar runa: linha %d, coluna %d" % [i / size + 1, i % size + 1]
			tile.pressed.connect(func() -> void: action_requested.emit("rotate", {"cell": i}))
			_grid.add_child(tile)
			_tiles.append(tile)
	var powered: Array = SafeConvert.as_array(state.get("energized", []))
	var targets: Array = SafeConvert.as_array(state.get("targets", []))
	for i: int in cells.size():
		_tiles[i].mask = SafeConvert.as_int(cells[i], 0)
		_tiles[i].powered = i in powered
		_tiles[i].source = i == 0
		_tiles[i].target = i in targets
		_tiles[i].queue_redraw()
