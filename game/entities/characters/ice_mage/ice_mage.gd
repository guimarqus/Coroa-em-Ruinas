class_name IceMage
extends Node2D
## Mago do Gelo — v4: sprite pintado original (gerado por IA a partir
## da folha de conceito aprovada; docs/ASSET_LICENSES.md), silhueta
## alta e fina, chapéu longo com cristal, óculos redondos e cachecol
## comprido. Origem nos pés. Idle/conjurar são só transformações do
## sprite (1 draw call), sem o redesenho procedural da v3.

const TEX_MAGE: Texture2D = preload(
	"res://entities/characters/art/mago_gelo.png")
const DISPLAY_HEIGHT: float = 254.0
## Ponta do feixe de gelo: cristal do chapéu/livro, em px locais.
const CAST_TIP_LOCAL: Vector2 = Vector2(12.0, -228.0)

var _sprite: Sprite2D
var _shadow: Polygon2D
var _time: float = 0.0
var _cast_flash: float = 0.0
var _base_scale: float = 1.0


func _ready() -> void:
	_base_scale = DISPLAY_HEIGHT / float(TEX_MAGE.get_height())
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
	_sprite.texture = TEX_MAGE
	_sprite.centered = true
	# Origem nos pés: sprite sobe a partir da posição do nó.
	_sprite.offset = Vector2(0, -float(TEX_MAGE.get_height()) * 0.5)
	_sprite.scale = Vector2.ONE * _base_scale
	add_child(_sprite)


func play_cast() -> void:
	_cast_flash = 1.0


func staff_tip() -> Vector2:
	return global_position + CAST_TIP_LOCAL * scale.x


func _process(delta: float) -> void:
	_time += delta
	_cast_flash = maxf(0.0, _cast_flash - delta * 1.7)
	# Flutuação/respiração suaves + inclinação teatral ao conjurar.
	# Só transformações: nenhum redesenho.
	var bob: float = sin(_time * 2.0) * 3.0 - _cast_flash * 5.0
	_sprite.position.y = bob
	_sprite.rotation = _cast_flash * 0.06
	var s: float = _base_scale * (1.0 + _cast_flash * 0.05)
	_sprite.scale = Vector2(s, s * (1.0 + sin(_time * 2.6) * 0.006))
	_shadow.scale = Vector2.ONE * (1.0 - _cast_flash * 0.15)
