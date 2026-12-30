class_name ProtectMushroomView
extends PuzzleView
## Apresentação do MP17: arena em grade com cogumelo de chapéu
## vermelho desenhado por formas, esferas ● numeradas nos emissores,
## trajetória prevista tracejada com setas, pedras ▣ e barreiras de
## madeira verticais/horizontais — forma, número e nome, nunca só
## cor. Toque coloca a barreira na rotação escolhida, toque numa
## barreira gira, modo Remover retira; "Confirmar" emite a intenção
## "confirm" e quem simula é a sessão/servidor. Teclado: setas/WASD
## movem o cursor dourado, Espaço coloca/gira, R troca a rotação,
## X remove e Enter confirma. Sem _draw por frame: células
## redesenham só quando o estado muda.

const PROJECTILE_COLORS: Array[Color] = [
	Color(0.90, 0.32, 0.28), Color(0.30, 0.62, 0.92),
	Color(0.72, 0.42, 0.96)]
const KIND_EMPTY: int = 0
const KIND_MUSHROOM: int = 1
const KIND_EMITTER: int = 2
const KIND_STONE: int = 3


## Célula da arena: desenha prévia, cogumelo, emissor, pedra e
## barreira por formas próprias, só sob queue_redraw.
class ArenaCell:
	extends PuzzleTile
	var kind: int = 0
	var barrier: int = -1
	var path_dir: Vector2i = Vector2i.ZERO
	var path_number: int = 0
	var last_mark: int = 0 # 0 nenhum, 1 esfera segura, 2 atingiu
	var emitter_number: int = 0
	var emitter_dir: Vector2i = Vector2i.ZERO

	func _draw() -> void:
		var center: Vector2 = size * 0.5
		# Piso escuro da arena: tracejado e formas se leem sobre ele,
		# não sobre a madeira do botão.
		draw_rect(Rect2(Vector2.ONE * 2.0, size - Vector2.ONE * 4.0),
			Color(0.13, 0.11, 0.30, 0.94))
		draw_rect(Rect2(Vector2.ONE * 2.0, size - Vector2.ONE * 4.0),
			Color(0.35, 0.30, 0.55, 0.9), false, 1.5)
		if path_dir != Vector2i.ZERO and kind != KIND_MUSHROOM:
			var color: Color = ProtectMushroomView.PROJECTILE_COLORS[
				clampi(path_number - 1, 0,
					ProtectMushroomView.PROJECTILE_COLORS.size() - 1)]
			var dir := Vector2(path_dir).normalized()
			draw_line(center - dir * size.x * 0.42,
				center + dir * size.x * 0.30, Color(color, 0.45), 5.0)
			for offset: float in [-0.32, -0.11, 0.11]:
				draw_circle(center + dir * size.x * offset, 4.0,
					Color(color, 0.95))
			var tip: Vector2 = center + dir * size.x * 0.40
			var side := Vector2(-dir.y, dir.x)
			draw_colored_polygon(PackedVector2Array([tip,
				center + dir * size.x * 0.22 + side * 6.0,
				center + dir * size.x * 0.22 - side * 6.0]),
				Color(color, 0.9))
		match kind:
			KIND_STONE:
				var rect := Rect2(center - Vector2.ONE * size.x * 0.34,
					Vector2.ONE * size.x * 0.68)
				draw_rect(rect, Color(0.42, 0.45, 0.55))
				draw_rect(rect, MedievalUI.OUTLINE, false, 2.5)
				draw_rect(Rect2(center - Vector2.ONE * size.x * 0.17,
					Vector2.ONE * size.x * 0.34), MedievalUI.OUTLINE,
					false, 2.5)
			KIND_MUSHROOM:
				# Caule com olhinhos e chapéu vermelho com pintas.
				draw_colored_polygon(PackedVector2Array([
					center + Vector2(-7, 2), center + Vector2(7, 2),
					center + Vector2(9, 17), center + Vector2(-9, 17)]),
					MedievalUI.PARCHMENT)
				draw_circle(center + Vector2(-3.5, 9), 1.8, MedievalUI.INK)
				draw_circle(center + Vector2(3.5, 9), 1.8, MedievalUI.INK)
				var cap := PackedVector2Array()
				for i: int in 13:
					var angle: float = PI + PI * float(i) / 12.0
					cap.append(center + Vector2(cos(angle) * 17.0,
						sin(angle) * 13.0 + 2.0))
				draw_colored_polygon(cap, Color(0.85, 0.30, 0.26))
				cap.append(cap[0])
				draw_polyline(cap, MedievalUI.OUTLINE, 2.0)
				draw_circle(center + Vector2(-8, -5), 3.0,
					MedievalUI.PARCHMENT)
				draw_circle(center + Vector2(4, -9), 3.6,
					MedievalUI.PARCHMENT)
				draw_circle(center + Vector2(11, -2), 2.4,
					MedievalUI.PARCHMENT)
			KIND_EMITTER:
				var color: Color = ProtectMushroomView.PROJECTILE_COLORS[
					clampi(emitter_number - 1, 0,
						ProtectMushroomView.PROJECTILE_COLORS.size() - 1)]
				draw_circle(center, 15.0, Color(0.10, 0.08, 0.20))
				draw_arc(center, 15.0, 0.0, TAU, 32, color, 3.5)
				draw_circle(center, 6.0, color)
				# Selo numerado no canto: número legível sempre.
				var badge := Vector2(10.0, 10.0)
				draw_circle(badge, 8.0, MedievalUI.PARCHMENT)
				draw_arc(badge, 8.0, 0.0, TAU, 24, MedievalUI.OUTLINE, 2.0)
				var font: Font = get_theme_font("font")
				draw_string(font, badge + Vector2(-8, 5),
					str(emitter_number), HORIZONTAL_ALIGNMENT_CENTER,
					16.0, 14, MedievalUI.INK)
		if barrier >= 0:
			var vertical: bool = barrier == \
				ProtectMushroomSession.ORIENTATION_VERTICAL
			var axis := Vector2(0, 1) if vertical else Vector2(1, 0)
			var from: Vector2 = center - axis * size.x * 0.42
			var to: Vector2 = center + axis * size.x * 0.42
			draw_line(from, to, MedievalUI.OUTLINE, 17.0)
			draw_line(from, to, MedievalUI.WOOD_LIGHT, 12.0)
			draw_circle(from, 5.0, MedievalUI.GOLD)
			draw_circle(to, 5.0, MedievalUI.GOLD)
			draw_circle(center, 3.5, MedievalUI.OUTLINE)
		if last_mark > 0:
			var badge: Vector2 = Vector2(size.x - 10.0, 10.0)
			var badge_color: Color = Color(0.35, 0.80, 0.35) \
				if last_mark == 1 else Color(0.92, 0.30, 0.26)
			draw_circle(badge, 8.0, badge_color)
			draw_arc(badge, 8.0, 0.0, TAU, 24, MedievalUI.OUTLINE, 2.0)
			if last_mark == 1:
				draw_polyline(PackedVector2Array([badge + Vector2(-4, 0),
					badge + Vector2(-1, 3.5), badge + Vector2(4.5, -3.5)]),
					MedievalUI.PARCHMENT, 2.5)
			else:
				draw_line(badge + Vector2(-3.5, -3.5),
					badge + Vector2(3.5, 3.5), MedievalUI.PARCHMENT, 2.5)
				draw_line(badge + Vector2(3.5, -3.5),
					badge + Vector2(-3.5, 3.5), MedievalUI.PARCHMENT, 2.5)
		# Cursor do teclado: contorno dourado do PuzzleTile.
		super._draw()


