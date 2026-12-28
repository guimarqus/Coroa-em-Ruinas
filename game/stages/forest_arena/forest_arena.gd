class_name ForestArena
extends Node2D
## Arena da Floresta: simulação + apresentação.
## Fase 1 (SOLO): entrada produz intenções e a simulação local decide.
## Fase 2: SERVER roda a mesma simulação sem HUD/input local e replica
## snapshots; CLIENT não simula física — envia intenções ao servidor e
## exibe réplicas interpoladas (multiplayer/net_session.gd, ADR-0006).

enum Intent { MOVE_TO, MOVE_BY, ROTATE, DROP, FREEZE, RESTART, MENU }
enum Phase { PLAYING, WON, LOST }
enum Mode { SOLO, SERVER, CLIENT }

const PIECE_SCENE_PATH: String = "res://entities/pieces/piece.gd"
const DATA_DIR: String = "res://entities/pieces/data/"
const ROTATE_STEP: float = PI / 12.0
const KEY_MOVE_SPEED: float = 340.0
# Textura pintada de pedra do pedestal (Drummyfish, CC0).
const TEX_PEDESTAL: Texture2D = preload("res://stages/forest_arena/art/pedra_tijolos.png")

var rules: ArenaRules = preload("res://stages/forest_arena/regras_arena.tres")
var freeze_ability: FreezeAbilityDefinition = preload(
	"res://entities/characters/ice_mage/congelar.tres")

var _definitions: Dictionary = {}
var _materials: Dictionary = {}
var _background: ForestBackground
var _mage: IceMage
var _hud: Hud
var _pieces_root: Node2D

var _phase: Phase = Phase.PLAYING
var _queue_index: int = 0
var _pieces: Array[Piece] = []
var _lost_count: int = 0
var _ghost_def: PieceDefinition
var _ghost_material: MaterialDefinition
var _ghost_pos: Vector2 = Vector2.ZERO
var _ghost_rotation: float = 0.0
var _has_ghost: bool = false
var _pending_spawn_timer: float = -1.0
var _last_dropped: Piece
var _stable_timer: float = 0.0
var _settled_timer: float = 0.0
var _freeze_cooldown: float = 0.0
var _frozen_piece: Piece
var _freeze_timer: float = 0.0
var _message: String = ""
var _cast_beam_timer: float = 0.0
var _cast_target: Vector2 = Vector2.ZERO
var _impacts: Array[Dictionary] = []
var _time: float = 0.0
var _center_x: float = 640.0
var _base_top_y: float = 640.0
var mode: int = Mode.SOLO
var _next_piece_id: int = 1
var _replicas: Dictionary = {}  # id -> PieceReplica (só CLIENT)
var _net_state: Dictionary = {}  # último snapshot aplicado (só CLIENT)
var _pending_move_to: float = -1.0
var _pending_move_by: float = 0.0
var _move_flush_timer: float = 0.0


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	# Servidor pode ser iniciado direto nesta cena (-- --server --port=8910).
	if NetSession.current.server_requested and NetSession.current.mode != NetSession.Mode.SERVER:
		if not NetSession.current.start_server(NetSession.current.server_port):
			get_tree().quit(1)
			return
	mode = NetSession.current.mode
	var view: Vector2 = get_viewport_rect().size
	if mode == Mode.SOLO:
		_center_x = view.x * 0.5
		_base_top_y = view.y - 80.0
	else:
		# Multiplayer: coordenadas autoritativas fixas do espaço de design
		# 1280x720, independente do viewport do servidor/cliente (headless,
		# navegador, 19,5:9). O fundo continua usando o viewport real.
		_center_x = 640.0
		_base_top_y = 640.0
	_load_catalog()
	if mode != Mode.SERVER:
		_background = ForestBackground.new()
		_background.view_size = view
		_background.z_index = -10
		add_child(_background)
	_build_base()
	if mode != Mode.SERVER:
		_mage = IceMage.new()
		_mage.position = Vector2(_center_x - rules.base_width * 0.5 - 72.0, _base_top_y + 8.0)
		_mage.z_index = 5
		add_child(_mage)
	_pieces_root = Node2D.new()
	add_child(_pieces_root)
	if mode != Mode.SERVER:
		_hud = Hud.new()
		_hud.intent_requested.connect(apply_intent)
		add_child(_hud)
	if mode == Mode.CLIENT:
		NetSession.current.snapshot_received.connect(_apply_snapshot)
		NetSession.current.disconnected.connect(_push_hud)
		if not NetSession.current.last_snapshot.is_empty():
			_apply_snapshot(NetSession.current.last_snapshot)
		_push_hud()
	else:
		restart_match()
		if mode == Mode.SERVER:
			NetSession.current.register_server_arena(self)
	print("[Coroa em Ruínas] Arena carregada (modo %s). Peças na fila: %d" % [
		["SOLO", "SERVER", "CLIENT"][mode], rules.piece_queue.size()])


func _load_catalog() -> void:
	for shape_id: String in ["tabua", "tabua_longa", "bloco", "pilar", "triangulo", "ele"]:
		_definitions[shape_id] = load(DATA_DIR + shape_id + ".tres")
	for material_id: String in ["madeira", "pedra"]:
		_materials[material_id] = load(DATA_DIR + material_id + ".tres")


