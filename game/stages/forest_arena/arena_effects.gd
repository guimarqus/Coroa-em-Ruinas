class_name ArenaEffects
extends Node2D
## Efeitos transitórios da arena (extraídos da ForestArena no P1-3):
## feixe de magia, explosão do Fogo e poeira de impacto. Só desenha
## enquanto um efeito está ativo (queue_redraw nos timers, como antes);
## fundo, pedestal, runa, peças, fantasma e mago são nós em cache —
## nada de redesenho por frame. z_index -1 mantém a ordem de desenho
## antiga: sobre fundo/pedestal, sob peças/fantasma/mago/HUD.

var cast_from: Vector2 = Vector2.ZERO
var mage_actor: MageActor
var use_mage_tip: bool = false

var _color: Color = Color(0.45, 0.80, 0.98)
var _target: Vector2 = Vector2.ZERO
var _beam_timer: float = 0.0
var _blast_timer: float = 0.0
var _blast_pos: Vector2 = Vector2.ZERO
var _impacts: Array[Dictionary] = []


func play_cast(color: Color, target: Vector2, is_fire: bool) -> void:
	_color = color
	_target = target
	_beam_timer = 0.6
	if is_fire:
		_blast_pos = target
		_blast_timer = 0.55


func add_impact(pos: Vector2, strength: float) -> void:
	_impacts.append({"pos": pos, "age": 0.0, "strength": strength})


func reset() -> void:
	_blast_timer = 0.0
	_beam_timer = 0.0


func update(delta: float) -> void:
	if _beam_timer > 0.0:
		_beam_timer = maxf(0.0, _beam_timer - delta)
		queue_redraw()
	if _blast_timer > 0.0:
		_blast_timer = maxf(0.0, _blast_timer - delta)
		queue_redraw()
	if not _impacts.is_empty():
		for impact: Dictionary in _impacts:
			impact["age"] = float(impact["age"]) + delta
		_impacts = _impacts.filter(
			func(i: Dictionary) -> bool: return float(i["age"]) < 0.45)
		queue_redraw()


func _draw() -> void:
	# Só efeitos transitórios. Fundo, pedestal, runa, peças, fantasma e
	# mago são nós em cache (v4) — nada de redesenho por frame.
	if _beam_timer > 0.0:
		_draw_cast_beam()
	if _blast_timer > 0.0:
		_draw_blast()
	for impact: Dictionary in _impacts:
		_draw_impact(impact)


func _draw_cast_beam() -> void:
	var alpha: float = clampf(_beam_timer / 0.6, 0.0, 1.0)
	var from: Vector2 = cast_from
	if use_mage_tip and mage_actor != null:
		from = mage_actor.staff_tip()
	var to: Vector2 = _target
	var beam: Color = _color
	if not GameSettings.reduce_effects:
		draw_line(from, to, Color(beam, alpha * 0.22), 15.0, true)
		draw_line(from, to, Color(beam.lightened(0.25), alpha * 0.55), 8.0, true)
	draw_line(from, to, Color(beam.lightened(0.65), alpha * 0.95), 3.2, true)
	if not GameSettings.reduce_effects:
		var burst: float = 1.0 - alpha
		draw_circle(to, 26.0 * alpha + 10.0, Color(beam, alpha * 0.35))
		draw_arc(to, 16.0 + burst * 52.0, 0.0, TAU, 32,
			Color(beam.lightened(0.6), alpha * 0.85), 4.0, true)


func _draw_blast() -> void:
	var t: float = 1.0 - clampf(_blast_timer / 0.55, 0.0, 1.0)
	var fade: float = 1.0 - t
	var radius: float = 30.0 + t * 165.0
	draw_circle(_blast_pos, radius * 0.55,
		Color(1.0, 0.55, 0.18, 0.30 * fade))
	draw_arc(_blast_pos, radius, 0.0, TAU, 40,
		Color(1.0, 0.72, 0.25, 0.85 * fade), 6.0, true)
	if GameSettings.rich_effects():
		var rng := RandomNumberGenerator.new()
		rng.seed = 99
		for i: int in 10:
			var ang: float = rng.randf_range(0.0, TAU)
			var dist: float = radius * rng.randf_range(0.5, 1.05)
			draw_circle(_blast_pos + Vector2(cos(ang), sin(ang)) * dist,
				rng.randf_range(4.0, 10.0) * fade + 2.0,
				Color(1.0, 0.62, 0.20, 0.55 * fade))


func _draw_impact(impact: Dictionary) -> void:
	var age: float = float(impact["age"])
	var pos: Vector2 = impact["pos"]
	var strength: float = clampf(float(impact["strength"]) / 420.0, 0.35, 1.4)
	var t: float = age / 0.45
	var fade: float = 1.0 - t
	if GameSettings.rich_effects():
		var rng := RandomNumberGenerator.new()
		rng.seed = int(pos.x * 3.0 + pos.y)
		for i: int in 6:
			var ang: float = rng.randf_range(PI * 0.95, PI * 2.05)
			var dist: float = (14.0 + t * 56.0 * strength) * rng.randf_range(0.55, 1.15)
			var puff: Vector2 = pos + Vector2(cos(ang) * dist, sin(ang) * dist * 0.45) \
				+ Vector2(0, -t * 14.0)
			draw_circle(puff, (5.0 + t * 10.0) * strength,
				Color(0.88, 0.84, 0.78, 0.28 * fade))
	if not GameSettings.reduce_effects:
		draw_arc(pos, (18.0 + t * 110.0) * strength, 0.0, TAU, 32,
			Color(1, 1, 1, 0.50 * fade), 3.5, true)