var _status: Label
var _grid: GridContainer
var _legend: Label
var _feedback: Label
var _cells: Array[ArenaCell] = []
var _vertical_button: PuzzleTile
var _horizontal_button: PuzzleTile
var _remove_button: PuzzleTile
var _confirm_button: PuzzleTile
var _columns: int = 0
var _rows: int = 0
var _barriers: Array[int] = []
var _placeable: Array[bool] = []
var _orientation: int = ProtectMushroomSession.ORIENTATION_VERTICAL
var _remove_mode: bool = false
var _cursor: int = 0


func _ready() -> void:
	_status = label("", 16)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	var grid_row := HBoxContainer.new()
	grid_row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(grid_row)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 3)
	_grid.add_theme_constant_override("v_separation", 3)
	grid_row.add_child(_grid)
	var controls := HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation", 6)
	add_child(controls)
	_vertical_button = _control_button("| Vertical", 92,
		"Barreira vertical: bloqueia esfera horizontal",
		func() -> void: _select_orientation(
			ProtectMushroomSession.ORIENTATION_VERTICAL))
	controls.add_child(_vertical_button)
	_horizontal_button = _control_button("— Horizontal", 108,
		"Barreira horizontal: bloqueia esfera vertical",
		func() -> void: _select_orientation(
			ProtectMushroomSession.ORIENTATION_HORIZONTAL))
	controls.add_child(_horizontal_button)
	_remove_button = _control_button("Remover", 88,
		"Modo remover: toque numa barreira para retirá-la",
		func() -> void:
			_remove_mode = not _remove_mode
			_refresh_controls())
	controls.add_child(_remove_button)
	_confirm_button = _control_button("Confirmar", 104,
		"Confirmar a simulação das esferas",
		func() -> void: action_requested.emit("confirm", {}))
	controls.add_child(_confirm_button)
	_legend = label("● esfera numerada · ▣ pedra bloqueia · tracejado = "
		+ "trajetória. | bloqueia horizontal; — bloqueia vertical; "
		+ "diagonal ricocheteia. Laterais abertas.", 13)
	_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_legend)
	_feedback = label("", 15)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_feedback)
	_refresh_controls()