func _build_base() -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(_center_x, _base_top_y + 22.0)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(rules.base_width, 44.0)
	shape.shape = rect
	body.add_child(shape)
	var phys := PhysicsMaterial.new()
	phys.friction = 1.0
	body.physics_material_override = phys
	add_child(body)


func goal_y() -> float:
	return _base_top_y - rules.goal_height


func restart_match() -> void:
	for piece: Piece in _pieces:
		if is_instance_valid(piece):
			piece.queue_free()
	_pieces.clear()
	_phase = Phase.PLAYING
	_queue_index = 0
	_lost_count = 0
	_stable_timer = 0.0
	_settled_timer = 0.0
	_freeze_cooldown = 0.0
	_frozen_piece = null
	_freeze_timer = 0.0
	_last_dropped = null
	_pending_spawn_timer = -1.0
	_next_piece_id = 1
	_message = ""
	_spawn_ghost()
	_push_hud()


func apply_intent(intent: int, value: float) -> void:
	if intent == Intent.MENU:
		if mode == Mode.CLIENT:
			NetSession.current.leave_room()
		NetSession.current.mode = NetSession.Mode.SOLO
		get_tree().change_scene_to_file("res://ui/main_menu/main_menu.tscn")
		return
	if mode == Mode.CLIENT:
		_send_client_intent(intent, value)
		return
	match intent:
		Intent.MOVE_TO:
			if _has_ghost and _phase == Phase.PLAYING:
				_ghost_pos.x = clampf(value, _center_x - 330.0, _center_x + 330.0)
		Intent.MOVE_BY:
			apply_intent(Intent.MOVE_TO, _ghost_pos.x + value)
		Intent.ROTATE:
			if _has_ghost and _phase == Phase.PLAYING:
				_ghost_rotation = wrapf(_ghost_rotation + ROTATE_STEP * signf(value), -PI, PI)
		Intent.DROP:
			drop_ghost()
		Intent.FREEZE:
			cast_freeze()
		Intent.RESTART:
			restart_match()
	queue_redraw()
	_push_hud()


## CLIENT: intenções vão ao servidor (com espelho local da regra de vez só
## para não spammar; quem valida de verdade é o servidor). MOVE é limitado
## a 20 Hz com o valor mais recente, igual à taxa de snapshots.
func _send_client_intent(intent: int, value: float) -> void:
	var can_control: bool = _client_can_control()
	match intent:
		Intent.MOVE_TO:
			if can_control:
				_pending_move_to = value
		Intent.MOVE_BY:
			if can_control:
				_pending_move_by += value
		Intent.ROTATE, Intent.DROP:
			if can_control:
				_flush_pending_move()
				NetSession.current.send_intent(intent, value)
		Intent.FREEZE:
			if _client_can_freeze():
				NetSession.current.send_intent(intent, value)
		Intent.RESTART:
			NetSession.current.send_intent(intent, value)


func _flush_pending_move() -> void:
	if _pending_move_to >= 0.0:
		NetSession.current.send_intent(Intent.MOVE_TO, _pending_move_to)
		_pending_move_to = -1.0
	if _pending_move_by != 0.0:
		NetSession.current.send_intent(Intent.MOVE_BY, _pending_move_by)
		_pending_move_by = 0.0


func _client_can_control() -> bool:
	return NetSession.current.is_connected and not _net_state.is_empty() \
		and int(_net_state.get("turn", -1)) == NetSession.current.my_slot


func _client_players_connected() -> int:
	var count: int = 0
	for player: Dictionary in _net_state.get("players", []):
		if bool(player.get("connected", false)):
			count += 1
	return count


func _client_can_freeze() -> bool:
	if not NetSession.current.is_connected or _net_state.is_empty():
		return false
	return not _client_can_control() or _client_players_connected() < 2


## CLIENT: aplica o snapshot autoritativo (fantasma, réplicas, HUD, feixe).
func _apply_snapshot(snapshot: Dictionary) -> void:
	_net_state = snapshot
	_phase = int(snapshot.get("phase", Phase.PLAYING)) as Phase
	_message = str(snapshot.get("message", ""))
	_freeze_cooldown = float(snapshot.get("freeze_cooldown", 0.0))
	var ghost: Dictionary = snapshot.get("ghost", {})
	if ghost.is_empty():
		_has_ghost = false
	else:
		_has_ghost = true
		_ghost_def = _definitions[str(ghost["shape"])]
		_ghost_material = _materials[str(ghost["material"])]
		_ghost_pos = Vector2(float(ghost["x"]), float(ghost["y"]))
		_ghost_rotation = float(ghost["rot"])
	var cast: Dictionary = snapshot.get("cast", {})
	if not cast.is_empty() and float(cast.get("timer", 0.0)) > 0.05:
		_cast_target = Vector2(float(cast["x"]), float(cast["y"]))
		_cast_beam_timer = float(cast["timer"])
	var seen: Dictionary = {}
	for entry: Dictionary in snapshot.get("pieces", []):
		var piece_id: int = int(entry["id"])
		seen[piece_id] = true
		var pos := Vector2(float(entry["x"]), float(entry["y"]))
		var rot: float = float(entry["rot"])
		if _replicas.has(piece_id):
			(_replicas[piece_id] as PieceReplica).set_target(pos, rot,
				bool(entry.get("frozen", false)), bool(entry.get("slippery", false)))
		else:
			var replica := PieceReplica.new()
			replica.setup(piece_id, _definitions[str(entry["shape"])],
				_materials[str(entry["material"])], pos, rot)
			replica.set_target(pos, rot, bool(entry.get("frozen", false)),
				bool(entry.get("slippery", false)))
			_pieces_root.add_child(replica)
			_replicas[piece_id] = replica
	for piece_id: int in _replicas.keys():
		if not seen.has(piece_id):
			(_replicas[piece_id] as PieceReplica).queue_free()
			_replicas.erase(piece_id)
	queue_redraw()
	_push_hud()


