class_name MazeSession
extends PuzzleSession
## MP09 — Labirinto Arcano (especificação §4): conduzir a esfera
## (●) da entrada à saída (★) de uma grade com paredes, um movimento
## por célula. Parede e porta trancada impedem o avanço SEM consumir
## movimento (a ação é aceita e devolve feedback, para a rede
## sincronizar a explicação; o limite só conta passos dados).
##
## Fácil (definição atual): caminho simples, sem limite de
## movimentos. Médio/difícil são parâmetros da definição ainda não
## selecionados em jogo: médio liga o limite de movimentos
## (move_limit_percent sobre o comprimento da solução + folga, nunca
## abaixo de solução + 4, para não frustrar); difícil acrescenta
## chave (⚷) e porta (▣) com mais caminhos alternativos (braid).
## Esgotar o limite falha o puzzle sem bloquear a campanha.
## Prêmio: Visão do futuro (revelar próximas peças), implementado na
## simulação (reward_kind "reveal_next").
##
## Geração determinística por seed: labirinto perfeito (backtracker)
## com braid limitado, conectado por construção e conferido por BFS;
## com chave, a BFS valida estados posição+inventário e exige que a
## saída seja inalcançável sem a chave (a porta realmente fecha o
## caminho). A solução da BFS é privada: nunca vai ao estado
## público, como a seed. Paredes são públicas (o labirinto é visível).

const STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const MAX_ATTEMPTS: int = 128

var columns: int = 7
var rows: int = 5
## Bitmask de paredes por célula (bit d = parede na direção d).
var walls: Array[int] = []
var start_cell: int = 0
var exit_cell: int = 0
var player_cell: int = 0
var key_cell: int = -1
var door_cell: int = -1
var has_key: bool = false
var moves_used: int = 0
## 0 = sem limite (fácil).
var move_limit: int = 0
var visited: Array[int] = []
var feedback: String = ""
var _solution: Array[int] = []
var _keys_wanted: int = 0
var _braid_percent: int = 20
var _limit_percent: int = 0
var _limit_bonus: int = 4
var _attempts_used: int = 0


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	columns = clampi(SafeConvert.as_int(params.get("columns", 7), 7), 5, 8)
	rows = clampi(SafeConvert.as_int(params.get("rows", 5), 5), 4, 6)
	_keys_wanted = clampi(SafeConvert.as_int(params.get("keys", 0), 0), 0, 1)
	_braid_percent = clampi(SafeConvert.as_int(params.get("braid_percent", 20), 20), 0, 60)
	_limit_percent = clampi(SafeConvert.as_int(params.get("move_limit_percent", 0), 0), 0, 400)
	_limit_bonus = clampi(SafeConvert.as_int(params.get("move_limit_bonus", 4), 4), 0, 20)
	start_cell = (rows - 1) * columns
	exit_cell = columns - 1
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	var adopted: bool = false
	for attempt: int in MAX_ATTEMPTS:
		_attempts_used = attempt + 1
		if _adopt(_generate(rng)):
			adopted = true
			break
	if not adopted:
		# Fallback fixo e válido: geração nunca trava nem entrega
		# labirinto insolúvel, mesmo com parâmetros extremos.
		_adopt(_fallback())
	reset()
	attempts = 1


## Labirinto perfeito + braid; com chave, posiciona porta/chave e
## valida o fechamento. Retorna {} quando o sorteio não serve.
func _generate(rng: RandomNumberGenerator) -> Dictionary:
	var cell_count: int = columns * rows
	var maze: Array[int] = []
	maze.resize(cell_count)
	maze.fill(15)
	var seen: Dictionary = {start_cell: true}
	var stack: Array[int] = [start_cell]
	while not stack.is_empty():
		var cell: int = stack[-1]
		var options: Array[int] = []
		for direction: int in 4:
			var next: int = _neighbor(cell, direction)
			if next >= 0 and not seen.has(next):
				options.append(direction)
		if options.is_empty():
			stack.pop_back()
			continue
		var direction: int = options[rng.randi_range(0, options.size() - 1)]
		var next: int = _neighbor(cell, direction)
		maze[cell] &= ~(1 << direction)
		maze[next] &= ~(1 << ((direction + 2) % 4))
		seen[next] = true
		stack.append(next)
	# Braid: abre algumas paredes internas (caminhos alternativos e
	# becos menos punitivos). A borda externa nunca abre.
	for cell: int in cell_count:
		for direction: int in [1, 2]:
			var next: int = _neighbor(cell, direction)
			if next >= 0 and maze[cell] & (1 << direction) \
					and rng.randi_range(1, 100) <= _braid_percent:
				maze[cell] &= ~(1 << direction)
				maze[next] &= ~(1 << ((direction + 2) % 4))
	return _finish_layout(maze, rng)


