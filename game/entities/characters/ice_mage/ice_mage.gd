class_name IceMage
extends Node2D
## Mago do Gelo placeholder: silhueta alta e fina, chapéu longo com cristal,
## cachecol comprido e óculos redondos (ART_DIRECTION.md). Formas simples originais.

var _time: float = 0.0
var _cast_flash: float = 0.0


func play_cast() -> void:
	_cast_flash = 1.0


func staff_tip() -> Vector2:
	return global_position + Vector2(46.0, -118.0 + sin(_time * 2.0) * 3.0)


func _process(delta: float) -> void:
	_time += delta
	_cast_flash = maxf(0.0, _cast_flash - delta * 2.0)
	queue_redraw()


func _draw() -> void:
	var bob: float = sin(_time * 2.0) * 3.0
	var robe := Color(0.16, 0.38, 0.72)
	var robe_dark := Color(0.10, 0.24, 0.52)
	var skin := Color(0.98, 0.80, 0.62)
	var ice := Color(0.62, 0.91, 1.0)
	# Manto alto e fino.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-26, 0), Vector2(-14, -96 + bob), Vector2(14, -96 + bob), Vector2(28, 0)]), robe)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-26, 0), Vector2(-14, -96 + bob), Vector2(-2, -96 + bob), Vector2(-4, 0)]), robe_dark)
	# Cachecol comprido ao vento.
	var wave: float = sin(_time * 3.0) * 6.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10, -92 + bob), Vector2(-52, -78 + bob + wave),
		Vector2(-58, -62 + bob + wave), Vector2(-12, -76 + bob)]), ice)
	draw_rect(Rect2(-16, -100 + bob, 32, 14), ice)
	# Cabeça, barba curta e óculos redondos.
	draw_circle(Vector2(0, -112 + bob), 17.0, skin)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-13, -104 + bob), Vector2(13, -104 + bob), Vector2(0, -82 + bob)]), Color(0.92, 0.96, 1.0))
	draw_arc(Vector2(-8, -114 + bob), 7.0, 0, TAU, 24, Color(0.15, 0.15, 0.25), 2.5, true)
	draw_arc(Vector2(8, -114 + bob), 7.0, 0, TAU, 24, Color(0.15, 0.15, 0.25), 2.5, true)
	draw_circle(Vector2(-8, -114 + bob), 2.0, Color(0.1, 0.1, 0.2))
	draw_circle(Vector2(8, -114 + bob), 2.0, Color(0.1, 0.1, 0.2))
	# Chapéu longo com cristal.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-24, -124 + bob), Vector2(24, -124 + bob), Vector2(6, -196 + bob)]), robe_dark)
	draw_rect(Rect2(-26, -128 + bob, 52, 9), robe)
	var crystal := PackedVector2Array([
		Vector2(6, -214 + bob), Vector2(16, -194 + bob), Vector2(6, -182 + bob), Vector2(-4, -194 + bob)])
	draw_colored_polygon(crystal, ice.lerp(Color.WHITE, _cast_flash))
	# Braço e cajado.
	draw_line(Vector2(12, -84 + bob), Vector2(40, -66 + bob), robe, 11.0, true)
	draw_line(Vector2(44, -10), Vector2(46, -118 + bob), Color(0.42, 0.25, 0.12), 6.0, true)
	draw_circle(Vector2(46, -124 + bob), 10.0 + _cast_flash * 6.0, ice.lerp(Color.WHITE, _cast_flash))
	draw_arc(Vector2(46, -124 + bob), 16.0 + _cast_flash * 10.0, 0, TAU, 32,
		Color(0.62, 0.91, 1.0, 0.35 + _cast_flash * 0.5), 3.0, true)
