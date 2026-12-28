class_name IceMage
extends Node2D
## Mago do Gelo: silhueta alta e fina, chapéu longo com cristal, cachecol
## comprido e óculos redondos (ART_DIRECTION.md). Sem sprite licenciado
## compatível com a silhueta (busca documentada em
## docs/RELATORIO_ASSETS_V3.md): desenho próprio com textura pintada de
## gelo (Drummyfish, CC0) no manto/chapéu/cachecol, rosto expressivo,
## idle de flutuação/respiração e reação ao conjurar.

var _time: float = 0.0
var _cast_flash: float = 0.0

const STAFF_TIP_LOCAL: Vector2 = Vector2(54.0, -140.0)
const TEX_ICE: Texture2D = preload("res://entities/characters/ice_mage/art/gelo.png")


## Preenche um polígono com a textura de gelo tingida (grão pintado).
func _textured(points: PackedVector2Array, tint: Color) -> void:
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		bounds = bounds.expand(point)
	var uvs := PackedVector2Array()
	for point: Vector2 in points:
		uvs.append(Vector2(
			6.0 + (point.x - bounds.position.x) / maxf(bounds.size.x, 1.0) * 116.0,
			6.0 + (point.y - bounds.position.y) / maxf(bounds.size.y, 1.0) * 116.0))
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(tint)
	draw_polygon(points, colors, uvs, TEX_ICE)


func play_cast() -> void:
	_cast_flash = 1.0


func staff_tip() -> Vector2:
	# Coerente com o desenho: mesmo bob, inclinação e escala do conjurar.
	var bob: float = sin(_time * 2.0) * 3.5 - _cast_flash * 5.0
	var lean: float = _cast_flash * 0.07
	var scale_factor: float = 1.0 + _cast_flash * 0.045
	var local: Vector2 = (STAFF_TIP_LOCAL + Vector2(0.0, bob)) * scale_factor
	return global_position + local.rotated(lean)


func _process(delta: float) -> void:
	_time += delta
	_cast_flash = maxf(0.0, _cast_flash - delta * 1.7)
	queue_redraw()


func _draw() -> void:
	var bob: float = sin(_time * 2.0) * 3.5 - _cast_flash * 5.0
	var breathe: float = sin(_time * 2.6) * 1.6
	# Sombra no chão (encolhe quando ele flutua/conjura).
	var shadow_scale: float = 1.0 - (bob + 3.5) * 0.012 - _cast_flash * 0.12
	draw_set_transform(Vector2(4, 5), 0.0, Vector2(1.0, 0.24))
	draw_circle(Vector2.ZERO, 44.0 * shadow_scale, Color(0.03, 0.06, 0.08, 0.42))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Inclinação e escala teatrais ao conjurar.
	draw_set_transform(Vector2.ZERO, _cast_flash * 0.07,
		Vector2.ONE * (1.0 + _cast_flash * 0.045))
	_draw_scarf_tail(bob)
	_draw_robe(bob, breathe)
	_draw_arm_and_staff(bob)
	_draw_head(bob)
	_draw_hat(bob)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _outline(points: PackedVector2Array, color: Color, width: float = 3.5) -> void:
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, color, width, true)


