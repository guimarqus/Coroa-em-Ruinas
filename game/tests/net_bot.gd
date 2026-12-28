extends Node
## Bot de teste multiplayer (Fase 2): usa o MESMO cliente do jogo
## (NetSession + arena em modo CLIENT com réplicas) contra um servidor real
## via WebSocket. Cenários: short | match | disconnect | hold | probe.
## Uso: godot --headless --path game res://tests/net_bot.tscn -- \
##   --role=host --scenario=short --url=ws://127.0.0.1:8911 \
##   --code-file=/tmp/codigo.txt --out=/tmp/bot-host.json [--latency-ms=150]

var _role: String = "host"
var _scenario: String = "short"
var _url: String = "ws://127.0.0.1:8911"
var _code: String = ""
var _code_file: String = ""
var _joined_file: String = ""
var _ready_file: String = ""
var _out_path: String = ""
var _probe_action: String = "join"
var _total_drops: int = 10
var _timeout_sec: float = 90.0

var _arena: ForestArena
var _checks: Array[Dictionary] = []
var _rejected: Array[Dictionary] = []
var _room_ready_flag: bool = false
var _failed_message: String = ""
var _finished: bool = false
var _started_msec: int = 0
var _settled: bool = false
var _settle_wait_sec: float = 0.0


func _ready() -> void:
	_started_msec = Time.get_ticks_msec()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--role="):
			_role = arg.trim_prefix("--role=")
		elif arg.begins_with("--scenario="):
			_scenario = arg.trim_prefix("--scenario=")
		elif arg.begins_with("--url="):
			_url = arg.trim_prefix("--url=")
		elif arg.begins_with("--code="):
			_code = arg.trim_prefix("--code=").to_upper()
		elif arg.begins_with("--code-file="):
			_code_file = arg.trim_prefix("--code-file=")
		elif arg.begins_with("--joined-file="):
			_joined_file = arg.trim_prefix("--joined-file=")
		elif arg.begins_with("--ready-file="):
			_ready_file = arg.trim_prefix("--ready-file=")
		elif arg.begins_with("--out="):
			_out_path = arg.trim_prefix("--out=")
		elif arg.begins_with("--probe-action="):
			_probe_action = arg.trim_prefix("--probe-action=")
		elif arg.begins_with("--drops="):
			_total_drops = int(arg.trim_prefix("--drops="))
		elif arg.begins_with("--timeout="):
			_timeout_sec = float(arg.trim_prefix("--timeout="))
	NetSession.current.room_ready.connect(func() -> void: _room_ready_flag = true)
	NetSession.current.connection_failed.connect(
		func(message: String) -> void: _failed_message = message)
	NetSession.current.intent_rejected.connect(
		func(intent: String, reason: String) -> void:
			_rejected.append({"intent": intent, "reason": reason})
			print("[BOT %s] intenção recusada: %s — %s" % [_role, intent, reason]))
	print("[BOT %s] cenário=%s url=%s latência_artificial=%dms" % [
		_role, _scenario, _url, NetSession.current.artificial_latency_ms])
	_run()


func _process(_delta: float) -> void:
	if not _finished and float(Time.get_ticks_msec() - _started_msec) / 1000.0 > _timeout_sec:
		_check("timeout global", false, "%.0fs" % _timeout_sec)
		_finish(false)


func _run() -> void:
	match _scenario:
		"probe":
			await _run_probe()
		"hold":
			await _run_hold()
		"disconnect":
			await _run_disconnect()
		"match":
			await _run_match()
		_:
			await _run_short()


# ------------------------------------------------------------- cenários

