class_name LostGravitySession
extends PuzzleSession
## MP14 — Gravidade Perdida (especificação §4): levar o cristal (◆)
## à saída (★) mudando a direção da gravidade num tabuleiro com
## pedras (▣) e poços (○). Cada seta escolhida faz o cristal
## deslizar em linha reta até uma pedra ou a borda; a saída é um
## ponto de parada (regra explícita: parar na saída vence, mesmo que
## o caminho continuasse além dela). Deslizar para dentro de um poço
## devolve o cristal ao início (◇) sem falhar o puzzle — só conta a
## mudança de gravidade. Encostar de imediato numa pedra/borda não
## conta mudança (feedback aceito e sincronizado, como a parede do
## MP09). O resultado é lógico e determinístico: nenhuma dependência
## da física de frame; a vista só mostra o rastro do deslize.
##
## Fácil (definição atual): 6×5, 6 pedras, 1 poço, sem limite de
## mudanças. Médio/difícil são parâmetros da definição ainda não
## selecionados em jogo: médio 7×6 com mais pedras/poços; difícil
## acrescenta o limite de mudanças (move_limit_percent sobre o
## comprimento da solução + folga, nunca abaixo de solução + 4 —
## limite só em nível avançado, como pede a especificação). Esgotar
## o limite falha o puzzle sem bloquear a campanha.
## Prêmio: +300 pontos (reward_kind "points", como MP10/MP11/MP13).
## A especificação pede "benefício arcano, não alterar gravidade da
## arena sem aprovação": sem aprovação para mexer na gravidade da
## arena (e o Tempo Arcano do MP06 já cobre queda lenta), o benefício
## é o bônus de pontos compartilhado — decisão registrada no plano.
##
## Geração determinística por seed: sorteia início, saída, pedras e
## poços e valida por BFS sobre estados posição+gravidade (poço =
## retorno ao início, nunca parte de uma solução mínima); exige
## solução entre min_solution e max_solution mudanças, para não ser
## trivial nem longa demais. A solução da BFS é privada: nunca vai
## ao estado público, como a seed. O tabuleiro é público (visível).

const STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const DIRECTION_NAMES: Array[String] = ["cima", "direita", "baixo", "esquerda"]
const MAX_ATTEMPTS: int = 512

var columns: int = 6
var rows: int = 5
## 1 = pedra (bloqueia o deslize), 0 = livre. Índice = y*columns+x.
var walls: Array[int] = []
## 1 = poço (deslizar para dentro devolve o cristal ao início).
var pits: Array[int] = []
var start_cell: int = 0
var exit_cell: int = 0
var crystal_cell: int = 0
## Direção atual da gravidade (0 cima, 1 direita, 2 baixo, 3 esquerda).
var gravity: int = 2
var moves_used: int = 0
## 0 = sem limite (fácil/médio).
var move_limit: int = 0
var falls: int = 0
## Células atravessadas no último deslize (rastro visual público).
var last_path: Array[int] = []
var feedback: String = ""
var _solution: Array[int] = []
var _walls_wanted: int = 6
var _pits_wanted: int = 1
var _min_solution: int = 3
var _max_solution: int = 8
var _limit_percent: int = 0
var _limit_bonus: int = 4


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	columns = clampi(SafeConvert.as_int(params.get("columns", 6), 6), 5, 7)
	rows = clampi(SafeConvert.as_int(params.get("rows", 5), 5), 4, 6)
	_walls_wanted = clampi(SafeConvert.as_int(params.get("walls", 6), 6), 0, 14)
	_pits_wanted = clampi(SafeConvert.as_int(params.get("pits", 1), 1), 0, 4)
	_min_solution = clampi(SafeConvert.as_int(params.get("min_solution", 3), 3), 1, 12)
	_max_solution = clampi(SafeConvert.as_int(params.get("max_solution", 8), 8),
		_min_solution, 16)
	_limit_percent = clampi(SafeConvert.as_int(
		params.get("move_limit_percent", 0), 0), 0, 400)
	_limit_bonus = clampi(SafeConvert.as_int(params.get("move_limit_bonus", 4), 4), 0, 20)
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	var adopted: bool = false
	for attempt: int in MAX_ATTEMPTS:
		if _adopt(_generate(rng)):
			adopted = true
			break
	if not adopted:
		# Fallback fixo e válido: geração nunca trava nem entrega
		# tabuleiro insolúvel, mesmo com parâmetros extremos.
		_adopt(_fallback())
	reset()
	attempts = 1