func _draw_robe(bob: float, breathe: float) -> void:
	var robe := Color(0.16, 0.40, 0.78)
	var robe_dark := Color(0.10, 0.25, 0.56)
	var robe_light := Color(0.30, 0.56, 0.92)
	var ink := Color(0.07, 0.14, 0.34)
	var hem_wave: float = sin(_time * 2.4) * 2.5
	# Manto em camadas: saia ampla, corpo afunilado, sombra lateral.
	var skirt := PackedVector2Array([
		Vector2(-34, -2 + hem_wave), Vector2(-27, -52 + bob), Vector2(-17, -98 + bob),
		Vector2(17, -98 + bob), Vector2(28, -52 + bob), Vector2(36, -2 - hem_wave),
		Vector2(18, 3), Vector2(-16, 3)])
	_textured(skirt, Color(0.42, 0.68, 1.05))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-34, -2 + hem_wave), Vector2(-27, -52 + bob), Vector2(-17, -98 + bob),
		Vector2(-4, -98 + bob), Vector2(-8, -40 + bob), Vector2(-14, 3), Vector2(-16, 3)]),
		robe_dark)
	draw_colored_polygon(PackedVector2Array([
		Vector2(2, -98 + bob), Vector2(13, -98 + bob), Vector2(20, -56 + bob),
		Vector2(12, -8), Vector2(4, -8)]), robe_light)
	_outline(skirt, ink)
	# Dobra central e respiração do peito.
	draw_polyline(PackedVector2Array([
		Vector2(0, -96 + bob + breathe), Vector2(-2, -58 + bob), Vector2(1, -14)]),
		ink, 2.6, true)
	# Bainha dourada com estrelas bordadas.
	draw_polyline(PackedVector2Array([
		Vector2(-31, -12 + hem_wave), Vector2(-12, -8), Vector2(10, -8),
		Vector2(33, -12 - hem_wave)]), Color(0.96, 0.73, 0.25), 4.5, true)
	for i: int in 4:
		var star_pos := Vector2(-21.0 + float(i) * 14.0, -26.0 + bob * 0.3)
		_draw_star(star_pos, 4.6, Color(0.75, 0.91, 1.0, 0.95))
	for i: int in 3:
		_draw_star(Vector2(-14.0 + float(i) * 14.0, -66.0 + bob), 3.8,
			Color(0.96, 0.82, 0.42, 0.9))
	# Cinto com fivela-gema.
	draw_rect(Rect2(-19, -62 + bob, 38, 11), Color(0.42, 0.25, 0.12))
	draw_rect(Rect2(-19, -62 + bob, 38, 4), Color(0.56, 0.36, 0.18))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, -64 + bob), Vector2(8, -56.5 + bob), Vector2(0, -49 + bob),
		Vector2(-8, -56.5 + bob)]), Color(0.96, 0.73, 0.25))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, -60 + bob), Vector2(4.5, -56.5 + bob), Vector2(0, -53 + bob),
		Vector2(-4.5, -56.5 + bob)]), Color(0.25, 0.65, 0.88))
	# Botinhas pontudas sob a bainha.
	for side: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([
			Vector2(side * 8, 0), Vector2(side * 26, 0),
			Vector2(side * 32, -7), Vector2(side * 12, -8)]), Color(0.30, 0.17, 0.10))


func _draw_scarf_tail(bob: float) -> void:
	# Cachecol segmentado ondulando atrás (3 segmentos com listras e franja).
	var ice := Color(0.45, 0.78, 0.96)
	var ice_dark := Color(0.25, 0.58, 0.86)
	var points: Array[Vector2] = [Vector2(-8, -94 + bob)]
	for i: int in 3:
		var wave: float = sin(_time * 3.2 - float(i) * 1.1) * (5.0 + float(i) * 3.5)
		points.append(points[i] + Vector2(-21.0, 7.0 + wave * 0.55))
	for i: int in 3:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var width_a: float = 13.0 - float(i) * 1.6
		var segment := PackedVector2Array([
			a + Vector2(0, -width_a * 0.5), b + Vector2(0, -width_a * 0.42),
			b + Vector2(0, width_a * 0.42), a + Vector2(0, width_a * 0.5)])
		draw_colored_polygon(segment, ice if i % 2 == 0 else ice_dark)
		_outline(segment, Color(0.12, 0.34, 0.60), 2.6)
	var tip: Vector2 = points[3]
	for f: int in 4:
		var fy: float = -6.0 + float(f) * 4.0
		draw_line(tip + Vector2(0, fy * 0.8),
			tip + Vector2(-9.0, fy + sin(_time * 4.0 + float(f)) * 2.0),
			ice_dark, 2.4, true)


