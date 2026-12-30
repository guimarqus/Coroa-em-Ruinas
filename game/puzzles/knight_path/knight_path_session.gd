class_name KnightPathSession
extends PuzzleSession
## MP18 — Caminho do Cavaleiro (especificação §4): conduzir o
## cavaleiro (♞) do início (casa nº 1) à chegada (★) visitando cada casa
## livre (◆) exatamente uma vez — caminho simples que cobre todas
## as casas obrigatórias; pedra (▣) não é casa. Movimento por
## vizinhança ortogonal por padrão (o nome não impõe regra de
## xadrez); a variante de salto em L só existe pelo parâmetro
## knight_jump e é ensinada na vista quando ligada. Tocar na
## próxima casa ou arrastar o caminho; desfazer o último passo
## não tem penalidade.
##
## Fácil (definição atual): 3×3 sem pedras. Médio (4×4) e difícil
## (5×4 com pedras e desvios) são parâmetros da definição ainda
## não selecionados em jogo; a variante em L (5×5) também é só
## parâmetro testado. Prêmio: escolha da próxima peça
## (reward_kind "choose_next", como MP03/MP12 — a especificação
## pede "próxima peça/pontos" e a escolha já existe no jogo).
##
## Geração determinística por seed: constrói um percurso simples
## válido que cobre todas as casas livres (busca com heurística de
## Warnsdorff e orçamento de nós) e apresenta as casas
## correspondentes; início e chegada são as pontas desse percurso.
## A chegada só pode ser pisada como última casa — antes disso o
## passo é recusado com explicação, sem gastar nada. Passo ilegal
## dentro do tabuleiro (pedra, revisita, diagonal/salto fora da
## regra) é aceito como intenção e devolve feedback sincronizado,
## sem alterar o caminho (como a parede do MP09); tipo/índice
## inválido é recusado. Se o passo corta casas restantes do
## alcance do cavaleiro, o feedback avisa para desfazer — beco sem
## saída nunca é punição. A solução gerada é privada: nunca vai ao
## estado público, como a seed (o caminho do jogador é público).

const ORTHOGONAL_STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT,
	Vector2i.DOWN, Vector2i.LEFT]
const KNIGHT_STEPS: Array[Vector2i] = [Vector2i(1, -2), Vector2i(2, -1),
	Vector2i(2, 1), Vector2i(1, 2), Vector2i(-1, 2), Vector2i(-2, 1),
	Vector2i(-2, -1), Vector2i(-1, -2)]
const MAX_ATTEMPTS: int = 64
## Orçamento de nós por tentativa e no total da geração: parâmetros
## extremos degradam para o fallback em vez de travar a criação da
## sessão (o servidor cria a sessão na abertura do puzzle).
const SEARCH_BUDGET: int = 2000
const TOTAL_SEARCH_BUDGET: int = 24000

var columns: int = 3
var rows: int = 3
## 1 = pedra (não é casa obrigatória), 0 = casa livre.
var obstacles: Array[int] = []
var start_cell: int = 0
var finish_cell: int = 0
var knight_jump: bool = false
## Caminho do jogador: células na ordem visitada, início primeiro.
var path: Array[int] = []
var feedback: String = ""
var _solution: Array[int] = []
var _obstacles_wanted: int = 0
var _search_nodes: int = 0
var _total_search_nodes: int = 0


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	columns = clampi(SafeConvert.as_int(params.get("columns", 3), 3), 3, 6)
	rows = clampi(SafeConvert.as_int(params.get("rows", 3), 3), 3, 6)
	_obstacles_wanted = clampi(SafeConvert.as_int(
		params.get("obstacles", 0), 0), 0, mini(12, columns * rows - 6))
	knight_jump = SafeConvert.as_int(params.get("knight_jump", 0), 0) != 0
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	if not _generate(rng, _obstacles_wanted) \
			and not _generate(rng, 0):
		# Sem percurso na variante pedida (ex.: salto em L em grade
		# pequena, onde o centro é inalcançável): cai para o passo
		# ortogonal em serpentina, sempre válido, em vez de travar
		# ou entregar tabuleiro insolúvel.
		knight_jump = false
		_adopt(_serpentine())
	reset()
	attempts = 1


func total() -> int:
	return columns * rows - obstacles.count(1)


func head_cell() -> int:
	return path[-1] if not path.is_empty() else start_cell


