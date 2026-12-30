class_name CrownFitSession
extends PuzzleSession
## Grade discreta; animações e arraste não participam da regra.

const WIDTH: int = 4
const HEIGHT: int = 3
var mask: Array[int] = [0, 3, 4, 5, 6, 7, 8, 9, 10, 11]
var shapes: Array = [[[0, 0], [0, 1], [0, 2]], [[0, 0], [0, 1], [0, 2]],
	[[0, 0], [1, 0], [0, 1], [1, 1]]]
var placements: Array = [null, null, null]


func _init(p_definition: PuzzleDefinition, _puzzle_seed: int = 0) -> void:
	super(p_definition)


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
			result.append((p.y + int(placement["y"])) * WIDTH + p.x + int(placement["x"]))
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
		if not PuzzleRun.valid_integer(payload.get("x"), 0, WIDTH - 1) or not PuzzleRun.valid_integer(payload.get("y"), 0, HEIGHT - 1) or not PuzzleRun.valid_integer(payload.get("rotation"), 0, 3):
			return false
		var taken: Array[int] = occupied(i)
		for p: Vector2i in rotated_cells(shapes[i], int(payload["rotation"])):
			p += Vector2i(int(payload["x"]), int(payload["y"]))
			var cell: int = p.y * WIDTH + p.x
			if p.x >= WIDTH or p.y >= HEIGHT or cell not in mask or cell in taken:
				return false
		placements[i] = {"x": int(payload["x"]), "y": int(payload["y"]), "rotation": int(payload["rotation"])}
	progress = occupied().size()
	solved = progress == mask.size() and not placements.has(null)
	return true


func reset() -> void:
	super()
	placements = [null, null, null]


func board_state() -> Dictionary:
	return {"width": WIDTH, "height": HEIGHT, "mask": mask.duplicate(),
		"shapes": shapes.duplicate(true), "placements": placements.duplicate(true)}
