class_name ElementalSortSession
extends PuzzleSession
## MP19 — Ordenação Elemental (especificação §4): separar cristais
## por elemento em recipientes sem rótulo. Tocar na origem e depois
## no destino transfere só o cristal do topo (regra exibida na
## vista) para recipiente vazio ou com o mesmo elemento no topo,
## respeitando a capacidade. Vitória: cada elemento agrupado num
## único recipiente (todo recipiente não vazio puro e tantos
## recipientes ocupados quantos elementos), cristais conservados.
## Desfazer não tem penalidade; beco sem movimentos avisa para
## desfazer/recomeçar, nunca falha.
##
## Fácil (definição atual): 3 elementos, capacidade 4, 2 recipientes
## auxiliares. Médio (4 elementos, 2 auxiliares) e difícil
## (5 elementos, 1 auxiliar — menos espaço livre) são parâmetros da
## definição ainda não selecionados em jogo. Prêmio: +300 pontos
## (reward_kind "points", como MP13–MP17; a especificação pede
## "pontos ou escolha da próxima peça" e a escolha já foi o prêmio
## do MP18).
##
## Geração determinística por seed: embaralhamento reversível a
## partir do estado agrupado (tubos cheios de um elemento +
## auxiliares vazios). Cada passo do embaralhamento tira o topo de
## um recipiente cujo segundo cristal é igual ao topo (ou que só
## tem esse cristal) e o coloca em qualquer recipiente com espaço:
## o movimento inverso é sempre legal pelas regras reais, então a
## sequência inversa é uma solução garantida — nunca embaralha
## arbitrariamente. Exige recipientes mistos e nenhum já completo;
## a solução gerada é privada e provada jogando-a na adoção, como
## a seed nunca vai ao estado público (recipientes/seleção são
## públicos). Elemento é glifo + nome + cor, nunca só cor.

const ELEMENT_NAMES: Array[String] = ["Fogo", "Gelo", "Natureza",
	"Arcano", "Lua"]
const ELEMENT_GLYPHS: Array[String] = ["▲", "●", "■", "★", "☾"]
const MAX_ATTEMPTS: int = 64

var elements: int = 3
var capacity: int = 4
var aux_tubes: int = 2
## Recipientes: pilhas de ids de elemento, base primeiro, topo por
## último. Sem rótulo: qualquer recipiente serve a qualquer elemento.
var tubes: Array = []
## Origem escolhida (estado compartilhado da sessão, como o par do
## MP13: em rede o servidor serializa a seleção de todos).
var selected: int = -1
var moves: int = 0
var feedback: String = ""
var _initial: Array = []
var _solution: Array = []
var _history: Array = []


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	elements = clampi(SafeConvert.as_int(params.get("elements", 3), 3), 3, 5)
	capacity = clampi(SafeConvert.as_int(params.get("capacity", 4), 4), 3, 4)
	aux_tubes = clampi(SafeConvert.as_int(params.get("aux_tubes", 2), 2), 1, 2)
	var scramble_moves: int = clampi(SafeConvert.as_int(
		params.get("scramble_moves", 0), 0), 0, 80)
	if scramble_moves == 0:
		scramble_moves = elements * 10 - 10
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	var generated: Dictionary = {}
	for attempt: int in MAX_ATTEMPTS:
		generated = _scramble(rng, scramble_moves)
		if _acceptable(generated["tubes"]):
			break
	if not _adopt(generated):
		# Inalcançável com parâmetros limitados (a inversa do
		# embaralhamento é legal por construção); se acontecer,
		# entrega o estado agrupado girado em vez de insolúvel.
		_adopt(_fallback())
	reset()
	attempts = 1


func tube_count() -> int:
	return elements + aux_tubes


## Elementos já agrupados num recipiente puro e completo.
func grouped_count() -> int:
	var grouped: int = 0
	for tube: Array in tubes:
		if tube.size() == capacity and _is_pure(tube):
			grouped += 1
	return grouped


## Destinos legais a partir da origem escolhida (público: deriva só
## do estado visível; a vista contorna esses recipientes).
func legal_destinations() -> Array[int]:
	var result: Array[int] = []
	if solved or failed or selected < 0:
		return result
	for tube: int in tube_count():
		if _can_move(selected, tube):
			result.append(tube)
	return result