func _draw_arm_and_staff(bob: float) -> void:
	var robe := Color(0.16, 0.40, 0.78)
	var ink := Color(0.07, 0.14, 0.34)
	var skin := Color(0.98, 0.80, 0.62)
	# Braço esquerdo descansando (manga larga + mãozinha).
	draw_polyline(PackedVector2Array([
		Vector2(-14, -88 + bob), Vector2(-27, -66 + bob), Vector2(-30, -48 + bob)]),
		robe, 15.0, true)
	draw_arc(Vector2(-30, -46 + bob), 8.0, 0.0, TAU, 20, Color(0.96, 0.73, 0.25), 3.5, true)
	draw_circle(Vector2(-31, -40 + bob), 6.5, skin)
	# Cajado torcido: dois fios entrelaçados em senoide.
	var staff_bottom := Vector2(47, 2)
	var staff_top: Vector2 = STAFF_TIP_LOCAL + Vector2(0, bob) + Vector2(-4, 16)
	for strand: int in 2:
		var points := PackedVector2Array()
		for i: int in 17:
			var t: float = float(i) / 16.0
			var pos: Vector2 = staff_bottom.lerp(staff_top, t)
			pos.x += sin(t * TAU * 2.6 + float(strand) * PI) * 3.4
			points.append(pos)
		draw_polyline(points, Color(0.42, 0.25, 0.12) if strand == 0
			else Color(0.58, 0.37, 0.18), 4.6, true)
	draw_circle(staff_bottom + Vector2(0, -4), 5.5, Color(0.35, 0.20, 0.10))
	# Braço direito segurando o cajado + dedos.
	var hand := Vector2(46, -72 + bob)
	draw_polyline(PackedVector2Array([
		Vector2(14, -88 + bob), Vector2(33, -80 + bob), hand]), robe, 15.0, true)
	draw_arc(Vector2(38, -77 + bob), 8.5, 0.0, TAU, 20, Color(0.96, 0.73, 0.25), 3.5, true)
	draw_circle(hand, 7.5, skin)
	for f: int in 3:
		draw_arc(hand + Vector2(1.0, -4.0 + float(f) * 4.0), 4.6,
			-PI * 0.45, PI * 0.55, 10, skin.darkened(0.18), 2.6, true)
	# Cristal em cluster no topo, com halo pulsante e motes ao conjurar.
	var tip: Vector2 = STAFF_TIP_LOCAL + Vector2(0, bob)
	var pulse: float = 0.5 + 0.5 * sin(_time * 3.4)
	var glow_r: float = 17.0 + pulse * 4.0 + _cast_flash * 22.0
	draw_circle(tip, glow_r, Color(0.45, 0.80, 1.0, 0.13 + _cast_flash * 0.30))
	draw_circle(tip, glow_r * 0.55, Color(0.62, 0.91, 1.0, 0.20 + _cast_flash * 0.35))
	_draw_crystal(tip, 15.0 + _cast_flash * 4.0, 0.0, _cast_flash)
	_draw_crystal(tip + Vector2(-11, 9), 8.5, -0.55, _cast_flash)
	_draw_crystal(tip + Vector2(11, 10), 7.5, 0.6, _cast_flash)
	if _cast_flash > 0.05:
		for i: int in 6:
			var ang: float = _time * 5.0 + TAU * float(i) / 6.0
			var mote: Vector2 = tip + Vector2.RIGHT.rotated(ang) * (24.0 + _cast_flash * 10.0)
			_draw_star(mote, 4.5, Color(0.85, 0.97, 1.0, _cast_flash))


func _draw_crystal(center: Vector2, size: float, tilt: float, flash: float) -> void:
	var ice := Color(0.45, 0.80, 0.98).lerp(Color.WHITE, flash * 0.55)
	var ice_dark := Color(0.18, 0.52, 0.82).lerp(Color.WHITE, flash * 0.4)
	var points := PackedVector2Array([
		Vector2(0, -size), Vector2(size * 0.55, -size * 0.15),
		Vector2(size * 0.38, size * 0.85), Vector2(-size * 0.38, size * 0.85),
		Vector2(-size * 0.55, -size * 0.15)])
	var rotated := PackedVector2Array()
	for p: Vector2 in points:
		rotated.append(center + p.rotated(tilt))
	draw_colored_polygon(rotated, ice)
	var facet := PackedVector2Array([
		center + Vector2(0, -size).rotated(tilt),
		center + Vector2(size * 0.55, -size * 0.15).rotated(tilt),
		center + Vector2(0, size * 0.2).rotated(tilt)])
	draw_colored_polygon(facet, ice_dark)
	_outline(rotated, Color(0.10, 0.36, 0.66), 2.4)
	draw_line(center + Vector2(-size * 0.18, -size * 0.55).rotated(tilt),
		center + Vector2(-size * 0.10, size * 0.3).rotated(tilt),
		Color(1, 1, 1, 0.75), 2.2, true)


