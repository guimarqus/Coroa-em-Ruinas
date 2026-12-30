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


func _draw() -> void:
	var center: Vector2 = size * 0.5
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
