class_name BalanceView
extends PuzzleView
var _weight_label: Label
var _rows: Array[Label] = []
var _adds: Array[Button] = []
var _removes: Array[Button] = []
const MATERIALS: Array[String] = ["Madeira · 1", "Pedra · 2", "Cristal · 3"]


func _ready() -> void:
	_weight_label = label("", 27)
	add_child(_weight_label)
	for i: int in 3:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		add_child(row)
		var minus: Button = button("−", func() -> void: action_requested.emit("remove", {"material": i}), Vector2(78, 74))
		var text: Label = label(MATERIALS[i], 20)
		text.custom_minimum_size.x = 224
		var plus: Button = button("+", func() -> void: action_requested.emit("add", {"material": i}), Vector2(78, 74))
		row.add_child(minus)
		row.add_child(text)
		row.add_child(plus)
		_removes.append(minus)
		_rows.append(text)
		_adds.append(plus)


func set_board(state: Dictionary) -> void:
	var total: int = SafeConvert.as_int(state.get("total", 0), 0)
	var target: int = SafeConvert.as_int(state.get("target", 6), 6)
	_weight_label.text = "%d  %s  %d" % [total, "=" if total == target else ("<" if total < target else ">"), target]
	var rounds: int = SafeConvert.as_int(state.get("rounds", 1), 1)
	if rounds > 1:
		_weight_label.text += " · alvo %d de %d" % [
			SafeConvert.as_int(state.get("round", 1), 1), rounds]
	var feedback: String = SafeConvert.as_string(state.get("feedback", ""), "")
	if not feedback.is_empty():
		_weight_label.text += "\n" + feedback
	var placed: Array = SafeConvert.as_array(state.get("placed", []))
	var stock: Array = SafeConvert.as_array(state.get("stock", []))
	if placed.size() != 3 or stock.size() != 3:
		return
	for i: int in 3:
		var count: int = SafeConvert.as_int(placed[i], 0)
		var left: int = SafeConvert.as_int(stock[i], 0) - count
		_rows[i].text = "%s\nNo prato: %d · reserva: %d" % [MATERIALS[i], count, left]
		_adds[i].disabled = left <= 0
		_removes[i].disabled = count <= 0
