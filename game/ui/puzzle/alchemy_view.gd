class_name AlchemyView
extends PuzzleView
## Apresentação do MP04: pista, ingredientes selecionáveis e mistura.
var _clue: Label
var _feedback: Label
var _buttons: Dictionary = {}
var _confirm: Button


func _ready() -> void:
	_clue = label("", 20)
	_clue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_clue)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(grid)
	for ingredient: String in AlchemySession.INGREDIENTS:
		var btn: Button = button(str(AlchemySession.LABELS[ingredient]),
			func() -> void: action_requested.emit("select", {"ingredient": ingredient}),
			Vector2(210, 64))
		btn.toggle_mode = true
		grid.add_child(btn)
		_buttons[ingredient] = btn
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	row.add_child(button("Limpar", func() -> void:
		action_requested.emit("clear", {}), Vector2(150, 56)))
	_confirm = button("Misturar", func() -> void:
		action_requested.emit("confirm", {}), Vector2(190, 56))
	row.add_child(_confirm)
	_feedback = label("", 18)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_feedback)


func set_board(state: Dictionary) -> void:
	_clue.text = "“%s”" % SafeConvert.as_string(state.get("clue"), "")
	var selected: Array = SafeConvert.as_array(state.get("selected", []))
	for ingredient: String in _buttons:
		var btn: Button = _buttons[ingredient]
		btn.button_pressed = ingredient in selected
		btn.modulate = Color(1.25, 1.15, 0.8) if ingredient in selected else Color.WHITE
	_confirm.disabled = selected.size() != SafeConvert.as_int(state.get("needed", 2), 2)
	_feedback.text = SafeConvert.as_string(state.get("feedback"), "")
	_feedback.visible = not _feedback.text.is_empty()
