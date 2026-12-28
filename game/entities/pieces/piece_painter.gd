class_name PiecePainter
extends RefCounted
## Pintura das peças (madeira/pedra) com texturas pintadas licenciadas
## (Drummyfish, CC0 — docs/ASSET_LICENSES.md) + detalhes procedurais,
## compartilhada entre a peça
## física e o fantasma para o acabamento ser idêntico. Somente apresentação:
## nenhum detalhe altera forma, massa ou regras. Todo detalhe interno é
## recortado por checagem ponto-no-polígono com margem, então nada vaza da
## silhueta — inclusive na peça em L e no triângulo.


const TEX_WOOD: Texture2D = preload("res://entities/pieces/art/madeira.png")
const TEX_STONE: Texture2D = preload("res://entities/pieces/art/pedra.png")
const TEX_ICE: Texture2D = preload("res://entities/pieces/art/gelo.png")


static func draw_piece(canvas: CanvasItem, polygon: PackedVector2Array,
		material: MaterialDefinition, xform: Transform2D = Transform2D.IDENTITY,
		alpha: float = 1.0, flash: float = 0.0, frozen: bool = false,
		slippery: bool = false, outline_boost: float = 0.0, seed_value: int = 7) -> void:
	if polygon.size() < 3 or material == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 2654435761 + polygon.size() * 97
	var anchor: Vector2 = _interior_point(polygon)
	var bounds := Rect2(polygon[0], Vector2.ZERO)
	for p: Vector2 in polygon:
		bounds = bounds.expand(p)
	var fill: Color = material.fill_color.lerp(Color.WHITE, flash * 0.45)
	fill.a = alpha
	# Sombra de contato suave sob a peça (deslocada, translúcida).
	var shadow := PackedVector2Array()
	for p: Vector2 in polygon:
		shadow.append(xform * (p + Vector2(5.0, 9.0)))
	canvas.draw_colored_polygon(shadow, Color(0.05, 0.03, 0.12, 0.28 * alpha))
	# Corpo com textura pintada (UVs mapeados pelos limites da peça).
	var body := PackedVector2Array()
	for p: Vector2 in polygon:
		body.append(xform * p)
	var texture: Texture2D = TEX_WOOD if material.id == &"madeira" else TEX_STONE
	var tint := Color(1.0, 0.98, 0.94, alpha) if material.id == &"madeira" \
		else Color(0.90, 0.95, 1.0, alpha)
	tint = tint.lerp(Color(1.0, 1.0, 1.0, alpha), flash * 0.5)
	var uvs := PackedVector2Array()
	for p: Vector2 in polygon:
		var uv := Vector2(
			8.0 + (p.x - bounds.position.x) / maxf(bounds.size.x, 1.0) * 112.0,
			8.0 + (p.y - bounds.position.y) / maxf(bounds.size.y, 1.0) * 112.0)
		uvs.append(uv)
	var colors := PackedColorArray()
	colors.resize(body.size())
	colors.fill(tint)
	canvas.draw_polygon(body, colors, uvs, texture)
	if material.id == &"madeira":
		_paint_wood(canvas, polygon, bounds, anchor, material, xform, alpha, rng)
	else:
		_paint_stone(canvas, polygon, bounds, anchor, material, xform, alpha, rng)
	_paint_bevel(canvas, polygon, anchor, material, xform, alpha)
	# Contorno quente grosso + fio de luz interno.
	var outline: PackedVector2Array = body.duplicate()
	outline.append(body[0])
	var edge: Color = material.edge_color.darkened(0.15)
	edge.a = alpha
	canvas.draw_polyline(outline, edge, 6.0 + outline_boost, true)
	_paint_inner_glow(canvas, polygon, anchor, xform, alpha)
	if frozen or slippery:
		_paint_frozen(canvas, polygon, bounds, anchor, xform, alpha, rng, frozen)


