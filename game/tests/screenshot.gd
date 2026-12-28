extends Node
## Captura real de gameplay/menu para evidência visual (Xvfb, sem --headless).
## Uso: xvfb-run godot --path game res://tests/screenshot.tscn -- \
##        --scene=menu|mages|map|settings|credits|arena|puzzle|between|victory \
##        --stage=0|1|2 --mage=fogo|gelo|natureza|arcano --out=nome.png
##      --scene=multiplayer --server=ws://127.0.0.1:8912 --code=TESTE
## Save/configurações isolados de screenshot (não toca no progresso real).

var _arena: ForestArena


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
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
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
	if scene == "multiplayer":
		await _setup_multiplayer(server_url, room_code)
	elif scene in ["menu", "mages", "map", "settings", "credits"]:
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


func _setup_multiplayer(server_url: String, room_code: String) -> void:
	var joined: Array[bool] = [false]
	NetSession.current.room_ready.connect(func() -> void: joined[0] = true)
	NetSession.current.connect_client(server_url, "join", room_code)
	var waited: float = 0.0
	while not joined[0] and waited < 15.0:
		await get_tree().create_timer(0.1).timeout
		waited += 0.1
	_arena = ForestArena.new()
	add_child(_arena)
	waited = 0.0
	while waited < 30.0:
		var snap: Dictionary = NetSession.current.last_snapshot
		if int(snap.get("turn", -1)) == NetSession.current.my_slot \
				and not (snap.get("ghost", {}) as Dictionary).is_empty() \
				and (snap.get("pieces", []) as Array).size() >= 4:
			break
		await get_tree().create_timer(0.1).timeout
		waited += 0.1
	_arena.apply_intent(ForestArena.Intent.MOVE_TO, 700.0)
	await get_tree().create_timer(0.4).timeout
	_arena.apply_intent(ForestArena.Intent.DROP, 0.0)
	await get_tree().create_timer(1.6).timeout
	print("[SCREENSHOT] multiplayer sala=", NetSession.current.room_code,
		" slot=", NetSession.current.my_slot,
		" réplicas=", _arena.replica_positions().size())
