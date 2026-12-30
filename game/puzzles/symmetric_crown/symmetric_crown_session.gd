class_name SymmetricCrownSession
extends PuzzleSession
## MP12 — Coroa Simétrica (especificação §4): completar o lado
## editável de uma figura espelhada. Um eixo indicado (vertical ou
## horizontal) separa a metade de referência, fixa, do lado editável,
## que começa incompleto: algumas células já certas, outras erradas
## ou vazias. Tocar numa célula editável alterna o símbolo dela
## (vazio → ◆ losango → ★ estrela → vazio no fácil). Vitória quando
## cada célula editável reproduz a reflexão da sua correspondente na
## referência — validado por coordenadas espelhadas e tipo de símbolo.
##
## Fácil (definição atual): grade 4×4, eixo vertical ou horizontal
## sorteado pela seed, 2 símbolos. Média/difícil são parâmetros da
## definição ainda não selecionados em jogo: grade maior e irregular
## (células fora da figura, simétricas), 3 símbolos, dois eixos
## (referência no canto superior esquerdo, editável no inferior
## direito, demais cantos fixos derivados) e símbolos orientados
## (setas: a reflexão inverte o sentido no eixo — ▶ vira ◀ no eixo
## vertical, ▲ vira ▼ no horizontal; a regra é mostrada na vista).
## Com dimensão ímpar, a linha central fica sobre o eixo e é fixa.
## Prêmio: escolha da próxima peça (contrato "choose_next" já
## existente, como MP03), sem pontos extras.
##
## Geração determinística por seed a partir da figura simétrica
## completa: sorteia a referência, deriva a solução por reflexão e
## embaralha células editáveis garantindo início não resolvido, não
## trivial (erradas acima do mínimo) e com células já certas. Seed e
## solução são privadas: nunca vão ao estado público (a referência é
## pública por desenho — é dela que o jogador deduz o espelho).

const MAX_ATTEMPTS: int = 128
## Símbolos por valor: glifo + nome (nunca só cor). 0 = vazio;
## 4–7 = setas orientadas (só nos parâmetros difíceis).
const SYMBOL_GLYPHS: Array[String] = ["·", "◆", "★", "●", "▶", "◀", "▲", "▼"]
const SYMBOL_NAMES: Array[String] = ["vazio", "losango", "estrela",
	"círculo", "seta para a direita", "seta para a esquerda",
	"seta para cima", "seta para baixo"]
const INACTIVE: int = -1

