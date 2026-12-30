extends Node
## Bot de teste multiplayer: usa o MESMO cliente do jogo (NetSession +
## arena em modo CLIENT com réplicas) contra um servidor real via
## WebSocket. Cenários: short | match | disconnect | hold | probe |
## party (1–4 jogadores) | quad (4 magos/fase 3/puzzle/desconexão) |
## quad_win (vitória + puzzle entre fases + próxima fase) | quick |
## adversarial (tipos errados/flood recusados sem derrubar o servidor).
## Uso: godot --headless --path game res://tests/net_bot.tscn -- \
##   --role=host|guest|p1..p4|probe --scenario=quad \
##   --url=ws://127.0.0.1:8911 --code-file=/tmp/codigo.txt \
##   --name=Ana --mage=fogo --stage=0 --players=4 --out=/tmp/bot.json

var _role: String = "host"
var _scenario: String = "short"
var _url: String = "ws://127.0.0.1:8911"
var _code: String = ""
var _code_file: String = ""
var _joined_file: String = ""
var _ready_file: String = ""
var _out_path: String = ""
var _probe_action: String = "join"
var _probe_expect: String = "refused"
var _player_name: String = ""
var _mage_id: String = "gelo"
var _lobby_mage_id: String = ""
var _stage_index: int = 0
var _players_expected: int = 2
var _drops_per_player: int = 2
var _total_drops: int = 10
var _timeout_sec: float = 120.0

var _arena: ForestArena
var _checks: Array[Dictionary] = []
var _rejected: Array[Dictionary] = []
var _room_ready_flag: bool = false
var _failed_message: String = ""
var _finished: bool = false
var _started_msec: int = 0
var _settled: bool = false
var _settle_wait_sec: float = 0.0
var _turn_order: Array[int] = []
var _last_turn_seen: int = -1
var _events_seen: Array[Dictionary] = []
var _last_event_seq: int = 0
var _puzzle_presses: int = 0
var _max_height_ratio: float = 0.0
var _wind_max_abs: float = 0.0
var _my_drops: int = 0
## Maior distância réplica×snapshot observada DURANTE o movimento.
## É atraso de interpolação (snapshot ~20 Hz + suavização exponencial
## da réplica), não dessincronização: o critério de aprovação é a
## divergência entre réplicas após o assentamento (ver orquestrador).
var _max_replica_lag_px: float = 0.0
## Réplicas capturadas num assentamento confirmado com muitas peças
## (ex.: torre da vitória, antes de avançar de fase e ela sumir).
var _settled_capture: Dictionary = {}
var _capture_locked: bool = false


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
		elif arg.begins_with("--probe-expect="):
			_probe_expect = arg.trim_prefix("--probe-expect=")
		elif arg.begins_with("--name="):
			_player_name = arg.trim_prefix("--name=")
		elif arg.begins_with("--mage="):
			_mage_id = arg.trim_prefix("--mage=")
		elif arg.begins_with("--lobby-mage="):
			_lobby_mage_id = arg.trim_prefix("--lobby-mage=")
		elif arg.begins_with("--stage="):
			_stage_index = int(arg.trim_prefix("--stage="))
		elif arg.begins_with("--players="):
			_players_expected = int(arg.trim_prefix("--players="))
		elif arg.begins_with("--drops-per-player="):
			_drops_per_player = int(arg.trim_prefix("--drops-per-player="))
		elif arg.begins_with("--drops="):
			_total_drops = int(arg.trim_prefix("--drops="))
		elif arg.begins_with("--timeout="):
			_timeout_sec = float(arg.trim_prefix("--timeout="))
	if _player_name.is_empty():
		_player_name = {"host": "Host", "guest": "Guest"}.get(_role, _role.to_upper())
	NetSession.current.room_ready.connect(func() -> void: _room_ready_flag = true)
	NetSession.current.connection_failed.connect(
		func(message: String) -> void: _failed_message = message)
	NetSession.current.intent_rejected.connect(
		func(intent: String, reason: String) -> void:
			_rejected.append({"intent": intent, "reason": reason})
			print("[BOT %s] intenção recusada: %s — %s" % [_role, intent, reason]))
	NetSession.current.snapshot_received.connect(_observe_snapshot)
	print("[BOT %s] cenário=%s nome=%s mago=%s url=%s latência_artificial=%dms" % [
		_role, _scenario, _player_name, _mage_id, _url,
		NetSession.current.artificial_latency_ms])
	_run()


func _process(_delta: float) -> void:
	if not _finished and float(Time.get_ticks_msec() - _started_msec) / 1000.0 > _timeout_sec:
		_check("timeout global", false, "%.0fs" % _timeout_sec)
		_finish(false)
	if _arena != null and not _finished:
		_max_replica_lag_px = maxf(_max_replica_lag_px, _replica_lag_px())


## Distância máxima entre as réplicas locais e as posições do último
## snapshot autoritativo (0 quando assentado e convergido).
func _replica_lag_px() -> float:
	if _arena == null:
		return 0.0
	var replicas: Dictionary = _arena.replica_positions()
	var lag: float = 0.0
	for piece: Dictionary in _snap().get("pieces", []):
		var replica: Array = replicas.get(str(int(piece["id"])), [])
		if replica.size() >= 2:
			lag = maxf(lag, Vector2(float(replica[0]) - float(piece["x"]),
				float(replica[1]) - float(piece["y"])).length())
	return lag


func _observe_snapshot(snapshot: Dictionary) -> void:
	if str(snapshot.get("room_state", "")) == "playing":
		var turn: int = int(snapshot.get("turn", -1))
		if turn >= 0 and turn != _last_turn_seen \
				and not (snapshot.get("ghost", {}) as Dictionary).is_empty():
			_last_turn_seen = turn
			if _turn_order.is_empty() or _turn_order[-1] != turn:
				_turn_order.append(turn)
	_max_height_ratio = maxf(_max_height_ratio,
		float(snapshot.get("max_height_ratio", 0.0)))
	_wind_max_abs = maxf(_wind_max_abs,
		absf(float(snapshot.get("wind_accel", 0.0))))
	for event: Dictionary in snapshot.get("events", []):
		var seq: int = int(event.get("seq", 0))
		if seq > _last_event_seq:
			_last_event_seq = seq
			_events_seen.append(event)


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
		"party", "quick":
			await _run_party()
		"quad":
			await _run_quad()
		"quad_win":
			await _run_quad_win()
		"lobby_wait":
			await _run_lobby_wait()
		"adversarial":
			await _run_adversarial()
		_:
			await _run_short()


