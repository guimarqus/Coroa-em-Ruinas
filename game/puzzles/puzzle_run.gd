class_name PuzzleRun
extends RefCounted
## Uma instância autoritativa. Não conhece cenas, rede, save nem animação.
## Um peer envia ids monotônicos; reconexão usa novo peer, mesma instância.

const PROTOCOL_VERSION: int = 1
var instance_id: String
var match_id: String
var definition: PuzzleDefinition
var session: PuzzleSession
var revision: int = 0
var status: String = "ACTIVE"
var deadline_msec: int = -1
var seed_value: int
var between: bool = false
var choice_options: Array[String] = []
var choice_pending: bool = false
var choice_deadline_msec: int = -1
var _last_actions: Dictionary = {}


func _init(p_definition: PuzzleDefinition, p_match_id: String,
		p_seed: int, is_network: bool, is_between: bool = false,
		accessible: bool = false) -> void:
	definition = p_definition
	match_id = p_match_id
	between = is_between
	instance_id = "%s/%s/%s" % [match_id, definition.id, "between" if between else "during"]
	seed_value = p_seed
	session = PuzzleRegistry.create_session(definition, p_seed, is_network, accessible)
	if is_network and not between and definition.network_seconds > 0:
		deadline_msec = Time.get_ticks_msec() + definition.network_seconds * 1000


static func valid_integer(value: Variant, minimum: int, maximum: int) -> bool:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT]:
		return false
	var number: float = float(value)
	return is_finite(number) and number == floor(number) and number >= minimum and number <= maximum


func expire(now: int) -> void:
	# Relógio da simulação/servidor injetado na sessão (MP06 julga por
	# ele; rodada expirada muda o estado público e sobe a revisão).
	# MP16 difícil resolve por estabilidade temporal: a transição
	# para SOLVED também acontece aqui, e quem concede a recompensa
	# (uma única vez) é a simulação, no tick ou na próxima ação.
	if status == "ACTIVE" and session.advance_time(now):
		revision += 1
		if session.solved:
			status = "SOLVED"
		elif session.failed:
			status = "FAILED"
	if status == "ACTIVE" and deadline_msec >= 0 and now >= deadline_msec:
		status = "FAILED"
		revision += 1


func cancel() -> void:
	if status == "ACTIVE" or choice_pending:
		status = "CANCELLED"
		choice_pending = false
		revision += 1


func validate_envelope(message: Dictionary, actor: int) -> String:
	if not valid_integer(message.get("version"), PROTOCOL_VERSION, PROTOCOL_VERSION) or message.get("instance_id") != instance_id:
		return "Puzzle antigo ou versão incompatível."
	if not valid_integer(message.get("action_id"), 1, 9007199254740991):
		return "Identificador de ação inválido."
	var action_id: int = int(message["action_id"])
	if action_id <= int(_last_actions.get(actor, 0)):
		return "Ação já recebida."
	_last_actions[actor] = action_id
	# Revisão antiga é aceita e serializada (ações concorrentes de
	# jogadores diferentes ou cliques rápidos antes do próximo snapshot
	# não são punidos); só revisão futura é impossível/inválida. A
	# idempotência continua garantida pelo action_id monotônico.
	if not valid_integer(message.get("revision"), 0, 2147483647) or int(message["revision"]) > revision:
		return "O tabuleiro mudou. Tente novamente."
	if not message.get("action") is String or not message.get("payload") is Dictionary:
		return "Ação inválida."
	if (message["payload"] as Dictionary).size() > 5:
		return "Ação grande demais."
	return ""


func dispatch(message: Dictionary, actor: int, now: int) -> String:
	expire(now)
	var error: String = validate_envelope(message, actor)
	if not error.is_empty():
		return error
	if status != "ACTIVE":
		return "Este puzzle já terminou."
	session.advance_time(now)
	var action: String = message["action"]
	if action == "reset":
		session.reset()
	elif action == "skip":
		status = "SKIPPED"
	elif not session.apply_action(action, message["payload"]):
		return "Essa ação não cabe aqui. Confira a regra e tente novamente."
	if session.solved:
		status = "SOLVED"
	elif session.failed:
		status = "FAILED"
	revision += 1
	return ""


func take_reward() -> bool:
	if status != "SOLVED":
		return false
	status = "REWARDED"
	revision += 1
	return true


func public_state(now: int) -> Dictionary:
	expire(now)
	var state: Dictionary = {"version": PROTOCOL_VERSION, "instance_id": instance_id,
		"match_id": match_id, "definition_id": str(definition.id), "revision": revision,
		"kind": definition.kind, "title": definition.title, "instruction": definition.instruction,
		"clue": definition.clue, "progress": session.progress,
		"difficulty": definition.difficulty,
		"difficulty_label": definition.difficulty_label(),
		"length": session.sequence_length(), "attempts": session.attempts,
		"status": status, "active": status == "ACTIVE", "done": status == "REWARDED",
		"expired": status == "FAILED", "reward": definition.reward_points,
		"reward_label": definition.reward_label, "between": between,
		"deadline": maxf(0.0, float(deadline_msec - now) / 1000.0) if deadline_msec >= 0 else -1.0,
		"board": session.board_state(), "choices": choice_options.duplicate() if choice_pending else []}
	# Ordenação e futuros segredos nunca expõem a resposta; memória a ensina.
	if definition.kind == "memoria":
		state["sequence"] = session.sequence.duplicate()
	return state
