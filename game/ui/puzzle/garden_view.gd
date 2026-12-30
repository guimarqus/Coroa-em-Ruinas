class_name GardenView
extends PuzzleView
## Apresentação do MP08: grade de canais com comportas, fonte,
## plantas com demanda e pedras. Estados por glifo + texto + forma,
## nunca só cor: ◇ comporta fechada, ○ aberta sem água, linha azul
## canal com água, ✿n planta (demanda n, ✓ quando regada), ◎ fonte,
## ■ pedra. O consumo previsto e o estoque ficam sempre visíveis.

var _tiles: Array[PuzzleTile] = []
var _grid: GridContainer
var _status: Label
var _feedback: Label
var _columns: int = 0
var _rows: int = 0


func _ready() -> void:
	_status = label("", 17)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_grid)
	add_child(label("◎ fonte · ✿n planta · ■ pedra · ◇ fechada · ○ seca · azul = água", 13))
	_feedback = label("", 15)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_feedback)


func set_board(state: Dictionary) -> void:
	var columns: int = clampi(SafeConvert.as_int(state.get("columns", 5), 5), 4, 6)
	var rows: int = clampi(SafeConvert.as_int(state.get("rows", 4), 4), 4, 5)
	if columns != _columns or rows != _rows:
		_columns = columns
		_rows = rows
		for child: Node in _grid.get_children():
			child.free()
		_tiles.clear()
		_grid.columns = columns
		var tile_size: int = 46 if columns <= 5 else 44
		for i: int in columns * rows:
			var tile := PuzzleTile.new()
			tile.custom_minimum_size = Vector2.ONE * tile_size
			tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tile.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			MedievalUI.style_button(tile, MedievalUI.WOOD, 24)
			tile.pressed.connect(func() -> void:
				action_requested.emit("toggle", {"cell": i}))
			_grid.add_child(tile)
			_tiles.append(tile)
	var sources: Array = SafeConvert.as_array(state.get("sources", []))
	var obstacles: Array = SafeConvert.as_array(state.get("obstacles", []))
	var channels: Array = SafeConvert.as_array(state.get("channels", []))
	var open_cells: Array = SafeConvert.as_array(state.get("open_cells", []))
	var wet_cells: Array = SafeConvert.as_array(state.get("wet_cells", []))
	var plants: Dictionary = {}
	for entry: Variant in SafeConvert.as_array(state.get("plants", [])):
		var plant: Dictionary = SafeConvert.as_dict(entry)
		plants[SafeConvert.as_int(plant.get("cell"), -1)] = plant
	for i: int in _tiles.size():
		var tile: PuzzleTile = _tiles[i]
		tile.mask = -1
		tile.powered = false
		tile.water = false
		tile.source = false
		tile.target = false
		tile.modulate = Color.WHITE
		tile.disabled = i not in channels
		tile.add_theme_font_size_override("font_size", 24)
		tile.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
		tile.add_theme_color_override("font_disabled_color", Color(1.0, 0.96, 0.86))
		if i in sources:
			tile.text = "◎"
			tile.modulate = Color(0.55, 0.85, 1.6)
			tile.tooltip_text = "Fonte de água"
		elif plants.has(i):
			var plant: Dictionary = plants[i]
			var demand: int = SafeConvert.as_int(plant.get("demand"), 0)
			var watered: bool = SafeConvert.as_bool(plant.get("watered"), false)
			tile.text = "✿%d✓" % demand if watered else "✿%d" % demand
			tile.add_theme_font_size_override("font_size", 21)
			tile.modulate = Color(0.55, 1.45, 0.65) if watered else Color(0.75, 1.15, 0.75)
			tile.tooltip_text = "Planta: demanda %d de água%s" % [
				demand, " (regada)" if watered else ""]
		elif i in obstacles:
			tile.text = "■"
			tile.modulate = Color(0.7, 0.7, 0.8)
			tile.tooltip_text = "Pedra: bloqueia a água"
		elif i in wet_cells:
			# Linha azul para cada vizinho que também tem água,
			# é fonte ou é planta regada: o caminho fica legível.
			tile.text = ""
			tile.mask = 0
			tile.water = true
			var pos := Vector2i(i % _columns, i / _columns)
			for direction: int in GardenSession.STEPS.size():
				var next_pos: Vector2i = pos + GardenSession.STEPS[direction]
				if next_pos.x < 0 or next_pos.y < 0 \
						or next_pos.x >= _columns or next_pos.y >= _rows:
					continue
				var next: int = next_pos.y * _columns + next_pos.x
				if next in wet_cells or next in sources \
						or (plants.has(next) and SafeConvert.as_bool(
							(plants[next] as Dictionary).get("watered"), false)):
					tile.mask |= 1 << direction
			tile.tooltip_text = "Canal aberto com água: consome 1. Toque para fechar."
		elif i in open_cells:
			tile.text = "○"
			tile.modulate = Color(0.85, 0.9, 1.1)
			tile.tooltip_text = "Comporta aberta, ainda sem água. Toque para fechar."
		else:
			tile.text = "◇"
			tile.tooltip_text = "Comporta fechada. Toque para abrir."
		tile.queue_redraw()
	var consumption: int = SafeConvert.as_int(state.get("consumption"), 0)
	var capacity: int = SafeConvert.as_int(state.get("capacity"), 0)
	_status.text = "Regadas: %d/%d · Consumo previsto: %d/%d de água%s" % [
		SafeConvert.as_int(state.get("watered_count"), 0), plants.size(),
		consumption, capacity,
		"  ✗ acima do estoque" if consumption > capacity else ""]
	_status.add_theme_color_override("font_color",
		Color(1.0, 0.55, 0.45) if consumption > capacity else MedievalUI.PARCHMENT)
	_feedback.text = SafeConvert.as_string(state.get("feedback"), "")
	_feedback.visible = not _feedback.text.is_empty()
