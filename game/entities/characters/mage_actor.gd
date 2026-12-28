class_name MageActor
extends Node2D
## Mago em cena (v4): sprite pintado original do mago selecionado
## (docs/ASSET_LICENSES.md). Origem nos pés. Idle/conjurar são só
## transformações do sprite (1 draw call) — nada de redesenho por frame.
## Generaliza o IceMage da Etapa A para os 4 magos jogáveis.

var definition: MageDefinition

var _sprite: Sprite2D
var _shadow: Polygon2D
var _time: float = 0.0
var _cast_flash: float = 0.0
var _base_scale: float = 1.0


func setup(p_definition: MageDefinition) -> void:
	definition = p_definition
	if is_inside_tree():
		_build()


func _ready() -> void:
	if definition == null:
		definition = MageCatalog.get_mage("gelo")
	_build()


func _build() -> void:
	for child: Node in get_children():
		child.queue_free()
	var texture: Texture2D = load(definition.texture_path)
	_base_scale = definition.display_height / float(texture.get_height())
	_shadow = Polygon2D.new()
	var points := PackedVector2Array()
	for i: int in 20:
		var angle: float = TAU * float(i) / 20.0
		points.append(Vector2(cos(angle) * 42.0, sin(angle) * 9.0))
	_shadow.polygon = points
	_shadow.color = Color(0.03, 0.06, 0.08, 0.42)
	_shadow.position = Vector2(2, 4)
	add_child(_shadow)
	_sprite = Sprite2D.new()
	_sprite.texture = texture
	_sprite.centered = true
	# Origem nos pés: sprite sobe a partir da posição do nó.
	_sprite.offset = Vector2(0, -float(texture.get_height()) * 0.5)
	_sprite.scale = Vector2.ONE * _base_scale
	add_child(_sprite)


func play_cast() -> void:
	_cast_flash = 1.0


func staff_tip() -> Vector2:
	var tip: Vector2 = definition.cast_tip if definition != null \
		else Vector2(12, -228)
	return global_position + Vector2(tip.x * scale.x, tip.y * scale.y)


func _process(delta: float) -> void:
	if _sprite == null:
		return
	_time += delta
	_cast_flash = maxf(0.0, _cast_flash - delta * 1.7)
	# Flutuação/respiração suaves + inclinação teatral ao conjurar.
	# Só transformações; "reduzir efeitos" amortece o movimento.
	var motion: float = 0.25 if GameSettings.reduce_effects else 1.0
	var bob: float = (sin(_time * 2.0) * 3.0 - _cast_flash * 5.0) * motion
	_sprite.position.y = bob
	_sprite.rotation = _cast_flash * 0.06 * motion
	var s: float = _base_scale * (1.0 + _cast_flash * 0.05 * motion)
	_sprite.scale = Vector2(s,
		s * (1.0 + sin(_time * 2.6) * 0.006 * motion))
	_shadow.scale = Vector2.ONE * (1.0 - _cast_flash * 0.15 * motion)
