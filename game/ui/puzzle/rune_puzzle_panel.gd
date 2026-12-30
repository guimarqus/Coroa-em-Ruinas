class_name RunePuzzlePanel
extends CanvasLayer
## Painel reutilizável dos puzzles de runas (GDD §14.4): memória de
## sequência durante a fase e ordenação entre fases usam o mesmo painel
## e a mesma lógica (PuzzleSession + PuzzleDefinition em Resource).
## Runas por forma + ícone + nome, botões grandes de toque.
## process_mode ALWAYS: no solo a construção pausa com o painel aberto.

signal solved(definition: PuzzleDefinition)
signal closed

var _session: PuzzleSession
var _root: Control
var _title_label: Label
var _instruction_label: Label
var _sequence_label: Label
var _feedback_label: Label
var _memorized_button: Button
var _rune_buttons: Array[Button] = []
var _showing_sequence: bool = false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


func is_open() -> bool:
	return visible


func open(definition: PuzzleDefinition, existing_session: PuzzleSession = null) -> void:
	_session = existing_session if existing_session != null else PuzzleSession.new(definition)
	_title_label.text = "✦ " + definition.title
	if definition.kind == "memoria":
		_title_label.text += " · Dificuldade: " + definition.difficulty_label()
	_instruction_label.text = definition.instruction
	if not definition.clue.is_empty():
		_instruction_label.text += "\n" + definition.clue
	_feedback_label.text = ""
	_showing_sequence = definition.kind == "memoria"
	_memorized_button.visible = _showing_sequence
	_refresh()
	visible = true


func close_panel() -> void:
	visible = false
	closed.emit()


## Toque numa runa (também usado por testes automatizados).
func press_rune(rune_id: String) -> int:
	if _session == null or _showing_sequence:
		return PuzzleSession.PressResult.IGNORED
	var result: int = _session.press(rune_id)
	match result:
		PuzzleSession.PressResult.CORRECT_STEP:
			_feedback_label.text = "Isso! Continue…"
			AudioDirector.play_sfx("puzzle_ok", 0.55)
		PuzzleSession.PressResult.WRONG:
			AudioDirector.play_sfx("puzzle_erro")
			if _session.definition.kind == "memoria":
				_feedback_label.text = \
					"Ops, não era essa. Olhe a sequência de novo!"
				_showing_sequence = true
				_memorized_button.visible = true
			else:
				_feedback_label.text = \
					"Ops, fora de ordem. Releia a pista e tente de novo!"
		PuzzleSession.PressResult.SOLVED:
			_feedback_label.text = "✦ Puzzle resolvido! ✦"
			AudioDirector.play_sfx("puzzle_ok")
	_refresh()
	if result == PuzzleSession.PressResult.SOLVED:
		var definition: PuzzleDefinition = _session.definition
		visible = false
		solved.emit(definition)
	return result


func _on_memorized() -> void:
	AudioDirector.play_ui_click()
	_showing_sequence = false
	_memorized_button.visible = false
	_feedback_label.text = "Agora toque nas runas na mesma ordem."
	_refresh()


func _refresh() -> void:
	if _session == null:
		return
	if _showing_sequence:
		var parts: Array[String] = []
		for rune_id: String in _session.sequence:
			parts.append(RuneCatalog.label(rune_id))
		_sequence_label.text = "  →  ".join(parts)
	else:
		var slots: Array[String] = []
		for i: int in _session.sequence_length():
			if i < _session.progress:
				slots.append(RuneCatalog.glyph(
					_session.sequence[i]))
			else:
				slots.append("?")
		_sequence_label.text = "   ".join(slots)
	for button: Button in _rune_buttons:
		button.disabled = _session.solved
		button.modulate = Color(1, 1, 1, 0.72) if _showing_sequence \
			else Color.WHITE


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.04, 0.12, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel", MedievalUI.parchment_panel(0.98))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -470
	panel.offset_right = 470
	panel.offset_top = -254
	panel.offset_bottom = 254
	_root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_title_label = _make_label(36, true)
	box.add_child(_title_label)
	_instruction_label = _make_label(20)
	_instruction_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_instruction_label.custom_minimum_size = Vector2(860, 0)
	box.add_child(_instruction_label)
	_sequence_label = _make_label(34, true)
	box.add_child(_sequence_label)
	_feedback_label = _make_label(21)
	_feedback_label.custom_minimum_size = Vector2(0, 30)
	box.add_child(_feedback_label)
	_memorized_button = Button.new()
	_memorized_button.text = "Memorizei, vamos lá!"
	_memorized_button.custom_minimum_size = Vector2(360, 60)
	_memorized_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	MedievalUI.style_button(_memorized_button, MedievalUI.NATURE, 25)
	_memorized_button.pressed.connect(_on_memorized)
	box.add_child(_memorized_button)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	for rune_id: String in RuneCatalog.ORDER:
		var button := Button.new()
		button.text = "%s\n%s" % [
			RuneCatalog.glyph(rune_id), RuneCatalog.rune_name(rune_id)]
		button.custom_minimum_size = Vector2(136, 104)
		MedievalUI.style_button(button, RuneCatalog.color(rune_id), 30)
		button.pressed.connect(
			func() -> void: press_rune(rune_id))
		row.add_child(button)
		_rune_buttons.append(button)
	var close_button := Button.new()
	close_button.text = "Fechar (sem recompensa)"
	close_button.custom_minimum_size = Vector2(320, 54)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	MedievalUI.style_button(close_button, MedievalUI.WOOD, 22)
	close_button.pressed.connect(func() -> void:
		AudioDirector.play_ui_click()
		close_panel())
	box.add_child(close_button)


func _make_label(font_size: int, title: bool = false) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if title:
		MedievalUI.style_title(label, font_size)
	else:
		MedievalUI.style_label(label, font_size, MedievalUI.INK)
	return label
