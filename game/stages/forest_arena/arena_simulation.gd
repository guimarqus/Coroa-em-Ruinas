class_name ArenaSimulation
extends Node2D
## Simulação/regras da arena da Floresta (extraída de ForestArena no
## P1-3): estado da partida, fila/fantasma, peças físicas, habilidades
## e cooldowns, vento, vitória/derrota, pontuação, eventos replicados
## e puzzle coletivo em rede. Não conhece HUD, input, áudio, save nem
## apresentação: avisa a arena por sinais e ela desenha/toca/grava.
## O mesmo módulo roda no solo e no servidor autoritativo; no cliente
## ele só guarda o espelho do snapshot (quem aplica é a arena) e nunca
## avança timers/física. Peças e juntas são filhas deste nó (origem,
## sem transformada), nas mesmas coordenadas lógicas 1280x720.

signal ghost_changed
signal hud_changed
signal roots_changed
signal redraw_requested
signal message_requested(text: String, seconds: float)
signal piece_dropped(piece: Piece)
signal piece_impacted(piece: Piece, strength: float)
signal cast_presented(mage_id: String, slot: int, color: Color,
	target: Vector2)
signal between_puzzle_solved(reward: int)
signal match_finished(won: bool, reason: String, pieces_left: int,
	stars: int, show_between_puzzle: bool)

## Valores idênticos aos enums de ForestArena (snapshot/debug usam int).
enum Phase { PLAYING, WON, LOST }
enum Mode { SOLO, SERVER, CLIENT }

const DATA_DIR: String = "res://entities/pieces/data/"
const ROTATE_STEP: float = PI / 12.0
const PUZZLE_HEIGHT_RATIO: float = 0.4

var freeze_ability: FreezeAbilityDefinition = preload(
	"res://entities/characters/ice_mage/congelar.tres")

# Configuração da partida (a arena resolve menu/save/sala e escreve aqui).
var stage_index: int = 0
var stage: StageDefinition
var mage_id: String = "gelo"
var mage_def: MageDefinition
var mode: int = Mode.SOLO
var progress_enabled: bool = true

var definitions: Dictionary = {}
var materials: Dictionary = {}

# Estado da partida.
var phase: int = Phase.PLAYING
var queue_index: int = 0
var original_queue: Array[String] = []
var pieces: Array[Piece] = []
var lost_count: int = 0
var ghost_def: PieceDefinition
var ghost_material: MaterialDefinition
var ghost_pos: Vector2 = Vector2.ZERO
var ghost_rotation: float = 0.0
var has_ghost: bool = false
var pending_spawn_timer: float = -1.0
var last_dropped: Piece
var last_drop_elapsed: float = -100.0
var stable_timer: float = 0.0
var settled_timer: float = 0.0
var ability_cooldown: float = 0.0  # espelho solo (slot 0)
var cooldowns: Dictionary = {}  # slot -> segundos restantes (Etapa C)
var frozen: Dictionary = {}  # Piece -> segundos restantes
var frozen_piece: Piece
var freeze_timer: float = 0.0
var roots_joint: PinJoint2D
var roots_pieces: Array[Piece] = []
var roots_timer: float = 0.0
var roots_sets: Array[Dictionary] = []  # {joint, pieces, timer}
var cast_events: Array[Dictionary] = []
var cast_event_seq: int = 0
var cast_target: Vector2 = Vector2.ZERO
var puzzle_run: PuzzleRun
## Bolsa/catálogo do puzzle: compartilhado por referência com a
## sessão solo (GameSession) ou com a sala (servidor), para a
## anti-repetição atravessar fases e reinícios. O cliente nunca
## sorteia: só exibe o estado público recebido.
var puzzle_selector: PuzzleSelector = PuzzleSelector.new()
## Jogadores na partida (solo = 1; servidor injeta a contagem da
## sala a cada snapshot, pois entrada/saída muda durante a partida).
var player_count: int = 1
var match_serial: int = 0
var net_puzzle: Dictionary:
	get: return net_puzzle_state()
var _local_action_id: int = 0
var room_pending_bonus: int = 0  # bônus entre fases da sala (servidor)
var elapsed: float = 0.0
var max_height_ratio: float = 0.0
var puzzle_done: bool = false
var puzzle_bonus: int = 0
var puzzle_notified: bool = false
## Tempo Arcano (recompensa do MP06): queda lenta temporária,
## controlada pela simulação/servidor e replicada no snapshot.
var slow_fall_timer: float = 0.0
const SLOW_FALL_SECONDS: float = 20.0
const SLOW_FALL_GRAVITY_SCALE: float = 0.45
## Visão do futuro (recompensa do MP09): índice exclusivo na fila
## até onde as próximas peças ficam reveladas no HUD. A janela é
## absoluta: conforme as peças nascem (queue_index avança), ela
## encolhe até ser consumida; a fila em si nunca muda. Limpa no
## reinício e no fim da partida.
var reveal_end_index: int = 0
const REVEAL_COUNT: int = 3
var pending_bonus_snapshot: int = 0
var score: Dictionary = {}
var center_x: float = 640.0
var base_top_y: float = 640.0
var next_piece_id: int = 1


