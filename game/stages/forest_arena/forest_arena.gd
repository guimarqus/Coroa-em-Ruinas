class_name ForestArena
extends Node2D
## Arena da Floresta: simulação + apresentação.
## Fase 1 (SOLO): entrada produz intenções e a simulação local decide.
## Fase 2: SERVER roda a mesma simulação sem HUD/input local e replica
## snapshots; CLIENT não simula física — envia intenções ao servidor e
## exibe réplicas interpoladas (multiplayer/net_session.gd, ADR-0006).
## Etapa B (MVP solo): 3 fases (StageDefinition), 4 magos com habilidade
## via intenção genérica com id do mago (o servidor da Etapa C validará
## o mesmo formato), puzzle durante a fase, pontuação, save e áudio.
## Multiplayer segue o da Fase 2: fase 1, Mago do Gelo, 2 jogadores.

enum Intent { MOVE_TO, MOVE_BY, ROTATE, DROP, FREEZE, RESTART, MENU,
	ABILITY, PUZZLE }
enum Phase { PLAYING, WON, LOST }
enum Mode { SOLO, SERVER, CLIENT }

const DATA_DIR: String = "res://entities/pieces/data/"
const ARENA_SCENE: String = "res://stages/forest_arena/forest_arena.tscn"
const MENU_SCENE: String = "res://ui/main_menu/main_menu.tscn"
const ROTATE_STEP: float = PI / 12.0
const KEY_MOVE_SPEED: float = 340.0
const PUZZLE_HEIGHT_RATIO: float = 0.4

var freeze_ability: FreezeAbilityDefinition = preload(
	"res://entities/characters/ice_mage/congelar.tres")

# Configuração da partida (menu/testes podem pedir antes do _ready).
var requested_stage_index: int = -1
var requested_mage_id: String = ""
var progress_enabled: bool = true

var stage_index: int = 0
var stage: StageDefinition
var mage_id: String = "gelo"
var mage_def: MageDefinition
var mode: int = Mode.SOLO

var _definitions: Dictionary = {}
var _materials: Dictionary = {}
var _background: ForestBackground
var _static_layer: ArenaStatic
var _ghost_visual: PieceVisual
var _ghost_guide: Line2D
var _ghost_shadow: Polygon2D
var _ghost_visual_key: String = ""
var _hud_accum: float = 0.0
var _mage: MageActor
var _hud: Hud
var _pieces_root: Node2D
var _puzzle_panel: RunePuzzlePanel
var _roots_line: Line2D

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
var _last_drop_elapsed: float = -100.0
var _stable_timer: float = 0.0
var _settled_timer: float = 0.0
var _ability_cooldown: float = 0.0
var _frozen_piece: Piece
var _freeze_timer: float = 0.0
var _roots_joint: PinJoint2D
var _roots_pieces: Array[Piece] = []
var _roots_timer: float = 0.0
var _message: String = ""
var _cast_beam_timer: float = 0.0
var _cast_target: Vector2 = Vector2.ZERO
var _blast_timer: float = 0.0
var _blast_pos: Vector2 = Vector2.ZERO
var _impacts: Array[Dictionary] = []
var _impact_sound_cooldown: float = 0.0
var _time: float = 0.0
var _elapsed: float = 0.0
var _max_height_ratio: float = 0.0
var _puzzle_done: bool = false
var _puzzle_bonus: int = 0
var _puzzle_notified: bool = false
var _pending_bonus_snapshot: int = 0
var _result: Dictionary = {}
var _score: Dictionary = {}
var _center_x: float = 640.0
var _base_top_y: float = 640.0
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
	_resolve_match_config()
	var view: Vector2 = get_viewport_rect().size
	if mode == Mode.SOLO:
		_center_x = view.x * 0.5
		_base_top_y = view.y - 80.0
	else:
		# Multiplayer: coordenadas autoritativas fixas do espaço de design
		# 1280x720, independente do viewport do servidor/cliente.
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
		_static_layer.setup(_center_x, _base_top_y, stage.base_width, goal_y())
	_build_base()
	if mode != Mode.SERVER:
		_mage = MageActor.new()
		_mage.setup(mage_def)
		_mage.position = Vector2(
			_center_x - stage.base_width * 0.5 - 84.0, _base_top_y + 16.0)
		_mage.z_index = 5
		add_child(_mage)
		_roots_line = Line2D.new()
		_roots_line.width = 7.0
		_roots_line.default_color = Color(0.24, 0.50, 0.24, 0.9)
		_roots_line.joint_mode = Line2D.LINE_JOINT_ROUND
		_roots_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		_roots_line.end_cap_mode = Line2D.LINE_CAP_ROUND
		_roots_line.antialiased = true
		_roots_line.z_index = 6
		_roots_line.visible = false
		add_child(_roots_line)
	_pieces_root = Node2D.new()
	add_child(_pieces_root)
	if mode != Mode.SERVER:
		_build_ghost_visuals()
		_hud = Hud.new()
		_hud.intent_requested.connect(apply_intent)
		_hud.result_action.connect(_on_result_action)
		add_child(_hud)
		_puzzle_panel = RunePuzzlePanel.new()
		_puzzle_panel.solved.connect(_on_puzzle_solved)
		_puzzle_panel.closed.connect(_on_puzzle_closed)
		add_child(_puzzle_panel)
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
	print("[Coroa em Ruínas] Arena carregada (modo %s, %s, mago %s). Peças na fila: %d" % [
		["SOLO", "SERVER", "CLIENT"][mode], stage.display_name, mage_id,
		stage.piece_queue.size()])