func _run_short() -> void:
	if not await _join_room():
		return
	if _role == "guest":
		await _invalid_intents_test()
		_check("espera vez do convidado",
			await _wait_until(func() -> bool: return _is_my_turn() and _has_ghost(), 20.0))
		await _rotate_and_drop(18.0)
		_check("congelar pelo jogador fora da vez", await _freeze_when_allowed())
		_check("reinício do parceiro observado",
			await _wait_until(func() -> bool: return _pieces_count() == 0 and _has_ghost(), 20.0))
		_check("peça após reinício",
			await _wait_until(func() -> bool: return _dropped_total() >= 1, 20.0))
	else:
		_check("segundo jogador entrou",
			await _wait_until(func() -> bool: return _players_connected() >= 2, 20.0))
		await get_tree().create_timer(1.0).timeout  # janela do teste de inválidas
		await _freeze_out_of_rule_test()
		await _rotate_and_drop(-30.0)
		_check("vez passou ao convidado",
			await _wait_until(func() -> bool: return _turn() == 1 and _has_ghost(), 20.0))
		_check("convidado soltou peça",
			await _wait_until(func() -> bool: return _dropped_total() >= 2, 20.0))
		_check("congelar do parceiro observado", await _wait_until(
			func() -> bool: return _frozen_any() or _freeze_cooldown() > 0.0, 10.0))
		NetSession.current.send_intent(ForestArena.Intent.RESTART, 0.0)
		_check("reinício aplicado", await _wait_until(
			func() -> bool: return _pieces_count() == 0 and _has_ghost() and _turn() == 0, 10.0))
		await _drop_at(0.0)
		_check("peça após reinício",
			await _wait_until(func() -> bool: return _dropped_total() >= 1, 10.0))
	await _wait_settled(15.0)
	_finish(_all_checks_ok())


func _run_match() -> void:
	if not await _join_room():
		return
	if _role == "guest":
		await _invalid_intents_test()
	else:
		_check("segundo jogador entrou",
			await _wait_until(func() -> bool: return _players_connected() >= 2, 20.0))
		await get_tree().create_timer(1.0).timeout
		await _freeze_out_of_rule_test()
	var offsets: Array[float] = [-20.0, 15.0, -10.0, 20.0, 0.0, -25.0, 10.0, -15.0, 5.0, 0.0]
	var froze: bool = false
	var guard: int = 0
	while _dropped_total() < _total_drops and guard < 600:
		guard += 1
		if _role == "guest" and not froze and _dropped_total() >= 2 \
				and not _is_my_turn() and _freeze_cooldown() <= 0.0:
			froze = await _freeze_when_allowed()
			_check("congelar pelo jogador fora da vez", froze)
			continue
		if _is_my_turn() and _has_ghost():
			var before: int = _dropped_total()
			await _drop_at(offsets[before % offsets.size()])
			var ok: bool = await _wait_until(
				func() -> bool: return _dropped_total() > before, 10.0)
			if not ok:
				_check("drop confirmado pelo servidor", false, "antes=%d" % before)
				break
		else:
			await get_tree().create_timer(0.1).timeout
	_check("total de peças soltadas", _dropped_total() >= _total_drops,
		"soltadas=%d alvo=%d" % [_dropped_total(), _total_drops])
	await _wait_settled(25.0)
	_finish(_all_checks_ok())