func load_catalog() -> void:
	for shape_id: String in ["tabua", "tabua_longa", "bloco", "pilar", "triangulo", "ele"]:
		definitions[shape_id] = load(DATA_DIR + shape_id + ".tres")
	for material_id: String in ["madeira", "pedra", "cogumelo"]:
		materials[material_id] = load(DATA_DIR + material_id + ".tres")


func goal_y() -> float:
	return base_top_y - stage.goal_height


func restart(pending_bonus: int) -> void:
	if original_queue.is_empty():
		original_queue = stage.piece_queue.duplicate()
	stage.piece_queue = original_queue.duplicate()
	_clear_roots()
	for piece: Piece in pieces:
		if is_instance_valid(piece):
			piece.queue_free()
	pieces.clear()
	phase = Phase.PLAYING
	queue_index = 0
	lost_count = 0
	stable_timer = 0.0
	settled_timer = 0.0
	ability_cooldown = 0.0
	cooldowns.clear()
	frozen.clear()
	frozen_piece = null
	freeze_timer = 0.0
	if puzzle_run != null:
		puzzle_run.cancel()
	puzzle_run = null
	match_serial += 1
	_local_action_id = 0
	cast_events.clear()
	last_dropped = null
	last_drop_elapsed = -100.0
	pending_spawn_timer = -1.0
	next_piece_id = 1
	elapsed = 0.0
	max_height_ratio = 0.0
	puzzle_done = false
	puzzle_bonus = 0
	puzzle_notified = false
	slow_fall_timer = 0.0
	reveal_end_index = 0
	score = {}
	pending_bonus_snapshot = pending_bonus
	_spawn_ghost()


## Intenções de simulação já traduzidas pela arena (input/rede viram
## estas chamadas; MENU/PUZZLE/cliente ficam na arena).


func move_ghost_to(value: float) -> void:
	if has_ghost and phase == Phase.PLAYING:
		ghost_pos.x = clampf(value, center_x - 330.0, center_x + 330.0)


func move_ghost_by(value: float) -> void:
	move_ghost_to(ghost_pos.x + value)


func rotate_ghost(direction: float) -> void:
	if has_ghost and phase == Phase.PLAYING:
		ghost_rotation = wrapf(ghost_rotation + ROTATE_STEP * signf(direction),
			-PI, PI)


func drop_ghost() -> Piece:
	if not has_ghost or phase != Phase.PLAYING:
		return null
	var piece := Piece.new()
	piece.net_id = next_piece_id
	next_piece_id += 1
	piece.setup(ghost_def, ghost_material)
	if slow_fall_timer > 0.0:
		piece.gravity_scale = SLOW_FALL_GRAVITY_SCALE
	piece.position = ghost_pos
	piece.rotation = ghost_rotation
	add_child(piece)
	pieces.append(piece)
	last_dropped = piece
	last_drop_elapsed = elapsed
	piece.first_contact.connect(_on_piece_first_contact)
	piece.impacted.connect(_on_piece_impacted)
	has_ghost = false
	pending_spawn_timer = 3.0
	if mode == Mode.SERVER:
		_record_event("drop", -1, "", piece.global_position)
	piece_dropped.emit(piece)
	ghost_changed.emit()
	hud_changed.emit()
	return piece


## Solo: habilidade do mago escolhido (slot 0). Servidor: cada jogador
## conjura a do seu mago com cooldown individual (cast_ability_as).


func cast_ability(requested_mage_id: String) -> bool:
	if requested_mage_id != mage_id:
		return false
	return cast_ability_as(0, requested_mage_id)


## Etapa C: valida fase/cooldown individual e executa o efeito do mago
## pedido. Quem chama no servidor já conferiu turno e dono do mago.


func cast_ability_as(slot: int, requested_mage_id: String) -> bool:
	if phase != Phase.PLAYING:
		return false
	if float(cooldowns.get(slot, 0.0)) > 0.0:
		return false
	var def: MageDefinition = MageCatalog.get_mage(requested_mage_id)
	if str(def.id) != requested_mage_id:
		return false
	var cast_ok: bool = false
	match requested_mage_id:
		"gelo":
			cast_ok = _cast_freeze()
		"fogo":
			cast_ok = _cast_fire_blast(def)
		"natureza":
			cast_ok = _cast_roots(def)
		"arcano":
			cast_ok = _cast_arcane_return(def)
	if not cast_ok:
		return false
	cooldowns[slot] = def.cooldown_seconds
	if slot == 0:
		ability_cooldown = def.cooldown_seconds
	if mode == Mode.SERVER:
		_record_event("cast", slot, requested_mage_id, cast_target)
	cast_presented.emit(requested_mage_id, slot, def.color, cast_target)
	hud_changed.emit()
	return true


