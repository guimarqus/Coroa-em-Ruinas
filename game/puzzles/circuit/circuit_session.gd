class_name CircuitSession
extends PuzzleSession
## Conectores N/E/S/O em bits; energia só atravessa conexões recíprocas.

const STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
var size: int
var cells: Array[int] = []
var initial: Array[int] = []
var solution: Array[int] = [] # referência privada para validação de geração
var energized: Array[int] = []
var targets: Array[int] = []


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	size = clampi(int(definition.parameters.get("size", 3)), 3, 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	cells.resize(size * size)
	cells.fill(0)
	# Caminho serpenteado conhecido, com atalhos/distratores válidos.
	var path: Array[int] = []
	for y: int in size:
		for x: int in size:
			path.append(y * size + (x if y % 2 == 0 else size - 1 - x))
	for i: int in range(path.size() - 1):
		var a: int = path[i]
		var b: int = path[i + 1]
		var direction: int = STEPS.find(Vector2i(b % size - a % size, b / size - a / size))
		cells[a] |= 1 << direction
		cells[b] |= 1 << ((direction + 2) % 4)
	targets = [path[-1]]
	if size == 5:
		targets.append(path[path.size() / 2])
	# Conectores T nos níveis maiores: saídas excedentes são permitidas.
	if size > 3:
		for i: int in range(1, cells.size() - 1, 3):
			cells[i] |= 1 << rng.randi_range(0, 3)
	solution = cells.duplicate()
	for i: int in cells.size():
		for turn: int in rng.randi_range(0, 3):
			cells[i] = rotated(cells[i])
	_refresh()
	# Fonte tem uma saída; girá-la para fora quebra qualquer solução inicial.
	if solved:
		cells[0] = 1
		_refresh()
	initial = cells.duplicate()


static func rotated(mask: int) -> int:
	return ((mask << 1) & 15) | (mask >> 3)


func apply_action(action: String, payload: Dictionary) -> bool:
	if action != "rotate" or not PuzzleRun.valid_integer(payload.get("cell"), 0, cells.size() - 1):
		return false
	var cell: int = int(payload["cell"])
	cells[cell] = rotated(cells[cell])
	_refresh()
	return true


func _refresh() -> void:
	energized = [0]
	var cursor: int = 0
	while cursor < energized.size():
		var cell: int = energized[cursor]
		cursor += 1
		for direction: int in 4:
			var next: Vector2i = Vector2i(cell % size, cell / size) + STEPS[direction]
			if next.x < 0 or next.y < 0 or next.x >= size or next.y >= size:
				continue
			var neighbor: int = next.y * size + next.x
			if cells[cell] & (1 << direction) and cells[neighbor] & (1 << ((direction + 2) % 4)):
				if neighbor not in energized:
					energized.append(neighbor)
	solved = true
	progress = 0
	for target: int in targets:
		if target in energized:
			progress += 1
		else:
			solved = false


func reset() -> void:
	super()
	cells = initial.duplicate()
	_refresh()


func board_state() -> Dictionary:
	return {"size": size, "cells": cells.duplicate(), "energized": energized.duplicate(),
		"targets": targets.duplicate(), "source": 0}
