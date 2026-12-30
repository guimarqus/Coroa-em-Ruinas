class_name CrownFitSession
extends PuzzleSession
## Grade discreta; animações e arraste não participam da regra.

const WIDTH: int = 4
const HEIGHT: int = 3
## Layouts por dificuldade (parâmetro "layout"): 1 = coroa 4×3 com
## 3 fragmentos; 2 = moldura 5×3 com 4; 3 = moldura 6×3 com 5.
## Todos têm encaixe exato conferido em teste (busca independente).
const LAYOUTS: Dictionary = {
	2: {"width": 5, "height": 3, "shapes": [
		[[0, 0], [0, 1], [0, 2], [1, 2]],
		[[0, 0], [0, 1], [0, 2], [1, 2]],
		[[0, 0], [1, 0], [0, 1], [1, 1]],
		[[0, 0], [0, 1], [0, 2]]]},
	3: {"width": 6, "height": 3, "shapes": [
		[[0, 0], [0, 1], [0, 2], [1, 2]],
		[[0, 0], [1, 0], [2, 0], [1, 1]],
		[[0, 0], [1, 0], [0, 1], [1, 1]],
		[[0, 0], [0, 1], [0, 2]],
		[[0, 0], [0, 1], [0, 2]]]},
}
var width: int = WIDTH
var height: int = HEIGHT
var mask: Array[int] = [0, 3, 4, 5, 6, 7, 8, 9, 10, 11]
var shapes: Array = [[[0, 0], [0, 1], [0, 2]], [[0, 0], [0, 1], [0, 2]],
	[[0, 0], [1, 0], [0, 1], [1, 1]]]
var placements: Array = [null, null, null]


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition, puzzle_seed)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	var layout: Dictionary = SafeConvert.as_dict(
		LAYOUTS.get(clampi(SafeConvert.as_int(params.get("layout", 1), 1), 1, 3), {}))
	if not layout.is_empty():
		width = int(layout["width"])
		height = int(layout["height"])
		shapes = (layout["shapes"] as Array).duplicate(true)
		mask = []
		for cell: int in width * height:
			mask.append(cell)
		placements = []
		for i: int in shapes.size():
			placements.append(null)


static func rotated_cells(shape: Array, turns: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var min_x: int = 100
	var min_y: int = 100
	for point: Array in shape:
		var p := Vector2i(int(point[0]), int(point[1]))
		for turn: int in turns % 4:
			p = Vector2i(-p.y, p.x)
		min_x = mini(min_x, p.x)
		min_y = mini(min_y, p.y)
		result.append(p)
	for i: int in result.size():
		result[i] -= Vector2i(min_x, min_y)
	return result


func occupied(except_piece: int = -1) -> Array[int]:
	var result: Array[int] = []
	for i: int in placements.size():
		if i == except_piece or placements[i] == null:
			continue
		var placement: Dictionary = placements[i]
		for p: Vector2i in rotated_cells(shapes[i], int(placement["rotation"])):
			result.append((p.y + int(placement["y"])) * width + p.x + int(placement["x"]))
	return result


func apply_action(action: String, payload: Dictionary) -> bool:
	if action not in ["place", "return"] or not PuzzleRun.valid_integer(payload.get("piece"), 0, shapes.size() - 1):
		return false
	var i: int = int(payload["piece"])
	if action == "return":
		if placements[i] == null:
			return false
		placements[i] = null
	else:
		if not PuzzleRun.valid_integer(payload.get("x"), 0, width - 1) or not PuzzleRun.valid_integer(payload.get("y"), 0, height - 1) or not PuzzleRun.valid_integer(payload.get("rotation"), 0, 3):
			return false
		var taken: Array[int] = occupied(i)
		for p: Vector2i in rotated_cells(shapes[i], int(payload["rotation"])):
			p += Vector2i(int(payload["x"]), int(payload["y"]))
			var cell: int = p.y * width + p.x
			if p.x >= width or p.y >= height or cell not in mask or cell in taken:
				return false
		placements[i] = {"x": int(payload["x"]), "y": int(payload["y"]), "rotation": int(payload["rotation"])}
	progress = occupied().size()
	solved = progress == mask.size() and not placements.has(null)
	return true


func reset() -> void:
	super()
	placements = []
	for i: int in shapes.size():
		placements.append(null)


func board_state() -> Dictionary:
	return {"width": width, "height": height, "mask": mask.duplicate(),
		"shapes": shapes.duplicate(true), "placements": placements.duplicate(true)}
