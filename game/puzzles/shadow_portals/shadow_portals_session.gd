class_name ShadowPortalsSession
extends PuzzleSession
## MP13 — Portal das Sombras (especificação §4): conectar pares de
## portais com caminhos ortogonais que ocupam células e nunca se
## cruzam. Tocar num portal seleciona o par (o outro extremo vira a
## origem se o caminho ainda não começou); tocar/arrastar pelas
## células vizinhas estende o caminho até o portal gêmeo. Não atravessa
## obstáculo (▣ pedra), outro portal nem caminho já ocupado — nem o
## próprio. Desfazer remove o último segmento; limpar devolve o par à
## origem. Preencher a grade inteira NÃO é objetivo (a especificação
## só pede isso com objetivo explícito): vence quem conecta todos os
## pares respeitando a ocupação.
##
## Fácil (definição atual): grade 5×5, 3 pares, sem obstáculos.
## Média/difícil são parâmetros da definição ainda não selecionados em
## jogo: 6×6 com 4–5 pares e 7×6 com 5 pares e obstáculos. Prêmio:
## +300 pontos compartilhados (a especificação diz "cristais/pontos";
## não há moeda de cristais no jogo, então vale o contrato "points"
## já existente, como MP10/MP11).
##
## Geração determinística por seed a partir de caminhos-solução
## disjuntos: cada par nasce de um caminho aleatório sem revisita
## (busca com retrocesso e teto de nós), os extremos são os portais e
## nenhum caminho toca outro nem obstáculo — logo existe solução sem
## cruzamento por construção, e qualquer rota válida do jogador vence.
## Seed e caminhos-solução são privados: nunca vão ao estado público
## (portais, obstáculos e caminhos desenhados são públicos por desenho).

const MAX_ATTEMPTS: int = 128
const MAX_SEARCH_NODES: int = 600
const MAX_STARTS_TRIED: int = 16
## Pares por índice: glifo + nome + número na vista (nunca só cor).
const PAIR_GLYPHS: Array[String] = ["◆", "★", "●", "▲", "■"]
const PAIR_NAMES: Array[String] = ["losango", "estrela", "círculo",
	"triângulo", "quadrado"]
const STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT,
	Vector2i.DOWN, Vector2i.LEFT]

var columns: int = 5
var rows: int = 5
var pairs_count: int = 3
## 1 = pedra (obstáculo intransponível); 0 = livre.
var obstacles: Array[int] = []
## Par dono do portal em cada célula; -1 = sem portal.
var portal_pair: Array[int] = []
## Extremos de cada par, achatados: [par0_a, par0_b, par1_a, ...].
var portal_ends: Array[int] = []
## Caminho desenhado de cada par (Array[int] ordenado da origem à
## ponta); começa só com o portal de origem.
var paths: Array = []
## Par selecionado para desenhar; -1 = nenhum. Estado compartilhado
## da sessão (como a seleção do MP04/MP10): em rede todos veem e
## podem continuar o mesmo caminho, serializado pelo servidor.
var active_pair: int = -1
var moves_used: int = 0
var feedback: String = ""
var _solution_paths: Array = []
var _min_path: int = 4
var _max_path: int = 6
var _gen_rng: RandomNumberGenerator
var _gen_used: Dictionary = {}
var _gen_nodes: int = 0


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	columns = clampi(SafeConvert.as_int(params.get("columns", 5), 5), 5, 7)
	rows = clampi(SafeConvert.as_int(params.get("rows", 5), 5), 5, 6)
	pairs_count = clampi(SafeConvert.as_int(params.get("pairs", 3), 3), 3, 5)
	var obstacle_count: int = clampi(
		SafeConvert.as_int(params.get("obstacles", 0), 0), 0, 6)
	_min_path = clampi(SafeConvert.as_int(params.get("min_path", 4), 4), 4, 7)
	_max_path = clampi(SafeConvert.as_int(params.get("max_path", 6), 6),
		_min_path, 8)
	# Capacidade: caminhos mínimos + obstáculos cabem na grade; se os
	# parâmetros extremos estourarem, encolhe o caminho mínimo antes
	# de desistir da geração (o fallback continua garantido).
	while pairs_count * _min_path + obstacle_count > columns * rows \
			and _min_path > 4:
		_min_path -= 1
		_max_path = maxi(_max_path, _min_path)
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	var adopted: bool = false
	for attempt: int in MAX_ATTEMPTS:
		if _adopt(_generate(rng, obstacle_count)):
			adopted = true
			break
	if not adopted:
		# Fallback fixo e válido: geração nunca trava nem entrega
		# tabuleiro insolúvel, mesmo com parâmetros extremos.
		_adopt(_fallback())
	reset()
	attempts = 1


