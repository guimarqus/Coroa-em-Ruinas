class_name ForestArena
extends Node2D
## Arena da Floresta: orquestradora fina sobre ArenaSimulation (P1-3).
## A simulação/regras (estado, fila/peças, habilidades, vento,
## vitória/derrota, pontuação, puzzle coletivo) vive em
## arena_simulation.gd; aqui ficam montagem da cena, tradução de
## input em intenções, aplicação de snapshots no cliente, HUD,
## apresentação (fantasma, magos, efeitos), áudio, save e puzzle-UI.
## Fase 1 (SOLO): entrada produz intenções e a simulação local decide.
## Fase 2: SERVER roda a mesma simulação sem HUD/input local e replica
## snapshots; CLIENT não simula física — envia intenções ao servidor e
## exibe réplicas interpoladas (multiplayer/net_session.gd, ADR-0006).
## Etapa B (MVP solo): 3 fases (StageDefinition), 4 magos com habilidade
## via intenção genérica com id do mago, puzzle durante a fase,
## pontuação, save e áudio.
## Etapa C (MVP multiplayer até 4, GDD §15): a mesma simulação roda no
## servidor por sala (fase escolhida pelo anfitrião), com cooldown de
## habilidade individual por jogador, eventos de magia replicados,
## puzzle coletivo sem pausa e resultado/pontuação compartilhados.

enum Intent { MOVE_TO, MOVE_BY, ROTATE, DROP, FREEZE, RESTART, MENU,
	ABILITY, PUZZLE, START_MATCH, SET_STAGE, NEXT_STAGE, TO_LOBBY,
	PUZZLE_RUNE, SET_MAGE }
enum Phase { PLAYING, WON, LOST }
enum Mode { SOLO, SERVER, CLIENT }

const ARENA_SCENE: String = "res://stages/forest_arena/forest_arena.tscn"
const MENU_SCENE: String = "res://ui/main_menu/main_menu.tscn"
const KEY_MOVE_SPEED: float = 340.0

## Simulação/regras da partida (filha desta arena, origem sem
## transformada: peças e juntas nas coordenadas lógicas de sempre).
var _sim: ArenaSimulation = ArenaSimulation.new()

# Configuração da partida (menu/testes podem pedir antes do _ready).
var requested_stage_index: int = -1
var requested_mage_id: String = ""

# Configuração e estado da partida vivem na simulação; estas
# propriedades encaminham para ela e preservam a API atual da arena
# (testes, menu e rede leem/escrevem estes nomes).
var progress_enabled: bool:
	get: return _sim.progress_enabled
	set(value): _sim.progress_enabled = value
var stage_index: int:
	get: return _sim.stage_index
	set(value): _sim.stage_index = value
var stage: StageDefinition:
	get: return _sim.stage
	set(value): _sim.stage = value
var mage_id: String:
	get: return _sim.mage_id
	set(value): _sim.mage_id = value
var mage_def: MageDefinition:
	get: return _sim.mage_def
	set(value): _sim.mage_def = value
var mode: int:
	get: return _sim.mode
	set(value): _sim.mode = value
var _phase: Phase:
	get: return _sim.phase as Phase
	set(value): _sim.phase = value
var _queue_index: int:
	get: return _sim.queue_index
	set(value): _sim.queue_index = value
var _pieces: Array[Piece]:
	get: return _sim.pieces
	set(value): _sim.pieces = value
var _lost_count: int:
	get: return _sim.lost_count
	set(value): _sim.lost_count = value
var _ghost_def: PieceDefinition:
	get: return _sim.ghost_def
	set(value): _sim.ghost_def = value
var _ghost_pos: Vector2:
	get: return _sim.ghost_pos
	set(value): _sim.ghost_pos = value
var _ghost_rotation: float:
	get: return _sim.ghost_rotation
	set(value): _sim.ghost_rotation = value
var _has_ghost: bool:
	get: return _sim.has_ghost
	set(value): _sim.has_ghost = value
var _ability_cooldown: float:
	get: return _sim.ability_cooldown
	set(value): _sim.ability_cooldown = value
var _freeze_timer: float:
	get: return _sim.freeze_timer
	set(value): _sim.freeze_timer = value
var _roots_joint: PinJoint2D:
	get: return _sim.roots_joint
	set(value): _sim.roots_joint = value
var _roots_pieces: Array[Piece]:
	get: return _sim.roots_pieces
	set(value): _sim.roots_pieces = value
var _roots_timer: float:
	get: return _sim.roots_timer
	set(value): _sim.roots_timer = value
var _last_drop_elapsed: float:
	get: return _sim.last_drop_elapsed
	set(value): _sim.last_drop_elapsed = value
var _room_pending_bonus: int:
	get: return _sim.room_pending_bonus
	set(value): _sim.room_pending_bonus = value
var _elapsed: float:
	get: return _sim.elapsed
	set(value): _sim.elapsed = value
var _max_height_ratio: float:
	get: return _sim.max_height_ratio
	set(value): _sim.max_height_ratio = value
var _puzzle_done: bool:
	get: return _sim.puzzle_done
	set(value): _sim.puzzle_done = value
var _puzzle_bonus: int:
	get: return _sim.puzzle_bonus
	set(value): _sim.puzzle_bonus = value