## Sorteia início/saída/pedras/poços e valida pela BFS. Retorna {}
## quando o sorteio não serve (insolúvel, trivial ou longo demais).
func _generate(rng: RandomNumberGenerator) -> Dictionary:
	var cell_count: int = columns * rows
	var cells: Array[int] = []
	for cell: int in cell_count:
		cells.append(cell)
	_shuffle(cells, rng)
	var start: int = cells[0]
	var exit_at: int = cells[1]
	if _distance(start, exit_at) < 4:
		return {}
	var layout_walls: Array[int] = []
	layout_walls.resize(cell_count)
	layout_walls.fill(0)
	var layout_pits: Array[int] = []
	layout_pits.resize(cell_count)
	layout_pits.fill(0)
	var cursor: int = 2
	for i: int in _walls_wanted:
		layout_walls[cells[cursor]] = 1
		cursor += 1
	for i: int in _pits_wanted:
		layout_pits[cells[cursor]] = 1
		cursor += 1
	var solution: Array[int] = solve_path(columns, rows, layout_walls,
		layout_pits, start, exit_at)
	if solution.size() < _min_solution or solution.size() > _max_solution:
		return {}
	return {"walls": layout_walls, "pits": layout_pits, "start": start,
		"exit": exit_at, "solution": solution}


## Layout de emergência determinístico: início no canto inferior
## esquerdo, saída no superior direito e uma pedra sob a saída —
## direita, cima (para sob a pedra), esquerda, cima, direita.
func _fallback() -> Dictionary:
	var cell_count: int = columns * rows
	var layout_walls: Array[int] = []
	layout_walls.resize(cell_count)
	layout_walls.fill(0)
	var layout_pits: Array[int] = []
	layout_pits.resize(cell_count)
	layout_pits.fill(0)
	var start: int = (rows - 1) * columns
	var exit_at: int = columns - 1
	layout_walls[columns + columns - 1] = 1
	return {"walls": layout_walls, "pits": layout_pits, "start": start,
		"exit": exit_at, "solution": solve_path(columns, rows,
			layout_walls, layout_pits, start, exit_at)}


## Fixa o layout, calcula o limite e prova a solução jogando-a.
func _adopt(layout: Dictionary) -> bool:
	if layout.is_empty():
		return false
	walls.assign(layout["walls"])
	pits.assign(layout["pits"])
	start_cell = int(layout["start"])
	exit_cell = int(layout["exit"])
	_solution.assign(layout["solution"])
	if _solution.is_empty():
		return false
	move_limit = 0
	if _limit_percent > 0:
		move_limit = maxi(ceili(_solution.size() * _limit_percent / 100.0) \
			+ _limit_bonus, _solution.size() + 4)
	reset()
	for direction: int in _solution:
		if not apply_action("gravity", {"direction": direction}):
			return false
	var solution_wins: bool = solved \
		and (move_limit == 0 or moves_used <= move_limit)
	reset()
	attempts = 1
	return solution_wins


func apply_action(action: String, payload: Dictionary) -> bool:
	if solved or failed or action != "gravity" \
			or not PuzzleRun.valid_integer(payload.get("direction"), 0, 3):
		return false
	var direction: int = int(payload["direction"])
	gravity = direction
	var result: Array[int] = slide(columns, rows, walls, pits,
		crystal_cell, direction, exit_cell)
	var end_cell: int = result[0]
	var fell: bool = result[1] == 1
	last_path.assign(result.slice(2))
	if end_cell == crystal_cell and not fell:
		feedback = "Pedra ▣ ou borda logo ali: o cristal não desliza para %s (sem gastar mudança)." \
			% DIRECTION_NAMES[direction]
		return true
	moves_used += 1
	progress = moves_used
	if fell:
		falls += 1
		crystal_cell = start_cell
		gravity = 2
		feedback = "O cristal caiu no poço ○ e voltou ao início ◇. Tente outra gravidade!"
	elif end_cell == exit_cell:
		crystal_cell = end_cell
		solved = true
		feedback = "✦ O cristal parou na saída ★ em %d mudanças de gravidade!" % moves_used
		return true
	else:
		crystal_cell = end_cell
		feedback = "Gravidade para %s: o cristal deslizou até parar. Saída ★ é ponto de parada." \
			% DIRECTION_NAMES[direction]
	if move_limit > 0 and moves_used >= move_limit:
		failed = true
		feedback = "Limite de %d mudanças esgotado. A torre continua!" % move_limit
	return true


