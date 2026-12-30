class_name MirrorsSession
extends PuzzleSession
## MP07 — Espelhos da Lua (especificação §4): dirigir o feixe da fonte
## ao cristal alternando espelhos diagonais. Grade lógica 4×4, níveis
## curados com solução conhecida; o feixe é recalculado só quando um
## espelho muda. Orientação 0 = "/", 1 = "\".

const SIZE: int = 4
const STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
## Reflexão por direção de entrada (N/E/S/O) para cada diagonal.
const REFLECT: Array = [[1, 0, 3, 2], [3, 2, 1, 0]]
## Níveis curados: fonte, direção, alvo, espelhos (célula -> orientação
## inicial; a solução é alternar todos), obstáculos.
const LAYOUTS: Array[Dictionary] = [
	{"source": 8, "dir": 1, "target": 3,
		"mirrors": {10: 1, 2: 1}, "obstacles": [5, 15]},
	{"source": 0, "dir": 1, "target": 12,
		"mirrors": {3: 0, 15: 1}, "obstacles": [5, 10]},
	{"source": 13, "dir": 0, "target": 0,
		"mirrors": {5: 0, 4: 0}, "obstacles": [2, 11, 14]},
]

## Layouts 5×5 (média: 3 espelhos; difícil: 4 espelhos e mais
## pedras). Solução = alternar todos os espelhos, como no fácil;
## conferidos em teste por simulação do feixe.
const LAYOUTS_MEDIUM: Array[Dictionary] = [
	{"source": 10, "dir": 1, "target": 24,
		"mirrors": {12: 1, 2: 1, 4: 0}, "obstacles": [0, 16, 22]},
	{"source": 14, "dir": 3, "target": 20,
		"mirrors": {12: 0, 2: 0, 0: 1}, "obstacles": [4, 18, 22]},
]
const LAYOUTS_HARD: Array[Dictionary] = [
	{"source": 0, "dir": 2, "target": 21,
		"mirrors": {15: 0, 18: 1, 8: 0, 6: 1}, "obstacles": [2, 4, 9, 24]},
	{"source": 4, "dir": 2, "target": 23,
		"mirrors": {19: 1, 16: 0, 6: 1, 8: 0}, "obstacles": [0, 2, 5, 20]},
]

var size: int = SIZE
var layout: Dictionary
var mirrors: Dictionary = {}
var initial: Dictionary = {}
var beam: Array[int] = []


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition, puzzle_seed)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	var level: int = clampi(SafeConvert.as_int(params.get("level", 1), 1), 1, 3)
	var pool: Array[Dictionary] = LAYOUTS
	if level == 2:
		pool = LAYOUTS_MEDIUM
		size = 5
	elif level == 3:
		pool = LAYOUTS_HARD
		size = 5
	layout = pool[absi(puzzle_seed) % pool.size()]
	initial = (layout["mirrors"] as Dictionary).duplicate()
	mirrors = initial.duplicate()
	_trace()


func apply_action(action: String, payload: Dictionary) -> bool:
	if action != "toggle" or not PuzzleRun.valid_integer(payload.get("cell"), 0, size * size - 1):
		return false
	var cell: int = int(payload["cell"])
	if not mirrors.has(cell):
		return false
	mirrors[cell] = 1 - int(mirrors[cell])
	_trace()
	return true


func _trace() -> void:
	beam = [int(layout["source"])]
	var cell: int = int(layout["source"])
	var direction: int = int(layout["dir"])
	var visited: Dictionary = {}
	solved = false
	while true:
		var state_key: String = "%d:%d" % [cell, direction]
		if visited.has(state_key):
			break
		visited[state_key] = true
		var next_pos: Vector2i = Vector2i(cell % size, cell / size) + STEPS[direction]
		if next_pos.x < 0 or next_pos.y < 0 or next_pos.x >= size or next_pos.y >= size:
			break
		var next: int = next_pos.y * size + next_pos.x
		if next in (layout["obstacles"] as Array):
			break
		beam.append(next)
		cell = next
		if cell == int(layout["target"]):
			solved = true
			break
		if mirrors.has(cell):
			direction = int(REFLECT[int(mirrors[cell])][direction])
	progress = 1 if solved else 0


func reset() -> void:
	super()
	mirrors = initial.duplicate()
	_trace()


func board_state() -> Dictionary:
	var mirror_list: Array[Dictionary] = []
	for cell: int in mirrors:
		mirror_list.append({"cell": cell, "orientation": int(mirrors[cell])})
	return {"size": size, "source": int(layout["source"]),
		"source_dir": int(layout["dir"]), "target": int(layout["target"]),
		"mirrors": mirror_list, "obstacles": (layout["obstacles"] as Array).duplicate(),
		"beam": beam.duplicate()}
