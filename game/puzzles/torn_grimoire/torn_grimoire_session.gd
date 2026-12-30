class_name TornGrimoireSession
extends PuzzleSession
## MP15 — Grimório Rasgado (especificação §4): reconstruir uma
## ilustração original do jogo (céu com lua/estrelas, coroa, torre,
## árvores, cogumelos e colinas desenhados por formas próprias na
## vista — nenhuma imagem externa) a partir de fragmentos rasgados.
## A prévia reduzida da ilustração fica sempre visível (no fácil por
## regra da especificação; nos demais como referência opcional que
## decidimos manter, para não virar outro puzzle de memória).
## Fragmentos começam embaralhados na bandeja; tocar num fragmento e
## depois numa célula encaixa (ocupante volta à bandeja — trocar),
## tocar em fragmento já encaixado e noutra célula troca os dois, e
## tocar na bandeja devolve o fragmento. Cada fragmento tem motivo,
## tom de fundo e marcas nas bordas (recorte marcado: vizinhos da
## ilustração partilham a mesma marca no lado comum; borda externa
## não tem marca). Vitória: cada célula mostra o conteúdo da prévia.
## Fragmentos com conteúdo idêntico são equivalentes e
## intercambiáveis — a vitória compara conteúdo, não identidade.
##
## Fácil (definição atual): 3×2, sem rotação. Médio 3×3 e difícil
## 4×4 com rotação de fragmentos (botão/tecla R na vista; fragmento
## girado não conta como certo) são parâmetros ainda não selecionados
## em jogo. Prêmio: +300 pontos (reward_kind "points", como
## MP10/MP11/MP13/MP14) — a especificação aceita "baú, fragmento
## cosmético ou pontos"; não há baú/cosmético no jogo, decisão
## registrada no plano.
##
## Geração determinística por seed: cena por linha (céu/meio/chão),
## marcas de borda sorteadas por adjacência, ids de fragmento e ordem
## da bandeja embaralhados (bandeja nunca nasce na ordem da
## ilustração). A prévia é pública por desenho do puzzle; seed e o
## mapa fragmento→casa são privados e nunca vão ao estado público.

const MOTIF_MOON: int = 0
const MOTIF_STAR: int = 1
const MOTIF_CROWN: int = 2
const MOTIF_TOWER: int = 3
const MOTIF_TREE: int = 4
const MOTIF_MUSHROOM: int = 5
const MOTIF_HILL: int = 6
const MOTIF_FLOWER: int = 7
const MOTIF_CLOUD: int = 8
const MOTIF_CRYSTAL: int = 9

var columns: int = 3
var rows: int = 2
var rotation_enabled: bool = false
## Conteúdo de cada fragmento por id: {motif, tone, edges[4]}.
var pieces: Array[Dictionary] = []
## Conteúdo esperado por célula (a prévia pública).
var preview: Array[Dictionary] = []
## Célula -> id do fragmento encaixado, ou -1.
var grid: Array[int] = []
## Posição da bandeja -> id do fragmento, ou -1.
var tray: Array[int] = []
## Giro de cada fragmento (0–3 quartos de volta; só no difícil).
var rotations: Array[int] = []
var moves: int = 0
var correct: int = 0
var feedback: String = ""
var _home: Array[int] = []
var _initial_tray: Array[int] = []
var _initial_rotations: Array[int] = []


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	columns = clampi(SafeConvert.as_int(params.get("columns", 3), 3), 2, 4)
	rows = clampi(SafeConvert.as_int(params.get("rows", 2), 2), 2, 4)
	rotation_enabled = SafeConvert.as_int(params.get("rotation", 0), 0) == 1
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	_generate(rng)
	reset()
	attempts = 1


func total() -> int:
	return columns * rows


