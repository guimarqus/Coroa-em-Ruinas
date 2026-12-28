class_name CrownIcon
extends Control
## Coroa Rúnica rachada desenhada proceduralmente para o menu principal:
## ouro com volume, gemas dos quatro elementos, rachadura e brilho.

var _time: float = 0.0
var _accum: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(240, 118)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	# v4: coroa estática na qualidade Baixa; brilho a 15 Hz na Alta.
	if not GameSettings.rich_effects():
		set_process(false)
		return
	_time += delta
	_accum += delta
	if _accum >= 1.0 / 15.0:
		_accum = 0.0
		queue_redraw()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.58 + sin(_time * 1.8) * 3.0)
	var gold := Color(0.957, 0.725, 0.259)
	var gold_light := Color(1.0, 0.85, 0.45)
	var gold_dark := Color(0.78, 0.52, 0.14)
	var ink := Color(0.42, 0.26, 0.08)
	# Halo atrás da coroa.
	draw_circle(center, 62.0, Color(0.96, 0.73, 0.25, 0.14))
	draw_circle(center, 46.0, Color(0.96, 0.73, 0.25, 0.12))
	# Corpo: cinco pontas com esferas nas extremidades.
	var body := PackedVector2Array([
		center + Vector2(-72, 34), center + Vector2(-78, -30),
		center + Vector2(-40, -4), center + Vector2(-22, -46),
		center + Vector2(0, -10), center + Vector2(22, -46),
		center + Vector2(40, -4), center + Vector2(78, -30),
		center + Vector2(72, 34)])
	draw_colored_polygon(body, gold)
	# Facetas de luz/sombra.
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-72, 34), center + Vector2(-78, -30),
		center + Vector2(-40, -4), center + Vector2(-34, 34)]), gold_light)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(34, 34), center + Vector2(40, -4),
		center + Vector2(78, -30), center + Vector2(72, 34)]), gold_dark)
	var outline: PackedVector2Array = body.duplicate()
	outline.append(body[0])
	draw_polyline(outline, ink, 4.0, true)
	for tip: Vector2 in [Vector2(-78, -34), Vector2(-22, -50),
			Vector2(0, -14), Vector2(22, -50), Vector2(78, -34)]:
		draw_circle(center + tip, 9.0, gold_light)
		draw_arc(center + tip, 9.0, 0.0, TAU, 24, ink, 3.0, true)
		draw_circle(center + tip + Vector2(-3, -3), 3.0, Color(1, 1, 1, 0.8))
	# Faixa da base com rebites.
	draw_rect(Rect2(center + Vector2(-74, 26), Vector2(148, 15)), gold_dark)
	draw_line(center + Vector2(-74, 26), center + Vector2(74, 26), gold_light, 3.0, true)
	for i: int in 7:
		draw_circle(center + Vector2(-60.0 + float(i) * 20.0, 33.5), 3.2, gold_light)
	# Gemas dos quatro elementos + gema arcana central maior.
	var gems: Array[Dictionary] = [
		{"pos": Vector2(-48, 10), "c": Color(0.90, 0.27, 0.27)},
		{"pos": Vector2(-24, 14), "c": Color(0.25, 0.65, 0.88)},
		{"pos": Vector2(24, 14), "c": Color(0.25, 0.64, 0.30)},
		{"pos": Vector2(48, 10), "c": Color(0.96, 0.50, 0.18)},
	]
	for gem: Dictionary in gems:
		_draw_gem(center + (gem["pos"] as Vector2), 10.0, gem["c"])
	_draw_gem(center + Vector2(0, 6), 15.0, Color(0.77, 0.30, 0.94))
	# Rachadura atravessando a coroa (a Coroa em Ruínas).
	draw_polyline(PackedVector2Array([
		center + Vector2(14, -42), center + Vector2(6, -22),
		center + Vector2(16, -6), center + Vector2(8, 12),
		center + Vector2(14, 30)]), Color(0.30, 0.18, 0.06, 0.9), 3.4, true)
	draw_polyline(PackedVector2Array([
		center + Vector2(16, -6), center + Vector2(30, 2)]),
		Color(0.30, 0.18, 0.06, 0.75), 2.4, true)
	# Brilhos mágicos ao redor.
	for i: int in 6:
		var ang: float = _time * 0.9 + TAU * float(i) / 6.0
		var pos: Vector2 = center + Vector2(cos(ang) * 96.0, sin(ang) * 52.0 - 8.0)
		var twinkle: float = 0.4 + 0.6 * pow(0.5 + 0.5 * sin(_time * 2.8 + float(i) * 1.9), 2.0)
		_draw_sparkle(pos, 6.0 * twinkle + 2.0, Color(1.0, 0.88, 0.52, twinkle))


func _draw_gem(center: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -radius), center + Vector2(radius * 0.72, 0),
		center + Vector2(0, radius), center + Vector2(-radius * 0.72, 0)]), color)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -radius), center + Vector2(radius * 0.72, 0),
		center + Vector2(0, 0)]), color.lightened(0.35))
	draw_polyline(PackedVector2Array([
		center + Vector2(0, -radius), center + Vector2(radius * 0.72, 0),
		center + Vector2(0, radius), center + Vector2(-radius * 0.72, 0),
		center + Vector2(0, -radius)]), Color(0.42, 0.26, 0.08), 2.6, true)
	draw_circle(center + Vector2(-radius * 0.22, -radius * 0.34), radius * 0.16,
		Color(1, 1, 1, 0.9))


func _draw_sparkle(center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i: int in 8:
		var ang: float = -PI * 0.5 + TAU * float(i) / 8.0
		var r: float = radius if i % 2 == 0 else radius * 0.36
		points.append(center + Vector2.RIGHT.rotated(ang) * r)
	draw_colored_polygon(points, color)
