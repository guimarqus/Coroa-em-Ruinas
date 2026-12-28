class_name PieceReplica
extends Node2D
## Réplica visual de uma peça no cliente: sem física local, só interpola
## em direção ao estado autoritativo do snapshot do servidor.

var piece_id: int = 0
var definition: PieceDefinition
var material_def: MaterialDefinition
var is_frozen: bool = false
var is_slippery: bool = false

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
	queue_redraw()


func set_target(pos: Vector2, rot: float, frozen: bool, slippery: bool) -> void:
	_target_position = pos
	_target_rotation = rot
	if frozen != is_frozen or slippery != is_slippery:
		is_frozen = frozen
		is_slippery = slippery
		queue_redraw()


func target_position() -> Vector2:
	return _target_position


func _process(delta: float) -> void:
	if not _has_target:
		return
	# Interpolação exponencial suave (~resposta rápida sem tremer).
	var weight: float = 1.0 - exp(-14.0 * delta)
	position = position.lerp(_target_position, weight)
	rotation = lerp_angle(rotation, _target_rotation, weight)
	if position.distance_squared_to(_target_position) < 0.01:
		position = _target_position


func _draw() -> void:
	if definition == null or material_def == null:
		return
	PiecePainter.draw_piece(self, definition.polygon, material_def,
		Transform2D.IDENTITY, 1.0, 0.0, is_frozen, is_slippery,
		0.0, piece_id * 7919)