static func _paint_wood(canvas: CanvasItem, polygon: PackedVector2Array, bounds: Rect2,
		anchor: Vector2, material: MaterialDefinition, xform: Transform2D,
		alpha: float, rng: RandomNumberGenerator) -> void:
	var horizontal: bool = bounds.size.x >= bounds.size.y
	var light: Color = material.fill_color.lightened(0.22)
	var dark: Color = material.detail_color
	# Bandas de tom (luz em cima, sombra embaixo), recortadas pela silhueta.
	var rows: int = maxi(3, int(bounds.size.y / 11.0))
	for i: int in rows:
		var t: float = float(i) / float(maxi(1, rows - 1))
		var y: float = bounds.position.y + 6.0 + t * (bounds.size.y - 12.0)
		var band: Color = light.lerp(dark, t)
		band.a = 0.20 * alpha
		var pts := PackedVector2Array()
		var x: float = bounds.position.x + 4.0
		while x <= bounds.end.x - 4.0:
			pts.append(Vector2(x, y))
			x += 9.0
		_draw_clipped_polyline(canvas, pts, polygon, 4.0, xform, band, 10.0)
	# Veios ondulados ao longo do eixo maior (escuros + fio claro ao lado).
	var minor: float = bounds.size.y if horizontal else bounds.size.x
	var major: float = bounds.size.x if horizontal else bounds.size.y
	var grain_count: int = clampi(int(minor / 13.0), 2, 6)
	for g: int in grain_count:
		var frac: float = -0.36 + 0.72 * float(g) / float(maxi(1, grain_count - 1))
		var phase: float = rng.randf_range(0.0, TAU)
		var pts := PackedVector2Array()
		var pts_light := PackedVector2Array()
		var step: float = -major * 0.5 + 6.0
		while step <= major * 0.5 - 6.0:
			var wobble: float = sin(step * 0.055 + phase) * 2.4
			var base: Vector2 = anchor + (Vector2(step, frac * minor + wobble)
				if horizontal else Vector2(frac * minor + wobble, step))
			pts.append(base)
			pts_light.append(base + (Vector2(0, 3.2) if horizontal else Vector2(3.2, 0)))
			step += 8.0
		var grain_dark: Color = dark.darkened(0.1)
		grain_dark.a = 0.55 * alpha
		_draw_clipped_polyline(canvas, pts, polygon, 5.0, xform, grain_dark, 2.6)
		var grain_light: Color = light
		grain_light.a = 0.38 * alpha
		_draw_clipped_polyline(canvas, pts_light, polygon, 5.0, xform, grain_light, 1.6)
	# Emendas de tábuas (linhas atravessando o eixo menor).
	for frac: float in [-0.28, 0.05, 0.34]:
		var pts := PackedVector2Array()
		var step: float = -minor * 0.5 + 5.0
		while step <= minor * 0.5 - 5.0:
			pts.append(anchor + (Vector2(frac * major, step)
				if horizontal else Vector2(step, frac * major)))
			step += 7.0
		var seam: Color = dark.darkened(0.25)
		seam.a = 0.5 * alpha
		_draw_clipped_polyline(canvas, pts, polygon, 5.0, xform, seam, 2.2)
	# Nós da madeira com anéis concêntricos (só onde cabem inteiros).
	for k: int in 2:
		var center: Vector2 = anchor + Vector2(
			rng.randf_range(-0.3, 0.3) * bounds.size.x,
			rng.randf_range(-0.26, 0.26) * bounds.size.y)
		var radius: float = rng.randf_range(5.0, 8.0)
		if not _is_clear(center, polygon, radius + 4.0):
			continue
		for ring: int in 3:
			var r: float = radius * (1.0 - float(ring) * 0.3)
			var ring_color: Color = dark
			ring_color.a = (0.65 - float(ring) * 0.15) * alpha
			canvas.draw_arc(xform * center, r, 0.0, TAU, 24, ring_color, 1.8, true)
		var core: Color = dark.darkened(0.3)
		core.a = alpha
		canvas.draw_circle(xform * center, 2.2, core)
	# Peças "gordas" (bloco, L) ganham veios no outro eixo, mais suaves,
	# para nenhuma região ficar lisa.
	if minf(bounds.size.x, bounds.size.y) > 66.0:
		var cross_count: int = 4
		for g: int in cross_count:
			var frac: float = -0.34 + 0.68 * float(g) / float(cross_count - 1)
			var phase: float = rng.randf_range(0.0, TAU)
			var pts := PackedVector2Array()
			var step: float = -minor * 0.5 + 6.0
			while step <= minor * 0.5 - 6.0:
				var wobble: float = sin(step * 0.06 + phase) * 2.2
				pts.append(anchor + (Vector2(frac * major + wobble, step)
					if horizontal else Vector2(step, frac * major + wobble)))
				step += 8.0
			var cross_color: Color = dark
			cross_color.a = 0.30 * alpha
			_draw_clipped_polyline(canvas, pts, polygon, 5.0, xform, cross_color, 2.2)
	_paint_nails(canvas, polygon, anchor, material, xform, alpha)


