class_name PuzzleTile
extends Button
## Desenho próprio barato, só atualizado quando o estado muda.
signal dropped(data: Dictionary)
var mask: int = -1
var powered: bool = false
## MP08: máscara desenhada como água (azul) em vez de luz (dourado).
var water: bool = false
## MP13: cor do traço do caminho (um par de portais por cor, sempre
## acompanhada de glifo+número); transparente = cor padrão da máscara.
var line_color: Color = Color(0, 0, 0, 0)
## MP09: bitmask de paredes da célula (bit d = traço grosso na
## borda da direção d, mesma ordem de MazeSession.STEPS).
var walls: int = 0
var source: bool = false
var target: bool = false
## MP10: prévia do toque — 1 = célula afetada pela cruz (contorno
## simples), 2 = runa escolhida (contorno duplo). Forma, não só cor.
var preview: int = 0
var shape: Array[Vector2i] = []
## MP15: fragmento do Grimório Rasgado desenhado por formas próprias
## (motivo + tom de fundo + marcas nas bordas), girado em quartos de
## volta. -1 = sem fragmento. Só redesenha quando o estado muda.
var fragment_motif: int = -1
var fragment_tone: int = 0
var fragment_rotation: int = 0
var fragment_edges: Array[int] = []
var drag_data: Dictionary = {}
var accept_piece: bool = false
var preview_valid: Callable


func _ready() -> void:
	# O tema de botão tem margens de conteúdo de 26 px (painéis de
	# madeira); numa célula de grade isso infla o tamanho mínimo e o
	# painel estoura os 720 px. Célula usa margem compacta.
	for state_name: String in ["normal", "hover", "pressed", "disabled"]:
		var style: StyleBox = get_theme_stylebox(state_name)
		if style != null:
			style.content_margin_left = 4
			style.content_margin_right = 4
			style.content_margin_top = 4
			style.content_margin_bottom = 4
			if style is StyleBoxTexture:
				var texture_style: StyleBoxTexture = style
				texture_style.texture_margin_left = 8
				texture_style.texture_margin_right = 8
				texture_style.texture_margin_top = 8
				texture_style.texture_margin_bottom = 8


const FRAGMENT_TONES: Array[Color] = [
	Color(0.15, 0.12, 0.36), Color(0.32, 0.19, 0.54),
	Color(0.13, 0.31, 0.50), Color(0.47, 0.31, 0.56),
	Color(0.15, 0.39, 0.25), Color(0.37, 0.50, 0.21)]
const FRAGMENT_MARK_COLORS: Array[Color] = [
	Color(0, 0, 0, 0), MedievalUI.GOLD,
	Color(0.75, 0.91, 1.0), Color(0.49, 0.85, 0.35)]


func _draw() -> void:
	var center: Vector2 = size * 0.5
	if fragment_motif >= 0:
		_draw_fragment(center)
	if mask >= 0:
		var color: Color = line_color if line_color.a > 0.0 else (MedievalUI.ICE.lightened(0.55) if water else (MedievalUI.GOLD if powered else MedievalUI.PARCHMENT_DARK.darkened(0.4)))
		for direction: int in 4:
			if mask & (1 << direction):
				var endpoint: Vector2 = center + Vector2(CircuitSession.STEPS[direction]) * size.x * 0.43
				draw_line(center, endpoint, MedievalUI.OUTLINE, 14.0)
				draw_line(center, endpoint, color, 8.0)
		if source:
			draw_circle(center, 12, MedievalUI.GOLD)
			draw_circle(center, 5, MedievalUI.INK)
		elif target:
			draw_colored_polygon(PackedVector2Array([center + Vector2(0, -14), center + Vector2(12, 0), center + Vector2(0, 14), center + Vector2(-12, 0)]), color)
		else:
			draw_circle(center, 5, color)
	if walls != 0:
		var inset: float = 2.0
		var corners: Array[Vector2] = [Vector2(inset, inset),
			Vector2(size.x - inset, inset),
			Vector2(size.x - inset, size.y - inset),
			Vector2(inset, size.y - inset)]
		for direction: int in 4:
			if walls & (1 << direction):
				draw_line(corners[direction], corners[(direction + 1) % 4],
					MedievalUI.OUTLINE, 7.0)
				draw_line(corners[direction], corners[(direction + 1) % 4],
					MedievalUI.PARCHMENT_DARK, 3.0)
	if preview > 0:
		var inset: float = 3.0
		draw_rect(Rect2(inset, inset, size.x - inset * 2.0,
			size.y - inset * 2.0), MedievalUI.GOLD, false, 3.0)
		if preview == 2:
			var inner: float = 9.0
			draw_rect(Rect2(inner, inner, size.x - inner * 2.0,
				size.y - inner * 2.0), MedievalUI.GOLD, false, 3.0)
	if not shape.is_empty():
		var bounds := Vector2i(1, 1)
		for point: Vector2i in shape:
			bounds.x = maxi(bounds.x, point.x + 1)
			bounds.y = maxi(bounds.y, point.y + 1)
		var unit: float = minf((size.x - 24.0) / bounds.x, (size.y - 16.0) / bounds.y)
		var origin: Vector2 = (size - Vector2(bounds) * unit) * 0.5
		for point: Vector2i in shape:
			draw_rect(Rect2(origin + Vector2(point) * unit, Vector2.ONE * (unit - 2)), MedievalUI.GOLD)