func _run_disconnect() -> void:
	if not await _join_room():
		return
	if _role == "host":
		_check("segundo jogador entrou",
			await _wait_until(func() -> bool: return _players_connected() >= 2, 20.0))
		await _drop_at(-15.0)
		_check("vez do convidado",
			await _wait_until(func() -> bool: return _turn() == 1 and _has_ghost(), 20.0))
		_check("queda do convidado detectada",
			await _wait_until(func() -> bool: return _players_connected() == 1, 20.0))
		_check("vez transferida ao anfitrião", _turn() == 0,
			"turn=%d" % _turn())
		await _drop_at(15.0)
		_check("anfitrião continua jogando sozinho",
			await _wait_until(func() -> bool: return _dropped_total() >= 2 and _has_ghost(), 20.0))
		_check("reconexão do convidado ao slot",
			await _wait_until(func() -> bool: return _players_connected() >= 2, 25.0))
		await _drop_at(0.0)
		_check("vez volta ao convidado reconectado",
			await _wait_until(func() -> bool: return _turn() == 1 and _has_ghost(), 20.0))
		_check("convidado reconectado solta peça",
			await _wait_until(func() -> bool: return _dropped_total() >= 4, 20.0))
	else:
		_check("vez do convidado",
			await _wait_until(func() -> bool: return _is_my_turn() and _has_ghost(), 25.0))
		var code: String = NetSession.current.room_code
		print("[BOT guest] desconectando de propósito (código %s)…" % code)
		NetSession.current.leave_room()
		await get_tree().create_timer(2.5).timeout
		_room_ready_flag = false
		_failed_message = ""
		NetSession.current.connect_client(_url, "join", code)
		_check("reconectou com o mesmo código",
			await _wait_until(func() -> bool: return _room_ready_flag, 15.0))
		_check("voltou ao mesmo slot (Jogador 2)", NetSession.current.my_slot == 1,
			"slot=%d" % NetSession.current.my_slot)
		_check("estado da partida preservado na reconexão",
			await _wait_until(func() -> bool: return _dropped_total() >= 2, 10.0),
			"soltadas=%d" % _dropped_total())
		_check("vez do convidado após reconexão",
			await _wait_until(func() -> bool: return _is_my_turn() and _has_ghost(), 25.0))
		await _drop_at(-5.0)
		_check("drop após reconexão confirmado",
			await _wait_until(func() -> bool: return _dropped_total() >= 4, 10.0))
	await _wait_settled(15.0)
	_finish(_all_checks_ok())


func _run_hold() -> void:
	# Anfitrião p/ screenshot: cria, solta 3 peças sozinho e espera o cliente
	# visual entrar e soltar a 4ª.
	if not await _join_room():
		return
	for offset: float in [-12.0, 14.0, -4.0]:
		_check("drop solo aguardando parceiro",
			await _wait_until(func() -> bool: return _is_my_turn() and _has_ghost(), 15.0))
		var before: int = _dropped_total()
		await _drop_at(offset)
		await _wait_until(func() -> bool: return _dropped_total() > before, 10.0)
	# Espera o fantasma nascer e a vez ficar com o anfitrião (determinístico:
	# o cliente visual só entra depois disso).
	_check("fantasma pronto e vez do anfitrião",
		await _wait_until(func() -> bool: return _is_my_turn() and _has_ghost(), 30.0))
	if not _ready_file.is_empty():
		var ready := FileAccess.open(_ready_file, FileAccess.WRITE)
		ready.store_string("ready")
		ready.close()
	_check("cliente visual entrou",
		await _wait_until(func() -> bool: return _players_connected() >= 2, 60.0))
	# A vez continua do anfitrião (parceiro estava ausente); ele solta mais
	# uma para passar a vez ao cliente visual.
	_check("vez do anfitrião p/ passar ao visual",
		await _wait_until(func() -> bool: return _is_my_turn() and _has_ghost(), 30.0))
	await _drop_at(30.0)
	_check("cliente visual soltou peça",
		await _wait_until(func() -> bool: return _dropped_total() >= 5, 60.0))
	await get_tree().create_timer(4.0).timeout
	_finish(_all_checks_ok())


func _run_probe() -> void:
	# Espera ser recusado (sala cheia / servidor ocupado / código inválido).
	NetSession.current.connect_client(_url, _probe_action, _code)
	var refused: bool = await _wait_until(
		func() -> bool: return not _failed_message.is_empty(), 12.0)
	_check("recusa esperada (%s)" % _probe_action, refused, _failed_message)
	_finish(refused)


# -------------------------------------------------------------- ações