static func _paint_stone(canvas: CanvasItem, polygon: PackedVector2Array, bounds: Rect2,
		anchor: Vector2, material: MaterialDefinition, xform: Transform2D,
		alpha: float, rng: RandomNumberGenerator) -> void:
	var light: Color = material.fill_color.lightened(0.25)
	var dark: Color = material.fill_color.darkened(0.28)
	# Facetas: manchas poligonais claras/escuras inteiramente internas.
	for f: int in 7:
		var center: Vector2 = Vector2(
			rng.randf_range(bounds.position.x + 12.0, bounds.end.x - 12.0),
			rng.randf_range(bounds.position.y + 12.0, bounds.end.y - 12.0))
		var radius: float = rng.randf_range(12.0, 26.0)
		if not _is_clear(center, polygon, radius * 0.75):
			continue
		var facet := PackedVector2Array()
		var sides: int = rng.randi_range(4, 6)
		for s: int in sides:
			var ang: float = TAU * float(s) / float(sides) + rng.randf_range(-0.3, 0.3)
			var vertex: Vector2 = center + Vector2.RIGHT.rotated(ang) \
				* radius * rng.randf_range(0.55, 1.0)
			facet.append(xform * vertex)
		var facet_color: Color = light if f % 2 == 0 else dark
		facet_color.a = 0.30 * alpha
		canvas.draw_colored_polygon(facet, facet_color)
	# Rachaduras ramificadas (caminhada aleatória recortada).
	for c: int in 3:
		var pos: Vector2 = anchor + Vector2(
			rng.randf_range(-0.32, 0.32) * bounds.size.x,
			rng.randf_range(-0.32, 0.32) * bounds.size.y)
		var dir: float = rng.randf_range(0.0, TAU)
		for seg: int in 5:
			var next: Vector2 = pos + Vector2.RIGHT.rotated(dir) * rng.randf_range(9.0, 17.0)
			if _is_clear(pos, polygon, 4.0) and _is_clear(next, polygon, 4.0):
				var crack: Color = material.edge_color.darkened(0.2)
				crack.a = 0.75 * alpha
				canvas.draw_line(xform * pos, xform * next, crack, 2.4, true)
				if seg == 2:
					var branch: Vector2 = pos + Vector2.RIGHT.rotated(dir + 0.9) * 11.0
					if _is_clear(branch, polygon, 4.0):
						canvas.draw_line(xform * pos, xform * branch, crack, 1.8, true)
			pos = next
			dir += rng.randf_range(-0.7, 0.7)
	# Speckles minerais.
	for s: int in 30:
		var pos := Vector2(
			rng.randf_range(bounds.position.x + 5.0, bounds.end.x - 5.0),
			rng.randf_range(bounds.position.y + 5.0, bounds.end.y - 5.0))
		if not _is_clear(pos, polygon, 4.0):
			continue
		var speck: Color = light if s % 3 != 0 else dark
		speck.a = 0.55 * alpha
		canvas.draw_circle(xform * pos, rng.randf_range(1.4, 3.0), speck)
	# Musgo nas bordas superiores (clusters verdes com destaque).
	var moss: Color = material.detail_color
	var moss_light: Color = Color(0.49, 0.85, 0.34)
	for i: int in polygon.size():
		var a: Vector2 = polygon[i]
		var b: Vector2 = polygon[(i + 1) % polygon.size()]
		if (b - a).normalized().y > 0.35 or a.distance_to(b) < 40.0:
			continue
		var samples: int = int(a.distance_to(b) / 22.0)
		for s: int in samples:
			if rng.randf() < 0.35:
				continue
			var t: float = (float(s) + rng.randf()) / float(maxi(1, samples))
			var pos: Vector2 = a.lerp(b, t).lerp(anchor, 0.10)
			if not _is_clear(pos, polygon, 6.0):
				continue
			for blob: int in 3:
				var offset := Vector2(rng.randf_range(-5.0, 5.0), rng.randf_range(-3.0, 3.0))
				var blob_color: Color = moss if blob > 0 else moss_light
				blob_color.a = 0.85 * alpha
				canvas.draw_circle(xform * (pos + offset), rng.randf_range(3.0, 5.5), blob_color)


