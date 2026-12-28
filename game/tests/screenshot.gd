extends Node
## Captura real de gameplay para evidência visual (rodar com Xvfb, sem --headless).
## Uso: xvfb-run godot --path game res://tests/screenshot.tscn

var _arena: ForestArena


func _ready() -> void:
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
	var path: String = ProjectSettings.globalize_path("res://../docs/art/fase1-gameplay.png")
	var err: Error = image.save_png(path)
	print("[SCREENSHOT] ", path, " erro=", err, " tamanho=", image.get_size())
	get_tree().quit(0 if err == OK else 1)
