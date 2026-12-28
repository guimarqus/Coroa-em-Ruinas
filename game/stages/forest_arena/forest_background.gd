class_name ForestBackground
extends Node2D
## Floresta dos Cogumelos Rebeldes: pintura procedural em camadas com
## profundidade (céu crepuscular, ruínas, copas, cogumelos, clareira).
## Fundo propositalmente mais escuro/dessaturado que o primeiro plano
## (ART_DIRECTION.md). Posições pré-calculadas de forma determinística;
## só vaga-lumes, névoa, estrelas e brilhos animam por frame.

var parallax_offset: float = 0.0
var view_size: Vector2 = Vector2(1280, 720)
var _time: float = 0.0

# Elementos pré-calculados (posições/tamanhos fixos por semente).
var _stars: Array[Dictionary] = []
var _grass: Array[Dictionary] = []
var _flowers: Array[Dictionary] = []
var _stones: Array[Dictionary] = []
var _fireflies: Array[Dictionary] = []
var _canopy_blobs: Dictionary = {}


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261228
	for i: int in 110:
		_stars.append({
			"pos": Vector2(rng.randf_range(0.0, 1.0), rng.randf_range(0.0, 0.52)),
			"r": rng.randf_range(0.9, 2.6), "phase": rng.randf_range(0.0, TAU),
			"sparkle": rng.randf() < 0.14})
	for i: int in 170:
		_grass.append({
			"x": rng.randf_range(-0.02, 1.02), "y": rng.randf_range(0.0, 1.0),
			"h": rng.randf_range(9.0, 24.0), "lean": rng.randf_range(-6.0, 6.0),
			"tone": rng.randf()})
	for i: int in 30:
		_flowers.append({
			"x": rng.randf_range(0.01, 0.99), "y": rng.randf_range(0.15, 1.0),
			"hue": rng.randi_range(0, 3), "s": rng.randf_range(0.75, 1.25)})
	for i: int in 16:
		_stones.append({
			"x": rng.randf_range(0.0, 1.0), "y": rng.randf_range(0.2, 1.0),
			"r": rng.randf_range(7.0, 20.0)})
	for i: int in 20:
		_fireflies.append({
			"x": rng.randf_range(0.0, 1.0), "y": rng.randf_range(0.42, 0.82),
			"phase": rng.randf_range(0.0, TAU), "speed": rng.randf_range(0.5, 1.1)})


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var w: float = view_size.x
	var h: float = view_size.y
	_draw_sky(w, h)
	_draw_moon(w, h)
	_draw_stars(w, h)
	_draw_hills(w, h, parallax_offset * 0.12, h * 0.80, 46.0,
		Color(0.16, 0.20, 0.38), 1.7)
	_layer_ruins(w, h, parallax_offset * 0.25)
	_draw_hills(w, h, parallax_offset * 0.4, h * 0.88, 34.0,
		Color(0.10, 0.26, 0.28), 4.2)
	_layer_trees(w, h, parallax_offset * 0.55)
	_draw_ground(w, h)
	_layer_mushrooms(w, h, parallax_offset)
	_draw_mist(w, h)
	_draw_fireflies(w, h)
	_draw_vignette(w, h)


func _draw_sky(w: float, h: float) -> void:
	# Gradiente suave por quads com cor por vértice (sem faixas chapadas).
	var stops: Array[Dictionary] = [
		{"y": -0.05, "c": Color(0.08, 0.06, 0.24)},
		{"y": 0.22, "c": Color(0.14, 0.10, 0.36)},
		{"y": 0.45, "c": Color(0.30, 0.16, 0.46)},
		{"y": 0.66, "c": Color(0.55, 0.25, 0.45)},
		{"y": 0.84, "c": Color(0.85, 0.42, 0.36)},
		{"y": 1.0, "c": Color(0.95, 0.58, 0.34)},
	]
	for i: int in stops.size() - 1:
		var y0: float = h * float(stops[i]["y"])
		var y1: float = h * float(stops[i + 1]["y"])
		var c0: Color = stops[i]["c"]
		var c1: Color = stops[i + 1]["c"]
		draw_polygon(
			PackedVector2Array([Vector2(-90, y0), Vector2(w + 90, y0),
				Vector2(w + 90, y1), Vector2(-90, y1)]),
			PackedColorArray([c0, c0, c1, c1]))