func drop_ghost() -> Piece:
	if not _has_ghost or _phase != Phase.PLAYING:
		return null
	var piece := Piece.new()
	piece.net_id = _next_piece_id
	_next_piece_id += 1
	piece.setup(_ghost_def, _ghost_material)
	piece.position = _ghost_pos
	piece.rotation = _ghost_rotation
	_pieces_root.add_child(piece)
	_pieces.append(piece)
	_last_dropped = piece
	piece.first_contact.connect(_on_piece_first_contact)
	piece.impacted.connect(_on_piece_impacted)
	_has_ghost = false
	_pending_spawn_timer = 3.0
	_push_hud()
	return piece


func cast_freeze() -> bool:
	if _phase != Phase.PLAYING or _freeze_cooldown > 0.0:
		return false
	var target: Piece = _highest_piece()
	if target == null or target.is_frozen:
		return false
	target.apply_freeze(freeze_ability)
	_frozen_piece = target
	_freeze_timer = freeze_ability.duration_seconds
	_freeze_cooldown = freeze_ability.cooldown_seconds
	_cast_target = target.global_position
	_cast_beam_timer = 0.6
	if _mage != null:
		_mage.play_cast()
	_push_hud()
	return true


func _highest_piece() -> Piece:
	var best: Piece = null
	var best_top: float = INF
	for piece: Piece in _pieces:
		if not is_instance_valid(piece) or piece.is_lost:
			continue
		var top: float = piece.top_y()
		if top < best_top:
			best_top = top
			best = piece
	return best


func _spawn_ghost() -> void:
	if _queue_index >= rules.piece_queue.size():
		_has_ghost = false
		return
	var parts: PackedStringArray = rules.piece_queue[_queue_index].split(":")
	_ghost_def = _definitions[parts[0]]
	_ghost_material = _materials[parts[1]]
	_queue_index += 1
	_ghost_pos = Vector2(_center_x, rules.spawn_height)
	_ghost_rotation = 0.0
	_has_ghost = true


func _on_piece_first_contact(piece: Piece) -> void:
	if piece == _last_dropped and _pending_spawn_timer > 0.4:
		_pending_spawn_timer = 0.4


func _on_piece_impacted(piece: Piece, strength: float) -> void:
	_impacts.append({"pos": piece.global_position, "age": 0.0, "strength": strength})


func _process(delta: float) -> void:
	_time += delta
	if _background != null:
		_background.parallax_offset = clampf((_center_x - _ghost_pos.x) * 0.04, -14.0, 14.0)
	_cast_beam_timer = maxf(0.0, _cast_beam_timer - delta)
	for impact: Dictionary in _impacts:
		impact["age"] = float(impact["age"]) + delta
	_impacts = _impacts.filter(func(i: Dictionary) -> bool: return float(i["age"]) < 0.45)
	if mode == Mode.CLIENT:
		if _phase == Phase.PLAYING and _has_ghost:
			var move: float = Input.get_axis("ui_left", "ui_right")
			if move != 0.0:
				apply_intent(Intent.MOVE_BY, move * KEY_MOVE_SPEED * delta)
		_move_flush_timer += delta
		if _move_flush_timer >= 0.05:
			_move_flush_timer = 0.0
			_flush_pending_move()
		queue_redraw()
		_push_hud()
		return
	if _phase == Phase.PLAYING:
		if mode == Mode.SOLO:
			var move: float = Input.get_axis("ui_left", "ui_right")
			if move != 0.0 and _has_ghost:
				apply_intent(Intent.MOVE_BY, move * KEY_MOVE_SPEED * delta)
		_update_timers(delta)
	if mode != Mode.SERVER:
		queue_redraw()
		_push_hud()


func _update_timers(delta: float) -> void:
	_freeze_cooldown = maxf(0.0, _freeze_cooldown - delta)
	if _frozen_piece != null:
		_freeze_timer -= delta
		if _freeze_timer <= 0.0 or not is_instance_valid(_frozen_piece) or _frozen_piece.is_lost:
			if is_instance_valid(_frozen_piece) and _frozen_piece.is_frozen:
				_frozen_piece.release_freeze(freeze_ability)
			_frozen_piece = null
	if _pending_spawn_timer > 0.0:
		_pending_spawn_timer -= delta
		if _pending_spawn_timer <= 0.0:
			_pending_spawn_timer = -1.0
			_spawn_ghost()