## Solo: fase/mago pedidos pelo menu ou pelo save. Servidor/cliente da
## Fase 2: fase 1 + Gelo (Etapa C generaliza para 4 jogadores/magos).
func _resolve_match_config() -> void:
	if mode == Mode.SOLO:
		if requested_stage_index >= 0:
			stage_index = requested_stage_index
		elif GameSession.next_stage_index >= 0:
			stage_index = GameSession.next_stage_index
		else:
			stage_index = SaveGame.unlocked_stage()
		if not requested_mage_id.is_empty():
			mage_id = requested_mage_id
		elif not GameSession.next_mage_id.is_empty():
			mage_id = GameSession.next_mage_id
		else:
			mage_id = SaveGame.selected_mage()
		GameSession.next_stage_index = -1
		GameSession.next_mage_id = ""
	else:
		stage_index = 0
		mage_id = "gelo"
		progress_enabled = false
	stage_index = clampi(stage_index, 0, StageCatalog.count() - 1)
	stage = StageCatalog.get_stage(stage_index).duplicate() as StageDefinition
	mage_def = MageCatalog.get_mage(mage_id)
	mage_id = str(mage_def.id)


func _build_ghost_visuals() -> void:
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


func _load_catalog() -> void:
	for shape_id: String in ["tabua", "tabua_longa", "bloco", "pilar", "triangulo", "ele"]:
		_definitions[shape_id] = load(DATA_DIR + shape_id + ".tres")
	for material_id: String in ["madeira", "pedra", "cogumelo"]:
		_materials[material_id] = load(DATA_DIR + material_id + ".tres")


func _build_base() -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(_center_x, _base_top_y + 22.0)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(stage.base_width, 44.0)
	shape.shape = rect
	body.add_child(shape)
	var phys := PhysicsMaterial.new()
	phys.friction = 1.0
	body.physics_material_override = phys
	add_child(body)


func goal_y() -> float:
	return _base_top_y - stage.goal_height


func restart_match() -> void:
	_clear_roots()
	for piece: Piece in _pieces:
		if is_instance_valid(piece):
			piece.queue_free()
	_pieces.clear()
	_phase = Phase.PLAYING
	_queue_index = 0
	_lost_count = 0
	_stable_timer = 0.0
	_settled_timer = 0.0
	_ability_cooldown = 0.0
	_frozen_piece = null
	_freeze_timer = 0.0
	_last_dropped = null
	_last_drop_elapsed = -100.0
	_pending_spawn_timer = -1.0
	_next_piece_id = 1
	_message = ""
	_elapsed = 0.0
	_max_height_ratio = 0.0
	_puzzle_done = false
	_puzzle_bonus = 0
	_puzzle_notified = false
	_result = {}
	_score = {}
	_blast_timer = 0.0
	_cast_beam_timer = 0.0
	if mode == Mode.SOLO and progress_enabled:
		_pending_bonus_snapshot = SaveGame.pending_bonus()
	else:
		_pending_bonus_snapshot = 0
	_spawn_ghost()
	_sync_ghost_visual()
	_push_hud()


func apply_intent(intent: int, value: float) -> void:
	if intent == Intent.MENU:
		if mode == Mode.CLIENT:
			NetSession.current.leave_room()
		NetSession.current.mode = NetSession.Mode.SOLO
		get_tree().paused = false
		get_tree().change_scene_to_file(MENU_SCENE)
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
			cast_ability("gelo")
		Intent.ABILITY:
			cast_ability(mage_id)
		Intent.PUZZLE:
			open_during_puzzle()
		Intent.RESTART:
			restart_match()
	_sync_ghost_visual()
	_push_hud()