## Layout de emergência determinístico: serpentina por linhas, com
## conectores verticais alternados nas pontas.
func _fallback() -> Dictionary:
	var maze: Array[int] = []
	maze.resize(columns * rows)
	maze.fill(15)
	for y: int in rows:
		for x: int in columns - 1:
			var cell: int = y * columns + x
			maze[cell] &= ~(1 << 1)
			maze[cell + 1] &= ~(1 << 3)
		if y < rows - 1:
			var connector_x: int = columns - 1 if y % 2 == 0 else 0
			var cell: int = y * columns + connector_x
			maze[cell] &= ~(1 << 2)
			maze[cell + columns] &= ~(1 << 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 0
	var layout: Dictionary = _finish_layout(maze, rng)
	if layout.is_empty() and _keys_wanted > 0:
		# Sem posição válida de chave/porta na serpentina, entrega o
		# labirinto solucionável sem chave em vez de travar.
		layout = {"walls": maze, "key": -1, "door": -1,
			"solution": solve_path(columns, rows, maze, start_cell,
				exit_cell, -1, -1)}
	return layout


## Valida um labirinto (conectado, solução não trivial) e, se
## pedido, encaixa chave/porta. {} = rejeitado.
func _finish_layout(maze: Array[int], rng: RandomNumberGenerator) -> Dictionary:
	if flood_cells(columns, rows, maze, start_cell).size() != columns * rows:
		return {}
	var plain: Array[int] = solve_path(columns, rows, maze, start_cell,
		exit_cell, -1, -1)
	var manhattan: int = (columns - 1) + (rows - 1)
	if plain.size() < manhattan + 2:
		return {}
	if _keys_wanted == 0:
		return {"walls": maze, "key": -1, "door": -1, "solution": plain}
	# Porta sobre o caminho, na segunda metade; chave alcançável sem
	# atravessar a porta, preferencialmente fora do caminho.
	var path: Array[int] = [start_cell]
	var cursor: int = start_cell
	for direction: int in plain:
		cursor = _neighbor(cursor, direction)
		path.append(cursor)
	var door_options: Array[int] = []
	for i: int in range(path.size() * 2 / 5, path.size() - 1):
		door_options.append(path[i])
	_shuffle(door_options, rng)
	for door: int in door_options:
		# A porta precisa fechar de verdade: sem chave, sem saída.
		if not solve_path(columns, rows, maze, start_cell, exit_cell,
				-1, door).is_empty():
			continue
		var before_door: Array[int] = flood_cells(columns, rows, maze,
			start_cell, door)
		var key_options: Array[int] = []
		for cell: int in before_door:
			if cell != start_cell and cell != exit_cell \
					and _distance(cell, start_cell) >= 3:
				key_options.append(cell)
		key_options.sort_custom(func(a: int, b: int) -> bool:
			return (a in path) < (b in path))
		var head: Array[int] = key_options.slice(0, mini(8, key_options.size()))
		_shuffle(head, rng)
		for key: int in head:
			var solution: Array[int] = solve_path(columns, rows, maze,
				start_cell, exit_cell, key, door)
			if solution.size() >= manhattan + 2:
				return {"walls": maze, "key": key, "door": door,
					"solution": solution}
	return {}


## Fixa o layout, calcula o limite e prova a solução jogando-a.
func _adopt(layout: Dictionary) -> bool:
	if layout.is_empty():
		return false
	walls.assign(layout["walls"])
	key_cell = int(layout["key"])
	door_cell = int(layout["door"])
	_solution.assign(layout["solution"])
	if _solution.is_empty():
		return false
	move_limit = 0
	if _limit_percent > 0:
		move_limit = maxi(ceili(_solution.size() * _limit_percent / 100.0) \
			+ _limit_bonus, _solution.size() + 4)
	reset()
	for direction: int in _solution:
		if not apply_action("move", {"direction": direction}):
			return false
	var solution_wins: bool = solved \
		and (move_limit == 0 or moves_used <= move_limit)
	reset()
	attempts = 1
	return solution_wins


func apply_action(action: String, payload: Dictionary) -> bool:
	if solved or failed or action != "move" \
			or not PuzzleRun.valid_integer(payload.get("direction"), 0, 3):
		return false
	var direction: int = int(payload["direction"])
	var next: int = _neighbor(player_cell, direction)
	if next < 0 or walls[player_cell] & (1 << direction):
		feedback = "Parede! A esfera não avança — sem gastar movimento."
		return true
	if next == door_cell and not has_key:
		feedback = "Porta trancada ▣: pegue a chave ⚷ primeiro (sem gastar movimento)."
		return true
	player_cell = next
	moves_used += 1
	progress = moves_used
	if player_cell not in visited:
		visited.append(player_cell)
	if player_cell == key_cell and not has_key:
		has_key = true
		feedback = "⚷ Chave coletada! A porta ▣ já pode ser atravessada."
	elif player_cell == exit_cell and (key_cell < 0 or has_key):
		solved = true
		feedback = "✦ A esfera alcançou a saída em %d movimentos!" % moves_used
	elif move_limit > 0 and moves_used >= move_limit:
		failed = true
		feedback = "Limite de %d movimentos esgotado. A torre continua!" % move_limit
	elif player_cell == exit_cell:
		feedback = "A saída exige a chave ⚷ antes."
	else:
		feedback = _status_feedback()
	return true


func _status_feedback() -> String:
	if key_cell >= 0 and not has_key:
		return "Pegue a chave ⚷ e depois alcance a saída ★."
	if door_cell >= 0 and has_key:
		return "Atravesse a porta ▣ e alcance a saída ★."
	return "Conduza a esfera ● até a saída ★."


func reset() -> void:
	super()
	player_cell = start_cell
	has_key = false
	moves_used = 0
	progress = 0
	visited = [start_cell]
	feedback = _status_feedback()


func sequence_length() -> int:
	return move_limit


func board_state() -> Dictionary:
	return {"columns": columns, "rows": rows, "walls": walls.duplicate(),
		"start": start_cell, "exit": exit_cell, "player": player_cell,
		"key": key_cell, "door": door_cell, "has_key": has_key,
		"keys_total": 1 if key_cell >= 0 else 0,
		"moves_used": moves_used, "move_limit": move_limit,
		"moves_left": move_limit - moves_used if move_limit > 0 else -1,
		"visited": visited.duplicate(), "feedback": feedback}


func _neighbor(cell: int, direction: int) -> int:
	return neighbor_of(cell, direction, columns, rows)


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


## BFS sobre estados posição+inventário (sem chave / com chave).
## Porta só é atravessável com a chave; key_cell -1 = sem chave
## (porta, se houver, nunca abre). Retorna as direções da solução
## mais curta, ou [] se a saída for inalcançável.
static func solve_path(p_columns: int, p_rows: int, p_walls: Array[int],
		from_cell: int, to_cell: int, p_key_cell: int,
		p_door_cell: int) -> Array[int]:
	var cell_count: int = p_columns * p_rows
	var parent: Array[int] = []
	parent.resize(cell_count * 2)
	parent.fill(-2)
	var start_state: int = from_cell * 2 + (1 if from_cell == p_key_cell else 0)
	parent[start_state] = -1
	var queue: Array[int] = [start_state]
	var cursor: int = 0
	var goal_state: int = -1
	while cursor < queue.size():
		var state: int = queue[cursor]
		cursor += 1
		var cell: int = state / 2
		var holding: bool = state % 2 == 1
		if cell == to_cell and (p_key_cell < 0 or holding):
			goal_state = state
			break
		for direction: int in 4:
			if p_walls[cell] & (1 << direction):
				continue
			var next: int = neighbor_of(cell, direction, p_columns, p_rows)
			if next < 0 or (next == p_door_cell and not holding):
				continue
			var next_state: int = next * 2 \
				+ (1 if holding or next == p_key_cell else 0)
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


## Células alcançáveis ignorando chave/porta (blocked_cell, se
## houver, não é atravessável): prova de conexão do labirinto.
static func flood_cells(p_columns: int, p_rows: int, p_walls: Array[int],
		from_cell: int, blocked_cell: int = -1) -> Array[int]:
	var seen: Dictionary = {from_cell: true}
	var queue: Array[int] = [from_cell]
	var cursor: int = 0
	while cursor < queue.size():
		var cell: int = queue[cursor]
		cursor += 1
		for direction: int in 4:
			if p_walls[cell] & (1 << direction):
				continue
			var next: int = neighbor_of(cell, direction, p_columns, p_rows)
			if next >= 0 and next != blocked_cell and not seen.has(next):
				seen[next] = true
				queue.append(next)
	var result: Array[int] = []
	result.assign(seen.keys())
	result.sort()
	return result