func _draw_moon(w: float, h: float) -> void:
	var center := Vector2(w * 0.855, h * 0.155)
	for i: int in 4:
		var r: float = 78.0 - float(i) * 15.0
		draw_circle(center, r, Color(0.98, 0.90, 0.70, 0.045 + float(i) * 0.03))
	draw_circle(center, 37.0, Color(0.99, 0.94, 0.80))
	draw_circle(center + Vector2(-13, -9), 7.5, Color(0.90, 0.84, 0.68))
	draw_circle(center + Vector2(10, 13), 5.5, Color(0.90, 0.84, 0.68))
	draw_circle(center + Vector2(16, -16), 4.5, Color(0.92, 0.86, 0.70))
	draw_circle(center + Vector2(-4, 20), 4.0, Color(0.92, 0.86, 0.70))
	# Sombra suave da fase da lua.
	draw_circle(center + Vector2(-24, -12), 32.0, Color(0.20, 0.14, 0.40, 0.38))
	draw_arc(center, 37.0, 0.0, TAU, 48, Color(1.0, 0.97, 0.86, 0.7), 2.0, true)


func _draw_stars(w: float, h: float) -> void:
	for star: Dictionary in _stars:
		var pos: Vector2 = Vector2(float((star["pos"] as Vector2).x) * w,
			float((star["pos"] as Vector2).y) * h)
		var twinkle: float = 0.45 + 0.45 * sin(_time * 2.1 + float(star["phase"]))
		var r: float = float(star["r"])
		draw_circle(pos, r, Color(1.0, 0.98, 0.92, twinkle))
		if bool(star["sparkle"]):
			var arm: float = r * 3.4 * (0.8 + 0.3 * sin(_time * 2.1 + float(star["phase"])))
			var glow := Color(1.0, 0.95, 0.85, twinkle * 0.65)
			draw_line(pos + Vector2(-arm, 0), pos + Vector2(arm, 0), glow, 1.6, true)
			draw_line(pos + Vector2(0, -arm), pos + Vector2(0, arm), glow, 1.6, true)


func _draw_hills(w: float, h: float, off: float, base_y: float,
		amplitude: float, color: Color, seed_phase: float) -> void:
	var points := PackedVector2Array()
	var x: float = -90.0
	while x <= w + 90.0:
		var y: float = base_y \
			+ sin((x + off) * 0.006 + seed_phase) * amplitude \
			+ sin((x + off) * 0.017 + seed_phase * 2.0) * amplitude * 0.32
		points.append(Vector2(x, y))
		x += 36.0
	points.append(Vector2(w + 90, h + 10))
	points.append(Vector2(-90, h + 10))
	draw_colored_polygon(points, color)
	# Copinhas texturizadas ao longo da crista.
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_phase * 1000.0)
	var blob_color: Color = color.lightened(0.05)
	for i: int in 46:
		var bx: float = -60.0 + (w + 120.0) * float(i) / 45.0 + rng.randf_range(-9.0, 9.0)
		var by: float = base_y + sin((bx + off) * 0.006 + seed_phase) * amplitude \
			+ sin((bx + off) * 0.017 + seed_phase * 2.0) * amplitude * 0.32
		draw_circle(Vector2(bx, by + rng.randf_range(-4.0, 7.0)),
			rng.randf_range(10.0, 20.0), blob_color)


