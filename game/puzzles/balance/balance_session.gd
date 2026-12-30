class_name BalanceSession
extends PuzzleSession
## Pesos lógicos: independentes das massas físicas da arena.

var weights: Array[int] = [1, 2, 3]
var stock: Array[int] = [3, 2, 1]
var placed: Array[int] = [0, 0, 0]
var target: int = 6


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	# Alvo derivado de um subconjunto disponível, nunca insolúvel.
	target = rng.randi_range(0, 2) + 2 * rng.randi_range(1, 2) + 3


func total() -> int:
	var result: int = 0
	for i: int in weights.size():
		result += weights[i] * placed[i]
	return result


func apply_action(action: String, payload: Dictionary) -> bool:
	if action not in ["add", "remove"] or not PuzzleRun.valid_integer(payload.get("material"), 0, 2):
		return false
	var i: int = int(payload["material"])
	if action == "add" and placed[i] < stock[i]:
		placed[i] += 1
	elif action == "remove" and placed[i] > 0:
		placed[i] -= 1
	else:
		return false
	progress = total()
	solved = progress == target
	return true


func reset() -> void:
	super()
	placed = [0, 0, 0]


func board_state() -> Dictionary:
	return {"weights": weights.duplicate(), "stock": stock.duplicate(),
		"placed": placed.duplicate(), "target": target, "total": total()}