## CLIENT: intenções vão ao servidor (espelho local da regra de vez só
## para não spammar; quem valida de verdade é o servidor). MOVE é
## limitado a 20 Hz com o valor mais recente, igual aos snapshots.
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
		Intent.FREEZE, Intent.ABILITY:
			if _client_can_freeze():
				NetSession.current.send_ability(
					str(_net_state.get("mage_id", "gelo")))
		Intent.RESTART:
			NetSession.current.send_intent(intent, value)
		Intent.PUZZLE:
			pass  # Puzzle em rede é da Etapa C (momento sincronizado).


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
	_ability_cooldown = float(snapshot.get(
		"ability_cooldown", snapshot.get("freeze_cooldown", 0.0)))
	var snap_mage: String = str(snapshot.get("mage_id", mage_id))
	if snap_mage != mage_id:
		mage_id = snap_mage
		mage_def = MageCatalog.get_mage(mage_id)
		if _mage != null:
			_mage.setup(mage_def)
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
				bool(entry.get("frozen", false)),
				bool(entry.get("slippery", false)),
				bool(entry.get("rooted", false)))
		else:
			var replica := PieceReplica.new()
			replica.setup(piece_id, _definitions[str(entry["shape"])],
				_materials[str(entry["material"])], pos, rot)
			replica.set_target(pos, rot, bool(entry.get("frozen", false)),
				bool(entry.get("slippery", false)),
				bool(entry.get("rooted", false)))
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
	_last_drop_elapsed = _elapsed
	piece.first_contact.connect(_on_piece_first_contact)
	piece.impacted.connect(_on_piece_impacted)
	_has_ghost = false
	_pending_spawn_timer = 3.0
	if mode == Mode.SOLO:
		AudioDirector.play_sfx("drop", 0.8)
	_sync_ghost_visual()
	_push_hud()
	return piece


# ------------------------------------------------------------- habilidades
# Intenção genérica com id do mago (GDD §14.3): a simulação valida fase,
# cooldown e condições. No multiplayer da Etapa C o servidor chamará
# cast_ability(mage_id_do_jogador) do mesmo jeito.

func cast_ability(requested_mage_id: String) -> bool:
	if _phase != Phase.PLAYING or _ability_cooldown > 0.0:
		return false
	if requested_mage_id != mage_id:
		return false
	var cast_ok: bool = false
	match mage_id:
		"gelo":
			cast_ok = _cast_freeze()
		"fogo":
			cast_ok = _cast_fire_blast()
		"natureza":
			cast_ok = _cast_roots()
		"arcano":
			cast_ok = _cast_arcane_return()
	if not cast_ok:
		return false
	_ability_cooldown = mage_def.cooldown_seconds
	if _mage != null:
		_mage.play_cast()
	if mode == Mode.SOLO:
		AudioDirector.play_sfx("magic_" + mage_id)
	_push_hud()
	return true


## Compatibilidade Fase 1/2 (testes, bots, servidor).
func cast_freeze() -> bool:
	return cast_ability("gelo")


func _cast_freeze() -> bool:
	var target: Piece = _highest_piece()
	if target == null or target.is_frozen:
		return false
	target.apply_freeze(freeze_ability)
	_frozen_piece = target
	_freeze_timer = freeze_ability.duration_seconds
	_cast_target = target.global_position
	_cast_beam_timer = 0.6
	return true


## Fogo: detona a peça mais alta; vizinhas levam empurrão radial.
## Contrapartida: o empurrão pode derrubar a própria torre.
func _cast_fire_blast() -> bool:
	var target: Piece = _highest_piece()
	if target == null:
		return false
	var center: Vector2 = target.global_position
	_cast_target = center
	_cast_beam_timer = 0.6
	_blast_pos = center
	_blast_timer = 0.55
	_remove_piece(target)
	for piece: Piece in _pieces:
		if not is_instance_valid(piece) or piece.is_lost or piece.is_frozen:
			continue
		var offset: Vector2 = piece.global_position - center
		var distance: float = offset.length()
		if distance > mage_def.effect_radius:
			continue
		var falloff: float = 1.0 - distance / mage_def.effect_radius
		# Para fora e para cima: empurrar para baixo seria absorvido
		# pela pilha; o risco real é tombar as vizinhas de lado.
		var side: float = signf(offset.x)
		if side == 0.0:
			side = 1.0 if piece.net_id % 2 == 0 else -1.0
		var direction: Vector2 = Vector2(side * 0.85, -0.55).normalized()
		piece.sleeping = false
		piece.apply_central_impulse(direction
			* mage_def.effect_strength * falloff * sqrt(piece.mass))
		piece.apply_torque_impulse(
			(direction.x * 900.0 * falloff) * sqrt(piece.mass))
	queue_redraw()
	return true


## Natureza: junta física temporária entre as duas peças mais altas.
## Contrapartida: se uma cai, arrasta a outra; amortecimento alto.
func _cast_roots() -> bool:
	var sorted: Array[Piece] = _pieces_by_height()
	if sorted.size() < 2:
		return false
	var a: Piece = sorted[0]
	var b: Piece = sorted[1]
	if a.global_position.distance_to(b.global_position) \
			> mage_def.effect_radius:
		return false
	_clear_roots()
	_roots_joint = PinJoint2D.new()
	_roots_joint.position = (a.global_position + b.global_position) * 0.5
	_roots_joint.softness = 0.12
	add_child(_roots_joint)
	_roots_joint.node_a = _roots_joint.get_path_to(a)
	_roots_joint.node_b = _roots_joint.get_path_to(b)
	_roots_pieces = [a, b]
	_roots_timer = mage_def.duration_seconds
	a.set_rooted(true)
	b.set_rooted(true)
	_cast_target = _roots_joint.position
	_cast_beam_timer = 0.6
	_sync_roots_line()
	return true