static func _paint_nails(canvas: CanvasItem, polygon: PackedVector2Array, anchor: Vector2,
		material: MaterialDefinition, xform: Transform2D, alpha: float) -> void:
	for vertex: Vector2 in polygon:
		var pos: Vector2 = vertex.lerp(anchor, 0.16)
		if not _is_clear(pos, polygon, 7.0):
			continue
		var nail: Color = material.edge_color.darkened(0.35)
		nail.a = alpha
		canvas.draw_circle(xform * pos, 3.6, nail)
		var shine := Color(1.0, 0.9, 0.7, 0.8 * alpha)
		canvas.draw_circle(xform * (pos + Vector2(-1.2, -1.2)), 1.3, shine)


static func _paint_bevel(canvas: CanvasItem, polygon: PackedVector2Array, anchor: Vector2,
		material: MaterialDefinition, xform: Transform2D, alpha: float) -> void:
	# Luz nas bordas voltadas para cima/esquerda, sombra nas opostas.
	for i: int in polygon.size():
		var a: Vector2 = polygon[i]
		var b: Vector2 = polygon[(i + 1) % polygon.size()]
		var edge_dir: Vector2 = (b - a).normalized()
		var normal := Vector2(-edge_dir.y, edge_dir.x)
		var mid: Vector2 = (a + b) * 0.5
		if (anchor - mid).dot(normal) < 0.0:
			normal = -normal
		var outward: Vector2 = -normal
		var is_lit: bool = outward.y < -0.25 or outward.x < -0.55
		var color: Color = material.fill_color.lightened(0.45) if is_lit \
			else material.fill_color.darkened(0.38)
		color.a = 0.55 * alpha
		var start: Vector2 = a + normal * 5.0 + edge_dir * 7.0
		var finish: Vector2 = b + normal * 5.0 - edge_dir * 7.0
		if _is_clear(start, polygon, 2.0) and _is_clear(finish, polygon, 2.0):
			canvas.draw_line(xform * start, xform * finish, color, 4.5, true)


static func _paint_inner_glow(canvas: CanvasItem, polygon: PackedVector2Array,
		anchor: Vector2, xform: Transform2D, alpha: float) -> void:
	for i: int in polygon.size():
		var a: Vector2 = polygon[i].lerp(anchor, 0.055)
		var b: Vector2 = polygon[(i + 1) % polygon.size()].lerp(anchor, 0.055)
		if _is_clear((a + b) * 0.5, polygon, 1.5):
			canvas.draw_line(xform * a, xform * b,
				Color(1.0, 0.95, 0.85, 0.30 * alpha), 2.0, true)


static func _paint_frozen(canvas: CanvasItem, polygon: PackedVector2Array, bounds: Rect2,
		anchor: Vector2, xform: Transform2D, alpha: float,
		rng: RandomNumberGenerator, frozen: bool) -> void:
	var body := PackedVector2Array()
	for p: Vector2 in polygon:
		body.append(xform * p)
	var ice_uvs := PackedVector2Array()
	for p: Vector2 in polygon:
		ice_uvs.append(Vector2(
			6.0 + (p.x - bounds.position.x) / maxf(bounds.size.x, 1.0) * 116.0,
			6.0 + (p.y - bounds.position.y) / maxf(bounds.size.y, 1.0) * 116.0))
	var ice_colors := PackedColorArray()
	ice_colors.resize(body.size())
	ice_colors.fill(Color(0.75, 0.93, 1.0, (0.62 if frozen else 0.40) * alpha))
	canvas.draw_polygon(body, ice_colors, ice_uvs, TEX_ICE)
	# Faixas diagonais de brilho de gelo, recortadas.
	for band: int in 3:
		var pts := PackedVector2Array()
		var start_x: float = bounds.position.x + float(band) * bounds.size.x * 0.34
		var t: float = 0.0
		while t <= 1.0:
			pts.append(Vector2(start_x + t * bounds.size.x * 0.30,
				bounds.end.y - t * bounds.size.y))
			t += 0.08
		_draw_clipped_polyline(canvas, pts, polygon, 5.0, xform,
			Color(1.0, 1.0, 1.0, 0.30 * alpha), 7.0)
	var outline: PackedVector2Array = body.duplicate()
	outline.append(body[0])
	canvas.draw_polyline(outline, Color(0.85, 0.97, 1.0, alpha), 3.5, true)
	# Floco grande no centro interno + flocos menores (nunca só cor).
	_draw_snowflake(canvas, anchor, 16.0, xform, alpha)
	for i: int in 2:
		var pos: Vector2 = anchor + Vector2(
			rng.randf_range(-0.34, 0.34) * bounds.size.x,
			rng.randf_range(-0.3, 0.3) * bounds.size.y)
		if _is_clear(pos, polygon, 10.0):
			_draw_snowflake(canvas, pos, 7.0, xform, alpha * 0.85)