func _layer_ruins(w: float, h: float, off: float) -> void:
	var stone := Color(0.19, 0.16, 0.34, 0.96)
	var stone_dark := Color(0.14, 0.11, 0.27, 0.96)
	var base: float = h - 78.0
	var towers: Array[Dictionary] = [
		{"x": 0.045, "w": 74.0, "h": 238.0, "roof": true},
		{"x": 0.205, "w": 58.0, "h": 168.0, "roof": false},
		{"x": 0.735, "w": 62.0, "h": 190.0, "roof": false},
		{"x": 0.925, "w": 82.0, "h": 262.0, "roof": true},
	]
	for tower: Dictionary in towers:
		var x: float = off + w * float(tower["x"])
		var tw: float = float(tower["w"])
		var th: float = float(tower["h"])
		var top: float = base - th
		# Corpo com leve afunilamento e lado sombreado.
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, base), Vector2(x + 6, top), Vector2(x + tw - 6, top),
			Vector2(x + tw, base)]), stone)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x + tw * 0.58, base), Vector2(x + tw * 0.58, top),
			Vector2(x + tw - 6, top), Vector2(x + tw, base)]), stone_dark)
		# Fiadas de pedra.
		var row_y: float = top + 22.0
		while row_y < base - 8.0:
			draw_line(Vector2(x + 4, row_y), Vector2(x + tw - 4, row_y),
				Color(0.10, 0.08, 0.22, 0.55), 2.0, true)
			row_y += 24.0
		if bool(tower["roof"]):
			draw_colored_polygon(PackedVector2Array([
				Vector2(x - 10, top + 4), Vector2(x + tw + 10, top + 4),
				Vector2(x + tw * 0.5, top - 58)]), Color(0.30, 0.16, 0.42, 0.97))
			draw_line(Vector2(x + tw * 0.5, top - 58), Vector2(x + tw * 0.5, top - 78),
				stone_dark, 3.0, true)
			var flag_wave: float = sin(_time * 3.0 + x * 0.05) * 3.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(x + tw * 0.5, top - 78),
				Vector2(x + tw * 0.5 + 24, top - 71 + flag_wave),
				Vector2(x + tw * 0.5, top - 63)]), Color(0.77, 0.30, 0.94, 0.9))
		else:
			# Ameias quebradas.
			for m: int in 4:
				if m == 2:
					continue
				var mx: float = x + 2.0 + float(m) * (tw - 6.0) / 4.0
				draw_rect(Rect2(mx, top - 15, (tw - 6.0) / 4.0 - 5.0, 16), stone)
		# Janelas em arco acesas com halo.
		for win: int in 2:
			var wy: float = top + 42.0 + float(win) * 74.0
			if wy > base - 46.0:
				continue
			var wc := Vector2(x + tw * 0.5, wy)
			var flicker: float = 0.82 + 0.14 * sin(_time * 5.0 + x + float(win) * 2.0)
			draw_circle(wc, 21.0, Color(1.0, 0.72, 0.30, 0.16 * flicker))
			var arch := PackedVector2Array()
			for a: int in 9:
				var ang: float = PI + PI * float(a) / 8.0
				arch.append(wc + Vector2(cos(ang) * 9.0, sin(ang) * 11.0))
			arch.append(wc + Vector2(9, 17))
			arch.append(wc + Vector2(-9, 17))
			draw_colored_polygon(arch, Color(1.0, 0.76, 0.34, flicker))
			draw_line(wc + Vector2(0, -11), wc + Vector2(0, 17),
				Color(0.35, 0.20, 0.10, 0.8), 2.0, true)
		# Trepadeira com folhinhas subindo pela torre.
		var vine_rng := RandomNumberGenerator.new()
		vine_rng.seed = int(x)
		var vine_x: float = x + tw * 0.16
		var vine_y: float = base
		while vine_y > top + 30.0:
			vine_y -= 17.0
			vine_x += vine_rng.randf_range(-6.0, 6.0)
			draw_circle(Vector2(vine_x, vine_y), vine_rng.randf_range(4.0, 7.0),
				Color(0.16, 0.38, 0.30, 0.9))


func _layer_trees(w: float, h: float, off: float) -> void:
	var base: float = h - 76.0
	# Árvores grandes nas laterais e médias ao fundo; centro livre p/ arena.
	var trees: Array[Dictionary] = [
		{"x": 0.015, "s": 1.25, "face": true},
		{"x": 0.135, "s": 0.92, "face": false},
		{"x": 0.265, "s": 0.72, "face": true},
		{"x": 0.745, "s": 0.74, "face": false},
		{"x": 0.875, "s": 0.95, "face": true},
		{"x": 0.99, "s": 1.3, "face": false},
	]
	for i: int in trees.size():
		_draw_tree(off + w * float(trees[i]["x"]), base,
			float(trees[i]["s"]), bool(trees[i]["face"]), i)