## Casas para onde o próximo passo pode ir agora (público: deriva
## só do estado visível; a chegada só entra como última casa).
func next_cells() -> Array[int]:
	var result: Array[int] = []
	if solved or failed or path.is_empty():
		return result
	for next: int in neighbors_of(head_cell(), columns, rows, knight_jump):
		if obstacles[next] == 1 or next in path:
			continue
		if next == finish_cell and path.size() < total() - 1:
			continue
		result.append(next)
	return result


func apply_action(action: String, payload: Dictionary) -> bool:
	if solved or failed:
		return false
	if action == "undo":
		if path.size() <= 1:
			feedback = "Nada para desfazer: o cavaleiro ♞ está no início (casa nº 1)."
			return true
		path.pop_back()
		progress = path.size() - 1
		feedback = "Passo desfeito, sem penalidade."
		return true
	if action != "step" or not PuzzleRun.valid_integer(
			payload.get("cell"), 0, columns * rows - 1):
		return false
	var cell: int = int(payload["cell"])
	if cell == head_cell():
		feedback = "O cavaleiro ♞ já está aqui. Toque numa casa ◆ vizinha%s." \
			% (" em L" if knight_jump else "")
		return true
	if obstacles[cell] == 1:
		feedback = "Pedra ▣ bloqueia: não é casa do caminho."
		return true
	if cell in path:
		feedback = "Casa nº %d já visitada: cada casa uma única vez. Desfaça para voltar." \
			% (path.find(cell) + 1)
		return true
	if cell not in neighbors_of(head_cell(), columns, rows, knight_jump):
		feedback = "Salto ilegal: nesta variante o cavaleiro salta em L (2+1) para uma casa ◆." \
			if knight_jump else \
			"Passo ilegal: só casa vizinha ortogonal (↑ → ↓ ←), sem diagonal nem salto."
		return true
	if cell == finish_cell and path.size() < total() - 1:
		feedback = "★ A chegada é a última casa: ainda faltam %d casas ◆." \
			% (total() - path.size() - 1)
		return true
	path.append(cell)
	progress = path.size() - 1
	if path.size() == total():
		solved = true
		feedback = "✦ Caminho completo: todas as %d casas uma única vez até a chegada ★!" \
			% total()
	elif next_cells().is_empty():
		feedback = "Beco sem saída: nenhuma casa ◆ ao alcance. Desfaça o passo, sem penalidade."
	elif _unvisited_reachable() < total() - path.size():
		feedback = "Esse passo cortou casas ◆ do alcance. Desfaça e tente outro desvio."
	else:
		feedback = "Faltam %d casas ◆ até a chegada ★." \
			% (total() - path.size())
	return true


func reset() -> void:
	super()
	path = [start_cell]
	progress = 0
	feedback = "Salte em L (2+1) por todas as casas ◆ uma única vez e termine na chegada ★." \
		if knight_jump else \
		"Passe por todas as casas ◆ uma única vez e termine na chegada ★."


func sequence_length() -> int:
	return maxi(0, total() - 1)


func board_state() -> Dictionary:
	return {"columns": columns, "rows": rows,
		"obstacles": obstacles.duplicate(), "start": start_cell,
		"finish": finish_cell, "path": path.duplicate(),
		"next_cells": next_cells(), "knight_jump": knight_jump,
		"visited_count": path.size(), "total": total(),
		"feedback": feedback}


## Casas livres ainda não visitadas alcançáveis a partir do
## cavaleiro sem cruzar caminho nem pedra: se for menos que as que
## faltam, o caminho atual já não completa (aviso, não falha).
func _unvisited_reachable() -> int:
	var seen: Dictionary = {head_cell(): true}
	var queue: Array[int] = [head_cell()]
	var cursor: int = 0
	while cursor < queue.size():
		var cell: int = queue[cursor]
		cursor += 1
		for next: int in neighbors_of(cell, columns, rows, knight_jump):
			if obstacles[next] == 0 and next not in path \
					and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return seen.size() - 1


## Tenta gerar tabuleiro com a quantidade de pedras pedida;
## adota e retorna true no primeiro percurso completo válido.
func _generate(rng: RandomNumberGenerator, obstacle_count: int) -> bool:
	for attempt: int in MAX_ATTEMPTS:
		if _total_search_nodes > TOTAL_SEARCH_BUDGET:
			return false
		var stones: Array[int] = []
		stones.resize(columns * rows)
		var cells: Array[int] = []
		for cell: int in columns * rows:
			cells.append(cell)
		_shuffle(cells, rng)
		for i: int in obstacle_count:
			stones[cells[i]] = 1
		var route: Array[int] = _find_route(stones, rng)
		if route.size() == columns * rows - obstacle_count \
				and _adopt_route(stones, route):
			return true
	return false