static func pair_glyph(pair: int) -> String:
	return PAIR_GLYPHS[pair] if pair >= 0 and pair < PAIR_GLYPHS.size() else "?"


static func pair_name(pair: int) -> String:
	return PAIR_NAMES[pair] if pair >= 0 and pair < PAIR_NAMES.size() \
		else "desconhecido"


func cell_pos(cell: int) -> Vector2i:
	return Vector2i(cell % columns, cell / columns)


func are_adjacent(a: int, b: int) -> bool:
	var delta: Vector2i = cell_pos(a) - cell_pos(b)
	return absi(delta.x) + absi(delta.y) == 1


func neighbors(cell: int) -> Array[int]:
	var result: Array[int] = []
	var pos: Vector2i = cell_pos(cell)
	for step: Vector2i in STEPS:
		var next: Vector2i = pos + step
		if next.x >= 0 and next.x < columns and next.y >= 0 and next.y < rows:
			result.append(next.y * columns + next.x)
	return result


## Par cujo caminho desenhado ocupa a célula; -1 = livre.
func owner_of(cell: int) -> int:
	for pair: int in paths.size():
		if cell in (paths[pair] as Array):
			return pair
	return -1


func pair_connected(pair: int) -> bool:
	if pair < 0 or pair >= paths.size():
		return false
	var path: Array = paths[pair]
	return path.size() > 1 and portal_pair[int(path[path.size() - 1])] == pair


func connected_count() -> int:
	var total: int = 0
	for pair: int in pairs_count:
		if pair_connected(pair):
			total += 1
	return total


## Uma tentativa de geração. Retorna {} quando algum par não coube.
func _generate(rng: RandomNumberGenerator, obstacle_count: int) -> Dictionary:
	var cells: Array[int] = []
	for cell: int in columns * rows:
		cells.append(cell)
	_shuffle(cells, rng)
	var obstacle_cells: Array[int] = cells.slice(0, obstacle_count)
	_gen_rng = rng
	_gen_used = {}
	for cell: int in obstacle_cells:
		_gen_used[cell] = true
	var solution: Array = []
	for pair: int in pairs_count:
		var length: int = rng.randi_range(_min_path, _max_path)
		var starts: Array[int] = []
		for cell: int in columns * rows:
			if not _gen_used.has(cell):
				starts.append(cell)
		_shuffle(starts, rng)
		var placed: Array[int] = []
		for start: int in starts.slice(0, MAX_STARTS_TRIED):
			_gen_nodes = 0
			placed = _search_path([start], length)
			if not placed.is_empty():
				break
		if placed.is_empty():
			return {}
		solution.append(placed)
		for cell: int in placed:
			_gen_used[cell] = true
	return {"obstacles": obstacle_cells, "solution": solution}


## Busca com retrocesso de um caminho simples do comprimento pedido,
## fora das células já reservadas; extremos a distância ≥ 3 para o
## par não nascer trivial nem já encostado. Teto de nós: nunca trava.
func _search_path(path: Array[int], length: int) -> Array[int]:
	_gen_nodes += 1
	if _gen_nodes > MAX_SEARCH_NODES:
		return []
	if path.size() == length:
		var a: Vector2i = cell_pos(path[0])
		var b: Vector2i = cell_pos(path[path.size() - 1])
		if absi(a.x - b.x) + absi(a.y - b.y) >= 3:
			return path.duplicate()
		return []
	var options: Array[int] = []
	for next: int in neighbors(path[path.size() - 1]):
		if not _gen_used.has(next) and next not in path:
			options.append(next)
	_shuffle(options, _gen_rng)
	for next: int in options:
		path.append(next)
		var found: Array[int] = _search_path(path, length)
		if not found.is_empty():
			return found
		path.pop_back()
	return []


## Layout de emergência determinístico: um par por linha, sem
## obstáculos, caminhos retos disjuntos.
func _fallback() -> Dictionary:
	var solution: Array = []
	for pair: int in pairs_count:
		var path: Array[int] = []
		for x: int in 4:
			path.append(pair * columns + x)
		solution.append(path)
	return {"obstacles": [] as Array[int], "solution": solution}


