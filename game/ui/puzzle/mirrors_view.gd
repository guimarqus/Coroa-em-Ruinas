class_name MirrorsView
extends PuzzleView
## Apresentação do MP07: grade com feixe desenhado por máscara de
## conexões (mesmo PuzzleTile do circuito), espelhos como glifo / ou \.
var _tiles: Array[PuzzleTile] = []
var _grid: GridContainer
var _size: int = 0


func _ready() -> void:
	add_child(label("Fonte ● → cristal ◆", 17))
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_grid)


func _rebuild(size: int) -> void:
	_size = size
	_grid.columns = size
	for child: Node in _grid.get_children():
		child.free()
	_tiles = []
	var tile_size: int = 56 if size <= 4 else 48
	for i: int in size * size:
		var tile := PuzzleTile.new()
		tile.custom_minimum_size = Vector2.ONE * tile_size
		tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tile.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		MedievalUI.style_button(tile)
		tile.add_theme_font_size_override("font_size", 42 if size <= 4 else 36)
		tile.tooltip_text = "Espelho: linha %d, coluna %d" % [i / size + 1, i % size + 1]
		tile.pressed.connect(func() -> void: action_requested.emit("toggle", {"cell": i}))
		_grid.add_child(tile)
		_tiles.append(tile)


func set_board(state: Dictionary) -> void:
	var size: int = clampi(SafeConvert.as_int(state.get("size", 4), 4), 4, 5)
	if size != _size:
		_rebuild(size)
	var beam: Array = SafeConvert.as_array(state.get("beam", []))
	var masks: Array[int] = []
	masks.resize(size * size)
	masks.fill(0)
	for i: int in range(beam.size() - 1):
		var a: int = SafeConvert.as_int(beam[i], -1)
		var b: int = SafeConvert.as_int(beam[i + 1], -1)
		if a < 0 or b < 0 or a >= masks.size() or b >= masks.size():
			continue
		var step := Vector2i(b % size - a % size, b / size - a / size)
		var direction: int = MirrorsSession.STEPS.find(step)
		if direction >= 0:
			masks[a] |= 1 << direction
			masks[b] |= 1 << ((direction + 2) % 4)
	var mirror_cells: Dictionary = {}
	for entry: Variant in SafeConvert.as_array(state.get("mirrors", [])):
		var mirror: Dictionary = SafeConvert.as_dict(entry)
		mirror_cells[SafeConvert.as_int(mirror.get("cell"), -1)] = SafeConvert.as_int(mirror.get("orientation"), 0)
	var obstacles: Array = SafeConvert.as_array(state.get("obstacles", []))
	for i: int in _tiles.size():
		var tile: PuzzleTile = _tiles[i]
		tile.mask = masks[i]
		tile.powered = masks[i] > 0
		tile.source = i == SafeConvert.as_int(state.get("source"), -1)
		tile.target = i == SafeConvert.as_int(state.get("target"), -1)
		tile.disabled = i in obstacles
		if mirror_cells.has(i):
			tile.text = "/" if int(mirror_cells[i]) == 0 else "\\"
		elif i in obstacles:
			tile.text = "■"
		else:
			tile.text = ""
		tile.queue_redraw()