## Busca de percurso que cobre todas as casas livres a partir de
## uma casa sorteada: DFS com Warnsdorff (vizinho com menos saídas
## primeiro, desempate sorteado) e orçamento de nós por tentativa.
func _find_route(stones: Array[int],
		rng: RandomNumberGenerator) -> Array[int]:
	var free_cells: Array[int] = []
	for cell: int in columns * rows:
		if stones[cell] == 0:
			free_cells.append(cell)
	var route: Array[int] = [free_cells[rng.randi_range(
		0, free_cells.size() - 1)]]
	var visited: Dictionary = {route[0]: true}
	_search_nodes = 0
	var found: bool = _extend_route(stones, free_cells.size(), route,
		visited, rng)
	_total_search_nodes += _search_nodes
	if found:
		return route
	return []


func _extend_route(stones: Array[int], free_total: int,
		route: Array[int], visited: Dictionary,
		rng: RandomNumberGenerator) -> bool:
	if route.size() == free_total:
		return true
	_search_nodes += 1
	if _search_nodes > SEARCH_BUDGET:
		return false
	if not _route_connected(stones, route, visited, free_total):
		return false
	var scored: Array = []
	for next: int in neighbors_of(route[-1], columns, rows, knight_jump):
		if stones[next] == 1 or visited.has(next):
			continue
		var onward: int = 0
		for beyond: int in neighbors_of(next, columns, rows, knight_jump):
			if stones[beyond] == 0 and not visited.has(beyond) \
					and beyond != next:
				onward += 1
		scored.append([onward * 10 + rng.randi_range(0, 9), next])
	scored.sort_custom(func(a: Array, b: Array) -> bool:
		return int(a[0]) < int(b[0]))
	for entry: Array in scored:
		var next: int = int(entry[1])
		visited[next] = true
		route.append(next)
		if _extend_route(stones, free_total, route, visited, rng):
			return true
		route.pop_back()
		visited.erase(next)
		if _search_nodes > SEARCH_BUDGET:
			return false
	return false


## Poda da busca: se alguma casa livre restante ficou inalcançável
## a partir da ponta sem cruzar o percurso, este ramo não completa.
func _route_connected(stones: Array[int], route: Array[int],
		visited: Dictionary, free_total: int) -> bool:
	var seen: Dictionary = {route[-1]: true}
	var queue: Array[int] = [route[-1]]
	var cursor: int = 0
	while cursor < queue.size():
		var cell: int = queue[cursor]
		cursor += 1
		for next: int in neighbors_of(cell, columns, rows, knight_jump):
			if stones[next] == 0 and not visited.has(next) 					and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return seen.size() - 1 == free_total - route.size()


## Serpentina por linhas: percurso ortogonal que sempre cobre a
## grade sem pedras (fallback determinístico).
func _serpentine() -> Dictionary:
	var stones: Array[int] = []
	stones.resize(columns * rows)
	var route: Array[int] = []
	for y: int in rows:
		for step: int in columns:
			var x: int = step if y % 2 == 0 else columns - 1 - step
			route.append(y * columns + x)
	return {"stones": stones, "route": route}


func _adopt(layout: Dictionary) -> bool:
	return _adopt_route(layout["stones"], layout["route"])


## Fixa o tabuleiro e prova a solução jogando-a passo a passo.
func _adopt_route(stones: Array[int], route: Array[int]) -> bool:
	if route.size() < 2:
		return false
	obstacles = stones.duplicate()
	start_cell = route[0]
	finish_cell = route[-1]
	_solution = route.duplicate()
	reset()
	for i: int in range(1, _solution.size()):
		if not apply_action("step", {"cell": _solution[i]}):
			return false
	var route_wins: bool = solved and path == _solution
	reset()
	attempts = 1
	return route_wins


func _shuffle(values: Array[int], rng: RandomNumberGenerator) -> void:
	for i: int in range(values.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: int = values[i]
		values[i] = values[j]
		values[j] = swap


static func neighbors_of(cell: int, p_columns: int, p_rows: int,
		p_knight_jump: bool) -> Array[int]:
	var result: Array[int] = []
	var pos := Vector2i(cell % p_columns, cell / p_columns)
	for step: Vector2i in KNIGHT_STEPS if p_knight_jump else ORTHOGONAL_STEPS:
		var next: Vector2i = pos + step
		if next.x >= 0 and next.y >= 0 and next.x < p_columns \
				and next.y < p_rows:
			result.append(next.y * p_columns + next.x)
	return result
