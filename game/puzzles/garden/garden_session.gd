class_name GardenSession
extends PuzzleSession
## MP08 — Jardim Encantado (especificação §4): irrigar todas as
## plantas com estoque limitado de água. Grade com fonte(s), canais
## com comporta (tocar abre/fecha), plantas com demanda e pedras.
## Água só chega por caminho contínuo de canais abertos a partir de
## uma fonte; planta não conduz água adiante (é folha da rede) e
## consome a demanda uma única vez, mesmo com dois caminhos.
##
## Interpretação do consumo (registrada para não simplificar a regra
## em silêncio): o consumo previsto é a soma da demanda das plantas
## regadas com 1 unidade por canal aberto que está com água — encher
## canais gasta do estoque. Sem isso, abrir todas as comportas
## sempre venceria (a demanda total é fixa e cabe na capacidade).
## Com isso, ramificações e caminhos redundantes desperdiçam água,
## abrir tudo estoura o estoque e o jogador precisa escolher uma
## rede enxuta, compartilhando troncos. A vista mostra o consumo
## previsto e o estoque o tempo todo. Vitória: todas as plantas
## regadas sem ultrapassar a capacidade; estourar não falha o
## puzzle, só não vence — fechar comportas corrige.
##
## Fácil (definição atual): fonte única, 3 plantas, grade 5×4,
## folga de 2 no estoque. Média/difícil são parâmetros da definição
## (estoque justo; duas fontes com estoque compartilhado e demandas
## diferentes), ainda não selecionadas em jogo.
## Prêmio: recarga elemental (recompensa já suportada; "raízes
## temporárias" da especificação exigiria efeito novo na arena).
##
## Geração determinística por seed com solver limitado (Steiner em
## grade por DP de subconjuntos, sem loop infinito): a capacidade é
## demanda total + menor rede possível + folga, e o gerador só
## aceita redes em que abrir tudo estoura o estoque. A solução do
## solver é privada: nunca vai ao estado público, como a seed.

const STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const MAX_ATTEMPTS: int = 128
const INF: int = 9999

var columns: int = 5
var rows: int = 4
var capacity: int = 0
var demand_total: int = 0
var sources: Array[int] = []
## Plantas como {"cell": int, "demand": int}.
var plants: Array[Dictionary] = []
var obstacles: Array[int] = []
## Toda célula que não é fonte, planta ou pedra é um canal.
var channels: Array[int] = []
var open_cells: Array[int] = []
var wet_cells: Array[int] = []
var watered_cells: Array[int] = []
var consumption: int = 0
var feedback: String = ""
var _solution: Array[int] = []
var _min_channels: int = 0
var _slack: int = 2
var _attempts_used: int = 0


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	columns = clampi(SafeConvert.as_int(params.get("columns", 5), 5), 4, 6)
	rows = clampi(SafeConvert.as_int(params.get("rows", 4), 4), 4, 5)
	var source_count: int = clampi(SafeConvert.as_int(params.get("sources", 1), 1), 1, 2)
	var plant_count: int = clampi(SafeConvert.as_int(params.get("plants", 3), 3), 3, 5)
	var obstacle_count: int = clampi(SafeConvert.as_int(params.get("obstacles", 3), 3), 0, 8)
	var demand_min: int = clampi(SafeConvert.as_int(params.get("demand_min", 1), 1), 1, 3)
	var demand_max: int = clampi(SafeConvert.as_int(params.get("demand_max", 2), 2),
		demand_min, 4)
	_slack = clampi(SafeConvert.as_int(params.get("capacity_slack", 2), 2), 0, 3)
	# Garante canais suficientes para a rede e os distratores.
	obstacle_count = mini(obstacle_count,
		columns * rows - source_count - plant_count - 6)
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	var adopted: bool = false
	for attempt: int in MAX_ATTEMPTS:
		_attempts_used = attempt + 1
		var layout: Dictionary = _random_layout(rng, source_count, plant_count,
			obstacle_count, demand_min, demand_max)
		if layout.is_empty():
			continue
		if _adopt_layout(layout, true):
			adopted = true
			break
	if not adopted:
		# Fallback fixo e válido: geração nunca trava nem entrega
		# rede insolúvel, mesmo com parâmetros extremos.
		_adopt_layout(_fallback_layout(source_count, plant_count,
			obstacle_count, demand_min, demand_max), false)
	_refresh()


