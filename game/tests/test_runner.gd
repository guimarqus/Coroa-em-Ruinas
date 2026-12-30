extends Node
## Harness próprio de testes (sem dependência externa não auditada).
## Fase 1: regressão do protótipo. Etapa B: save/pontuação/progressão,
## catálogos, habilidades dos 4 magos, puzzles, configurações/áudio e
## as 3 fases vencíveis por roteiro automatizado.
## Rode: godot --headless --path game res://tests/test_runner.tscn
## Sai com código 0 se tudo passar, 1 se algo falhar. PASS/FAIL por caso.
## Save/configurações usam arquivos de teste isolados em user://.

const TEST_SAVE_PATH: String = "user://teste_progresso_etapa_b.json"
const TEST_SETTINGS_PATH: String = "user://teste_configuracoes_etapa_b.cfg"

var _passed: int = 0
var _failed: int = 0
var _arena: ForestArena


func _ready() -> void:
	_reset_test_files()
	_test_save_and_score()
	_test_catalogs()
	_test_settings_and_audio()
	_test_adversarial_types()
	_test_server_limits_unit()
	await _test_server_peer_cap_real()
	_test_puzzle_session_logic()
	_arena = _make_arena(0, "gelo")
	await _wait_physics(5)
	_test_arena_garbage_snapshot()
	await _test_resize_and_piece_preview()
	await _test_spawn_move_rotate_drop()
	await _test_materials_differ()
	await _test_stacking_and_stability()
	await _test_freeze_ability()
	await _test_win()
	await _test_lose_by_lost_pieces()
	await _test_fire_ability()
	await _test_nature_ability()
	await _test_arcane_ability()
	await _test_during_puzzle_in_arena()
	await _test_three_stages_winnable()
	await _test_consecutive_restarts()
	print("[TESTES] Resultado: %d passaram, %d falharam" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _reset_test_files() -> void:
	for path: String in [TEST_SAVE_PATH, TEST_SAVE_PATH + ".corrompido",
			TEST_SETTINGS_PATH]:
		var absolute: String = ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(absolute)
	SaveGame.use_path_for_test(TEST_SAVE_PATH)
	GameSettings.use_path_for_test(TEST_SETTINGS_PATH)


func _make_arena(stage_index: int, mage_id: String) -> ForestArena:
	var arena := ForestArena.new()
	arena.requested_stage_index = stage_index
	arena.requested_mage_id = mage_id
	add_child(arena)
	return arena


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


func _set_mage(mage_id: String) -> void:
	_arena.mage_id = mage_id
	_arena.mage_def = MageCatalog.get_mage(mage_id)
	_arena.restart_match()


func _stack_pieces(count: int) -> void:
	var center: float = float(_arena.debug_state()["center_x"])
	for i: int in count:
		_arena.force_spawn_next()
		_arena.apply_intent(ForestArena.Intent.MOVE_TO, center)
		_arena.drop_ghost()
		await _wait_until_settled()


func _test_resize_and_piece_preview() -> void:
	var before: Dictionary = _arena.debug_state()
	var ghost_before: Vector2 = _arena._ghost_pos
	var preview: Dictionary = _arena._hud_state()
	_check("HUD: peça ativa e seguinte são distintas",
		str(preview["next_piece"]) != str(preview["following_piece"])
		and str(preview["following_piece"]) != "—")
	var replicated: Dictionary = _arena.snapshot_state().get("hud", {})
	_check("snapshot: cliente recebe peça seguinte e estabilidade",
		replicated.get("following_piece", "") == preview["following_piece"]
		and replicated.has("stability_text"))
	get_window().size = Vector2i(844, 390)
	await _wait_physics(3)
	var after: Dictionary = _arena.debug_state()
	_check("resize: mundo e peça ativa preservam coordenadas",
		float(after["center_x"]) == float(before["center_x"])
		and float(after["base_top_y"]) == float(before["base_top_y"])
		and _arena._ghost_pos == ghost_before)
	get_window().size = Vector2i(1280, 720)
	await _wait_physics(3)


# ------------------------------------------------------- save e pontuação

func _write_test_save(text: String) -> void:
	var file: FileAccess = FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	SaveGame.use_path_for_test(TEST_SAVE_PATH)


func _test_save_and_score() -> void:
	# Roundtrip: grava, relê do disco, valores sobrevivem.
	SaveGame.set_selected_mage("natureza")
	SaveGame.record_stage_result(0, "fase1", 1500, 2, true)
	SaveGame.set_pending_bonus(500)
	SaveGame.use_path_for_test(TEST_SAVE_PATH)
	_check("save: roundtrip mantém mago/progresso/bônus",
		SaveGame.selected_mage() == "natureza"
		and SaveGame.unlocked_stage() == 1
		and SaveGame.is_unlocked(1) and not SaveGame.is_unlocked(2)
		and int(SaveGame.stage_record("fase1")["best_score"]) == 1500
		and int(SaveGame.stage_record("fase1")["stars"]) == 2
		and SaveGame.pending_bonus() == 500)
	_check("save: bônus pendente consumido uma vez",
		SaveGame.consume_pending_bonus() == 500
		and SaveGame.consume_pending_bonus() == 0)
	# Recorde nunca piora.
	SaveGame.record_stage_result(0, "fase1", 900, 1, true)
	_check("save: recorde/estrelas só melhoram",
		int(SaveGame.stage_record("fase1")["best_score"]) == 1500
		and int(SaveGame.stage_record("fase1")["stars"]) == 2)
	# Arquivo corrompido: padrão sem quebrar + cópia preservada.
	_write_test_save("{isto não é json!!")
	_check("save: corrompido volta ao padrão e preserva cópia",
		SaveGame.selected_mage() == "gelo"
		and SaveGame.unlocked_stage() == 0
		and FileAccess.file_exists(TEST_SAVE_PATH + ".corrompido"))
	# Versão antiga (campos ausentes): preenche padrão, mantém o que há.
	_write_test_save(JSON.stringify({"version": 0, "selected_mage": "fogo"}))
	_check("save: versão antiga migra com padrões",
		SaveGame.selected_mage() == "fogo"
		and SaveGame.unlocked_stage() == 0
		and SaveGame.pending_bonus() == 0)
	# Versão futura: não interpreta.
	_write_test_save(JSON.stringify(
		{"version": 99, "selected_mage": "arcano", "unlocked_stage": 2}))
	_check("save: versão futura volta ao padrão",
		SaveGame.selected_mage() == "gelo"
		and SaveGame.unlocked_stage() == 0)
	# Valores inválidos são limitados/sanitizados.
	_write_test_save(JSON.stringify({"version": 1,
		"selected_mage": "desconhecido", "unlocked_stage": 99,
		"pending_bonus": -50,
		"stages": {"fase1": {"best_score": -10, "stars": 9,
			"completed": true}}}))
	_check("save: valores inválidos sanitizados",
		SaveGame.selected_mage() == "gelo"
		and SaveGame.unlocked_stage() == 2
		and SaveGame.pending_bonus() == 0
		and int(SaveGame.stage_record("fase1")["stars"]) == 3)
	_reset_test_files()
	# Pontuação: fórmula exata do GDD §14.2.
	var win_score: Dictionary = ScoreCalculator.calculate(
		true, 1.0, 5, 60.0, 1, 300, 500)
	_check("pontuação: vitória com bônus = 1930",
		int(win_score["total"]) == 1930, str(win_score))
	var lose_score: Dictionary = ScoreCalculator.calculate(
		false, 0.5, 0, 10.0, 2, 0, 0)
	_check("pontuação: derrota nunca negativa",
		int(lose_score["total"]) == 0 and int(lose_score["base"]) == 200)
	_check("pontuação: estrelas por limiar",
		ScoreCalculator.stars_for(1000, true, 1350, 1700) == 1
		and ScoreCalculator.stars_for(1400, true, 1350, 1700) == 2
		and ScoreCalculator.stars_for(1800, true, 1350, 1700) == 3
		and ScoreCalculator.stars_for(1800, false, 1350, 1700) == 0)


func _test_catalogs() -> void:
	var stages: Array[StageDefinition] = StageCatalog.all()
	_check("fases: 3 fases com parâmetros distintos",
		stages.size() == 3
		and stages[0].goal_height < stages[1].goal_height
		and stages[1].goal_height < stages[2].goal_height
		and stages[0].base_width > stages[1].base_width
		and stages[1].base_width > stages[2].base_width
		and stages[2].lost_piece_limit == 3)
	var stage2_has_mushroom: bool = false
	for entry: String in stages[1].piece_queue:
		if entry.ends_with(":cogumelo"):
			stage2_has_mushroom = true
	_check("fases: fase 2 tem cogumelo elástico, fase 3 tem vento",
		stage2_has_mushroom and stages[2].wind_max_accel > 0.0
		and stages[0].wind_max_accel == 0.0)
	var mushroom: MaterialDefinition = load(
		"res://entities/pieces/data/cogumelo.tres")
	var wood: MaterialDefinition = load(
		"res://entities/pieces/data/madeira.tres")
	_check("material cogumelo: leve e quicante",
		mushroom.bounce > 0.4 and mushroom.density < wood.density)
	var mages: Array[MageDefinition] = MageCatalog.all()
	var mage_ids: Array[String] = []
	for mage: MageDefinition in mages:
		mage_ids.append(str(mage.id))
	var mages_ok: bool = mage_ids == ["fogo", "gelo", "natureza", "arcano"]
	for mage: MageDefinition in mages:
		mages_ok = mages_ok and mage.cooldown_seconds > 0.0 \
			and not mage.drawback.is_empty() \
			and ResourceLoader.exists(mage.texture_path)
	_check("magos: 4 jogáveis com cooldown/contrapartida", mages_ok)
	for stage: StageDefinition in stages:
		var during: PuzzleDefinition = load(stage.during_puzzle_path)
		var valid: bool = during != null and during.sequence.size() >= 3
		if valid:
			for rune_id: String in during.sequence:
				valid = valid and RuneCatalog.ORDER.has(rune_id)
		_check("puzzle durante %s: definição válida" % stage.id, valid)
	_check("puzzle entre fases: fases 1-2 têm, fase 3 não",
		not stages[0].between_puzzle_path.is_empty()
		and not stages[1].between_puzzle_path.is_empty()
		and stages[2].between_puzzle_path.is_empty())


func _test_settings_and_audio() -> void:
	GameSettings.set_quality(GameSettings.Quality.HIGH)
	GameSettings.set_reduce_effects(true)
	GameSettings.set_volumes(0.5, 0.6, 0.7)
	GameSettings.set_muted(true)
	GameSettings.use_path_for_test(TEST_SETTINGS_PATH)
	_check("configurações: qualidade/efeitos/volumes/mudo persistem",
		GameSettings.is_high() and GameSettings.reduce_effects
		and is_equal_approx(GameSettings.music_volume, 0.5)
		and is_equal_approx(GameSettings.sfx_volume, 0.6)
		and is_equal_approx(GameSettings.ui_volume, 0.7)
		and GameSettings.muted
		and not GameSettings.rich_effects())
	# Volta ao padrão seguro para o resto dos testes.
	GameSettings.set_quality(GameSettings.Quality.LOW)
	GameSettings.set_reduce_effects(false)
	GameSettings.set_muted(false)
	var audio: Dictionary = AudioDirector.debug_state()
	var buses: Array = audio.get("buses", [])
	var buses_ok: bool = buses.size() == 3
	for bus_index: Variant in buses:
		buses_ok = buses_ok and int(bus_index) >= 0
	_check("áudio: 3 canais e 12 sons sintetizados carregados",
		buses_ok and int(audio.get("sounds_loaded", 0)) == 12, str(audio))
	AudioDirector.unlock()
	AudioDirector.play_sfx("puzzle_ok")
	var any_playing: bool = false
	for player: AudioStreamPlayer in AudioDirector.current._sfx_players:
		any_playing = any_playing or player.playing
	_check("áudio: efeito toca num canal de efeitos", any_playing)


func _test_puzzle_session_logic() -> void:
	var definition: PuzzleDefinition = load(
		"res://puzzles/data/durante_fase1.tres")
	var session := PuzzleSession.new(definition)
	var wrong_rune: String = "lua" \
		if definition.sequence[0] != "lua" else "estrela"
	_check("puzzle: erro zera progresso e conta tentativa",
		session.press(wrong_rune) == PuzzleSession.PressResult.WRONG
		and session.progress == 0 and session.attempts == 2)
	var results: Array[int] = []
	for rune_id: String in definition.sequence:
		results.append(session.press(rune_id))
	_check("puzzle: sequência certa resolve",
		session.solved
		and results[results.size() - 1] == PuzzleSession.PressResult.SOLVED
		and session.press(definition.sequence[0])
			== PuzzleSession.PressResult.IGNORED)
	var between: PuzzleDefinition = load(
		"res://puzzles/data/entre_fase1.tres")
	_check("puzzle entre fases: recompensa de 500 e pista presente",
		between.reward_points == 500 and not between.clue.is_empty()
		and between.kind == "ordem")


# ------------------------------------------------- regressão Fase 1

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
	var pending_preview: Dictionary = _arena._hud_state()
	_check("HUD: entre peças, atual vazia e seguinte visível",
		pending_preview["next_piece"] == "—"
		and pending_preview["following_piece"] != "—")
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
	await _stack_pieces(3)
	var highest: Piece = _arena._highest_piece()
	_check("empilhamento: 3 peças formam estrutura acima da base",
		_arena._pieces.size() == 3 and highest != null
		and highest.top_y() < float(_arena.debug_state()["base_top_y"]) - 90.0,
		"topo=%f" % (highest.top_y() if highest != null else -1.0))


func _test_freeze_ability() -> void:
	# Continua da estrutura anterior: congela a peça mais alta.
	var target: Piece = _arena._highest_piece()
	_check("habilidade: mago errado não conjura",
		not _arena.cast_ability("fogo"))
	var cast_ok: bool = _arena.cast_freeze()
	_check("habilidade gelo: congelar ativa na peça mais alta",
		cast_ok and target != null and target.is_frozen and target.freeze)
	_check("habilidade gelo: cooldown iniciado",
		_arena.debug_state()["ability_cooldown"] > 11.0)
	_check("habilidade gelo: contrapartida escorregadia ativa",
		target.is_slippery()
		and target.physics_material_override.friction < 0.1)
	_check("habilidade gelo: não recasta durante cooldown",
		not _arena.cast_freeze())
	var frozen_position: Vector2 = target.global_position
	var cooldown_before: float = float(_arena.debug_state()["ability_cooldown"])
	get_window().size = Vector2i(1024, 768)
	await _wait_physics(3)
	_check("resize durante cooldown: peça congelada e recarga preservadas",
		target.global_position.distance_to(frozen_position) < 0.01
		and target.is_frozen
		and float(_arena.debug_state()["ability_cooldown"]) > cooldown_before - 0.2)
	get_window().size = Vector2i(1280, 720)
	_arena._freeze_timer = 0.01
	await _wait_physics(10)
	await get_tree().process_frame
	_check("habilidade gelo: degelo libera mantendo escorregadio temporário",
		not target.is_frozen and target.is_slippery())


func _test_win() -> void:
	_arena.restart_match()
	_arena.set_goal_height_for_test(60.0) # meta baixa só para o teste
	await _wait_physics(3)
	var center: float = float(_arena.debug_state()["center_x"])
	_arena.apply_intent(ForestArena.Intent.MOVE_TO, center)
	_arena.drop_ghost()
	await _wait_until_settled()
	_arena.force_spawn_next()
	_arena.apply_intent(ForestArena.Intent.MOVE_TO, center)
	_arena.drop_ghost()
	var won: bool = false
	for i: int in 900:
		await get_tree().physics_frame
		if int(_arena.debug_state()["phase"]) == ForestArena.Phase.WON:
			won = true
			break
	_check("vitória: altura + estabilidade vence, com pontuação",
		won and int(_arena.debug_state()["score_total"]) > 0,
		"fase=%d pontos=%d" % [int(_arena.debug_state()["phase"]),
			int(_arena.debug_state()["score_total"])])


func _test_lose_by_lost_pieces() -> void:
	_arena.restart_match()
	_arena.set_lost_limit_for_test(2)
	await _wait_physics(3)
	var center: float = float(_arena.debug_state()["center_x"])
	for i: int in 2:
		_arena.force_spawn_next()
		_arena.apply_intent(ForestArena.Intent.MOVE_TO, center + 330.0)
		_arena.drop_ghost()
		for j: int in 300:
			await get_tree().physics_frame
			if _arena._lost_count > i:
				break
	_check("derrota: peças perdidas no limite encerram a partida",
		int(_arena.debug_state()["phase"]) == ForestArena.Phase.LOST,
		"perdidas=%d" % _arena._lost_count)
	# P1-4: peça ejetada para fora da arena DEPOIS do fim da partida
	# também é removida (não fica caindo para sempre no snapshot).
	_arena.restart_match()
	_arena.force_spawn_next()
	_arena.apply_intent(ForestArena.Intent.MOVE_TO, center)
	var ejected: Piece = _arena.drop_ghost()
	await _wait_physics(30)
	_arena._phase = ForestArena.Phase.LOST
	ejected.global_position = Vector2(center + 1000.0, 900.0)
	ejected.linear_velocity = Vector2.ZERO
	await _wait_physics(10)
	_check("limpeza pós-partida: peça fora da arena é removida",
		_arena._pieces.is_empty(),
		"peças=%d" % _arena._pieces.size())
	_arena.stage.lost_piece_limit = StageCatalog.get_stage(0).lost_piece_limit
	_arena.stage.goal_height = StageCatalog.get_stage(0).goal_height


# ------------------------------------------------- habilidades Etapa B

func _test_fire_ability() -> void:
	_set_mage("fogo")
	await _wait_physics(3)
	_check("habilidade fogo: sem peça solta não conjura",
		not _arena.cast_ability("fogo"))
	await _stack_pieces(3)
	var pieces_before: int = _arena._pieces.size()
	var cast_ok: bool = _arena.cast_ability("fogo")
	await _wait_physics(6)
	var max_speed: float = 0.0
	for piece: Piece in _arena._pieces:
		max_speed = maxf(max_speed, piece.linear_velocity.length())
	_check("habilidade fogo: detona a peça mais alta",
		cast_ok and _arena._pieces.size() == pieces_before - 1)
	_check("habilidade fogo: empurrão nas vizinhas (risco real)",
		max_speed > 30.0, "vel=%.1f" % max_speed)
	_check("habilidade fogo: cooldown de 14 s e sem recaste",
		_arena.debug_state()["ability_cooldown"] > 13.0
		and not _arena.cast_ability("fogo"))
	await _wait_until_settled()


func _test_nature_ability() -> void:
	_set_mage("natureza")
	await _wait_physics(3)
	await _stack_pieces(1)
	_check("habilidade natureza: uma peça só não liga",
		not _arena.cast_ability("natureza"))
	await _stack_pieces(2)
	var cast_ok: bool = _arena.cast_ability("natureza")
	var rooted_ok: bool = cast_ok and _arena._roots_joint != null \
		and _arena._roots_pieces.size() == 2
	for rooted_piece: Piece in _arena._roots_pieces:
		rooted_ok = rooted_ok and rooted_piece.is_rooted \
			and rooted_piece.linear_damp > 1.0
	_check("habilidade natureza: raízes ligam as duas mais altas", rooted_ok)
	_check("habilidade natureza: cooldown de 16 s",
		_arena.debug_state()["ability_cooldown"] > 15.0)
	_arena._roots_timer = 0.01
	await _wait_physics(10)
	await get_tree().process_frame
	_check("habilidade natureza: raízes expiram e soltam as peças",
		_arena._roots_joint == null and _arena._roots_pieces.is_empty())


func _test_arcane_ability() -> void:
	_set_mage("arcano")
	await _wait_physics(3)
	_check("habilidade arcano: sem peça solta não conjura",
		not _arena.cast_ability("arcano"))
	var center: float = float(_arena.debug_state()["center_x"])
	_arena.apply_intent(ForestArena.Intent.MOVE_TO, center)
	var dropped: Piece = _arena.drop_ghost()
	var dropped_shape: String = str(dropped.definition.id)
	await _wait_until_settled()
	_arena.force_spawn_next()  # próxima peça já nasceu; ela volta à fila
	var queue_before: int = _arena._queue_index
	var cast_ok: bool = _arena.cast_ability("arcano")
	_check("habilidade arcano: última peça volta a ser a ativa",
		cast_ok and _arena._pieces.is_empty() and _arena._has_ghost
		and str(_arena._ghost_def.id) == dropped_shape
		and _arena._queue_index == queue_before - 1)
	_check("habilidade arcano: cooldown de 20 s",
		_arena.debug_state()["ability_cooldown"] > 19.0)
	# Janela expirada: contrapartida de tempo.
	_arena.restart_match()
	await _wait_physics(3)
	_arena.drop_ghost()
	await _wait_until_settled()
	_arena._last_drop_elapsed = _arena._elapsed - 7.0
	_check("habilidade arcano: fora da janela de 6 s não volta",
		not _arena.cast_ability("arcano"))


func _test_during_puzzle_in_arena() -> void:
	# Bolsa embaralhada: força a memória de runas (hook de teste do
	# seletor) para o roteiro determinístico deste harness.
	GameSession.puzzle_selector = PuzzleSelector.new(12345)
	GameSession.puzzle_selector.forced_kind = "memoria"
	_arena._sim.puzzle_selector = GameSession.puzzle_selector
	_set_mage("gelo")
	await _wait_physics(3)
	_check("puzzle durante: fechado antes do marco de altura",
		not _arena.puzzle_available() and not _arena.open_during_puzzle())
	_arena._max_height_ratio = 0.5
	_arena._ability_cooldown = 5.0
	var opened: bool = _arena.open_during_puzzle()
	_check("puzzle durante: abre no marco e pausa a construção",
		opened and _arena._puzzle_panel.is_open() and get_tree().paused)
	# Sem awaits enquanto pausado: toques são síncronos no painel.
	var panel: RunePuzzlePanel = _arena._puzzle_panel
	var definition: PuzzleDefinition = panel._session.definition
	panel._on_memorized()
	var wrong_rune: String = "lua" \
		if definition.sequence[0] != "lua" else "estrela"
	var wrong_result: int = panel.press_rune(wrong_rune)
	panel._on_memorized()
	for rune_id: String in definition.sequence:
		panel.press_rune(rune_id)
	_check("puzzle durante: erro mostra de novo; acerto recompensa",
		wrong_result == PuzzleSession.PressResult.WRONG
		and _arena._puzzle_done and _arena._puzzle_bonus == 300
		and _arena._ability_cooldown == 0.0
		and not get_tree().paused)
	_check("puzzle durante: recompensa uma vez por partida",
		not _arena.open_during_puzzle())
	# Entre fases: bônus vai para o save e marca como feito.
	var between: PuzzleDefinition = load(
		"res://puzzles/data/entre_fase1.tres")
	_arena._finish(true)
	_arena._on_result_action("between_puzzle")
	for rune_id: String in between.sequence:
		_arena._puzzle_panel.press_rune(rune_id)
	_check("puzzle entre fases: +500 guardado p/ próxima fase",
		SaveGame.pending_bonus() == 500
		and SaveGame.between_puzzle_done("fase1"))
	SaveGame.consume_pending_bonus()


# ------------------------------------------- 3 fases + progressão real

func _test_three_stages_winnable() -> void:
	_reset_test_files()
	for stage_index: int in StageCatalog.count():
		if is_instance_valid(_arena):
			remove_child(_arena)
			_arena.queue_free()
			await _wait_physics(3)
		_arena = _make_arena(stage_index, "gelo")
		await _wait_physics(5)
		var won: bool = await _scripted_win()
		var state: Dictionary = _arena.debug_state()
		_check("fase %d vencível por roteiro automatizado" % (stage_index + 1),
			won, "fase=%d altura=%d%% perdidas=%d pontos=%d" % [
				int(state["phase"]), int(float(state["max_height_ratio"]) * 100.0),
				int(state["lost"]), int(state["score_total"])])
		_check("progressão: vitória na fase %d registra recorde" % (stage_index + 1),
			int(SaveGame.stage_record(
				str(StageCatalog.get_stage(stage_index).id))["best_score"]) > 0)
	_check("progressão: vencer desbloqueou as 3 fases em sequência",
		SaveGame.unlocked_stage() == 2
		and SaveGame.is_unlocked(1) and SaveGame.is_unlocked(2))


## Roteiro: solta a fila no centro, posicionando o fantasma logo acima
## do topo atual (posicionamento assistido do roteiro; prova que a fila
## e os parâmetros da fase permitem alcançar e estabilizar na runa).
func _scripted_win() -> bool:
	var center: float = float(_arena.debug_state()["center_x"])
	for i: int in _arena.stage.piece_queue.size():
		if int(_arena.debug_state()["phase"]) == ForestArena.Phase.WON:
			return true
		_arena.force_spawn_next()
		if not _arena._has_ghost:
			break
		_arena.apply_intent(ForestArena.Intent.MOVE_TO, center)
		var highest: Piece = _arena._highest_piece()
		var top: float = highest.top_y() if highest != null \
			else float(_arena.debug_state()["base_top_y"])
		_arena._ghost_pos.y = maxf(70.0, top - 115.0)
		_arena.drop_ghost()
		await _wait_until_settled(420)
		# Se já passou da runa, dá tempo da estabilidade contar.
		if _arena.height_ratio() >= 1.0:
			for j: int in 360:
				await get_tree().physics_frame
				if int(_arena.debug_state()["phase"]) \
						== ForestArena.Phase.WON:
					return true
	for j: int in 600:
		await get_tree().physics_frame
		if int(_arena.debug_state()["phase"]) == ForestArena.Phase.WON:
			return true
		if int(_arena.debug_state()["phase"]) == ForestArena.Phase.LOST:
			return false
	return int(_arena.debug_state()["phase"]) == ForestArena.Phase.WON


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
		and int(state["lost"]) == 0 and not bool(state["puzzle_done"]))