func _control_button(caption: String, width: int, tooltip: String,
		callback: Callable) -> PuzzleTile:
	var result := PuzzleTile.new()
	result.text = caption
	result.custom_minimum_size = Vector2(width, 44)
	result.focus_mode = Control.FOCUS_NONE
	MedievalUI.style_button(result, MedievalUI.WOOD, 16)
	result.tooltip_text = tooltip
	result.pressed.connect(callback)
	return result


func _select_orientation(orientation: int) -> void:
	_orientation = orientation
	_remove_mode = false
	_refresh_controls()


func _refresh_controls() -> void:
	if _vertical_button == null:
		return
	_vertical_button.preview = 2 if not _remove_mode and _orientation \
		== ProtectMushroomSession.ORIENTATION_VERTICAL else 0
	_horizontal_button.preview = 2 if not _remove_mode and _orientation \
		== ProtectMushroomSession.ORIENTATION_HORIZONTAL else 0
	_remove_button.preview = 2 if _remove_mode else 0
	_vertical_button.queue_redraw()
	_horizontal_button.queue_redraw()
	_remove_button.queue_redraw()


func _on_cell_pressed(cell: int) -> void:
	_cursor = cell
	_refresh_cursor()
	if cell < 0 or cell >= _barriers.size():
		return
	if _barriers[cell] >= 0:
		action_requested.emit("remove" if _remove_mode else "rotate",
			{"cell": cell})
	elif _placeable[cell] and not _remove_mode:
		action_requested.emit("place",
			{"cell": cell, "orientation": _orientation})


func _refresh_cursor() -> void:
	for i: int in _cells.size():
		_cells[i].preview = 1 if i == _cursor else 0
		_cells[i].queue_redraw()