# ------------------------------------------------------------- cenários 2P

func _run_short() -> void:
	if not await _join_room():
		return
	if _role == "guest":
		await _invalid_intents_test()
		_check("espera vez do convidado",
			await _wait_until(func() -> bool: return _is_my_turn() and _has_ghost(), 20.0))
		await _rotate_and_drop(18.0)
		_check("congelar pelo jogador fora da vez", await _freeze_when_allowed())
		# dropped_total volta a 0 no reinício e o anfitrião solta em
		# seguida: exigir peças==0 é corrida de observação; <=1 prova
		# o reinício (antes eram 2) sem depender do instante do snapshot.
		_check("reinício do parceiro observado",
			await _wait_until(func() -> bool: return _dropped_total() <= 1 and _has_ghost(), 20.0))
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
			func() -> bool: return _frozen_any() or _cooldown_of(1) > 0.0, 10.0))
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
	# Plano estável por desenho (P1-4): centro e lados alternados
	# (base larga, pilhas baixas, pilar girado p/ horizontal) em vez
	# de empilhar 10 peças quase no centro — o roteiro antigo perdia
	# 2–5 peças e às vezes encerrava a partida antes da 10ª. Plano
	# validado em experimento solo com jitter: 10/10 peças, 0
	# perdidas, sem vitória antecipada (altura < runa na maioria).
	var plan: Array = [[0.0, 0], [-170.0, 0], [170.0, 0], [0.0, 0],
		[-170.0, 0], [170.0, 6], [0.0, 0], [170.0, 0], [-170.0, 0],
		[0.0, 0]]
	var froze: bool = false
	var guard: int = 0
	while _dropped_total() < _total_drops and guard < 600:
		guard += 1
		if _role == "guest" and not froze and _dropped_total() >= 2 \
				and not _is_my_turn() and _cooldown_of(NetSession.current.my_slot) <= 0.0:
			froze = await _freeze_when_allowed()
			_check("congelar pelo jogador fora da vez", froze)
			continue
		if _is_my_turn() and _has_ghost():
			var before: int = _dropped_total()
			var step: Array = plan[before % plan.size()]
			await _drop_at(float(step[0]), true, int(step[1]))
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
		NetSession.current.connect_client(_url, "join", code,
			_player_name, _mage_id, _stage_index)
		_check("reconectou com o mesmo código e nome",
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
	# Anfitrião p/ screenshot: cria, começa sozinho, solta 3 peças e espera
	# o cliente visual entrar (partida em andamento) e soltar a 4ª/5ª.
	_players_expected = 1
	if not await _join_room():
		return
	for offset: float in [-12.0, 14.0, -4.0]:
		_check("drop solo aguardando parceiro",
			await _wait_until(func() -> bool: return _is_my_turn() and _has_ghost(), 15.0))
		var before: int = _dropped_total()
		await _drop_at(offset)
		await _wait_until(func() -> bool: return _dropped_total() > before, 10.0)
	_check("fantasma pronto e vez do anfitrião",
		await _wait_until(func() -> bool: return _is_my_turn() and _has_ghost(), 30.0))
	if not _ready_file.is_empty():
		var ready := FileAccess.open(_ready_file, FileAccess.WRITE)
		ready.store_string("ready")
		ready.close()
	_check("cliente visual entrou",
		await _wait_until(func() -> bool: return _players_connected() >= 2, 60.0))
	_check("vez do anfitrião p/ passar ao visual",
		await _wait_until(func() -> bool: return _is_my_turn() and _has_ghost(), 30.0))
	await _drop_at(30.0)
	_check("cliente visual soltou peça",
		await _wait_until(func() -> bool: return _dropped_total() >= 5, 60.0))
	await get_tree().create_timer(4.0).timeout
	_finish(_all_checks_ok())


func _run_probe() -> void:
	# Espera ser recusado (sala cheia/código inválido) ou entrar (quick).
	NetSession.current.connect_client(_url, _probe_action, _code,
		_player_name, _mage_id, _stage_index)
	if _probe_expect == "joined":
		var joined: bool = await _wait_until(
			func() -> bool: return _room_ready_flag, 12.0)
		_check("entrada esperada (%s)" % _probe_action, joined,
			"código=%s slot=%d" % [NetSession.current.room_code,
				NetSession.current.my_slot])
		_finish(joined)
	else:
		var refused: bool = await _wait_until(
			func() -> bool: return not _failed_message.is_empty(), 12.0)
		_check("recusa esperada (%s)" % _probe_action, refused, _failed_message)
		_finish(refused)


# ------------------------------------------------- party/quick (1–4 jog.)

func _run_party() -> void:
	if not await _join_room():
		return
	_check("sala com %d jogador(es) ocupando slots" % _players_expected,
		_players_occupied() == _players_expected,
		"ocupados=%d conectados=%d" % [_players_occupied(), _players_connected()])
	_check("fase da sala é a escolhida pelo anfitrião",
		int(_snap().get("stage_index", -1)) == _stage_index,
		"stage=%d" % int(_snap().get("stage_index", -1)))
	var target_total: int = _players_expected * _drops_per_player
	var guard: int = 0
	while _my_drops < _drops_per_player and guard < 900:
		guard += 1
		if _phase() != ForestArena.Phase.PLAYING:
			break
		if _is_my_turn() and _has_ghost():
			await _assisted_drop()
		else:
			await get_tree().create_timer(0.1).timeout
	# Espera os parceiros terminarem suas peças (a habilidade do Fogo de
	# um parceiro rápido pode detonar uma peça e baixar o total, por
	# isso a rotação observada também conta como evidência).
	await _wait_until(func() -> bool:
		return _dropped_total() >= target_total or _turn_order.size() > target_total, 20.0)
	_check("cada jogador soltou suas peças em rotação",
		_my_drops >= _drops_per_player
		and (_dropped_total() >= target_total - 1
			or _turn_order.size() > target_total),
		"meus=%d total=%d alvo=%d turnos=%d" % [_my_drops, _dropped_total(),
			target_total, _turn_order.size()])
	if _players_expected >= 3:
		var expected_order: Array[int] = []
		for i: int in _players_expected:
			expected_order.append(i)
		_check("ordem de turnos observada começa em rotação",
			_turn_order.size() >= _players_expected
			and _turn_order.slice(0, _players_expected) == expected_order,
			"ordem=%s" % str(_turn_order))
	# Habilidade própria fora da vez (se houver parceiros) ou sozinho.
	# Ordem determinística entre parceiros (P1-4): Arcano primeiro
	# (janela curta pós-drop), Gelo/Natureza depois, Fogo por último
	# (a explosão destrói a peça mais alta e pode encerrar a partida
	# antes de os parceiros conjurarem — foi a falha do party-3).
	if _phase() == ForestArena.Phase.PLAYING and _pieces_count() > 0:
		await _wait_ability_priority(35.0)
		var cast_ok: bool = await _cast_own_ability_when_allowed(25.0)
		_check("habilidade do próprio mago em rede (%s)" % _mage_id, cast_ok)
	# Barreira de término: ninguém encerra enquanto um parceiro ainda
	# tem ação do roteiro pendente (conjurar pode soltar peça p/ passar
	# a vez). Sem isso a divergência assentada compara instantes
	# diferentes (P1-4: 1,70 px na entrada rápida, 2,90 px no quad).
	if _phase() == ForestArena.Phase.PLAYING:
		await _wait_until(func() -> bool:
			return _cast_mages_seen() >= _players_expected \
				or _phase() != ForestArena.Phase.PLAYING, 30.0)
	await _wait_settled(25.0)
	_finish(_all_checks_ok())


# ------------------------------------------------------------- quad (4P)

func _run_quad() -> void:
	# Lobby: 4 magos distintos (p4 troca no lobby), anfitrião troca a
	# fase p/ Vento na Copa (índice 2), convidado não pode trocar.
	if not await _enter_lobby():
		return
	_check("lobby com 4 jogadores", await _wait_until(
		func() -> bool: return _players_occupied() == 4, 25.0),
		"ocupados=%d" % _players_occupied())
	if not _lobby_mage_id.is_empty():
		NetSession.current.send_set_mage(_lobby_mage_id)
		_mage_id = _lobby_mage_id
	_check("4 magos distintos no lobby", await _wait_until(
		func() -> bool: return _distinct_mages() == 4, 15.0),
		"magos=%s" % str(_player_mages()))
	_check("nomes dos jogadores no lobby", _player_names().size() == 4,
		str(_player_names()))
	if _role == "p1":
		NetSession.current.send_intent(ForestArena.Intent.SET_STAGE, 2.0)
	elif _role == "p2":
		await _wait_until(func() -> bool:
			return int(_snap().get("stage_index", -1)) == 2, 15.0)
		var rejected_before: int = _rejected.size()
		NetSession.current.send_intent(ForestArena.Intent.SET_STAGE, 0.0)
		_check("convidado não troca a fase da sala", await _wait_until(
			func() -> bool: return _rejected.size() > rejected_before, 8.0))
	_check("anfitrião escolheu a fase 3 (vento)", await _wait_until(
		func() -> bool: return int(_snap().get("stage_index", -1)) == 2, 15.0))
	if _role == "p1":
		await get_tree().create_timer(1.5).timeout  # janela do teste do p2
		NetSession.current.send_intent(ForestArena.Intent.START_MATCH, 0.0)
	if not await _enter_arena():
		return
	_check("partida na fase 3 com 4 jogadores",
		int(_snap().get("stage_index", -1)) == 2 and _players_connected() == 4)
	# Intenções inválidas: p2 fora de turno + trapaça + mago errado;
	# p1 habilidade na própria vez.
	if _role == "p2":
		await _invalid_intents_test()
		var rejected_before: int = _rejected.size()
		NetSession.current.send_ability("fogo")  # p2 é Gelo
		_check("habilidade de outro mago recusada", await _wait_until(
			func() -> bool: return _rejected.size() > rejected_before, 8.0))
	elif _role == "p1":
		await get_tree().create_timer(1.0).timeout
		await _ability_on_turn_rejected_test()
	# Empilhamento assistido em rotação até abrir o puzzle coletivo.
	var guard: int = 0
	while not bool(_puzzle().get("active", false)) \
			and not bool(_puzzle().get("done", false)) and guard < 1200:
		guard += 1
		if _phase() != ForestArena.Phase.PLAYING:
			break
		if _is_my_turn() and _has_ghost():
			await _assisted_drop()
		else:
			await get_tree().create_timer(0.1).timeout
	_check("puzzle coletivo abriu no marco de 40%",
		bool(_puzzle().get("active", false)) or bool(_puzzle().get("done", false)),
		"altura_max=%.0f%% soltadas=%d" % [_max_height_ratio * 100.0, _dropped_total()])
	# Erro coletivo zera o progresso (p1 erra de propósito uma vez).
	if _role == "p1" and bool(_puzzle().get("active", false)):
		var sequence: Array = _puzzle().get("sequence", [])
		if not sequence.is_empty():
			var wrong: String = "lua" if str(sequence[0]) != "lua" else "estrela"
			NetSession.current.send_puzzle_rune(wrong)
			_puzzle_presses += 1
	var attempts_ok: bool = await _wait_until(func() -> bool:
		return int(_puzzle().get("attempts", 1)) >= 2 or bool(_puzzle().get("done", false)), 10.0)
	_check("erro no puzzle coletivo conta tentativa", attempts_ok)
	# Sequência coletiva: cada jogador toca uma runa (slot = progresso).
	guard = 0
	while not bool(_puzzle().get("done", false)) and guard < 600:
		guard += 1
		var puzzle: Dictionary = _puzzle()
		if not bool(puzzle.get("active", false)):
			break
		var progress: int = int(puzzle.get("progress", 0))
		var sequence: Array = puzzle.get("sequence", [])
		if progress < sequence.size() \
				and NetSession.current.my_slot == progress % 4:
			NetSession.current.send_puzzle_rune(str(sequence[progress]))
			_puzzle_presses += 1
			await _wait_until(func() -> bool:
				return int(_puzzle().get("progress", 0)) > progress or bool(_puzzle().get("done", false)), 8.0)
		else:
			await get_tree().create_timer(0.1).timeout
	_check("puzzle coletivo resolvido pela equipe",
		bool(_puzzle().get("done", false)),
		"meus toques=%d bônus=%d" % [_puzzle_presses,
			int(_snap().get("puzzle_bonus", 0))])
	_check("recompensa coletiva de 300 pts no snapshot",
		int(_snap().get("puzzle_bonus", 0)) == 300)
	# Habilidades dos 4 magos em rede, nesta ordem: Arcano (precisa de
	# drop fresco), Gelo, Natureza, Fogo (destrutiva por último).
	var drops_at_puzzle: int = _dropped_total()
	guard = 0
	while _dropped_total() <= drops_at_puzzle and guard < 300:
		guard += 1
		if _phase() != ForestArena.Phase.PLAYING:
			break
		if _is_my_turn() and _has_ghost():
			await _assisted_drop()
		else:
			await get_tree().create_timer(0.1).timeout
	_check("drop fresco pós-puzzle p/ o Arcano",
		_dropped_total() > drops_at_puzzle,
		"soltadas=%d" % _dropped_total())
	await _cast_step("arcano", 3)
	await _cast_step("gelo", 1)
	_check("congelar replicado (peça congelada)", await _wait_until(
		func() -> bool: return _frozen_any(), 8.0))
	await _cast_step("natureza", 2)
	_check("raízes replicadas (peças ligadas)", await _wait_until(
		func() -> bool: return _rooted_count() >= 2, 8.0))
	await _cast_step("fogo", 0)
	_check("explosão replicada (evento + cooldown do Fogo)",
		_cast_mages_seen() >= 4 and _cooldown_of(0) > 0.0)
	_check("eventos das 4 magias recebidos", _cast_mages_seen() == 4,
		str(_cast_mages_seen()))
	_check("vento da fase 3 sincronizado (aceleração varia)",
		_wind_max_abs > 8.0, "vento_max=%.1f px/s²" % _wind_max_abs)
	# Desconexão/reconexão de 1 dos 4 (p4/Arcano).
	await _quad_disconnect_step()
	_check("rotação de turnos entre 4 observada",
		_turn_order.size() >= 4 and _turn_order.slice(0, 4) == [0, 1, 2, 3],
		"ordem=%s" % str(_turn_order))
	await _wait_settled(30.0)
	_check("progresso mensurável na fase 3 (altura/puzzle/habilidades)",
		_max_height_ratio >= 0.4 and bool(_puzzle().get("done", false)),
		"altura_max=%.0f%% fase=%d" % [_max_height_ratio * 100.0, _phase()])
	_finish(_all_checks_ok())


func _cast_step(mage_id: String, slot: int) -> void:
	if NetSession.current.my_slot == slot:
		var ok: bool = await _cast_own_ability_when_allowed(30.0)
		_check("habilidade %s conjurada em rede" % mage_id, ok)
	else:
		_check("habilidade %s observada (cooldown individual)" % mage_id,
			await _wait_until(func() -> bool: return _cooldown_of(slot) > 0.0, 35.0),
			"cooldown=%.1f" % _cooldown_of(slot))


func _quad_disconnect_step() -> void:
	var drops_before: int = _dropped_total()
	if _role == "p4":
		var code: String = NetSession.current.room_code
		print("[BOT p4] desconectando de propósito (código %s)…" % code)
		NetSession.current.leave_room()
		# Janela longa o bastante p/ os 3 parceiros soltarem com
		# espera de assentamento (cada ciclo leva segundos): com 7 s
		# eu reconectava no meio da rotação, dois parceiros encerravam
		# e o terceiro ficava esperando um conectado que já saiu.
		await get_tree().create_timer(25.0).timeout
		_room_ready_flag = false
		_failed_message = ""
		NetSession.current.connect_client(_url, "join", code,
			_player_name, _mage_id, _stage_index)
		_check("reconectou com mesmo código e nome",
			await _wait_until(func() -> bool: return _room_ready_flag, 15.0))
		_check("voltou ao slot 4 com o mesmo mago (Arcano)",
			NetSession.current.my_slot == 3
			and NetSession.current.my_mage_id == "arcano",
			"slot=%d mago=%s" % [NetSession.current.my_slot,
				NetSession.current.my_mage_id])
		var preserved: bool = await _wait_until(func() -> bool:
			return _players_connected() == 4 and _dropped_total() >= drops_before + 3, 45.0)
		_check("partida preservada na reconexão", preserved,
			"soltadas=%d" % _dropped_total())
		# Captura assentada sincronizada com os demais (P1-4): depois
		# daqui os parceiros encerram, a vez transfere p/ mim e minha
		# peça cai solo — comparar réplicas depois disso mistura
		# instantes. Trava a captura neste estado comum.
		await _wait_settled(20.0)
		_capture_locked = true
		# Solta quando a vez voltar (rotação inclui o reconectado).
		var guard: int
		var dropped_after_reconnect: bool = false
		guard = 0  # (recontagem do laço abaixo)
		while not dropped_after_reconnect and guard < 900:
			guard += 1
			if _phase() != ForestArena.Phase.PLAYING:
				break
			if _is_my_turn() and _has_ghost():
				var before: int = _dropped_total()
				await _assisted_drop()
				dropped_after_reconnect = _dropped_total() > before
			else:
				await get_tree().create_timer(0.1).timeout
		_check("reconectado volta à rotação e solta peça",
			dropped_after_reconnect or _phase() != ForestArena.Phase.PLAYING)
		return
	# Demais: veem a queda, a vez pula o p4 e cada um solta uma peça.
	_check("queda do Jogador 4 detectada", await _wait_until(
		func() -> bool: return _players_connected() == 3, 20.0))
	var my_drops_before: int = _my_drops
	var guard: int = 0
	while _my_drops <= my_drops_before and guard < 900:
		guard += 1
		if _phase() != ForestArena.Phase.PLAYING:
			break
		if _is_my_turn() and _has_ghost():
			await _assisted_drop()
		else:
			await get_tree().create_timer(0.1).timeout
	_check("rotação pula o desconectado (soltei sem ele)",
		_my_drops > my_drops_before or _phase() != ForestArena.Phase.PLAYING,
		"vez=%d conectados=%d" % [_turn(), _players_connected()])
	# Reconectado pode já ter soltado e parceiros encerrado quando eu
	# chego aqui: a 4ª peça pós-queda também prova a reconexão.
	_check("Jogador 4 reconectou ao slot", await _wait_until(
		func() -> bool: return _players_connected() == 4 \
			or _dropped_total() >= drops_before + 4, 60.0))
	# Sem barreira esperando a peça do reconectado: a vez pode estar
	# com quem espera e a rotação só avança soltando (deadlock). Em
	# vez disso, captura assentada neste estado comum e trava (idem
	# p4): é essa captura sincronizada que mede a divergência.
	await _wait_settled(20.0)
	_capture_locked = true


func _run_quad_win() -> void:
	if not await _join_room():
		return
	_check("sala de 4 na fase 1", _players_connected() == 4
		and int(_snap().get("stage_index", -1)) == 0)
	# Construção estável por desenho (P1-4): a fila da fase 1 empilhada
	# alinhada no centro — tábua, bloco, bloco, tábua, L de base larga
	# (150 px) — passa ~89 px acima da runa já na 5ª peça, com centro de
	# massa dentro do apoio em todas as camadas. Cada soltura espera o
	# assentamento (ver _assisted_drop) e, ao alcançar a runa, a equipe
	# PARA de soltar e espera a estabilidade de 3 s contar: o roteiro
	# antigo continuava soltando pilar/triângulo sobre a torre pronta,
	# derrubava 4 peças e perdia. Se a altura cair abaixo da runa sem
	# vitória, o empilhamento recomeça de onde parou.
	var guard: int = 0
	while _phase() == ForestArena.Phase.PLAYING and guard < 2400:
		guard += 1
		if float(_snap().get("height_ratio", 0.0)) >= 1.0:
			await _wait_until(func() -> bool:
				return _phase() != ForestArena.Phase.PLAYING \
					or float(_snap().get("height_ratio", 0.0)) < 0.98, 25.0)
		elif _is_my_turn() and _has_ghost():
			await _assisted_drop(true)
		else:
			await get_tree().create_timer(0.1).timeout
	_check("cada jogador soltou ao menos uma peça na vitória",
		_my_drops >= 1, "meus=%d" % _my_drops)
	_check("vitória coletiva na fase 1",
		_phase() == ForestArena.Phase.WON,
		"fase=%d altura_max=%.0f%% soltadas=%d perdidas=%d" % [
			_phase(), _max_height_ratio * 100.0, _dropped_total(),
			int(_snap().get("lost", 0))])
	if _phase() != ForestArena.Phase.WON:
		await _wait_settled(10.0)
		_finish(false)
		return
	await _wait_settled(15.0)  # captura réplicas da torre da vitória
	var result: Dictionary = _snap().get("result", {})
	_check("resultado/pontuação compartilhados",
		int(_snap().get("score_total", 0)) > 0
		and not str(result.get("title", "")).is_empty(),
		"pontos=%d título=%s" % [int(_snap().get("score_total", 0)),
			str(result.get("title", ""))])
	# Puzzle entre fases cooperativo: sequência da definição da fase
	# (o bot lê o mesmo Resource do jogo; jogadores usam a pista).
	var definition: PuzzleDefinition = load(
		StageCatalog.get_stage(0).between_puzzle_path)
	_check("puzzle entre fases disponível p/ a sala",
		bool(_puzzle().get("active", false))
		and str(_puzzle().get("kind", "")) == "ordem")
	# Snapshot é estado, não evento: o anfitrião pode avançar de fase
	# antes de o cliente com +150 ms observar puzzle.done (o snapshot
	# da nova fase o substitui). O bônus pendente de 500 só existe se
	# o puzzle foi resolvido, então ele também prova a resolução —
	# sem depender de sleep do anfitrião (P1-4).
	guard = 0
	while not _between_puzzle_solved() and guard < 600:
		guard += 1
		var progress: int = int(_puzzle().get("progress", 0))
		if bool(_puzzle().get("active", false)) \
				and progress < definition.sequence.size() \
				and NetSession.current.my_slot == progress % 4:
			NetSession.current.send_puzzle_rune(definition.sequence[progress])
			_puzzle_presses += 1
			await _wait_until(func() -> bool:
				return int(_puzzle().get("progress", 0)) > progress or _between_puzzle_solved(), 8.0)
		else:
			await get_tree().create_timer(0.1).timeout
	_check("puzzle entre fases resolvido cooperativamente",
		_between_puzzle_solved(),
		"meus toques=%d bônus=%d" % [_puzzle_presses,
			int(_snap().get("pending_bonus", 0))])
	_check("bônus de 500 pts da sala p/ próxima partida",
		await _wait_until(func() -> bool:
			return int(_snap().get("pending_bonus", 0)) == 500, 8.0))
	# Anfitrião avança p/ a fase 2; todos veem a nova partida.
	if _role == "p1":
		NetSession.current.send_intent(ForestArena.Intent.NEXT_STAGE, 0.0)
	var advanced: bool = await _wait_until(func() -> bool:
		return int(_snap().get("stage_index", -1)) == 1 and _phase() == ForestArena.Phase.PLAYING and _has_ghost(), 20.0)
	_check("anfitrião avançou p/ a fase 2 (cogumelo)", advanced,
		"stage=%d" % int(_snap().get("stage_index", -1)))
	if _is_my_turn() and _has_ghost():
		await _assisted_drop()
	_check("nova partida jogável após avançar",
		await _wait_until(func() -> bool: return _dropped_total() >= 1, 20.0))
	await _wait_settled(15.0)
	_finish(_all_checks_ok())



## Entra no lobby e espera a sala encher (apoio p/ screenshot do lobby).
## P1-1/P1-2 em rede real: mensagens com tipo errado e flood de ping
## são recusados/descartados com motivo legível; o servidor continua
## vivo e a partida legítima acontece depois (sem SCRIPT ERROR — o
## orquestrador confere o server.log).
func _run_adversarial() -> void:
	if not await _enter_lobby():
		return
	var rejected_before: int = _rejected.size()
	NetSession.current.send_raw_for_test({"type": "ping", "t": []})
	NetSession.current.send_raw_for_test({"type": "intent",
		"intent": "move_to", "value": []})
	NetSession.current.send_raw_for_test({"type": "intent",
		"intent": "move_to", "value": "abc"})
	NetSession.current.send_raw_for_test({"type": "intent",
		"intent": "set_mage", "mage_id": [], "value": 0.0})
	NetSession.current.send_raw_for_test({"type": [], "code": "ABCDE"})
	NetSession.current.send_raw_for_test({"type": "set_state",
		"pieces": [{"id": 99}]})
	var got: bool = await _wait_until(
		func() -> bool: return _rejected.size() >= rejected_before + 6, 8.0)
	_check("adversarial: 6 mensagens malformadas recusadas com motivo", got,
		"recusadas=%d" % (_rejected.size() - rejected_before))
	# Flood de ping acima do rate-limit: excedente cai, conexão fica.
	for i: int in 30:
		NetSession.current.send_raw_for_test({"type": "ping", "t": i})
	await get_tree().create_timer(1.2).timeout
	_check("adversarial: flood de ping não derruba a conexão legítima",
		NetSession.current.is_connected and _failed_message.is_empty(),
		"erro=%s" % _failed_message)
	if not await _enter_arena():
		return
	NetSession.current.send_intent(ForestArena.Intent.DROP, 0.0)
	var dropped: bool = await _wait_until(
		func() -> bool: return _pieces_count() >= 1, 10.0)
	_check("adversarial: servidor segue autoritativo após o abuso", dropped,
		"peças=%d" % _pieces_count())
	await _wait_settled(15.0)
	_finish(_all_checks_ok())


func _run_lobby_wait() -> void:
	if not await _enter_lobby():
		return
	_check("lobby encheu", await _wait_until(
		func() -> bool: return _players_connected() >= _players_expected, 60.0),
		"conectados=%d" % _players_connected())
	await get_tree().create_timer(45.0).timeout
	_finish(_all_checks_ok())

# -------------------------------------------------------------- ações

## Entra na sala e fica no lobby (quad controla o início manualmente).
func _enter_lobby() -> bool:
	if _role in ["host", "p1"] and _scenario != "quick":
		NetSession.current.connect_client(_url, "create", "",
			_player_name, _mage_id, _stage_index)
	elif _scenario == "quick":
		NetSession.current.connect_client(_url, "quick", "",
			_player_name, _mage_id, _stage_index)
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
		NetSession.current.connect_client(_url, "join", _code,
			_player_name, _mage_id, _stage_index)
	var ok: bool = await _wait_until(
		func() -> bool: return _room_ready_flag or not _failed_message.is_empty(), 15.0)
	ok = ok and _room_ready_flag
	_check("entrou na sala (lobby)", ok, "código=%s slot=%d erro=%s" % [
		NetSession.current.room_code, NetSession.current.my_slot, _failed_message])
	if not ok:
		_finish(false)
		return false
	if _role in ["host", "p1"] and not _code_file.is_empty():
		var file := FileAccess.open(_code_file, FileAccess.WRITE)
		file.store_string(NetSession.current.room_code)
		file.close()
	if not _joined_file.is_empty():
		var joined := FileAccess.open(_joined_file, FileAccess.WRITE)
		joined.store_string("joined")
		joined.close()
	await _wait_until(func() -> bool:
		return not NetSession.current.last_snapshot.is_empty(), 10.0)
	return true


## Anfitrião inicia quando a sala enche; todos entram na arena.
func _enter_arena() -> bool:
	if NetSession.current.is_host() \
			and str(_snap().get("room_state", "")) != "playing":
		var full: bool = await _wait_until(func() -> bool:
			return _players_connected() >= _players_expected, 40.0)
		_check("sala cheia p/ iniciar (%d)" % _players_expected, full,
			"conectados=%d" % _players_connected())
		NetSession.current.send_intent(ForestArena.Intent.START_MATCH, 0.0)
	var playing: bool = await _wait_until(func() -> bool:
		return str(_snap().get("room_state", "")) == "playing", 40.0)
	_check("partida iniciada pelo anfitrião", playing)
	if not playing:
		_finish(false)
		return false
	_arena = ForestArena.new()
	add_child(_arena)
	await _wait_until(func() -> bool: return _has_ghost(), 10.0)
	return true


func _join_room() -> bool:
	if not await _enter_lobby():
		return false
	return await _enter_arena()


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
	await _ability_on_turn_rejected_test()


func _ability_on_turn_rejected_test() -> void:
	# Jogador da vez não usa habilidade com parceiros conectados.
	var rejected_before: int = _rejected.size()
	NetSession.current.send_ability(_mage_id)
	var got: bool = await _wait_until(
		func() -> bool: return _rejected.size() > rejected_before, 8.0)
	_check("habilidade do jogador da vez recusada", got)


func _rotate_and_drop(offset: float) -> void:
	NetSession.current.send_intent(ForestArena.Intent.ROTATE, 1.0)
	var rotated: bool = await _wait_until(func() -> bool:
		var ghost: Dictionary = _snap().get("ghost", {})
		return not ghost.is_empty() and absf(float(ghost["rot"])) > 0.1, 8.0)
	_check("rotação replicada no fantasma", rotated)
	NetSession.current.send_intent(ForestArena.Intent.ROTATE, -1.0)
	await _wait_until(func() -> bool:
		var ghost: Dictionary = _snap().get("ghost", {})
		return not ghost.is_empty() and absf(float(ghost["rot"])) < 0.01, 8.0)
	await _drop_at(offset)


## Move o fantasma e só solta quando o snapshot confirma a posição
## (sem sleep fixo: com +150 ms artificiais a confirmação demora mais,
## e é ela — não o relógio — que garante onde a peça vai cair).
func _move_ghost_to(target_x: float) -> bool:
	NetSession.current.send_intent(ForestArena.Intent.MOVE_TO, target_x)
	return await _wait_until(func() -> bool:
		var ghost: Dictionary = _snap().get("ghost", {})
		return not ghost.is_empty() \
			and absf(float(ghost["x"]) - target_x) <= 2.0, 8.0)


func _drop_at(offset: float, wait_calm: bool = false,
		rotate_steps: int = 0) -> void:
	if wait_calm and _pieces_count() > 0:
		await _wait_calm(15.0)
	if rotate_steps != 0:
		for i: int in rotate_steps:
			NetSession.current.send_intent(
				ForestArena.Intent.ROTATE, 1.0)
		await _wait_until(func() -> bool:
			var ghost: Dictionary = _snap().get("ghost", {})
			return not ghost.is_empty() \
				and absf(float(ghost["rot"])) > 1.4, 8.0)
	var center: float = float(_snap().get("center_x", 640.0))
	await _move_ghost_to(center + offset)
	NetSession.current.send_intent(ForestArena.Intent.DROP, 0.0)
	_my_drops += 1


## Drop assistido do roteiro (P1-4): espera a estrutura assentar de
## verdade (velocidade linear E angular baixas, sustentadas), mira no
## centro ou no topo atual com margem (clamp ±120 px do centro, bem
## dentro da base mais estreita, 440 px) e só solta com o fantasma
## confirmado no snapshot. Soltar sobre torre ainda balançando, de
## y=110, era a causa da fragilidade do roteiro antigo.
func _assisted_drop(at_center: bool = false) -> void:
	if _pieces_count() > 0:
		await _wait_calm(15.0)
	if _phase() != ForestArena.Phase.PLAYING or not _is_my_turn() \
			or not _has_ghost():
		return
	var center: float = float(_snap().get("center_x", 640.0))
	var target_x: float = center
	if not at_center and _pieces_count() > 0:
		# Centro de massa aproximado das peças assentadas: mirar na
		# peça mais alta perseguia peça inclinada até a borda da base
		# (party-3/vento derrubou 3 peças e encerrou a partida antes
		# das habilidades). Média das peças mantém a pilha no centro.
		var sum_x: float = 0.0
		for piece: Dictionary in _snap().get("pieces", []):
			sum_x += float(piece["x"])
		target_x = sum_x / float(_pieces_count())
	target_x = clampf(target_x, center - 90.0, center + 90.0)
	# Pilar vertical (48 px de base, 150 de altura) é o elo frágil da
	# pilha no vento: o roteiro o gira p/ horizontal (150×48), como um
	# jogador cuidadoso faria. 6 passos de 15° = 90°, confirmado no
	# snapshot antes de soltar.
	var ghost: Dictionary = _snap().get("ghost", {})
	if str(ghost.get("shape", "")) == "pilar" \
			and absf(float(ghost.get("rot", 0.0))) < 0.1:
		for i: int in 6:
			NetSession.current.send_intent(ForestArena.Intent.ROTATE, 1.0)
		await _wait_until(func() -> bool:
			var g: Dictionary = _snap().get("ghost", {})
			return not g.is_empty() and absf(float(g["rot"])) > 1.4, 8.0)
	var before: int = _dropped_total()
	if not await _move_ghost_to(target_x):
		_check("fantasma confirmado na posição de soltura", false,
			"alvo=%.0f" % target_x)
		return
	if _phase() != ForestArena.Phase.PLAYING or not _is_my_turn():
		return
	NetSession.current.send_intent(ForestArena.Intent.DROP, 0.0)
	var ok: bool = await _wait_until(
		func() -> bool: return _dropped_total() > before, 10.0)
	if ok:
		_my_drops += 1
	else:
		_check("drop assistido confirmado", false, "antes=%d" % before)


## Assentamento observável no snapshot: toda peça não congelada com
## velocidade < 12 px/s e |angular| < 0,08 rad/s por 0,6 s contínuos.
## Retorna false só no timeout (o chamador decide; nunca trava a suíte).
func _wait_calm(max_sec: float) -> bool:
	var started: int = Time.get_ticks_msec()
	var calm_since: int = 0
	while float(Time.get_ticks_msec() - started) / 1000.0 < max_sec:
		if _phase() != ForestArena.Phase.PLAYING or _pieces_count() == 0:
			return true
		if _max_piece_speed() < 12.0 and _max_piece_angular() < 0.08:
			if calm_since == 0:
				calm_since = Time.get_ticks_msec()
			elif Time.get_ticks_msec() - calm_since >= 600:
				return true
		else:
			calm_since = 0
		await get_tree().create_timer(0.05).timeout
	print("[BOT %s] aviso: estrutura não assentou em %.0fs (vel=%.1f ang=%.2f)" % [
		_role, max_sec, _max_piece_speed(), _max_piece_angular()])
	return false


## Espera os magos de prioridade maior da sala conjurarem antes de
## mim (eventos cast do snapshot). Timeout libera: se um parceiro
## falhar, a sessão já reprova no check dele e eu ainda tento.
func _wait_ability_priority(timeout_sec: float) -> void:
	# Fogo antes de Natureza: esperar as raízes (8 s) deixava a torre
	# do Vento na Copa cair antes da explosão (party-3 intermitente).
	var rank: Dictionary = {"arcano": 0, "gelo": 1, "fogo": 2, "natureza": 3}
	var my_rank: int = int(rank.get(_mage_id, 1))
	if my_rank == 0:
		return
	var prior: Array[String] = []
	for mage_id: String in _player_mages():
		if int(rank.get(mage_id, 1)) < my_rank and mage_id not in prior:
			prior.append(mage_id)
	if prior.is_empty():
		return
	await _wait_until(func() -> bool:
		if _phase() != ForestArena.Phase.PLAYING:
			return true
		var seen: Dictionary = {}
		for event: Dictionary in _events_seen:
			if str(event.get("kind", "")) == "cast":
				seen[str(event.get("mage_id", ""))] = true
		for mage_id: String in prior:
			if not seen.has(mage_id):
				return false
		return true, timeout_sec)


func _freeze_when_allowed() -> bool:
	return await _cast_own_ability_when_allowed(6.0)


## Conjura a própria habilidade quando a regra permite (fora da vez ou
## sozinho), esperando a vez passar se for preciso.
func _cast_own_ability_when_allowed(timeout_sec: float) -> bool:
	var started: int = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - started) / 1000.0 < timeout_sec:
		if _phase() != ForestArena.Phase.PLAYING:
			return false
		var alone: bool = _players_connected() < 2
		if not alone and _is_my_turn() and _has_ghost():
			# Passa a vez soltando uma peça; depois conjura fora da vez.
			await _assisted_drop()
			continue
		if (alone or not _is_my_turn()) \
				and _cooldown_of(NetSession.current.my_slot) <= 0.0 \
				and _pieces_count() > 0:
			NetSession.current.send_ability(_mage_id)
			var ok: bool = await _wait_until(func() -> bool:
				return _cooldown_of(NetSession.current.my_slot) > 0.0, 3.0)
			if ok:
				return true
		await get_tree().create_timer(0.15).timeout
	return false