func _physics_process(delta: float) -> void:
	if mode == Mode.CLIENT or _phase != Phase.PLAYING:
		return
	_check_lost_pieces()
	if _phase != Phase.PLAYING:
		return
	var highest: Piece = _highest_piece()
	var max_speed: float = 0.0
	var max_angular: float = 0.0
	for piece: Piece in _pieces:
		if not is_instance_valid(piece) or piece.is_lost or piece.is_frozen:
			continue
		max_speed = maxf(max_speed, piece.linear_velocity.length())
		max_angular = maxf(max_angular, absf(piece.angular_velocity))
	var is_stable: bool = max_speed < rules.stable_linear_speed \
		and max_angular < rules.stable_angular_speed
	var reached: bool = highest != null and highest.top_y() <= goal_y()
	if reached and is_stable:
		_stable_timer += delta
		if _stable_timer >= rules.stability_seconds:
			_finish(true, "A runa brilha! Estrutura estável por 3 s.\nVocê venceu o protótipo! ↻ para jogar de novo.")
			return
	else:
		_stable_timer = 0.0
	# Derrota: fila esgotada e estrutura assentada abaixo da linha.
	if not _has_ghost and _pending_spawn_timer < 0.0 \
			and _queue_index >= rules.piece_queue.size() and is_stable and _pieces.size() > 0:
		_settled_timer += delta
		if _settled_timer >= 1.0:
			_finish(false, "As peças acabaram abaixo da runa.\n↻ Reinicie e tente outra estrutura!")
	else:
		_settled_timer = 0.0


func _check_lost_pieces() -> void:
	for piece: Piece in _pieces.duplicate():
		if not is_instance_valid(piece) or piece.is_lost:
			continue
		if piece.global_position.y > _base_top_y + 170.0 \
				or absf(piece.global_position.x - _center_x) > 720.0:
			piece.is_lost = true
			_lost_count += 1
			_pieces.erase(piece)
			piece.queue_free()
			if _lost_count >= rules.lost_piece_limit:
				_finish(false, "Quatro peças caíram da arena!\n↻ Reinicie e construa com mais cuidado.")
				return


func _finish(won: bool, message: String) -> void:
	_phase = Phase.WON if won else Phase.LOST
	_message = message
	_has_ghost = false
	_push_hud()
	print("[Coroa em Ruínas] Partida encerrada: ", "VITÓRIA" if won else "DERROTA")


func _unhandled_input(event: InputEvent) -> void:
	if mode == Mode.SERVER:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: InputEventKey = event
		match key.keycode:
			KEY_Q:
				apply_intent(Intent.ROTATE, -1.0)
			KEY_E:
				apply_intent(Intent.ROTATE, 1.0)
			KEY_SPACE, KEY_ENTER:
				apply_intent(Intent.DROP, 0.0)
			KEY_F:
				apply_intent(Intent.FREEZE, 0.0)
			KEY_R:
				apply_intent(Intent.RESTART, 0.0)
	elif event is InputEventMouseMotion:
		apply_intent(Intent.MOVE_TO, (event as InputEventMouseMotion).position.x)
	elif event is InputEventMouseButton and event.pressed:
		var button: InputEventMouseButton = event
		if button.button_index == MOUSE_BUTTON_LEFT:
			apply_intent(Intent.MOVE_TO, button.position.x)
			apply_intent(Intent.DROP, 0.0)
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			apply_intent(Intent.ROTATE, 1.0)
	elif event is InputEventScreenDrag:
		apply_intent(Intent.MOVE_TO, (event as InputEventScreenDrag).position.x)


func _hud_state() -> Dictionary:
	var next_text: String = "—"
	if _has_ghost:
		next_text = "%s de %s" % [_ghost_def.display_name, _ghost_material.display_name.to_lower()]
	elif _queue_index < rules.piece_queue.size():
		var parts: PackedStringArray = rules.piece_queue[_queue_index].split(":")
		next_text = "%s de %s" % [
			(_definitions[parts[0]] as PieceDefinition).display_name,
			(_materials[parts[1]] as MaterialDefinition).display_name.to_lower()]
	var highest: Piece = _highest_piece()
	var height_ratio: float = 0.0
	if highest != null:
		height_ratio = clampf((_base_top_y - highest.top_y()) / rules.goal_height, 0.0, 1.0)
	return {
		"next_piece": next_text,
		"pieces_left": rules.piece_queue.size() - _queue_index + (1 if _has_ghost else 0),
		"lost": _lost_count,
		"lost_limit": rules.lost_piece_limit,
		"objective": "Alcance a runa · estável 3 s · altura %d%%" % int(height_ratio * 100.0),
		"height_ratio": height_ratio,
		"stability_ratio": clampf(_stable_timer / rules.stability_seconds, 0.0, 1.0),
		"message": _message,
		"freeze_cooldown": _freeze_cooldown,
		"can_freeze": _phase == Phase.PLAYING and _freeze_cooldown <= 0.0 \
			and _highest_piece() != null,
		"can_control": true,
		"net_status": "",
	}