static func _draw_snowflake(canvas: CanvasItem, center: Vector2, radius: float,
		xform: Transform2D, alpha: float) -> void:
	var color := Color(1.0, 1.0, 1.0, 0.95 * alpha)
	for i: int in 6:
		var dir: Vector2 = Vector2.RIGHT.rotated(TAU * float(i) / 6.0)
		canvas.draw_line(xform * (center - dir * radius), xform * (center + dir * radius),
			color, 3.0, true)
		var tip: Vector2 = center + dir * radius * 0.62
		for side: float in [-0.7, 0.7]:
			var branch_dir: Vector2 = dir.rotated(side)
			canvas.draw_line(xform * tip, xform * (tip + branch_dir * radius * 0.34),
				color, 2.2, true)
	canvas.draw_circle(xform * center, 3.6, color)


## Desenha apenas os trechos da polilinha cujos pontos estão dentro do
## polígono com a margem pedida — garantia de que o detalhe não vaza.
static func _draw_clipped_polyline(canvas: CanvasItem, points: PackedVector2Array,
		polygon: PackedVector2Array, margin: float, xform: Transform2D,
		color: Color, width: float) -> void:
	var run := PackedVector2Array()
	for p: Vector2 in points:
		if _is_clear(p, polygon, margin):
			run.append(xform * p)
		else:
			if run.size() >= 2:
				canvas.draw_polyline(run, color, width, true)
			run.clear()
	if run.size() >= 2:
		canvas.draw_polyline(run, color, width, true)


static func _is_clear(point: Vector2, polygon: PackedVector2Array, margin: float) -> bool:
	if not Geometry2D.is_point_in_polygon(point, polygon):
		return false
	for i: int in polygon.size():
		var a: Vector2 = polygon[i]
		var b: Vector2 = polygon[(i + 1) % polygon.size()]
		if _distance_to_segment(point, a, b) < margin:
			return false
	return true


static func _distance_to_segment(point: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var length_sq: float = ab.length_squared()
	if length_sq <= 0.0001:
		return point.distance_to(a)
	var t: float = clampf((point - a).dot(ab) / length_sq, 0.0, 1.0)
	return point.distance_to(a + ab * t)


## Ponto interno com maior folga das bordas (âncora segura p/ detalhes).
static func _interior_point(polygon: PackedVector2Array) -> Vector2:
	var bounds := Rect2(polygon[0], Vector2.ZERO)
	for p: Vector2 in polygon:
		bounds = bounds.expand(p)
	var best: Vector2 = bounds.get_center()
	var best_clearance: float = -1.0
	for gx: int in 15:
		for gy: int in 15:
			var candidate := Vector2(
				bounds.position.x + bounds.size.x * float(gx) / 14.0,
				bounds.position.y + bounds.size.y * float(gy) / 14.0)
			if not Geometry2D.is_point_in_polygon(candidate, polygon):
				continue
			var clearance: float = INF
			for i: int in polygon.size():
				clearance = minf(clearance, _distance_to_segment(
					candidate, polygon[i], polygon[(i + 1) % polygon.size()]))
			# Empate de folga: prefere o ponto mais perto do centro dos limites.
			var score: float = clearance - candidate.distance_to(bounds.get_center()) * 0.03
			if score > best_clearance:
				best_clearance = score
				best = candidate
	return best
