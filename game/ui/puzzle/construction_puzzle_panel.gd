class_name ConstructionPuzzlePanel
extends CanvasLayer
## Apresentação: recebe projeção pública, emite intenções. Sem prêmio local.
signal action_requested(action: String, payload: Dictionary)
signal closed

var state: Dictionary = {}
var _panel: PanelContainer
var _dim: ColorRect
var _title: Label
var _instruction: Label
var _reward: Label
var _feedback: Label
var _clock: Label
var _content: VBoxContainer
var _choices: HBoxContainer
var _view: PuzzleView
var _reset: Button
var _kind: String = ""
var _revision: int = -1
var _instance: String = ""
var _network: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 22
	_dim = ColorRect.new()
	_dim.color = Color(0.04, 0.03, 0.1, 0.65)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", MedievalUI.dark_panel())
	add_child(_panel)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 4)
	_panel.add_child(_content)
	_title = _label(24, MedievalUI.GOLD)
	_instruction = _label(16)
	_instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_clock = _label(15)
	_reward = _label(16, MedievalUI.GOLD)
	_reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback = _label(16)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(_title)
	_content.add_child(_instruction)
	_content.add_child(_clock)
	_content.add_child(_reward)
	_content.add_child(_feedback)
	_choices = HBoxContainer.new()
	_choices.alignment = BoxContainer.ALIGNMENT_CENTER
	_content.add_child(_choices)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	_content.add_child(footer)
	_reset = _button("Recomeçar", func() -> void: action_requested.emit("reset", {}))
	footer.add_child(_reset)
	footer.add_child(_button("Voltar à torre", close_panel))
	visible = false


func _label(font_size: int, color: Color = MedievalUI.PARCHMENT) -> Label:
	var result := Label.new()
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalUI.style_label(result, font_size, color)
	return result


func _button(caption: String, callback: Callable) -> Button:
	var result := Button.new()
	result.text = caption
	result.custom_minimum_size = Vector2(185, 46)
	MedievalUI.style_button(result, MedievalUI.WOOD, 20)
	result.pressed.connect(callback)
	return result


func open(p_state: Dictionary, network: bool) -> void:
	_network = network
	_dim.visible = not network
	_panel.position = Vector2(792, 14) if network else Vector2(340, 14)
	# Altura fixa dentro dos 720 px lógicos: o cálculo de altura
	# mínima de labels com quebra automática não é confiável aqui.
	_panel.size = Vector2(476, 692) if network else Vector2(600, 692)
	update_state(p_state)
	visible = true
	_reset.grab_focus()


func update_state(p_state: Dictionary) -> void:
	var new_instance: String = SafeConvert.as_string(p_state.get("instance_id"), "")
	if not _instance.is_empty() and new_instance != _instance:
		visible = false
		_revision = -1
	_instance = new_instance
	state = p_state
	var deadline: float = SafeConvert.as_float(state.get("deadline"), -1.0)
	var difficulty_label: String = SafeConvert.as_string(
		state.get("difficulty_label", ""), "")
	var prefix: String = "Dificuldade: %s · " % difficulty_label \
		if not difficulty_label.is_empty() else ""
	_clock.text = prefix + ("Tempo compartilhado: %d s · a torre continua" % ceili(deadline) if _network and deadline >= 0 else "Sem limite de tempo · pense à vontade")
	var revision: int = SafeConvert.as_int(state.get("revision"), -1)
	if revision == _revision:
		return
	_revision = revision
	_title.text = SafeConvert.as_string(state.get("title"), "Puzzle")
	_instruction.text = SafeConvert.as_string(state.get("instruction"), "")
	_reward.text = "Recompensa: " + SafeConvert.as_string(state.get("reward_label"), "")
	var kind: String = SafeConvert.as_string(state.get("kind"), "")
	if kind != _kind:
		if _view != null:
			_view.free()
		_kind = kind
		match kind:
			"rune_circuit": _view = CircuitView.new()
			"ancestral_balance": _view = BalanceView.new()
			"crown_fit": _view = CrownFitView.new()
			"elemental_alchemy": _view = AlchemyView.new()
			"crystal_lock": _view = CrystalLockView.new()
			"arcane_reflex": _view = ReflexView.new()
			"moon_mirrors": _view = MirrorsView.new()
			"enchanted_garden": _view = GardenView.new()
			"arcane_maze": _view = MazeView.new()
			"cursed_runes": _view = CursedRunesView.new()
			"odd_piece": _view = OddPieceView.new()
			"symmetric_crown": _view = SymmetricCrownView.new()
			"shadow_portals": _view = ShadowPortalsView.new()
			"lost_gravity": _view = LostGravityView.new()
			"torn_grimoire": _view = TornGrimoireView.new()
			"ancestral_forge": _view = AncestralForgeView.new()
			"protect_mushroom": _view = ProtectMushroomView.new()
			"knight_path": _view = KnightPathView.new()
			"elemental_sort": _view = ElementalSortView.new()
			_: _view = null
		if _view != null:
			_view.add_theme_constant_override("separation", 4)
			_content.add_child(_view)
			_content.move_child(_view, 3)
			_view.action_requested.connect(func(action: String, payload: Dictionary) -> void:
				action_requested.emit(action, payload))
	if _view != null:
		_view.set_board(SafeConvert.as_dict(state.get("board", {})))
		_view.visible = SafeConvert.as_bool(state.get("active"), false)
	_reset.disabled = not SafeConvert.as_bool(state.get("active"), false)
	_feedback.text = ""
	match SafeConvert.as_string(state.get("status"), ""):
		"REWARDED": _feedback.text = "✦ Resolvido! Recompensa concedida."
		"FAILED": _feedback.text = "Este desafio terminou. Continue construindo!"
		"CANCELLED", "SKIPPED": _feedback.text = "Desafio encerrado."
	for child: Node in _choices.get_children():
		child.free()
	var choices: Array = SafeConvert.as_array(state.get("choices", []))
	for i: int in choices.size():
		var choice: Button = _button(SafeConvert.as_string(choices[i], "Peça").replace(":", "\n"), func() -> void: action_requested.emit("choose_next", {"option": i}))
		choice.custom_minimum_size = Vector2(125, 70)
		_choices.add_child(choice)
	if not choices.is_empty():
		_feedback.text = "Escolha a próxima peça. A primeira é a opção padrão."
	# Sem texto/opções, os contêineres não ocupam altura (painel cabe
	# nos 720 px lógicos também no layout lateral de rede).
	_feedback.visible = not _feedback.text.is_empty()
	_choices.visible = not choices.is_empty()


func show_error(message: String) -> void:
	_feedback.text = message
	_feedback.visible = true
	AudioDirector.play_sfx("puzzle_erro", 0.5)


func close_panel() -> void:
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible
