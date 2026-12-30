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
var _ghost_view: ArenaGhostView
var _hud_accum: float = 0.0
var _mage: MageActor
var _hud: Hud
var _hud_presenter: ArenaHudPresenter = ArenaHudPresenter.new()
var _client_view: ArenaClientView = ArenaClientView.new()
var _puzzle_panel: RunePuzzlePanel
var _construction_panel: ConstructionPuzzlePanel
var _roots_lines: Array[Line2D] = []
var _effects: ArenaEffects
var _leaving_to_lobby: bool = false
var _local_message: String = ""
var _local_message_until_msec: int = 0
var _message: String = ""
var _message_timer: float = 0.0
var _impact_sound_cooldown: float = 0.0
var _result: Dictionary = {}
var _replicas: Dictionary:
	get: return _client_view.replicas
	set(value): _client_view.replicas = value
var _net_state: Dictionary = {}  # último snapshot aplicado (só CLIENT)
var _pending_move_to: float = -1.0
var _pending_move_by: float = 0.0
var _move_flush_timer: float = 0.0


func _init() -> void:
	_sim.ghost_changed.connect(_sync_ghost_visual)
	_sim.hud_changed.connect(_push_hud)
	_sim.roots_changed.connect(_sync_roots_line)
	_sim.redraw_requested.connect(_on_sim_redraw_requested)
	_sim.message_requested.connect(_on_sim_message)
	_sim.piece_dropped.connect(_on_sim_piece_dropped)
	_sim.piece_impacted.connect(_on_piece_impacted)
	_sim.cast_presented.connect(_on_sim_cast_presented)
	_sim.between_puzzle_solved.connect(_on_between_puzzle_solved)
	_sim.match_finished.connect(_on_match_finished)