func _generate(rng: RandomNumberGenerator) -> void:
	var count: int = total()
	preview.clear()
	# Marcas por adjacência: verticais entre colunas, horizontais
	# entre linhas; os dois lados do recorte partilham a marca.
	var vertical_marks: Array[int] = []
	for i: int in rows * (columns - 1):
		vertical_marks.append(rng.randi_range(1, 3))
	var horizontal_marks: Array[int] = []
	for i: int in (rows - 1) * columns:
		horizontal_marks.append(rng.randi_range(1, 3))
	var crown_cell: int = _crown_cell()
	for cell: int in count:
		var x: int = cell % columns
		var y: int = cell / columns
		var edges: Array[int] = [0, 0, 0, 0]
		if y > 0:
			edges[0] = horizontal_marks[(y - 1) * columns + x]
		if x < columns - 1:
			edges[1] = vertical_marks[y * (columns - 1) + x]
		if y < rows - 1:
			edges[2] = horizontal_marks[y * columns + x]
		if x > 0:
			edges[3] = vertical_marks[y * (columns - 1) + x - 1]
		preview.append({"motif": _motif_for(cell, crown_cell, rng),
			"tone": _tone_for(y, rng), "edges": edges})
	# Ids embaralhados: o id não revela a casa do fragmento.
	var order: Array[int] = []
	for cell: int in count:
		order.append(cell)
	_shuffle(order, rng)
	pieces.clear()
	_home.clear()
	for piece_id: int in count:
		pieces.append(preview[order[piece_id]].duplicate(true))
		_home.append(order[piece_id])
	# Bandeja embaralhada e nunca na ordem da ilustração: pelo menos
	# metade das posições difere da ordem de leitura da prévia.
	_initial_tray.clear()
	for piece_id: int in count:
		_initial_tray.append(piece_id)
	for attempt: int in 64:
		_shuffle(_initial_tray, rng)
		var misplaced: int = 0
		for slot: int in count:
			if _home[_initial_tray[slot]] != slot:
				misplaced += 1
		if misplaced * 2 >= count:
			break
	_initial_rotations.clear()
	_initial_rotations.resize(count)
	_initial_rotations.fill(0)
	if rotation_enabled:
		var turned: int = 0
		for piece_id: int in count:
			_initial_rotations[piece_id] = rng.randi_range(0, 3)
			if _initial_rotations[piece_id] != 0:
				turned += 1
		# Pelo menos metade nasce girada, senão a regra não aparece.
		var cursor: int = 0
		while turned * 2 < count and cursor < count:
			if _initial_rotations[cursor] == 0:
				_initial_rotations[cursor] = 1 + cursor % 3
				turned += 1
			cursor += 1


## A coroa fica no centro da linha do meio (ou da primeira, no 3×2
## ela coroa o céu) — uma só por ilustração.
func _crown_cell() -> int:
	var y: int = 0 if rows == 2 else rows / 2
	return y * columns + columns / 2


func _motif_for(cell: int, crown_cell: int, rng: RandomNumberGenerator) -> int:
	if cell == crown_cell:
		return MOTIF_CROWN
	var y: int = cell / columns
	if y == 0:
		return [MOTIF_MOON, MOTIF_STAR, MOTIF_CLOUD, MOTIF_STAR][rng.randi_range(0, 3)]
	if y == rows - 1:
		return [MOTIF_MUSHROOM, MOTIF_HILL, MOTIF_FLOWER,
			MOTIF_MUSHROOM][rng.randi_range(0, 3)]
	return [MOTIF_TOWER, MOTIF_TREE, MOTIF_CRYSTAL,
		MOTIF_TREE][rng.randi_range(0, 3)]


func _tone_for(y: int, rng: RandomNumberGenerator) -> int:
	if y == 0:
		return rng.randi_range(0, 1)
	if y == rows - 1:
		return rng.randi_range(4, 5)
	return rng.randi_range(2, 3)


