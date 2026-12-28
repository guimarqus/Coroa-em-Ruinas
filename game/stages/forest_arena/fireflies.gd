class_name Fireflies
extends Node2D
## Vaga-lumes ambientes — só na qualidade Alta (padrão é Baixa,
## pensado para o iPhone XR). Redesenha a 12 Hz, não a cada frame:
## 14 vaga-lumes x 2 círculos = 28 comandos, 12 vezes por segundo.

var view_size: Vector2 = Vector2(1280, 720)

var _time: float = 0.0
var _accum: float = 0.0
var _flies: Array[Dictionary] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261228
	for i: int in 14:
		_flies.append({
			"x": rng.randf_range(0.0, 1.0), "y": rng.randf_range(0.42, 0.84),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.5, 1.1)})


func _process(delta: float) -> void:
	_time += delta
	_accum += delta
	if _accum >= 1.0 / 12.0:
		_accum = 0.0
		queue_redraw()


func _draw() -> void:
	for fly: Dictionary in _flies:
		var phase: float = float(fly["phase"])
		var pos := Vector2(
			fmod(float(fly["x"]) * view_size.x
				+ _time * 11.0 * float(fly["speed"]), view_size.x + 30.0) - 15.0,
			float(fly["y"]) * view_size.y + sin(_time * 1.5 + phase) * 26.0)
		var glow: float = 0.35 + 0.65 * pow(
			0.5 + 0.5 * sin(_time * 2.3 + phase), 2.0)
		draw_circle(pos, 7.0, Color(1.0, 0.90, 0.42, 0.14 * glow))
		draw_circle(pos, 2.4, Color(1.0, 0.97, 0.72, 0.95 * glow))
