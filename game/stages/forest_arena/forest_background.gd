class_name ForestBackground
extends Node2D
## Floresta dos Cogumelos Rebeldes — v4: UMA imagem pintada assada
## (1280x720, arte original gerada por IA a partir do conceito dos
## magos; docs/ASSET_LICENSES.md), desenhada como um único sprite.
## Substitui as 3 camadas 1440x810 da v3 redesenhadas a cada frame
## com névoa/vaga-lumes/vinheta procedurais — principal custo de
## overdraw e de comandos de desenho no iPhone XR/Safari.
## Vaga-lumes animados só na qualidade Alta, redesenhados a 12 Hz.

const TEX_BACKGROUND: Texture2D = preload(
	"res://stages/forest_arena/art/fundo_floresta.png")

var view_size: Vector2 = Vector2(1280, 720):
	set(value):
		view_size = value
		_fit()

## Compatibilidade com a arena (parallax removido na v4: fundo assado).
var parallax_offset: float = 0.0

var _sprite: Sprite2D
var _fireflies: Fireflies


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = TEX_BACKGROUND
	_sprite.centered = false
	add_child(_sprite)
	if GameSettings.rich_effects():
		_fireflies = Fireflies.new()
		_fireflies.view_size = view_size
		add_child(_fireflies)
	_fit()
	get_viewport().size_changed.connect(_on_viewport_resized)


func _on_viewport_resized() -> void:
	view_size = get_viewport_rect().size


## Cobre a vista (crop central), ancorado embaixo para o chão
## acompanhar a base da arena em qualquer proporção (16:9, 19,5:9).
func _fit() -> void:
	if _sprite == null:
		return
	var tex_size: Vector2 = TEX_BACKGROUND.get_size()
	var scale_factor: float = maxf(view_size.x / tex_size.x,
		view_size.y / tex_size.y)
	_sprite.scale = Vector2.ONE * scale_factor
	_sprite.position = Vector2((view_size.x - tex_size.x * scale_factor) * 0.5,
		view_size.y - tex_size.y * scale_factor)
	if _fireflies != null:
		_fireflies.view_size = view_size