func apply_action(action: String, payload: Dictionary) -> bool:
	if solved or failed:
		return false
	match action:
		"place":
			if not PuzzleRun.valid_integer(payload.get("slot"), 0, total() - 1) \
					or not PuzzleRun.valid_integer(payload.get("cell"), 0, total() - 1):
				return false
			var slot: int = int(payload["slot"])
			var cell: int = int(payload["cell"])
			if tray[slot] < 0:
				return false
			var occupant: int = grid[cell]
			grid[cell] = tray[slot]
			tray[slot] = occupant
			moves += 1
			_refresh("Fragmento encaixado na grade.")
			return true
		"move":
			if not PuzzleRun.valid_integer(payload.get("from"), 0, total() - 1) \
					or not PuzzleRun.valid_integer(payload.get("to"), 0, total() - 1):
				return false
			var from_cell: int = int(payload["from"])
			var to_cell: int = int(payload["to"])
			if from_cell == to_cell or grid[from_cell] < 0:
				return false
			var swap: int = grid[to_cell]
			grid[to_cell] = grid[from_cell]
			grid[from_cell] = swap
			moves += 1
			_refresh("Fragmentos trocados de lugar.")
			return true
		"return":
			if not PuzzleRun.valid_integer(payload.get("cell"), 0, total() - 1):
				return false
			var cell: int = int(payload["cell"])
			if grid[cell] < 0:
				return false
			var slot: int = tray.find(-1)
			if slot < 0:
				return false
			tray[slot] = grid[cell]
			grid[cell] = -1
			moves += 1
			_refresh("Fragmento devolvido à bandeja.")
			return true
		"rotate":
			if not rotation_enabled \
					or not PuzzleRun.valid_integer(payload.get("piece"), 0, total() - 1):
				return false
			var piece: int = int(payload["piece"])
			rotations[piece] = (rotations[piece] + 1) % 4
			moves += 1
			_refresh("Fragmento girado um quarto de volta.")
			return true
	return false


func _refresh(message: String) -> void:
	correct = 0
	for cell: int in total():
		if cell_is_correct(cell):
			correct += 1
	progress = correct
	if correct == total():
		solved = true
		feedback = "✦ Ilustração reconstruída em %d movimentos!" % moves
	else:
		feedback = "%s %d de %d fragmentos no lugar certo." \
			% [message, correct, total()]


## Certo = conteúdo igual ao da prévia (equivalentes valem) e sem giro.
func cell_is_correct(cell: int) -> bool:
	var piece: int = grid[cell]
	return piece >= 0 and rotations[piece] == 0 \
		and same_content(pieces[piece], preview[cell])


static func same_content(a: Dictionary, b: Dictionary) -> bool:
	return int(a.get("motif", -1)) == int(b.get("motif", -2)) \
		and int(a.get("tone", -1)) == int(b.get("tone", -2)) \
		and a.get("edges", []) == b.get("edges", [0])


func reset() -> void:
	super()
	grid.clear()
	grid.resize(total())
	grid.fill(-1)
	tray = _initial_tray.duplicate()
	rotations = _initial_rotations.duplicate()
	moves = 0
	correct = 0
	progress = 0
	feedback = "Toque num fragmento da bandeja e depois numa célula da grade. Compare com a ilustração e as marcas das bordas."
	if rotation_enabled:
		feedback += " Fragmento girado não encaixa: gire com o botão ↻."


func sequence_length() -> int:
	return total()


func board_state() -> Dictionary:
	return {"columns": columns, "rows": rows, "grid": grid.duplicate(),
		"tray": tray.duplicate(), "pieces": pieces.duplicate(true),
		"preview": preview.duplicate(true),
		"rotations": rotations.duplicate(), "correct": correct,
		"total": total(), "moves": moves,
		"rotation": 1 if rotation_enabled else 0, "feedback": feedback}


func _shuffle(values: Array[int], rng: RandomNumberGenerator) -> void:
	for i: int in range(values.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: int = values[i]
		values[i] = values[j]
		values[j] = swap