func _push_hud() -> void:
	if _hud == null:
		return
	if mode == Mode.CLIENT:
		if _net_state.is_empty():
			_hud.update_state({"next_piece": "—", "pieces_left": 0, "lost": 0,
				"lost_limit": rules.lost_piece_limit,
				"objective": "Conectando à sala…", "stability_ratio": 0.0,
				"message": "", "freeze_cooldown": 0.0, "can_freeze": false,
				"can_control": false, "net_status": NetSession.current.status_text})
			return
		var state: Dictionary = (_net_state.get("hud", {}) as Dictionary).duplicate()
		state["can_control"] = _client_can_control()
		state["can_freeze"] = bool(state.get("can_freeze", false)) and _client_can_freeze()
		state["net_status"] = _net_status_text()
		_hud.update_state(state)
		return
	_hud.update_state(_hud_state())


func _net_status_text() -> String:
	if not NetSession.current.is_connected:
		return "● Desconectado — menu e entre de novo com o código %s" % NetSession.current.room_code
	var turn: int = int(_net_state.get("turn", 0))
	var connected: int = _client_players_connected()
	var rtt: float = NetSession.current.rtt_last_ms()
	var rtt_text: String = " · RTT %.0f ms" % rtt if rtt >= 0.0 else ""
	var waiting: String = " · aguardando J2…" if connected < 2 else ""
	return "Sala %s · Você: J%d · Vez: J%d%s · ● %d/2%s%s" % [
		NetSession.current.room_code, NetSession.current.my_slot + 1, turn + 1,
		" (sua vez!)" if turn == NetSession.current.my_slot else "",
		connected, waiting, rtt_text]


## SERVER: estado autoritativo serializável p/ snapshot (20 Hz).
func snapshot_state() -> Dictionary:
	var pieces: Array[Dictionary] = []
	for piece: Piece in _pieces:
		if not is_instance_valid(piece) or piece.is_lost:
			continue
		pieces.append({
			"id": piece.net_id, "shape": str(piece.definition.id),
			"material": str(piece.material_def.id),
			"x": piece.global_position.x, "y": piece.global_position.y,
			"rot": piece.rotation,
			"vx": piece.linear_velocity.x, "vy": piece.linear_velocity.y,
			"av": piece.angular_velocity,
			"frozen": piece.is_frozen, "slippery": piece.is_slippery(),
		})
	var ghost: Dictionary = {}
	if _has_ghost and _phase == Phase.PLAYING:
		ghost = {"shape": str(_ghost_def.id), "material": str(_ghost_material.id),
			"x": _ghost_pos.x, "y": _ghost_pos.y, "rot": _ghost_rotation}
	var cast: Dictionary = {}
	if _cast_beam_timer > 0.0:
		cast = {"x": _cast_target.x, "y": _cast_target.y, "timer": _cast_beam_timer}
	return {
		"phase": int(_phase), "message": _message, "pieces": pieces,
		"ghost": ghost, "cast": cast, "hud": _hud_state(),
		"lost": _lost_count, "queue_index": _queue_index,
		"freeze_cooldown": _freeze_cooldown,
		"stable_timer": _stable_timer, "goal_y": goal_y(),
		"center_x": _center_x, "base_top_y": _base_top_y,
	}


# --- API de teste (harness headless e screenshot usam as mesmas intenções) ---

func debug_state() -> Dictionary:
	return {
		"phase": int(_phase), "pieces": _pieces.size(), "lost": _lost_count,
		"has_ghost": _has_ghost, "queue_index": _queue_index, "mode": mode,
		"freeze_cooldown": _freeze_cooldown, "stable_timer": _stable_timer,
		"goal_y": goal_y(), "base_top_y": _base_top_y, "center_x": _center_x,
	}


## CLIENT (teste): posições atuais das réplicas interpoladas por id.
func replica_positions() -> Dictionary:
	var result: Dictionary = {}
	for piece_id: int in _replicas.keys():
		var replica: PieceReplica = _replicas[piece_id]
		result[str(piece_id)] = [replica.position.x, replica.position.y,
			rad_to_deg(replica.rotation)]
	return result


func force_spawn_next() -> void:
	_pending_spawn_timer = -1.0
	if not _has_ghost and _phase == Phase.PLAYING:
		_spawn_ghost()
		_push_hud()


func set_goal_height_for_test(height: float) -> void:
	rules = rules.duplicate() as ArenaRules
	rules.goal_height = height


func set_lost_limit_for_test(limit: int) -> void:
	rules = rules.duplicate() as ArenaRules
	rules.lost_piece_limit = limit


func _draw() -> void:
	_draw_base()
	_draw_goal()
	if _has_ghost and _phase == Phase.PLAYING:
		_draw_ghost()
	if _cast_beam_timer > 0.0:
		_draw_cast_beam()
	for impact: Dictionary in _impacts:
		_draw_impact(impact)