# Apresentação/input/rede/save (só arena).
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
var _roots_lines: Array[Line2D] = []
var _mage_actors: Dictionary = {}  # slot -> MageActor (só CLIENT)
var _mage_labels: Dictionary = {}  # slot -> Label (só CLIENT)
var _mage_actors_key: String = ""
var _last_event_seq_seen: int = -1  # CLIENT: eventos já reproduzidos
var _cast_from: Vector2 = Vector2.ZERO
var _cast_color: Color = Color(0.45, 0.80, 0.98)
var _leaving_to_lobby: bool = false
var _local_message: String = ""
var _local_message_until_msec: int = 0
var _message: String = ""
var _message_timer: float = 0.0
var _cast_beam_timer: float = 0.0
var _cast_target: Vector2 = Vector2.ZERO
var _blast_timer: float = 0.0
var _blast_pos: Vector2 = Vector2.ZERO
var _impacts: Array[Dictionary] = []
var _impact_sound_cooldown: float = 0.0
var _time: float = 0.0
var _result: Dictionary = {}
var _replicas: Dictionary = {}  # id -> PieceReplica (só CLIENT)
var _net_state: Dictionary = {}  # último snapshot aplicado (só CLIENT)
var _pending_move_to: float = -1.0
var _pending_move_by: float = 0.0
var _move_flush_timer: float = 0.0


func _init() -> void:
	_sim.ghost_changed.connect(_sync_ghost_visual)
	_sim.hud_changed.connect(_push_hud)
	_sim.roots_changed.connect(_sync_roots_line)
	_sim.redraw_requested.connect(queue_redraw)
	_sim.message_requested.connect(_on_sim_message)
	_sim.piece_dropped.connect(_on_sim_piece_dropped)
	_sim.piece_impacted.connect(_on_piece_impacted)
	_sim.cast_presented.connect(_on_sim_cast_presented)
	_sim.between_puzzle_solved.connect(_on_between_puzzle_solved)
	_sim.match_finished.connect(_on_match_finished)

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	# Servidor pode ser iniciado direto nesta cena (-- --server --port=8910).
	if NetSession.current.server_requested and NetSession.current.mode != NetSession.Mode.SERVER:
		if not NetSession.current.start_server(NetSession.current.server_port):
			get_tree().quit(1)
			return
	mode = NetSession.current.mode
	_resolve_match_config()
	# Mundo lógico único: resize só escala a apresentação, sem mover corpos.
	_sim.center_x = 640.0
	_sim.base_top_y = 640.0
	_sim.load_catalog()
	if mode != Mode.SERVER:
		_background = ForestBackground.new()
		_background.view_size = Vector2(1280, 720)
		_background.z_index = -10
		add_child(_background)
		_static_layer = ArenaStatic.new()
		_static_layer.z_index = -5
		add_child(_static_layer)
		_static_layer.setup(_sim.center_x, _sim.base_top_y, stage.base_width, goal_y())
	_build_base()
	if mode != Mode.SERVER:
		_mage = MageActor.new()
		_mage.setup(mage_def)
		_mage.position = Vector2(
			_sim.center_x - stage.base_width * 0.5 - 84.0, _sim.base_top_y + 16.0)
		_mage.z_index = 5
		add_child(_mage)
		for i: int in 4:
			var line := Line2D.new()
			line.width = 7.0
			line.default_color = Color(0.24, 0.50, 0.24, 0.9)
			line.joint_mode = Line2D.LINE_JOINT_ROUND
			line.begin_cap_mode = Line2D.LINE_CAP_ROUND
			line.end_cap_mode = Line2D.LINE_CAP_ROUND
			line.antialiased = true
			line.z_index = 6
			line.visible = false
			add_child(line)
			_roots_lines.append(line)
	add_child(_sim)
	_pieces_root = Node2D.new()
	add_child(_pieces_root)
	if mode != Mode.SERVER:
		_build_ghost_visuals()
		_hud = Hud.new()
		_hud.intent_requested.connect(apply_intent)
		_hud.result_action.connect(_on_result_action)
		_hud.rune_pressed.connect(_on_net_rune_pressed)
		add_child(_hud)
		_puzzle_panel = RunePuzzlePanel.new()
		_puzzle_panel.solved.connect(_on_puzzle_solved)
		_puzzle_panel.closed.connect(_on_puzzle_closed)
		add_child(_puzzle_panel)
	if mode == Mode.CLIENT:
		NetSession.current.snapshot_received.connect(_apply_snapshot)
		NetSession.current.disconnected.connect(_push_hud)
		NetSession.current.intent_rejected.connect(
			func(_intent: String, reason: String) -> void:
				_local_message = "⚠ " + reason
				_local_message_until_msec = Time.get_ticks_msec() + 2600
				_push_hud())
		if not NetSession.current.last_snapshot.is_empty():
			_apply_snapshot(NetSession.current.last_snapshot)
		_push_hud()
	else:
		restart_match()
	print("[Coroa em Ruínas] Arena carregada (modo %s, %s, mago %s). Peças na fila: %d" % [
		["SOLO", "SERVER", "CLIENT"][mode], stage.display_name, mage_id,
		stage.piece_queue.size()])

## Solo: fase/mago pedidos pelo menu ou pelo save. Servidor: fase da
## sala (requested_stage_index, validada pelo NetSession); o mago da
## arena é só exibição — cada jogador tem o seu (GDD §15). Cliente:
## começa na fase 1 e sincroniza fase/magos pelo snapshot.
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
		stage_index = requested_stage_index if mode == Mode.SERVER \
			and requested_stage_index >= 0 else 0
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

func _build_base() -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(_sim.center_x, _sim.base_top_y + 22.0)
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
	return _sim.goal_y()