## Passo do cursor por tecla; Vector2i.ZERO se não é tecla de cursor.
static func cursor_step_for_key(keycode: Key) -> Vector2i:
	match keycode:
		KEY_UP, KEY_W: return Vector2i(0, -1)
		KEY_RIGHT, KEY_D: return Vector2i(1, 0)
		KEY_DOWN, KEY_S: return Vector2i(0, 1)
		KEY_LEFT, KEY_A: return Vector2i(-1, 0)
	return Vector2i.ZERO


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _columns <= 0:
		return
	if not event is InputEventKey:
		return
	var key: InputEventKey = event
	if not key.pressed or key.echo:
		return
	var step: Vector2i = cursor_step_for_key(key.keycode)
	if step != Vector2i.ZERO:
		var x: int = clampi(_cursor % _columns + step.x, 0, _columns - 1)
		var y: int = clampi(_cursor / _columns + step.y, 0, _rows - 1)
		_cursor = y * _columns + x
		_refresh_cursor()
	elif key.keycode == KEY_SPACE:
		_on_cell_pressed(_cursor)
	elif key.keycode == KEY_R:
		_select_orientation(1 - _orientation)
	elif key.keycode == KEY_X:
		if _cursor < _barriers.size() and _barriers[_cursor] >= 0:
			action_requested.emit("remove", {"cell": _cursor})
	elif key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		action_requested.emit("confirm", {})
	else:
		return
	get_viewport().set_input_as_handled()


static func _int_at(source: Array, index: int, fallback: int) -> int:
	if index < 0 or index >= source.size():
		return fallback
	return SafeConvert.as_int(source[index], fallback)


