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

var rules: ArenaRules = preload("res://stages/forest_arena/regras_arena.tres")
var freeze_ability: FreezeAbilityDefinition = preload(
	"res://entities/characters/ice_mage/congelar.tres")

var _definitions: Dictionary = {}
var _materials: Dictionary = {}
var _background: ForestBackground
var _static_layer: ArenaStatic
var _ghost_visual: PieceVisual
var _ghost_guide: Line2D
var _ghost_shadow: Polygon2D
var _ghost_visual_key: String = ""
var _hud_accum: float = 0.0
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
		_static_layer = ArenaStatic.new()
		_static_layer.z_index = -5
		add_child(_static_layer)
		_static_layer.setup(_center_x, _base_top_y, rules.base_width, goal_y())
	_build_base()
	if mode != Mode.SERVER:
		_mage = IceMage.new()
		_mage.position = Vector2(_center_x - rules.base_width * 0.5 - 84.0, _base_top_y + 16.0)
		_mage.z_index = 5
		add_child(_mage)
	_pieces_root = Node2D.new()
	add_child(_pieces_root)
	if mode != Mode.SERVER:
		_ghost_shadow = Polygon2D.new()
		var shadow_points := PackedVector2Array()
		for i: int in 20:
			var angle: float = TAU * float(i) / 20.0
			shadow_points.append(Vector2(cos(angle), sin(angle)))
		_ghost_shadow.polygon = shadow_points
		_ghost_shadow.color = Color(0.03, 0.05, 0.10, 0.35)
		_ghost_shadow.z_index = 3
		_ghost_shadow.visible = false
		add_child(_ghost_shadow)
		_ghost_guide = Line2D.new()
		_ghost_guide.width = 3.0
		_ghost_guide.default_color = Color(0.85, 0.95, 1.0, 0.40)
		_ghost_guide.z_index = 3
		_ghost_guide.visible = false
		add_child(_ghost_guide)
		_ghost_visual = PieceVisual.new()
		_ghost_visual.modulate = Color(1, 1, 1, 0.85)
		_ghost_visual.z_index = 4
		_ghost_visual.visible = false
		add_child(_ghost_visual)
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
	_sync_ghost_visual()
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
	_sync_ghost_visual()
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
	_sync_ghost_visual()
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
	_sync_ghost_visual()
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
	if _cast_beam_timer > 0.0:
		_cast_beam_timer = maxf(0.0, _cast_beam_timer - delta)
		queue_redraw()
	if not _impacts.is_empty():
		for impact: Dictionary in _impacts:
			impact["age"] = float(impact["age"]) + delta
		_impacts = _impacts.filter(
			func(i: Dictionary) -> bool: return float(i["age"]) < 0.45)
		queue_redraw()
	if mode == Mode.CLIENT:
		if _phase == Phase.PLAYING and _has_ghost:
			var move: float = Input.get_axis("ui_left", "ui_right")
			if move != 0.0:
				apply_intent(Intent.MOVE_BY, move * KEY_MOVE_SPEED * delta)
		_move_flush_timer += delta
		if _move_flush_timer >= 0.05:
			_move_flush_timer = 0.0
			_flush_pending_move()
	elif _phase == Phase.PLAYING:
		if mode == Mode.SOLO:
			var move: float = Input.get_axis("ui_left", "ui_right")
			if move != 0.0 and _has_ghost:
				apply_intent(Intent.MOVE_BY, move * KEY_MOVE_SPEED * delta)
		_update_timers(delta)
	# HUD periódico a 10 Hz (altura/cooldown/RTT); mudanças de estado
	# chamam _push_hud() na hora. O HUD ainda ignora valores repetidos.
	_hud_accum += delta
	if _hud_accum >= 0.1:
		_hud_accum = 0.0
		_push_hud()