func restart_match() -> void:
	var pending: int = 0
	if mode == Mode.SOLO and progress_enabled:
		pending = SaveGame.pending_bonus()
	elif mode == Mode.SERVER:
		pending = _room_pending_bonus
	_message = ""
	_result = {}
	_blast_timer = 0.0
	_cast_beam_timer = 0.0
	_sim.restart(pending)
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
			_sim.move_ghost_to(value)
		Intent.MOVE_BY:
			_sim.move_ghost_by(value)
		Intent.ROTATE:
			_sim.rotate_ghost(value)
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
					NetSession.current.my_mage_id)
		Intent.RESTART, Intent.NEXT_STAGE, Intent.TO_LOBBY:
			NetSession.current.send_intent(intent, value)
		Intent.PUZZLE:
			if _hud != null:
				_hud.toggle_net_puzzle()

func _flush_pending_move() -> void:
	if _pending_move_to >= 0.0:
		NetSession.current.send_intent(Intent.MOVE_TO, _pending_move_to)
		_pending_move_to = -1.0
	if _pending_move_by != 0.0:
		NetSession.current.send_intent(Intent.MOVE_BY, _pending_move_by)
		_pending_move_by = 0.0

func _client_can_control() -> bool:
	return NetSession.current.is_connected and not _net_state.is_empty() \
		and SafeConvert.as_int(_net_state.get("turn", -1), -1) \
			== NetSession.current.my_slot

func _client_players_connected() -> int:
	var count: int = 0
	for player: Dictionary in SafeConvert.as_dict_array(
			_net_state.get("players", [])):
		if SafeConvert.as_bool(player.get("connected", false), false):
			count += 1
	return count

func _client_can_freeze() -> bool:
	if not NetSession.current.is_connected or _net_state.is_empty():
		return false
	if _phase != Phase.PLAYING:
		return false
	var mine: Dictionary = _my_player_entry()
	if SafeConvert.as_float(mine.get("cooldown", 0.0), 0.0) > 0.0:
		return false
	return not _client_can_control() or _client_players_connected() < 2

func _my_player_entry() -> Dictionary:
	for player: Dictionary in SafeConvert.as_dict_array(
			_net_state.get("players", [])):
		if SafeConvert.as_int(player.get("slot", -1), -1) \
				== NetSession.current.my_slot:
			return player
	return {}

func _on_net_rune_pressed(rune_id: String) -> void:
	if mode == Mode.CLIENT:
		NetSession.current.send_puzzle_rune(rune_id)

## CLIENT: aplica o snapshot autoritativo (fase, magos, fantasma,
## réplicas, eventos de magia, puzzle coletivo, HUD).
func _apply_snapshot(snapshot: Dictionary) -> void:
	_net_state = snapshot
	# Snapshot é dado externo: todo campo passa por SafeConvert e
	# estruturas de tipo errado são ignoradas (P1-1).
	if SafeConvert.as_string(snapshot.get("room_state", "playing"), "playing") == "lobby":
		# Anfitrião voltou ao lobby: todos voltam para a tela da sala.
		if not _leaving_to_lobby:
			_leaving_to_lobby = true
			GameSession.requested_menu_screen = "lobby"
			get_tree().change_scene_to_file(MENU_SCENE)
		return
	_phase = clampi(SafeConvert.as_int(
		snapshot.get("phase", Phase.PLAYING), Phase.PLAYING),
		Phase.PLAYING, Phase.LOST) as Phase
	_message = SafeConvert.as_string(snapshot.get("message", ""), "")
	_elapsed = SafeConvert.as_float(snapshot.get("elapsed", _elapsed), _elapsed)
	_max_height_ratio = SafeConvert.as_float(
		snapshot.get("max_height_ratio", 0.0), 0.0)
	_puzzle_done = SafeConvert.as_bool(
		SafeConvert.as_dict(snapshot.get("puzzle", {})).get("done", false),
		false)
	var snap_stage: int = SafeConvert.as_int(
		snapshot.get("stage_index", stage_index), stage_index)
	if snap_stage != stage_index:
		stage_index = clampi(snap_stage, 0, StageCatalog.count() - 1)
		stage = StageCatalog.get_stage(stage_index).duplicate() \
			as StageDefinition
		if _static_layer != null:
			_static_layer.setup(_sim.center_x, _sim.base_top_y,
				stage.base_width, goal_y())
		_mage_actors_key = ""
	var mine: Dictionary = _my_player_entry()
	var my_mage: String = SafeConvert.as_string(mine.get("mage_id",
		NetSession.current.my_mage_id), NetSession.current.my_mage_id)
	if my_mage != mage_id:
		mage_id = my_mage
		mage_def = MageCatalog.get_mage(mage_id)
	_ability_cooldown = SafeConvert.as_float(mine.get("cooldown", 0.0), 0.0)
	_sync_mage_actors(snapshot)
	_play_snapshot_events(snapshot)
	var ghost: Dictionary = SafeConvert.as_dict(snapshot.get("ghost", {}))
	var ghost_shape: String = SafeConvert.as_string(ghost.get("shape", ""), "")
	var ghost_material: String = SafeConvert.as_string(
		ghost.get("material", ""), "")
	if ghost.is_empty() or not _sim.definitions.has(ghost_shape) \
			or not _sim.materials.has(ghost_material):
		_has_ghost = false
	else:
		_has_ghost = true
		_ghost_def = _sim.definitions[ghost_shape]
		_sim.ghost_material = _sim.materials[ghost_material]
		_ghost_pos = Vector2(SafeConvert.as_float(ghost.get("x", 0.0), 0.0),
			SafeConvert.as_float(ghost.get("y", 0.0), 0.0))
		_ghost_rotation = SafeConvert.as_float(ghost.get("rot", 0.0), 0.0)
	var seen: Dictionary = {}
	for entry: Dictionary in SafeConvert.as_dict_array(
			snapshot.get("pieces", [])):
		var shape_id: String = SafeConvert.as_string(entry.get("shape", ""), "")
		var material_id: String = SafeConvert.as_string(
			entry.get("material", ""), "")
		if not _sim.definitions.has(shape_id) or not _sim.materials.has(material_id):
			continue
		var piece_id: int = SafeConvert.as_int(entry.get("id", -1), -1)
		seen[piece_id] = true
		var pos := Vector2(SafeConvert.as_float(entry.get("x", 0.0), 0.0),
			SafeConvert.as_float(entry.get("y", 0.0), 0.0))
		var rot: float = SafeConvert.as_float(entry.get("rot", 0.0), 0.0)
		var frozen: bool = SafeConvert.as_bool(entry.get("frozen", false), false)
		var slippery: bool = SafeConvert.as_bool(
			entry.get("slippery", false), false)
		var rooted: bool = SafeConvert.as_bool(entry.get("rooted", false), false)
		if _replicas.has(piece_id):
			(_replicas[piece_id] as PieceReplica).set_target(
				pos, rot, frozen, slippery, rooted)
		else:
			var replica := PieceReplica.new()
			replica.setup(piece_id, _sim.definitions[shape_id],
				_sim.materials[material_id], pos, rot)
			replica.set_target(pos, rot, frozen, slippery, rooted)
			_pieces_root.add_child(replica)
			_replicas[piece_id] = replica
	for piece_id: int in _replicas.keys():
		if not seen.has(piece_id):
			(_replicas[piece_id] as PieceReplica).queue_free()
			_replicas.erase(piece_id)
	_sync_client_roots_lines(snapshot)
	_sync_ghost_visual()
	_push_hud()

