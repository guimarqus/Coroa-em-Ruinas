class_name Hud
extends CanvasLayer
## HUD do protótipo: painéis de pergaminho/madeira sem sobreposição e sem
## cobrir a arena. Só emite intenções; quem decide estado é a simulação.
## v4: update_state só toca nos controles quando o valor muda (antes o
## texto de todos os rótulos era reatribuído a cada frame).

signal intent_requested(intent: int, value: float)

# Valores espelham ForestArena.Intent (evita dependência circular de tipos).
const INTENT_MOVE_BY: int = 1
const INTENT_ROTATE: int = 2
const INTENT_DROP: int = 3
const INTENT_FREEZE: int = 4
const INTENT_RESTART: int = 5
const INTENT_MENU: int = 6

var _next_label: Label
var _objective_label: Label
var _stability_bar: ProgressBar
var _message_panel: PanelContainer
var _message_label: Label
var _freeze_button: Button
var _pieces_label: Label
var _net_panel: PanelContainer
var _net_label: Label
var _control_buttons: Array[Button] = []
var _cache: Dictionary = {}
var _fps_counter: FpsCounter


func _ready() -> void:
	# Painel esquerdo: próxima peça + contagem (largura fixa, sem invadir o centro).
	var left_panel := _make_panel(Vector2(14, 12), Vector2(352, 84))
	var left_box := VBoxContainer.new()
	left_box.add_theme_constant_override("separation", 2)
	left_panel.add_child(left_box)
	_next_label = _make_label(20)
	left_box.add_child(_next_label)
	_pieces_label = _make_label(17, MedievalUI.INK.lightened(0.18))
	left_box.add_child(_pieces_label)

	# Painel central: objetivo + barra de estabilidade estilizada.
	var center_panel := PanelContainer.new()
	center_panel.add_theme_stylebox_override("panel", MedievalUI.parchment_panel())
	center_panel.anchor_left = 0.5
	center_panel.anchor_right = 0.5
	center_panel.offset_left = -262
	center_panel.offset_right = 262
	center_panel.offset_top = 12
	center_panel.offset_bottom = 96
	add_child(center_panel)
	var center_box := VBoxContainer.new()
	center_box.add_theme_constant_override("separation", 6)
	center_panel.add_child(center_box)
	_objective_label = _make_label(21)
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_box.add_child(_objective_label)
	_stability_bar = ProgressBar.new()
	_stability_bar.min_value = 0.0
	_stability_bar.max_value = 1.0
	_stability_bar.value = 0.0
	_stability_bar.show_percentage = false
	_stability_bar.custom_minimum_size = Vector2(0, 18)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.30, 0.19, 0.10)
	bar_bg.border_color = MedievalUI.WOOD
	bar_bg.set_border_width_all(2)
	bar_bg.set_corner_radius_all(9)
	_stability_bar.add_theme_stylebox_override("background", bar_bg)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.49, 0.85, 0.34)
	bar_fill.border_color = Color(0.96, 0.73, 0.25)
	bar_fill.set_border_width_all(2)
	bar_fill.set_corner_radius_all(9)
	_stability_bar.add_theme_stylebox_override("fill", bar_fill)
	center_box.add_child(_stability_bar)

	# Mensagem de vitória/derrota em painel de pergaminho (oculto sem texto).
	_message_panel = PanelContainer.new()
	_message_panel.add_theme_stylebox_override("panel", MedievalUI.parchment_panel(0.98))
	_message_panel.anchor_left = 0.5
	_message_panel.anchor_right = 0.5
	_message_panel.anchor_top = 0.5
	_message_panel.anchor_bottom = 0.5
	_message_panel.offset_left = -360
	_message_panel.offset_right = 360
	_message_panel.offset_top = -250
	_message_panel.offset_bottom = -128
	_message_panel.visible = false
	add_child(_message_panel)
	_message_label = _make_label(34)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message_panel.add_child(_message_label)

	var restart := _make_button("↻ Reiniciar", Control.PRESET_TOP_RIGHT,
		Vector2(-196, 12), Vector2(182, 58), MedievalUI.WOOD)
	restart.pressed.connect(func() -> void: intent_requested.emit(INTENT_RESTART, 0.0))
	var menu := _make_button("⌂ Menu", Control.PRESET_TOP_RIGHT,
		Vector2(-196, 78), Vector2(182, 52), MedievalUI.WOOD)
	menu.pressed.connect(func() -> void: intent_requested.emit(INTENT_MENU, 0.0))

	# Indicador multiplayer (sala/jogadores/vez/RTT), oculto no solo.
	_net_panel = PanelContainer.new()
	_net_panel.add_theme_stylebox_override("panel", MedievalUI.parchment_panel(0.94))
	_net_panel.anchor_left = 0.5
	_net_panel.anchor_right = 0.5
	_net_panel.anchor_top = 1.0
	_net_panel.anchor_bottom = 1.0
	_net_panel.offset_left = -262
	_net_panel.offset_right = 262
	_net_panel.offset_top = -64
	_net_panel.offset_bottom = -12
	_net_panel.visible = false
	add_child(_net_panel)
	_net_label = _make_label(18)
	_net_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_net_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_net_panel.add_child(_net_label)

	var left := _make_button("◀", Control.PRESET_BOTTOM_LEFT, Vector2(16, -94),
		Vector2(86, 78), MedievalUI.WOOD)
	left.pressed.connect(func() -> void: intent_requested.emit(INTENT_MOVE_BY, -42.0))
	var right := _make_button("▶", Control.PRESET_BOTTOM_LEFT, Vector2(114, -94),
		Vector2(86, 78), MedievalUI.WOOD)
	right.pressed.connect(func() -> void: intent_requested.emit(INTENT_MOVE_BY, 42.0))
	var rotate := _make_button("⟳ Girar", Control.PRESET_BOTTOM_LEFT, Vector2(212, -94),
		Vector2(134, 78), MedievalUI.WOOD)
	rotate.pressed.connect(func() -> void: intent_requested.emit(INTENT_ROTATE, 1.0))

	_freeze_button = _make_button("❄ Congelar", Control.PRESET_BOTTOM_RIGHT,
		Vector2(-378, -94), Vector2(184, 78), MedievalUI.ICE)
	_freeze_button.pressed.connect(func() -> void: intent_requested.emit(INTENT_FREEZE, 0.0))
	var drop := _make_button("⬇ SOLTAR", Control.PRESET_BOTTOM_RIGHT,
		Vector2(-182, -94), Vector2(166, 78), MedievalUI.NATURE)
	drop.pressed.connect(func() -> void: intent_requested.emit(INTENT_DROP, 0.0))
	_control_buttons = [left, right, rotate, drop]
	_fps_counter = FpsCounter.new()
	add_child(_fps_counter)