func ability_cooldown_for(slot: int) -> float:
	return float(cooldowns.get(slot, 0.0))


func reset_all_cooldowns() -> void:
	cooldowns.clear()
	ability_cooldown = 0.0


func _record_event(kind: String, slot: int, event_mage_id: String,
		pos: Vector2) -> void:
	cast_event_seq += 1
	cast_events.append({"seq": cast_event_seq, "kind": kind,
		"slot": slot, "mage_id": event_mage_id,
		"x": snappedf(pos.x, 0.1), "y": snappedf(pos.y, 0.1)})
	while cast_events.size() > 8:
		cast_events.pop_front()


## Compatibilidade Fase 1/2 (testes, bots, servidor).


func cast_freeze() -> bool:
	return cast_ability("gelo")


func _cast_freeze() -> bool:
	var target: Piece = highest_piece()
	if target == null or target.is_frozen:
		return false
	target.apply_freeze(freeze_ability)
	frozen[target] = freeze_ability.duration_seconds
	frozen_piece = target
	freeze_timer = freeze_ability.duration_seconds
	cast_target = target.global_position
	return true


## Fogo: detona a peça mais alta; vizinhas levam empurrão radial.
## Contrapartida: o empurrão pode derrubar a própria torre.


func _cast_fire_blast(def: MageDefinition) -> bool:
	var target: Piece = highest_piece()
	if target == null:
		return false
	var center: Vector2 = target.global_position
	cast_target = center
	_remove_piece(target)
	for piece: Piece in pieces:
		if not is_instance_valid(piece) or piece.is_lost or piece.is_frozen:
			continue
		var offset: Vector2 = piece.global_position - center
		var distance: float = offset.length()
		if distance > def.effect_radius:
			continue
		var falloff: float = 1.0 - distance / def.effect_radius
		# Para fora e para cima: empurrar para baixo seria absorvido
		# pela pilha; o risco real é tombar as vizinhas de lado.
		var side: float = signf(offset.x)
		if side == 0.0:
			side = 1.0 if piece.net_id % 2 == 0 else -1.0
		var direction: Vector2 = Vector2(side * 0.85, -0.55).normalized()
		piece.sleeping = false
		piece.apply_central_impulse(direction
			* def.effect_strength * falloff * sqrt(piece.mass))
		piece.apply_torque_impulse(
			(direction.x * 900.0 * falloff) * sqrt(piece.mass))
	redraw_requested.emit()
	return true


## Natureza: junta física temporária entre as duas peças mais altas.
## Contrapartida: se uma cai, arrasta a outra; amortecimento alto.


func _cast_roots(def: MageDefinition) -> bool:
	var sorted: Array[Piece] = _pieces_by_height()
	if sorted.size() < 2:
		return false
	var a: Piece = sorted[0]
	var b: Piece = sorted[1]
	if a.global_position.distance_to(b.global_position) \
			> def.effect_radius:
		return false
	var joint := PinJoint2D.new()
	joint.position = (a.global_position + b.global_position) * 0.5
	joint.softness = 0.12
	add_child(joint)
	joint.node_a = joint.get_path_to(a)
	joint.node_b = joint.get_path_to(b)
	roots_sets.append({"joint": joint, "pieces": [a, b],
		"timer": def.duration_seconds})
	roots_joint = joint
	roots_pieces = [a, b]
	roots_timer = def.duration_seconds
	a.set_rooted(true)
	b.set_rooted(true)
	cast_target = joint.position
	roots_changed.emit()
	return true


func _clear_roots() -> void:
	for root_set: Dictionary in roots_sets.duplicate():
		_release_root_set(root_set)
	roots_sets.clear()
	roots_pieces.clear()
	roots_timer = 0.0
	roots_joint = null
	roots_changed.emit()


func _release_root_set(root_set: Dictionary) -> void:
	for piece: Piece in root_set.get("pieces", []):
		if is_instance_valid(piece):
			# Só solta se nenhuma outra raiz segura a peça.
			var held_elsewhere: bool = false
			for other: Dictionary in roots_sets:
				if other != root_set and piece in other.get("pieces", []):
					held_elsewhere = true
			if not held_elsewhere:
				piece.set_rooted(false)
	var joint: PinJoint2D = root_set.get("joint")
	if joint != null and is_instance_valid(joint):
		joint.queue_free()
	roots_sets.erase(root_set)
	if roots_joint == joint:
		roots_joint = null
		roots_pieces.clear()
		roots_timer = 0.0


## Arcano: a última peça solta (janela de 6 s) volta a ser a peça ativa.
## Se já nasceu a próxima, ela volta para a fila. Contrapartida: janela
## curta e cooldown de 20 s.