## CLIENT: um sprite v4 por jogador ocupado (até 4, 1 draw call cada),
## com nome/mago/vez embaixo. Reconstrói só quando a sala muda.
func _sync_mage_actors(snapshot: Dictionary) -> void:
	var players: Array[Dictionary] = SafeConvert.as_dict_array(
		snapshot.get("players", []))
	var turn: int = SafeConvert.as_int(snapshot.get("turn", -1), -1)
	var key_parts: Array[String] = [str(stage_index)]
	for player: Dictionary in players:
		key_parts.append("%d:%s:%s:%s" % [
			SafeConvert.as_int(player.get("slot", -1), -1),
			SafeConvert.as_string(player.get("mage_id", ""), ""),
			SafeConvert.as_string(player.get("name", ""), ""),
			str(SafeConvert.as_bool(player.get("connected", false), false))])
	var key: String = "|".join(key_parts)
	if _mage != null:
		_mage.visible = false
	if key != _mage_actors_key:
		_mage_actors_key = key
		for slot: int in _mage_actors.keys():
			(_mage_actors[slot] as Node).queue_free()
			(_mage_labels[slot] as Node).queue_free()
		_mage_actors.clear()
		_mage_labels.clear()
		var offsets: Array[float] = [-452.0, -322.0, 322.0, 452.0]
		for player: Dictionary in players:
			if not SafeConvert.as_bool(player.get("occupied", false), false):
				continue
			var slot: int = SafeConvert.as_int(player.get("slot", 0), 0)
			if slot < 0 or slot >= offsets.size():
				continue
			var def: MageDefinition = MageCatalog.get_mage(
				SafeConvert.as_string(player.get("mage_id", "gelo"), "gelo"))
			var actor := MageActor.new()
			actor.setup(def)
			actor.position = Vector2(_sim.center_x + offsets[slot],
				_sim.base_top_y + 18.0)
			var facing: float = -1.0 if slot >= 2 else 1.0
			actor.scale = Vector2(0.66 * facing, 0.66)
			actor.modulate = Color(1, 1, 1, 1) \
				if SafeConvert.as_bool(player.get("connected", false), false) \
				else Color(0.55, 0.55, 0.6, 0.55)
			actor.z_index = 5
			add_child(actor)
			_mage_actors[slot] = actor
			var label := Label.new()
			label.text = "J%d %s %s" % [slot + 1, def.ability_icon,
				SafeConvert.as_string(player.get("name", ""), "")]
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.position = Vector2(_sim.center_x + offsets[slot] - 80.0,
				_sim.base_top_y - 196.0)
			label.size = Vector2(160, 26)
			label.add_theme_font_size_override("font_size", 17)
			label.add_theme_color_override("font_color",
				Color(1.0, 0.97, 0.88))
			label.add_theme_color_override("font_shadow_color",
				Color(0, 0, 0, 0.85))
			label.add_theme_constant_override("shadow_offset_x", 1)
			label.add_theme_constant_override("shadow_offset_y", 1)
			label.z_index = 6
			add_child(label)
			_mage_labels[slot] = label
	for slot: int in _mage_labels.keys():
		var label: Label = _mage_labels[slot]
		var base_text: String = label.text.trim_suffix(" ▼ VEZ")
		var wanted: String = base_text + (" ▼ VEZ" if slot == turn else "")
		if label.text != wanted:
			label.text = wanted
		var color: Color = Color(1.0, 0.85, 0.35) if slot == turn \
			else Color(1.0, 0.97, 0.88)
		if label.get_theme_color("font_color") != color:
			label.add_theme_color_override("font_color", color)

