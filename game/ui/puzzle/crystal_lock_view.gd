class_name CrystalLockView
extends PuzzleView
## Apresentação do MP05: posições do palpite, paleta de cristais
## (glifo + nome, nunca só cor), histórico com contagens e confirmar.
## A posição selecionada é estado local da vista; o palpite em si é
## autoritativo e compartilhado (vem no board_state).

var _slots: Array[Button] = []
var _palette: Dictionary = {}
var _confirm: Button
var _history: Label
var _feedback: Label
var _status: Label
var _selected: int = 0
var _positions: int = 3


func _ready() -> void:
	_status = label("", 17)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	var slots := HBoxContainer.new()
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	slots.add_theme_constant_override("separation", 8)
	add_child(slots)
	for i: int in 4:
		var slot: Button = button("?", func() -> void:
			_selected = i
			_refresh_selection(), Vector2(104, 62))
		slot.add_theme_font_size_override("font_size", 30)
		slot.tooltip_text = "Posição %d da combinação" % (i + 1)
		slots.add_child(slot)
		_slots.append(slot)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	add_child(grid)
	for symbol: String in RuneCatalog.ORDER:
		var btn: Button = button(RuneCatalog.label(symbol), func() -> void:
			action_requested.emit("set",
				{"position": _selected, "symbol": symbol}),
			Vector2(196, 54))
		btn.add_theme_color_override("font_color", RuneCatalog.color(symbol).lightened(0.45))
		grid.add_child(btn)
		_palette[symbol] = btn
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	row.add_child(button("Limpar palpite", func() -> void:
		action_requested.emit("clear", {}), Vector2(190, 52)))
	_confirm = button("Testar combinação", func() -> void:
		action_requested.emit("confirm", {}), Vector2(230, 52))
	row.add_child(_confirm)
	_feedback = label("", 17)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_feedback)
	_history = label("", 15)
	add_child(_history)


func _refresh_selection() -> void:
	for i: int in _slots.size():
		_slots[i].modulate = Color(1.5, 1.3, 0.85) if i == _selected else Color.WHITE


func set_board(state: Dictionary) -> void:
	_positions = clampi(SafeConvert.as_int(state.get("positions", 3), 3), 3, 4)
	_selected = clampi(_selected, 0, _positions - 1)
	var current: Array = SafeConvert.as_array(state.get("current", []))
	var complete: bool = true
	for i: int in _slots.size():
		_slots[i].visible = i < _positions
		var symbol: String = SafeConvert.as_string(
			current[i] if i < current.size() else "", "")
		_slots[i].text = RuneCatalog.glyph(symbol) if not symbol.is_empty() else "?"
		_slots[i].tooltip_text = "Posição %d: %s" % [i + 1,
			RuneCatalog.rune_name(symbol) if not symbol.is_empty() else "vazia"]
		if i < _positions and symbol.is_empty():
			complete = false
	_refresh_selection()
	var symbols: Array = SafeConvert.as_array(state.get("symbols", []))
	for symbol: String in _palette:
		(_palette[symbol] as Button).visible = symbol in symbols
	_confirm.disabled = not complete
	var used: int = SafeConvert.as_int(state.get("guesses_used", 0), 0)
	var maximum: int = SafeConvert.as_int(state.get("max_attempts", 8), 8)
	_status.text = "Tentativas: %d de %d · toque numa posição e depois num cristal" % [
		used, maximum]
	_feedback.text = SafeConvert.as_string(state.get("feedback", ""), "")
	_feedback.visible = not _feedback.text.is_empty()
	var lines: Array[String] = []
	for entry: Variant in SafeConvert.as_array(state.get("history", [])):
		var record: Dictionary = SafeConvert.as_dict(entry)
		var glyphs: Array[String] = []
		for symbol: Variant in SafeConvert.as_array(record.get("guess", [])):
			glyphs.append(RuneCatalog.glyph(SafeConvert.as_string(symbol, "")))
		lines.append("%s   %d no lugar · %d fora" % [" ".join(glyphs),
			SafeConvert.as_int(record.get("exact", 0), 0),
			SafeConvert.as_int(record.get("misplaced", 0), 0)])
	_history.text = "\n".join(lines)
	_history.visible = not lines.is_empty()