func _clear_roots() -> void:
	for piece: Piece in _roots_pieces:
		if is_instance_valid(piece):
			piece.set_rooted(false)
	_roots_pieces.clear()
	_roots_timer = 0.0
	if _roots_joint != null and is_instance_valid(_roots_joint):
		_roots_joint.queue_free()
	_roots_joint = null
	if _roots_line != null:
		_roots_line.visible = false


func _sync_roots_line() -> void:
	if _roots_line == null:
		return
	var valid: bool = _roots_pieces.size() == 2 \
		and is_instance_valid(_roots_pieces[0]) \
		and is_instance_valid(_roots_pieces[1])
	_roots_line.visible = valid
	if valid:
		var a: Vector2 = _roots_pieces[0].global_position
		var b: Vector2 = _roots_pieces[1].global_position
		var sag: Vector2 = (a + b) * 0.5 + Vector2(0, 22)
		_roots_line.points = PackedVector2Array([a, sag, b])


## Arcano: a última peça solta (janela de 6 s) volta a ser a peça ativa.
## Se já nasceu a próxima, ela volta para a fila. Contrapartida: janela
## curta e cooldown de 20 s.
func _cast_arcane_return() -> bool:
	var target: Piece = _last_dropped
	if target == null or not is_instance_valid(target) or target.is_lost \
			or target.is_frozen:
		return false
	if _elapsed - _last_drop_elapsed > mage_def.duration_seconds:
		return false
	_cast_target = target.global_position
	_cast_beam_timer = 0.6
	var returned_def: PieceDefinition = target.definition
	var returned_material: MaterialDefinition = target.material_def
	_remove_piece(target)
	if _has_ghost:
		_queue_index = maxi(0, _queue_index - 1)
	_pending_spawn_timer = -1.0
	_ghost_def = returned_def
	_ghost_material = returned_material
	_ghost_pos = Vector2(_center_x, stage.spawn_height)
	_ghost_rotation = 0.0
	_has_ghost = true
	_last_dropped = null
	_sync_ghost_visual()
	return true


func _remove_piece(piece: Piece) -> void:
	if piece == _frozen_piece:
		_frozen_piece = null
		_freeze_timer = 0.0
	if piece in _roots_pieces:
		_clear_roots()
	if piece == _last_dropped:
		_last_dropped = null
	_pieces.erase(piece)
	piece.queue_free()


func _pieces_by_height() -> Array[Piece]:
	var sorted: Array[Piece] = []
	for piece: Piece in _pieces:
		if is_instance_valid(piece) and not piece.is_lost:
			sorted.append(piece)
	sorted.sort_custom(func(a: Piece, b: Piece) -> bool:
		return a.top_y() < b.top_y())
	return sorted


func _highest_piece() -> Piece:
	var sorted: Array[Piece] = _pieces_by_height()
	return sorted[0] if not sorted.is_empty() else null


func can_cast_ability() -> bool:
	if _phase != Phase.PLAYING or _ability_cooldown > 0.0:
		return false
	match mage_id:
		"gelo", "fogo":
			return _highest_piece() != null
		"natureza":
			var sorted: Array[Piece] = _pieces_by_height()
			return sorted.size() >= 2 and sorted[0].global_position \
				.distance_to(sorted[1].global_position) \
				<= mage_def.effect_radius
		"arcano":
			return _last_dropped != null \
				and is_instance_valid(_last_dropped) \
				and not _last_dropped.is_lost \
				and not _last_dropped.is_frozen \
				and _elapsed - _last_drop_elapsed \
					<= mage_def.duration_seconds
	return false


func _spawn_ghost() -> void:
	if _queue_index >= stage.piece_queue.size():
		_has_ghost = false
		return
	var parts: PackedStringArray = stage.piece_queue[_queue_index].split(":")
	_ghost_def = _definitions[parts[0]]
	_ghost_material = _materials[parts[1]]
	_queue_index += 1
	_ghost_pos = Vector2(_center_x, stage.spawn_height)
	_ghost_rotation = 0.0
	_has_ghost = true


func _on_piece_first_contact(piece: Piece) -> void:
	if piece == _last_dropped and _pending_spawn_timer > 0.4:
		_pending_spawn_timer = 0.4


func _on_piece_impacted(piece: Piece, strength: float) -> void:
	_impacts.append({"pos": piece.global_position, "age": 0.0, "strength": strength})
	if mode == Mode.SOLO and _impact_sound_cooldown <= 0.0:
		_impact_sound_cooldown = 0.15
		AudioDirector.play_sfx("impact",
			clampf(strength / 520.0, 0.25, 1.0))


# ------------------------------------------------------------------ puzzle

func height_ratio() -> float:
	var highest: Piece = _highest_piece()
	if highest == null:
		return 0.0
	return clampf((_base_top_y - highest.top_y()) / stage.goal_height,
		0.0, 1.0)


func puzzle_available() -> bool:
	return mode == Mode.SOLO and _phase == Phase.PLAYING \
		and not _puzzle_done and not stage.during_puzzle_path.is_empty() \
		and _max_height_ratio >= PUZZLE_HEIGHT_RATIO