func _join_room() -> bool:
	if _role == "host":
		NetSession.current.connect_client(_url, "create")
	else:
		if _code.is_empty() and not _code_file.is_empty():
			var got_code: bool = await _wait_until(func() -> bool:
				if not FileAccess.file_exists(_code_file):
					return false
				var text: String = FileAccess.get_file_as_string(_code_file).strip_edges()
				if text.is_empty():
					return false
				_code = text
				return true, 30.0)
			_check("código da sala recebido", got_code, _code)
			if not got_code:
				_finish(false)
				return false
		NetSession.current.connect_client(_url, "join", _code)
	var ok: bool = await _wait_until(
		func() -> bool: return _room_ready_flag or not _failed_message.is_empty(), 15.0)
	ok = ok and _room_ready_flag
	_check("entrou na sala", ok, "código=%s slot=%d erro=%s" % [
		NetSession.current.room_code, NetSession.current.my_slot, _failed_message])
	if not ok:
		_finish(false)
		return false
	if _role == "host" and not _code_file.is_empty():
		var file := FileAccess.open(_code_file, FileAccess.WRITE)
		file.store_string(NetSession.current.room_code)
		file.close()
	if not _joined_file.is_empty():
		var joined := FileAccess.open(_joined_file, FileAccess.WRITE)
		joined.store_string("joined")
		joined.close()
	_arena = ForestArena.new()
	add_child(_arena)
	await _wait_until(func() -> bool: return not NetSession.current.last_snapshot.is_empty(), 10.0)
	return true


func _invalid_intents_test() -> void:
	# Fora de turno (vez do anfitrião) + tentativa de ditar estado.
	var ghost_before: Dictionary = _snap().get("ghost", {})
	var rejected_before: int = _rejected.size()
	NetSession.current.send_intent(ForestArena.Intent.DROP, 0.0)
	NetSession.current.send_intent(ForestArena.Intent.MOVE_TO, 200.0)
	NetSession.current.send_raw_for_test({"type": "set_state",
		"pieces": [{"id": 99, "x": 640.0, "y": 100.0}]})
	var got: bool = await _wait_until(
		func() -> bool: return _rejected.size() >= rejected_before + 3, 8.0)
	_check("intenções fora de turno/trapaça recusadas", got,
		"recusadas=%d" % (_rejected.size() - rejected_before))
	var ghost_after: Dictionary = _snap().get("ghost", {})
	if not ghost_before.is_empty() and not ghost_after.is_empty():
		_check("fantasma não se moveu com intenção inválida",
			absf(float(ghost_after["x"]) - float(ghost_before["x"])) < 2.0,
			"x antes=%.1f depois=%.1f" % [float(ghost_before["x"]), float(ghost_after["x"])])
	_check("nenhuma peça criada por trapaça", _pieces_count() == 0,
		"peças=%d" % _pieces_count())


func _freeze_out_of_rule_test() -> void:
	# Jogador da vez não congela quando os dois estão conectados.
	var rejected_before: int = _rejected.size()
	NetSession.current.send_intent(ForestArena.Intent.FREEZE, 0.0)
	var got: bool = await _wait_until(
		func() -> bool: return _rejected.size() > rejected_before, 8.0)
	_check("congelar do jogador da vez recusado", got)


func _rotate_and_drop(offset: float) -> void:
	NetSession.current.send_intent(ForestArena.Intent.ROTATE, 1.0)
	var rotated: bool = await _wait_until(func() -> bool:
		var ghost: Dictionary = _snap().get("ghost", {})
		return not ghost.is_empty() and absf(float(ghost["rot"])) > 0.1, 8.0)
	_check("rotação replicada no fantasma", rotated)
	NetSession.current.send_intent(ForestArena.Intent.ROTATE, -1.0)
	await get_tree().create_timer(0.2).timeout
	await _drop_at(offset)


func _drop_at(offset: float) -> void:
	var center: float = float(_snap().get("center_x", 640.0))
	NetSession.current.send_intent(ForestArena.Intent.MOVE_TO, center + offset)
	await get_tree().create_timer(0.15).timeout
	NetSession.current.send_intent(ForestArena.Intent.DROP, 0.0)


func _freeze_when_allowed() -> bool:
	for attempt: int in 2:
		NetSession.current.send_intent(ForestArena.Intent.FREEZE, 0.0)
		var ok: bool = await _wait_until(
			func() -> bool: return _frozen_any() or _freeze_cooldown() > 0.0, 3.0)
		if ok:
			return true
		await get_tree().create_timer(0.5).timeout
	return false


# -------------------------------------------------------------- estado

func _snap() -> Dictionary:
	return NetSession.current.last_snapshot


func _turn() -> int:
	return int(_snap().get("turn", -1))


func _is_my_turn() -> bool:
	return _turn() == NetSession.current.my_slot