func _cast_arcane_return(def: MageDefinition) -> bool:
	var target: Piece = last_dropped
	if target == null or not is_instance_valid(target) or target.is_lost \
			or target.is_frozen:
		return false
	if elapsed - last_drop_elapsed > def.duration_seconds:
		return false
	cast_target = target.global_position
	var returned_def: PieceDefinition = target.definition
	var returned_material: MaterialDefinition = target.material_def
	_remove_piece(target)
	if has_ghost:
		queue_index = maxi(0, queue_index - 1)
	pending_spawn_timer = -1.0
	ghost_def = returned_def
	ghost_material = returned_material
	ghost_pos = Vector2(center_x, stage.spawn_height)
	ghost_rotation = 0.0
	has_ghost = true
	last_dropped = null
	ghost_changed.emit()
	return true


func _remove_piece(piece: Piece) -> void:
	frozen.erase(piece)
	if piece == frozen_piece:
		frozen_piece = null
		freeze_timer = 0.0
	for root_set: Dictionary in roots_sets.duplicate():
		if piece in root_set.get("pieces", []):
			_release_root_set(root_set)
	roots_changed.emit()
	if piece == last_dropped:
		last_dropped = null
	pieces.erase(piece)
	piece.queue_free()


func _pieces_by_height() -> Array[Piece]:
	var sorted: Array[Piece] = []
	for piece: Piece in pieces:
		if is_instance_valid(piece) and not piece.is_lost:
			sorted.append(piece)
	sorted.sort_custom(func(a: Piece, b: Piece) -> bool:
		return a.top_y() < b.top_y())
	return sorted


func highest_piece() -> Piece:
	var sorted: Array[Piece] = _pieces_by_height()
	return sorted[0] if not sorted.is_empty() else null


func can_cast_ability() -> bool:
	if ability_cooldown > 0.0:
		return false
	return can_cast_ability_for(mage_id)


func can_cast_ability_for(requested_mage_id: String) -> bool:
	if phase != Phase.PLAYING:
		return false
	var def: MageDefinition = MageCatalog.get_mage(requested_mage_id)
	match requested_mage_id:
		"gelo", "fogo":
			return highest_piece() != null
		"natureza":
			var sorted: Array[Piece] = _pieces_by_height()
			return sorted.size() >= 2 and sorted[0].global_position \
				.distance_to(sorted[1].global_position) \
				<= def.effect_radius
		"arcano":
			return last_dropped != null \
				and is_instance_valid(last_dropped) \
				and not last_dropped.is_lost \
				and not last_dropped.is_frozen \
				and elapsed - last_drop_elapsed \
					<= def.duration_seconds
	return false


func _spawn_ghost() -> void:
	if puzzle_run != null and puzzle_run.choice_pending:
		return
	if queue_index >= stage.piece_queue.size():
		has_ghost = false
		return
	var parts: PackedStringArray = stage.piece_queue[queue_index].split(":")
	ghost_def = definitions[parts[0]]
	ghost_material = materials[parts[1]]
	queue_index += 1
	ghost_pos = Vector2(center_x, stage.spawn_height)
	ghost_rotation = 0.0
	has_ghost = true


func _on_piece_first_contact(piece: Piece) -> void:
	if piece == last_dropped and pending_spawn_timer > 0.4:
		pending_spawn_timer = 0.4


func _on_piece_impacted(piece: Piece, strength: float) -> void:
	piece_impacted.emit(piece, strength)


## Peça assentada mais alta (já tocou algo): altura da estrutura.


func _highest_settled_piece() -> Piece:
	var best: Piece = null
	for piece: Piece in pieces:
		if not is_instance_valid(piece) or piece.is_lost \
				or not piece.has_contacted():
			continue
		if best == null or piece.top_y() < best.top_y():
			best = piece
	return best


func height_ratio() -> float:
	var highest: Piece = _highest_settled_piece()
	if highest == null:
		return 0.0
	return clampf((base_top_y - highest.top_y()) / stage.goal_height,
		0.0, 1.0)


func puzzle_available() -> bool:
	return mode == Mode.SOLO and phase == Phase.PLAYING \
		and not puzzle_done and (puzzle_run == null or puzzle_run.status == "ACTIVE") \
		and not stage.during_puzzle_path.is_empty() \
		and max_height_ratio >= PUZZLE_HEIGHT_RATIO