## Puzzle durante a fase (solo): construção pausa com o painel aberto.
func open_during_puzzle() -> bool:
	if not puzzle_available() or _puzzle_panel == null \
			or _puzzle_panel.is_open():
		return false
	var definition: PuzzleDefinition = load(stage.during_puzzle_path)
	_puzzle_panel.open(definition)
	get_tree().paused = true
	return true


func _on_puzzle_solved(definition: PuzzleDefinition) -> void:
	get_tree().paused = false
	if definition.kind == "memoria":
		# Recompensa ligada à construção: habilidade recarregada + pontos.
		_puzzle_done = true
		_puzzle_bonus = definition.reward_points
		_ability_cooldown = 0.0
		_message = "✦ Runas certas! Habilidade recarregada +%d pts" \
			% definition.reward_points
		_message_timer = 2.6
	else:
		# Entre fases: bônus guardado para a próxima fase (no save).
		if progress_enabled:
			SaveGame.set_pending_bonus(definition.reward_points)
			SaveGame.mark_between_puzzle_done(str(stage.id))
		if not _result.is_empty():
			_result["show_between_puzzle"] = false
			_result["body"] = str(_result.get("body", "")) \
				+ "\n✦ Puzzle da Floresta: +%d pts na próxima fase!" \
				% definition.reward_points
	_push_hud()


func _on_puzzle_closed() -> void:
	get_tree().paused = false


func _on_result_action(action: String) -> void:
	match action:
		"next":
			GameSession.request_stage(
				mini(stage_index + 1, StageCatalog.count() - 1), mage_id)
			get_tree().change_scene_to_file(ARENA_SCENE)
		"repeat":
			restart_match()
		"between_puzzle":
			if not stage.between_puzzle_path.is_empty() \
					and _puzzle_panel != null:
				_puzzle_panel.open(load(stage.between_puzzle_path))
		"map":
			GameSession.requested_menu_screen = "map"
			get_tree().change_scene_to_file(MENU_SCENE)
		"menu":
			get_tree().change_scene_to_file(MENU_SCENE)


# ------------------------------------------------------------------- loop

var _message_timer: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	_impact_sound_cooldown = maxf(0.0, _impact_sound_cooldown - delta)
	if _cast_beam_timer > 0.0:
		_cast_beam_timer = maxf(0.0, _cast_beam_timer - delta)
		queue_redraw()
	if _blast_timer > 0.0:
		_blast_timer = maxf(0.0, _blast_timer - delta)
		queue_redraw()
	if not _impacts.is_empty():
		for impact: Dictionary in _impacts:
			impact["age"] = float(impact["age"]) + delta
		_impacts = _impacts.filter(
			func(i: Dictionary) -> bool: return float(i["age"]) < 0.45)
		queue_redraw()
	if _message_timer > 0.0:
		_message_timer -= delta
		if _message_timer <= 0.0 and mode == Mode.SOLO \
				and _phase == Phase.PLAYING:
			_message = ""
			_push_hud()
	if _roots_timer > 0.0:
		_sync_roots_line()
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
	# HUD periódico a 10 Hz; mudanças de estado chamam _push_hud() na hora.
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
	var ratio: float = clampf((_base_top_y - _ghost_pos.y) / 560.0, 0.0, 1.0)
	var bounds: Vector2 = _ghost_def.bounds_size()
	_ghost_shadow.position = Vector2(_ghost_pos.x, _base_top_y + 10.0)
	_ghost_shadow.scale = Vector2(
		bounds.x * (0.34 - ratio * 0.12), 9.0 - ratio * 3.0)
	_ghost_shadow.color.a = 0.38 - ratio * 0.18


func _update_timers(delta: float) -> void:
	_elapsed += delta
	_ability_cooldown = maxf(0.0, _ability_cooldown - delta)
	if _frozen_piece != null:
		_freeze_timer -= delta
		if _freeze_timer <= 0.0 or not is_instance_valid(_frozen_piece) \
				or _frozen_piece.is_lost:
			if is_instance_valid(_frozen_piece) and _frozen_piece.is_frozen:
				_frozen_piece.release_freeze(freeze_ability)
			_frozen_piece = null
	if _roots_timer > 0.0:
		_roots_timer -= delta
		var roots_valid: bool = _roots_pieces.size() == 2 \
			and is_instance_valid(_roots_pieces[0]) \
			and is_instance_valid(_roots_pieces[1]) \
			and not _roots_pieces[0].is_lost \
			and not _roots_pieces[1].is_lost
		if _roots_timer <= 0.0 or not roots_valid:
			_clear_roots()
	if _pending_spawn_timer > 0.0:
		_pending_spawn_timer -= delta
		if _pending_spawn_timer <= 0.0:
			_pending_spawn_timer = -1.0
			_spawn_ghost()
			_sync_ghost_visual()
			_push_hud()


