class_name PuzzleSession
extends RefCounted
## Lógica pura de um puzzle de sequência de runas (sem cena): o painel
## mostra/coleta toques e esta sessão decide acerto/erro/solução.
## Errar zera o progresso da tentativa, sem outra penalidade (gentil).

enum PressResult { CORRECT_STEP, WRONG, SOLVED, IGNORED }

var definition: PuzzleDefinition
var progress: int = 0
var attempts: int = 1
var solved: bool = false
## Falha por regra do próprio puzzle (ex.: tentativas esgotadas no
## MP05), distinta do prazo do servidor. PuzzleRun vira FAILED.
var failed: bool = false
## Relógio monotônico da simulação/servidor, injetado pelo PuzzleRun
## (dispatch/public_state). Sessões temporais (MP06) julgam por ele —
## nunca por timestamp vindo do cliente (ADR-0009).
var now_msec: int = 0
## Sequência efetiva da instância: a da definição, ou gerada pela
## seed quando a dificuldade pede outro comprimento (memória de
## runas média/difícil). O painel/estado público leem daqui.
var sequence: Array[String] = []


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	definition = p_definition
	if definition == null:
		return
	sequence = definition.sequence.duplicate()
	var wanted: int = clampi(SafeConvert.as_int(
		definition.parameters.get("sequence_length", 0), 0), 0, 8)
	if wanted > 0 and wanted != sequence.size():
		sequence = _generate_sequence(wanted, puzzle_seed)


## Sequência reproduzível pela seed, sem repetir a runa anterior
## (memória justa: cada passo é uma decisão nova).
func _generate_sequence(length: int, puzzle_seed: int) -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	var result: Array[String] = []
	while result.size() < length:
		var rune_id: String = RuneCatalog.ORDER[
			rng.randi_range(0, RuneCatalog.ORDER.size() - 1)]
		if not result.is_empty() and rune_id == result[-1]:
			continue
		result.append(rune_id)
	return result


func press(rune_id: String) -> int:
	if solved or definition == null or sequence.is_empty():
		return PressResult.IGNORED
	if rune_id == sequence[progress]:
		progress += 1
		if progress >= sequence.size():
			solved = true
			return PressResult.SOLVED
		return PressResult.CORRECT_STEP
	progress = 0
	attempts += 1
	return PressResult.WRONG


## Avança o relógio injetado (nunca retrocede). Retorna true se o
## estado público mudou por passagem de tempo (ex.: rodada expirada).
func advance_time(at_msec: int) -> bool:
	now_msec = maxi(now_msec, at_msec)
	return false


func sequence_length() -> int:
	return sequence.size() if definition != null else 0


## Contrato comum; regras de grades vivem em subclasses, sem dependência de UI.
func apply_action(action: String, payload: Dictionary) -> bool:
	if action != "press" or not payload.get("rune") is String:
		return false
	if payload["rune"] not in RuneCatalog.ORDER:
		return false
	return press(payload["rune"]) != PressResult.IGNORED


func board_state() -> Dictionary:
	return {}


func reset() -> void:
	progress = 0
	attempts += 1
	solved = false
	failed = false