func update_state(state: Dictionary) -> void:
	_set_label(_next_label, "next", "Próxima: %s" % str(state.get("next_piece", "—")))
	_set_label(_pieces_label, "pieces", "Peças: %d restantes · perdidas: %d/%d" % [
		int(state.get("pieces_left", 0)), int(state.get("lost", 0)), int(state.get("lost_limit", 4))])
	_set_label(_objective_label, "objective", str(state.get("objective", "")))
	var stability: float = snappedf(float(state.get("stability_ratio", 0.0)), 0.02)
	if _cache.get("stability", -1.0) != stability:
		_cache["stability"] = stability
		_stability_bar.value = stability
	var message: String = str(state.get("message", ""))
	if _cache.get("message", null) != message:
		_cache["message"] = message
		_message_label.text = message
		_message_panel.visible = not message.is_empty()
	var cooldown: float = float(state.get("freeze_cooldown", 0.0))
	var freeze_text: String = "❄ %.0f s" % ceilf(cooldown) if cooldown > 0.0 else "❄ Congelar"
	var freeze_disabled: bool = cooldown > 0.0 or not bool(state.get("can_freeze", false))
	if _cache.get("freeze_text", "") != freeze_text:
		_cache["freeze_text"] = freeze_text
		_freeze_button.text = freeze_text
	if _cache.get("freeze_disabled", null) != freeze_disabled:
		_cache["freeze_disabled"] = freeze_disabled
		_freeze_button.disabled = freeze_disabled
	var can_control: bool = bool(state.get("can_control", true))
	if _cache.get("can_control", null) != can_control:
		_cache["can_control"] = can_control
		for button: Button in _control_buttons:
			button.disabled = not can_control
	var net_status: String = str(state.get("net_status", ""))
	if _cache.get("net_status", null) != net_status:
		_cache["net_status"] = net_status
		_net_label.text = net_status
		_net_panel.visible = not net_status.is_empty()


func _set_label(label: Label, key: String, text: String) -> void:
	if _cache.get(key, null) != text:
		_cache[key] = text
		label.text = text


func refresh_fps_visibility() -> void:
	if _fps_counter != null:
		_fps_counter.refresh_visibility()

func _make_panel(pos: Vector2, size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", MedievalUI.parchment_panel())
	panel.position = pos
	panel.size = size
	add_child(panel)
	return panel


func _make_label(font_size: int, color: Color = MedievalUI.INK) -> Label:
	var label := Label.new()
	label.clip_text = true
	MedievalUI.style_label(label, font_size, color)
	return label


func _make_button(text: String, preset: Control.LayoutPreset, pos: Vector2,
		size: Vector2, base: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.set_anchors_preset(preset)
	button.position = pos
	button.size = size
	MedievalUI.style_button(button, base, 24)
	add_child(button)
	return button