# ------------------------------------------- P1-1/P1-2 (auditoria 2026-12-29)
# Entrada externa com tipo errado nunca gera SCRIPT ERROR: cai no
# padrão seguro (save/config/cliente) ou é recusada (servidor).
# Limites do servidor testados com relógio injetável (sem esperas
# reais) + teto de conexões com TCP/WebSocket reais em localhost.

func _send_raw(session: NetSession, peer_id: int, msg: Variant,
		now: int) -> void:
	var text: String = msg if typeof(msg) == TYPE_STRING \
		else JSON.stringify(msg)
	session._handle_server_message(peer_id, text.to_utf8_buffer(), now)


func _fake_peer(session: NetSession, peer_id: int, ip: String,
		now: int) -> Dictionary:
	var entry: Dictionary = session._new_peer_entry(null, ip, now)
	session._peers[peer_id] = entry
	return entry


func _test_adversarial_types() -> void:
	_check("SafeConvert: array/objeto caem no padrão, string numérica converte",
		SafeConvert.as_int([], 7) == 7 and SafeConvert.as_int({}, 7) == 7
		and SafeConvert.as_int("5", 7) == 5 and SafeConvert.as_int(2.9, 7) == 2
		and SafeConvert.as_float([], 0.5) == 0.5
		and SafeConvert.as_float("0.25", 0.5) == 0.25
		and SafeConvert.as_bool([], true) == true
		and SafeConvert.as_bool("false", true) == false
		and SafeConvert.as_string([], "x") == "x"
		and SafeConvert.as_string(7, "x") == "7"
		and not SafeConvert.is_number_like([])
		and SafeConvert.is_number_like("3.5"))
	# Save: {"version": []} era o caso provado na auditoria (P1-1).
	_write_test_save(JSON.stringify({"version": [], "selected_mage": "fogo",
		"unlocked_stage": 1}))
	_check("save adversarial: version array não quebra e campos válidos ficam",
		SaveGame.selected_mage() == "fogo" and SaveGame.unlocked_stage() == 1)
	_write_test_save(JSON.stringify({"version": 1, "selected_mage": [],
		"unlocked_stage": {}, "pending_bonus": [],
		"stages": {"fase1": {"best_score": [], "stars": {},
			"completed": []}},
		"between_puzzles_done": [[], {}, "fase1", 42]}))
	var record: Dictionary = SaveGame.stage_record("fase1")
	_check("save adversarial: todos os campos com tipo errado caem no padrão",
		SaveGame.selected_mage() == "gelo" and SaveGame.unlocked_stage() == 0
		and SaveGame.pending_bonus() == 0
		and int(record["best_score"]) == 0 and int(record["stars"]) == 0
		and not bool(record["completed"])
		and SaveGame.between_puzzle_done("fase1")
		and not SaveGame.between_puzzle_done("fase2"))
	_write_test_save(JSON.stringify({"version": "1", "unlocked_stage": "2",
		"pending_bonus": "300", "stages": [],
		"between_puzzles_done": {"fase1": true}}))
	_check("save adversarial: strings numéricas legítimas continuam valendo",
		SaveGame.unlocked_stage() == 2 and SaveGame.pending_bonus() == 300
		and not SaveGame.between_puzzle_done("fase1"))
	_reset_test_files()
	# Configurações corrompidas/editadas à mão com tipos errados.
	var cfg := ConfigFile.new()
	cfg.set_value("video", "qualidade", [])
	cfg.set_value("video", "mostrar_fps", "sim")
	cfg.set_value("acessibilidade", "reduzir_efeitos", {})
	cfg.set_value("audio", "mudo", [])
	cfg.set_value("audio", "volume_musica", "0.5")
	cfg.set_value("audio", "volume_efeitos", [])
	cfg.set_value("audio", "volume_ui", {})
	cfg.set_value("jogador", "nome", [])
	cfg.save(TEST_SETTINGS_PATH)
	GameSettings.use_path_for_test(TEST_SETTINGS_PATH)
	_check("config adversarial: tipos errados caem no padrão sem quebrar",
		GameSettings.quality == GameSettings.Quality.LOW
		and GameSettings.show_fps and not GameSettings.reduce_effects
		and not GameSettings.muted
		and is_equal_approx(GameSettings.music_volume, 0.5)
		and is_equal_approx(GameSettings.sfx_volume, 0.9)
		and is_equal_approx(GameSettings.ui_volume, 0.7)
		and GameSettings.player_name == "")
	_reset_test_files()


