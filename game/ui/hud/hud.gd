class_name Hud
extends CanvasLayer
## HUD mínimo do protótipo. Só emite intenções; quem decide estado é a simulação.

signal intent_requested(intent: int, value: float)

# Valores espelham ForestArena.Intent (evita dependência circular de tipos).
const INTENT_MOVE_BY: int = 1
const INTENT_ROTATE: int = 2
const INTENT_DROP: int = 3
const INTENT_FREEZE: int = 4
const INTENT_RESTART: int = 5

var _next_label: Label
var _objective_label: Label
var _stability_bar: ProgressBar
var _message_label: Label
var _freeze_button: Button
var _pieces_label: Label


func _ready() -> void:
	_next_label = _make_label(Vector2(18, 12), 24)
	_pieces_label = _make_label(Vector2(18, 46), 20)
	_objective_label = _make_label(Vector2(0, 10), 26)
	_objective_label.anchor_left = 0.5
	_objective_label.anchor_right = 0.5
	_objective_label.offset_left = -300
	_objective_label.offset_right = 300
	_objective_label.offset_top = 10
	_objective_label.offset_bottom = 46
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stability_bar = ProgressBar.new()
	_stability_bar.min_value = 0.0
	_stability_bar.max_value = 1.0
	_stability_bar.value = 0.0
	_stability_bar.show_percentage = false
	_stability_bar.anchor_left = 0.5
	_stability_bar.anchor_right = 0.5
	_stability_bar.offset_left = -160
	_stability_bar.offset_right = 160
	_stability_bar.offset_top = 50
	_stability_bar.offset_bottom = 66
	add_child(_stability_bar)
	_message_label = _make_label(Vector2(0, 0), 40)
	_message_label.anchor_left = 0.5
	_message_label.anchor_right = 0.5
	_message_label.anchor_top = 0.5
	_message_label.anchor_bottom = 0.5
	_message_label.offset_left = -420
	_message_label.offset_right = 420
	_message_label.offset_top = -210
	_message_label.offset_bottom = -100
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_message_label.add_theme_constant_override("shadow_offset_x", 2)
	_message_label.add_theme_constant_override("shadow_offset_y", 2)

	var restart := _make_button("↻ Reiniciar", Control.PRESET_TOP_RIGHT, Vector2(-196, 12), Vector2(178, 56))
	restart.pressed.connect(func() -> void: intent_requested.emit(INTENT_RESTART, 0.0))

	var left := _make_button("◀", Control.PRESET_BOTTOM_LEFT, Vector2(18, -92), Vector2(84, 76))
	left.pressed.connect(func() -> void: intent_requested.emit(INTENT_MOVE_BY, -42.0))
	var right := _make_button("▶", Control.PRESET_BOTTOM_LEFT, Vector2(114, -92), Vector2(84, 76))
	right.pressed.connect(func() -> void: intent_requested.emit(INTENT_MOVE_BY, 42.0))
	var rotate := _make_button("⟳ Girar", Control.PRESET_BOTTOM_LEFT, Vector2(210, -92), Vector2(130, 76))
	rotate.pressed.connect(func() -> void: intent_requested.emit(INTENT_ROTATE, 1.0))

	_freeze_button = _make_button("❄ Congelar", Control.PRESET_BOTTOM_RIGHT, Vector2(-372, -92), Vector2(178, 76))
	_freeze_button.pressed.connect(func() -> void: intent_requested.emit(INTENT_FREEZE, 0.0))
	var drop := _make_button("⬇ SOLTAR", Control.PRESET_BOTTOM_RIGHT, Vector2(-182, -92), Vector2(164, 76))
	drop.pressed.connect(func() -> void: intent_requested.emit(INTENT_DROP, 0.0))


func update_state(state: Dictionary) -> void:
	_next_label.text = "Próxima: %s" % str(state.get("next_piece", "—"))
	_pieces_label.text = "Peças: %d restantes · perdidas: %d/%d" % [
		int(state.get("pieces_left", 0)), int(state.get("lost", 0)), int(state.get("lost_limit", 4))]
	_objective_label.text = str(state.get("objective", ""))
	_stability_bar.value = float(state.get("stability_ratio", 0.0))
	_message_label.text = str(state.get("message", ""))
	var cooldown: float = float(state.get("freeze_cooldown", 0.0))
	if cooldown > 0.0:
		_freeze_button.text = "❄ %.0f s" % ceilf(cooldown)
		_freeze_button.disabled = true
	else:
		_freeze_button.text = "❄ Congelar"
		_freeze_button.disabled = not bool(state.get("can_freeze", false))


func _make_label(pos: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.98, 0.94, 0.85))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(label)
	return label


func _make_button(text: String, preset: Control.LayoutPreset, pos: Vector2, size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.set_anchors_preset(preset)
	button.position = pos
	button.size = size
	button.add_theme_font_size_override("font_size", 24)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.35, 0.22, 0.12, 0.92)
	style.border_color = Color(0.96, 0.73, 0.25)
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	button.add_theme_stylebox_override("normal", style)
	var hover: StyleBoxFlat = style.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.48, 0.31, 0.16, 0.95)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	var disabled: StyleBoxFlat = style.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.25, 0.22, 0.28, 0.85)
	button.add_theme_stylebox_override("disabled", disabled)
	add_child(button)
	return button
