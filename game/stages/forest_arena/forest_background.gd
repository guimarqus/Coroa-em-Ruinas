class_name ForestBackground
extends Node2D
## Floresta dos Cogumelos Rebeldes placeholder: céu crepuscular, parallax leve
## em camadas desenhadas por formas (sem arte final). Deslocamento sutil e reduzível.

var parallax_offset: float = 0.0
var view_size: Vector2 = Vector2(1280, 720)
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var w: float = view_size.x
	var h: float = view_size.y
	# Céu crepuscular em faixas.
	var sky: Array[Color] = [
		Color(0.14, 0.10, 0.30), Color(0.24, 0.14, 0.42), Color(0.42, 0.20, 0.48),
		Color(0.72, 0.32, 0.42), Color(0.94, 0.52, 0.36)]
	for i: int in sky.size():
		var y0: float = h * 0.78 * float(i) / float(sky.size())
		draw_rect(Rect2(-80, y0, w + 160, h * 0.78 / float(sky.size()) + 2), sky[i])
	# Lua e estrelas.
	draw_circle(Vector2(w * 0.84, h * 0.16), 34.0, Color(0.98, 0.92, 0.78, 0.95))
	draw_circle(Vector2(w * 0.84 - 14, h * 0.16 - 8), 30.0, Color(0.24, 0.14, 0.42, 0.55))
	for i: int in 40:
		var sx: float = fmod(float(i * 173) + 40.0, w)
		var sy: float = fmod(float(i * 97) + 20.0, h * 0.42)
		var tw: float = 0.45 + 0.4 * sin(_time * 2.0 + float(i))
		draw_circle(Vector2(sx, sy), 2.0, Color(1, 1, 1, tw))
	_layer_ruins(w, h, parallax_offset * 0.25)
	_layer_trees(w, h, parallax_offset * 0.55)
	# Chão da clareira.
	draw_rect(Rect2(-80, h - 84, w + 160, 84), Color(0.13, 0.30, 0.20))
	draw_rect(Rect2(-80, h - 84, w + 160, 12), Color(0.20, 0.45, 0.27))
	_layer_mushrooms(w, h, parallax_offset)
	# Vaga-lumes.
	for i: int in 22:
		var fx: float = fmod(float(i * 211) + _time * (8.0 + float(i % 5) * 3.0), w)
		var fy: float = h * 0.55 + sin(_time * 1.7 + float(i * 2)) * 46.0 + float(i % 4) * 22.0
		draw_circle(Vector2(fx, fy), 3.0, Color(1.0, 0.92, 0.45, 0.75))


func _layer_ruins(w: float, h: float, off: float) -> void:
	var c := Color(0.20, 0.15, 0.36, 0.9)
	var base: float = h - 84.0
	for i: int in 6:
		var x: float = off + float(i) * (w / 5.0) - 40.0
		var tower_h: float = 150.0 + float((i * 67) % 130)
		draw_rect(Rect2(x, base - tower_h, 64, tower_h), c)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 8, base - tower_h), Vector2(x + 72, base - tower_h),
			Vector2(x + 32, base - tower_h - 44)]), c)
		draw_rect(Rect2(x + 24, base - tower_h + 34, 16, 26), Color(1.0, 0.78, 0.35, 0.85))


func _layer_trees(w: float, h: float, off: float) -> void:
	var trunk := Color(0.16, 0.10, 0.22)
	var canopy := Color(0.12, 0.32, 0.30)
	var base: float = h - 84.0
	for i: int in 9:
		var x: float = off + float(i) * (w / 8.0) - 30.0
		var th: float = 170.0 + float((i * 53) % 110)
		draw_rect(Rect2(x - 9, base - th, 18, th), trunk)
		draw_circle(Vector2(x, base - th - 26), 58.0, canopy)
		draw_circle(Vector2(x - 44, base - th + 6), 40.0, canopy)
		draw_circle(Vector2(x + 44, base - th + 6), 40.0, canopy)


func _layer_mushrooms(w: float, h: float, off: float) -> void:
	var base: float = h - 70.0
	var spots: Array[float] = [0.05, 0.16, 0.88, 0.96, 0.78]
	for i: int in spots.size():
		var x: float = off + w * spots[i]
		var s: float = 0.8 + float(i % 3) * 0.45
		draw_rect(Rect2(x - 13 * s, base - 52 * s, 26 * s, 52 * s), Color(0.94, 0.87, 0.72))
		draw_arc(Vector2(x, base - 52 * s), 46 * s, PI, TAU, 32, Color(0.85, 0.25, 0.28), 30.0 * s, true)
		draw_circle(Vector2(x - 20 * s, base - 78 * s), 7 * s, Color(1, 1, 1, 0.9))
		draw_circle(Vector2(x + 16 * s, base - 88 * s), 5 * s, Color(1, 1, 1, 0.9))
		# Olhinhos sonolentos do cogumelo rebelde.
		draw_arc(Vector2(x - 8 * s, base - 34 * s), 5 * s, 0.15 * PI, 0.85 * PI, 12, Color(0.2, 0.15, 0.2), 2.5, true)
		draw_arc(Vector2(x + 8 * s, base - 34 * s), 5 * s, 0.15 * PI, 0.85 * PI, 12, Color(0.2, 0.15, 0.2), 2.5, true)