func _test_server_limits_unit() -> void:
	var previous_current: NetSession = NetSession.current
	var now: int = 1000000
	# --- mensagens malformadas: recusa legível, sem sala, sem quebrar
	var session := NetSession.new()
	_fake_peer(session, 1, "10.0.0.1", now)
	var rejected_before: int = session._server_rejected
	_send_raw(session, 1, {"type": "ping", "t": []}, now)
	_send_raw(session, 1, {"type": "create_room", "mage_id": [],
		"name": "Ana", "stage_index": 0}, now)
	_send_raw(session, 1, {"type": "create_room", "mage_id": "gelo",
		"name": {}, "stage_index": 0}, now)
	_send_raw(session, 1, {"type": "create_room", "mage_id": "gelo",
		"name": "Ana", "stage_index": []}, now)
	_send_raw(session, 1, {"type": "join_room", "code": [],
		"mage_id": "gelo", "name": "Ana"}, now)
	_send_raw(session, 1, {"type": [], "code": "ABCDE"}, now)
	_send_raw(session, 1, "[1,2,3]", now)
	_send_raw(session, 1, "isto não é json", now)
	_check("servidor adversarial: tipos errados recusados, nenhuma sala criada",
		session._rooms.is_empty() and session._peers.has(1)
		and session._server_rejected >= rejected_before + 6,
		"rejected=%d" % session._server_rejected)
	# Cliente legítimo continua: ping com t numérico (e string numérica).
	rejected_before = session._server_rejected
	_send_raw(session, 1, {"type": "ping", "t": 12345}, now)
	_send_raw(session, 1, {"type": "ping", "t": "12345"}, now)
	_send_raw(session, 1, {"type": "create_room", "mage_id": "fogo",
		"name": "Ana", "stage_index": 0}, now)
	_check("servidor: ping/create legítimos funcionam após os malformados",
		session._server_rejected == rejected_before
		and session._rooms.size() == 1
		and int(session._peers[1]["slot"]) == 0)
	# Intenções com valor/mago de tipo errado dentro da sala.
	rejected_before = session._server_rejected
	_send_raw(session, 1, {"type": "intent", "intent": "move_to",
		"value": []}, now)
	_send_raw(session, 1, {"type": "intent", "intent": "move_to",
		"value": "abc"}, now)
	_send_raw(session, 1, {"type": "intent", "intent": "set_mage",
		"mage_id": [], "value": 0.0}, now)
	_send_raw(session, 1, {"type": "intent", "intent": [],
		"value": 0.0}, now)
	_check("servidor adversarial: intenções com tipo errado recusadas",
		session._server_rejected >= rejected_before + 4
		and session._rooms.size() == 1)
	# Cliente recebendo lixo do servidor também não quebra.
	session._handle_client_message(JSON.stringify(
		{"type": "welcome", "slot": [], "code": {}, "host_slot": [],
		"name": [], "mage_id": {}, "reconnected": []}).to_utf8_buffer())
	session._handle_client_message(JSON.stringify(
		{"type": "pong", "t": []}).to_utf8_buffer())
	session._handle_client_message(JSON.stringify(
		{"type": "error", "message": []}).to_utf8_buffer())
	_check("cliente adversarial: welcome/pong/error com tipo errado sem quebrar",
		session.my_slot == -1 and session.last_error == "Erro do servidor.")
	session.free()
	# --- rate-limit de todas as mensagens (janela injetável)
	var rl := NetSession.new()
	var rl_entry: Dictionary = rl._new_peer_entry(null, "", 0)
	var pings_ok: bool = true
	for i: int in rl.max_pings_per_second:
		pings_ok = rl._rate_limit_allows(rl_entry, "ping", 0) and pings_ok
	_check("rate-limit: ping acima de %d/s é descartado, janela nova libera"
			% rl.max_pings_per_second,
		pings_ok and not rl._rate_limit_allows(rl_entry, "ping", 0)
		and rl._rate_limit_allows(rl_entry, "ping", 1000))
	var intent_entry: Dictionary = rl._new_peer_entry(null, "", 0)
	var intents_ok: bool = true
	for i: int in rl.max_intents_per_second:
		intents_ok = rl._rate_limit_allows(intent_entry, "intent", 0) \
			and intents_ok
	_check("rate-limit: intenções mantêm o teto de %d/s"
			% rl.max_intents_per_second,
		intents_ok and not rl._rate_limit_allows(intent_entry, "intent", 0))
	rl.max_messages_per_second = 3
	var total_entry: Dictionary = rl._new_peer_entry(null, "", 0)
	_check("rate-limit: teto total de mensagens vale entre categorias",
		rl._rate_limit_allows(total_entry, "ping", 0)
		and rl._rate_limit_allows(total_entry, "room_op", 0)
		and rl._rate_limit_allows(total_entry, "other", 0)
		and not rl._rate_limit_allows(total_entry, "ping", 0))
	# Flood persistente desconecta; excedente isolado não.
	rl.max_messages_per_second = NetSession.MAX_MESSAGES_PER_SECOND
	rl.rate_flood_disconnect_drops = 3
	_fake_peer(rl, 9, "10.0.0.9", now)
	for i: int in 20:
		if rl._peers.has(9):
			_send_raw(rl, 9, {"type": "ping", "t": i}, now)
	_check("rate-limit: flood persistente desconecta o peer",
		not rl._peers.has(9) and rl._server_rate_dropped >= 3)
	rl.free()
	# --- força bruta de código: espera progressiva por peer
	var bf := NetSession.new()
	_fake_peer(bf, 1, "10.0.1.1", now)
	_fake_peer(bf, 2, "10.0.1.2", now)
	var t: int = now
	for i: int in bf.join_failures_free:
		t += 1100
		_send_raw(bf, 1, {"type": "join_room", "code": "XXXXX",
			"mage_id": "gelo", "name": "Ana"}, t)
	_check("código: %d erros de digitação não geram espera"
			% bf.join_failures_free,
		int(bf._peers[1]["join_failures"]) == bf.join_failures_free
		and int(bf._peers[1]["lockout_until_msec"]) == 0)
	t += 1100
	_send_raw(bf, 1, {"type": "join_room", "code": "XXXXX",
		"mage_id": "gelo", "name": "Ana"}, t)
	var lockout_until: int = int(bf._peers[1]["lockout_until_msec"])
	_send_raw(bf, 2, {"type": "create_room", "mage_id": "gelo",
		"name": "Host", "stage_index": 0}, t)
	var room_code: String = str(bf._rooms.keys()[0])
	t += 1100
	_send_raw(bf, 1, {"type": "join_room", "code": room_code,
		"mage_id": "gelo", "name": "Ana"}, t)
	_check("código: 5º erro gera espera e nem o código certo entra nela",
		lockout_until == t - 1100 + bf.join_lockout_base_msec
		and int(bf._peers[1]["slot"]) == -1
		and int(bf._peers[1]["join_failures"]) == bf.join_failures_free + 1)
	t = lockout_until + 1100
	_send_raw(bf, 1, {"type": "join_room", "code": room_code,
		"mage_id": "gelo", "name": "Ana"}, t)
	_check("código: após a espera, entrada legítima funciona e zera a trava",
		int(bf._peers[1]["slot"]) >= 0
		and int(bf._peers[1]["join_failures"]) == 0)
	bf.free()
	# --- força bruta por IP (trocar de peer não zera a conta)
	var ip := NetSession.new()
	ip.ip_join_failures_free = 2
	ip.join_failures_free = 100
	_fake_peer(ip, 1, "10.0.2.1", now)
	_send_raw(ip, 1, {"type": "create_room", "mage_id": "gelo",
		"name": "Host", "stage_index": 0}, now)
	var ip_code: String = str(ip._rooms.keys()[0])
	t = now
	for peer_id: int in [2, 3, 4]:
		_fake_peer(ip, peer_id, "10.0.2.9", t)
		t += 1100
		_send_raw(ip, peer_id, {"type": "join_room", "code": "XXXXX",
			"mage_id": "gelo", "name": "X"}, t)
	_fake_peer(ip, 5, "10.0.2.9", t)
	t += 1100
	_send_raw(ip, 5, {"type": "join_room", "code": ip_code,
		"mage_id": "gelo", "name": "X"}, t)
	_fake_peer(ip, 6, "10.0.2.10", t)
	_send_raw(ip, 6, {"type": "join_room", "code": ip_code,
		"mage_id": "gelo", "name": "Y"}, t)
	_check("código: IP bloqueado após erros de vários peers; outro IP entra",
		int(ip._peers[5]["slot"]) == -1 and int(ip._peers[6]["slot"]) >= 0)
	ip.free()
	# --- timeouts e expiração de lobby (relógio injetável)
	var to := NetSession.new()
	var no_room: Dictionary = to._new_peer_entry(null, "", 0)
	_check("timeout: sem sala cai em %d s, antes disso fica"
			% (to.peer_no_room_timeout_msec / 1000),
		to._peer_timeout_reason(no_room, "", 89000) == ""
		and to._peer_timeout_reason(no_room, "", 91000) != "")
	var in_room: Dictionary = to._new_peer_entry(null, "", 0)
	in_room["slot"] = 0
	in_room["last_msg_msec"] = 0
	_check("timeout: lobby ocioso cai; partida tem janela generosa",
		to._peer_timeout_reason(in_room, "lobby", 601000) != ""
		and to._peer_timeout_reason(in_room, "playing", 601000) == ""
		and to._peer_timeout_reason(in_room, "playing", 1801000) != "")
	_fake_peer(to, 1, "10.0.3.1", now)
	_send_raw(to, 1, {"type": "create_room", "mage_id": "gelo",
		"name": "Host", "stage_index": 0}, now)
	var lobby_room: Dictionary = to._rooms[to._rooms.keys()[0]]
	_check("lobby: sala não expira antes de %d min nem em partida"
			% (to.lobby_room_expiry_msec / 60000),
		not to._lobby_room_expired(lobby_room, now + 540000)
		and to._lobby_room_expired(lobby_room, now + 601000))
	lobby_room["state"] = "playing"
	var playing_expired: bool = to._lobby_room_expired(
		lobby_room, now + 3600000)
	lobby_room["state"] = "lobby"
	to._peers[1]["last_msg_msec"] = now + 600000
	to._run_server_maintenance(now + 601000)
	_check("lobby: expiração libera sala/código e desconecta quem estava",
		not playing_expired and to._rooms.is_empty()
		and not to._peers.has(1) and to._server_rooms_expired == 1)
	to.free()
	NetSession.current = previous_current