func _draw_tree(x: float, base: float, s: float, with_face: bool, index: int) -> void:
	var trunk := Color(0.23, 0.14, 0.20)
	var trunk_dark := Color(0.16, 0.09, 0.15)
	var lean: float = (14.0 if index % 2 == 0 else -12.0) * s
	var top := Vector2(x + lean, base - 215.0 * s)
	# Raízes.
	for r: int in 4:
		var dir: float = -1.0 + float(r) * 0.66
		draw_line(Vector2(x + dir * 8.0 * s, base - 6.0 * s),
			Vector2(x + dir * 44.0 * s, base + 3.0), trunk_dark, 9.0 * s, true)
	# Tronco torto afunilado com lado sombreado e textura de casca.
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 21 * s, base), Vector2(x - 11 * s + lean * 0.4, base - 110 * s),
		Vector2(top.x - 8 * s, top.y), Vector2(top.x + 9 * s, top.y),
		Vector2(x + 13 * s + lean * 0.4, base - 110 * s), Vector2(x + 23 * s, base)]), trunk)
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + 2 * s, base), Vector2(x + 4 * s + lean * 0.4, base - 110 * s),
		Vector2(top.x + 1 * s, top.y), Vector2(top.x + 9 * s, top.y),
		Vector2(x + 13 * s + lean * 0.4, base - 110 * s), Vector2(x + 23 * s, base)]),
		trunk_dark)
	var bark_rng := RandomNumberGenerator.new()
	bark_rng.seed = 500 + index * 37
	for b: int in 6:
		var by: float = base - bark_rng.randf_range(24.0, 190.0) * s
		var bx: float = x + lean * (base - by) / (215.0 * s) \
			+ bark_rng.randf_range(-9.0, 9.0) * s
		draw_arc(Vector2(bx, by), bark_rng.randf_range(5.0, 9.0) * s,
			PI * 0.15, PI * 0.85, 10, Color(0.10, 0.06, 0.10, 0.7), 2.4 * s, true)
	# Ramos alcançando a copa.
	for branch: int in 4:
		var dir: float = -1.0 + float(branch) * 0.66
		var start := Vector2(x + lean * 0.75, base - 168.0 * s)
		var mid: Vector2 = start + Vector2(dir * 42.0 * s, -34.0 * s)
		var tip: Vector2 = mid + Vector2(dir * 34.0 * s, -30.0 * s)
		draw_polyline(PackedVector2Array([start, mid, tip]), trunk_dark, 10.0 * s, true)
		draw_polyline(PackedVector2Array([mid, tip + Vector2(dir * 16.0 * s, -18.0 * s)]),
			trunk_dark, 5.0 * s, true)
	if with_face:
		# Rosto sonolento sutil no tronco.
		var face_y: float = base - 96.0 * s
		var ink := Color(0.08, 0.05, 0.09, 0.85)
		draw_arc(Vector2(x - 9 * s, face_y), 5.5 * s, PI * 0.12, PI * 0.88, 12, ink, 2.6 * s, true)
		draw_arc(Vector2(x + 9 * s, face_y), 5.5 * s, PI * 0.12, PI * 0.88, 12, ink, 2.6 * s, true)
		draw_arc(Vector2(x, face_y + 13.0 * s), 4.5 * s, PI * 0.15, PI * 0.85, 12, ink, 2.4 * s, true)
		draw_circle(Vector2(x - 15 * s, face_y + 9.0 * s), 4.5 * s, Color(0.85, 0.45, 0.45, 0.35))
		draw_circle(Vector2(x + 15 * s, face_y + 9.0 * s), 4.5 * s, Color(0.85, 0.45, 0.45, 0.35))
	# Copa: cluster de folhagem texturizada (blobs pré-calculados por árvore).
	if not _canopy_blobs.has(index):
		var blob_rng := RandomNumberGenerator.new()
		blob_rng.seed = 900 + index * 131
		var blobs: Array[Dictionary] = []
		for b: int in 34:
			var ang: float = blob_rng.randf_range(0.0, TAU)
			var dist: float = pow(blob_rng.randf(), 0.6)
			blobs.append({
				"off": Vector2(cos(ang) * dist * 92.0, sin(ang) * dist * 58.0 - 18.0),
				"r": blob_rng.randf_range(17.0, 38.0),
				"tone": blob_rng.randf()})
		_canopy_blobs[index] = blobs
	var canopy_center := Vector2(top.x, top.y - 34.0 * s)
	var greens: Array[Color] = [
		Color(0.07, 0.26, 0.24), Color(0.10, 0.34, 0.28),
		Color(0.14, 0.42, 0.30), Color(0.22, 0.52, 0.32)]
	for blob: Dictionary in _canopy_blobs[index]:
		var tone: float = float(blob["tone"])
		var color: Color = greens[mini(3, int(tone * 4.0))]
		var pos: Vector2 = canopy_center + (blob["off"] as Vector2) * s
		draw_circle(pos, float(blob["r"]) * s, color)
	# Destaques de luz do crepúsculo no topo/esquerda da copa + frutinhas.
	var hi_rng := RandomNumberGenerator.new()
	hi_rng.seed = 300 + index * 71
	for i: int in 12:
		var pos: Vector2 = canopy_center + Vector2(
			hi_rng.randf_range(-88.0, 30.0), hi_rng.randf_range(-72.0, -6.0)) * s
		draw_circle(pos, hi_rng.randf_range(5.0, 10.0) * s, Color(0.34, 0.62, 0.36, 0.45))
	# Pontinhos de folha (textura fina) e sombra na base da copa.
	for i: int in 46:
		var pos: Vector2 = canopy_center + Vector2(
			hi_rng.randf_range(-92.0, 92.0), hi_rng.randf_range(-76.0, 40.0)) * s
		var leaf: Color = Color(0.42, 0.74, 0.36, 0.55) if i % 3 != 0 \
			else Color(0.05, 0.20, 0.19, 0.6)
		draw_circle(pos, hi_rng.randf_range(2.2, 4.2) * s, leaf)
	for i: int in 7:
		var pos: Vector2 = canopy_center + Vector2(
			hi_rng.randf_range(-80.0, 80.0), hi_rng.randf_range(-50.0, 34.0)) * s
		draw_circle(pos, 3.4 * s, Color(0.96, 0.73, 0.25, 0.9))
	# Cipós pendurados com folhinhas.
	for v: int in 3:
		var vx: float = canopy_center.x + (-58.0 + float(v) * 54.0) * s
		var vy: float = canopy_center.y + 34.0 * s
		var sway: float = sin(_time * 1.3 + float(index + v)) * 4.0
		var points := PackedVector2Array()
		for seg: int in 6:
			points.append(Vector2(vx + sway * float(seg) / 5.0, vy + float(seg) * 13.0 * s))
		draw_polyline(points, Color(0.12, 0.36, 0.26, 0.9), 3.0 * s, true)
		for seg: int in range(1, 6, 2):
			draw_circle(points[seg] + Vector2(5.0 * s, 0), 4.5 * s,
				Color(0.20, 0.50, 0.30, 0.95))


