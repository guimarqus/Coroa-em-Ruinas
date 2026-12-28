class_name FpsCounter
extends CanvasLayer
## Contador de FPS discreto (canto inferior esquerdo), atualiza 2x/s.
## Ligável nas configurações do menu ou com F3 — serve para o usuário
## relatar o desempenho real no iPhone XR/Safari.

var _label: Label
var _accum: float = 0.0


func _ready() -> void:
	layer = 10
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_label.position = Vector2(10, -34)
	_label.add_theme_font_size_override("font_size", 17)
	_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_label)
	refresh_visibility()


func refresh_visibility() -> void:
	GameSettings.load_settings()
	visible = GameSettings.show_fps
	set_process(visible)


func _process(delta: float) -> void:
	_accum += delta
	if _accum < 0.5:
		return
	_accum = 0.0
	_label.text = "FPS %d · qualidade %s" % [
		Engine.get_frames_per_second(), GameSettings.quality_label()]
