class_name PieceReplica
extends Node2D
## Réplica visual de uma peça no cliente: sem física local, só interpola
## em direção ao estado autoritativo do snapshot do servidor.
## Visual em cache (PieceVisual, v4); _process só roda enquanto a
## réplica ainda está se movendo para o alvo.

var piece_id: int = 0
var definition: PieceDefinition
var material_def: MaterialDefinition
var is_frozen: bool = false
var is_slippery: bool = false
var is_rooted: bool = false

var _visual: PieceVisual
var _target_position: Vector2 = Vector2.ZERO
var _target_rotation: float = 0.0
var _has_target: bool = false


func setup(p_id: int, p_definition: PieceDefinition,
		p_material: MaterialDefinition, pos: Vector2, rot: float) -> void:
	piece_id = p_id
	definition = p_definition
	material_def = p_material
	position = pos
	rotation = rot
	_target_position = pos
	_target_rotation = rot
	_has_target = true
	_visual = PieceVisual.new()
	_visual.setup(p_definition, p_material)
	add_child(_visual)


func set_target(pos: Vector2, rot: float, frozen: bool, slippery: bool,
		rooted: bool = false) -> void:
	_target_position = pos
	_target_rotation = rot
	if frozen != is_frozen or slippery != is_slippery:
		is_frozen = frozen
		is_slippery = slippery
		if _visual != null:
			_visual.set_frozen(frozen, slippery and not frozen)
	if rooted != is_rooted:
		is_rooted = rooted
		if _visual != null:
			_visual.set_rooted(rooted)
	set_process(true)


func target_position() -> Vector2:
	return _target_position


func _process(delta: float) -> void:
	if not _has_target:
		set_process(false)
		return
	# Interpolação exponencial suave (~resposta rápida sem tremer).
	var weight: float = 1.0 - exp(-14.0 * delta)
	position = position.lerp(_target_position, weight)
	rotation = lerp_angle(rotation, _target_rotation, weight)
	if position.distance_squared_to(_target_position) < 0.01 \
			and absf(angle_difference(rotation, _target_rotation)) < 0.001:
		position = _target_position
		rotation = _target_rotation
		set_process(false)