func _draw_ground(w: float, h: float) -> void:
	var ground_y: float = h - 82.0
	# Solo em camadas com borda ondulada de grama.
	draw_rect(Rect2(-90, ground_y + 10, w + 180, h - ground_y), Color(0.10, 0.22, 0.16))
	var grass_edge := PackedVector2Array()
	var x: float = -90.0
	while x <= w + 90.0:
		grass_edge.append(Vector2(x, ground_y + sin(x * 0.02) * 5.0 + sin(x * 0.005) * 4.0))
		x += 30.0
	grass_edge.append(Vector2(w + 90, ground_y + 34))
	grass_edge.append(Vector2(-90, ground_y + 34))
	draw_colored_polygon(grass_edge, Color(0.16, 0.40, 0.24))
	var top_edge := PackedVector2Array()
	x = -90.0
	while x <= w + 90.0:
		top_edge.append(Vector2(x, ground_y + sin(x * 0.02) * 5.0 + sin(x * 0.005) * 4.0))
		x += 30.0
	draw_polyline(top_edge, Color(0.35, 0.68, 0.34), 5.0, true)
	# Manchas de luz/terra na clareira.
	for i: int in 9:
		var px: float = w * (0.06 + float(i) * 0.11)
		draw_set_transform(Vector2(px, ground_y + 30.0 + float(i % 3) * 14.0),
			0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, 52.0, Color(0.22, 0.48, 0.28, 0.35))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Pedras do chão com destaque.
	for stone: Dictionary in _stones:
		var pos := Vector2(float(stone["x"]) * w, ground_y + 16.0 + float(stone["y"]) * 52.0)
		var r: float = float(stone["r"])
		draw_set_transform(pos, 0.0, Vector2(1.0, 0.62))
		draw_circle(Vector2.ZERO, r, Color(0.32, 0.34, 0.42))
		draw_circle(Vector2(-r * 0.25, -r * 0.3), r * 0.55, Color(0.45, 0.48, 0.56))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Flores silvestres (caule + pétalas + centro).
	var petal_colors: Array[Color] = [
		Color(0.96, 0.55, 0.65), Color(0.98, 0.85, 0.45),
		Color(0.77, 0.45, 0.95), Color(0.95, 0.95, 1.0)]
	for flower: Dictionary in _flowers:
		var base_pos := Vector2(float(flower["x"]) * w,
			ground_y + 14.0 + float(flower["y"]) * 54.0)
		var s: float = float(flower["s"])
		var head: Vector2 = base_pos + Vector2(sin(_time * 1.6 + base_pos.x) * 2.0, -15.0 * s)
		draw_line(base_pos, head, Color(0.18, 0.48, 0.28), 2.4, true)
		var petal: Color = petal_colors[int(flower["hue"])]
		for p: int in 5:
			var ang: float = TAU * float(p) / 5.0 - PI * 0.5
			draw_circle(head + Vector2.RIGHT.rotated(ang) * 5.0 * s, 4.2 * s, petal)
		draw_circle(head, 3.4 * s, Color(0.96, 0.73, 0.25))
	# Touceiras de grama.
	for blade: Dictionary in _grass:
		var pos := Vector2(float(blade["x"]) * w, ground_y + 12.0 + float(blade["y"]) * 58.0)
		var tone: float = float(blade["tone"])
		var color: Color = Color(0.16, 0.42, 0.24).lerp(Color(0.42, 0.74, 0.36), tone)
		var sway: float = sin(_time * 1.8 + pos.x * 0.05) * 2.5
		var height: float = float(blade["h"])
		for b: int in 3:
			var lean: float = float(blade["lean"]) + float(b - 1) * 5.0 + sway
			draw_line(pos + Vector2(float(b - 1) * 3.0, 0),
				pos + Vector2(lean, -height * (1.0 - absf(float(b - 1)) * 0.22)),
				color, 2.6, true)


