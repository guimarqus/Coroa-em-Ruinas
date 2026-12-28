class_name ArenaStatic
extends Node2D
## Camada estática da arena (v4): pedestal de pedra pintada + linha da
## runa. Desenhada UMA vez (qualidade Baixa) em vez de reconstruir
## ~150 comandos a cada frame, como na v3. Na qualidade Alta, só o
## pulso da runa redesenha, a 15 Hz.

const TEX_STONE: Texture2D = preload("res://entities/pieces/art/pedra.png")
const OUTLINE: Color = Color(0.23, 0.13, 0.07)
const GOLD: Color = Color(0.957, 0.725, 0.259)

var center_x: float = 640.0
var base_top_y: float = 640.0
var base_width: float = 460.0
var goal_y: float = 280.0

var _time: float = 0.0
var _accum: float = 0.0
var _pulse: bool = false


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func setup(p_center_x: float, p_base_top_y: float, p_base_width: float,
		p_goal_y: float) -> void:
	center_x = p_center_x
	base_top_y = p_base_top_y
	base_width = p_base_width
	goal_y = p_goal_y
	_pulse = GameSettings.rich_effects()
	set_process(_pulse)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_accum += delta
	if _accum >= 1.0 / 15.0:
		_accum = 0.0
		queue_redraw()


func _draw() -> void:
	_draw_pedestal()
	_draw_goal()


func _draw_pedestal() -> void:
	var half: float = base_width * 0.5
	var top: float = base_top_y
	var left: float = center_x - half
	var right: float = center_x + half
	# Sombra de contato sobre a clareira.
	draw_set_transform(Vector2(center_x, top + 92.0), 0.0, Vector2(1.0, 0.15))
	draw_circle(Vector2.ZERO, half + 80.0, Color(0.03, 0.06, 0.05, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Corpo trapezoidal com a textura pintada de pedra (mesma das peças).
	var body := PackedVector2Array([
		Vector2(left - 34, top + 48), Vector2(left, top), Vector2(right, top),
		Vector2(right + 34, top + 48), Vector2(right - 40, top + 104),
		Vector2(left + 40, top + 104)])
	var uvs := PackedVector2Array()
	for point: Vector2 in body:
		# draw_polygon usa UV normalizado (0..1 = textura inteira).
		uvs.append(Vector2(
			(point.x - left + 34.0) / (base_width + 68.0) * 2.0,
			(point.y - top) / 104.0 * 0.62))
	var colors := PackedColorArray()
	colors.resize(body.size())
	colors.fill(Color(0.95, 0.97, 1.05))
	draw_polygon(body, colors, uvs, TEX_STONE)
	var outline: PackedVector2Array = body.duplicate()
	outline.append(body[0])
	draw_polyline(outline, OUTLINE, 5.0, true)
	# Laje superior clara (onde as peças assentam) + musgo nas bordas.
	draw_rect(Rect2(left - 10, top - 4, base_width + 20, 16),
		Color(0.62, 0.66, 0.78))
	draw_rect(Rect2(left - 10, top - 4, base_width + 20, 5),
		Color(0.82, 0.86, 0.95))
	draw_line(Vector2(left - 10, top + 12), Vector2(right + 10, top + 12),
		OUTLINE, 3.5, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i: int in 22:
		var mx: float = left + rng.randf_range(0.0, base_width)
		draw_circle(Vector2(mx, top + rng.randf_range(0.0, 8.0)),
			rng.randf_range(3.0, 6.0), Color(0.28, 0.58, 0.32, 0.9))
	# Runas arcanas na face do pedestal.
	for i: int in 5:
		var rune_pos := Vector2(center_x - 160.0 + float(i) * 80.0, top + 60.0)
		draw_colored_polygon(PackedVector2Array([
			rune_pos + Vector2(0, -11), rune_pos + Vector2(8, 0),
			rune_pos + Vector2(0, 11), rune_pos + Vector2(-8, 0)]),
			Color(0.77, 0.30, 0.94, 0.75))
		draw_circle(rune_pos, 2.6, GOLD)


func _draw_goal() -> void:
	var half: float = base_width * 0.5 + 60.0
	var pulse: float = 0.8 + 0.2 * sin(_time * 3.0) if _pulse else 0.9
	# Linha de objetivo: traços dourados com contorno quente.
	var x: float = center_x - half
	while x < center_x + half:
		var seg_end: float = minf(x + 27.0, center_x + half)
		draw_line(Vector2(x, goal_y), Vector2(seg_end, goal_y),
			Color(0.30, 0.18, 0.06, 0.65 * pulse), 11.0, true)
		draw_line(Vector2(x, goal_y), Vector2(seg_end, goal_y),
			Color(GOLD.r, GOLD.g, GOLD.b, 0.95 * pulse), 6.0, true)
		x += 44.0
	# Runa flutuante: losango dourado com gema arcana.
	var rune_pos := Vector2(center_x + half + 10.0,
		goal_y + (sin(_time * 2.2) * 6.0 if _pulse else 0.0))
	draw_circle(rune_pos, 38.0, Color(GOLD.r, GOLD.g, GOLD.b, 0.14 * pulse))
	draw_colored_polygon(PackedVector2Array([
		rune_pos + Vector2(0, -28), rune_pos + Vector2(20, 0),
		rune_pos + Vector2(0, 28), rune_pos + Vector2(-20, 0)]), GOLD)
	draw_colored_polygon(PackedVector2Array([
		rune_pos + Vector2(0, -15), rune_pos + Vector2(11, 0),
		rune_pos + Vector2(0, 15), rune_pos + Vector2(-11, 0)]),
		Color(0.77, 0.30, 0.94))
	draw_circle(rune_pos + Vector2(-3, -5), 3.0, Color(1, 1, 1, 0.9))