# -------------------------------------------------------------- estado

func _snap() -> Dictionary:
	return NetSession.current.last_snapshot


func _puzzle() -> Dictionary:
	return _snap().get("puzzle", {})


func _between_puzzle_solved() -> bool:
	return bool(_puzzle().get("done", false)) \
		or int(_snap().get("pending_bonus", 0)) == 500


func _phase() -> int:
	return int(_snap().get("phase", ForestArena.Phase.PLAYING))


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


func _players_occupied() -> int:
	var count: int = 0
	for player: Dictionary in _snap().get("players", []):
		if bool(player.get("occupied", false)):
			count += 1
	return count


func _player_mages() -> Array[String]:
	var mages: Array[String] = []
	for player: Dictionary in _snap().get("players", []):
		if bool(player.get("occupied", false)):
			mages.append(str(player.get("mage_id", "")))
	return mages


func _distinct_mages() -> int:
	var seen: Dictionary = {}
	for mage_id: String in _player_mages():
		seen[mage_id] = true
	return seen.size()


func _player_names() -> Array[String]:
	var names: Array[String] = []
	for player: Dictionary in _snap().get("players", []):
		if bool(player.get("occupied", false)) \
				and not str(player.get("name", "")).is_empty():
			names.append(str(player["name"]))
	return names


