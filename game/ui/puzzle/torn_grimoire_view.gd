class_name TornGrimoireView
extends PuzzleView
## Apresentação do MP15: prévia reduzida da ilustração no topo,
## grade de encaixe à esquerda e bandeja de fragmentos à direita.
## Toque seleciona um fragmento (contorno duplo — forma, não só cor)
## e o toque seguinte encaixa/troca/devolve; botões são focáveis
## (Tab + Enter) e, no difícil, o botão ↻ ou a tecla R gira o
## fragmento selecionado. A vista só emite intenções; quem decide é
## a sessão/simulação. Sem animação por frame: o desenho do
## fragmento (motivo+tom+marcas de borda) só muda com o estado.

const MOTIF_NAMES: Array[String] = ["lua", "estrela", "coroa", "torre",
	"árvore", "cogumelo", "colina", "flor", "nuvem", "cristal"]

var _status: Label
var _legend: Label
var _feedback: Label
var _preview_grid: GridContainer
var _grid: GridContainer
var _tray_grid: GridContainer
var _rotate_button: Button
var _preview_tiles: Array[PuzzleTile] = []
var _grid_tiles: Array[PuzzleTile] = []
var _tray_tiles: Array[PuzzleTile] = []
var _columns: int = 0
var _rows: int = 0
var _grid_pieces: Array[int] = []
var _tray_pieces: Array[int] = []
## Seleção local: "tray"/"grid" + índice, ou "" sem seleção.
var _selected_kind: String = ""
var _selected_index: int = -1


func _ready() -> void:
	_status = label("", 17)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	var preview_row := HBoxContainer.new()
	preview_row.alignment = BoxContainer.ALIGNMENT_CENTER
	preview_row.add_theme_constant_override("separation", 8)
	add_child(preview_row)
	var preview_caption := label("Ilustração:", 15)
	preview_row.add_child(preview_caption)
	_preview_grid = _make_grid(2)
	preview_row.add_child(_preview_grid)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	row.add_child(_titled_grid("Grade", "_grid"))
	row.add_child(_titled_grid("Bandeja", "_tray_grid"))
	_rotate_button = button("↻ Girar fragmento", _on_rotate_pressed,
		Vector2(220, 46))
	_rotate_button.visible = false
	add_child(_rotate_button)
	_legend = label("Toque num fragmento e depois numa célula; "
		+ "toque na bandeja devolve. Marcas ▲ ◆ ■ combinam entre vizinhos.", 13)
	_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_legend)
	_feedback = label("", 15)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_feedback)