func _exit_tree() -> void:
	# A vista nasce junto da arena, mas não entra na árvore no headless.
	if is_instance_valid(_client_view) and _client_view.get_parent() == null:
		_client_view.free()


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
		_effects = ArenaEffects.new()
		_effects.z_index = -1
		add_child(_effects)
	_build_base()
	if mode != Mode.SERVER:
		_mage = MageActor.new()
		_mage.setup(mage_def)
		_mage.position = Vector2(
			_sim.center_x - stage.base_width * 0.5 - 84.0, _sim.base_top_y + 16.0)
		_mage.z_index = 5
		add_child(_mage)
		_effects.mage_actor = _mage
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
	if mode != Mode.SERVER:
		add_child(_client_view)
	_client_view.setup(_sim, _effects, _roots_lines, _mage)
	if mode != Mode.SERVER:
		_ghost_view = ArenaGhostView.new()
		add_child(_ghost_view)
		_hud = Hud.new()
		_hud.intent_requested.connect(apply_intent)
		_hud.result_action.connect(_on_result_action)
		_hud.rune_pressed.connect(_on_net_rune_pressed)
		add_child(_hud)
		_puzzle_panel = RunePuzzlePanel.new()
		_puzzle_panel.solved.connect(_on_puzzle_solved)
		_puzzle_panel.closed.connect(_on_puzzle_closed)
		add_child(_puzzle_panel)
		_construction_panel = ConstructionPuzzlePanel.new()
		_construction_panel.action_requested.connect(_on_construction_action)
		_construction_panel.closed.connect(_on_puzzle_closed)
		add_child(_construction_panel)
	# Servidor não tem HUD, mas snapshot_state usa hud_state do presenter.
	_hud_presenter.setup(_sim, _hud)
	if mode == Mode.CLIENT:
		NetSession.current.snapshot_received.connect(_apply_snapshot)
		NetSession.current.disconnected.connect(_push_hud)
		NetSession.current.intent_rejected.connect(
			func(_intent: String, reason: String) -> void:
				if _intent == "puzzle_action" and _construction_panel != null:
					_construction_panel.show_error(reason)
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
		_sim.puzzle_selector = GameSession.puzzle_selector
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
	_close_puzzle_views()
	var pending: int = 0
	if mode == Mode.SOLO and progress_enabled:
		pending = SaveGame.pending_bonus()
	elif mode == Mode.SERVER:
		pending = _room_pending_bonus
	_message = ""
	_result = {}
	if _effects != null:
		_effects.reset()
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
			var puzzle: Dictionary = SafeConvert.as_dict(_net_state.get("puzzle", {}))
			if PuzzleRegistry.DEFINITIONS.has(puzzle.get("kind", "")):
				if _construction_panel.is_open():
					_construction_panel.close_panel()
				else:
					_construction_panel.open(puzzle, true)
			elif _hud != null:
				_hud.toggle_net_puzzle()


func _flush_pending_move() -> void:
	if _pending_move_to >= 0.0:
		NetSession.current.send_intent(Intent.MOVE_TO, _pending_move_to)
		_pending_move_to = -1.0
	if _pending_move_by != 0.0:
		NetSession.current.send_intent(Intent.MOVE_BY, _pending_move_by)
		_pending_move_by = 0.0


func _client_can_control() -> bool:
	return _hud_presenter.can_control(_net_state)


func _client_can_freeze() -> bool:
	return _hud_presenter.can_freeze(_net_state)


func _my_player_entry() -> Dictionary:
	return _hud_presenter.my_player_entry(_net_state)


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
		_client_view.invalidate_mage_actors()
	var mine: Dictionary = _my_player_entry()
	var my_mage: String = SafeConvert.as_string(mine.get("mage_id",
		NetSession.current.my_mage_id), NetSession.current.my_mage_id)
	if my_mage != mage_id:
		mage_id = my_mage
		mage_def = MageCatalog.get_mage(mage_id)
	_ability_cooldown = SafeConvert.as_float(mine.get("cooldown", 0.0), 0.0)
	_client_view.sync_mage_actors(snapshot)
	_client_view.play_events(snapshot)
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
	_client_view.sync_replicas(snapshot)
	_client_view.sync_roots_lines(snapshot)
	_sync_ghost_visual()
	_push_hud()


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
	if not puzzle_available() or _puzzle_panel == null or _puzzle_panel.is_open() or _construction_panel.is_open():
		return false
	var run: PuzzleRun = _sim.ensure_during_puzzle()
	if run == null:
		return false
	if run.definition.kind == "memoria":
		_puzzle_panel.open(run.definition, run.session)
	else:
		_construction_panel.open(run.public_state(Time.get_ticks_msec()), false)
	get_tree().paused = true
	return true


func _on_puzzle_solved(definition: PuzzleDefinition) -> void:
	var run: PuzzleRun = _sim.puzzle_run
	if run == null or run.definition != definition or not run.session.solved or run.status != "ACTIVE":
		return
	run.status = "SOLVED"
	_sim._grant_puzzle_reward()
	get_tree().paused = false
	_push_hud()


func _on_construction_action(action: String, payload: Dictionary) -> void:
	if mode == Mode.CLIENT:
		NetSession.current.send_puzzle_action(_construction_panel.state, action, payload)
		return
	var error: String = _sim.local_puzzle_action(action, payload)
	_construction_panel.update_state(_sim.net_puzzle_state())
	if not error.is_empty():
		_construction_panel.show_error(error)
	else:
		AudioDirector.play_sfx("puzzle_ok", 0.4)
	_push_hud()


func _on_puzzle_closed() -> void:
	if mode == Mode.SOLO:
		if _sim.puzzle_run != null and _sim.puzzle_run.choice_pending:
			_sim.local_puzzle_action("choose_next", {"option": 0})
		# MP06: fechar o painel pausa a rodada do marcador sem consumir
		# tentativa (acertos/tentativas preservados ao reabrir).
		if _sim.puzzle_run != null and _sim.puzzle_run.definition.kind == "arcane_reflex" \
				and _sim.puzzle_run.status == "ACTIVE":
			_sim.local_puzzle_action("reset", {})
		get_tree().paused = false


func _close_puzzle_views() -> void:
	if _puzzle_panel != null:
		_puzzle_panel.visible = false
	if _construction_panel != null:
		_construction_panel.visible = false
	if mode == Mode.SOLO and is_inside_tree():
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
				if progress_enabled and SaveGame.between_puzzle_done(str(stage.id)):
					return
				if _sim.puzzle_run == null or not _sim.puzzle_run.between:
					_sim._open_net_puzzle(load(stage.between_puzzle_path), -1.0)
				if _sim.puzzle_run.status == "ACTIVE":
					_puzzle_panel.open(_sim.puzzle_run.definition, _sim.puzzle_run.session)
		"map":
			GameSession.requested_menu_screen = "map"
			get_tree().change_scene_to_file(MENU_SCENE)
		"menu":
			get_tree().change_scene_to_file(MENU_SCENE)


func _process(delta: float) -> void:
	_impact_sound_cooldown = maxf(0.0, _impact_sound_cooldown - delta)
	if _effects != null:
		_effects.use_mage_tip = mode == Mode.SOLO
		_effects.update(delta)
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
		_client_view.sync_roots_lines(_net_state)
	if mode == Mode.CLIENT:
		if _phase == Phase.PLAYING and _has_ghost:
			var move: float = Input.get_axis("ui_left", "ui_right")
			if move != 0.0 and not _construction_panel.is_open():
				apply_intent(Intent.MOVE_BY, move * KEY_MOVE_SPEED * delta)
		_move_flush_timer += delta
		if _move_flush_timer >= 0.05:
			_move_flush_timer = 0.0
			_flush_pending_move()
	elif _phase == Phase.PLAYING:
		if mode == Mode.SOLO:
			var move: float = Input.get_axis("ui_left", "ui_right")
			if move != 0.0 and _has_ghost and not _construction_panel.is_open():
				apply_intent(Intent.MOVE_BY, move * KEY_MOVE_SPEED * delta)
		_sim.update_timers(delta)
	# HUD periódico a 10 Hz; mudanças de estado chamam _push_hud() na hora.
	_hud_accum += delta
	if _hud_accum >= 0.1:
		_hud_accum = 0.0
		_push_hud()


func _sync_ghost_visual() -> void:
	if _ghost_view != null:
		_ghost_view.sync(_sim)

# ------------------------------------- apresentação dos eventos da simulação


func _on_sim_redraw_requested() -> void:
	if _effects != null:
		_effects.queue_redraw()


func _on_sim_message(text: String, seconds: float) -> void:
	_message = text
	_message_timer = seconds


func _on_sim_piece_dropped(_piece: Piece) -> void:
	if mode == Mode.SOLO:
		AudioDirector.play_sfx("drop", 0.8)


func _on_piece_impacted(piece: Piece, strength: float) -> void:
	if _effects != null:
		_effects.add_impact(piece.global_position, strength)
	if mode == Mode.SOLO and _impact_sound_cooldown <= 0.0:
		_impact_sound_cooldown = 0.15
		AudioDirector.play_sfx("impact",
			clampf(strength / 520.0, 0.25, 1.0))


func _on_sim_cast_presented(cast_mage_id: String, _slot: int,
		color: Color, target: Vector2) -> void:
	if _effects != null:
		_effects.play_cast(color, target, cast_mage_id == "fogo")
	if mode == Mode.SOLO:
		if _mage != null:
			_mage.play_cast()
			if _effects != null:
				_effects.cast_from = _mage.staff_tip()
		AudioDirector.play_sfx("magic_" + cast_mage_id)


func _on_between_puzzle_solved(reward: int) -> void:
	if mode == Mode.SOLO and progress_enabled:
		SaveGame.set_pending_bonus(reward)
		SaveGame.mark_between_puzzle_done(str(stage.id))
	if not _result.is_empty():
		_result["show_between_puzzle"] = false
		_result["body"] = str(_result.get("body", "")) \
			+ "\n✦ Puzzle da Floresta: +%d pts de bônus da sala na próxima partida!" \
			% reward


func _on_match_finished(won: bool, reason: String, pieces_left: int,
		stars: int, show_between: bool) -> void:
	_close_puzzle_views()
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
	if _construction_panel != null and _construction_panel.is_open() and event is InputEventKey:
		return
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


func _hud_state() -> Dictionary:
	return _hud_presenter.hud_state(_message, _result)


func _push_hud() -> void:
	if _construction_panel != null and _construction_panel.is_open():
		_construction_panel.update_state(SafeConvert.as_dict(_net_state.get("puzzle", {})) if mode == Mode.CLIENT else _sim.net_puzzle_state())
	_hud_presenter.push(_net_state, _message, _local_message,
		_local_message_until_msec, _result)


## A simulação serializa o estado; aqui entram só os campos de
## apresentação (hud mínimo, mensagem, resultado).


func snapshot_state() -> Dictionary:
	var hud: Dictionary = _hud_state()
	var hud_min: Dictionary = {
		"next_piece": hud["next_piece"],
		"following_piece": hud["following_piece"],
		"reveal_text": hud["reveal_text"],
		"stability_text": hud["stability_text"],
		"pieces_left": hud["pieces_left"],
		"lost": hud["lost"], "lost_limit": hud["lost_limit"],
		"objective": hud["objective"],
		"stability_ratio": snappedf(float(hud["stability_ratio"]), 0.01),
	}
	return _sim.snapshot_state(hud_min, _message, _result)


func debug_state() -> Dictionary:
	return _sim.debug_state()


## CLIENT (teste): posições atuais das réplicas interpoladas por id.


func replica_positions() -> Dictionary:
	return _client_view.replica_positions()


func set_goal_height_for_test(height: float) -> void:
	stage.goal_height = height
	if _static_layer != null:
		_static_layer.setup(_sim.center_x, _sim.base_top_y, stage.base_width, goal_y())


func set_lost_limit_for_test(limit: int) -> void:
	stage.lost_piece_limit = limit