func update_timers(delta: float) -> void:
	elapsed += delta
	for slot: int in cooldowns.keys():
		cooldowns[slot] = maxf(0.0, float(cooldowns[slot]) - delta)
	ability_cooldown = float(cooldowns.get(0, ability_cooldown))
	if cooldowns.is_empty():
		ability_cooldown = maxf(0.0, ability_cooldown - delta)
	# Compatibilidade: freeze_timer/roots_timer legados funcionam
	# como teto do efeito mais recente (testes antigos os encurtam).
	if frozen_piece != null and frozen.has(frozen_piece) \
			and freeze_timer > 0.0:
		frozen[frozen_piece] = minf(float(frozen[frozen_piece]),
			freeze_timer)
	if not roots_sets.is_empty() and roots_timer > 0.0:
		var last_set: Dictionary = roots_sets[-1]
		last_set["timer"] = minf(float(last_set.get("timer", 0.0)),
			roots_timer)
	for piece: Piece in frozen.keys():
		if not is_instance_valid(piece) or piece.is_lost:
			frozen.erase(piece)
			continue
		frozen[piece] = float(frozen[piece]) - delta
		if float(frozen[piece]) <= 0.0:
			if piece.is_frozen:
				piece.release_freeze(freeze_ability)
			frozen.erase(piece)
	if frozen_piece != null and not frozen.has(frozen_piece):
		frozen_piece = null
		freeze_timer = 0.0
	elif frozen_piece != null:
		freeze_timer = float(frozen.get(frozen_piece, 0.0))
	for root_set: Dictionary in roots_sets.duplicate():
		root_set["timer"] = float(root_set.get("timer", 0.0)) - delta
		var pieces: Array = root_set.get("pieces", [])
		var roots_valid: bool = pieces.size() == 2 \
			and is_instance_valid(pieces[0]) \
			and is_instance_valid(pieces[1]) \
			and not (pieces[0] as Piece).is_lost \
			and not (pieces[1] as Piece).is_lost
		if float(root_set["timer"]) <= 0.0 or not roots_valid:
			_release_root_set(root_set)
	if not roots_sets.is_empty():
		roots_timer = float(roots_sets[-1].get("timer", 0.0))
	if slow_fall_timer > 0.0:
		slow_fall_timer -= delta
		if slow_fall_timer <= 0.0:
			slow_fall_timer = 0.0
			for piece: Piece in pieces:
				if is_instance_valid(piece):
					piece.gravity_scale = 1.0
			message_requested.emit("O Tempo Arcano terminou; a queda voltou ao normal.", 2.4)
			hud_changed.emit()
	if puzzle_run != null:
		puzzle_run.expire(Time.get_ticks_msec())
		# Resolução por passagem de tempo (estabilidade do MP16):
		# concede aqui, uma única vez (take_reward é idempotente).
		_grant_puzzle_reward()
		if puzzle_run.choice_pending and puzzle_run.choice_deadline_msec > 0 and Time.get_ticks_msec() >= puzzle_run.choice_deadline_msec:
			local_puzzle_action("choose_next", {"option": 0})
	if pending_spawn_timer > 0.0:
		pending_spawn_timer -= delta
		if pending_spawn_timer <= 0.0:
			pending_spawn_timer = -1.0
			_spawn_ghost()
			ghost_changed.emit()
			hud_changed.emit()


## Vento da fase 3: aceleração horizontal oscilante (px/s²), função pura
## do tempo de partida — testável e sincronizável na Etapa C.


func wind_accel_at(elapsed: float) -> float:
	if stage.wind_max_accel <= 0.0:
		return 0.0
	return stage.wind_max_accel * sin(
		TAU * elapsed / stage.wind_period_seconds)


func _apply_wind(delta: float) -> void:
	var accel: float = wind_accel_at(elapsed)
	if absf(accel) < 1.0:
		return
	for piece: Piece in pieces:
		if not is_instance_valid(piece) or piece.is_lost or piece.is_frozen:
			continue
		if base_top_y - piece.top_y() < stage.wind_min_height:
			continue
		if piece.sleeping:
			piece.sleeping = false
		piece.apply_central_force(Vector2(accel * piece.mass, 0.0))