## Layout aleatório respeitando espaçamentos: planta não nasce
## regada (não encosta na fonte) nem colada em outra planta.
func _random_layout(rng: RandomNumberGenerator, source_count: int,
		plant_count: int, obstacle_count: int, demand_min: int,
		demand_max: int) -> Dictionary:
	var cells: Array[int] = []
	for i: int in columns * rows:
		cells.append(i)
	for i: int in range(cells.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: int = cells[i]
		cells[i] = cells[j]
		cells[j] = swap
	var layout_sources: Array[int] = []
	var layout_plants: Array[Dictionary] = []
	var plant_cells: Array[int] = []
	# Planta longe da fonte força rede com tronco de verdade (a
	# validação de custo mínimo continua no solver).
	var min_source_distance: int = 3 if source_count == 1 else 2
	for cell: int in cells:
		if layout_sources.size() < source_count:
			if not _adjacent_to_any(cell, layout_sources):
				layout_sources.append(cell)
			continue
		if layout_plants.size() < plant_count:
			var far_enough: bool = true
			for source: int in layout_sources:
				far_enough = far_enough and absi(cell % columns - source % columns) \
					+ absi(cell / columns - source / columns) >= min_source_distance
			if far_enough and not _adjacent_to_any(cell, plant_cells):
				layout_plants.append({"cell": cell,
					"demand": rng.randi_range(demand_min, demand_max)})
				plant_cells.append(cell)
	if layout_sources.size() < source_count or layout_plants.size() < plant_count:
		return {}
	# Pedra só entra onde não desconecta a rede: todo canal continua
	# alcançável e toda planta continua ligável (sem casa morta).
	var layout_obstacles: Array[int] = []
	for cell: int in cells:
		if layout_obstacles.size() >= obstacle_count:
			break
		if cell in layout_sources or cell in plant_cells:
			continue
		layout_obstacles.append(cell)
		var candidate_channels: Array[int] = _channels_of(layout_sources,
			plant_cells, layout_obstacles)
		var attachable: bool = true
		for plant_cell: int in plant_cells:
			var has_neighbor: bool = false
			for next: int in _neighbors(plant_cell):
				has_neighbor = has_neighbor or next in layout_sources \
					or next in candidate_channels
			attachable = attachable and has_neighbor
		if not attachable or _wet_count(layout_sources, candidate_channels,
				candidate_channels) != candidate_channels.size():
			layout_obstacles.pop_back()
	if layout_obstacles.size() < obstacle_count:
		return {}
	_ensure_varied_demands(layout_plants, demand_min, demand_max)
	return {"sources": layout_sources, "plants": layout_plants,
		"obstacles": layout_obstacles}


## Layout de emergência determinístico: fontes à esquerda, plantas à
## direita, pedras na coluna do meio com um corredor aberto.
func _fallback_layout(source_count: int, plant_count: int,
		obstacle_count: int, demand_min: int, demand_max: int) -> Dictionary:
	var mid: int = rows / 2
	var layout_sources: Array[int] = [mid * columns]
	if source_count > 1:
		layout_sources.append((rows - 1) * columns)
	var layout_plants: Array[Dictionary] = []
	var plant_rows: Array[int] = [0, rows - 1, mid, 1, rows - 2]
	for y: int in plant_rows:
		if layout_plants.size() >= plant_count:
			break
		var cell: int = y * columns + columns - 1
		if cell in layout_sources:
			continue
		var duplicate: bool = false
		for plant: Dictionary in layout_plants:
			duplicate = duplicate or int(plant["cell"]) == cell
		if not duplicate:
			layout_plants.append({"cell": cell,
				"demand": demand_min + layout_plants.size() % (demand_max - demand_min + 1)})
	var layout_obstacles: Array[int] = []
	for y: int in rows:
		if layout_obstacles.size() >= obstacle_count:
			break
		if y == mid:
			continue
		var cell: int = y * columns + columns / 2
		if cell not in layout_sources:
			layout_obstacles.append(cell)
	_ensure_varied_demands(layout_plants, demand_min, demand_max)
	return {"sources": layout_sources, "plants": layout_plants,
		"obstacles": layout_obstacles}


func _ensure_varied_demands(layout_plants: Array[Dictionary],
		demand_min: int, demand_max: int) -> void:
	if demand_max <= demand_min or layout_plants.size() < 2:
		return
	var varied: bool = false
	for plant: Dictionary in layout_plants:
		varied = varied or int(plant["demand"]) != int(layout_plants[0]["demand"])
	if not varied:
		layout_plants[-1]["demand"] = demand_max \
			if int(layout_plants[-1]["demand"]) == demand_min else demand_min


## Valida o layout com o solver e, se aceito, fixa rede/capacidade.
## Estrito (geração): rede mínima não trivial, todo canal alcançável
## e abrir tudo estoura o estoque com margem. Fallback só exige
## solução válida que caiba na capacidade.
func _adopt_layout(layout: Dictionary, strict: bool) -> bool:
	var layout_sources: Array[int] = []
	layout_sources.assign(layout["sources"])
	var layout_plants: Array[Dictionary] = []
	layout_plants.assign(layout["plants"])
	var layout_obstacles: Array[int] = []
	layout_obstacles.assign(layout["obstacles"])
	var plant_cells: Array[int] = []
	var total_demand: int = 0
	for plant: Dictionary in layout_plants:
		plant_cells.append(int(plant["cell"]))
		total_demand += int(plant["demand"])
	var solved_network: Dictionary = solve_min_channels(columns, rows,
		layout_sources, plant_cells, layout_obstacles)
	var min_channels: int = int(solved_network["cost"])
	if min_channels < 0:
		return false
	var layout_channels: Array[int] = _channels_of(layout_sources,
		plant_cells, layout_obstacles)
	var wet_all: int = _wet_count(layout_sources, layout_channels,
		layout_channels)
	if strict:
		if min_channels < layout_plants.size() + 2:
			return false
		if wet_all != layout_channels.size():
			return false
		if wet_all < min_channels + _slack + 3:
			return false
	sources = layout_sources
	plants = layout_plants
	obstacles = layout_obstacles
	channels = layout_channels
	demand_total = total_demand
	_min_channels = min_channels
	_solution.assign(solved_network["gates"])
	capacity = demand_total + min_channels + _slack
	open_cells = []
	# A solução do solver precisa vencer de verdade nesta sessão.
	var check_open: Array[int] = open_cells
	open_cells = _solution.duplicate()
	_refresh()
	var solution_wins: bool = solved and consumption <= capacity
	open_cells = check_open
	_refresh()
	return solution_wins


func _channels_of(layout_sources: Array[int], plant_cells: Array[int],
		layout_obstacles: Array[int]) -> Array[int]:
	var result: Array[int] = []
	for cell: int in columns * rows:
		if cell not in layout_sources and cell not in plant_cells \
				and cell not in layout_obstacles:
			result.append(cell)
	return result


func _adjacent_to_any(cell: int, others: Array[int]) -> bool:
	for other: int in others:
		if absi(cell % columns - other % columns) \
				+ absi(cell / columns - other / columns) <= 1:
			return true
	return false


func _neighbors(cell: int) -> Array[int]:
	return neighbors_of(cell, columns, rows)


static func neighbors_of(cell: int, p_columns: int, p_rows: int) -> Array[int]:
	var result: Array[int] = []
	var pos := Vector2i(cell % p_columns, cell / p_columns)
	for step: Vector2i in STEPS:
		var next: Vector2i = pos + step
		if next.x >= 0 and next.y >= 0 and next.x < p_columns and next.y < p_rows:
			result.append(next.y * p_columns + next.x)
	return result


## Canais com água quando `open` está aberto: BFS a partir das
## fontes só por canais abertos (plantas não conduzem; ciclos
## terminam pelo conjunto de visitados).
func _wet_count(layout_sources: Array[int], layout_channels: Array[int],
		open: Array[int]) -> int:
	var wet: Dictionary = {}
	var queue: Array[int] = layout_sources.duplicate()
	var cursor: int = 0
	while cursor < queue.size():
		var cell: int = queue[cursor]
		cursor += 1
		for next: int in _neighbors(cell):
			if next in layout_channels and next in open and not wet.has(next):
				wet[next] = true
				queue.append(next)
	return wet.size()


func apply_action(action: String, payload: Dictionary) -> bool:
	if solved or failed or action != "toggle" \
			or not PuzzleRun.valid_integer(payload.get("cell"), 0, columns * rows - 1):
		return false
	var cell: int = int(payload["cell"])
	if cell not in channels:
		return false
	if cell in open_cells:
		open_cells.erase(cell)
	else:
		open_cells.append(cell)
	_refresh()
	return true


func _refresh() -> void:
	var wet: Dictionary = {}
	var queue: Array[int] = sources.duplicate()
	var cursor: int = 0
	while cursor < queue.size():
		var cell: int = queue[cursor]
		cursor += 1
		for next: int in _neighbors(cell):
			if next in channels and next in open_cells and not wet.has(next):
				wet[next] = true
				queue.append(next)
	wet_cells = []
	wet_cells.assign(wet.keys())
	wet_cells.sort()
	watered_cells = []
	var plant_demand: int = 0
	for plant: Dictionary in plants:
		var cell: int = int(plant["cell"])
		for next: int in _neighbors(cell):
			if next in sources or wet.has(next):
				# Demanda contada uma única vez por planta, mesmo
				# com dois caminhos chegando nela.
				watered_cells.append(cell)
				plant_demand += int(plant["demand"])
				break
	consumption = wet_cells.size() + plant_demand
	progress = watered_cells.size()
	solved = watered_cells.size() == plants.size() and consumption <= capacity
	if solved:
		feedback = "✦ Todas regadas dentro do estoque!"
	elif watered_cells.size() == plants.size():
		feedback = "Todas regadas, mas acima do estoque. Feche canais redundantes."
	elif consumption > capacity:
		feedback = "Acima do estoque: feche canais com água sem planta no fim."
	elif watered_cells.is_empty():
		feedback = "Abra comportas a partir da fonte."
	else:
		feedback = "%d/%d regadas. Tronco compartilhado economiza água." % [
			watered_cells.size(), plants.size()]


func reset() -> void:
	super()
	open_cells = []
	_refresh()


func sequence_length() -> int:
	return plants.size()


func board_state() -> Dictionary:
	var plant_list: Array[Dictionary] = []
	for plant: Dictionary in plants:
		plant_list.append({"cell": int(plant["cell"]),
			"demand": int(plant["demand"]),
			"watered": int(plant["cell"]) in watered_cells})
	return {"columns": columns, "rows": rows, "sources": sources.duplicate(),
		"plants": plant_list, "obstacles": obstacles.duplicate(),
		"channels": channels.duplicate(), "open_cells": open_cells.duplicate(),
		"wet_cells": wet_cells.duplicate(), "capacity": capacity,
		"consumption": consumption, "demand_total": demand_total,
		"watered_count": watered_cells.size(), "feedback": feedback}


## Solver limitado: menor conjunto de canais que liga todas as
## plantas a alguma fonte (Steiner em grade, DP de subconjuntos
## Dreyfus–Wagner; propagação por 0-1 BFS, sem loop infinito).
## Custo de entrar num canal = 1; fonte/planta = 0. Planta é folha:
## a DP não propaga para fora de uma planta (água não atravessa
## planta), exceto do subconjunto unitário dela. Retorna
## {"cost": -1, "gates": []} se alguma planta estiver isolada.
static func solve_min_channels(p_columns: int, p_rows: int,
		p_sources: Array[int], plant_cells: Array[int],
		p_obstacles: Array[int]) -> Dictionary:
	var cell_count: int = p_columns * p_rows
	var plant_count: int = plant_cells.size()
	var source_bit: int = 1 << plant_count
	var mask_count: int = 1 << (plant_count + 1)
	var full: int = mask_count - 1
	var obstacle_set: Dictionary = {}
	for cell: int in p_obstacles:
		obstacle_set[cell] = true
	var plant_index: Dictionary = {}
	for i: int in plant_count:
		plant_index[plant_cells[i]] = i
	var source_set: Dictionary = {}
	for cell: int in p_sources:
		source_set[cell] = true
	var cell_cost: Array[int] = []
	cell_cost.resize(cell_count)
	var neighbor_lists: Array = []
	for cell: int in cell_count:
		cell_cost[cell] = 0 if source_set.has(cell) or plant_index.has(cell) else 1
		neighbor_lists.append(neighbors_of(cell, p_columns, p_rows))
	# dp/choice achatados por (mask, célula); choice_kind:
	# 0 nenhum, 1 base, 2 propaga de choice_arg, 3 combina submask.
	var dp: Array[int] = []
	dp.resize(mask_count * cell_count)
	dp.fill(INF)
	var choice_kind: Array[int] = []
	choice_kind.resize(mask_count * cell_count)
	choice_kind.fill(0)
	var choice_arg: Array[int] = []
	choice_arg.resize(mask_count * cell_count)
	choice_arg.fill(-1)
	var masks: Array[int] = []
	for mask: int in range(1, mask_count):
		masks.append(mask)
	masks.sort_custom(func(a: int, b: int) -> bool:
		return _popcount(a) < _popcount(b))
	for mask: int in masks:
		var base: int = mask * cell_count
		if mask == source_bit:
			for source: int in p_sources:
				dp[base + source] = 0
				choice_kind[base + source] = 1
		elif _popcount(mask) == 1 and mask < source_bit:
			var plant_cell: int = plant_cells[_lowest_bit_index(mask)]
			dp[base + plant_cell] = 0
			choice_kind[base + plant_cell] = 1
		else:
			var lowest: int = mask & -mask
			var sub: int = (mask - 1) & mask
			while sub > 0:
				var other: int = mask ^ sub
				if other > 0 and sub & lowest:
					var sub_base: int = sub * cell_count
					var other_base: int = other * cell_count
					for cell: int in cell_count:
						if obstacle_set.has(cell):
							continue
						# Planta é folha: combinar duas árvores na
						# célula dela só vale se um lado é só ela
						# (senão a água atravessaria a planta).
						if plant_index.has(cell):
							var plant_bit: int = 1 << int(plant_index[cell])
							if sub != plant_bit and other != plant_bit:
								continue
						var left: int = dp[sub_base + cell]
						var right: int = dp[other_base + cell]
						if left >= INF or right >= INF:
							continue
						var candidate: int = left + right - cell_cost[cell]
						if candidate < dp[base + cell]:
							dp[base + cell] = candidate
							choice_kind[base + cell] = 3
							choice_arg[base + cell] = sub
				sub = (sub - 1) & mask
		# 0-1 BFS a partir dos valores atuais desta máscara.
		var deque: Array[int] = []
		for cell: int in cell_count:
			if dp[base + cell] < INF:
				deque.append(cell)
		var head: int = 0
		while head < deque.size():
			var cell: int = deque[head]
			head += 1
			if obstacle_set.has(cell):
				continue
			if plant_index.has(cell) and mask != 1 << int(plant_index[cell]):
				continue
			for next: int in neighbor_lists[cell]:
				if obstacle_set.has(next):
					continue
				var candidate: int = dp[base + cell] + cell_cost[next]
				if candidate < dp[base + next]:
					dp[base + next] = candidate
					choice_kind[base + next] = 2
					choice_arg[base + next] = cell
					if cell_cost[next] == 0:
						deque.insert(head, next)
					else:
						deque.append(next)
	var best_cell: int = -1
	var best_cost: int = INF
	for cell: int in cell_count:
		if dp[full * cell_count + cell] < best_cost:
			best_cost = dp[full * cell_count + cell]
			best_cell = cell
	if best_cell < 0 or best_cost >= INF:
		return {"cost": -1, "gates": []}
	var gates: Dictionary = {}
	var visited: Dictionary = {}
	_collect_gates(full, best_cell, cell_count, choice_kind, choice_arg,
		source_set, plant_index, gates, visited)
	var gate_list: Array[int] = []
	gate_list.assign(gates.keys())
	gate_list.sort()
	return {"cost": best_cost, "gates": gate_list}


static func _collect_gates(mask: int, cell: int, cell_count: int,
		choice_kind: Array[int], choice_arg: Array[int],
		source_set: Dictionary, plant_index: Dictionary,
		gates: Dictionary, visited: Dictionary) -> void:
	var key: int = mask * cell_count + cell
	if visited.has(key):
		return
	visited[key] = true
	if not source_set.has(cell) and not plant_index.has(cell):
		gates[cell] = true
	match choice_kind[key]:
		2:
			_collect_gates(mask, choice_arg[key], cell_count, choice_kind,
				choice_arg, source_set, plant_index, gates, visited)
		3:
			var sub: int = choice_arg[key]
			_collect_gates(sub, cell, cell_count, choice_kind,
				choice_arg, source_set, plant_index, gates, visited)
			_collect_gates(mask ^ sub, cell, cell_count, choice_kind,
				choice_arg, source_set, plant_index, gates, visited)


static func _popcount(value: int) -> int:
	var count: int = 0
	var rest: int = value
	while rest > 0:
		count += rest & 1
		rest >>= 1
	return count


static func _lowest_bit_index(value: int) -> int:
	var index: int = 0
	while value > 1:
		value >>= 1
		index += 1
	return index