## CLIENT: reproduz eventos autoritativos novos (magia/puzzle/resultado)
## uma única vez, por número de sequência do servidor.
func _play_snapshot_events(snapshot: Dictionary) -> void:
	var events: Array[Dictionary] = SafeConvert.as_dict_array(
		snapshot.get("events", []))
	if _last_event_seq_seen < 0:
		# Primeiro snapshot (entrou/reconectou): não repetir o passado.
		for event: Dictionary in events:
			_last_event_seq_seen = maxi(_last_event_seq_seen,
				SafeConvert.as_int(event.get("seq", 0), 0))
		if _last_event_seq_seen < 0:
			_last_event_seq_seen = 0
		return
	for event: Dictionary in events:
		var seq: int = SafeConvert.as_int(event.get("seq", 0), 0)
		if seq <= _last_event_seq_seen:
			continue
		_last_event_seq_seen = seq
		var kind: String = SafeConvert.as_string(event.get("kind", ""), "")
		var slot: int = SafeConvert.as_int(event.get("slot", -1), -1)
		match kind:
			"cast":
				var def: MageDefinition = MageCatalog.get_mage(
					SafeConvert.as_string(event.get("mage_id", "gelo"), "gelo"))
				_cast_color = def.color
				_cast_target = Vector2(
					SafeConvert.as_float(event.get("x", 640.0), 640.0),
					SafeConvert.as_float(event.get("y", 300.0), 300.0))
				_cast_from = _cast_target + Vector2(-260, 190)
				if _mage_actors.has(slot):
					var actor: MageActor = _mage_actors[slot]
					actor.play_cast()
					_cast_from = actor.staff_tip()
				_cast_beam_timer = 0.6
				if SafeConvert.as_string(event.get("mage_id", ""), "") == "fogo":
					_blast_pos = _cast_target
					_blast_timer = 0.55
				AudioDirector.play_sfx("magic_" + str(def.id))
				queue_redraw()
			"drop":
				AudioDirector.play_sfx("drop", 0.7)
			"puzzle_ok":
				AudioDirector.play_sfx("puzzle_ok", 0.7)
			"puzzle_wrong":
				AudioDirector.play_sfx("puzzle_erro", 0.7)
			"puzzle_solved":
				AudioDirector.play_sfx("puzzle_ok")
			"won":
				AudioDirector.play_sfx("vitoria")
			"lost":
				AudioDirector.play_sfx("derrota")

func _sync_client_roots_lines(snapshot: Dictionary) -> void:
	var pairs: Array = SafeConvert.as_array(snapshot.get("roots", []))
	for i: int in _roots_lines.size():
		var line: Line2D = _roots_lines[i]
		if i >= pairs.size():
			line.visible = false
			continue
		var pair: Array = SafeConvert.as_array(pairs[i])
		if pair.size() < 2:
			line.visible = false
			continue
		var a_id: int = SafeConvert.as_int(pair[0], -1)
		var b_id: int = SafeConvert.as_int(pair[1], -1)
		if not _replicas.has(a_id) or not _replicas.has(b_id):
			line.visible = false
			continue
		var a: Vector2 = (_replicas[a_id] as PieceReplica).position
		var b: Vector2 = (_replicas[b_id] as PieceReplica).position
		line.points = PackedVector2Array([a, (a + b) * 0.5
			+ Vector2(0, 22), b])
		line.visible = true

func _sync_roots_line() -> void:
	for i: int in _roots_lines.size():
		var line: Line2D = _roots_lines[i]
		if i >= _sim.roots_sets.size():
			line.visible = false
			continue
		var pieces: Array = _sim.roots_sets[i].get("pieces", [])
		if pieces.size() != 2 or not is_instance_valid(pieces[0]) \
				or not is_instance_valid(pieces[1]):
			line.visible = false
			continue
		var a: Vector2 = (pieces[0] as Piece).global_position
		var b: Vector2 = (pieces[1] as Piece).global_position
		line.points = PackedVector2Array([a, (a + b) * 0.5
			+ Vector2(0, 22), b])
		line.visible = true

# ------------------------------------------- API da simulação (delegação)
# Mesmas assinaturas/semântica de antes da extração (testes, menu, rede).

func drop_ghost() -> Piece:
	return _sim.drop_ghost()


func cast_ability(requested_mage_id: String) -> bool:
	return _sim.cast_ability(requested_mage_id)


func cast_ability_as(slot: int, requested_mage_id: String) -> bool:
	return _sim.cast_ability_as(slot, requested_mage_id)


func ability_cooldown_for(slot: int) -> float:
	return _sim.ability_cooldown_for(slot)


func reset_all_cooldowns() -> void:
	_sim.reset_all_cooldowns()


## Compatibilidade Fase 1/2 (testes, bots, servidor).
func cast_freeze() -> bool:
	return _sim.cast_freeze()


func can_cast_ability() -> bool:
	return _sim.can_cast_ability()


func can_cast_ability_for(requested_mage_id: String) -> bool:
	return _sim.can_cast_ability_for(requested_mage_id)


func height_ratio() -> float:
	return _sim.height_ratio()


func puzzle_available() -> bool:
	return _sim.puzzle_available()


func wind_accel_at(elapsed: float) -> float:
	return _sim.wind_accel_at(elapsed)


func press_net_puzzle_rune(rune_id: String, slot: int) -> String:
	return _sim.press_net_puzzle_rune(rune_id, slot)


func net_puzzle_state() -> Dictionary:
	return _sim.net_puzzle_state()


func _highest_piece() -> Piece:
	return _sim.highest_piece()


func _finish(won: bool, reason: String = "") -> void:
	_sim.finish(won, reason)