func physics_step(delta: float) -> void:
	# Limpeza de peças fora da arena roda também após o fim da partida
	# (P1-4): uma peça ejetada (explosão + raízes) cruzava o limite no
	# mesmo quadro em que outra peça encerrava a partida e ficava
	# caindo para sempre no snapshot (y=259775, vel=6527 px/s).
	_check_lost_pieces()
	if phase != Phase.PLAYING:
		return
	_apply_wind(delta)
	var ratio: float = height_ratio()
	max_height_ratio = maxf(max_height_ratio, ratio)
	if mode == Mode.SOLO and not puzzle_notified and not puzzle_done \
			and max_height_ratio >= PUZZLE_HEIGHT_RATIO \
			and not stage.during_puzzle_path.is_empty():
		ensure_during_puzzle()
		puzzle_notified = true
		message_requested.emit(
			"✦ %s disponível! Abra o puzzle quando quiser." % puzzle_run.definition.title, 3.2)
		hud_changed.emit()
	if mode == Mode.SERVER and puzzle_run == null \
			and max_height_ratio >= PUZZLE_HEIGHT_RATIO \
			and not stage.during_puzzle_path.is_empty():
		ensure_during_puzzle()
		message_requested.emit("✦ %s! Desafio coletivo disponível; a construção continua." % puzzle_run.definition.title, 3.6)
	var highest: Piece = _highest_settled_piece()
	var max_speed: float = 0.0
	var max_angular: float = 0.0
	for piece: Piece in pieces:
		if not is_instance_valid(piece) or piece.is_lost or piece.is_frozen:
			continue
		max_speed = maxf(max_speed, piece.linear_velocity.length())
		max_angular = maxf(max_angular, absf(piece.angular_velocity))
	var is_stable: bool = max_speed < stage.stable_linear_speed \
		and max_angular < stage.stable_angular_speed
	var reached: bool = highest != null and highest.top_y() <= goal_y()
	if reached and is_stable:
		stable_timer += delta
		if stable_timer >= stage.stability_seconds:
			finish(true)
			return
	else:
		stable_timer = 0.0
	# Derrota: fila esgotada e estrutura assentada ABAIXO da linha.
	# (Acima da linha, quem conta é a estabilidade da vitória — o
	# temporizador de derrota não pode vencer o de vitória.)
	if not reached and not has_ghost and pending_spawn_timer < 0.0 \
			and queue_index >= stage.piece_queue.size() \
			and is_stable and pieces.size() > 0:
		settled_timer += delta
		if settled_timer >= 1.0:
			finish(false, "As peças acabaram abaixo da runa.")
	else:
		settled_timer = 0.0


func _check_lost_pieces() -> void:
	for piece: Piece in pieces.duplicate():
		if not is_instance_valid(piece) or piece.is_lost:
			continue
		if piece.global_position.y > base_top_y + 170.0 \
				or absf(piece.global_position.x - center_x) > 720.0:
			piece.is_lost = true
			lost_count += 1
			_remove_piece(piece)
			if phase == Phase.PLAYING \
					and lost_count >= stage.lost_piece_limit:
				finish(false, "%d peças caíram da arena!" % stage.lost_piece_limit)
				return


## Encerra a partida: fixa fase, calcula pontuação/estrelas (mesma
## fórmula solo/servidor) e avisa a arena, que cuida de save, áudio,
## texto do resultado e HUD. No servidor, abre o puzzle entre fases e
## zera o bônus da sala consumido.


func finish(won: bool, reason: String = "") -> void:
	if phase != Phase.PLAYING:
		return
	if puzzle_run != null:
		puzzle_run.cancel()
	reveal_end_index = 0
	phase = Phase.WON if won else Phase.LOST
	var pieces_left: int = stage.piece_queue.size() - queue_index \
		+ (1 if has_ghost else 0)
	has_ghost = false
	var pending: int = pending_bonus_snapshot
	var stars: int = 0
	var show_between: bool = false
	if mode != Mode.CLIENT:
		score = ScoreCalculator.calculate(won, max_height_ratio, pieces_left,
			elapsed, lost_count, puzzle_bonus, pending)
		stars = ScoreCalculator.stars_for(
			int(score["total"]), won, stage.star2_score, stage.star3_score)
		show_between = won and not stage.between_puzzle_path.is_empty()
	if mode == Mode.SERVER:
		if pending > 0:
			room_pending_bonus = 0
		_record_event("won" if won else "lost", -1, "",
			Vector2(center_x, goal_y()))
		if show_between:
			_open_net_puzzle(load(stage.between_puzzle_path), -1.0)
	match_finished.emit(won, reason, pieces_left, stars, show_between)


func ensure_during_puzzle() -> PuzzleRun:
	if puzzle_run == null and phase == Phase.PLAYING and max_height_ratio >= PUZZLE_HEIGHT_RATIO:
		var legacy: PuzzleDefinition = load(stage.during_puzzle_path)
		var drawn: Dictionary = puzzle_selector.draw(legacy, stage.biome,
			stage.puzzle_difficulty, mode == Mode.SERVER,
			maxi(1, player_count))
		var selected: PuzzleDefinition = drawn["definition"]
		_open_net_puzzle(selected, float(selected.network_seconds))
	return puzzle_run


func _open_net_puzzle(definition: PuzzleDefinition, _deadline: float) -> void:
	if puzzle_run != null:
		puzzle_run.cancel()
	# Seed com entropia do processo (nunca o relógio da partida, que o
	# cliente poderia estimar): segredos de puzzle (MP05) e demais
	# sorteios não são dedutíveis de fora da simulação/servidor.
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# Acessibilidade solo (MP06): "reduzir efeitos" alonga o período,
	# alarga as zonas e remove o limite de tentativas. Em rede a
	# configuração é compartilhada e julgada pelo servidor (ADR-0009).
	puzzle_run = PuzzleRun.new(definition, "%d:%d" % [get_instance_id(), match_serial],
		rng.randi(), mode == Mode.SERVER, definition.kind == "ordem",
		mode == Mode.SOLO and GameSettings.reduce_effects)