var columns: int = 4
var rows: int = 4
## "vertical", "horizontal" ou "both" (dois eixos, parâmetros).
var axis: String = "vertical"
var oriented: bool = false
var irregular: bool = false
## Valores que o toque percorre, na ordem (sempre começa em 0).
var palette: Array[int] = [0, 1, 2]
## Valor atual de cada célula (linha×columns+coluna); INACTIVE =
## fora da figura (só na grade irregular).
var cells: Array[int] = []
var initial_cells: Array[int] = []
## 1 = célula editável ativa; 0 = referência fixa ou fora da figura.
var editable: Array[int] = []
var moves_used: int = 0
var feedback: String = ""
var _solution: Array[int] = []
var _min_wrong: int = 4
var _min_filled: int = 3
var _attempts_used: int = 0


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	columns = clampi(SafeConvert.as_int(params.get("columns", 4), 4), 4, 6)
	rows = clampi(SafeConvert.as_int(params.get("rows", 4), 4), 4, 6)
	oriented = SafeConvert.as_bool(params.get("oriented", false), false)
	irregular = SafeConvert.as_bool(params.get("irregular", false), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	var axis_mode: String = SafeConvert.as_string(params.get("axis", "random"), "random")
	axis = axis_mode if axis_mode in ["vertical", "horizontal", "both"] \
		else ("vertical" if rng.randi_range(0, 1) == 0 else "horizontal")
	var symbol_count: int = clampi(
		SafeConvert.as_int(params.get("symbols", 2), 2), 1, 3)
	palette = [0]
	for value: int in range(1, symbol_count + 1):
		palette.append(value)
	if oriented:
		if axis in ["vertical", "both"]:
			palette.append_array([4, 5])
		if axis in ["horizontal", "both"]:
			palette.append_array([6, 7])
	_min_filled = clampi(SafeConvert.as_int(params.get("min_filled", 3), 3), 1, 12)
	_min_wrong = clampi(SafeConvert.as_int(params.get("min_wrong", 4), 4),
		1, maxi(1, _editable_positions().size() - 1))
	var adopted: bool = false
	for attempt: int in MAX_ATTEMPTS:
		_attempts_used = attempt + 1
		if _adopt(_generate(rng)):
			adopted = true
			break
	if not adopted:
		# Fallback fixo e válido: geração nunca trava nem entrega
		# figura resolvida ou insolúvel, mesmo com parâmetros extremos.
		_adopt(_fallback())
	reset()
	attempts = 1


## Posições editáveis teóricas (sem máscara irregular): lado direito
## do eixo vertical, lado de baixo do horizontal, canto inferior
## direito com dois eixos. A linha central ímpar nunca é editável.
func _editable_positions() -> Array[int]:
	var result: Array[int] = []
	for y: int in rows:
		for x: int in columns:
			if _is_editable_pos(x, y):
				result.append(y * columns + x)
	return result


func _is_editable_pos(x: int, y: int) -> bool:
	match axis:
		"vertical":
			return 2 * x > columns - 1
		"horizontal":
			return 2 * y > rows - 1
		_:
			return 2 * x > columns - 1 and 2 * y > rows - 1


## Célula-fonte canônica: reflete a posição até o lado da referência
## (esquerda/cima). Fonte é a célula cuja canônica é ela mesma.
func _canonical_pos(x: int, y: int) -> Vector2i:
	var cx: int = x
	var cy: int = y
	if axis in ["vertical", "both"] and 2 * x > columns - 1:
		cx = columns - 1 - x
	if axis in ["horizontal", "both"] and 2 * y > rows - 1:
		cy = rows - 1 - y
	return Vector2i(cx, cy)


## Reflexões aplicadas para ir da fonte até (x, y): define como um
## símbolo orientado gira no espelho.
func _reflections_at(x: int, y: int) -> String:
	var vertical: bool = axis in ["vertical", "both"] and 2 * x > columns - 1
	var horizontal: bool = axis in ["horizontal", "both"] and 2 * y > rows - 1
	if vertical and horizontal:
		return "both"
	if vertical:
		return "vertical"
	if horizontal:
		return "horizontal"
	return "none"


## Símbolo refletido: formas simétricas não mudam; seta inverte o
## sentido no eixo da reflexão (▶↔◀ no vertical, ▲↔▼ no horizontal).
static func reflect_symbol(value: int, reflection: String) -> int:
	match reflection:
		"vertical":
			if value == 4:
				return 5
			if value == 5:
				return 4
		"horizontal":
			if value == 6:
				return 7
			if value == 7:
				return 6
		"both":
			return reflect_symbol(reflect_symbol(value, "vertical"), "horizontal")
	return value


## Célula correspondente no espelho (dois eixos = diagonal oposta).
static func mirror_cell(cell: int, p_columns: int, p_rows: int,
		p_axis: String) -> int:
	var x: int = cell % p_columns
	var y: int = cell / p_columns
	if p_axis in ["vertical", "both"]:
		x = p_columns - 1 - x
	if p_axis in ["horizontal", "both"]:
		y = p_rows - 1 - y
	return y * p_columns + x


static func symbol_glyph(value: int) -> String:
	return SYMBOL_GLYPHS[value] if value >= 0 and value < SYMBOL_GLYPHS.size() else "?"


static func symbol_name(value: int) -> String:
	return SYMBOL_NAMES[value] if value >= 0 and value < SYMBOL_NAMES.size() else "desconhecido"


## Uma tentativa de geração. Retorna {} quando o sorteio é trivial,
## resolvido ou pobre demais para os mínimos da definição.
func _generate(rng: RandomNumberGenerator) -> Dictionary:
	var inactive: Dictionary = {}
	var source_cells: Array[int] = []
	for y: int in rows:
		for x: int in columns:
			if _canonical_pos(x, y) == Vector2i(x, y):
				source_cells.append(y * columns + x)
	if irregular:
		# Fora da figura sempre em órbitas simétricas inteiras, e no
		# máximo um quarto das fontes, para sobrar figura jogável.
		var budget: int = maxi(1, source_cells.size() / 4)
		var shuffled: Array[int] = source_cells.duplicate()
		_shuffle(shuffled, rng)
		for cell: int in shuffled:
			if budget <= 0:
				break
			if rng.randf() < 0.55:
				inactive[cell] = true
				budget -= 1
	var source_values: Dictionary = {}
	var filled: int = 0
	var active_sources: int = 0
	for cell: int in source_cells:
		if inactive.has(cell):
			continue
		active_sources += 1
		var value: int = 0
		if rng.randf() >= 0.4:
			value = palette[rng.randi_range(1, palette.size() - 1)]
			filled += 1
		source_values[cell] = value
	if filled < _min_filled or filled >= active_sources:
		return {}
	var solution: Array[int] = _build_solution(source_values, inactive)
	var editable_active: Array[int] = []
	for cell: int in _editable_positions():
		if solution[cell] != INACTIVE:
			editable_active.append(cell)
	if editable_active.size() <= _min_wrong:
		return {}
	var wrong_count: int = mini(editable_active.size() - 1,
		_min_wrong + rng.randi_range(0, 2))
	var shuffled_editable: Array[int] = editable_active.duplicate()
	_shuffle(shuffled_editable, rng)
	var initial: Array[int] = solution.duplicate()
	for i: int in wrong_count:
		var cell: int = shuffled_editable[i]
		# A primeira célula errada com símbolo vira vazia: o lado
		# editável começa visivelmente incompleto, não só trocado.
		if i == 0 and solution[cell] != 0:
			initial[cell] = 0
		else:
			var options: Array[int] = []
			for value: int in palette:
				if value != solution[cell]:
					options.append(value)
			initial[cell] = options[rng.randi_range(0, options.size() - 1)]
	return {"cells": initial, "solution": solution}


## Layout de emergência determinístico: referência em padrão fixo,
## sem irregularidade, primeiras células editáveis deslocadas.
func _fallback() -> Dictionary:
	var source_values: Dictionary = {}
	var pattern: Array[int] = [1, 0, 2, 1, 2, 1, 0, 2, 1]
	var index: int = 0
	for y: int in rows:
		for x: int in columns:
			if _canonical_pos(x, y) == Vector2i(x, y):
				var value: int = pattern[index % pattern.size()]
				source_values[y * columns + x] = value if value in palette else 1
				index += 1
	var solution: Array[int] = _build_solution(source_values, {})
	var initial: Array[int] = solution.duplicate()
	var editable_active: Array[int] = _editable_positions()
	var wrong_count: int = mini(_min_wrong, editable_active.size() - 1)
	for i: int in wrong_count:
		var cell: int = editable_active[i]
		var at: int = palette.find(solution[cell])
		initial[cell] = palette[(at + 1) % palette.size()]
	return {"cells": initial, "solution": solution}


## Figura completa a partir das fontes: cada célula copia a fonte
## canônica com o símbolo refletido; órbita inativa fica fora.
func _build_solution(source_values: Dictionary, inactive: Dictionary) -> Array[int]:
	var solution: Array[int] = []
	solution.resize(columns * rows)
	for y: int in rows:
		for x: int in columns:
			var canonical: Vector2i = _canonical_pos(x, y)
			var source_cell: int = canonical.y * columns + canonical.x
			if inactive.has(source_cell):
				solution[y * columns + x] = INACTIVE
			else:
				solution[y * columns + x] = reflect_symbol(
					int(source_values.get(source_cell, 0)), _reflections_at(x, y))
	return solution


func _shuffle(values: Array[int], rng: RandomNumberGenerator) -> void:
	for i: int in range(values.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: int = values[i]
		values[i] = values[j]
		values[j] = swap


## Fixa o layout e prova a solução alternando as células erradas
## nesta sessão, como um jogador faria.
func _adopt(layout: Dictionary) -> bool:
	if layout.is_empty():
		return false
	initial_cells.assign(layout["cells"])
	_solution.assign(layout["solution"])
	editable.clear()
	for y: int in rows:
		for x: int in columns:
			var cell: int = y * columns + x
			editable.append(1 if _is_editable_pos(x, y)
				and _solution[cell] != INACTIVE else 0)
	if editable.count(1) <= _min_wrong or correct_count_of(initial_cells) \
			>= editable.count(1):
		return false
	reset()
	for cell: int in cells.size():
		if editable[cell] == 1:
			for turn: int in palette.size():
				if cells[cell] == _solution[cell]:
					break
				if not apply_action("cycle", {"cell": cell}):
					return false
	var solution_wins: bool = solved
	reset()
	attempts = 1
	return solution_wins


func apply_action(action: String, payload: Dictionary) -> bool:
	if solved or failed or action != "cycle" \
			or not PuzzleRun.valid_integer(payload.get("cell"), 0, cells.size() - 1):
		return false
	var cell: int = int(payload["cell"])
	# Referência fixa, linha do eixo e fora da figura recusam o toque.
	if editable[cell] != 1:
		return false
	var at: int = palette.find(cells[cell])
	cells[cell] = palette[(at + 1) % palette.size()]
	moves_used += 1
	_refresh()
	return true


func correct_count_of(values: Array[int]) -> int:
	var total: int = 0
	for cell: int in values.size():
		if editable[cell] == 1 and values[cell] == _solution[cell]:
			total += 1
	return total


func correct_count() -> int:
	return correct_count_of(cells)


func editable_total() -> int:
	return editable.count(1)


func _refresh() -> void:
	progress = correct_count()
	solved = progress == editable_total()
	if solved:
		feedback = "✦ A coroa está simétrica!"
	elif moves_used == 0:
		feedback = "Toque nas células com contorno para alternar o símbolo."
	else:
		var missing: int = editable_total() - progress
		feedback = "Falta 1 célula para a simetria." if missing == 1 \
			else "Faltam %d células para a simetria." % missing


func reset() -> void:
	super()
	cells = initial_cells.duplicate()
	moves_used = 0
	_refresh()


func sequence_length() -> int:
	return editable_total()


func board_state() -> Dictionary:
	var palette_entries: Array[Dictionary] = []
	for value: int in palette:
		palette_entries.append({"value": value, "glyph": symbol_glyph(value),
			"name": symbol_name(value)})
	return {"columns": columns, "rows": rows, "axis": axis,
		"oriented": oriented, "cells": cells.duplicate(),
		"editable": editable.duplicate(), "palette": palette_entries,
		"correct_count": correct_count(), "total": editable_total(),
		"moves_used": moves_used, "feedback": feedback}