func _test_server_peer_cap_real() -> void:
	var previous_current: NetSession = NetSession.current
	var server := NetSession.new()
	server.max_peers = 2
	add_child(server)
	var started: bool = server.start_server(18917)
	var clients: Array[WebSocketPeer] = []
	for i: int in 3:
		var client := WebSocketPeer.new()
		client.connect_to_url("ws://127.0.0.1:18917")
		clients.append(client)
	var third_error: bool = false
	for frame: int in 300:
		for client: WebSocketPeer in clients:
			client.poll()
			while client.get_available_packet_count() > 0:
				var parsed: Variant = JSON.parse_string(
					client.get_packet().get_string_from_utf8())
				if typeof(parsed) == TYPE_DICTIONARY \
						and str(parsed.get("type", "")) == "error":
					third_error = true
		if third_error or clients[2].get_ready_state() \
				== WebSocketPeer.STATE_CLOSED:
			break
		await get_tree().process_frame
	_check("teto de conexões: 3º peer recusado com erro legível (máx. 2 no teste)",
		started and server._active_peer_count() == 2 and third_error,
		"ativos=%d erro=%s" % [server._active_peer_count(), third_error])
	for client: WebSocketPeer in clients:
		client.close()
	if server._tcp != null:
		server._tcp.stop()
	remove_child(server)
	server.free()
	NetSession.current = previous_current
	await get_tree().process_frame