## Vento da fase 3: aceleração horizontal oscilante (px/s²), função pura
## do tempo de partida — testável e sincronizável na Etapa C.
func wind_accel_at(elapsed: float) -> float:
	if stage.wind_max_accel <= 0.0:
		return 0.0
	return stage.wind_max_accel * sin(
		TAU * elapsed / stage.wind_period_seconds)


func _apply_wind(delta: float) -> void:
	var accel: float = wind_accel_at(_elapsed)
	if absf(accel) < 1.0:
		return
	for piece: Piece in _pieces:
		if not is_instance_valid(piece) or piece.is_lost or piece.is_frozen:
			continue
		if _base_top_y - piece.top_y() < stage.wind_min_height:
			continue
		if piece.sleeping:
			piece.sleeping = false
		piece.apply_central_force(Vector2(accel * piece.mass, 0.0))


func _physics_process(delta: float) -> void:
	if mode == Mode.CLIENT or _phase != Phase.PLAYING:
		return
	_apply_wind(delta)
	_check_lost_pieces()
	if _phase != Phase.PLAYING:
		return
	var ratio: float = height_ratio()
	_max_height_ratio = maxf(_max_height_ratio, ratio)
	if mode == Mode.SOLO and not _puzzle_notified and not _puzzle_done \
			and _max_height_ratio >= PUZZLE_HEIGHT_RATIO \
			and not stage.during_puzzle_path.is_empty():
		_puzzle_notified = true
		_message = "✦ As runas da clareira despertaram! Toque em ✦ Runas."
		_message_timer = 3.2
		_push_hud()
	var highest: Piece = _highest_piece()
	var max_speed: float = 0.0
	var max_angular: float = 0.0
	for piece: Piece in _pieces:
		if not is_instance_valid(piece) or piece.is_lost or piece.is_frozen:
			continue
		max_speed = maxf(max_speed, piece.linear_velocity.length())
		max_angular = maxf(max_angular, absf(piece.angular_velocity))
	var is_stable: bool = max_speed < stage.stable_linear_speed \
		and max_angular < stage.stable_angular_speed
	var reached: bool = highest != null and highest.top_y() <= goal_y()
	if reached and is_stable:
		_stable_timer += delta
		if _stable_timer >= stage.stability_seconds:
			_finish(true)
			return
	else:
		_stable_timer = 0.0
	# Derrota: fila esgotada e estrutura assentada abaixo da linha.
	if not _has_ghost and _pending_spawn_timer < 0.0 \
			and _queue_index >= stage.piece_queue.size() \
			and is_stable and _pieces.size() > 0:
		_settled_timer += delta
		if _settled_timer >= 1.0:
			_finish(false, "As peças acabaram abaixo da runa.")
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
			_remove_piece(piece)
			if _lost_count >= stage.lost_piece_limit:
				_finish(false, "%d peças caíram da arena!" % stage.lost_piece_limit)
				return


func _finish(won: bool, reason: String = "") -> void:
	_phase = Phase.WON if won else Phase.LOST
	var pieces_left: int = stage.piece_queue.size() - _queue_index \
		+ (1 if _has_ghost else 0)
	_has_ghost = false
	_message_timer = 0.0
	if mode == Mode.SOLO:
		_finish_solo(won, reason, pieces_left)
	else:
		_message = "A runa brilha! Estrutura estável.\nVocês venceram! ↻ para jogar de novo." \
			if won else reason + "\n↻ Reinicie e tente outra estrutura!"
	_sync_ghost_visual()
	_push_hud()
	print("[Coroa em Ruínas] Partida encerrada: ", "VITÓRIA" if won else "DERROTA")


func _finish_solo(won: bool, reason: String, pieces_left: int) -> void:
	var pending: int = _pending_bonus_snapshot
	if progress_enabled and pending > 0:
		SaveGame.consume_pending_bonus()
	_score = ScoreCalculator.calculate(won, _max_height_ratio, pieces_left,
		_elapsed, _lost_count, _puzzle_bonus, pending)
	var stars: int = ScoreCalculator.stars_for(
		int(_score["total"]), won, stage.star2_score, stage.star3_score)
	var unlocked_new: bool = false
	if progress_enabled:
		unlocked_new = SaveGame.record_stage_result(
			stage_index, str(stage.id), int(_score["total"]), stars, won)
	AudioDirector.play_sfx("vitoria" if won else "derrota")
	var star_text: String = "★".repeat(stars) + "☆".repeat(3 - stars) \
		if won else ""
	var lines: Array[String] = []
	if won:
		lines.append("%s  %s" % [stage.display_name, star_text])
		if unlocked_new:
			lines.append("Nova fase desbloqueada no mapa!")
	else:
		lines.append(reason)
	lines.append("Pontos: %d  (base %d + peças %d − tempo %d − perdidas %d%s%s)" % [
		int(_score["total"]), int(_score["base"]), int(_score["pieces"]),
		int(_score["time_penalty"]), int(_score["lost_penalty"]),
		" + puzzle %d" % int(_score["puzzle_bonus"])
			if int(_score["puzzle_bonus"]) > 0 else "",
		" + bônus %d" % int(_score["pending_bonus"])
			if int(_score["pending_bonus"]) > 0 else ""])
	lines.append("Tempo: %d s · peças perdidas: %d · altura: %d%%" % [
		int(_elapsed), _lost_count, int(_max_height_ratio * 100.0)])
	var show_between: bool = won \
		and not stage.between_puzzle_path.is_empty() \
		and not (progress_enabled
			and SaveGame.between_puzzle_done(str(stage.id)))
	_result = {
		"title": "✦ Vitória! A runa brilha ✦" if won else "A torre caiu…",
		"body": "\n".join(lines),
		"show_next": won and stage_index + 1 < StageCatalog.count(),
		"show_between_puzzle": show_between,
	}
	_message = ""