## Fantasma como nó visual em cache: só atualiza transformações.
func _sync_ghost_visual() -> void:
	if _ghost_visual == null:
		return
	var show: bool = _has_ghost and _phase == Phase.PLAYING
	_ghost_visual.visible = show
	_ghost_guide.visible = show
	_ghost_shadow.visible = show
	if not show:
		return
	var key: String = "%s:%s" % [_ghost_def.id, _ghost_material.id]
	if key != _ghost_visual_key:
		_ghost_visual_key = key
		_ghost_visual.setup(_ghost_def, _ghost_material)
	_ghost_visual.position = _ghost_pos
	_ghost_visual.rotation = _ghost_rotation
	_ghost_guide.points = PackedVector2Array([
		_ghost_pos + Vector2(0, 38), Vector2(_ghost_pos.x, _base_top_y - 4)])
	var height_ratio: float = clampf((_base_top_y - _ghost_pos.y) / 560.0, 0.0, 1.0)
	var bounds: Vector2 = _ghost_def.bounds_size()
	_ghost_shadow.position = Vector2(_ghost_pos.x, _base_top_y + 10.0)
	_ghost_shadow.scale = Vector2(
		bounds.x * (0.34 - height_ratio * 0.12), 9.0 - height_ratio * 3.0)
	_ghost_shadow.color.a = 0.38 - height_ratio * 0.18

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
			_sync_ghost_visual()
			_push_hud()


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
	_sync_ghost_visual()
	_push_hud()
	print("[Coroa em Ruínas] Partida encerrada: ", "VITÓRIA" if won else "DERROTA")


func _unhandled_input(event: InputEvent) -> void:
	if mode == Mode.SERVER:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: InputEventKey = event
		match key.keycode:
			KEY_F3:
				GameSettings.set_show_fps(not GameSettings.show_fps)
				if _hud != null:
					_hud.refresh_fps_visibility()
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
		_sync_ghost_visual()
		_push_hud()


func set_goal_height_for_test(height: float) -> void:
	rules = rules.duplicate() as ArenaRules
	rules.goal_height = height


func set_lost_limit_for_test(limit: int) -> void:
	rules = rules.duplicate() as ArenaRules
	rules.lost_piece_limit = limit


func _draw() -> void:
	# Só efeitos transitórios. Fundo, pedestal, runa, peças, fantasma e
	# mago são nós em cache (v4) — nada de redesenho por frame.
	if _cast_beam_timer > 0.0:
		_draw_cast_beam()
	for impact: Dictionary in _impacts:
		_draw_impact(impact)


func _draw_cast_beam() -> void:
	if _mage == null:
		return
	var alpha: float = clampf(_cast_beam_timer / 0.6, 0.0, 1.0)
	var from: Vector2 = _mage.staff_tip()
	var to: Vector2 = _cast_target
	draw_line(from, to, Color(0.35, 0.70, 1.0, alpha * 0.22), 15.0, true)
	draw_line(from, to, Color(0.45, 0.80, 0.98, alpha * 0.55), 8.0, true)
	draw_line(from, to, Color(0.85, 0.97, 1.0, alpha * 0.95), 3.2, true)
	var burst: float = 1.0 - alpha
	draw_circle(to, 26.0 * alpha + 10.0, Color(0.62, 0.91, 1.0, alpha * 0.35))
	draw_arc(to, 16.0 + burst * 52.0, 0.0, TAU, 32,
		Color(0.85, 0.97, 1.0, alpha * 0.85), 4.0, true)


func _draw_impact(impact: Dictionary) -> void:
	var age: float = float(impact["age"])
	var pos: Vector2 = impact["pos"]
	var strength: float = clampf(float(impact["strength"]) / 420.0, 0.35, 1.4)
	var t: float = age / 0.45
	var fade: float = 1.0 - t
	if GameSettings.is_high():
		var rng := RandomNumberGenerator.new()
		rng.seed = int(pos.x * 3.0 + pos.y)
		for i: int in 6:
			var ang: float = rng.randf_range(PI * 0.95, PI * 2.05)
			var dist: float = (14.0 + t * 56.0 * strength) * rng.randf_range(0.55, 1.15)
			var puff: Vector2 = pos + Vector2(cos(ang) * dist, sin(ang) * dist * 0.45) \
				+ Vector2(0, -t * 14.0)
			draw_circle(puff, (5.0 + t * 10.0) * strength,
				Color(0.88, 0.84, 0.78, 0.28 * fade))
	draw_arc(pos, (18.0 + t * 110.0) * strength, 0.0, TAU, 32,
		Color(1, 1, 1, 0.50 * fade), 3.5, true)
