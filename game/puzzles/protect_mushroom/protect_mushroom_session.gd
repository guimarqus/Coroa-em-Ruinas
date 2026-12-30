class_name ProtectMushroomSession
extends PuzzleSession
## MP17 — Proteja o Cogumelo (especificação §4): arena lógica
## independente em grade (nunca o mundo físico da torre) onde
## esferas ● numeradas seguem trajetórias previstas tracejadas em
## direção ao cogumelo. O jogador monta barreiras em células
## discretas, com rotação vertical/horizontal, e só então confirma
## a simulação: a trajetória é lógica, simples e determinística,
## julgada aqui (simulação solo/servidor), nunca pelo cliente.
##
## Regra da barreira (explícita na vista, sem cálculo escondido):
## ela é um segmento na célula — barreira vertical bloqueia esfera
## horizontal, barreira horizontal bloqueia esfera vertical, esfera
## paralela ao segmento passa ao lado e esfera diagonal ricocheteia
## invertendo a componente perpendicular ao segmento. As paredes de
## pedra do topo e da base ricocheteiam; as laterais são abertas
## (sair por elas é desvio). Pedra ▣ bloqueia a esfera e não aceita
## barreira. Vitória: confirmar uma simulação em que todas as
## esferas são bloqueadas/desviadas e o cogumelo fica intacto.
## Confirmar e falhar não custa nada: as barreiras ficam montadas
## para ajustar e confirmar de novo.
##
## Fácil (definição atual): uma trajetória ortogonal, estoque de 2
## barreiras. Médio (parâmetros, ainda não selecionado em jogo):
## duas trajetórias ortogonais, estoque de 2. Difícil (parâmetros):
## duas trajetórias diagonais com ricochete nas paredes, estoque
## de 3. Prêmio: +300 pontos (reward_kind "points", como
## MP13–MP16) — a especificação pede "escudo", mas não há sistema
## de escudo no jogo e criar um mexeria na simulação sem
## aprovação/balanceamento; decisão registrada no plano.
##
## Geração determinística por seed a partir de solução de
## referência: o cogumelo e os emissores são montados para cada
## trajetória atingir o cogumelo sem barreiras, uma barreira de
## referência por esfera é conferida por simulação (sozinha e em
## conjunto, sem interferência) e as pedras ficam fora das
## trajetórias previstas. Seed e solução são privados e nunca vão
## ao estado público; trajetórias previstas são públicas por
## desenho do puzzle.

const ORIENTATION_HORIZONTAL: int = 0
const ORIENTATION_VERTICAL: int = 1
const OUTCOME_HIT: String = "hit"
const OUTCOME_BLOCKED: String = "blocked"
const OUTCOME_DEVIATED: String = "deviated"
const OUTCOME_TRAPPED: String = "trapped"

var columns: int = 7
var rows: int = 5
var projectile_count: int = 1
var diagonal: bool = false
var barrier_stock: int = 2
var mushroom_cell: int = 0
var emitter_cells: Array[int] = []
var emitter_dx: Array[int] = []
var emitter_dy: Array[int] = []
var stones: Array[int] = []
var barriers: Array[int] = []
var preview_paths: Array = []
var preview_dirs: Array = []
var last_outcomes: Array[String] = []
var last_paths: Array = []
var simulations: int = 0
var safe_count: int = 0
var feedback: String = ""
var _solution: Array = []


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	columns = clampi(SafeConvert.as_int(params.get("columns", 7), 7), 7, 8)
	rows = clampi(SafeConvert.as_int(params.get("rows", 5), 5), 5, 6)
	projectile_count = clampi(
		SafeConvert.as_int(params.get("projectiles", 1), 1), 1, 3)
	diagonal = SafeConvert.as_int(params.get("diagonal", 0), 0) != 0
	barrier_stock = clampi(
		SafeConvert.as_int(params.get("barriers", 2), 2), 2, 5)
	barrier_stock = maxi(barrier_stock, projectile_count)
	var stone_count: int = clampi(
		SafeConvert.as_int(params.get("stones", 3), 3), 0, 6)
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	_generate(rng, stone_count)
	reset()
	attempts = 1


func cell_index(x: int, y: int) -> int:
	return y * columns + x


func placed() -> int:
	var count: int = 0
	for barrier: int in barriers:
		if barrier >= 0:
			count += 1
	return count