func local_puzzle_action(action: String, payload: Dictionary) -> String:
	if puzzle_run == null:
		return "Puzzle indisponível."
	_local_action_id += 1
	return apply_puzzle_action({"version": PuzzleRun.PROTOCOL_VERSION,
		"instance_id": puzzle_run.instance_id, "revision": puzzle_run.revision,
		"action_id": _local_action_id, "action": action, "payload": payload}, 0)


func apply_puzzle_action(message: Dictionary, actor: int) -> String:
	if mode == Mode.CLIENT or puzzle_run == null:
		return "Puzzle indisponível."
	if puzzle_run.between != (phase == Phase.WON):
		return "A partida mudou."
	if message.get("action") == "choose_next":
		var error: String = puzzle_run.validate_envelope(message, actor)
		if not error.is_empty():
			return error
		var payload: Dictionary = message["payload"]
		if not puzzle_run.choice_pending or not PuzzleRun.valid_integer(payload.get("option"), 0, puzzle_run.choice_options.size() - 1):
			return "Escolha indisponível."
		# A janela segura apenas o nascimento da próxima peça, não a torre.
		var chosen: int = queue_index + int(payload["option"])
		var original: String = stage.piece_queue[queue_index]
		stage.piece_queue[queue_index] = stage.piece_queue[chosen]
		stage.piece_queue[chosen] = original
		puzzle_run.choice_pending = false
		puzzle_run.revision += 1
		if not has_ghost:
			_spawn_ghost()
		ghost_changed.emit()
		hud_changed.emit()
		return ""
	var previous_attempts: int = puzzle_run.session.attempts
	var result: String = puzzle_run.dispatch(message, actor, Time.get_ticks_msec())
	if result.is_empty():
		_record_event("puzzle_wrong" if puzzle_run.session.attempts > previous_attempts else "puzzle_ok", -1, "", Vector2(center_x, 200))
	# Mesmo se a ação chegou depois da resolução temporal (MP16
	# estável) e foi recusada, a recompensa devida é concedida uma
	# única vez; take_reward protege contra duplicação.
	_grant_puzzle_reward()
	if result.is_empty():
		hud_changed.emit()
	return result


func _grant_puzzle_reward() -> void:
	if puzzle_run == null or not puzzle_run.take_reward():
		return
	var definition: PuzzleDefinition = puzzle_run.definition
	_record_event("puzzle_solved", -1, "", Vector2(center_x, 200))
	if puzzle_run.between:
		room_pending_bonus = definition.reward_points
		between_puzzle_solved.emit(room_pending_bonus)
	else:
		puzzle_done = true
		puzzle_bonus = definition.reward_points
		match definition.reward_kind:
			"recharge": reset_all_cooldowns()
			"slow_fall":
				slow_fall_timer = SLOW_FALL_SECONDS
				for piece: Piece in pieces:
					if is_instance_valid(piece) and not piece.is_lost:
						piece.gravity_scale = SLOW_FALL_GRAVITY_SCALE
			"reserve": stage.piece_queue.append("bloco:madeira")
			"reveal_next":
				# Revela as próximas peças sem mudar a fila; o HUD
				# (solo e snapshot) lê a janela da simulação.
				reveal_end_index = mini(queue_index + REVEAL_COUNT,
					stage.piece_queue.size())
			"choose_next":
				for i: int in range(queue_index, mini(queue_index + 3, stage.piece_queue.size())):
					puzzle_run.choice_options.append(stage.piece_queue[i])
				puzzle_run.choice_pending = not puzzle_run.choice_options.is_empty()
				if mode == Mode.SERVER and puzzle_run.choice_pending:
					puzzle_run.choice_deadline_msec = Time.get_ticks_msec() + 15000
	message_requested.emit("✦ %s resolvido! %s" % [definition.title,
		"+500 pontos na próxima fase" if puzzle_run.between else definition.reward_label], 3.4)


## Compatibilidade de entrada de runas, usando a mesma sessão e recompensa.
func press_net_puzzle_rune(rune_id: String, _slot: int) -> String:
	if mode != Mode.SERVER or puzzle_run == null or puzzle_run.definition.kind not in ["memoria", "ordem"]:
		return ""
	var attempts_before: int = puzzle_run.session.attempts
	var error: String = local_puzzle_action("press", {"rune": rune_id})
	if not error.is_empty():
		return ""
	if puzzle_run.status == "REWARDED":
		return "solved"
	var wrong: bool = puzzle_run.session.attempts > attempts_before
	_record_event("puzzle_wrong" if wrong else "puzzle_ok", _slot, "", Vector2(center_x, 200))
	return "wrong" if wrong else "correct"