func _has_ghost() -> bool:
	return not (_snap().get("ghost", {}) as Dictionary).is_empty()


func _pieces_count() -> int:
	return (_snap().get("pieces", []) as Array).size()


func _dropped_total() -> int:
	return _pieces_count() + int(_snap().get("lost", 0))


func _players_connected() -> int:
	var count: int = 0
	for player: Dictionary in _snap().get("players", []):
		if bool(player.get("connected", false)):
			count += 1
	return count


func _frozen_any() -> bool:
	for piece: Dictionary in _snap().get("pieces", []):
		if bool(piece.get("frozen", false)):
			return true
	return false


func _freeze_cooldown() -> float:
	return float(_snap().get("freeze_cooldown", 0.0))


func _max_piece_speed() -> float:
	var result: float = 0.0
	for piece: Dictionary in _snap().get("pieces", []):
		if bool(piece.get("frozen", false)):
			continue
		result = maxf(result, Vector2(float(piece["vx"]), float(piece["vy"])).length())
	return result


func _wait_settled(max_sec: float) -> void:
	var started: int = Time.get_ticks_msec()
	var stable_since: int = 0
	while float(Time.get_ticks_msec() - started) / 1000.0 < max_sec:
		if _pieces_count() > 0 and _max_piece_speed() < 35.0:
			if stable_since == 0:
				stable_since = Time.get_ticks_msec()
			elif Time.get_ticks_msec() - stable_since >= 800:
				_settled = true
				break
		else:
			stable_since = 0
		await get_tree().process_frame
	_settle_wait_sec = float(Time.get_ticks_msec() - started) / 1000.0
	# Dá tempo p/ a interpolação das réplicas alcançar o snapshot final.
	await get_tree().create_timer(0.6).timeout
	print("[BOT %s] assentamento: settled=%s espera=%.1fs vel_max=%.1f" % [
		_role, str(_settled), _settle_wait_sec, _max_piece_speed()])


func _wait_until(cond: Callable, timeout_sec: float) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < timeout_sec:
		if bool(cond.call()):
			return true
		await get_tree().process_frame
	return bool(cond.call())


func _check(name: String, ok: bool, detail: String = "") -> void:
	_checks.append({"name": name, "ok": ok, "detail": detail})
	print("[BOT %s] %s %s %s" % [_role, "PASS" if ok else "FAIL", name, detail])


func _all_checks_ok() -> bool:
	for check: Dictionary in _checks:
		if not bool(check["ok"]):
			return false
	return true


func _finish(success: bool) -> void:
	if _finished:
		return
	_finished = true
	var snapshot_pieces: Dictionary = {}
	for piece: Dictionary in _snap().get("pieces", []):
		snapshot_pieces[str(int(piece["id"]))] = [
			float(piece["x"]), float(piece["y"]), rad_to_deg(float(piece["rot"]))]
	var result: Dictionary = {
		"role": _role, "scenario": _scenario, "success": success,
		"code": NetSession.current.room_code, "slot": NetSession.current.my_slot,
		"checks": _checks, "rejected": _rejected,
		"stats": NetSession.current.client_stats(),
		"replicas": _arena.replica_positions() if _arena != null else {},
		"snapshot_pieces": snapshot_pieces,
		"dropped_total": _dropped_total(), "lost": int(_snap().get("lost", 0)),
		"phase": int(_snap().get("phase", -1)),
		"settled": _settled, "settle_wait_sec": _settle_wait_sec,
		"max_piece_speed": _max_piece_speed(),
		"duration_sec": float(Time.get_ticks_msec() - _started_msec) / 1000.0,
	}
	if not _out_path.is_empty():
		var file := FileAccess.open(_out_path, FileAccess.WRITE)
		file.store_string(JSON.stringify(result, "\t"))
		file.close()
	print("[BOT %s] FIM sucesso=%s duração=%.1fs" % [_role, str(success), result["duration_sec"]])
	NetSession.current.leave_room()
	await get_tree().create_timer(0.35).timeout
	get_tree().quit(0 if success else 1)