## Simulação lógica pura de uma esfera, compartilhada pela sessão,
## pelo gerador e pela busca de verificação dos testes. Retorna
## {"outcome": hit|blocked|deviated|trapped, "path": células}.
## Estado repetido (célula+direção) é ricochete preso: a esfera
## nunca alcança o cogumelo, então conta como desviada.
static func simulate(p_columns: int, p_rows: int, p_mushroom: int,
		p_stones: Array[int], p_barriers: Array[int], start_cell: int,
		dx: int, dy: int) -> Dictionary:
	var path: Array[int] = [start_cell]
	var pos := Vector2i(start_cell % p_columns, start_cell / p_columns)
	var dir := Vector2i(dx, dy)
	var visited: Dictionary = {}
	for step: int in 4 * p_columns * p_rows + 16:
		var state_key: String = "%d,%d,%d,%d" % [pos.x, pos.y, dir.x, dir.y]
		if visited.has(state_key):
			return {"outcome": OUTCOME_TRAPPED, "path": path}
		visited[state_key] = true
		var next: Vector2i = pos + dir
		if next.x < 0 or next.x >= p_columns:
			# Laterais abertas: sair da arena é desvio.
			return {"outcome": OUTCOME_DEVIATED, "path": path}
		if next.y < 0 or next.y >= p_rows:
			# Paredes de pedra do topo/base: ricochete no lugar.
			dir.y = -dir.y
			continue
		pos = next
		var cell: int = pos.y * p_columns + pos.x
		path.append(cell)
		if cell == p_mushroom:
			return {"outcome": OUTCOME_HIT, "path": path}
		if cell < p_stones.size() and p_stones[cell] == 1:
			return {"outcome": OUTCOME_BLOCKED, "path": path}
		if cell < p_barriers.size() and p_barriers[cell] >= 0:
			var orientation: int = p_barriers[cell]
			if dir.x != 0 and dir.y != 0:
				# Diagonal: inverte a componente perpendicular.
				if orientation == ORIENTATION_HORIZONTAL:
					dir.y = -dir.y
				else:
					dir.x = -dir.x
			elif orientation == ORIENTATION_VERTICAL and dir.x != 0:
				return {"outcome": OUTCOME_BLOCKED, "path": path}
			elif orientation == ORIENTATION_HORIZONTAL and dir.y != 0:
				return {"outcome": OUTCOME_BLOCKED, "path": path}
			# Paralela ao segmento: passa ao lado.
	return {"outcome": OUTCOME_TRAPPED, "path": path}


func _generate(rng: RandomNumberGenerator, stone_count: int) -> void:
	for attempt: int in 512:
		var mushroom := Vector2i(
			rng.randi_range(2, columns - 3), rng.randi_range(2, rows - 3))
		if _try_layout(rng, mushroom, stone_count):
			return
	# Fallback fixo alcançável: nunca loop infinito, nunca arena
	# insolúvel (conferido para os extremos de parâmetros).
	var center := Vector2i(columns / 2, rows / 2)
	if _try_layout(rng, center, stone_count):
		return
	projectile_count = 1
	_try_layout(rng, center, 0)