## MP15: fundo pelo tom, motivo por forma (nunca só cor) e marcas de
## recorte nas bordas — forma e cor por tipo de marca (▲ ◆ ■).
func _draw_fragment(center: Vector2) -> void:
	var tone: Color = FRAGMENT_TONES[clampi(fragment_tone, 0,
		FRAGMENT_TONES.size() - 1)]
	draw_rect(Rect2(Vector2.ONE * 2.0, size - Vector2.ONE * 4.0), tone)
	draw_rect(Rect2(Vector2.ONE * 2.0, size - Vector2.ONE * 4.0),
		MedievalUI.OUTLINE, false, 2.0)
	var unit: float = minf(size.x, size.y) * 0.34
	match fragment_motif:
		TornGrimoireSession.MOTIF_MOON:
			draw_circle(center, unit * 0.85, MedievalUI.PARCHMENT)
			draw_circle(center + _rotated(Vector2(0.45, -0.25)) * unit,
				unit * 0.72, tone)
		TornGrimoireSession.MOTIF_STAR:
			_draw_polygon(center, unit, _star_points(), MedievalUI.GOLD)
		TornGrimoireSession.MOTIF_CROWN:
			_draw_polygon(center, unit, [Vector2(-1, 0.7), Vector2(-1, -0.5),
				Vector2(-0.45, 0.05), Vector2(0, -0.85), Vector2(0.45, 0.05),
				Vector2(1, -0.5), Vector2(1, 0.7)], MedievalUI.GOLD)
		TornGrimoireSession.MOTIF_TOWER:
			_draw_polygon(center, unit, [Vector2(-0.55, 1), Vector2(-0.55, -0.6),
				Vector2(-0.8, -0.6), Vector2(0, -1.05), Vector2(0.8, -0.6),
				Vector2(0.55, -0.6), Vector2(0.55, 1)],
				MedievalUI.PARCHMENT_DARK)
		TornGrimoireSession.MOTIF_TREE:
			_draw_polygon(center, unit, [Vector2(0, -1.05), Vector2(0.8, 0.35),
				Vector2(0.25, 0.35), Vector2(0.25, 1), Vector2(-0.25, 1),
				Vector2(-0.25, 0.35), Vector2(-0.8, 0.35)],
				Color(0.49, 0.85, 0.35))
		TornGrimoireSession.MOTIF_MUSHROOM:
			_draw_polygon(center, unit, _cap_points(), MedievalUI.GOLD.darkened(0.25))
			_draw_polygon(center, unit, [Vector2(-0.28, 0.15), Vector2(0.28, 0.15),
				Vector2(0.38, 1), Vector2(-0.38, 1)], MedievalUI.PARCHMENT)
		TornGrimoireSession.MOTIF_HILL:
			_draw_polygon(center, unit, [Vector2(-1.05, 0.85), Vector2(-0.3, -0.55),
				Vector2(0.25, 0.1), Vector2(0.65, -0.35), Vector2(1.05, 0.85)],
				Color(0.49, 0.85, 0.35))
		TornGrimoireSession.MOTIF_FLOWER:
			for petal: int in 5:
				var angle: float = TAU * float(petal) / 5.0
				draw_circle(center + _rotated(Vector2(cos(angle), sin(angle)))
					* unit * 0.55, unit * 0.42, Color(0.91, 0.55, 0.75))
			draw_circle(center, unit * 0.34, MedievalUI.GOLD)
		TornGrimoireSession.MOTIF_CLOUD:
			for offset: Vector2 in [Vector2(-0.55, 0.2), Vector2(0, -0.15),
					Vector2(0.55, 0.2)]:
				draw_circle(center + _rotated(offset) * unit, unit * 0.52,
					MedievalUI.PARCHMENT)
		TornGrimoireSession.MOTIF_CRYSTAL:
			_draw_polygon(center, unit, [Vector2(0, -1.05), Vector2(0.6, -0.2),
				Vector2(0.35, 1), Vector2(-0.35, 1), Vector2(-0.6, -0.2)],
				Color(0.75, 0.91, 1.0))
	for side: int in mini(4, fragment_edges.size()):
		var mark: int = fragment_edges[side]
		if mark <= 0 or mark >= FRAGMENT_MARK_COLORS.size():
			continue
		var shown_side: int = (side + fragment_rotation) % 4
		var direction: Vector2 = [Vector2.UP, Vector2.RIGHT,
			Vector2.DOWN, Vector2.LEFT][shown_side]
		var at: Vector2 = center + direction * (minf(size.x, size.y) * 0.5 - 7.0)
		var color: Color = FRAGMENT_MARK_COLORS[mark]
		match mark:
			1:
				var side_dir: Vector2 = Vector2(-direction.y, direction.x)
				draw_colored_polygon(PackedVector2Array([
					at - direction * 5.0, at + side_dir * 5.0 + direction * 3.0,
					at - side_dir * 5.0 + direction * 3.0]), color)
			2:
				draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5),
					at + Vector2(5, 0), at + Vector2(0, 5),
					at + Vector2(-5, 0)]), color)
			3:
				draw_rect(Rect2(at - Vector2.ONE * 4.0, Vector2.ONE * 8.0), color)