func force_spawn_next() -> void:
	_sim.force_spawn_next()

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
		reset_all_cooldowns()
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
	if mode == Mode.CLIENT:
		match action:
			"next":
				apply_intent(Intent.NEXT_STAGE, 0.0)
			"repeat":
				apply_intent(Intent.RESTART, 0.0)
			"between_puzzle":
				if _hud != null:
					_hud.open_net_puzzle()
			"map":
				apply_intent(Intent.TO_LOBBY, 0.0)
			"menu":
				apply_intent(Intent.MENU, 0.0)
		return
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
		if _message_timer <= 0.0 and mode != Mode.CLIENT \
				and _phase == Phase.PLAYING:
			_message = ""
			_push_hud()
	if not _sim.roots_sets.is_empty():
		_sync_roots_line()
	if mode == Mode.CLIENT and not SafeConvert.as_array(
			_net_state.get("roots", [])).is_empty():
		_sync_client_roots_lines(_net_state)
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
		_sim.update_timers(delta)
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
	var key: String = "%s:%s" % [_ghost_def.id, _sim.ghost_material.id]
	if key != _ghost_visual_key:
		_ghost_visual_key = key
		_ghost_visual.setup(_ghost_def, _sim.ghost_material)
	_ghost_visual.position = _ghost_pos
	_ghost_visual.rotation = _ghost_rotation
	_ghost_guide.points = PackedVector2Array([
		_ghost_pos + Vector2(0, 38), Vector2(_ghost_pos.x, _sim.base_top_y - 4)])
	var ratio: float = clampf((_sim.base_top_y - _ghost_pos.y) / 560.0, 0.0, 1.0)
	var bounds: Vector2 = _ghost_def.bounds_size()
	_ghost_shadow.position = Vector2(_ghost_pos.x, _sim.base_top_y + 10.0)
	_ghost_shadow.scale = Vector2(
		bounds.x * (0.34 - ratio * 0.12), 9.0 - ratio * 3.0)
	_ghost_shadow.color.a = 0.38 - ratio * 0.18

# ------------------------------------- apresentação dos eventos da simulação

func _on_sim_message(text: String, seconds: float) -> void:
	_message = text
	_message_timer = seconds


func _on_sim_piece_dropped(_piece: Piece) -> void:
	if mode == Mode.SOLO:
		AudioDirector.play_sfx("drop", 0.8)


func _on_piece_impacted(piece: Piece, strength: float) -> void:
	_impacts.append({"pos": piece.global_position, "age": 0.0, "strength": strength})
	if mode == Mode.SOLO and _impact_sound_cooldown <= 0.0:
		_impact_sound_cooldown = 0.15
		AudioDirector.play_sfx("impact",
			clampf(strength / 520.0, 0.25, 1.0))


func _on_sim_cast_presented(cast_mage_id: String, _slot: int,
		color: Color, target: Vector2) -> void:
	_cast_color = color
	_cast_target = target
	_cast_beam_timer = 0.6
	if cast_mage_id == "fogo":
		_blast_pos = target
		_blast_timer = 0.55
	if mode == Mode.SOLO:
		if _mage != null:
			_mage.play_cast()
			_cast_from = _mage.staff_tip()
		AudioDirector.play_sfx("magic_" + cast_mage_id)


func _on_between_puzzle_solved(reward: int) -> void:
	if not _result.is_empty():
		_result["show_between_puzzle"] = false
		_result["body"] = str(_result.get("body", "")) \
			+ "\n✦ Puzzle da Floresta: +%d pts de bônus da sala na próxima partida!" \
			% reward


func _on_match_finished(won: bool, reason: String, pieces_left: int,
		stars: int, show_between: bool) -> void:
	_message_timer = 0.0
	if mode == Mode.SOLO:
		_finish_solo(won, reason, pieces_left, stars, show_between)
	elif mode == Mode.SERVER:
		_finish_server(won, reason, pieces_left, stars, show_between)
	else:
		_message = ""
	_sync_ghost_visual()
	_push_hud()
	print("[Coroa em Ruínas] Partida encerrada: ", "VITÓRIA" if won else "DERROTA")


func _physics_process(delta: float) -> void:
	if mode == Mode.CLIENT:
		return
	_sim.physics_step(delta)

func _finish_solo(won: bool, reason: String, pieces_left: int,
		stars: int, show_between: bool) -> void:
	var pending: int = _sim.pending_bonus_snapshot
	if progress_enabled and pending > 0:
		SaveGame.consume_pending_bonus()
	var unlocked_new: bool = false
	if progress_enabled:
		unlocked_new = SaveGame.record_stage_result(
			stage_index, str(stage.id), int(_sim.score["total"]), stars, won)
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
	lines.append("Pontos: %d  (base %d + peças %d - tempo %d - perdidas %d%s%s)" % [
		int(_sim.score["total"]), int(_sim.score["base"]), int(_sim.score["pieces"]),
		int(_sim.score["time_penalty"]), int(_sim.score["lost_penalty"]),
		" + puzzle %d" % int(_sim.score["puzzle_bonus"])
			if int(_sim.score["puzzle_bonus"]) > 0 else "",
		" + bônus %d" % int(_sim.score["pending_bonus"])
			if int(_sim.score["pending_bonus"]) > 0 else ""])
	lines.append("Tempo: %d s · peças perdidas: %d · altura: %d%%" % [
		int(_elapsed), _lost_count, int(_max_height_ratio * 100.0)])
	show_between = show_between and not (progress_enabled
		and SaveGame.between_puzzle_done(str(stage.id)))
	_result = {
		"title": "✦ Vitória! A runa brilha ✦" if won else "A torre caiu…",
		"body": "\n".join(lines),
		"show_next": won and stage_index + 1 < StageCatalog.count(),
		"show_between_puzzle": show_between,
	}
	_message = ""