## Monta emissores a partir do cogumelo (toda trajetória o atinge
## sem barreiras), escolhe uma barreira de referência por esfera e
## aceita só se o conjunto protege sem interferência mútua.
func _try_layout(rng: RandomNumberGenerator, mushroom: Vector2i,
		stone_count: int) -> bool:
	var cells: Array[int] = []
	var dxs: Array[int] = []
	var dys: Array[int] = []
	if diagonal:
		var combos: Array[int] = _shuffled(rng, [0, 1, 2, 3])
		for i: int in projectile_count:
			var combo: Vector2i = [Vector2i(1, 1), Vector2i(1, -1),
				Vector2i(-1, 1), Vector2i(-1, -1)][combos[i]]
			var emitter: Dictionary = _diagonal_emitter(mushroom, combo)
			if emitter.is_empty():
				return false
			cells.append(int(emitter["cell"]))
			dxs.append(int(emitter["dx"]))
			dys.append(int(emitter["dy"]))
	else:
		var sides: Array[int] = _shuffled(rng, [0, 1, 2, 3])
		for i: int in projectile_count:
			match sides[i]:
				0: # oeste, rumo leste
					cells.append(cell_index(0, mushroom.y))
					dxs.append(1)
					dys.append(0)
				1: # leste, rumo oeste
					cells.append(cell_index(columns - 1, mushroom.y))
					dxs.append(-1)
					dys.append(0)
				2: # norte, rumo sul
					cells.append(cell_index(mushroom.x, 0))
					dxs.append(0)
					dys.append(1)
				_: # sul, rumo norte
					cells.append(cell_index(mushroom.x, rows - 1))
					dxs.append(0)
					dys.append(-1)
	var mushroom_idx: int = cell_index(mushroom.x, mushroom.y)
	var empty_stones: Array[int] = []
	empty_stones.resize(columns * rows)
	var empty_barriers: Array[int] = []
	empty_barriers.resize(columns * rows)
	empty_barriers.fill(-1)
	var paths: Array = []
	for i: int in cells.size():
		if cells[i] == mushroom_idx or cells.count(cells[i]) > 1:
			return false
		var result: Dictionary = simulate(columns, rows, mushroom_idx,
			empty_stones, empty_barriers, cells[i], dxs[i], dys[i])
		if result["outcome"] != OUTCOME_HIT:
			return false
		paths.append(result["path"])
	# Barreira de referência por esfera: candidata sobre a
	# trajetória prevista (fora emissor/cogumelo) que sozinha já
	# protege aquela esfera; célula compartilhada só com a mesma
	# rotação.
	var solution: Array = []
	var solution_barriers: Array[int] = empty_barriers.duplicate()
	for i: int in cells.size():
		var path: Array = paths[i]
		var candidates: Array[int] = []
		for step: int in range(1, path.size() - 1):
			candidates.append(int(path[step]))
		candidates = _shuffled(rng, candidates)
		var orientations: Array[int] = []
		if diagonal:
			orientations.assign([ORIENTATION_VERTICAL,
				ORIENTATION_HORIZONTAL])
		else:
			orientations.append(ORIENTATION_VERTICAL if dxs[i] != 0
				else ORIENTATION_HORIZONTAL)
		if diagonal and rng.randi_range(0, 1) == 1:
			orientations.reverse()
		var chosen: Array[int] = []
		for candidate: int in candidates:
			for orientation: int in orientations:
				if solution_barriers[candidate] >= 0 \
						and solution_barriers[candidate] != orientation:
					continue
				var trial: Array[int] = empty_barriers.duplicate()
				trial[candidate] = orientation
				var alone: Dictionary = simulate(columns, rows,
					mushroom_idx, empty_stones, trial, cells[i],
					dxs[i], dys[i])
				if alone["outcome"] != OUTCOME_HIT:
					chosen.assign([candidate, orientation])
					break
			if not chosen.is_empty():
				break
		if chosen.is_empty():
			return false
		if solution_barriers[chosen[0]] < 0:
			solution.append(chosen)
			solution_barriers[chosen[0]] = chosen[1]
	if solution.size() > barrier_stock:
		return false
	# Em conjunto, sem interferência: esfera desviada por uma
	# barreira não pode ser redirecionada ao cogumelo por outra.
	for i: int in cells.size():
		var together: Dictionary = simulate(columns, rows, mushroom_idx,
			empty_stones, solution_barriers, cells[i], dxs[i], dys[i])
		if together["outcome"] == OUTCOME_HIT:
			return false
	# Pedras fora das trajetórias previstas, do cogumelo e dos
	# emissores: a prévia continua limpa e a solução continua
	# válida (pedra só bloqueia, nunca redireciona).
	var reserved: Dictionary = {mushroom_idx: true}
	for cell: int in cells:
		reserved[cell] = true
	for path: Array in paths:
		for cell: Variant in path:
			reserved[int(cell)] = true
	var stone_candidates: Array[int] = []
	for cell: int in columns * rows:
		if not reserved.has(cell):
			stone_candidates.append(cell)
	stone_candidates = _shuffled(rng, stone_candidates)
	var layout_stones: Array[int] = empty_stones.duplicate()
	for i: int in mini(stone_count, stone_candidates.size()):
		layout_stones[stone_candidates[i]] = 1
	mushroom_cell = mushroom_idx
	emitter_cells = cells
	emitter_dx = dxs
	emitter_dy = dys
	stones = layout_stones
	preview_paths = paths
	preview_dirs = []
	for path: Array in paths:
		preview_dirs.append(_path_dirs(path))
	_solution = solution
	return true


## Emissor diagonal por caminhada reversa a partir do cogumelo,
## com o mesmo ricochete das paredes: a trajetória prevista passa
## pelo cogumelo por construção (e é conferida por simulação).
func _diagonal_emitter(mushroom: Vector2i, combo: Vector2i) -> Dictionary:
	var edge_x: int = 0 if combo.x > 0 else columns - 1
	var pos: Vector2i = mushroom
	var reverse_dir := Vector2i(-combo.x, -combo.y)
	var steps: int = 0
	while pos.x != edge_x and steps < 64:
		var next: Vector2i = pos + reverse_dir
		if next.y < 0 or next.y >= rows:
			reverse_dir.y = -reverse_dir.y
			continue
		pos = next
		steps += 1
	if pos.x != edge_x or steps < 2:
		return {}
	return {"cell": cell_index(pos.x, pos.y),
		"dx": -reverse_dir.x, "dy": -reverse_dir.y}