func _shuffle(values: Array[int], rng: RandomNumberGenerator) -> void:
	for i: int in range(values.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: int = values[i]
		values[i] = values[j]
		values[j] = swap


## Fixa o layout e prova a solução desenhando cada caminho-solução
## nesta sessão, como um jogador faria.
func _adopt(layout: Dictionary) -> bool:
	if layout.is_empty():
		return false
	obstacles.clear()
	obstacles.resize(columns * rows)
	for cell_variant: Variant in layout["obstacles"]:
		obstacles[int(cell_variant)] = 1
	_solution_paths = layout["solution"]
	portal_pair.clear()
	portal_pair.resize(columns * rows)
	portal_pair.fill(-1)
	portal_ends.clear()
	for pair: int in pairs_count:
		var path: Array = _solution_paths[pair]
		var first: int = int(path[0])
		var last: int = int(path[path.size() - 1])
		portal_pair[first] = pair
		portal_pair[last] = pair
		portal_ends.append(first)
		portal_ends.append(last)
	reset()
	for pair: int in pairs_count:
		var path: Array = _solution_paths[pair]
		if not apply_action("select", {"cell": int(path[0])}):
			return false
		for i: int in range(1, path.size()):
			if not apply_action("extend", {"cell": int(path[i])}):
				return false
	var solution_wins: bool = solved
	reset()
	attempts = 1
	return solution_wins


func apply_action(action: String, payload: Dictionary) -> bool:
	if solved or failed:
		return false
	match action:
		"select":
			return _select(payload)
		"extend":
			return _extend(payload)
		"undo":
			return _undo()
		"clear":
			return _clear()
	return false


## Seleciona o par do portal tocado. Se o caminho ainda não começou,
## o portal tocado vira a origem (dá para desenhar dos dois lados).
## Selecionar o mesmo portal já ativo, sem mudar nada, é recusado.
func _select(payload: Dictionary) -> bool:
	if not PuzzleRun.valid_integer(payload.get("cell"), 0, columns * rows - 1):
		return false
	var cell: int = int(payload["cell"])
	var pair: int = portal_pair[cell]
	if pair < 0:
		return false
	var path: Array = paths[pair]
	if pair == active_pair and (path.size() > 1 or int(path[0]) == cell):
		return false
	active_pair = pair
	if path.size() == 1:
		paths[pair] = [cell]
	_refresh()
	return true


## Estende o caminho ativo para uma célula vizinha da ponta: livre,
## sem obstáculo, sem outro portal e sem cruzar caminho algum. Chegar
## ao portal gêmeo conecta o par; par já conectado não estende além.
func _extend(payload: Dictionary) -> bool:
	if active_pair < 0 or pair_connected(active_pair) \
			or not PuzzleRun.valid_integer(payload.get("cell"),
				0, columns * rows - 1):
		return false
	var cell: int = int(payload["cell"])
	var path: Array = paths[active_pair]
	if not are_adjacent(int(path[path.size() - 1]), cell) \
			or obstacles[cell] == 1 or owner_of(cell) >= 0 \
			or (portal_pair[cell] >= 0 and portal_pair[cell] != active_pair):
		return false
	path.append(cell)
	moves_used += 1
	_refresh()
	return true


## Desfaz o último segmento do par ativo (desconecta se era o fecho).
func _undo() -> bool:
	if active_pair < 0 or (paths[active_pair] as Array).size() <= 1:
		return false
	(paths[active_pair] as Array).pop_back()
	moves_used += 1
	_refresh()
	return true


## Limpa o caminho do par ativo de volta ao portal de origem.
func _clear() -> bool:
	if active_pair < 0 or (paths[active_pair] as Array).size() <= 1:
		return false
	paths[active_pair] = [int((paths[active_pair] as Array)[0])]
	moves_used += 1
	_refresh()
	return true


func _refresh() -> void:
	progress = connected_count()
	solved = progress == pairs_count
	if solved:
		feedback = "✦ Todos os portais conectados!"
	elif active_pair < 0:
		feedback = "Toque num portal para começar o caminho."
	elif pair_connected(active_pair):
		feedback = "Par %s %d conectado! Toque noutro portal." % [
			pair_glyph(active_pair), active_pair + 1]
	else:
		feedback = "Desenhe até o portal %s %d sem cruzar caminhos." % [
			pair_glyph(active_pair), active_pair + 1]


func reset() -> void:
	super()
	paths = []
	for pair: int in pairs_count:
		paths.append([portal_ends[pair * 2]])
	active_pair = -1
	moves_used = 0
	_refresh()


func sequence_length() -> int:
	return pairs_count


func board_state() -> Dictionary:
	var pair_entries: Array[Dictionary] = []
	for pair: int in pairs_count:
		pair_entries.append({"pair": pair, "glyph": pair_glyph(pair),
			"name": pair_name(pair),
			"ends": [portal_ends[pair * 2], portal_ends[pair * 2 + 1]],
			"path": (paths[pair] as Array).duplicate(),
			"connected": pair_connected(pair)})
	return {"columns": columns, "rows": rows, "pairs": pair_entries,
		"obstacles": obstacles.duplicate(), "active_pair": active_pair,
		"connected_count": connected_count(), "total": pairs_count,
		"moves_used": moves_used, "feedback": feedback}