## Servidor: resultado compartilhado da sala (mesma fórmula do solo,
## sem gravar no save) + puzzle entre fases cooperativo (GDD §15).
func _finish_server(won: bool, reason: String, pieces_left: int,
		stars: int, show_between: bool) -> void:
	var star_text: String = "★".repeat(stars) + "☆".repeat(3 - stars) \
		if won else ""
	var lines: Array[String] = []
	if won:
		lines.append("%s  %s" % [stage.display_name, star_text])
	else:
		lines.append(reason)
	lines.append("Pontos da sala: %d  (base %d + peças %d - tempo %d - perdidas %d%s%s)" % [
		int(_sim.score["total"]), int(_sim.score["base"]), int(_sim.score["pieces"]),
		int(_sim.score["time_penalty"]), int(_sim.score["lost_penalty"]),
		" + runas %d" % int(_sim.score["puzzle_bonus"])
			if int(_sim.score["puzzle_bonus"]) > 0 else "",
		" + bônus %d" % int(_sim.score["pending_bonus"])
			if int(_sim.score["pending_bonus"]) > 0 else ""])
	lines.append("Tempo: %d s · peças perdidas: %d · altura: %d%%" % [
		int(_elapsed), _lost_count, int(_max_height_ratio * 100.0)])
	lines.append("O anfitrião escolhe o próximo passo.")
	_result = {
		"title": "✦ Vitória! A runa brilha ✦" if won else "A torre caiu…",
		"body": "\n".join(lines),
		"show_next": won and stage_index + 1 < StageCatalog.count(),
		"show_between_puzzle": show_between,
		"show_map": true,
		"map_label": "⌂ Voltar ao lobby da sala",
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
	var following_text: String = "—"
	if _has_ghost:
		next_text = "%s de %s" % [_ghost_def.display_name, _sim.ghost_material.display_name.to_lower()]
	if _queue_index < stage.piece_queue.size():
		var parts: PackedStringArray = stage.piece_queue[_queue_index].split(":")
		following_text = "%s de %s" % [
			(_sim.definitions[parts[0]] as PieceDefinition).display_name,
			(_sim.materials[parts[1]] as MaterialDefinition).display_name.to_lower()]
	var ratio: float = height_ratio()
	return {
		"next_piece": next_text,
		"following_piece": following_text,
		"pieces_left": stage.piece_queue.size() - _queue_index + (1 if _has_ghost else 0),
		"lost": _lost_count,
		"lost_limit": stage.lost_piece_limit,
		"objective": "Alcance a runa · altura %d%%%s" % [
			int(ratio * 100.0), _wind_text()],
		"stability_text": "Estável %.1f / %.1f s" % [
			_sim.stable_timer, stage.stability_seconds],
		"height_ratio": ratio,
		"stability_ratio": clampf(_sim.stable_timer / stage.stability_seconds, 0.0, 1.0),
		"message": _message,
		"ability_icon": mage_def.ability_icon,
		"ability_name": mage_def.ability_name,
		"ability_color": mage_def.color,
		"ability_cooldown": _ability_cooldown,
		"can_ability": can_cast_ability(),
		"freeze_cooldown": _ability_cooldown,
		"can_freeze": can_cast_ability(),
		"show_puzzle": not stage.during_puzzle_path.is_empty(),
		"puzzle_available": puzzle_available() if mode == Mode.SOLO \
			else bool(_sim.net_puzzle.get("active", false)),
		"puzzle_done": _puzzle_done,
		"net_puzzle": {},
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
		var state: Dictionary = SafeConvert.as_dict(
			_net_state.get("hud", {})).duplicate()
		state["can_control"] = _client_can_control()
		# Habilidade é a do MEU mago, com meu cooldown individual.
		state["ability_icon"] = mage_def.ability_icon
		state["ability_name"] = mage_def.ability_name
		state["ability_color"] = mage_def.color
		state["ability_cooldown"] = _ability_cooldown
		state["can_ability"] = _client_can_freeze()
		state["can_freeze"] = state["can_ability"]
		var puzzle: Dictionary = SafeConvert.as_dict(_net_state.get("puzzle", {}))
		state["net_puzzle"] = puzzle
		state["puzzle_available"] = SafeConvert.as_bool(
			puzzle.get("active", false), false)
		state["puzzle_done"] = SafeConvert.as_bool(puzzle.get("done", false), false)
		state["show_puzzle"] = true
		state["result"] = SafeConvert.as_dict(_net_state.get("result", {}))
		state["message"] = _local_message \
			if Time.get_ticks_msec() < _local_message_until_msec else _message
		state["net_status"] = _net_status_text()
		_hud.update_state(state)
		return
	_hud.update_state(_hud_state())

func _net_status_text() -> String:
	if not NetSession.current.is_connected:
		return "● Desconectado — volte ao menu e entre de novo com o código %s e o mesmo nome" \
			% NetSession.current.room_code
	var turn: int = SafeConvert.as_int(_net_state.get("turn", 0), 0)
	var connected: int = _client_players_connected()
	var rtt: float = NetSession.current.rtt_last_ms()
	var rtt_text: String = " · RTT %.0f ms" % rtt if rtt >= 0.0 else ""
	var player_bits: Array[String] = []
	for player: Dictionary in SafeConvert.as_dict_array(
			_net_state.get("players", [])):
		if not SafeConvert.as_bool(player.get("occupied", false), false):
			continue
		var def: MageDefinition = MageCatalog.get_mage(
			SafeConvert.as_string(player.get("mage_id", "gelo"), "gelo"))
		player_bits.append("%sJ%d %s %s%s" % [
			"▼" if SafeConvert.as_int(player.get("slot", -1), -1) == turn else "",
			SafeConvert.as_int(player.get("slot", 0), 0) + 1,
			SafeConvert.as_string(player.get("name", ""), ""), def.ability_icon,
			"" if SafeConvert.as_bool(player.get("connected", false), false) else " (caiu)"])
	return "Sala %s · Fase %d · Você J%d · Vez J%d%s · ●%d/4%s\n%s" % [
		NetSession.current.room_code, stage_index + 1,
		NetSession.current.my_slot + 1, turn + 1,
		" (sua vez!)" if turn == NetSession.current.my_slot else "",
		connected, rtt_text, " · ".join(player_bits)]

## SERVER: estado autoritativo serializável p/ snapshot (20 Hz).
## Etapa C: fase da sala, eventos de magia/puzzle, raízes ligadas,
## puzzle coletivo, resultado/pontuação e vento viajam daqui; a lista
## de jogadores (nome/mago/cooldown) é acrescentada pelo NetSession.
func snapshot_state() -> Dictionary:
	var pieces: Array[Dictionary] = []
	for piece: Piece in _pieces:
		if not is_instance_valid(piece) or piece.is_lost:
			continue
		pieces.append({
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
	if _has_ghost and _phase == Phase.PLAYING:
		ghost = {"shape": str(_ghost_def.id), "material": str(_sim.ghost_material.id),
			"x": snappedf(_ghost_pos.x, 0.1), "y": snappedf(_ghost_pos.y, 0.1),
			"rot": snappedf(_ghost_rotation, 0.001)}
	var roots: Array = []
	for root_set: Dictionary in _sim.roots_sets:
		var pair: Array = []
		for piece: Piece in root_set.get("pieces", []):
			if is_instance_valid(piece):
				pair.append(piece.net_id)
		if pair.size() == 2:
			roots.append(pair)
	var hud: Dictionary = _hud_state()
	var hud_min: Dictionary = {
		"next_piece": hud["next_piece"],
		"following_piece": hud["following_piece"],
		"stability_text": hud["stability_text"],
		"pieces_left": hud["pieces_left"],
		"lost": hud["lost"], "lost_limit": hud["lost_limit"],
		"objective": hud["objective"],
		"stability_ratio": snappedf(float(hud["stability_ratio"]), 0.01),
	}
	return {
		"phase": int(_phase), "message": _message, "pieces": pieces,
		"ghost": ghost, "hud": hud_min,
		"lost": _lost_count, "queue_index": _queue_index,
		"stage_index": stage_index, "mage_id": mage_id,
		"stable_timer": _sim.stable_timer, "goal_y": goal_y(),
		"center_x": _sim.center_x, "base_top_y": _sim.base_top_y,
		"elapsed": snappedf(_elapsed, 0.1),
		"height_ratio": snappedf(height_ratio(), 0.001),
		"max_height_ratio": snappedf(_max_height_ratio, 0.001),
		"wind_accel": snappedf(wind_accel_at(_elapsed), 0.1),
		"events": _sim.cast_events.duplicate(),
		"roots": roots, "puzzle": net_puzzle_state(),
		"result": _result, "score_total": int(_sim.score.get("total", 0)),
		"puzzle_bonus": _puzzle_bonus,
		"pending_bonus": _room_pending_bonus,
	}

func debug_state() -> Dictionary:
	return {
		"phase": int(_phase), "pieces": _pieces.size(), "lost": _lost_count,
		"has_ghost": _has_ghost, "queue_index": _queue_index, "mode": mode,
		"stage_index": stage_index, "mage_id": mage_id,
		"ability_cooldown": _ability_cooldown,
		"freeze_cooldown": _ability_cooldown,
		"stable_timer": _sim.stable_timer, "elapsed": _elapsed,
		"height_ratio": height_ratio(),
		"max_height_ratio": _max_height_ratio,
		"puzzle_done": _puzzle_done, "puzzle_bonus": _puzzle_bonus,
		"puzzle_available": puzzle_available(),
		"rooted_pieces": _roots_pieces.size(),
		"roots_sets": _sim.roots_sets.size(),
		"frozen_pieces": _sim.frozen.size(),
		"net_puzzle": net_puzzle_state(),
		"pending_bonus": _room_pending_bonus,
		"wind_accel": wind_accel_at(_elapsed),
		"score_total": int(_sim.score.get("total", 0)),
		"goal_y": goal_y(), "base_top_y": _sim.base_top_y, "center_x": _sim.center_x,
	}

## CLIENT (teste): posições atuais das réplicas interpoladas por id.
func replica_positions() -> Dictionary:
	var result: Dictionary = {}
	for piece_id: int in _replicas.keys():
		var replica: PieceReplica = _replicas[piece_id]
		result[str(piece_id)] = [replica.position.x, replica.position.y,
			rad_to_deg(replica.rotation)]
	return result

func set_goal_height_for_test(height: float) -> void:
	stage.goal_height = height
	if _static_layer != null:
		_static_layer.setup(_sim.center_x, _sim.base_top_y, stage.base_width, goal_y())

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
	var alpha: float = clampf(_cast_beam_timer / 0.6, 0.0, 1.0)
	var from: Vector2 = _cast_from
	if mode == Mode.SOLO and _mage != null:
		from = _mage.staff_tip()
	var to: Vector2 = _cast_target
	var beam: Color = _cast_color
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
