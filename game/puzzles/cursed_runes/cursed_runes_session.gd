class_name CursedRunesSession
extends PuzzleSession
## MP10 — Runas Amaldiçoadas (especificação §4): acender todas as
## runas de uma grade. Cada toque alterna a própria célula e as
## vizinhas ortogonais (cruz): canto alterna 3 células, borda 4 e
## centro 5. Qualquer sequência que atinja todas acesas vence —
## toques comutam e tocar duas vezes na mesma runa cancela o efeito.
##
## Fácil (definição atual): grade 3×3. Média/difícil são parâmetros
## da definição ainda não selecionados em jogo: 4×4 e 5×5 com mais
## movimentos de embaralhamento. Prêmio: pontos (+300 compartilhados,
## contrato "points" já existente, como MP05/MP07).
##
## Geração determinística por seed a partir do estado resolvido
## (todas acesas), aplicando movimentos legais: nunca repete a
## célula do movimento anterior (não cancela em seguida) e só aceita
## configuração não resolvida e não trivial — apagadas e tamanho da
## solução acima dos mínimos da definição. A solução é o conjunto de
## células tocadas um número ímpar de vezes na geração (paridade);
## repetir a sequência de geração também vence. Seed, sequência de
## geração e solução são privadas: nunca vão ao estado público.

const STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const MAX_ATTEMPTS: int = 128

var size: int = 3
## 1 = runa acesa (◆), 0 = apagada (◇), índice linha×size+coluna.
var cells: Array[int] = []
var initial_cells: Array[int] = []
var moves_used: int = 0
var feedback: String = ""
var _solution: Array[int] = []
var _generation_moves: Array[int] = []
var _scramble_moves: int = 5
var _min_dark: int = 3
var _min_solution: int = 3
var _attempts_used: int = 0


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	size = clampi(SafeConvert.as_int(params.get("size", 3), 3), 3, 5)
	_scramble_moves = clampi(SafeConvert.as_int(
		params.get("scramble_moves", 5), 5), 1, 40)
	_min_dark = clampi(SafeConvert.as_int(params.get("min_dark", 3), 3),
		1, size * size)
	_min_solution = clampi(SafeConvert.as_int(
		params.get("min_solution", 3), 3), 1, size * size)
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
		# grade resolvida ou insolúvel, mesmo com parâmetros extremos.
		_adopt(_fallback())
	reset()
	attempts = 1


## Movimentos legais a partir do resolvido. Retorna {} quando o
## sorteio termina resolvido ou trivial demais para a definição.
func _generate(rng: RandomNumberGenerator) -> Dictionary:
	var moves: Array[int] = []
	var previous: int = -1
	for step: int in _scramble_moves:
		var cell: int = rng.randi_range(0, size * size - 1)
		while cell == previous:
			cell = rng.randi_range(0, size * size - 1)
		moves.append(cell)
		previous = cell
	return _layout_from_moves(moves, true)


## Layout de emergência determinístico: cantos e centro (sem repetir
## célula). Em qualquer tamanho o resultado não está resolvido e a
## própria sequência o resolve.
func _fallback() -> Dictionary:
	var moves: Array[int] = [0, size - 1, (size - 1) * size,
		size * size - 1, (size / 2) * size + size / 2]
	return _layout_from_moves(moves, false)


## Aplica os movimentos sobre o estado resolvido e confere os
## critérios. Estrito (geração): apagadas e solução acima dos
## mínimos. Fallback só exige não resolvido e solucionável.
func _layout_from_moves(moves: Array[int], strict: bool) -> Dictionary:
	var layout: Array[int] = []
	layout.resize(size * size)
	layout.fill(1)
	var parity: Array[int] = []
	parity.resize(size * size)
	parity.fill(0)
	for cell: int in moves:
		parity[cell] ^= 1
		for affected: int in affected_cells(cell, size):
			layout[affected] ^= 1
	var dark: int = 0
	for value: int in layout:
		dark += 1 - value
	var solution: Array[int] = []
	for cell: int in parity.size():
		if parity[cell] == 1:
			solution.append(cell)
	if dark == 0 or solution.is_empty():
		return {}
	if strict and (dark < _min_dark or solution.size() < _min_solution):
		return {}
	return {"cells": layout, "solution": solution, "moves": moves}


## Fixa o layout e prova a solução jogando-a nesta sessão.
func _adopt(layout: Dictionary) -> bool:
	if layout.is_empty():
		return false
	initial_cells.assign(layout["cells"])
	_solution.assign(layout["solution"])
	_generation_moves.assign(layout["moves"])
	reset()
	for cell: int in _solution:
		if not apply_action("toggle", {"cell": cell}):
			return false
	var solution_wins: bool = solved
	reset()
	attempts = 1
	return solution_wins


func apply_action(action: String, payload: Dictionary) -> bool:
	if solved or failed or action != "toggle" \
			or not PuzzleRun.valid_integer(payload.get("cell"), 0, size * size - 1):
		return false
	var cell: int = int(payload["cell"])
	for affected: int in affected_cells(cell, size):
		cells[affected] ^= 1
	moves_used += 1
	_refresh()
	return true


func _refresh() -> void:
	progress = lit_count()
	solved = progress == size * size
	if solved:
		feedback = "✦ Todas as runas acesas!"
	elif moves_used == 0:
		feedback = "Selecione uma runa para ver a cruz; toque de novo para alternar."
	else:
		var dark: int = size * size - progress
		feedback = "Falta 1 runa apagada." if dark == 1 \
			else "Faltam %d runas apagadas." % dark


func lit_count() -> int:
	var total: int = 0
	for value: int in cells:
		total += value
	return total


func reset() -> void:
	super()
	cells = initial_cells.duplicate()
	moves_used = 0
	_refresh()


func sequence_length() -> int:
	return size * size


func board_state() -> Dictionary:
	return {"size": size, "cells": cells.duplicate(),
		"lit_count": lit_count(), "total": size * size,
		"moves_used": moves_used, "feedback": feedback}


## Células que um toque alterna: a própria e as vizinhas ortogonais
## dentro da grade (canto 3, borda 4, centro 5). A vista usa a mesma
## regra pura para a prévia da cruz, sem duplicar a mecânica.
static func affected_cells(cell: int, p_size: int) -> Array[int]:
	var result: Array[int] = [cell]
	var pos := Vector2i(cell % p_size, cell / p_size)
	for step: Vector2i in STEPS:
		var next: Vector2i = pos + step
		if next.x >= 0 and next.y >= 0 and next.x < p_size and next.y < p_size:
			result.append(next.y * p_size + next.x)
	return result
