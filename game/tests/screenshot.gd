extends Node
## Captura real de gameplay/menu para evidência visual (Xvfb, sem --headless).
## Uso: xvfb-run godot --path game res://tests/screenshot.tscn -- \
##        --scene=menu|mages|map|settings|credits|arena|puzzle|between|victory \
##        --stage=0|1|2 --mage=fogo|gelo|natureza|arcano --out=nome.png
##      --scene=multiplayer|multiplayer4 --server=ws://127.0.0.1:8912 --code=TESTE
##      --scene=lobby --server=... --code-file=/tmp/codigo.txt (cria a sala,
##        espera 4 jogadores no lobby e captura a tela da sala)
##      --scene=multiplayer_menu (tela de entrada do multiplayer)
## Save/configurações isolados de screenshot (não toca no progresso real).

var _arena: ForestArena
var _puzzle_kind: String = ""
var _puzzle_difficulty: int = 1
var _puzzle_status: String = ""
var _network_layout: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveGame.use_path_for_test("user://screenshot_progresso.json")
	GameSettings.use_path_for_test("user://screenshot_configuracoes.cfg")
	var out_name: String = "fase1-gameplay.png"
	var scene: String = "arena"
	var server_url: String = "ws://127.0.0.1:8912"
	var room_code: String = ""
	var stage_index: int = 0
	var mage_id: String = "gelo"
	var player_name: String = "Voce"
	var code_file: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--puzzle="):
			_puzzle_kind = arg.trim_prefix("--puzzle=")
		elif arg.begins_with("--puzzle-difficulty="):
			_puzzle_difficulty = clampi(int(arg.trim_prefix("--puzzle-difficulty=")), 1, 3)
		elif arg.begins_with("--puzzle-status="):
			_puzzle_status = arg.trim_prefix("--puzzle-status=")
		elif arg == "--network-layout":
			_network_layout = true
		elif arg.begins_with("--out="):
			out_name = arg.trim_prefix("--out=")
		elif arg.begins_with("--scene="):
			scene = arg.trim_prefix("--scene=")
		elif arg.begins_with("--server="):
			server_url = arg.trim_prefix("--server=")
		elif arg.begins_with("--code="):
			room_code = arg.trim_prefix("--code=")
		elif arg.begins_with("--stage="):
			stage_index = int(arg.trim_prefix("--stage="))
		elif arg.begins_with("--mage="):
			mage_id = arg.trim_prefix("--mage=")
		elif arg.begins_with("--name="):
			player_name = arg.trim_prefix("--name=")
		elif arg.begins_with("--code-file="):
			code_file = arg.trim_prefix("--code-file=")
	if scene in ["multiplayer", "multiplayer4"]:
		await _setup_multiplayer(server_url, room_code, player_name, mage_id)
	elif scene == "lobby":
		await _setup_lobby(server_url, code_file, player_name, mage_id, stage_index)
	elif scene in ["menu", "mages", "map", "settings", "credits", "multiplayer_menu"]:
		if scene == "map":
			_seed_map_progress()
		var menu: Node = load("res://ui/main_menu/main_menu.tscn").instantiate()
		add_child(menu)
		await get_tree().create_timer(0.9).timeout
		match scene:
			"mages":
				menu.show_mage_selection()
			"map":
				menu.show_map()
			"settings":
				menu.show_settings()
			"credits":
				menu.show_credits()
			"multiplayer_menu":
				menu.show_multiplayer()
		await get_tree().create_timer(0.4).timeout
	else:
		await _setup_arena(scene, stage_index, mage_id)
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var path: String = ProjectSettings.globalize_path("res://../docs/art/" + out_name)
	var err: Error = image.save_png(path)
	print("[SCREENSHOT] ", path, " erro=", err, " tamanho=", image.get_size())
	get_tree().paused = false
	get_tree().quit(0 if err == OK else 1)


func _seed_map_progress() -> void:
	SaveGame.record_stage_result(0, "fase1", 1680, 2, true)
	SaveGame.record_stage_result(1, "fase2", 1520, 2, true)


