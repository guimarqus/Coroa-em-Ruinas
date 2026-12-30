class_name ElementalSortView
extends PuzzleView
## Apresentação do MP19: recipientes sem rótulo com cristais
## empilhados (topo em cima, maior) — cada elemento é glifo + nome
## na legenda + cor, nunca só cor. Toque/tecla numérica escolhe a
## origem (marcador ▼ e contorno dourado duplo na borda), destinos
## legais ganham marcador ◇ e contorno simples; tocar no destino
## transfere só o cristal do topo. Recipiente agrupado mostra ✓.
## A vista só emite intenções; quem valida capacidade/topo é a
## sessão (solo) ou o servidor (rede). Toque que nasceu num
## recipiente é marcado como tratado para não vazar para a torre
## no painel de rede. Sem _draw: só Labels e StyleBox trocados
## quando o estado muda.

const ELEMENT_COLORS: Array[Color] = [Color(1.0, 0.45, 0.35),
	Color(0.62, 0.88, 1.0), Color(0.55, 0.95, 0.45),
	Color(0.85, 0.55, 1.0), Color(0.98, 0.88, 0.55)]

var _status: Label
var _row: HBoxContainer
var _legend: Label
var _undo_button: PuzzleTile
var _tube_panels: Array[PanelContainer] = []
var _markers: Array[Label] = []
var _crystal_labels: Array = []
var _tube_captions: Array[Label] = []
var _tube_total: int = 0
var _capacity: int = 0


func _ready() -> void:
	_status = label("", 16)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 8)
	add_child(_row)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 10)
	add_child(footer)
	# PuzzleTile tem margem compacta; Button comum inflaria o
	# rodapé para fora dos 720 px.
	_undo_button = PuzzleTile.new()
	_undo_button.text = "↩ Desfazer"
	_undo_button.custom_minimum_size = Vector2(140, 40)
	MedievalUI.style_button(_undo_button, MedievalUI.WOOD, 17)
	_undo_button.pressed.connect(func() -> void:
		action_requested.emit("undo", {}))
	_undo_button.tooltip_text = "Desfazer a última transferência, sem penalidade (tecla Z)"
	_undo_button.focus_mode = Control.FOCUS_NONE
	footer.add_child(_undo_button)
	_legend = label("", 13)
	_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Sem largura mínima a legenda é espremida ao lado do botão e
	# quebra letra a letra, estourando os 720 px.
	_legend.custom_minimum_size = Vector2(275, 0)
	footer.add_child(_legend)


func set_board(state: Dictionary) -> void:
	var tubes: Array = SafeConvert.as_array(state.get("tubes", []))
	var capacity: int = clampi(SafeConvert.as_int(
		state.get("capacity", 4), 4), 3, 4)
	if tubes.size() != _tube_total or capacity != _capacity:
		_tube_total = tubes.size()
		_capacity = capacity
		_rebuild_tubes()
	var elements: int = clampi(SafeConvert.as_int(
		state.get("elements", 3), 3), 3, 5)
	var selected: int = SafeConvert.as_int(state.get("selected"), -1)
	var destinations: Array = SafeConvert.as_array(
		state.get("destinations", []))
	_status.text = "Agrupados: %d de %d elementos · movimentos: %d\n%s" % [
		SafeConvert.as_int(state.get("grouped"), 0), elements,
		SafeConvert.as_int(state.get("moves"), 0),
		SafeConvert.as_string(state.get("feedback"), "")]
	_legend.text = _legend_text(elements)
	_undo_button.disabled = SafeConvert.as_int(state.get("moves"), 0) <= 0
	for tube: int in _tube_total:
		_refresh_tube(tube, SafeConvert.as_array(tubes[tube]),
			selected, destinations)


func _legend_text(elements: int) -> String:
	var parts: Array[String] = []
	for element: int in elements:
		parts.append("%s %s" % [ElementalSortSession.ELEMENT_GLYPHS[element],
			ElementalSortSession.ELEMENT_NAMES[element]])
	return " · ".join(parts) + "\n▼ origem · ◇ destino legal · ✓ agrupado"


## Largura por recipiente para até 7 caberem no painel de rede
## (476 px); altura de 4 cristais + marcador + legenda cabe nos
## 720 px com título/instrução/rodapé (captura conferida).
func _rebuild_tubes() -> void:
	for child: Node in _row.get_children():
		child.free()
	_tube_panels.clear()
	_markers.clear()
	_crystal_labels.clear()
	_tube_captions.clear()
	for tube: int in _tube_total:
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 2)
		_row.add_child(column)
		var marker := label("", 16)
		marker.custom_minimum_size = Vector2(58, 16)
		column.add_child(marker)
		_markers.append(marker)
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(58, _capacity * 25 + 8)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(panel)
		_tube_panels.append(panel)
		var stack := VBoxContainer.new()
		stack.alignment = BoxContainer.ALIGNMENT_END
		stack.add_theme_constant_override("separation", 0)
		panel.add_child(stack)
		var labels: Array[Label] = []
		for slot: int in _capacity:
			var crystal := label("", 22)
			crystal.custom_minimum_size = Vector2(50, 25)
			stack.add_child(crystal)
			labels.append(crystal)
		_crystal_labels.append(labels)
		var caption := label(str(tube + 1), 14)
		caption.custom_minimum_size = Vector2(58, 18)
		column.add_child(caption)
		_tube_captions.append(caption)