func reset() -> void:
	super()
	crystal_cell = start_cell
	gravity = 2
	moves_used = 0
	progress = 0
	falls = 0
	last_path = []
	feedback = "Escolha uma seta: o cristal ◆ desliza até uma pedra ▣ ou a borda. Pare na saída ★."


func sequence_length() -> int:
	return move_limit


func board_state() -> Dictionary:
	return {"columns": columns, "rows": rows, "walls": walls.duplicate(),
		"pits": pits.duplicate(), "start": start_cell, "exit": exit_cell,
		"crystal": crystal_cell, "gravity": gravity,
		"moves_used": moves_used, "move_limit": move_limit,
		"moves_left": move_limit - moves_used if move_limit > 0 else -1,
		"falls": falls, "last_path": last_path.duplicate(),
		"feedback": feedback}


func cell_pos(cell: int) -> Vector2i:
	return Vector2i(cell % columns, cell / columns)


func _distance(a: int, b: int) -> int:
	return absi(a % columns - b % columns) + absi(a / columns - b / columns)


func _shuffle(values: Array[int], rng: RandomNumberGenerator) -> void:
	for i: int in range(values.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: int = values[i]
		values[i] = values[j]
		values[j] = swap


static func neighbor_of(cell: int, direction: int, p_columns: int,
		p_rows: int) -> int:
	var pos := Vector2i(cell % p_columns, cell / p_columns) + STEPS[direction]
	if pos.x < 0 or pos.y < 0 or pos.x >= p_columns or pos.y >= p_rows:
		return -1
	return pos.y * p_columns + pos.x


## Deslize lógico: avança até pedra/borda; a saída para o cristal
## (mesmo com caminho além); poço no caminho derruba antes de parar.
## Retorna [célula_final, caiu(0/1), células atravessadas...]. Sem
## movimento (pedra/borda imediata) a célula final é a de origem.
static func slide(p_columns: int, p_rows: int, p_walls: Array[int],
		p_pits: Array[int], from_cell: int, direction: int,
		p_exit_cell: int) -> Array[int]:
	var result: Array[int] = [from_cell, 0]
	var cell: int = from_cell
	while true:
		var next: int = neighbor_of(cell, direction, p_columns, p_rows)
		if next < 0 or p_walls[next] == 1:
			break
		cell = next
		result.append(cell)
		if cell == p_exit_cell:
			break
		if p_pits[cell] == 1:
			result[1] = 1
			break
	result[0] = cell
	return result


## BFS sobre estados posição+gravidade: cada ação escolhe uma
## direção e desliza; poço devolve ao início (nunca encurta uma
## solução mínima, mas o estado é modelado). Retorna as direções da
## solução mais curta, ou [] se a saída for inalcançável.
static func solve_path(p_columns: int, p_rows: int, p_walls: Array[int],
		p_pits: Array[int], from_cell: int, to_cell: int) -> Array[int]:
	var cell_count: int = p_columns * p_rows
	var parent: Array[int] = []
	parent.resize(cell_count * 4)
	parent.fill(-2)
	var start_state: int = from_cell * 4 + 2
	parent[start_state] = -1
	var queue: Array[int] = [start_state]
	var cursor: int = 0
	var goal_state: int = -1
	while cursor < queue.size():
		var state: int = queue[cursor]
		cursor += 1
		var cell: int = state / 4
		if cell == to_cell:
			goal_state = state
			break
		for direction: int in 4:
			var result: Array[int] = slide(p_columns, p_rows, p_walls,
				p_pits, cell, direction, to_cell)
			var end_cell: int = result[0]
			if result[1] == 1:
				end_cell = from_cell
			if end_cell == cell:
				continue
			var next_state: int = end_cell * 4 + direction
			if parent[next_state] == -2:
				parent[next_state] = state * 4 + direction
				queue.append(next_state)
	if goal_state < 0:
		return []
	var reversed: Array[int] = []
	var state: int = goal_state
	while parent[state] >= 0:
		reversed.append(parent[state] % 4)
		state = parent[state] / 4
	reversed.reverse()
	return reversed