func _cooldown_of(slot: int) -> float:
	for player: Dictionary in _snap().get("players", []):
		if int(player.get("slot", -1)) == slot:
			return float(player.get("cooldown", 0.0))
	return 0.0


func _frozen_any() -> bool:
	for piece: Dictionary in _snap().get("pieces", []):
		if bool(piece.get("frozen", false)):
			return true
	return false


func _rooted_count() -> int:
	var count: int = 0
	for piece: Dictionary in _snap().get("pieces", []):
		if bool(piece.get("rooted", false)):
			count += 1
	return count


func _cast_mages_seen() -> int:
	var seen: Dictionary = {}
	for event: Dictionary in _events_seen:
		if str(event.get("kind", "")) == "cast":
			seen[str(event.get("mage_id", ""))] = true
	return seen.size()


func _max_piece_speed() -> float:
	var result: float = 0.0
	for piece: Dictionary in _snap().get("pieces", []):
		if bool(piece.get("frozen", false)):
			continue
		result = maxf(result, Vector2(float(piece["vx"]), float(piece["vy"])).length())
	return result


func _max_piece_angular() -> float:
	var result: float = 0.0
	for piece: Dictionary in _snap().get("pieces", []):
		if bool(piece.get("frozen", false)):
			continue
		result = maxf(result, absf(float(piece.get("av", 0.0))))
	return result


