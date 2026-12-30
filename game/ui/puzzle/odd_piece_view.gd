class_name OddPieceView
extends PuzzleView
## Apresentação do MP11: conjunto inteiro visível de uma vez, cada
## peça com glifo grande + número e nome, cor uniforme (a regra é
## de forma/atributo, nunca de cor). Tocar numa peça responde a
## rodada atual; o feedback da rodada anterior, com a regra
## explicada, fica visível acima da grade da rodada nova.

## Trava local curta após responder: um toque duplo acidental não
## responde a rodada seguinte sem querer. Só vale neste cliente;
## em rede, cada jogador tem a sua e o servidor serializa.
const ANSWER_LOCK_MSEC: int = 400

var _status: Label
var _grid: GridContainer
var _feedback: Label
var _tiles: Array[Button] = []
var _glyph_labels: Array[Label] = []
var _name_labels: Array[Label] = []
var _round: int = 1
var _ignore_until_msec: int = 0


func _ready() -> void:
	_status = label("", 17)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	_feedback = label("", 15)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_feedback)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	add_child(_grid)
	var hint: Label = label("Leia da esquerda para a direita, de cima para baixo.", 13)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(hint)


func set_board(state: Dictionary) -> void:
	_round = maxi(1, SafeConvert.as_int(state.get("round"), 1))
	var items: Array = SafeConvert.as_array(state.get("items", []))
	if items.size() != _tiles.size():
		for child: Node in _grid.get_children():
			child.free()
		_tiles.clear()
		_glyph_labels.clear()
		_name_labels.clear()
		for i: int in items.size():
			_make_tile(i)
	_status.text = "Rodada %d · Acertos: %d de %d · Respostas: %d (erros: %d)" % [
		_round, SafeConvert.as_int(state.get("hits"), 0),
		SafeConvert.as_int(state.get("rounds_needed"), 3),
		SafeConvert.as_int(state.get("answers_used"), 0),
		SafeConvert.as_int(state.get("mistakes"), 0)]
	_feedback.text = SafeConvert.as_string(state.get("feedback"), "")
	_feedback.visible = not _feedback.text.is_empty()
	for i: int in _tiles.size():
		var entry: Dictionary = SafeConvert.as_dict(
			items[i] if i < items.size() else {})
		var glyph: String = SafeConvert.as_string(entry.get("glyph"), "?")
		var item_name: String = SafeConvert.as_string(entry.get("name"), "Peça")
		_glyph_labels[i].text = glyph
		# Contagem repete o símbolo: fonte menor para caber na peça.
		_glyph_labels[i].add_theme_font_size_override("font_size",
			40 if glyph.length() <= 1 else (34 if glyph.length() == 2
			else (30 if glyph.length() == 3 else 26)))
		_name_labels[i].text = "%d · %s" % [i + 1, item_name]
		_tiles[i].tooltip_text = "Peça %d: %s. Toque se ela quebra a regra." \
			% [i + 1, item_name]


func _make_tile(index: int) -> void:
	var tile := Button.new()
	tile.custom_minimum_size = Vector2(132, 100)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	MedievalUI.style_button(tile, MedievalUI.WOOD, 20)
	tile.pressed.connect(func() -> void: _press(index))
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Sobe o conjunto glifo+nome: sem isso o nome cola na borda
	# inferior da peça (altura de linha da fonte do glifo).
	box.offset_top = -10.0
	box.offset_bottom = -10.0
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(box)
	var glyph_label := Label.new()
	glyph_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	glyph_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MedievalUI.style_label(glyph_label, 40, MedievalUI.GOLD)
	box.add_child(glyph_label)
	var name_label := Label.new()
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MedievalUI.style_label(name_label, 14, MedievalUI.PARCHMENT)
	box.add_child(name_label)
	_grid.add_child(tile)
	_tiles.append(tile)
	_glyph_labels.append(glyph_label)
	_name_labels.append(name_label)


func _press(index: int) -> void:
	var now: int = Time.get_ticks_msec()
	if now < _ignore_until_msec:
		return
	_ignore_until_msec = now + ANSWER_LOCK_MSEC
	action_requested.emit("choose", {"item": index, "round": _round})