func _draw_base() -> void:
	var half: float = rules.base_width * 0.5
	var top: float = _base_top_y
	var left: float = _center_x - half
	var right: float = _center_x + half
	# Sombra de contato do pedestal sobre a clareira.
	draw_set_transform(Vector2(_center_x, top + 88.0), 0.0, Vector2(1.0, 0.16))
	draw_circle(Vector2.ZERO, half + 74.0, Color(0.03, 0.07, 0.05, 0.5))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Corpo trapezoidal com textura pintada de tijolos de pedra.
	var pedestal_body := PackedVector2Array([
		Vector2(left - 30, top + 46), Vector2(left, top), Vector2(right, top),
		Vector2(right + 30, top + 46), Vector2(right - 34, top + 98),
		Vector2(left + 34, top + 98)])
	var pedestal_uvs := PackedVector2Array()
	for point: Vector2 in pedestal_body:
		pedestal_uvs.append(Vector2(
			(point.x - left + 30.0) / (rules.base_width + 60.0) * 384.0,
			(point.y - top) / 98.0 * 128.0))
	var pedestal_colors := PackedColorArray()
	pedestal_colors.resize(pedestal_body.size())
	pedestal_colors.fill(Color(0.82, 0.86, 0.98))
	draw_polygon(pedestal_body, pedestal_colors, pedestal_uvs, TEX_PEDESTAL)
	draw_colored_polygon(PackedVector2Array([
		Vector2(left - 30, top + 46), Vector2(left, top), Vector2(left + 58, top),
		Vector2(left + 40, top + 98), Vector2(left + 34, top + 98)]),
		Color(0.44, 0.46, 0.55))
	draw_colored_polygon(PackedVector2Array([
		Vector2(right - 58, top), Vector2(right, top), Vector2(right + 30, top + 46),
		Vector2(right - 34, top + 98), Vector2(right - 44, top + 98)]),
		Color(0.27, 0.29, 0.38))
	# Blocos texturizados em fiadas (tons variados, juntas e rachaduras).
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var rows: Array[Dictionary] = [
		{"y": top + 16.0, "h": 26.0}, {"y": top + 44.0, "h": 26.0},
		{"y": top + 72.0, "h": 24.0}]
	for row_index: int in rows.size():
		var row_y: float = float(rows[row_index]["y"])
		var row_h: float = float(rows[row_index]["h"])
		var inset: float = 14.0 + float(row_index) * 10.0
		var x: float = left - 16.0 + inset + (26.0 if row_index % 2 == 1 else 0.0)
		while x < right + 16.0 - inset - 30.0:
			var block_w: float = rng.randf_range(58.0, 92.0)
			block_w = minf(block_w, right + 16.0 - inset - x)
			var tone: float = rng.randf_range(-0.05, 0.07)
			var block_color := Color(0.40 + tone, 0.42 + tone, 0.51 + tone)
			draw_rect(Rect2(x + 2, row_y + 2, block_w - 4, row_h - 4), block_color)
			draw_line(Vector2(x + 4, row_y + 4), Vector2(x + block_w - 4, row_y + 4),
				block_color.lightened(0.22), 2.5, true)
			draw_line(Vector2(x + 4, row_y + row_h - 4),
				Vector2(x + block_w - 4, row_y + row_h - 4),
				block_color.darkened(0.3), 2.5, true)
			if rng.randf() < 0.4:
				var crack_x: float = x + rng.randf_range(12.0, block_w - 12.0)
				draw_polyline(PackedVector2Array([
					Vector2(crack_x, row_y + 4),
					Vector2(crack_x + rng.randf_range(-6.0, 6.0), row_y + row_h * 0.55),
					Vector2(crack_x + rng.randf_range(-8.0, 8.0), row_y + row_h - 4)]),
					Color(0.22, 0.24, 0.32, 0.8), 2.0, true)
			x += block_w
	# Runas esculpidas na face do pedestal (brilho arcano discreto).
	for i: int in 5:
		var rune_pos := Vector2(_center_x - 160.0 + float(i) * 80.0, top + 57.0)
		var glow: float = 0.35 + 0.25 * sin(_time * 2.0 + float(i) * 1.3)
		draw_colored_polygon(PackedVector2Array([
			rune_pos + Vector2(0, -10), rune_pos + Vector2(7, 0),
			rune_pos + Vector2(0, 10), rune_pos + Vector2(-7, 0)]),
			Color(0.77, 0.30, 0.94, glow))
		draw_circle(rune_pos, 2.4, Color(0.96, 0.73, 0.25, glow + 0.25))
	# Laje superior com destaque na borda e musgo/grama.
	draw_texture_rect_region(TEX_PEDESTAL,
		Rect2(left - 8, top, rules.base_width + 16, 17),
		Rect2(0, 0, 384, 22), Color(1.05, 1.05, 1.1))
	draw_rect(Rect2(left - 8, top, rules.base_width + 16, 5), Color(0.74, 0.77, 0.84))
	draw_line(Vector2(left - 8, top + 17), Vector2(right + 8, top + 17),
		Color(0.28, 0.30, 0.39), 3.0, true)
	for i: int in 26:
		var mx: float = left + rng.randf_range(0.0, rules.base_width)
		draw_circle(Vector2(mx, top + rng.randf_range(1.0, 7.0)),
			rng.randf_range(3.0, 6.5), Color(0.25, 0.55, 0.30, 0.9))
	for i: int in 18:
		var gx: float = left + rng.randf_range(-6.0, rules.base_width + 6.0)
		var sway: float = sin(_time * 1.9 + gx * 0.05) * 2.0
		draw_line(Vector2(gx, top + 2), Vector2(gx + sway, top - rng.randf_range(8.0, 15.0)),
			Color(0.35, 0.68, 0.34), 2.6, true)
	# Pedras caídas ao pé do pedestal.
	for side: float in [-1.0, 1.0]:
		var stone_pos := Vector2(_center_x + side * (half + 52.0), top + 82.0)
		draw_set_transform(stone_pos, 0.0, Vector2(1.0, 0.66))
		draw_circle(Vector2.ZERO, 21.0, Color(0.40, 0.42, 0.51))
		draw_circle(Vector2(-6, -7), 12.0, Color(0.53, 0.56, 0.64))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(stone_pos + Vector2(-9, -13), 5.0, Color(0.30, 0.60, 0.33, 0.9))