func _draw_head(bob: float) -> void:
	var skin := Color(0.98, 0.80, 0.62)
	var skin_shadow := Color(0.92, 0.70, 0.52)
	var ink := Color(0.14, 0.12, 0.24)
	var head := Vector2(0, -114 + bob)
	# Barba longa ondulada atrás do rosto (camadas branco-azuladas).
	var beard := PackedVector2Array([
		head + Vector2(-16, -4), head + Vector2(-19, 13), head + Vector2(-14, 30),
		head + Vector2(-6, 42), head + Vector2(0, 47), head + Vector2(6, 42),
		head + Vector2(14, 30), head + Vector2(19, 13), head + Vector2(16, -4)])
	draw_colored_polygon(beard, Color(0.88, 0.94, 1.0))
	for i: int in 5:
		var sx: float = -13.0 + float(i) * 6.5
		draw_polyline(PackedVector2Array([
			head + Vector2(sx, 12), head + Vector2(sx * 0.8, 28),
			head + Vector2(sx * 0.45, 40 - absf(sx) * 0.5)]),
			Color(0.68, 0.80, 0.95), 2.4, true)
	# Orelhas e rosto.
	draw_circle(head + Vector2(-17, 2), 5.5, skin_shadow)
	draw_circle(head + Vector2(17, 2), 5.5, skin_shadow)
	draw_circle(head, 18.0, skin)
	draw_arc(head, 18.0, PI * 0.05, PI * 0.95, 28, skin_shadow, 3.0, true)
	# Bochechas rosadas.
	draw_circle(head + Vector2(-11, 7), 5.0, Color(0.96, 0.55, 0.50, 0.55))
	draw_circle(head + Vector2(11, 7), 5.0, Color(0.96, 0.55, 0.50, 0.55))
	# Olhos expressivos com brilho (piscam de tempos em tempos).
	var blinking: bool = fmod(_time, 3.7) < 0.13 and _cast_flash <= 0.05
	for side: float in [-1.0, 1.0]:
		var eye := head + Vector2(side * 7.5, -2)
		if blinking:
			draw_arc(eye, 4.2, PI * 0.1, PI * 0.9, 12, ink, 2.4, true)
		else:
			var open: float = 1.0 + _cast_flash * 0.35
			var eye_white := PackedVector2Array()
			for a: int in 16:
				var ang: float = TAU * float(a) / 16.0
				eye_white.append(eye + Vector2(cos(ang) * 4.6, sin(ang) * 4.6 * open))
			draw_colored_polygon(eye_white, Color.WHITE)
			draw_circle(eye + Vector2(side * 0.8, 0.4), 2.7, Color(0.12, 0.32, 0.62))
			draw_circle(eye + Vector2(side * 0.8, 0.4), 1.5, ink)
			draw_circle(eye + Vector2(side * 0.1, -1.3), 1.1, Color.WHITE)
		# Sobrancelha branca expressiva (sobe ao conjurar).
		var brow_y: float = -10.5 - _cast_flash * 2.5
		draw_polyline(PackedVector2Array([
			head + Vector2(side * 3.5, brow_y + 1.5),
			head + Vector2(side * 7.5, brow_y - 1.0),
			head + Vector2(side * 11.5, brow_y + 1.0)]),
			Color(0.92, 0.96, 1.0), 3.4, true)
	# Óculos redondos com ponte e hastes.
	for side: float in [-1.0, 1.0]:
		draw_arc(head + Vector2(side * 7.5, -2), 8.2, 0.0, TAU, 28, ink, 2.6, true)
		draw_line(head + Vector2(side * 15.5, -4), head + Vector2(side * 18.5, -6),
			ink, 2.4, true)
	draw_line(head + Vector2(-1.5, -4), head + Vector2(1.5, -4), ink, 2.6, true)
	# Nariz redondo, bigode e boca sorrindo (aberta ao conjurar).
	draw_circle(head + Vector2(0, 4), 4.2, skin_shadow)
	draw_circle(head + Vector2(-1.4, 2.6), 1.5, Color(1, 1, 1, 0.65))
	for side: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([
			head + Vector2(0, 9), head + Vector2(side * 12, 7),
			head + Vector2(side * 13, 12), head + Vector2(side * 4, 13)]),
			Color(0.92, 0.96, 1.0))
	if _cast_flash > 0.25:
		var mouth := PackedVector2Array()
		for a: int in 16:
			var ang: float = TAU * float(a) / 16.0
			mouth.append(head + Vector2(cos(ang) * 4.4, 13.0 + sin(ang) * 5.5))
		draw_colored_polygon(mouth, Color(0.45, 0.16, 0.20))
	else:
		draw_arc(head + Vector2(0, 11), 5.0, PI * 0.18, PI * 0.82, 14,
			Color(0.45, 0.22, 0.20), 2.6, true)
	# Cachecol enrolado no pescoço (sobre a barba, sob o queixo).
	var wrap := PackedVector2Array([
		Vector2(-17, -98 + bob), Vector2(17, -98 + bob),
		Vector2(15, -86 + bob), Vector2(-15, -86 + bob)])
	_textured(wrap, Color(0.62, 0.90, 1.05))
	draw_polyline(PackedVector2Array([
		Vector2(-16, -92 + bob), Vector2(0, -89 + bob), Vector2(16, -92 + bob)]),
		Color(0.25, 0.58, 0.86), 3.2, true)
	_outline(wrap, Color(0.12, 0.34, 0.60), 2.8)


