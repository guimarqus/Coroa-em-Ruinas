class_name Hud
extends CanvasLayer
## HUD da arena: painéis de pergaminho/madeira sem cobrir a construção.
## Só emite intenções; quem decide estado é a simulação.
## v4: update_state só toca nos controles quando o valor muda.
## Etapa B: botão de habilidade genérico (4 magos), botão do puzzle
## durante a fase, indicador de vento e tela de vitória/derrota com
## pontuação e próximos passos (solo).
## Etapa C: painel não modal das Runas Coletivas (puzzle em rede sem
## pausar a construção, GDD §15) e indicador sala/jogadores/vez/RTT.

signal intent_requested(intent: int, value: float)
signal result_action(action: String)
signal rune_pressed(rune_id: String)

# Valores espelham ForestArena.Intent (evita dependência circular de tipos).
const INTENT_MOVE_BY: int = 1
const INTENT_ROTATE: int = 2
const INTENT_DROP: int = 3
const INTENT_FREEZE: int = 4
const INTENT_RESTART: int = 5
const INTENT_MENU: int = 6
const INTENT_ABILITY: int = 7
const INTENT_PUZZLE: int = 8

var _left_panel: PanelContainer
var _next_label: Label
var _following_label: Label
var _reveal_label: Label
var _objective_label: Label
var _stability_label: Label
var _stability_bar: ProgressBar
var _message_panel: PanelContainer
var _message_label: Label
var _ability_button: Button
var _puzzle_button: Button
var _pieces_label: Label
var _net_panel: PanelContainer
var _net_label: Label
var _result_panel: PanelContainer
var _result_title: Label
var _result_body: Label
var _result_buttons: Dictionary = {}
var _control_buttons: Array[Button] = []
var _cache: Dictionary = {}
var _fps_counter: FpsCounter
var _net_puzzle_panel: PanelContainer
var _net_puzzle_title: Label
var _net_puzzle_body: Label
var _net_puzzle_open: bool = false
var _net_puzzle_state: Dictionary = {}