func _unhandled_input(event: InputEvent) -> void:
	if mode == Mode.SERVER:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		AudioDirector.unlock()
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
				apply_intent(Intent.ABILITY, 0.0)
			KEY_P:
				apply_intent(Intent.PUZZLE, 0.0)
			KEY_R:
				apply_intent(Intent.RESTART, 0.0)
	elif event is InputEventMouseMotion:
		apply_intent(Intent.MOVE_TO, (event as InputEventMouseMotion).position.x)
	elif event is InputEventMouseButton and event.pressed:
		AudioDirector.unlock()
		var button: InputEventMouseButton = event
		if button.button_index == MOUSE_BUTTON_LEFT:
			apply_intent(Intent.MOVE_TO, button.position.x)
			apply_intent(Intent.DROP, 0.0)
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			apply_intent(Intent.ROTATE, 1.0)
	elif event is InputEventScreenTouch and event.pressed:
		AudioDirector.unlock()
	elif event is InputEventScreenDrag:
		apply_intent(Intent.MOVE_TO, (event as InputEventScreenDrag).position.x)


func _wind_text() -> String:
	if stage.wind_max_accel <= 0.0:
		return ""
	var accel: float = wind_accel_at(_elapsed)
	if absf(accel) < 8.0:
		return " · vento calmo"
	var arrows: String = "→→" if accel > 34.0 else "→"
	if accel < 0.0:
		arrows = "←←" if accel < -34.0 else "←"
	return " · vento " + arrows


func _hud_state() -> Dictionary:
	var next_text: String = "—"
	if _has_ghost:
		next_text = "%s de %s" % [_ghost_def.display_name, _ghost_material.display_name.to_lower()]
	elif _queue_index < stage.piece_queue.size():
		var parts: PackedStringArray = stage.piece_queue[_queue_index].split(":")
		next_text = "%s de %s" % [
			(_definitions[parts[0]] as PieceDefinition).display_name,
			(_materials[parts[1]] as MaterialDefinition).display_name.to_lower()]
	var ratio: float = height_ratio()
	return {
		"next_piece": next_text,
		"pieces_left": stage.piece_queue.size() - _queue_index + (1 if _has_ghost else 0),
		"lost": _lost_count,
		"lost_limit": stage.lost_piece_limit,
		"objective": "%s · altura %d%%%s" % [
			stage.display_name, int(ratio * 100.0), _wind_text()],
		"height_ratio": ratio,
		"stability_ratio": clampf(_stable_timer / stage.stability_seconds, 0.0, 1.0),
		"message": _message,
		"ability_icon": mage_def.ability_icon,
		"ability_name": mage_def.ability_name,
		"ability_color": mage_def.color,
		"ability_cooldown": _ability_cooldown,
		"can_ability": can_cast_ability(),
		"freeze_cooldown": _ability_cooldown,
		"can_freeze": can_cast_ability(),
		"show_puzzle": mode == Mode.SOLO \
			and not stage.during_puzzle_path.is_empty(),
		"puzzle_available": puzzle_available(),
		"puzzle_done": _puzzle_done,
		"result": _result if mode == Mode.SOLO else {},
		"can_control": true,
		"net_status": "",
	}


func _push_hud() -> void:
	if _hud == null:
		return
	if mode == Mode.CLIENT:
		if _net_state.is_empty():
			_hud.update_state({"next_piece": "—", "pieces_left": 0, "lost": 0,
				"lost_limit": stage.lost_piece_limit,
				"objective": "Conectando à sala…", "stability_ratio": 0.0,
				"message": "", "ability_cooldown": 0.0, "can_ability": false,
				"can_control": false, "net_status": NetSession.current.status_text})
			return
		var state: Dictionary = (_net_state.get("hud", {}) as Dictionary).duplicate()
		state["can_control"] = _client_can_control()
		state["can_ability"] = bool(state.get("can_ability", false)) \
			and _client_can_freeze()
		state["can_freeze"] = state["can_ability"]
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
## Etapa C: incluir mago/fase por jogador e sincronizar raízes/explosão/
## teleporte — os campos mage_id/stage_index/rooted já viajam daqui.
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
			"rooted": piece.is_rooted,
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
		"stage_index": stage_index, "mage_id": mage_id,
		"ability_cooldown": _ability_cooldown,
		"freeze_cooldown": _ability_cooldown,
		"stable_timer": _stable_timer, "goal_y": goal_y(),
		"center_x": _center_x, "base_top_y": _base_top_y,
	}