func _draw_goal() -> void:
	var y: float = goal_y()
	var half: float = rules.base_width * 0.5 + 60.0
	var pulse: float = 0.65 + 0.3 * sin(_time * 3.0)
	# Linha de objetivo: halo + traços dourados em marcha + núcleo claro.
	var march: float = fmod(_time * 46.0, 44.0)
	for layer: int in 3:
		var width: float = [11.0, 5.5, 2.4][layer]
		var color: Color = [Color(0.96, 0.73, 0.25, 0.10 * pulse),
			Color(0.96, 0.73, 0.25, 0.55 * pulse),
			Color(1.0, 0.90, 0.58, 0.95 * pulse)][layer]
		var x: float = _center_x - half - march
		while x < _center_x + half:
			var seg_start: float = maxf(x, _center_x - half)
			var seg_end: float = minf(x + 27.0, _center_x + half)
			if seg_end > seg_start:
				draw_line(Vector2(seg_start, y), Vector2(seg_end, y), color, width, true)
			x += 44.0
	# Partículas mágicas discretas flutuando ao redor da linha.
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for i: int in 22:
		var px: float = _center_x - half + rng.randf_range(0.0, half * 2.0)
		var py: float = y + sin(_time * 1.8 + float(i) * 1.7) * 13.0 \
			+ rng.randf_range(-7.0, 7.0)
		var twinkle: float = 0.3 + 0.6 * pow(0.5 + 0.5 * sin(_time * 2.6 + float(i) * 2.3), 2.0)
		draw_circle(Vector2(px, py), 5.0, Color(0.96, 0.73, 0.25, 0.14 * twinkle))
		draw_circle(Vector2(px, py), 2.1, Color(1.0, 0.88, 0.52, twinkle))
	# Runa flutuante: anel girando, losango dourado, gema arcana e motes.
	var rune_pos := Vector2(_center_x + half + 8.0, y + sin(_time * 2.2) * 6.0)
	draw_circle(rune_pos, 42.0, Color(0.96, 0.73, 0.25, 0.10 * pulse))
	draw_circle(rune_pos, 30.0, Color(0.96, 0.73, 0.25, 0.16 * pulse))
	for arc_i: int in 3:
		var start: float = _time * 0.9 + TAU * float(arc_i) / 3.0
		draw_arc(rune_pos, 34.0, start, start + PI * 0.42, 20,
			Color(0.96, 0.82, 0.42, 0.75 * pulse), 3.5, true)
	draw_colored_polygon(PackedVector2Array([
		rune_pos + Vector2(0, -27), rune_pos + Vector2(19, 0),
		rune_pos + Vector2(0, 27), rune_pos + Vector2(-19, 0)]),
		Color(0.96, 0.73, 0.25))
	draw_colored_polygon(PackedVector2Array([
		rune_pos + Vector2(0, -27), rune_pos + Vector2(19, 0),
		rune_pos + Vector2(0, 0)]), Color(0.99, 0.84, 0.42))
	draw_colored_polygon(PackedVector2Array([
		rune_pos + Vector2(0, -14), rune_pos + Vector2(10, 0),
		rune_pos + Vector2(0, 14), rune_pos + Vector2(-10, 0)]),
		Color(0.77, 0.30, 0.94))
	draw_circle(rune_pos + Vector2(-3, -5), 3.0, Color(1, 1, 1, 0.85))
	for i: int in 5:
		var ang: float = _time * 1.6 + TAU * float(i) / 5.0
		var mote: Vector2 = rune_pos + Vector2(cos(ang) * 46.0, sin(ang) * 30.0)
		draw_circle(mote, 2.6, Color(0.85, 0.55, 1.0, 0.8 * pulse))