func _make_grid(separation: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.add_theme_constant_override("h_separation", separation)
	grid.add_theme_constant_override("v_separation", separation)
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return grid


func _titled_grid(caption: String, property: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(label(caption, 15))
	var grid := _make_grid(3)
	set(property, grid)
	box.add_child(grid)
	return box


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not _rotate_button.visible:
		return
	if event is InputEventKey:
		var key: InputEventKey = event
		if key.pressed and not key.echo and key.keycode == KEY_R:
			_on_rotate_pressed()
			get_viewport().set_input_as_handled()


func _on_rotate_pressed() -> void:
	var piece: int = _selected_piece()
	if piece >= 0:
		action_requested.emit("rotate", {"piece": piece})


func _selected_piece() -> int:
	if _selected_kind == "tray" and _selected_index < _tray_pieces.size():
		return _tray_pieces[_selected_index]
	if _selected_kind == "grid" and _selected_index < _grid_pieces.size():
		return _grid_pieces[_selected_index]
	return -1


func _on_tray_pressed(slot: int) -> void:
	if _selected_kind == "grid":
		# Fragmento encaixado selecionado + toque na bandeja: devolve.
		action_requested.emit("return", {"cell": _selected_index})
		_clear_selection()
	elif _selected_kind == "tray" and _selected_index == slot:
		_clear_selection()
		_refresh_selection()
	elif slot < _tray_pieces.size() and _tray_pieces[slot] >= 0:
		_selected_kind = "tray"
		_selected_index = slot
		_refresh_selection()


func _on_grid_pressed(cell: int) -> void:
	if _selected_kind == "tray":
		action_requested.emit("place",
			{"slot": _selected_index, "cell": cell})
		_clear_selection()
	elif _selected_kind == "grid" and _selected_index == cell:
		_clear_selection()
		_refresh_selection()
	elif _selected_kind == "grid":
		action_requested.emit("move",
			{"from": _selected_index, "to": cell})
		_clear_selection()
	elif cell < _grid_pieces.size() and _grid_pieces[cell] >= 0:
		_selected_kind = "grid"
		_selected_index = cell
		_refresh_selection()


func _clear_selection() -> void:
	_selected_kind = ""
	_selected_index = -1


func _refresh_selection() -> void:
	for i: int in _tray_tiles.size():
		_tray_tiles[i].preview = 2 if _selected_kind == "tray" \
			and _selected_index == i else 0
		_tray_tiles[i].queue_redraw()
	for i: int in _grid_tiles.size():
		_grid_tiles[i].preview = 2 if _selected_kind == "grid" \
			and _selected_index == i else 0
		_grid_tiles[i].queue_redraw()
	_rotate_button.disabled = _selected_piece() < 0


func set_board(state: Dictionary) -> void:
	var columns: int = clampi(SafeConvert.as_int(state.get("columns", 3), 3), 2, 4)
	var rows: int = clampi(SafeConvert.as_int(state.get("rows", 2), 2), 2, 4)
	if columns != _columns or rows != _rows:
		_columns = columns
		_rows = rows
		_clear_selection()
		_preview_tiles = _rebuild(_preview_grid, columns, rows, 24, true)
		# Grade + bandeja lado a lado cabem no painel lateral de rede
		# (476 px): cada uma ≤ ~215 px, alvos de toque ≥ 44 px.
		var tile_size: int = clampi(192 / columns, 44, 60)
		_grid_tiles = _rebuild(_grid, columns, rows, tile_size, false)
		_tray_tiles = _rebuild(_tray_grid, columns, rows, tile_size, false)
		for i: int in _grid_tiles.size():
			var cell: int = i
			_grid_tiles[i].pressed.connect(func() -> void:
				_on_grid_pressed(cell))
		for i: int in _tray_tiles.size():
			var slot: int = i
			_tray_tiles[i].pressed.connect(func() -> void:
				_on_tray_pressed(slot))
	var pieces: Array = SafeConvert.as_array(state.get("pieces", []))
	var preview: Array = SafeConvert.as_array(state.get("preview", []))
	var rotations: Array = SafeConvert.as_array(state.get("rotations", []))
	_grid_pieces = _int_array(state.get("grid", []))
	_tray_pieces = _int_array(state.get("tray", []))
	# Seleção de outro jogador pode esvaziar o lugar selecionado.
	if _selected_piece() < 0:
		_clear_selection()
	for i: int in _preview_tiles.size():
		_paint(_preview_tiles[i],
			SafeConvert.as_dict(preview[i]) if i < preview.size() else {}, 0)
		_preview_tiles[i].tooltip_text = "Ilustração: %s" % _motif_name(preview, i)
	for i: int in _grid_tiles.size():
		var piece: int = _grid_pieces[i] if i < _grid_pieces.size() else -1
		_paint_piece(_grid_tiles[i], pieces, rotations, piece)
		_grid_tiles[i].text = "·" if piece < 0 else ""
		_grid_tiles[i].tooltip_text = "Célula vazia da grade" if piece < 0 \
			else "Fragmento de %s encaixado" % _motif_name(pieces, piece)
	for i: int in _tray_tiles.size():
		var piece: int = _tray_pieces[i] if i < _tray_pieces.size() else -1
		_paint_piece(_tray_tiles[i], pieces, rotations, piece)
		_tray_tiles[i].text = "" 
		_tray_tiles[i].tooltip_text = "Lugar vazio da bandeja" if piece < 0 \
			else "Fragmento de %s na bandeja" % _motif_name(pieces, piece)
	_refresh_selection()
	var correct: int = SafeConvert.as_int(state.get("correct"), 0)
	var total: int = SafeConvert.as_int(state.get("total"), columns * rows)
	var moves: int = SafeConvert.as_int(state.get("moves"), 0)
	_status.text = "Fragmentos no lugar certo: %d de %d · movimentos: %d" \
		% [correct, total, moves]
	_rotate_button.visible = SafeConvert.as_int(state.get("rotation"), 0) == 1
	_feedback.text = SafeConvert.as_string(state.get("feedback"), "")
	_feedback.visible = not _feedback.text.is_empty()


func _rebuild(grid: GridContainer, columns: int, rows: int,
		tile_size: int, passive: bool) -> Array[PuzzleTile]:
	for child: Node in grid.get_children():
		child.free()
	grid.columns = columns
	var tiles: Array[PuzzleTile] = []
	for i: int in columns * rows:
		var tile := PuzzleTile.new()
		tile.custom_minimum_size = Vector2.ONE * tile_size
		tile.focus_mode = Control.FOCUS_NONE if passive else Control.FOCUS_ALL
		if passive:
			tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.disabled = true
		MedievalUI.style_button(tile, MedievalUI.WOOD, 20)
		grid.add_child(tile)
		tiles.append(tile)
	return tiles


func _paint_piece(tile: PuzzleTile, pieces: Array, rotations: Array,
		piece: int) -> void:
	if piece < 0 or piece >= pieces.size():
		_paint(tile, {}, 0)
		return
	var rotation: int = SafeConvert.as_int(rotations[piece], 0) \
		if piece < rotations.size() else 0
	_paint(tile, SafeConvert.as_dict(pieces[piece]), rotation)


func _paint(tile: PuzzleTile, content: Dictionary, rotation: int) -> void:
	tile.mask = -1
	tile.powered = false
	tile.water = false
	tile.source = false
	tile.target = false
	tile.walls = 0
	tile.line_color = Color(0, 0, 0, 0)
	tile.fragment_motif = SafeConvert.as_int(content.get("motif"), -1) \
		if not content.is_empty() else -1
	tile.fragment_tone = SafeConvert.as_int(content.get("tone"), 0)
	tile.fragment_rotation = clampi(rotation, 0, 3)
	tile.fragment_edges = _int_array(content.get("edges", []))
	tile.modulate = Color.WHITE
	tile.queue_redraw()


func _motif_name(contents: Array, index: int) -> String:
	if index < 0 or index >= contents.size():
		return "fragmento"
	var motif: int = SafeConvert.as_int(
		SafeConvert.as_dict(contents[index]).get("motif"), -1)
	return MOTIF_NAMES[motif] if motif >= 0 and motif < MOTIF_NAMES.size() \
		else "fragmento"


func _int_array(raw: Variant) -> Array[int]:
	var result: Array[int] = []
	for value: Variant in SafeConvert.as_array(raw):
		result.append(SafeConvert.as_int(value, -1))
	return result