func _ready() -> void:
	# Painel esquerdo: próxima peça + contagem.
	_left_panel = _make_panel(Vector2(14, 12), Vector2(326, 100))
	var left_box := VBoxContainer.new()
	left_box.add_theme_constant_override("separation", 2)
	_left_panel.add_child(left_box)
	_next_label = _make_label(20, MedievalUI.PARCHMENT)
	left_box.add_child(_next_label)
	_following_label = _make_label(18, MedievalUI.PARCHMENT_DARK)
	left_box.add_child(_following_label)
	# Visão do futuro (MP09): linha extra só com a recompensa ativa;
	# o painel cresce para cabê-la e volta ao tamanho normal depois.
	_reveal_label = _make_label(16, MedievalUI.GOLD)
	_reveal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reveal_label.visible = false
	left_box.add_child(_reveal_label)
	_pieces_label = _make_label(17, MedievalUI.PARCHMENT_DARK)
	left_box.add_child(_pieces_label)

	# Painel central: objetivo + barra de estabilidade.
	var center_panel := PanelContainer.new()
	center_panel.add_theme_stylebox_override("panel", MedievalUI.dark_panel())
	center_panel.anchor_left = 0.5
	center_panel.anchor_right = 0.5
	center_panel.offset_left = -270
	center_panel.offset_right = 270
	center_panel.offset_top = 12
	center_panel.offset_bottom = 112
	add_child(center_panel)
	var center_box := VBoxContainer.new()
	center_box.add_theme_constant_override("separation", 3)
	center_panel.add_child(center_box)
	_objective_label = _make_label(20, MedievalUI.PARCHMENT)
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_box.add_child(_objective_label)
	_stability_label = _make_label(15, MedievalUI.PARCHMENT_DARK)
	_stability_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_box.add_child(_stability_label)
	_stability_bar = ProgressBar.new()
	_stability_bar.min_value = 0.0
	_stability_bar.max_value = 1.0
	_stability_bar.value = 0.0
	_stability_bar.show_percentage = false
	_stability_bar.custom_minimum_size = Vector2(0, 14)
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

	# Mensagem transitória (multiplayer, marcos) em pergaminho.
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
	_message_label = _make_label(30)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message_label.custom_minimum_size = Vector2(676, 98)
	_message_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_message_panel.add_child(_message_label)

	var restart := _make_button("Reiniciar", Control.PRESET_TOP_RIGHT,
		Vector2(-180, 12), Vector2(164, 80), MedievalUI.WOOD)
	restart.pressed.connect(func() -> void:
		AudioDirector.play_ui_click()
		intent_requested.emit(INTENT_RESTART, 0.0))
	var menu := _make_button("Menu", Control.PRESET_TOP_RIGHT,
		Vector2(-180, 102), Vector2(164, 80), MedievalUI.WOOD)
	menu.pressed.connect(func() -> void:
		AudioDirector.play_ui_click()
		intent_requested.emit(INTENT_MENU, 0.0))

	# Indicador multiplayer (sala/jogadores/vez/RTT), oculto no solo.
	_net_panel = PanelContainer.new()
	_net_panel.add_theme_stylebox_override("panel", MedievalUI.parchment_panel(0.94))
	_net_panel.anchor_left = 0.5
	_net_panel.anchor_right = 0.5
	_net_panel.anchor_top = 1.0
	_net_panel.anchor_bottom = 1.0
	_net_panel.offset_left = -330
	_net_panel.offset_right = 330
	_net_panel.offset_top = -180
	_net_panel.offset_bottom = -98
	_net_panel.visible = false
	add_child(_net_panel)
	_net_label = _make_label(15)
	_net_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_net_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_net_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_net_label.custom_minimum_size = Vector2(616, 56)
	_net_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_net_panel.add_child(_net_label)

	var left := _make_button("◀", Control.PRESET_BOTTOM_LEFT, Vector2(16, -98),
		Vector2(76, 84), MedievalUI.WOOD)
	left.pressed.connect(func() -> void: intent_requested.emit(INTENT_MOVE_BY, -42.0))
	var right := _make_button("▶", Control.PRESET_BOTTOM_LEFT, Vector2(102, -98),
		Vector2(76, 84), MedievalUI.WOOD)
	right.pressed.connect(func() -> void: intent_requested.emit(INTENT_MOVE_BY, 42.0))
	var rotate := _make_button("Girar", Control.PRESET_BOTTOM_LEFT, Vector2(188, -98),
		Vector2(132, 84), MedievalUI.WOOD)
	rotate.pressed.connect(func() -> void: intent_requested.emit(INTENT_ROTATE, 1.0))

	# Puzzle durante a fase (solo): acima dos controles de movimento.
	_puzzle_button = _make_button("✦ Runas", Control.PRESET_BOTTOM_LEFT,
		Vector2(16, -188), Vector2(196, 80), Color(0.50, 0.24, 0.72))
	_puzzle_button.pressed.connect(func() -> void:
		AudioDirector.play_ui_click()
		intent_requested.emit(INTENT_PUZZLE, 0.0))
	_puzzle_button.visible = false

	_ability_button = _make_button("❄ Congelar", Control.PRESET_BOTTOM_RIGHT,
		Vector2(-444, -98), Vector2(248, 84), MedievalUI.ICE)
	_ability_button.pressed.connect(
		func() -> void: intent_requested.emit(INTENT_ABILITY, 0.0))
	var drop := _make_button("↓ SOLTAR", Control.PRESET_BOTTOM_RIGHT,
		Vector2(-180, -98), Vector2(164, 84), MedievalUI.NATURE)
	drop.pressed.connect(func() -> void: intent_requested.emit(INTENT_DROP, 0.0))
	_control_buttons = [left, right, rotate, drop]
	_build_net_puzzle_panel()
	_build_result_panel()
	_fps_counter = FpsCounter.new()
	add_child(_fps_counter)