func _rotated(point: Vector2) -> Vector2:
	match fragment_rotation % 4:
		1:
			return Vector2(-point.y, point.x)
		2:
			return -point
		3:
			return Vector2(point.y, -point.x)
	return point


func _draw_polygon(center: Vector2, unit: float, points: Array,
		color: Color) -> void:
	var packed := PackedVector2Array()
	for point: Vector2 in points:
		packed.append(center + _rotated(point) * unit)
	draw_colored_polygon(packed, color)


func _star_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for i: int in 10:
		var angle: float = -PI / 2.0 + TAU * float(i) / 10.0
		var radius: float = 1.0 if i % 2 == 0 else 0.45
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points


func _cap_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for i: int in 9:
		var angle: float = PI + PI * float(i) / 8.0
		points.append(Vector2(cos(angle) * 1.0, sin(angle) * 0.85 + 0.15))
	return points


func _get_drag_data(_position: Vector2) -> Variant:
	if drag_data.is_empty() or disabled:
		return null
	var preview := Label.new()
	preview.text = "Fragmento %d" % (int(drag_data["piece"]) + 1)
	set_drag_preview(preview)
	return drag_data.duplicate()


func _can_drop_data(_position: Vector2, data: Variant) -> bool:
	var valid: bool = accept_piece and data is Dictionary and PuzzleRun.valid_integer(data.get("piece"), 0, 2)
	if valid and preview_valid.is_valid():
		valid = preview_valid.call(data)
	modulate = Color(0.7, 1.0, 0.7) if valid else Color(1.0, 0.75, 0.7)
	return valid


func _drop_data(_position: Vector2, data: Variant) -> void:
	modulate = Color.WHITE
	dropped.emit(data)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
		modulate = Color.WHITE