static func _shuffled(rng: RandomNumberGenerator,
		values: Array[int]) -> Array[int]:
	var result: Array[int] = values.duplicate()
	for i: int in range(result.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: int = result[i]
		result[i] = result[j]
		result[j] = swap
	return result


## Direção de passagem por célula do caminho, codificada
## (dx+1)+3*(dy+1) para a vista desenhar as setas da prévia.
func _path_dirs(path: Array) -> Array[int]:
	var dirs: Array[int] = []
	for i: int in path.size():
		var from: int = int(path[maxi(0, i - 1)])
		var to: int = int(path[mini(path.size() - 1, i + 1)])
		var dx: int = clampi((to % columns) - (from % columns), -1, 1)
		var dy: int = clampi((to / columns) - (from / columns), -1, 1)
		dirs.append((dx + 1) + 3 * (dy + 1))
	return dirs


func apply_action(action: String, payload: Dictionary) -> bool:
	if solved or failed:
		return false
	match action:
		"place":
			if not PuzzleRun.valid_integer(payload.get("cell"), 0,
					columns * rows - 1) \
					or not PuzzleRun.valid_integer(
						payload.get("orientation"), 0, 1):
				return false
			var cell: int = int(payload["cell"])
			if barriers[cell] >= 0 or cell == mushroom_cell \
					or cell in emitter_cells or stones[cell] == 1 \
					or placed() >= barrier_stock:
				return false
			barriers[cell] = int(payload["orientation"])
			_after_build_change()
			return true
		"rotate":
			if not PuzzleRun.valid_integer(payload.get("cell"), 0,
					columns * rows - 1):
				return false
			var cell: int = int(payload["cell"])
			if barriers[cell] < 0:
				return false
			barriers[cell] = 1 - barriers[cell]
			_after_build_change()
			return true
		"remove":
			if not PuzzleRun.valid_integer(payload.get("cell"), 0,
					columns * rows - 1):
				return false
			var cell: int = int(payload["cell"])
			if barriers[cell] < 0:
				return false
			barriers[cell] = -1
			_after_build_change()
			return true
		"confirm":
			if emitter_cells.is_empty():
				return false
			_confirm()
			return true
	return false


func _after_build_change() -> void:
	# Resultado da simulação anterior não vale para a nova montagem.
	last_outcomes.clear()
	last_paths.clear()
	safe_count = 0
	progress = 0
	feedback = "Barreiras: %d de %d. Confirme a simulação." \
		% [placed(), barrier_stock]


func _confirm() -> void:
	simulations += 1
	last_outcomes.clear()
	last_paths.clear()
	safe_count = 0
	var hit_numbers: Array[String] = []
	for i: int in emitter_cells.size():
		var result: Dictionary = simulate(columns, rows, mushroom_cell,
			stones, barriers, emitter_cells[i], emitter_dx[i],
			emitter_dy[i])
		last_outcomes.append(result["outcome"])
		last_paths.append(result["path"])
		if result["outcome"] == OUTCOME_HIT:
			hit_numbers.append(str(i + 1))
		else:
			safe_count += 1
	progress = safe_count
	if hit_numbers.is_empty():
		solved = true
		feedback = "✦ Cogumelo intacto! Todas as esferas foram bloqueadas ou desviadas."
	else:
		attempts += 1
		if hit_numbers.size() == 1:
			feedback = "A esfera %s atingiu o cogumelo! Ajuste e confirme de novo, sem custo." \
				% hit_numbers[0]
		else:
			feedback = "As esferas %s atingiram o cogumelo! Ajuste e confirme de novo, sem custo." \
				% " e ".join(hit_numbers)


func _initial_feedback() -> String:
	var text: String = "Monte barreiras sobre o tracejado e confirme. Toque numa barreira para girá-la."
	if diagonal:
		text += " Esferas diagonais ricocheteiam nas paredes do topo e da base."
	return text


func reset() -> void:
	super()
	barriers.clear()
	barriers.resize(columns * rows)
	barriers.fill(-1)
	last_outcomes.clear()
	last_paths.clear()
	simulations = 0
	safe_count = 0
	progress = 0
	feedback = _initial_feedback()


func sequence_length() -> int:
	return emitter_cells.size()


func board_state() -> Dictionary:
	return {"columns": columns, "rows": rows, "mushroom": mushroom_cell,
		"emitter_cells": emitter_cells.duplicate(),
		"emitter_dx": emitter_dx.duplicate(),
		"emitter_dy": emitter_dy.duplicate(),
		"stones": stones.duplicate(), "barriers": barriers.duplicate(),
		"preview_paths": preview_paths.duplicate(true),
		"preview_dirs": preview_dirs.duplicate(true),
		"last_outcomes": last_outcomes.duplicate(),
		"last_paths": last_paths.duplicate(true),
		"projectiles": emitter_cells.size(),
		"diagonal": 1 if diagonal else 0,
		"stock": barrier_stock, "placed": placed(),
		"simulations": simulations, "safe_count": safe_count,
		"feedback": feedback}