func apply_action(action: String, payload: Dictionary) -> bool:
	if solved or failed:
		return false
	if action == "undo":
		if _history.is_empty():
			feedback = "Nada para desfazer: nenhum cristal foi movido."
			return true
		var last: Array = _history.pop_back()
		var crystal: int = tubes[int(last[1])].pop_back()
		tubes[int(last[0])].append(crystal)
		selected = -1
		moves = maxi(0, moves - 1)
		_refresh("Movimento desfeito, sem penalidade.")
		return true
	if action == "select":
		if not PuzzleRun.valid_integer(payload.get("tube"), 0,
				tube_count() - 1):
			return false
		var tube: int = int(payload["tube"])
		if selected < 0:
			if tubes[tube].is_empty():
				feedback = "Recipiente %d está vazio: toque num com cristal no topo." \
					% (tube + 1)
				return true
			selected = tube
			feedback = "%s %s do recipiente %d escolhido: toque no destino (vazio ou com %s no topo)." \
				% [ELEMENT_GLYPHS[top_of(tube)], ELEMENT_NAMES[top_of(tube)],
					tube + 1, ELEMENT_GLYPHS[top_of(tube)]]
			return true
		if tube == selected:
			selected = -1
			feedback = "Seleção cancelada. Toque na origem do próximo cristal."
			return true
		return _move(selected, tube)
	if action == "move":
		if not PuzzleRun.valid_integer(payload.get("from"), 0,
				tube_count() - 1) or not PuzzleRun.valid_integer(
				payload.get("to"), 0, tube_count() - 1):
			return false
		return _move(int(payload["from"]), int(payload["to"]))
	return false


## Transferência do topo com explicação sincronizada quando ilegal
## dentro do tabuleiro (como a parede do MP09): estado intacto e,
## vindo de seleção, a origem continua escolhida para tentar outro
## destino sem custo.
func _move(from_tube: int, to_tube: int) -> bool:
	if from_tube == to_tube:
		feedback = "Origem e destino são o mesmo recipiente %d." % (from_tube + 1)
		return true
	if tubes[from_tube].is_empty():
		feedback = "Recipiente %d está vazio: nada para transferir." \
			% (from_tube + 1)
		return true
	var crystal: int = top_of(from_tube)
	if tubes[to_tube].size() >= capacity:
		feedback = "Recipiente %d está cheio (capacidade %d): %s %s não cabe." \
			% [to_tube + 1, capacity, ELEMENT_GLYPHS[crystal],
				ELEMENT_NAMES[crystal]]
		return true
	if not tubes[to_tube].is_empty() and top_of(to_tube) != crystal:
		feedback = "Topo incompatível: %s %s só pousa em recipiente vazio ou sobre %s %s." \
			% [ELEMENT_GLYPHS[crystal], ELEMENT_NAMES[crystal],
				ELEMENT_GLYPHS[crystal], ELEMENT_NAMES[crystal]]
		return true
	tubes[to_tube].append(tubes[from_tube].pop_back())
	_history.append([from_tube, to_tube])
	selected = -1
	moves += 1
	_refresh("")
	return true


func _refresh(message: String) -> void:
	progress = grouped_count()
	if _is_solved():
		solved = true
		feedback = "✦ Cristais separados: cada elemento no seu recipiente!"
	elif not message.is_empty():
		feedback = message
	elif not _has_useful_move():
		feedback = "Sem movimentos úteis: desfaça o último ou recomece, sem penalidade."
	else:
		feedback = "Toque na origem e depois no destino."


func reset() -> void:
	super()
	tubes = _duplicate_tubes(_initial)
	selected = -1
	moves = 0
	_history.clear()
	progress = grouped_count()
	feedback = "Separe os cristais: um elemento por recipiente (topo sobre topo igual ou vazio)."


func sequence_length() -> int:
	return elements


func board_state() -> Dictionary:
	return {"elements": elements, "capacity": capacity,
		"aux_tubes": aux_tubes, "tubes": _duplicate_tubes(tubes),
		"selected": selected, "destinations": legal_destinations(),
		"grouped": grouped_count(), "moves": moves,
		"feedback": feedback}


func top_of(tube: int) -> int:
	return int(tubes[tube][-1]) if not tubes[tube].is_empty() else -1


func _can_move(from_tube: int, to_tube: int) -> bool:
	return from_tube != to_tube and not tubes[from_tube].is_empty() \
		and tubes[to_tube].size() < capacity \
		and (tubes[to_tube].is_empty()
			or top_of(to_tube) == top_of(from_tube))


func _is_pure(tube: Array) -> bool:
	for crystal: int in tube:
		if crystal != int(tube[0]):
			return false
	return not tube.is_empty()