func _refresh_tube(tube: int, crystals: Array, selected: int,
		destinations: Array) -> void:
	var grouped: bool = crystals.size() == _capacity
	if grouped:
		for crystal: Variant in crystals:
			grouped = grouped and SafeConvert.as_int(crystal, -1) \
				== SafeConvert.as_int(crystals[0], -2)
	_markers[tube].text = "▼" if tube == selected else \
		("◇" if tube in destinations else "")
	_tube_captions[tube].text = "%d ✓" % (tube + 1) if grouped \
		else str(tube + 1)
	_tube_panels[tube].add_theme_stylebox_override("panel",
		_tube_style(tube == selected, tube in destinations, grouped))
	# Topo primeiro na tela: última posição da pilha é a de cima e
	# ganha fonte maior; vagas vazias mostram ponto discreto.
	var labels: Array = _crystal_labels[tube]
	for slot: int in _capacity:
		var crystal_label: Label = labels[slot]
		var index: int = _capacity - 1 - slot
		if index < crystals.size():
			var element: int = clampi(SafeConvert.as_int(
				crystals[index], 0), 0, ELEMENT_COLORS.size() - 1)
			crystal_label.text = ElementalSortSession.ELEMENT_GLYPHS[element]
			crystal_label.add_theme_color_override("font_color",
				ELEMENT_COLORS[element])
			crystal_label.add_theme_font_size_override("font_size",
				27 if index == crystals.size() - 1 else 21)
		else:
			crystal_label.text = "·"
			crystal_label.add_theme_color_override("font_color",
				Color(0.75, 0.72, 0.85, 0.6))
			crystal_label.add_theme_font_size_override("font_size", 20)
	_tube_panels[tube].tooltip_text = _tube_tooltip(tube, crystals, grouped)


func _tube_tooltip(tube: int, crystals: Array, grouped: bool) -> String:
	if crystals.is_empty():
		return "Recipiente %d: vazio, aceita qualquer topo." % (tube + 1)
	var top: int = clampi(SafeConvert.as_int(crystals[-1], 0), 0,
		ElementalSortSession.ELEMENT_NAMES.size() - 1)
	var state_text: String = "agrupado ✓" if grouped else \
		"topo %s %s" % [ElementalSortSession.ELEMENT_GLYPHS[top],
			ElementalSortSession.ELEMENT_NAMES[top]]
	return "Recipiente %d: %d de %d cristais, %s." % [
		tube + 1, crystals.size(), _capacity, state_text]


## Borda como forma, não só cor: origem = dourada grossa, destino
## legal = pergaminho fina, agrupado = verde; demais discreta.
func _tube_style(is_selected: bool, is_destination: bool,
		grouped: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.08, 0.22, 0.85)
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.corner_radius_top_left = 3
	style.corner_radius_top_right = 3
	var width: int = 4 if is_selected else 2
	style.border_width_left = width
	style.border_width_right = width
	style.border_width_bottom = width
	style.border_width_top = 1
	style.border_color = MedievalUI.GOLD if is_selected else \
		(MedievalUI.PARCHMENT if is_destination else \
		(Color(0.49, 0.85, 0.35) if grouped else
			Color(0.55, 0.52, 0.70)))
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	return style


func _press_tube(tube: int) -> void:
	if tube >= 0 and tube < _tube_total:
		action_requested.emit("select", {"tube": tube})


func _tube_at(position: Vector2) -> int:
	for tube: int in _tube_panels.size():
		if _tube_panels[tube].get_global_rect().grow(4.0).has_point(position):
			return tube
	return -1


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey:
		var key: InputEventKey = event
		if key.pressed and not key.echo and _handle_key(key.keycode):
			get_viewport().set_input_as_handled()
		return
	var pressed: bool = false
	var position: Vector2 = Vector2.INF
	if event is InputEventScreenTouch:
		pressed = event.pressed
		position = event.position
	elif event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		position = event.position
	else:
		return
	if pressed:
		var tube: int = _tube_at(position)
		if tube >= 0:
			_press_tube(tube)
			get_viewport().set_input_as_handled()


## Teclado: 1–7 escolhem origem/destino, Z/Backspace/U desfazem.
func _handle_key(keycode: Key) -> bool:
	match keycode:
		KEY_Z, KEY_BACKSPACE, KEY_U:
			action_requested.emit("undo", {})
			return true
	var tube: int = tube_for_key(keycode)
	if tube >= 0 and tube < _tube_total:
		_press_tube(tube)
		return true
	return false


static func tube_for_key(keycode: Key) -> int:
	if keycode >= KEY_1 and keycode <= KEY_7:
		return int(keycode - KEY_1)
	return -1
