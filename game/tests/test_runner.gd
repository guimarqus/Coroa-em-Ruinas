extends Node
## Harness próprio de testes da Fase 1 (sem dependência externa não auditada).
## Rode: godot --headless --path game res://tests/test_runner.tscn
## Sai com código 0 se tudo passar, 1 se algo falhar. Imprime PASS/FAIL por caso.

var _passed: int = 0
var _failed: int = 0
var _arena: ForestArena


func _ready() -> void:
	_arena = ForestArena.new()
	add_child(_arena)
	await _wait_physics(5)
	await _test_spawn_move_rotate_drop()
	await _test_materials_differ()
	await _test_stacking_and_stability()
	await _test_freeze_ability()
	await _test_win()
	await _test_lose_by_lost_pieces()
	await _test_consecutive_restarts()
	print("[TESTES] Resultado: %d passaram, %d falharam" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _check(name: String, condition: bool, detail: String = "") -> void:
	if condition:
		_passed += 1
		print("[TESTES] PASS ", name)
	else:
		_failed += 1
		print("[TESTES] FAIL ", name, " ", detail)


func _wait_physics(frames: int) -> void:
	for i: int in frames:
		await get_tree().physics_frame


func _wait_until_settled(max_frames: int = 600) -> bool:
	for i: int in max_frames:
		await get_tree().physics_frame
		var calm: bool = true
		for piece: Piece in _arena._pieces:
			if piece.is_lost or piece.is_frozen:
				continue
			if piece.linear_velocity.length() > 25.0 or absf(piece.angular_velocity) > 0.25:
				calm = false
				break
		if calm and i > 20:
			return true
	return false


func _test_spawn_move_rotate_drop() -> void:
	_arena.restart_match()
	await _wait_physics(3)
	var state: Dictionary = _arena.debug_state()
	_check("spawn: fantasma inicial existe", bool(state["has_ghost"]))
	_arena.apply_intent(ForestArena.Intent.MOVE_TO, float(state["center_x"]) - 80.0)
	_arena.apply_intent(ForestArena.Intent.ROTATE, 1.0)
	_check("mover/girar: fantasma responde", absf(_arena._ghost_rotation) > 0.01
		and _arena._ghost_pos.x < float(state["center_x"]))
	_arena.apply_intent(ForestArena.Intent.ROTATE, -1.0)
	var piece: Piece = _arena.drop_ghost()
	_check("soltar: peça vira corpo físico", piece != null and piece is RigidBody2D)
	var settled: bool = await _wait_until_settled()
	_check("colisão: peça assenta sobre a base", settled
		and piece.global_position.y < float(state["base_top_y"]) + 5.0
		and piece.global_position.y > float(state["base_top_y"]) - 80.0,
		"y=%f base=%f" % [piece.global_position.y, float(state["base_top_y"])])


func _test_materials_differ() -> void:
	var wood: MaterialDefinition = load("res://entities/pieces/data/madeira.tres")
	var stone: MaterialDefinition = load("res://entities/pieces/data/pedra.tres")
	_check("materiais: pedra mais densa que madeira", stone.density > wood.density * 2.0)
	_check("materiais: atritos distintos", stone.friction != wood.friction)
	var block: PieceDefinition = load("res://entities/pieces/data/bloco.tres")
	var wood_piece := Piece.new()
	wood_piece.setup(block, wood)
	var stone_piece := Piece.new()
	stone_piece.setup(block, stone)
	_check("materiais: mesma forma, massa da pedra maior", stone_piece.mass > wood_piece.mass * 2.0,
		"madeira=%.2f pedra=%.2f" % [wood_piece.mass, stone_piece.mass])
	wood_piece.free()
	stone_piece.free()


func _test_stacking_and_stability() -> void:
	_arena.restart_match()
	await _wait_physics(3)
	var center: float = float(_arena.debug_state()["center_x"])
	for i: int in 3:
		_arena.force_spawn_next()
		_arena.apply_intent(ForestArena.Intent.MOVE_TO, center)
		_arena.drop_ghost()
		await _wait_until_settled()
	var highest: Piece = _arena._highest_piece()
	_check("empilhamento: 3 peças formam estrutura acima da base",
		_arena._pieces.size() == 3 and highest != null
		and highest.top_y() < float(_arena.debug_state()["base_top_y"]) - 90.0,
		"topo=%f" % (highest.top_y() if highest != null else -1.0))


func _test_freeze_ability() -> void:
	# Continua da estrutura anterior: congela a peça mais alta.
	var target: Piece = _arena._highest_piece()
	var cast_ok: bool = _arena.cast_freeze()
	_check("habilidade: congelar ativa na peça mais alta",
		cast_ok and target != null and target.is_frozen and target.freeze)
	_check("habilidade: cooldown iniciado", _arena.debug_state()["freeze_cooldown"] > 11.0)
	_check("habilidade: contrapartida escorregadia ativa", target.is_slippery()
		and target.physics_material_override.friction < 0.1)
	_check("habilidade: não recasta durante cooldown", not _arena.cast_freeze())
	# Degelo forçado via expiração do temporizador da simulação.
	_arena._freeze_timer = 0.01
	await _wait_physics(10)
	await get_tree().process_frame
	_check("habilidade: degelo libera a peça mantendo escorregadio temporário",
		not target.is_frozen and target.is_slippery())


func _test_win() -> void:
	_arena.restart_match()
	_arena.set_goal_height_for_test(60.0) # meta baixa só para o teste automatizado
	await _wait_physics(3)
	var center: float = float(_arena.debug_state()["center_x"])
	_arena.apply_intent(ForestArena.Intent.MOVE_TO, center)
	_arena.drop_ghost() # tábua de madeira assentada já passa de 60 px? não: 36 px.
	await _wait_until_settled()
	_arena.force_spawn_next()
	_arena.apply_intent(ForestArena.Intent.MOVE_TO, center)
	_arena.drop_ghost() # bloco de pedra sobre a tábua: topo ~120 px acima da base.
	# Espera assentamento + 3 s de estabilidade (margem generosa).
	var won: bool = false
	for i: int in 900:
		await get_tree().physics_frame
		if int(_arena.debug_state()["phase"]) == ForestArena.Phase.WON:
			won = true
			break
	_check("vitória: altura + estabilidade por 3 s vence", won,
		"fase=%d" % int(_arena.debug_state()["phase"]))


func _test_lose_by_lost_pieces() -> void:
	_arena.restart_match()
	_arena.set_lost_limit_for_test(2)
	await _wait_physics(3)
	var center: float = float(_arena.debug_state()["center_x"])
	for i: int in 2:
		_arena.force_spawn_next()
		_arena.apply_intent(ForestArena.Intent.MOVE_TO, center + 330.0) # fora da base
		_arena.drop_ghost()
		for j: int in 300:
			await get_tree().physics_frame
			if _arena._lost_count > i:
				break
	_check("derrota: peças perdidas no limite encerram a partida",
		int(_arena.debug_state()["phase"]) == ForestArena.Phase.LOST,
		"perdidas=%d" % _arena._lost_count)


func _test_consecutive_restarts() -> void:
	for i: int in 3:
		_arena.restart_match()
		await _wait_physics(3)
		_arena.drop_ghost()
		await _wait_physics(10)
	_arena.restart_match()
	await _wait_physics(3)
	var state: Dictionary = _arena.debug_state()
	_check("reinícios consecutivos: estado limpo e jogável",
		int(state["phase"]) == ForestArena.Phase.PLAYING
		and int(state["pieces"]) == 0 and bool(state["has_ghost"])
		and int(state["lost"]) == 0)
