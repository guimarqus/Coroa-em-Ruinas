class_name Piece
extends RigidBody2D
## Peça física solta. Visual em cache via PieceVisual (v4); estado por instância aqui.

signal first_contact(piece: Piece)
signal impacted(piece: Piece, strength: float)

var definition: PieceDefinition
var material_def: MaterialDefinition
var is_frozen: bool = false
var is_rooted: bool = false
var is_lost: bool = false
var net_id: int = 0  # id autoritativo do servidor (Fase 2)

var _has_contacted: bool = false
var _flash: float = 0.0
var _slippery_timer: float = 0.0
var _normal_friction: float = 0.8
var _visual: PieceVisual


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
	max_contacts_reported = 4
	var shape := CollisionPolygon2D.new()
	shape.polygon = p_definition.polygon
	add_child(shape)
	_visual = PieceVisual.new()
	_visual.setup(p_definition, p_material)
	add_child(_visual)
	body_entered.connect(_on_body_entered)


## Já tocou base/peça: só então conta p/ altura da estrutura (peça
## caindo do spawn não é altura construída nem libera puzzle).
func has_contacted() -> bool:
	return _has_contacted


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
	if _visual != null:
		_visual.set_frozen(true)


func release_freeze(ability: FreezeAbilityDefinition) -> void:
	is_frozen = false
	freeze = false
	_slippery_timer = ability.slippery_after_seconds
	if _visual != null:
		_visual.set_frozen(false, true)


func is_slippery() -> bool:
	return is_frozen or _slippery_timer > 0.0


## Raízes da Natureza: junta física é da arena; aqui fica o estado,
## o visual e a contrapartida (amortecimento alto = assenta devagar).
func set_rooted(rooted: bool) -> void:
	is_rooted = rooted
	linear_damp = 1.2 if rooted else 0.05
	angular_damp = 1.6 if rooted else 0.15
	if _visual != null:
		_visual.set_rooted(rooted)


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 4.0)
		if _visual != null:
			var b: float = 1.0 + _flash * 0.55
			_visual.modulate = Color(b, b, b)
	if _slippery_timer > 0.0 and not is_frozen:
		_slippery_timer -= delta
		if _slippery_timer <= 0.0:
			_set_friction(_normal_friction)
			if _visual != null:
				_visual.set_frozen(false, false)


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
		impacted.emit(self, strength)