func _layer_mushrooms(w: float, h: float, off: float) -> void:
	var base: float = h - 66.0
	# Cogumelos gigantes completos nas laterais (sem corte nas bordas).
	_draw_mushroom(off + w * 0.072, base, 1.18, Color(0.85, 0.24, 0.27), true, 1)
	_draw_mushroom(off + w * 0.928, base, 1.24, Color(0.55, 0.28, 0.78), true, 2)
	_draw_mushroom(off + w * 0.185, base + 6.0, 0.62, Color(0.90, 0.38, 0.30), false, 3)
	_draw_mushroom(off + w * 0.815, base + 6.0, 0.58, Color(0.85, 0.24, 0.27), false, 4)
	_draw_mushroom(off + w * 0.285, base + 12.0, 0.38, Color(0.55, 0.28, 0.78), false, 5)
	_draw_mushroom(off + w * 0.72, base + 12.0, 0.4, Color(0.90, 0.38, 0.30), false, 6)


func _draw_mushroom(x: float, base: float, s: float, cap_color: Color,
		big: bool, index: int) -> void:
	var stem_top: float = base - 92.0 * s
	var cap_center := Vector2(x, stem_top)
	var cap_r: float = 76.0 * s
	# Sombra de contato.
	draw_set_transform(Vector2(x, base + 4.0), 0.0, Vector2(1.0, 0.26))
	draw_circle(Vector2.ZERO, 52.0 * s, Color(0.04, 0.08, 0.06, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Caule afunilado com barriga, sombra lateral e textura.
	draw_colored_polygon(PackedVector2Array([
		Vector2(x - 30 * s, base), Vector2(x - 24 * s, stem_top + 26 * s),
		Vector2(x - 19 * s, stem_top - 6 * s), Vector2(x + 19 * s, stem_top - 6 * s),
		Vector2(x + 24 * s, stem_top + 26 * s), Vector2(x + 30 * s, base)]),
		Color(0.95, 0.88, 0.72))
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + 6 * s, base), Vector2(x + 8 * s, stem_top),
		Vector2(x + 19 * s, stem_top - 6 * s), Vector2(x + 24 * s, stem_top + 26 * s),
		Vector2(x + 30 * s, base)]), Color(0.86, 0.76, 0.60))
	var spot_rng := RandomNumberGenerator.new()
	spot_rng.seed = 700 + index * 53
	for i: int in 5:
		draw_circle(Vector2(x + spot_rng.randf_range(-18.0, 18.0) * s,
			base - spot_rng.randf_range(10.0, 70.0) * s),
			spot_rng.randf_range(3.0, 6.0) * s, Color(0.88, 0.78, 0.62, 0.7))
	# Rosto expressivo no caule.
	var face_y: float = stem_top + 27.0 * s
	var ink := Color(0.16, 0.10, 0.14)
	if big:
		for side: float in [-1.0, 1.0]:
			var eye := Vector2(x + side * 11.0 * s, face_y)
			draw_circle(eye, 4.8 * s, Color.WHITE)
			draw_circle(eye + Vector2(side * 1.2 * s, 0.8 * s), 3.0 * s, ink)
			draw_circle(eye + Vector2(side * 0.2 * s, -1.4 * s), 1.3 * s, Color.WHITE)
			draw_arc(eye + Vector2(0, -8.0 * s), 5.0 * s, PI * 1.1, PI * 1.9, 10,
				ink, 2.2 * s, true)
		draw_arc(Vector2(x, face_y + 9.0 * s), 6.0 * s, PI * 0.15, PI * 0.85, 12,
			ink, 2.6 * s, true)
	else:
		draw_arc(Vector2(x - 10 * s, face_y), 5.0 * s, PI * 0.12, PI * 0.88, 10, ink, 2.4 * s, true)
		draw_arc(Vector2(x + 10 * s, face_y), 5.0 * s, PI * 0.12, PI * 0.88, 10, ink, 2.4 * s, true)
		draw_circle(Vector2(x, face_y + 10.0 * s), 3.0 * s, ink)
	draw_circle(Vector2(x - 19 * s, face_y + 8.0 * s), 6.0 * s, Color(0.95, 0.50, 0.50, 0.55))
	draw_circle(Vector2(x + 19 * s, face_y + 8.0 * s), 6.0 * s, Color(0.95, 0.50, 0.50, 0.55))
	# Lamelas sob o chapéu.
	draw_set_transform(cap_center + Vector2(0, 7.0 * s), 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, cap_r * 0.94, Color(0.92, 0.83, 0.66))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i: int in 13:
		var t: float = -1.0 + float(i) / 6.0
		draw_line(cap_center + Vector2(t * 16.0 * s, 2.0 * s),
			cap_center + Vector2(t * cap_r * 0.9, 10.0 * s + absf(t) * 6.0 * s),
			Color(0.80, 0.68, 0.52, 0.8), 2.0 * s, true)
	# Chapéu com volume: domo em camadas (sombra, cor, luz).
	var dome := PackedVector2Array()
	for a: int in 25:
		var ang: float = PI + PI * float(a) / 24.0
		dome.append(cap_center + Vector2(cos(ang) * cap_r, sin(ang) * cap_r * 0.72))
	dome.append(cap_center + Vector2(cap_r, 10.0 * s))
	dome.append(cap_center + Vector2(-cap_r, 10.0 * s))
	draw_colored_polygon(dome, cap_color.darkened(0.18))
	var dome_mid := PackedVector2Array()
	for a: int in 25:
		var ang: float = PI + PI * float(a) / 24.0
		dome_mid.append(cap_center + Vector2(cos(ang) * cap_r * 0.97,
			sin(ang) * cap_r * 0.70 - 4.0 * s))
	dome_mid.append(cap_center + Vector2(cap_r * 0.97, 4.0 * s))
	dome_mid.append(cap_center + Vector2(-cap_r * 0.97, 4.0 * s))
	draw_colored_polygon(dome_mid, cap_color)
	# Brilho especular e contorno quente do chapéu.
	draw_set_transform(cap_center + Vector2(-cap_r * 0.34, -cap_r * 0.42),
		-0.5, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, cap_r * 0.34, Color(1.0, 1.0, 1.0, 0.20))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var rim := PackedVector2Array()
	for a: int in 25:
		var ang: float = PI + PI * float(a) / 24.0
		rim.append(cap_center + Vector2(cos(ang) * cap_r, sin(ang) * cap_r * 0.72))
	draw_polyline(rim, cap_color.darkened(0.38), 4.0 * s, true)
	# Manchas creme com sombrinha.
	for i: int in 8:
		var ang: float = spot_rng.randf_range(PI * 1.08, PI * 1.92)
		var dist: float = spot_rng.randf_range(0.25, 0.85)
		var pos: Vector2 = cap_center + Vector2(cos(ang) * cap_r * dist,
			sin(ang) * cap_r * 0.70 * dist - 3.0 * s)
		var r: float = spot_rng.randf_range(5.0, 12.0) * s
		draw_circle(pos + Vector2(1.5 * s, 2.0 * s), r, cap_color.darkened(0.22))
		draw_circle(pos, r, Color(0.98, 0.93, 0.82, 0.95))
	# Cogumelinhos ao pé.
	for i: int in 3:
		var mx: float = x + (-46.0 + float(i) * 42.0 + spot_rng.randf_range(-6.0, 6.0)) * s
		var mh: float = s * spot_rng.randf_range(20.0, 32.0)
		var mw: float = mh * 0.42
		draw_colored_polygon(PackedVector2Array([
			Vector2(mx - mw * 0.55, base), Vector2(mx - mw * 0.4, base - mh),
			Vector2(mx + mw * 0.4, base - mh), Vector2(mx + mw * 0.55, base)]),
			Color(0.95, 0.88, 0.72))
		var mini_dome := PackedVector2Array()
		for a: int in 13:
			var ang: float = PI + PI * float(a) / 12.0
			mini_dome.append(Vector2(mx + cos(ang) * mw, base - mh + sin(ang) * mw * 0.72))
		mini_dome.append(Vector2(mx + mw, base - mh + 3.0))
		mini_dome.append(Vector2(mx - mw, base - mh + 3.0))
		draw_colored_polygon(mini_dome, cap_color.lightened(0.08))
		draw_circle(Vector2(mx - mw * 0.3, base - mh - mw * 0.34), mw * 0.16,
			Color(0.98, 0.93, 0.82, 0.95))