func _setup_arena(scene: String, stage_index: int, mage_id: String) -> void:
	_arena = ForestArena.new()
	_arena.requested_stage_index = stage_index
	_arena.requested_mage_id = mage_id
	add_child(_arena)
	await get_tree().create_timer(0.4).timeout
	var center: float = float(_arena.debug_state()["center_x"])
	var offsets: Array[float] = [0.0, -12.0, 14.0, -4.0]
	for offset: float in offsets:
		_arena.force_spawn_next()
		_arena.apply_intent(ForestArena.Intent.MOVE_TO, center + offset)
		_arena.drop_ghost()
		await get_tree().create_timer(1.15).timeout
	if PuzzleRegistry.DEFINITIONS.has(_puzzle_kind):
		_arena._max_height_ratio = 0.5
		_arena._sim.puzzle_run = PuzzleRun.new(PuzzleRegistry.tuned_definition(
			PuzzleRegistry.DEFINITIONS[_puzzle_kind], _puzzle_difficulty),
			"capture", 42, _network_layout)
		_arena.open_during_puzzle()
		if _puzzle_status == "solved":
			var helper: Node = load("res://tests/puzzle_expansion_tests.gd").new()
			for action: Dictionary in helper.solution_actions(_arena._sim.puzzle_run.session):
				if not _arena._sim.puzzle_run.session.solved:
					_arena._on_construction_action(action["action"], action["payload"])
			helper.free()
		elif _puzzle_status == "partial":
			# Metade da solução aplicada: captura o tabuleiro em jogo
			# (ex.: canais com água no MP08), sem resolver.
			var helper: Node = load("res://tests/puzzle_expansion_tests.gd").new()
			var actions: Array[Dictionary] = helper.solution_actions(_arena._sim.puzzle_run.session)
			# Metade sem resolver: soluções curtas (MP17: montar +
			# confirmar) param antes da ação final.
			var partial_count: int = clampi(actions.size() / 2, 1,
				maxi(1, actions.size() - 1))
			for i: int in partial_count:
				if not _arena._sim.puzzle_run.session.solved:
					_arena._on_construction_action(actions[i]["action"], actions[i]["payload"])
			helper.free()
		elif _puzzle_status == "failed":
			_arena._sim.puzzle_run.deadline_msec = Time.get_ticks_msec()
			_arena._sim.puzzle_run.expire(Time.get_ticks_msec())
		_arena._construction_panel.open(_arena._sim.net_puzzle_state(), _network_layout)
		if _puzzle_kind == "arcane_reflex" and _puzzle_status != "failed":
			# Captura com o marcador em movimento dentro da zona.
			_arena._on_construction_action("arm", {})
			await get_tree().create_timer(1.15).timeout
			_arena._construction_panel.update_state(_arena._sim.net_puzzle_state())
		await get_tree().create_timer(0.3).timeout
		return
	match scene:
		"arena":
			if mage_id in ["gelo", "natureza"]:
				_arena.cast_ability(mage_id)
			_arena.force_spawn_next()
			_arena.apply_intent(ForestArena.Intent.MOVE_TO, center + 120.0)
			await get_tree().create_timer(0.35).timeout
		"puzzle":
			_arena._max_height_ratio = 0.55
			_arena.open_during_puzzle()
			await get_tree().create_timer(0.4).timeout
		"victory":
			_arena._finish(true)
			print("[SCREENSHOT] resultado=", _arena._result)
			await get_tree().create_timer(0.4).timeout
		"between":
			_arena._finish(true)
			await get_tree().create_timer(0.3).timeout
			_arena._on_result_action("between_puzzle")
			await get_tree().create_timer(0.4).timeout


func _setup_lobby(server_url: String, code_file: String,
		player_name: String, mage_id: String, stage_index: int) -> void:
	var menu: Node = load("res://ui/main_menu/main_menu.tscn").instantiate()
	add_child(menu)
	print("[SCREENSHOT] lobby: menu pronto, conectando…")
	await get_tree().create_timer(0.5).timeout
	NetSession.current.connect_client(server_url, "create", "",
		player_name, mage_id, stage_index)
	var waited: float = 0.0
	while NetSession.current.my_slot < 0 and waited < 15.0:
		await get_tree().create_timer(0.1).timeout
		waited += 0.1
	if not code_file.is_empty():
		var file := FileAccess.open(code_file, FileAccess.WRITE)
		file.store_string(NetSession.current.room_code)
		file.close()
	# Espera os outros 3 jogadores entrarem no lobby.
	waited = 0.0
	while waited < 40.0:
		var connected: int = 0
		for player: Dictionary in NetSession.current.last_snapshot.get("players", []):
			if bool(player.get("connected", false)):
				connected += 1
		if connected >= 4:
			break
		await get_tree().create_timer(0.2).timeout
		waited += 0.2
	print("[SCREENSHOT] lobby: espera terminou, mostrando lobby")
	menu.show_lobby()
	await get_tree().create_timer(0.8).timeout
	print("[SCREENSHOT] lobby sala=", NetSession.current.room_code,
		" slot=", NetSession.current.my_slot)


func _setup_multiplayer(server_url: String, room_code: String,
		player_name: String, mage_id: String) -> void:
	var joined: Array[bool] = [false]
	NetSession.current.room_ready.connect(func() -> void: joined[0] = true)
	NetSession.current.connect_client(server_url, "join", room_code,
		player_name, mage_id, 0)
	var waited: float = 0.0
	while not joined[0] and waited < 15.0:
		await get_tree().create_timer(0.1).timeout
		waited += 0.1
	# Espera o anfitrião começar (lobby -> partida).
	waited = 0.0
	while waited < 60.0 and str(NetSession.current.last_snapshot.get(
			"room_state", "")) != "playing":
		await get_tree().create_timer(0.2).timeout
		waited += 0.2
	_arena = ForestArena.new()
	add_child(_arena)
	# Joga em rotação com os bots até a estrutura estar montada.
	waited = 0.0
	while waited < 90.0:
		var snap: Dictionary = NetSession.current.last_snapshot
		var dropped: int = (snap.get("pieces", []) as Array).size() \
			+ int(snap.get("lost", 0))
		if dropped >= 7:
			break
		if int(snap.get("turn", -1)) == NetSession.current.my_slot \
				and not (snap.get("ghost", {}) as Dictionary).is_empty():
			_arena.apply_intent(ForestArena.Intent.MOVE_TO, 640.0)
			await get_tree().create_timer(0.25).timeout
			_arena.apply_intent(ForestArena.Intent.DROP, 0.0)
			await get_tree().create_timer(0.6).timeout
			waited += 0.85
		else:
			await get_tree().create_timer(0.2).timeout
			waited += 0.2
	await get_tree().create_timer(1.2).timeout
	print("[SCREENSHOT] multiplayer sala=", NetSession.current.room_code,
		" slot=", NetSession.current.my_slot,
		" réplicas=", _arena.replica_positions().size())