## Painel das Runas Coletivas: fica no canto direito, NÃO cobre o
## centro da construção e não pausa nada — tocar numa runa envia a
## intenção ao servidor, que valida o progresso coletivo.
func _build_net_puzzle_panel() -> void:
	_net_puzzle_panel = PanelContainer.new()
	_net_puzzle_panel.add_theme_stylebox_override(
		"panel", MedievalUI.parchment_panel(0.97))
	_net_puzzle_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_net_puzzle_panel.offset_left = -452
	_net_puzzle_panel.offset_right = -14
	_net_puzzle_panel.offset_top = -196
	_net_puzzle_panel.offset_bottom = 150
	_net_puzzle_panel.visible = false
	add_child(_net_puzzle_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	_net_puzzle_panel.add_child(box)
	_net_puzzle_title = _make_label(24)
	_net_puzzle_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalUI.style_title(_net_puzzle_title, 24)
	box.add_child(_net_puzzle_title)
	_net_puzzle_body = _make_label(17)
	_net_puzzle_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_net_puzzle_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_net_puzzle_body.custom_minimum_size = Vector2(404, 92)
	box.add_child(_net_puzzle_body)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	for rune_id: String in RuneCatalog.ORDER:
		var button := Button.new()
		button.text = "%s %s" % [RuneCatalog.glyph(rune_id),
			RuneCatalog.rune_name(rune_id)]
		button.custom_minimum_size = Vector2(130, 56)
		MedievalUI.style_button(button, RuneCatalog.color(rune_id), 19)
		var pressed_rune: String = rune_id
		button.pressed.connect(func() -> void:
			AudioDirector.play_ui_click()
			rune_pressed.emit(pressed_rune))
		grid.add_child(button)
	var close_button := Button.new()
	close_button.text = "Fechar painel"
	close_button.custom_minimum_size = Vector2(200, 44)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	MedievalUI.style_button(close_button, MedievalUI.WOOD, 18)
	close_button.pressed.connect(func() -> void:
		_net_puzzle_open = false
		_refresh_net_puzzle_panel())
	box.add_child(close_button)


func toggle_net_puzzle() -> void:
	_net_puzzle_open = not _net_puzzle_open
	_refresh_net_puzzle_panel()


func open_net_puzzle() -> void:
	_net_puzzle_open = true
	_refresh_net_puzzle_panel()


func _refresh_net_puzzle_panel() -> void:
	var puzzle: Dictionary = _net_puzzle_state
	var show: bool = _net_puzzle_open and not puzzle.is_empty() and not PuzzleRegistry.DEFINITIONS.has(puzzle.get("kind", ""))
	_net_puzzle_panel.visible = show
	if not show:
		return
	_net_puzzle_title.text = "✦ " + SafeConvert.as_string(
		puzzle.get("title", "Runas Coletivas"), "Runas Coletivas")
	if SafeConvert.as_string(puzzle.get("kind", ""), "") == "memoria":
		var difficulty_label: String = SafeConvert.as_string(
			puzzle.get("difficulty_label", ""), "")
		if not difficulty_label.is_empty():
			_net_puzzle_title.text += " · Dificuldade: " + difficulty_label
	var lines: Array[String] = []
	if SafeConvert.as_string(puzzle.get("kind", ""), "") == "memoria":
		var parts: Array[String] = []
		var sequence: Array = SafeConvert.as_array(puzzle.get("sequence", []))
		var progress: int = SafeConvert.as_int(puzzle.get("progress", 0), 0)
		for i: int in mini(sequence.size(), 64):
			var rune_id: String = SafeConvert.as_string(sequence[i], "")
			parts.append(("[%s]" if i < progress
				else "%s") % RuneCatalog.label(rune_id))
		lines.append("Sequência coletiva: " + " → ".join(parts))
		var deadline: float = SafeConvert.as_float(
			puzzle.get("deadline", -1.0), -1.0)
		if deadline > 0.0:
			lines.append("Tempo restante: %d s · a construção não para!" \
				% int(ceilf(deadline)))
	else:
		lines.append(SafeConvert.as_string(puzzle.get("clue", ""), ""))
		var slots: Array[String] = []
		var progress: int = SafeConvert.as_int(puzzle.get("progress", 0), 0)
		for i: int in clampi(SafeConvert.as_int(puzzle.get("length", 0), 0), 0, 64):
			slots.append("✦" if i < progress else "?")
		lines.append("Progresso coletivo: " + "   ".join(slots))
	if SafeConvert.as_bool(puzzle.get("done", false), false):
		lines.append("✔ Resolvido! Recompensa compartilhada aplicada.")
	elif SafeConvert.as_bool(puzzle.get("expired", false), false):
		lines.append("O momento das runas passou.")
	else:
		lines.append("Qualquer jogador toca na próxima runa. Errar zera o progresso de todos.")
	_net_puzzle_body.text = "\n".join(lines)

## Tela de vitória/derrota: pontuação detalhada + próximos passos
## (solo e resultado compartilhado da sala em rede).
func _build_result_panel() -> void:
	_result_panel = PanelContainer.new()
	_result_panel.add_theme_stylebox_override(
		"panel", MedievalUI.parchment_panel(0.98))
	_result_panel.set_anchors_preset(Control.PRESET_CENTER)
	_result_panel.offset_left = -400
	_result_panel.offset_right = 400
	_result_panel.offset_top = -262
	_result_panel.offset_bottom = 262
	_result_panel.visible = false
	add_child(_result_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_result_panel.add_child(box)
	_result_title = _make_label(42)
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalUI.style_title(_result_title, 42)
	box.add_child(_result_title)
	_result_body = _make_label(20)
	_result_body.clip_text = false
	_result_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_result_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_body.custom_minimum_size = Vector2(740, 96)
	box.add_child(_result_body)
	var actions: Array = [
		["between_puzzle", "✦ Puzzle da Floresta (+500)", Color(0.50, 0.24, 0.72)],
		["next", "▶ Próxima fase", MedievalUI.NATURE],
		["repeat", "Jogar de novo", MedievalUI.WOOD],
		["map", "Mapa da floresta", MedievalUI.WOOD],
		["menu", "Menu", MedievalUI.WOOD],
	]
	for entry: Array in actions:
		var action: String = entry[0]
		var button := Button.new()
		button.text = entry[1]
		button.custom_minimum_size = Vector2(460, 56)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		MedievalUI.style_button(button, entry[2], 24)
		button.pressed.connect(func() -> void:
			AudioDirector.play_ui_click()
			result_action.emit(action))
		box.add_child(button)
		_result_buttons[action] = button


func update_state(state: Dictionary) -> void:
	# No cliente, parte do estado vem do snapshot (dado externo):
	# SafeConvert em toda leitura (P1-1).
	_set_label(_next_label, "next", "Atual: %s" % SafeConvert.as_string(
		state.get("next_piece", "—"), "—"))
	_set_label(_following_label, "following", "A seguir: %s" % SafeConvert.as_string(
		state.get("following_piece", "—"), "—"))
	var reveal_text: String = SafeConvert.as_string(state.get("reveal_text", ""), "")
	if _cache.get("reveal", null) != reveal_text:
		_cache["reveal"] = reveal_text
		_reveal_label.text = reveal_text
		_reveal_label.visible = not reveal_text.is_empty()
		_left_panel.size = Vector2(326, 148 if _reveal_label.visible else 100)
	_set_label(_pieces_label, "pieces", "%d restantes  ·  %d/%d perdidas" % [
		SafeConvert.as_int(state.get("pieces_left", 0), 0),
		SafeConvert.as_int(state.get("lost", 0), 0),
		SafeConvert.as_int(state.get("lost_limit", 4), 4)])
	_set_label(_objective_label, "objective",
		SafeConvert.as_string(state.get("objective", ""), ""))
	_set_label(_stability_label, "stability_text",
		SafeConvert.as_string(state.get("stability_text", ""), ""))
	var stability: float = snappedf(
		SafeConvert.as_float(state.get("stability_ratio", 0.0), 0.0), 0.02)
	if _cache.get("stability", -1.0) != stability:
		_cache["stability"] = stability
		_stability_bar.value = stability
	var message: String = SafeConvert.as_string(state.get("message", ""), "")
	if _cache.get("message", null) != message:
		_cache["message"] = message
		_message_label.text = message
		_message_panel.visible = not message.is_empty()
	# Habilidade genérica do mago (compat: freeze_* da Fase 2).
	var cooldown: float = SafeConvert.as_float(state.get(
		"ability_cooldown", state.get("freeze_cooldown", 0.0)), 0.0)
	var icon: String = SafeConvert.as_string(state.get("ability_icon", "❄"), "❄")
	var ability_name: String = SafeConvert.as_string(
		state.get("ability_name", "Congelar"), "Congelar")
	var ability_text: String = "%s %.0f s" % [icon, ceilf(cooldown)] \
		if cooldown > 0.0 else "%s %s" % [icon, ability_name]
	var ability_disabled: bool = cooldown > 0.0 or not SafeConvert.as_bool(
		state.get("can_ability", state.get("can_freeze", false)), false)
	if _cache.get("ability_text", "") != ability_text:
		_cache["ability_text"] = ability_text
		_ability_button.text = ability_text
	if _cache.get("ability_disabled", null) != ability_disabled:
		_cache["ability_disabled"] = ability_disabled
		_ability_button.disabled = ability_disabled
	var raw_color: Variant = state.get("ability_color", MedievalUI.ICE)
	var ability_color: Color = raw_color if typeof(raw_color) == TYPE_COLOR \
		else MedievalUI.ICE
	if _cache.get("ability_color", null) != ability_color:
		_cache["ability_color"] = ability_color
		MedievalUI.style_button(_ability_button, ability_color, 20)
	# Puzzle durante a fase.
	var show_puzzle: bool = SafeConvert.as_bool(state.get("show_puzzle", false), false)
	var puzzle_available: bool = SafeConvert.as_bool(
		state.get("puzzle_available", false), false)
	var puzzle_done: bool = SafeConvert.as_bool(state.get("puzzle_done", false), false)
	var net_puzzle: Dictionary = SafeConvert.as_dict(state.get("net_puzzle", {}))
	var is_net: bool = not SafeConvert.as_string(
		state.get("net_status", ""), "").is_empty()
	var puzzle_key: String = "%s/%s/%s/%s" % [show_puzzle, puzzle_available,
		puzzle_done, is_net]
	if _cache.get("puzzle_key", "") != puzzle_key:
		_cache["puzzle_key"] = puzzle_key
		_puzzle_button.visible = show_puzzle
		_puzzle_button.disabled = not puzzle_available and not puzzle_done
		_puzzle_button.text = "✦ Puzzle ✔" if puzzle_done else \
			("✦ Puzzle!" if puzzle_available else "✦ Puzzle (40%)")
	if is_net:
		var puzzle_json: String = JSON.stringify(net_puzzle)
		if _cache.get("net_puzzle_json", "") != puzzle_json:
			_cache["net_puzzle_json"] = puzzle_json
			_net_puzzle_state = net_puzzle
			_refresh_net_puzzle_panel()
	var can_control: bool = SafeConvert.as_bool(state.get("can_control", true), true)
	if _cache.get("can_control", null) != can_control:
		_cache["can_control"] = can_control
		for button: Button in _control_buttons:
			button.disabled = not can_control
	var net_status: String = SafeConvert.as_string(state.get("net_status", ""), "")
	if _cache.get("net_status", null) != net_status:
		_cache["net_status"] = net_status
		_net_label.text = net_status
		_net_panel.visible = not net_status.is_empty()
	_update_result(state.get("result", {}))


func _update_result(result: Variant) -> void:
	var has_result: bool = typeof(result) == TYPE_DICTIONARY \
		and not (result as Dictionary).is_empty()
	var key: String = JSON.stringify(result) if has_result else ""
	if _cache.get("result_key", null) == key:
		return
	_cache["result_key"] = key
	_result_panel.visible = has_result
	if not has_result:
		return
	var data: Dictionary = result
	_result_title.text = SafeConvert.as_string(data.get("title", ""), "")
	_result_body.text = SafeConvert.as_string(data.get("body", ""), "")
	(_result_buttons["between_puzzle"] as Button).visible = \
		SafeConvert.as_bool(data.get("show_between_puzzle", false), false)
	(_result_buttons["next"] as Button).visible = \
		SafeConvert.as_bool(data.get("show_next", false), false)
	(_result_buttons["map"] as Button).visible = \
		SafeConvert.as_bool(data.get("show_map", true), true)
	(_result_buttons["map"] as Button).text = SafeConvert.as_string(data.get(
		"map_label", "Mapa da floresta"), "Mapa da floresta")


func _set_label(label: Label, key: String, text: String) -> void:
	if _cache.get(key, null) != text:
		_cache[key] = text
		label.text = text


func refresh_fps_visibility() -> void:
	if _fps_counter != null:
		_fps_counter.refresh_visibility()


func _make_panel(pos: Vector2, size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", MedievalUI.dark_panel())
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