func _test_arena_garbage_snapshot() -> void:
	_arena.mode = ForestArena.Mode.CLIENT
	_arena._apply_snapshot({
		"room_state": "playing", "phase": [], "message": {},
		"elapsed": [], "max_height_ratio": {}, "puzzle": [],
		"stage_index": [], "turn": {}, "hud": [], "result": [],
		"players": [{"slot": 99, "occupied": true, "mage_id": [],
			"name": {}, "connected": []}, [], "x"],
		"ghost": {"shape": [], "material": {}, "x": [], "y": {}},
		"pieces": [[], {"id": [], "shape": [], "material": {},
			"x": [], "y": {}, "rot": "abc", "frozen": []}],
		"events": [[], {"seq": [], "kind": []}],
		"roots": [[[]], "x", [1]],
	})
	_check("snapshot adversarial: arena cliente ignora tipos errados",
		not _arena._has_ghost and _arena._replicas.is_empty())
	_arena._hud.update_state({"next_piece": [], "pieces_left": {},
		"lost": [], "lost_limit": "x", "objective": [],
		"stability_ratio": {}, "message": [], "ability_cooldown": {},
		"ability_icon": [], "ability_name": {}, "can_ability": [],
		"ability_color": "vermelho", "show_puzzle": [],
		"net_puzzle": [], "net_status": {}, "can_control": [],
		"result": {"title": [], "body": {}, "show_next": []}})
	_arena._hud._net_puzzle_state = {"kind": "memoria", "title": [],
		"sequence": [[], {}], "progress": [], "deadline": {},
		"done": [], "expired": {}}
	_arena._hud._net_puzzle_open = true
	_arena._hud._refresh_net_puzzle_panel()
	_check("snapshot adversarial: HUD/painel de runas com tipos errados",
		_arena._hud._net_puzzle_panel.visible)
	_arena._hud._net_puzzle_open = false
	_arena.mode = ForestArena.Mode.SOLO
	_arena.restart_match()
