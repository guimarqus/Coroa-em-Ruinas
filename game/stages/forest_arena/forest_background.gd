class_name ForestBackground
extends Node2D
## Floresta dos Cogumelos Rebeldes — v3 com assets licenciados (CC0).
## Camadas pintadas compostas a partir de sprites de terceiros (GDQuest,
## Drummyfish e Kenney; ver docs/ASSET_LICENSES.md e
## art/compose_background.py): céu crepuscular + ruínas ao longe, árvores
## e clareira no meio, cogumelos e grama em primeiro plano. Fundo mais
## escuro/dessaturado que os elementos jogáveis (ART_DIRECTION.md).
## Vaga-lumes, névoa e brilhos continuam animados por cima das camadas.

const LAYER_FAR: Texture2D = preload("res://stages/forest_arena/art/fundo_longe.png")
const LAYER_MID: Texture2D = preload("res://stages/forest_arena/art/fundo_meio.png")
const LAYER_NEAR: Texture2D = preload("res://stages/forest_arena/art/fundo_perto.png")

var parallax_offset: float = 0.0
var view_size: Vector2 = Vector2(1280, 720)
var _time: float = 0.0
var _fireflies: Array[Dictionary] = []
var _sparkles: Array[Dictionary] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261228
	for i: int in 22:
		_fireflies.append({
			"x": rng.randf_range(0.0, 1.0), "y": rng.randf_range(0.40, 0.84),
			"phase": rng.randf_range(0.0, TAU), "speed": rng.randf_range(0.5, 1.1)})
	for i: int in 26:
		_sparkles.append({
			"x": rng.randf_range(0.02, 0.98), "y": rng.randf_range(0.30, 0.78),
			"phase": rng.randf_range(0.0, TAU)})


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var w: float = view_size.x
	var h: float = view_size.y
	# Respiração sutil do cenário (parallax reduzível: amplitude pequena).
	var sway: float = sin(_time * 0.35) * 3.0
	_draw_layer(LAYER_FAR, w, h, parallax_offset * 0.25 + sway * 0.3)
	_draw_layer(LAYER_MID, w, h, parallax_offset * 0.55 + sway * 0.6)
	_draw_mist(w, h)
	_draw_layer(LAYER_NEAR, w, h, parallax_offset + sway)
	_draw_sparkles(w, h)
	_draw_fireflies(w, h)
	_draw_vignette(w, h)


## Desenha a camada cobrindo a vista (crop central), ancorada embaixo
## para o chão acompanhar a base da arena em qualquer proporção.
func _draw_layer(texture: Texture2D, w: float, h: float, offset_x: float) -> void:
	var tex_size: Vector2 = texture.get_size()
	var scale_factor: float = maxf(w / tex_size.x, h / tex_size.y) * 1.04
	var draw_size: Vector2 = tex_size * scale_factor
	var origin := Vector2((w - draw_size.x) * 0.5 + offset_x, h - draw_size.y)
	draw_texture_rect(texture, Rect2(origin, draw_size), false)


func _draw_mist(w: float, h: float) -> void:
	for i: int in 6:
		var drift: float = sin(_time * 0.16 + float(i) * 1.7) * 46.0
		var pos := Vector2(w * (0.08 + float(i) * 0.17) + drift,
			h - 96.0 - float(i % 3) * 17.0)
		draw_set_transform(pos, 0.0, Vector2(1.0, 0.20))
		draw_circle(Vector2.ZERO, 150.0, Color(0.75, 0.95, 0.88, 0.05))
		draw_circle(Vector2.ZERO, 96.0, Color(0.80, 0.97, 0.90, 0.055))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_sparkles(w: float, h: float) -> void:
	# Poeira mágica arcana flutuando na clareira.
	for sparkle: Dictionary in _sparkles:
		var phase: float = float(sparkle["phase"])
		var pos := Vector2(
			float(sparkle["x"]) * w + sin(_time * 0.7 + phase) * 14.0,
			float(sparkle["y"]) * h + cos(_time * 0.55 + phase * 1.7) * 18.0)
		var twinkle: float = pow(0.5 + 0.5 * sin(_time * 1.9 + phase), 2.0)
		draw_circle(pos, 5.0, Color(0.77, 0.45, 0.98, 0.10 * twinkle))
		draw_circle(pos, 1.9, Color(0.92, 0.78, 1.0, 0.75 * twinkle))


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
	var dark := Color(0.05, 0.03, 0.14, 0.26)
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