func _is_solved() -> bool:
	var occupied: int = 0
	for tube: Array in tubes:
		if tube.is_empty():
			continue
		occupied += 1
		if not _is_pure(tube):
			return false
	# Cristais conservados: ocupados == elementos implica cada
	# elemento inteiro num único recipiente.
	return occupied == elements


## Movimento útil = legal e que não apenas muda um recipiente puro
## completo (ou pilha pura) para um vazio sem separar nada.
func _has_useful_move() -> bool:
	for from_tube: int in tube_count():
		for to_tube: int in tube_count():
			if not _can_move(from_tube, to_tube):
				continue
			if tubes[to_tube].is_empty() and _is_pure(tubes[from_tube]):
				continue
			return true
	return false


## Embaralhamento reversível: passo tira o topo de um recipiente
## cujo segundo cristal é igual ao topo (ou único) e põe em
## qualquer recipiente com espaço, evitando desfazer o passo
## anterior; prefere destino com topo diferente (mistura) e origem
## já mista. A solução é a sequência inversa dos passos.
func _scramble(rng: RandomNumberGenerator, scramble_moves: int) -> Dictionary:
	var layout: Array = []
	for element: int in elements:
		var tube: Array[int] = []
		tube.resize(capacity)
		tube.fill(element)
		layout.append(tube)
	for aux: int in aux_tubes:
		layout.append([])
	var steps: Array = []
	var previous: Array = [-1, -1]
	for step: int in scramble_moves:
		var options: Array = []
		var best_score: int = -1
		for source: int in layout.size():
			if layout[source].is_empty():
				continue
			var crystal: int = int(layout[source][-1])
			if layout[source].size() > 1 \
					and int(layout[source][-2]) != crystal:
				continue
			for dest: int in layout.size():
				if dest == source or layout[dest].size() >= capacity:
					continue
				if previous[0] == dest and previous[1] == source:
					continue
				var score: int = 0
				if not layout[dest].is_empty() \
						and int(layout[dest][-1]) != crystal:
					score += 2
				if not _is_pure(layout[source]):
					score += 1
				options.append([score, source, dest])
				best_score = maxi(best_score, score)
		if options.is_empty():
			break
		var pool: Array = options
		if rng.randf() < 0.85:
			pool = options.filter(func(option: Array) -> bool:
				return int(option[0]) == best_score)
		var chosen: Array = pool[rng.randi_range(0, pool.size() - 1)]
		var source: int = int(chosen[1])
		var dest: int = int(chosen[2])
		layout[dest].append(layout[source].pop_back())
		steps.append([dest, source])
		previous = [source, dest]
	steps.reverse()
	return {"tubes": layout, "solution": steps}


## Tabuleiro inicial digno: não resolvido, pelo menos tantos
## recipientes mistos quantos elementos e nenhum já completo.
func _acceptable(layout: Array) -> bool:
	var mixed: int = 0
	for tube: Array in layout:
		if tube.size() == capacity and _is_pure(tube):
			return false
		if not tube.is_empty() and not _is_pure(tube):
			mixed += 1
	return mixed >= elements


## Recuo determinístico: gira o topo de cada elemento para o
## recipiente seguinte (solução = girar de volta), sempre válido.
func _fallback() -> Dictionary:
	var layout: Array = []
	for element: int in elements:
		var tube: Array[int] = []
		tube.resize(capacity)
		tube.fill(element)
		layout.append(tube)
	for aux: int in aux_tubes:
		layout.append([])
	var steps: Array = []
	for element: int in elements:
		var dest: int = (element + 1) % elements
		# Libera espaço no destino antes de receber o topo alheio.
		layout[elements].append(layout[dest].pop_back())
		layout[dest].append(layout[element].pop_back())
		steps.append([dest, element])
		steps.append([elements, dest])
	steps.reverse()
	return {"tubes": layout, "solution": steps}


## Fixa o tabuleiro e prova a solução jogando-a movimento a
## movimento pelas regras reais.
func _adopt(generated: Dictionary) -> bool:
	if generated.is_empty():
		return false
	_initial = _duplicate_tubes(generated["tubes"])
	_solution = generated["solution"].duplicate(true)
	reset()
	if solved or _is_solved():
		return false
	for step: Array in _solution:
		if not apply_action("move", {"from": int(step[0]),
				"to": int(step[1])}):
			return false
	var solution_wins: bool = solved
	reset()
	attempts = 1
	return solution_wins


func _duplicate_tubes(source: Array) -> Array:
	var result: Array = []
	for tube: Array in source:
		result.append(tube.duplicate())
	return result
