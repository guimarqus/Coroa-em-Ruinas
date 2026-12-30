class_name PuzzleView
extends VBoxContainer
signal action_requested(action: String, payload: Dictionary)


func set_board(_state: Dictionary) -> void:
	pass


func button(caption: String, callback: Callable, minimum: Vector2 = Vector2(90, 60)) -> Button:
	var result := Button.new()
	result.text = caption
	result.custom_minimum_size = minimum
	MedievalUI.style_button(result, MedievalUI.WOOD, 21)
	result.pressed.connect(callback)
	return result


func label(caption: String, font_size: int = 22) -> Label:
	var result := Label.new()
	result.text = caption
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalUI.style_label(result, font_size, MedievalUI.PARCHMENT)
	return result