func _draw_mist(w: float, h: float) -> void:
	for i: int in 6:
		var drift: float = sin(_time * 0.16 + float(i) * 1.7) * 46.0
		var pos := Vector2(w * (0.08 + float(i) * 0.17) + drift,
			h - 96.0 - float(i % 3) * 17.0)
		draw_set_transform(pos, 0.0, Vector2(1.0, 0.20))
		draw_circle(Vector2.ZERO, 150.0, Color(0.75, 0.95, 0.88, 0.055))
		draw_circle(Vector2.ZERO, 96.0, Color(0.80, 0.97, 0.90, 0.06))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_fireflies(w: float, h: float) -> void:
	for fly: Dictionary in _fireflies:
		var phase: float = float(fly["phase"])
		var pos := Vector2(
			fmod(float(fly["x"]) * w + _time * 11.0 * float(fly["speed"]), w + 30.0) - 15.0,
			float(fly["y"]) * h + sin(_time * 1.5 + phase) * 26.0
				+ cos(_time * 0.9 + phase * 2.0) * 12.0)
		var glow: float = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(_time * 2.3 + phase), 2.0)
		draw_circle(pos, 10.0, Color(1.0, 0.90, 0.42, 0.10 * glow))
		draw_circle(pos, 5.5, Color(1.0, 0.92, 0.48, 0.22 * glow))
		draw_circle(pos, 2.4, Color(1.0, 0.97, 0.72, 0.95 * glow))


func _draw_vignette(w: float, h: float) -> void:
	var dark := Color(0.05, 0.03, 0.14, 0.30)
	var clear := Color(0.05, 0.03, 0.14, 0.0)
	var band: float = 110.0
	draw_polygon(PackedVector2Array([Vector2(-90, -90), Vector2(w + 90, -90),
		Vector2(w + 90, band), Vector2(-90, band)]),
		PackedColorArray([dark, dark, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2(-90, h - band), Vector2(w + 90, h - band),
		Vector2(w + 90, h + 90), Vector2(-90, h + 90)]),
		PackedColorArray([clear, clear, dark, dark]))
	draw_polygon(PackedVector2Array([Vector2(-90, -90), Vector2(band, -90),
		Vector2(band, h + 90), Vector2(-90, h + 90)]),
		PackedColorArray([dark, clear, clear, dark]))
	draw_polygon(PackedVector2Array([Vector2(w - band, -90), Vector2(w + 90, -90),
		Vector2(w + 90, h + 90), Vector2(w - band, h + 90)]),
		PackedColorArray([clear, dark, dark, clear]))
