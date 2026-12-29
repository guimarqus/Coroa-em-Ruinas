class_name ArenaGhostView
extends Node2D
## Fantasma da peça ativa (extraído da ForestArena no P1-3): visual em
## cache + guia + sombra, só transformações a cada sincronização —
## nada de redesenho por frame. Lê o estado do fantasma da simulação
## (solo/servidor) ou do espelho do snapshot (cliente).

var _visual: PieceVisual
var _guide: Line2D
var _shadow: Polygon2D
var _visual_key: String = ""


func _ready() -> void:
	_shadow = Polygon2D.new()
	var shadow_points := PackedVector2Array()
	for i: int in 20:
		var angle: float = TAU * float(i) / 20.0
		shadow_points.append(Vector2(cos(angle), sin(angle)))
	_shadow.polygon = shadow_points
	_shadow.color = Color(0.03, 0.05, 0.10, 0.35)
	_shadow.z_index = 3
	_shadow.visible = false
	add_child(_shadow)
	_guide = Line2D.new()
	_guide.width = 3.0
	_guide.default_color = Color(0.85, 0.95, 1.0, 0.40)
	_guide.z_index = 3
	_guide.visible = false
	add_child(_guide)
	_visual = PieceVisual.new()
	_visual.modulate = Color(1, 1, 1, 0.85)
	_visual.z_index = 4
	_visual.visible = false
	add_child(_visual)


## Fantasma como nó visual em cache: só atualiza transformações.


func sync(sim: ArenaSimulation) -> void:
	var show: bool = sim.has_ghost and sim.phase == ArenaSimulation.Phase.PLAYING
	_visual.visible = show
	_guide.visible = show
	_shadow.visible = show
	if not show:
		return
	var key: String = "%s:%s" % [sim.ghost_def.id, sim.ghost_material.id]
	if key != _visual_key:
		_visual_key = key
		_visual.setup(sim.ghost_def, sim.ghost_material)
	_visual.position = sim.ghost_pos
	_visual.rotation = sim.ghost_rotation
	_guide.points = PackedVector2Array([
		sim.ghost_pos + Vector2(0, 38), Vector2(sim.ghost_pos.x, sim.base_top_y - 4)])
	var ratio: float = clampf((sim.base_top_y - sim.ghost_pos.y) / 560.0, 0.0, 1.0)
	var bounds: Vector2 = sim.ghost_def.bounds_size()
	_shadow.position = Vector2(sim.ghost_pos.x, sim.base_top_y + 10.0)
	_shadow.scale = Vector2(
		bounds.x * (0.34 - ratio * 0.12), 9.0 - ratio * 3.0)
	_shadow.color.a = 0.38 - ratio * 0.18
