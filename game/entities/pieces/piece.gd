class_name Piece
extends RigidBody2D
## Peça física solta. Desenho placeholder original por formas; estado por instância aqui.

signal first_contact(piece: Piece)
signal impacted(piece: Piece, strength: float)

var definition: PieceDefinition
var material_def: MaterialDefinition
var is_frozen: bool = false
var is_lost: bool = false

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
	var fill: Color = material_def.fill_color.lerp(Color.WHITE, _flash * 0.45)
	draw_colored_polygon(definition.polygon, fill)
	var outline: PackedVector2Array = definition.polygon.duplicate()
	outline.append(definition.polygon[0])
	draw_polyline(outline, material_def.edge_color, 5.0, true)
	_draw_details()
	if is_frozen or _slippery_timer > 0.0:
		draw_colored_polygon(definition.polygon, Color(0.62, 0.91, 1.0, 0.45))
		draw_polyline(outline, Color(0.85, 0.97, 1.0), 3.0, true)
		_draw_snowflake(Vector2.ZERO, 17.0)


func _draw_details() -> void:
	var size: Vector2 = definition.bounds_size()
	if definition.id == &"ele" or definition.id == &"triangulo":
		draw_circle(Vector2.ZERO, 6.0, material_def.detail_color)
		draw_circle(Vector2(-size.x * 0.22, size.y * 0.22), 4.0, material_def.detail_color)
		return
	if material_def.id == &"madeira":
		for i: int in 3:
			var y: float = -size.y * 0.28 + float(i) * size.y * 0.28
			var half: float = size.x * 0.38
			draw_line(Vector2(-half, y), Vector2(half, y + 3.0), material_def.detail_color, 3.0, true)
		draw_circle(Vector2(-size.x * 0.36, 0.0), 4.0, material_def.edge_color)
		draw_circle(Vector2(size.x * 0.36, 0.0), 4.0, material_def.edge_color)
	else:
		draw_polyline(PackedVector2Array([
			Vector2(-size.x * 0.3, -size.y * 0.3), Vector2(-size.x * 0.08, -size.y * 0.05),
			Vector2(-size.x * 0.22, size.y * 0.22)]), material_def.edge_color, 3.0, true)
		draw_polyline(PackedVector2Array([
			Vector2(size.x * 0.28, -size.y * 0.32), Vector2(size.x * 0.12, 0.0),
			Vector2(size.x * 0.3, size.y * 0.3)]), material_def.edge_color, 3.0, true)
		draw_circle(Vector2(size.x * 0.24, -size.y * 0.3), 7.0, material_def.detail_color)
		draw_circle(Vector2(-size.x * 0.3, size.y * 0.28), 5.0, material_def.detail_color)


func _draw_snowflake(center: Vector2, radius: float) -> void:
	for i: int in 6:
		var dir: Vector2 = Vector2.RIGHT.rotated(TAU * float(i) / 6.0)
		draw_line(center - dir * radius, center + dir * radius, Color.WHITE, 3.0, true)
	draw_circle(center, 4.0, Color.WHITE)