## Quiescência final p/ medir divergência entre réplicas (P1-4): só
## declara assentado com velocidade < 10 px/s, |angular| < 0,06 rad/s,
## réplicas convergidas ao snapshot (< 0,15 px) e total de peças
## inalterado, tudo sustentado por 1,5 s. Sem isso, bots que terminam
## em instantes diferentes comparam réplicas ainda interpolando e a
## "divergência" mede relógio, não dessincronização.
func _wait_settled(max_sec: float) -> void:
	_settled = false
	var started: int = Time.get_ticks_msec()
	var stable_since: int = 0
	var dropped_seen: int = _dropped_total()
	while float(Time.get_ticks_msec() - started) / 1000.0 < max_sec:
		if _dropped_total() != dropped_seen:
			dropped_seen = _dropped_total()
			stable_since = 0
		elif _pieces_count() > 0 and _max_piece_speed() < 10.0 \
				and _max_piece_angular() < 0.06 and _replica_lag_px() < 0.15:
			if stable_since == 0:
				stable_since = Time.get_ticks_msec()
			elif Time.get_ticks_msec() - stable_since >= 1500:
				_settled = true
				break
		else:
			stable_since = 0
		await get_tree().process_frame
	_settle_wait_sec = float(Time.get_ticks_msec() - started) / 1000.0
	if _settled and not _capture_locked and _arena != null \
			and _pieces_count() > int(_settled_capture.get("pieces", 0)):
		var captured_snapshot: Dictionary = {}
		for piece: Dictionary in _snap().get("pieces", []):
			captured_snapshot[str(int(piece["id"]))] = [
				float(piece["x"]), float(piece["y"]),
				rad_to_deg(float(piece["rot"]))]
		_settled_capture = {"pieces": _pieces_count(),
			"replicas": _arena.replica_positions(),
			"snapshot_pieces": captured_snapshot}
	print("[BOT %s] assentamento: settled=%s espera=%.1fs vel_max=%.1f lag=%.3fpx" % [
		_role, str(_settled), _settle_wait_sec, _max_piece_speed(),
		_replica_lag_px()])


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
		"name": _player_name, "mage_id": _mage_id,
		"stage_index": int(_snap().get("stage_index", -1)),
		"players": _snap().get("players", []),
		"checks": _checks, "rejected": _rejected,
		"stats": NetSession.current.client_stats(),
		"replicas": _arena.replica_positions() if _arena != null else {},
		"snapshot_pieces": snapshot_pieces,
		"dropped_total": _dropped_total(), "lost": int(_snap().get("lost", 0)),
		"phase": _phase(), "turn_order": _turn_order,
		"events": _events_seen, "puzzle_presses": _puzzle_presses,
		"max_height_ratio": _max_height_ratio, "wind_max_abs": _wind_max_abs,
		"score_total": int(_snap().get("score_total", 0)),
		"pending_bonus": int(_snap().get("pending_bonus", 0)),
		"puzzle": _puzzle(),
		"settled": _settled, "settle_wait_sec": _settle_wait_sec,
		"max_replica_lag_px": _max_replica_lag_px,
		"settled_capture": _settled_capture,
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