# --- API de teste (harness headless e screenshot usam as mesmas intenções) ---

func debug_state() -> Dictionary:
	return {
		"phase": int(_phase), "pieces": _pieces.size(), "lost": _lost_count,
		"has_ghost": _has_ghost, "queue_index": _queue_index, "mode": mode,
		"stage_index": stage_index, "mage_id": mage_id,
		"ability_cooldown": _ability_cooldown,
		"freeze_cooldown": _ability_cooldown,
		"stable_timer": _stable_timer, "elapsed": _elapsed,
		"height_ratio": height_ratio(),
		"max_height_ratio": _max_height_ratio,
		"puzzle_done": _puzzle_done, "puzzle_bonus": _puzzle_bonus,
		"puzzle_available": puzzle_available(),
		"rooted_pieces": _roots_pieces.size(),
		"wind_accel": wind_accel_at(_elapsed),
		"score_total": int(_score.get("total", 0)),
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
	stage.goal_height = height
	if _static_layer != null:
		_static_layer.setup(_center_x, _base_top_y, stage.base_width, goal_y())


func set_lost_limit_for_test(limit: int) -> void:
	stage.lost_piece_limit = limit


func _draw() -> void:
	# Só efeitos transitórios. Fundo, pedestal, runa, peças, fantasma e
	# mago são nós em cache (v4) — nada de redesenho por frame.
	if _cast_beam_timer > 0.0:
		_draw_cast_beam()
	if _blast_timer > 0.0:
		_draw_blast()
	for impact: Dictionary in _impacts:
		_draw_impact(impact)


func _draw_cast_beam() -> void:
	if _mage == null:
		return
	var alpha: float = clampf(_cast_beam_timer / 0.6, 0.0, 1.0)
	var from: Vector2 = _mage.staff_tip()
	var to: Vector2 = _cast_target
	var beam: Color = mage_def.color if mage_def != null \
		else Color(0.45, 0.80, 0.98)
	if not GameSettings.reduce_effects:
		draw_line(from, to, Color(beam, alpha * 0.22), 15.0, true)
		draw_line(from, to, Color(beam.lightened(0.25), alpha * 0.55), 8.0, true)
	draw_line(from, to, Color(beam.lightened(0.65), alpha * 0.95), 3.2, true)
	if not GameSettings.reduce_effects:
		var burst: float = 1.0 - alpha
		draw_circle(to, 26.0 * alpha + 10.0, Color(beam, alpha * 0.35))
		draw_arc(to, 16.0 + burst * 52.0, 0.0, TAU, 32,
			Color(beam.lightened(0.6), alpha * 0.85), 4.0, true)


func _draw_blast() -> void:
	var t: float = 1.0 - clampf(_blast_timer / 0.55, 0.0, 1.0)
	var fade: float = 1.0 - t
	var radius: float = 30.0 + t * 165.0
	draw_circle(_blast_pos, radius * 0.55,
		Color(1.0, 0.55, 0.18, 0.30 * fade))
	draw_arc(_blast_pos, radius, 0.0, TAU, 40,
		Color(1.0, 0.72, 0.25, 0.85 * fade), 6.0, true)
	if GameSettings.rich_effects():
		var rng := RandomNumberGenerator.new()
		rng.seed = 99
		for i: int in 10:
			var ang: float = rng.randf_range(0.0, TAU)
			var dist: float = radius * rng.randf_range(0.5, 1.05)
			draw_circle(_blast_pos + Vector2(cos(ang), sin(ang)) * dist,
				rng.randf_range(4.0, 10.0) * fade + 2.0,
				Color(1.0, 0.62, 0.20, 0.55 * fade))


func _draw_impact(impact: Dictionary) -> void:
	var age: float = float(impact["age"])
	var pos: Vector2 = impact["pos"]
	var strength: float = clampf(float(impact["strength"]) / 420.0, 0.35, 1.4)
	var t: float = age / 0.45
	var fade: float = 1.0 - t
	if GameSettings.rich_effects():
		var rng := RandomNumberGenerator.new()
		rng.seed = int(pos.x * 3.0 + pos.y)
		for i: int in 6:
			var ang: float = rng.randf_range(PI * 0.95, PI * 2.05)
			var dist: float = (14.0 + t * 56.0 * strength) * rng.randf_range(0.55, 1.15)
			var puff: Vector2 = pos + Vector2(cos(ang) * dist, sin(ang) * dist * 0.45) \
				+ Vector2(0, -t * 14.0)
			draw_circle(puff, (5.0 + t * 10.0) * strength,
				Color(0.88, 0.84, 0.78, 0.28 * fade))
	if not GameSettings.reduce_effects:
		draw_arc(pos, (18.0 + t * 110.0) * strength, 0.0, TAU, 32,
			Color(1, 1, 1, 0.50 * fade), 3.5, true)