func _draw_hat(bob: float) -> void:
	var robe_dark := Color(0.10, 0.25, 0.56)
	var robe := Color(0.16, 0.40, 0.78)
	var ink := Color(0.07, 0.14, 0.34)
	var sway: float = sin(_time * 2.2) * 2.2
	# Cone longo curvado com ponta caída para o lado.
	var cone := PackedVector2Array([
		Vector2(-21, -128 + bob), Vector2(-13, -168 + bob), Vector2(-2, -198 + bob),
		Vector2(12 + sway, -216 + bob), Vector2(30 + sway, -208 + bob),
		Vector2(24 + sway, -196 + bob), Vector2(12, -182 + bob),
		Vector2(16, -152 + bob), Vector2(21, -128 + bob)])
	_textured(cone, Color(0.42, 0.68, 1.05))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-21, -128 + bob), Vector2(-13, -168 + bob), Vector2(-2, -198 + bob),
		Vector2(3, -190 + bob), Vector2(-4, -150 + bob), Vector2(-6, -128 + bob)]),
		robe_dark)
	_outline(cone, ink)
	# Dobra e estrelas no cone.
	draw_polyline(PackedVector2Array([
		Vector2(6, -140 + bob), Vector2(9, -168 + bob), Vector2(15 + sway, -194 + bob)]),
		ink, 2.4, true)
	_draw_star(Vector2(-6, -152 + bob), 4.4, Color(0.96, 0.82, 0.42, 0.95))
	_draw_star(Vector2(8, -176 + bob), 3.6, Color(0.75, 0.91, 1.0, 0.95))
	_draw_star(Vector2(-9, -182 + bob), 3.2, Color(0.75, 0.91, 1.0, 0.85))
	# Faixa dourada com gema de gelo.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-22, -136 + bob), Vector2(22, -136 + bob),
		Vector2(21, -124 + bob), Vector2(-21, -124 + bob)]), Color(0.96, 0.73, 0.25))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, -138 + bob), Vector2(7, -130 + bob), Vector2(0, -122 + bob),
		Vector2(-7, -130 + bob)]), Color(0.25, 0.65, 0.88))
	draw_circle(Vector2(-2, -133 + bob), 1.8, Color(1, 1, 1, 0.85))
	# Aba larga com sombra inferior.
	for layer: int in 2:
		var brim := PackedVector2Array()
		var brim_r: float = 31.0 - float(layer) * 2.0
		var brim_y: float = -126.0 + bob - float(layer) * 3.0
		for a: int in 28:
			var ang: float = TAU * float(a) / 28.0
			brim.append(Vector2(cos(ang) * brim_r, brim_y + sin(ang) * brim_r * 0.30))
		draw_colored_polygon(brim, robe_dark if layer == 0 else robe)
	draw_arc(Vector2(0, -126 + bob), 31.0, PI * 0.05, PI * 0.95, 32, ink, 3.0, true)
	# Cristal brilhante pendurado na ponta caída.
	var tip := Vector2(29 + sway, -204 + bob)
	var pulse: float = 0.5 + 0.5 * sin(_time * 3.0 + 1.0)
	draw_circle(tip, 13.0 + pulse * 3.0, Color(0.62, 0.91, 1.0, 0.16))
	_draw_crystal(tip, 10.5, 0.35, _cast_flash * 0.7)
	_draw_star(tip + Vector2(11, -9), 3.6, Color(1, 1, 1, 0.55 + pulse * 0.4))


func _draw_star(center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i: int in 8:
		var ang: float = -PI * 0.5 + TAU * float(i) / 8.0
		var r: float = radius if i % 2 == 0 else radius * 0.42
		points.append(center + Vector2.RIGHT.rotated(ang) * r)
	draw_colored_polygon(points, color)