func set_board(state: Dictionary) -> void:
	var columns: int = clampi(
		SafeConvert.as_int(state.get("columns", 7), 7), 5, 9)
	var rows: int = clampi(SafeConvert.as_int(state.get("rows", 6), 6), 4, 7)
	if columns != _columns or rows != _rows:
		_columns = columns
		_rows = rows
		for child: Node in _grid.get_children():
			child.free()
		_cells.clear()
		_grid.columns = columns
		# Grade + controles cabem no painel lateral de rede (476 px)
		# e nos 720 px de altura com o cabeçalho do painel.
		var tile_size: int = clampi(mini(352 / columns, 220 / rows), 36, 48)
		for i: int in columns * rows:
			var cell := ArenaCell.new()
			var index: int = i
			cell.custom_minimum_size = Vector2.ONE * tile_size
			cell.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			cell.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			cell.focus_mode = Control.FOCUS_NONE
			MedievalUI.style_button(cell, MedievalUI.WOOD, 16)
			cell.pressed.connect(func() -> void: _on_cell_pressed(index))
			_grid.add_child(cell)
			_cells.append(cell)
		_cursor = (rows / 2) * columns + columns / 2
	var mushroom: int = SafeConvert.as_int(state.get("mushroom"), -1)
	var emitter_cells: Array = SafeConvert.as_array(
		state.get("emitter_cells", []))
	var emitter_dx: Array = SafeConvert.as_array(state.get("emitter_dx", []))
	var emitter_dy: Array = SafeConvert.as_array(state.get("emitter_dy", []))
	var stones: Array = SafeConvert.as_array(state.get("stones", []))
	var barriers: Array = SafeConvert.as_array(state.get("barriers", []))
	var preview_paths: Array = SafeConvert.as_array(
		state.get("preview_paths", []))
	var preview_dirs: Array = SafeConvert.as_array(
		state.get("preview_dirs", []))
	var last_outcomes: Array = SafeConvert.as_array(
		state.get("last_outcomes", []))
	var last_paths: Array = SafeConvert.as_array(state.get("last_paths", []))
	_barriers.clear()
	_placeable.clear()
	var path_dirs: Array[Vector2i] = []
	var path_numbers: Array[int] = []
	var last_marks: Array[int] = []
	for i: int in _cells.size():
		_barriers.append(clampi(_int_at(barriers, i, -1), -1, 1))
		_placeable.append(i != mushroom and i not in emitter_cells
			and _int_at(stones, i, 0) != 1)
		path_dirs.append(Vector2i.ZERO)
		path_numbers.append(0)
		last_marks.append(0)
	for i: int in preview_paths.size():
		var path: Array = SafeConvert.as_array(preview_paths[i])
		var dirs: Array = SafeConvert.as_array(
			preview_dirs[i] if i < preview_dirs.size() else [])
		for step: int in path.size():
			var cell: int = _int_at(path, step, -1)
			if cell < 0 or cell >= _cells.size() \
					or path_numbers[cell] != 0:
				continue
			var code: int = _int_at(dirs, step, 4)
			path_dirs[cell] = Vector2i(code % 3 - 1, code / 3 - 1)
			path_numbers[cell] = i + 1
	for i: int in last_paths.size():
		var hit: bool = i < last_outcomes.size() \
			and SafeConvert.as_string(last_outcomes[i], "") \
				== ProtectMushroomSession.OUTCOME_HIT
		for cell_variant: Variant in SafeConvert.as_array(last_paths[i]):
			var cell: int = SafeConvert.as_int(cell_variant, -1)
			if cell >= 0 and cell < _cells.size():
				last_marks[cell] = 2 if hit else maxi(last_marks[cell], 1)
	for i: int in _cells.size():
		var cell: ArenaCell = _cells[i]
		cell.barrier = _barriers[i]
		cell.path_dir = path_dirs[i]
		cell.path_number = path_numbers[i]
		cell.last_mark = last_marks[i]
		cell.emitter_number = 0
		cell.emitter_dir = Vector2i.ZERO
		if i == mushroom:
			cell.kind = KIND_MUSHROOM
			cell.tooltip_text = "Cogumelo: precisa ficar intacto"
		elif i in emitter_cells:
			var number: int = emitter_cells.find(i)
			cell.kind = KIND_EMITTER
			cell.emitter_number = number + 1
			cell.emitter_dir = Vector2i(_int_at(emitter_dx, number, 0),
				_int_at(emitter_dy, number, 0))
			cell.tooltip_text = "Esfera %d: segue o tracejado" % (number + 1)
		elif _int_at(stones, i, 0) == 1:
			cell.kind = KIND_STONE
			cell.tooltip_text = "Pedra: bloqueia a esfera, sem barreira"
		else:
			cell.kind = KIND_EMPTY
			if _barriers[i] >= 0:
				cell.tooltip_text = "Barreira %s: toque para girar" % (
					"vertical" if _barriers[i] == 1 else "horizontal")
			elif path_numbers[i] > 0:
				cell.tooltip_text = "Trajetória da esfera %d: toque para montar barreira" \
					% path_numbers[i]
			else:
				cell.tooltip_text = "Toque para montar barreira"
		cell.preview = 1 if i == _cursor else 0
		cell.queue_redraw()
	var projectiles: int = maxi(1,
		SafeConvert.as_int(state.get("projectiles", 1), 1))
	var stock: int = maxi(0, SafeConvert.as_int(state.get("stock", 0), 0))
	var placed: int = maxi(0, SafeConvert.as_int(state.get("placed", 0), 0))
	var simulations: int = maxi(0,
		SafeConvert.as_int(state.get("simulations", 0), 0))
	var safe_count: int = maxi(0,
		SafeConvert.as_int(state.get("safe_count", 0), 0))
	var status_text: String = "Esferas: %d · Barreiras: %d/%d · Simulações: %d" \
		% [projectiles, placed, stock, simulations]
	if not last_outcomes.is_empty():
		status_text += " · protegidas: %d/%d" % [safe_count, projectiles]
	_status.text = status_text
	_status.add_theme_color_override("font_color",
		Color(1.0, 0.72, 0.55) if placed >= stock and stock > 0
		else MedievalUI.PARCHMENT)
	_feedback.text = SafeConvert.as_string(state.get("feedback"), "")
	_feedback.visible = not _feedback.text.is_empty()
