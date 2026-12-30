class_name SymmetricCrownView
extends PuzzleView
## Apresentação do MP12: grade espelhada com o eixo desenhado entre
## as metades (│ / ─ / ┼; com dimensão ímpar, a linha central fixa
## ganha contorno duplo). Referência fixa fica esmaecida e travada;
## célula editável tem contorno dourado simples e alterna o símbolo
## a cada toque. Glifo + nome na legenda e no tooltip, nunca só cor.

var _tiles: Array[PuzzleTile] = []
var _grid: GridContainer
var _status: Label
var _legend: Label
var _layout_key: String = ""
var _columns: int = 0
var _rows: int = 0
var _axis: String = "vertical"
var _cells: Array = []
var _editable: Array = []
var _palette: Array = []


func _ready() -> void:
	_status = label("", 16)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_grid)
	_legend = label("", 13)
	_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_legend)
	# Sem rótulo de feedback próprio: a contagem de células certas
	# no status já diz o progresso e o painel anuncia o desfecho;
	# o espaço é do rodapé dentro dos 720 px.


func set_board(state: Dictionary) -> void:
	_columns = clampi(SafeConvert.as_int(state.get("columns", 4), 4), 4, 6)
	_rows = clampi(SafeConvert.as_int(state.get("rows", 4), 4), 4, 6)
	_axis = SafeConvert.as_string(state.get("axis", "vertical"), "vertical")
	if _axis not in ["vertical", "horizontal", "both"]:
		_axis = "vertical"
	var key: String = "%dx%d:%s" % [_columns, _rows, _axis]
	if key != _layout_key:
		_layout_key = key
		_rebuild_grid()
	_cells = SafeConvert.as_array(state.get("cells", []))
	_editable = SafeConvert.as_array(state.get("editable", []))
	_palette = SafeConvert.as_array(state.get("palette", []))
	_status.text = "%s\nCélulas certas: %d de %d · Toques: %d" % [
		_axis_text(), SafeConvert.as_int(state.get("correct_count"), 0),
		SafeConvert.as_int(state.get("total"), 0),
		SafeConvert.as_int(state.get("moves_used"), 0)]
	_legend.text = _legend_text(SafeConvert.as_bool(state.get("oriented"), false))
	_refresh_tiles()


func _axis_text() -> String:
	match _axis:
		"horizontal":
			return "Eixo horizontal ─ · referência acima · editável abaixo"
		"both":
			return "Eixos vertical e horizontal ┼ · referência no canto superior esquerdo, editável no inferior direito (contorno)"
		_:
			return "Eixo vertical │ · referência à esquerda · editável à direita"


func _legend_text(oriented: bool) -> String:
	var parts: Array[String] = []
	for entry_variant: Variant in _palette:
		var entry: Dictionary = SafeConvert.as_dict(entry_variant)
		parts.append("%s %s" % [SafeConvert.as_string(entry.get("glyph"), "?"),
			SafeConvert.as_string(entry.get("name"), "símbolo")])
	var text: String = " · ".join(parts) + " — toque alterna"
	if oriented:
		# Regra do símbolo direcional mostrada, nunca escondida.
		text += ". Seta espelhada inverte o sentido no eixo (▶ vira ◀; ▲ vira ▼)"
	return text


## Grade com a linha do eixo inserida entre as metades pares; com
## dimensão ímpar a linha central é de células fixas (contorno duplo
## na atualização). Alvo de toque ≥ 48 px também em 6×6.
func _rebuild_grid() -> void:
	for child: Node in _grid.get_children():
		child.free()
	_tiles.clear()
	_tiles.resize(_columns * _rows)
	var vertical_line: bool = _axis in ["vertical", "both"] and _columns % 2 == 0
	var horizontal_line: bool = _axis in ["horizontal", "both"] and _rows % 2 == 0
	_grid.columns = _columns + (1 if vertical_line else 0)
	# Altura limitada: título/instrução/recompensa/rodapé do painel
	# também precisam caber nos 720 px (captura conferida).
	var tile_size: int = clampi(mini(336 / _columns, 192 / _rows), 48, 66)
	for y: int in _rows:
		if horizontal_line and y == _rows / 2:
			for x: int in _columns:
				if vertical_line and x == _columns / 2:
					_grid.add_child(_axis_label("┼", tile_size))
				_grid.add_child(_axis_label("───", tile_size))
		for x: int in _columns:
			if vertical_line and x == _columns / 2:
				_grid.add_child(_axis_label("│", tile_size))
			var cell: int = y * _columns + x
			var tile := PuzzleTile.new()
			tile.custom_minimum_size = Vector2.ONE * tile_size
			tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tile.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			MedievalUI.style_button(tile, MedievalUI.WOOD, tile_size / 2)
			tile.pressed.connect(func() -> void: _press_cell(cell))
			_grid.add_child(tile)
			_tiles[cell] = tile


func _axis_label(glyph: String, tile_size: int) -> Label:
	var result := Label.new()
	result.text = glyph
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result.text = "│\n│\n│" if glyph == "│" else glyph
	result.custom_minimum_size = Vector2(16, tile_size) if glyph == "│" \
		else (Vector2(16, 16) if glyph == "┼" else Vector2(tile_size, 16))
	MedievalUI.style_label(result, 20, MedievalUI.GOLD)
	return result


## Só célula editável emite intenção; referência fixa e fora da
## figura ignoram o toque também localmente.
func _press_cell(cell: int) -> void:
	if cell < 0 or cell >= _editable.size() \
			or SafeConvert.as_int(_editable[cell], 0) != 1:
		return
	action_requested.emit("cycle", {"cell": cell})


func _refresh_tiles() -> void:
	for cell: int in _tiles.size():
		var tile: PuzzleTile = _tiles[cell]
		if tile == null:
			continue
		var value: int = SafeConvert.as_int(
			_cells[cell] if cell < _cells.size() else 0, 0)
		var is_editable: bool = cell < _editable.size() \
			and SafeConvert.as_int(_editable[cell], 0) == 1
		var x: int = cell % _columns
		var y: int = cell / _columns
		var on_axis: bool = (_axis in ["vertical", "both"]
				and 2 * x == _columns - 1) \
			or (_axis in ["horizontal", "both"] and 2 * y == _rows - 1)
		tile.mask = -1
		tile.powered = false
		tile.water = false
		tile.walls = 0
		tile.source = false
		tile.target = false
		tile.preview = 1 if is_editable else (2 if on_axis else 0)
		tile.disabled = not is_editable
		if value == SymmetricCrownSession.INACTIVE:
			tile.text = ""
			tile.modulate = Color(0.35, 0.35, 0.42)
			tile.tooltip_text = "Fora da figura."
		else:
			tile.text = SymmetricCrownSession.symbol_glyph(value)
			if is_editable:
				tile.modulate = Color(0.78, 0.98, 1.3) if value != 0 \
					else Color(0.85, 0.85, 0.95)
				tile.tooltip_text = "%s · editável. Toque para alternar o símbolo." \
					% SymmetricCrownSession.symbol_name(value).capitalize()
			else:
				tile.modulate = Color(1.3, 1.1, 0.62) if value != 0 \
					else Color(0.62, 0.62, 0.72)
				tile.tooltip_text = "%s · referência fixa%s." % [
					SymmetricCrownSession.symbol_name(value).capitalize(),
					" sobre o eixo" if on_axis else ""]
		tile.queue_redraw()
