class_name Piece
extends RigidBody2D
## Peça física solta. Pintura procedural via PiecePainter; estado por instância aqui.

signal first_contact(piece: Piece)
signal impacted(piece: Piece, strength: float)

var definition: PieceDefinition
var material_def: MaterialDefinition
var is_frozen: bool = false
var is_lost: bool = false
var net_id: int = 0  # id autoritativo do servidor (Fase 2)

var _has_contacted: bool = false
var _flash: float = 0.0
var _slippery_timer: float = 0.0
var _normal_friction: float = 0.8


func setup(p_definition: PieceDefinition, p_material: MaterialDefinition) -> void:
	definition = p_definition
	material_def = p_material
	_normal_friction = p_material.friction
	mass = maxf(0.2, p_definition.area_px2() / 10000.0 * p_material.density)
	var phys := PhysicsMaterial.new()
	phys.friction = p_material.friction
	phys.bounce = p_material.bounce
	physics_material_override = phys
	linear_damp = 0.05
	angular_damp = 0.15
	can_sleep = true
	contact_monitor = true
	max_contacts_reported = 6
	var shape := CollisionPolygon2D.new()
	shape.polygon = p_definition.polygon
	add_child(shape)
	body_entered.connect(_on_body_entered)


func top_y() -> float:
	var result: float = INF
	for p: Vector2 in definition.polygon:
		result = minf(result, (global_transform * p).y)
	return result


func apply_freeze(ability: FreezeAbilityDefinition) -> void:
	is_frozen = true
	freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	freeze = true
	_set_friction(ability.frozen_friction)
	queue_redraw()


func release_freeze(ability: FreezeAbilityDefinition) -> void:
	is_frozen = false
	freeze = false
	_slippery_timer = ability.slippery_after_seconds
	queue_redraw()


func is_slippery() -> bool:
	return is_frozen or _slippery_timer > 0.0


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 4.0)
		queue_redraw()
	if _slippery_timer > 0.0 and not is_frozen:
		_slippery_timer -= delta
		if _slippery_timer <= 0.0:
			_set_friction(_normal_friction)
			queue_redraw()


func _set_friction(value: float) -> void:
	if physics_material_override != null:
		physics_material_override.friction = value


func _on_body_entered(_body: Node) -> void:
	var strength: float = linear_velocity.length()
	if not _has_contacted:
		_has_contacted = true
		first_contact.emit(self)
	if strength > 90.0:
		_flash = 1.0
		queue_redraw()
		impacted.emit(self, strength)


func _draw() -> void:
	if definition == null or material_def == null:
		return
	PiecePainter.draw_piece(self, definition.polygon, material_def,
		Transform2D.IDENTITY, 1.0, _flash, is_frozen, _slippery_timer > 0.0,
		0.0, int(get_instance_id() % 100000))
