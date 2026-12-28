extends Node
## Captura real de gameplay/menu para evidência visual (rodar com Xvfb, sem --headless).
## Uso: xvfb-run godot --path game res://tests/screenshot.tscn
##      xvfb-run godot --path game res://tests/screenshot.tscn -- --out=fase1-gameplay-v2.png
##      xvfb-run godot --path game res://tests/screenshot.tscn -- --scene=menu --out=menu-v2.png
## Sem argumentos mantém o comportamento original (docs/art/fase1-gameplay.png).

var _arena: ForestArena


func _ready() -> void:
	var out_name: String = "fase1-gameplay.png"
	var scene: String = "arena"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_name = arg.trim_prefix("--out=")
		elif arg.begins_with("--scene="):
			scene = arg.trim_prefix("--scene=")
	if scene == "menu":
		var menu: Node = load("res://ui/main_menu/main_menu.tscn").instantiate()
		add_child(menu)
		await get_tree().create_timer(0.9).timeout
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