func _draw_ghost() -> void:
	# Sombra projetada no pedestal (menor/clara quando o fantasma está alto).
	var height_ratio: float = clampf((_base_top_y - _ghost_pos.y) / 560.0, 0.0, 1.0)
	var bounds: Vector2 = _ghost_def.bounds_size()
	var shadow_w: float = bounds.x * (0.62 - height_ratio * 0.22)
	draw_set_transform(Vector2(_ghost_pos.x, _base_top_y + 9.0), 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, shadow_w * 0.5,
		Color(0.03, 0.05, 0.10, 0.42 - height_ratio * 0.20))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Linha guia pontilhada com brilho até a base.
	var guide_y: float = _ghost_pos.y + 34.0
	while guide_y < _base_top_y - 6.0:
		var fade: float = clampf((guide_y - _ghost_pos.y) / 420.0, 0.0, 1.0)
		draw_circle(Vector2(_ghost_pos.x, guide_y), 5.5,
			Color(0.75, 0.91, 1.0, 0.10 + fade * 0.10))
		draw_circle(Vector2(_ghost_pos.x, guide_y), 2.4,
			Color(1, 1, 1, 0.30 + fade * 0.35))
		guide_y += 23.0
	# Mesmo acabamento da peça física, translúcido, contorno pulsante.
	var pulse: float = 0.5 + 0.5 * sin(_time * 4.2)
	PiecePainter.draw_piece(self, _ghost_def.polygon, _ghost_material,
		Transform2D(_ghost_rotation, _ghost_pos), 0.78, 0.0, false, false,
		1.5 + pulse * 2.2, 7)
	var outline := PackedVector2Array()
	for p: Vector2 in _ghost_def.polygon:
		outline.append(_ghost_pos + p.rotated(_ghost_rotation))
	outline.append(outline[0])
	draw_polyline(outline, Color(1, 1, 1, 0.55 + pulse * 0.40), 2.6, true)
	# Marcador central em gema.
	draw_colored_polygon(PackedVector2Array([
		_ghost_pos + Vector2(0, -8), _ghost_pos + Vector2(6, 0),
		_ghost_pos + Vector2(0, 8), _ghost_pos + Vector2(-6, 0)]),
		Color(1, 1, 1, 0.9))
	draw_circle(_ghost_pos, 2.2, Color(0.45, 0.80, 0.98, 0.95))


func _draw_cast_beam() -> void:
	if _mage == null:
		return
	var alpha: float = clampf(_cast_beam_timer / 0.6, 0.0, 1.0)
	var from: Vector2 = _mage.staff_tip()
	var to: Vector2 = _cast_target
	# Feixe em camadas: halo largo, corpo de gelo e núcleo branco.
	draw_line(from, to, Color(0.35, 0.70, 1.0, alpha * 0.22), 17.0, true)
	draw_line(from, to, Color(0.45, 0.80, 0.98, alpha * 0.55), 9.0, true)
	draw_line(from, to, Color(0.85, 0.97, 1.0, alpha * 0.95), 3.6, true)
	# Flocos viajando pelo feixe.
	var rng := RandomNumberGenerator.new()
	rng.seed = 31337
	for i: int in 12:
		var t: float = fmod(rng.randf() + (0.6 - _cast_beam_timer) * 1.6, 1.0)
		var pos: Vector2 = from.lerp(to, t) \
			+ Vector2(rng.randf_range(-9.0, 9.0), rng.randf_range(-9.0, 9.0))
		var r: float = rng.randf_range(2.5, 5.0)
		for arm: int in 3:
			var dir: Vector2 = Vector2.RIGHT.rotated(TAU * float(arm) / 3.0 + _time * 3.0)
			draw_line(pos - dir * r, pos + dir * r,
				Color(1, 1, 1, alpha * 0.9), 1.8, true)
	# Explosão de gelo no alvo: anel, halo e estilhaços.
	var burst: float = 1.0 - alpha
	draw_circle(to, 30.0 * alpha + 10.0, Color(0.62, 0.91, 1.0, alpha * 0.35))
	draw_arc(to, 16.0 + burst * 52.0, 0.0, TAU, 40,
		Color(0.85, 0.97, 1.0, alpha * 0.85), 4.0, true)
	for i: int in 8:
		var ang: float = TAU * float(i) / 8.0 + 0.4
		var inner: Vector2 = to + Vector2.RIGHT.rotated(ang) * (12.0 + burst * 26.0)
		var outer: Vector2 = to + Vector2.RIGHT.rotated(ang) * (24.0 + burst * 48.0)
		draw_line(inner, outer, Color(0.75, 0.93, 1.0, alpha * 0.9), 3.2, true)


func _draw_impact(impact: Dictionary) -> void:
	var age: float = float(impact["age"])
	var pos: Vector2 = impact["pos"]
	var strength: float = clampf(float(impact["strength"]) / 420.0, 0.35, 1.4)
	var t: float = age / 0.45
	var fade: float = 1.0 - t
	# Poeirinha subindo e se espalhando.
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pos.x * 3.0 + pos.y)
	for i: int in 9:
		var ang: float = rng.randf_range(PI * 0.95, PI * 2.05)
		var dist: float = (14.0 + t * 62.0 * strength) * rng.randf_range(0.55, 1.15)
		var puff: Vector2 = pos + Vector2(cos(ang) * dist, sin(ang) * dist * 0.45) \
			+ Vector2(0, -t * 16.0)
		draw_circle(puff, (5.0 + t * 11.0) * strength,
			Color(0.88, 0.84, 0.78, 0.30 * fade))
	# Anel de choque e raios curtos proporcionais à força.
	draw_arc(pos, (18.0 + t * 120.0) * strength, 0.0, TAU, 40,
		Color(1, 1, 1, 0.55 * fade), 3.5, true)
	for i: int in 6:
		var ang: float = TAU * float(i) / 6.0 + rng.randf_range(-0.3, 0.3)
		var inner: Vector2 = pos + Vector2.RIGHT.rotated(ang) * 12.0 * strength
		var outer: Vector2 = pos + Vector2.RIGHT.rotated(ang) \
			* (12.0 + t * 58.0) * strength
		draw_line(inner, outer, Color(1.0, 0.94, 0.80, 0.7 * fade), 3.0, true)