## Peças reveladas pela Visão do futuro além da "A seguir" (que o
## HUD já mostra sempre): entradas da fila entre queue_index + 1 e
## reveal_end_index, sem alterar a fila. Vazio sem recompensa ativa
## ou depois que a janela foi consumida pelos nascimentos.
func revealed_queue_entries() -> Array[String]:
	var entries: Array[String] = []
	for i: int in range(queue_index + 1,
			mini(reveal_end_index, stage.piece_queue.size())):
		entries.append(stage.piece_queue[i])
	return entries


func net_puzzle_state() -> Dictionary:
	return puzzle_run.public_state(Time.get_ticks_msec()) if puzzle_run != null else {}


func force_spawn_next() -> void:
	pending_spawn_timer = -1.0
	if not has_ghost and phase == Phase.PLAYING:
		_spawn_ghost()
		ghost_changed.emit()
		hud_changed.emit()


## SERVER: estado autoritativo serializável p/ snapshot (20 Hz).
## Etapa C: fase da sala, eventos de magia/puzzle, raízes ligadas,
## puzzle coletivo, resultado/pontuação e vento viajam daqui; a lista
## de jogadores (nome/mago/cooldown) é acrescentada pelo NetSession.


func snapshot_state(hud_min: Dictionary, message: String,
		result: Dictionary) -> Dictionary:
	var piece_entries: Array[Dictionary] = []
	for piece: Piece in pieces:
		if not is_instance_valid(piece) or piece.is_lost:
			continue
		piece_entries.append({
			"id": piece.net_id, "shape": str(piece.definition.id),
			"material": str(piece.material_def.id),
			"x": snappedf(piece.global_position.x, 0.1),
			"y": snappedf(piece.global_position.y, 0.1),
			"rot": snappedf(piece.rotation, 0.001),
			"vx": snappedf(piece.linear_velocity.x, 0.1),
			"vy": snappedf(piece.linear_velocity.y, 0.1),
			"av": snappedf(piece.angular_velocity, 0.01),
			"frozen": piece.is_frozen, "slippery": piece.is_slippery(),
			"rooted": piece.is_rooted,
		})
	var ghost: Dictionary = {}
	if has_ghost and phase == Phase.PLAYING:
		ghost = {"shape": str(ghost_def.id), "material": str(ghost_material.id),
			"x": snappedf(ghost_pos.x, 0.1), "y": snappedf(ghost_pos.y, 0.1),
			"rot": snappedf(ghost_rotation, 0.001)}
	var roots: Array = []
	for root_set: Dictionary in roots_sets:
		var pair: Array = []
		for piece: Piece in root_set.get("pieces", []):
			if is_instance_valid(piece):
				pair.append(piece.net_id)
		if pair.size() == 2:
			roots.append(pair)
	return {
		"phase": int(phase), "message": message, "pieces": piece_entries,
		"ghost": ghost, "hud": hud_min,
		"lost": lost_count, "queue_index": queue_index,
		"stage_index": stage_index, "mage_id": mage_id,
		"stable_timer": stable_timer, "goal_y": goal_y(),
		"center_x": center_x, "base_top_y": base_top_y,
		"elapsed": snappedf(elapsed, 0.1),
		"height_ratio": snappedf(height_ratio(), 0.001),
		"max_height_ratio": snappedf(max_height_ratio, 0.001),
		"wind_accel": snappedf(wind_accel_at(elapsed), 0.1),
		"events": cast_events.duplicate(),
		"roots": roots, "puzzle": net_puzzle_state(),
		"slow_fall": snappedf(slow_fall_timer, 0.1),
		"reveal_end_index": reveal_end_index,
		"result": result, "score_total": int(score.get("total", 0)),
		"puzzle_bonus": puzzle_bonus,
		"pending_bonus": room_pending_bonus,
	}


## API de teste: estado da partida em dicionário.


func debug_state() -> Dictionary:
	return {
		"phase": int(phase), "pieces": pieces.size(), "lost": lost_count,
		"has_ghost": has_ghost, "queue_index": queue_index, "mode": mode,
		"stage_index": stage_index, "mage_id": mage_id,
		"ability_cooldown": ability_cooldown,
		"freeze_cooldown": ability_cooldown,
		"stable_timer": stable_timer, "elapsed": elapsed,
		"height_ratio": height_ratio(),
		"max_height_ratio": max_height_ratio,
		"puzzle_done": puzzle_done, "puzzle_bonus": puzzle_bonus,
		"puzzle_available": puzzle_available(),
		"rooted_pieces": roots_pieces.size(),
		"roots_sets": roots_sets.size(),
		"frozen_pieces": frozen.size(),
		"net_puzzle": net_puzzle_state(),
		"pending_bonus": room_pending_bonus,
		"wind_accel": wind_accel_at(elapsed),
		"score_total": int(score.get("total", 0)),
		"goal_y": goal_y(), "base_top_y": base_top_y, "center_x": center_x,
	}
