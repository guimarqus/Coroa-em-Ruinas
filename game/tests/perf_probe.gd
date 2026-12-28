extends Node
## Sonda de performance reproduzível (Etapa A da Fase 3).
## Uso: xvfb-run godot --path game res://tests/perf_probe.tscn -- --label=antes
## Mede, no ambiente do agente (Xvfb/renderização por software — NÃO é
## iPhone XR): tempo de frame (média/p95), draw calls, objetos, nós,
## tempo de processo/física (monitores Performance) em duas cenas:
## arena vazia (fantasma) e estresse (peças da fila soltadas).
## Vsync desligado e max_fps=0 para o tempo de frame refletir custo,
## não o teto de 60 Hz. Física continua em 60 ticks/s.

var _label: String = "sem-rotulo"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--label="):
			_label = arg.trim_prefix("--label=")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var arena := ForestArena.new()
	arena.requested_stage_index = 0
	arena.requested_mage_id = "gelo"
	arena.progress_enabled = false
	add_child(arena)
	await get_tree().create_timer(0.6).timeout
	await _measure(arena, "arena_vazia")
	# Estresse: solta peças da fila em pilha no centro.
	var center: float = float(arena.debug_state()["center_x"])
	var offsets: Array[float] = [0.0, -30.0, 30.0, -15.0, 15.0, 0.0,
		-40.0, 40.0, -20.0, 20.0, 0.0, -10.0]
	for offset: float in offsets:
		arena.force_spawn_next()
		arena.apply_intent(ForestArena.Intent.MOVE_TO, center + offset)
		arena.drop_ghost()
		await get_tree().create_timer(0.55).timeout
	await get_tree().create_timer(1.0).timeout
	print("[PERF] estado_estresse=", arena.debug_state())
	await _measure(arena, "estresse_pecas")
	get_tree().quit(0)


func _measure(arena: Node, scene_name: String) -> void:
	# Aquecimento: descarta os primeiros frames (compilação/upload).
	for i: int in 30:
		await get_tree().process_frame
	var frames: int = 300
	var deltas: Array[float] = []
	var draw_calls: float = 0.0
	var primitives: float = 0.0
	var process_ms: float = 0.0
	var physics_ms: float = 0.0
	var last_usec: int = Time.get_ticks_usec()
	for i: int in frames:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		deltas.append(float(now - last_usec) / 1000.0)
		last_usec = now
		draw_calls += Performance.get_monitor(
			Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		primitives += Performance.get_monitor(
			Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		process_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		physics_ms += Performance.get_monitor(
			Performance.TIME_PHYSICS_PROCESS) * 1000.0
	deltas.sort()
	var total: float = 0.0
	for d: float in deltas:
		total += d
	var nodes: int = _count_nodes(arena) + 1
	print("[PERF] rotulo=%s cena=%s frames=%d frame_ms_media=%.3f " % [
		_label, scene_name, frames, total / frames]
		+ "frame_ms_p95=%.3f fps_equiv=%.1f draw_calls_media=%.1f " % [
			deltas[int(frames * 0.95)], 1000.0 / (total / frames),
			draw_calls / frames]
		+ "primitivas_media=%.0f process_ms_media=%.3f " % [
			primitives / frames, process_ms / frames]
		+ "physics_ms_media=%.3f nos=%d objetos=%d video_mem_mb=%.2f" % [
			physics_ms / frames, nodes,
			int(Performance.get_monitor(Performance.OBJECT_COUNT)),
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
				/ 1048576.0])


func _count_nodes(node: Node) -> int:
	var count: int = 0
	for child: Node in node.get_children():
		count += 1 + _count_nodes(child)
	return count
