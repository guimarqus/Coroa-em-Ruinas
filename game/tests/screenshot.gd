extends Node
## Captura real de gameplay/menu para evidência visual (rodar com Xvfb, sem --headless).
## Uso: xvfb-run godot --path game res://tests/screenshot.tscn
##      xvfb-run godot --path game res://tests/screenshot.tscn -- --out=fase1-gameplay-v2.png
##      xvfb-run godot --path game res://tests/screenshot.tscn -- --scene=menu --out=menu-v2.png
##      xvfb-run godot --path game res://tests/screenshot.tscn -- --scene=multiplayer \
##          --server=ws://127.0.0.1:8912 --code=TESTE --out=fase2-multiplayer.png
##          (servidor + bot anfitrião rodando; este cliente entra, solta uma peça
##           na sua vez e captura sala/vez/estrutura)
## Sem argumentos mantém o comportamento original (docs/art/fase1-gameplay.png).

var _arena: ForestArena


func _ready() -> void:
	var out_name: String = "fase1-gameplay.png"
	var scene: String = "arena"
	var server_url: String = "ws://127.0.0.1:8912"
	var room_code: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_name = arg.trim_prefix("--out=")
		elif arg.begins_with("--scene="):
			scene = arg.trim_prefix("--scene=")
		elif arg.begins_with("--server="):
			server_url = arg.trim_prefix("--server=")
		elif arg.begins_with("--code="):
			room_code = arg.trim_prefix("--code=")
	if scene == "multiplayer":
		var joined: Array[bool] = [false]
		NetSession.current.room_ready.connect(func() -> void: joined[0] = true)
		NetSession.current.connect_client(server_url, "join", room_code)
		var waited: float = 0.0
		while not joined[0] and waited < 15.0:
			await get_tree().create_timer(0.1).timeout
			waited += 0.1
		_arena = ForestArena.new()
		add_child(_arena)
		# Espera a estrutura do anfitrião e a nossa vez; solta uma peça.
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
	elif scene == "menu" or scene == "mages":
		var menu: Node = load("res://ui/main_menu/main_menu.tscn").instantiate()
		add_child(menu)
		await get_tree().create_timer(0.9).timeout
		if scene == "mages":
			menu.show_mage_selection()
			await get_tree().create_timer(0.4).timeout
	else:
		_arena = ForestArena.new()
		add_child(_arena)
		await get_tree().create_timer(0.4).timeout
		var center: float = float(_arena.debug_state()["center_x"])
		var offsets: Array[float] = [0.0, -12.0, 14.0, -4.0]
		for offset: float in offsets:
			_arena.force_spawn_next()
			_arena.apply_intent(ForestArena.Intent.MOVE_TO, center + offset)
			_arena.drop_ghost()
			await get_tree().create_timer(1.15).timeout
		_arena.cast_freeze()
		_arena.force_spawn_next()
		_arena.apply_intent(ForestArena.Intent.MOVE_TO, center + 120.0)
		await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var path: String = ProjectSettings.globalize_path("res://../docs/art/" + out_name)
	var err: Error = image.save_png(path)
	print("[SCREENSHOT] ", path, " erro=", err, " tamanho=", image.get_size())
	get_tree().quit(0 if err == OK else 1)
