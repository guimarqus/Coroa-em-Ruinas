class_name BalanceSession
extends PuzzleSession
## Pesos lógicos: independentes das massas físicas da arena.
## Dificuldade por parâmetros: estoque, faixa do alvo e rodadas
## (difícil = balança dupla: dois alvos em sequência, prato limpo
## entre eles). Alvo sempre derivado de subconjunto do estoque,
## nunca insolúvel.

var weights: Array[int] = [1, 2, 3]
var stock: Array[int] = [3, 2, 1]
var placed: Array[int] = [0, 0, 0]
var target: int = 6
var targets: Array[int] = [6]
var round_index: int = 0
var feedback: String = ""
var exact_pieces: int = 0


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition, puzzle_seed)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	var stock_param: Array = SafeConvert.as_array(params.get("stock", []))
	if stock_param.size() == 3:
		for i: int in 3:
			stock[i] = clampi(SafeConvert.as_int(stock_param[i], stock[i]), 0, 6)
	var target_min: int = clampi(SafeConvert.as_int(
		params.get("target_min", 5), 5), 1, 30)
	var target_max: int = clampi(SafeConvert.as_int(
		params.get("target_max", 9), 9), target_min, 30)
	var rounds: int = clampi(SafeConvert.as_int(
		params.get("rounds", 1), 1), 1, 3)
	exact_pieces = clampi(SafeConvert.as_int(
		params.get("exact_pieces", 0), 0), 0, 9)
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	targets = []
	var guard: int = 0
	while targets.size() < rounds and guard < 200:
		guard += 1
		var candidate: int = 0
		var pieces: int = 0
		for i: int in 3:
			var count: int = rng.randi_range(0, stock[i])
			pieces += count
			candidate += weights[i] * count
		if exact_pieces > 0 and pieces != exact_pieces:
			continue
		if candidate < target_min or candidate > target_max:
			continue
		if candidate in targets:
			continue
		targets.append(candidate)
	if targets.is_empty():
		targets = [clampi(6, target_min, target_max)]
	target = targets[0]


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
	feedback = ""
	var pieces_placed: int = placed[0] + placed[1] + placed[2]
	if progress == target and exact_pieces > 0 and pieces_placed != exact_pieces:
		feedback = "Peso certo, mas são %d peças — use exatamente %d." % [
			pieces_placed, exact_pieces]
	elif progress == target:
		if round_index + 1 < targets.size():
			round_index += 1
			target = targets[round_index]
			placed = [0, 0, 0]
			progress = 0
			feedback = "Primeiro alvo equilibrado! Agora o segundo."
		else:
			solved = true
	return true


func reset() -> void:
	super()
	placed = [0, 0, 0]
	round_index = 0
	target = targets[0]
	feedback = ""


func board_state() -> Dictionary:
	return {"weights": weights.duplicate(), "stock": stock.duplicate(),
		"placed": placed.duplicate(), "target": target, "total": total(),
		"round": round_index + 1, "rounds": targets.size(),
		"exact_pieces": exact_pieces, "feedback": feedback}
