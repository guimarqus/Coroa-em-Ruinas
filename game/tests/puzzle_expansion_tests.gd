extends Node
## Regras puras, lifecycle, integração solo e servidor WebSocket real local.
var passed: int = 0
var failed: int = 0
var action_serial: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveGame.use_path_for_test("user://puzzle_expansion_test.json")
	_test_generators()
	_test_lifecycle()
	await _test_solo()
	await _test_network()
	print("[PUZZLES] Resultado: %d passaram, %d falharam" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)


func check(description: String, success: bool) -> void:
	if success:
		passed += 1
	else:
		failed += 1
	print("[PUZZLES] %s %s" % ["PASS" if success else "FAIL", description])


func _test_generators() -> void:
	for size: int in [3, 4, 5]:
		var valid: bool = true
		var layouts: Dictionary = {}
		for seed_value: int in 100:
			var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["rune_circuit"].duplicate(true)
			definition.parameters = {"size": size}
			var session := CircuitSession.new(definition, seed_value)
			var repeated := CircuitSession.new(definition, seed_value)
			valid = valid and not session.solved and session.cells == repeated.cells
			layouts[str(session.cells)] = true
			for i: int in session.cells.size():
				for turn: int in 4:
					if session.cells[i] == session.solution[i]:
						break
					session.apply_action("rotate", {"cell": i})
			valid = valid and session.solved
			session.reset()
			valid = valid and not session.solved
		check("circuito %dx%d: seeds 0–99 reproduzíveis, solucionáveis, não triviais, diversas e reset" % [size, size], valid and layouts.size() > 90)
	var circuit := CircuitSession.new(PuzzleRegistry.DEFINITIONS["rune_circuit"], 2)
	var before: Array[int] = circuit.cells.duplicate()
	check("circuito: índice/tipo inválido recusado", not circuit.apply_action("rotate", {"cell": []}) and not circuit.apply_action("rotate", {"cell": -1}))
	circuit.apply_action("rotate", {"cell": 1})
	check("circuito: girar não altera vizinho", circuit.cells[0] == before[0] and circuit.cells[2] == before[2])
	circuit.cells = [2, 1, 0, 0, 0, 0, 0, 0, 0]
	circuit._refresh()
	check("circuito: sem saída recíproca não conduz", circuit.energized == [0] and not circuit.solved)
	circuit.cells.fill(15)
	circuit._refresh()
	check("circuito: ciclos terminam e solução alternativa é aceita", circuit.solved and circuit.energized.size() == 9)
	var balance_ok: bool = true
	for seed_value: int in 100:
		var session := BalanceSession.new(PuzzleRegistry.DEFINITIONS["ancestral_balance"], seed_value)
		var solution: Array = _balance_solution(session.target)
		balance_ok = balance_ok and not solution.is_empty()
		for i: int in solution.size():
			for n: int in int(solution[i]):
				session.apply_action("add", {"material": i})
		balance_ok = balance_ok and session.solved
		session.reset()
		balance_ok = balance_ok and session.total() == 0
	check("balança: seeds 0–99 têm solução com estoque disponível e reset conserva estoque", balance_ok)
	var balance := BalanceSession.new(PuzzleRegistry.DEFINITIONS["ancestral_balance"])
	balance.targets = [6]
	balance.target = 6
	for i: int in [1, 1, 0, 0]:
		balance.apply_action("add", {"material": i})
	check("balança: duas pedras e duas madeiras vencem", balance.solved)
	balance.reset()
	for i: int in [2, 1, 0]:
		balance.apply_action("add", {"material": i})
	check("balança: cristal, pedra e madeira também vencem", balance.solved)
	check("balança: estoque não pode ficar negativo", not balance.apply_action("add", {"material": 2}))
	var fit := CrownFitSession.new(PuzzleRegistry.DEFINITIONS["crown_fit"])
	check("encaixe: fora da máscara e borda recusados", not fit.apply_action("place", {"piece": 0, "x": 1, "y": 0, "rotation": 0}) and not fit.apply_action("place", {"piece": 0, "x": 3, "y": 2, "rotation": 1}))
	fit.apply_action("place", {"piece": 1, "x": 0, "y": 0, "rotation": 2})
	check("encaixe: sobreposição recusada sem alterar a peça", not fit.apply_action("place", {"piece": 0, "x": 0, "y": 0, "rotation": 0}) and fit.placements[0] == null)
	fit.apply_action("place", {"piece": 0, "x": 3, "y": 0, "rotation": 0})
	fit.apply_action("place", {"piece": 2, "x": 1, "y": 1, "rotation": 3})
	check("encaixe: solução alternativa com peças equivalentes e rotações", fit.solved)
	fit.reset()
	check("encaixe: reset e retirada conservam fragmentos", fit.occupied().is_empty() and not fit.apply_action("return", {"piece": 0}))
	_test_catalog_selection()
	_test_alchemy()
	_test_crystal_lock()
	_test_reflex()
	_test_mirrors()
	_test_garden()
	_test_maze()
	_test_cursed_runes()
	_test_odd_piece()
	_test_symmetric_crown()
	_test_shadow_portals()
	_test_lost_gravity()
	_test_torn_grimoire()
	_test_ancestral_forge()
	_test_protect_mushroom()
	_test_knight_path()
	_test_elemental_sort()


func _test_alchemy() -> void:
	var ok: bool = true
	for seed_value: int in 100:
		var session := AlchemySession.new(PuzzleRegistry.DEFINITIONS["elemental_alchemy"], seed_value)
		var repeated := AlchemySession.new(PuzzleRegistry.DEFINITIONS["elemental_alchemy"], seed_value)
		ok = ok and session.recipe == repeated.recipe and not session.solved
		# Ordem invertida também vence (receita comutativa).
		var pair: Array = session.recipe["pair"]
		session.apply_action("select", {"ingredient": pair[1]})
		session.apply_action("select", {"ingredient": pair[0]})
		session.apply_action("confirm", {})
		ok = ok and session.solved
	check("alquimia: seeds 0–99 reproduzíveis e receita comutativa vence", ok)
	var session := AlchemySession.new(PuzzleRegistry.DEFINITIONS["elemental_alchemy"], 0)
	check("alquimia: ingrediente inválido e confirmação incompleta recusados",
		not session.apply_action("select", {"ingredient": "veneno"})
		and not session.apply_action("confirm", {}))
	session.apply_action("select", {"ingredient": "natureza"})
	session.apply_action("select", {"ingredient": "arcano"})
	check("alquimia: terceiro ingrediente recusado",
		not session.apply_action("select", {"ingredient": "fogo"}))
	session.apply_action("confirm", {})
	check("alquimia: mistura errada dá feedback sem punir e limpa seleção",
		not session.solved and session.selected.is_empty()
		and not session.feedback.is_empty() and session.attempts == 2)
	check("alquimia: estado público não expõe a receita",
		not session.board_state().has("recipe") and not session.board_state().has("pair"))
	session.reset()
	check("alquimia: reset limpa seleção e feedback",
		session.selected.is_empty() and session.feedback.is_empty())


func _test_crystal_lock() -> void:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["crystal_lock"]
	var ok: bool = true
	var secrets: Dictionary = {}
	for seed_value: int in 100:
		var session := CrystalLockSession.new(definition, seed_value)
		var repeated := CrystalLockSession.new(definition, seed_value)
		ok = ok and session._secret == repeated._secret
		ok = ok and session._secret.size() == 3
		ok = ok and session._secret.duplicate().size() == 3
		var unique: Dictionary = {}
		for symbol: String in session._secret:
			unique[symbol] = true
			ok = ok and symbol in session.symbols
		ok = ok and unique.size() == 3
		secrets[str(session._secret)] = true
		for i: int in session.positions:
			session.apply_action("set", {"position": i, "symbol": session._secret[i]})
		session.apply_action("confirm", {})
		ok = ok and session.solved and session.history.size() == 1
	check("fechadura: seeds 0–99 reproduzíveis, 3 de 4 sem repetição, diversas e solucionáveis",
		ok and secrets.size() >= 20)
	# Contagem exato/fora com duplicatas (regra da especificação).
	check("fechadura: contagem com duplicatas não conta duas vezes",
		CrystalLockSession.score_guess(["a", "a", "b"], ["a", "b", "b"]) == Vector2i(2, 0)
		and CrystalLockSession.score_guess(["a", "b", "c"], ["c", "a", "b"]) == Vector2i(0, 3)
		and CrystalLockSession.score_guess(["a", "a", "a"], ["a", "b", "b"]) == Vector2i(1, 0)
		and CrystalLockSession.score_guess(["a", "b", "a"], ["a", "a", "b"]) == Vector2i(1, 2))
	var session := CrystalLockSession.new(definition, 7)
	check("fechadura: posição/símbolo/tipo inválidos e palpite incompleto recusados",
		not session.apply_action("set", {"position": 3, "symbol": "losango"})
		and not session.apply_action("set", {"position": [], "symbol": "losango"})
		and not session.apply_action("set", {"position": 0, "symbol": "estrela"})
		and not session.apply_action("set", {"position": 0, "symbol": []})
		and not session.apply_action("confirm", {}))
	session.apply_action("set", {"position": 0, "symbol": session.symbols[0]})
	session.apply_action("set", {"position": 1, "symbol": session.symbols[0]})
	check("fechadura: sem repetição, símbolo usado move de posição",
		session.current[0].is_empty() and session.current[1] == session.symbols[0])
	session.reset()
	check("fechadura: recomeçar limpa só o palpite em edição",
		session.current.all(func(entry: String) -> bool: return entry.is_empty())
		and session.history.is_empty())
	# Palpite errado conhecido: rotaciona o segredo (0 exatos garantidos
	# sem repetição), feedback e histórico sem revelar quais símbolos.
	var wrong: Array[String] = [session._secret[1], session._secret[2], session._secret[0]]
	for i: int in 3:
		session.apply_action("set", {"position": i, "symbol": wrong[i]})
	session.apply_action("confirm", {})
	check("fechadura: feedback exato/fora e histórico de tentativas",
		not session.solved and session.history.size() == 1
		and int(session.history[0]["exact"]) == 0
		and int(session.history[0]["misplaced"]) == 3
		and session.feedback.contains("0 no lugar certo"))
	session.reset()
	check("fechadura: recomeçar não apaga histórico nem tentativas",
		session.history.size() == 1)
	# Limite de tentativas: esgotar encerra sem prêmio e sem travar.
	var limited := CrystalLockSession.new(definition, 3)
	var wrong_limited: Array[String] = [limited._secret[1], limited._secret[2], limited._secret[0]]
	for guess: int in limited.max_attempts:
		for i: int in 3:
			limited.apply_action("set", {"position": i, "symbol": wrong_limited[i]})
		limited.apply_action("confirm", {})
	check("fechadura: esgotar tentativas falha e recusa novas ações",
		limited.failed and not limited.solved
		and limited.history.size() == limited.max_attempts
		and not limited.apply_action("confirm", {}))
	# Dificuldade difícil por parâmetros: repetições e 6 símbolos.
	var hard_definition: PuzzleDefinition = definition.duplicate(true)
	hard_definition.parameters = {"positions": 4, "symbols": 6,
		"max_attempts": 10, "allow_repeats": true}
	var hard := CrystalLockSession.new(hard_definition, 11)
	hard.apply_action("set", {"position": 0, "symbol": "lua"})
	hard.apply_action("set", {"position": 1, "symbol": "lua"})
	check("fechadura: parâmetros de dificuldade (4 posições, 6 símbolos, repetições)",
		hard.positions == 4 and hard.symbols.size() == 6
		and hard.max_attempts == 10 and hard.current[0] == "lua"
		and hard.current[1] == "lua")
	# Segredo fora do estado público: varredura do JSON serializado do
	# PuzzleRun (o mesmo que vai no snapshot), antes e depois de palpite.
	var run := PuzzleRun.new(definition, "lock-a", 42, true)
	var lock_session: CrystalLockSession = run.session
	var public_json: String = JSON.stringify(run.public_state(Time.get_ticks_msec()))
	check("fechadura: segredo e seed ausentes do estado público",
		not public_json.contains("\"secret\":") and not public_json.contains("\"seed\":")
		and not public_json.contains(JSON.stringify(lock_session._secret))
		and not run.public_state(Time.get_ticks_msec())["board"].has("secret"))
	var actor_a: Dictionary = envelope(run, "set",
		{"position": 0, "symbol": lock_session.symbols[0]})
	var actor_b: Dictionary = envelope(run, "set",
		{"position": 1, "symbol": lock_session.symbols[1]})
	actor_b["revision"] = actor_a["revision"]
	check("fechadura: ações concorrentes de dois jogadores são serializadas",
		run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and run.dispatch(actor_b, 2, Time.get_ticks_msec()).is_empty()
		and lock_session.current[0] == lock_session.symbols[0]
		and lock_session.current[1] == lock_session.symbols[1])
	run.expire(run.deadline_msec)
	check("fechadura: prazo do servidor encerra sem revelar o segredo",
		run.status == "FAILED"
		and not JSON.stringify(run.public_state(Time.get_ticks_msec())).contains(
			JSON.stringify(lock_session._secret)))
	var reward_run := PuzzleRun.new(definition, "lock-reward", 5, true)
	for action: Dictionary in solution_actions(reward_run.session):
		reward_run.dispatch(envelope(reward_run, action["action"], action["payload"]),
			1, Time.get_ticks_msec())
	check("fechadura: recompensa uma única vez",
		reward_run.status == "SOLVED" and reward_run.take_reward()
		and not reward_run.take_reward())


## Instante (relógio da sessão) em que o marcador cruza o centro da
## zona subindo, para uma rodada armada em arm_msec.
func _reflex_center_msec(session: ReflexSession, arm_msec: int) -> int:
	return arm_msec + ReflexSession.LEAD_MS \
		+ int(session.zone_center() * float(session.period_ms()) * 0.5)


func _reflex_strike_at(session: ReflexSession, arm_msec: int, at_msec: int,
		payload: Dictionary = {}) -> bool:
	session.advance_time(arm_msec)
	session.apply_action("arm", {})
	session.advance_time(at_msec)
	return session.apply_action("strike", payload)


func _test_reflex() -> void:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["arcane_reflex"]
	# Seeds: centros reproduzíveis, diversos, dentro da faixa jogável;
	# mirar o centro vence nas 100 seeds (solo, sem tolerância).
	var ok: bool = true
	var layouts: Dictionary = {}
	for seed_value: int in 100:
		var session := ReflexSession.new(definition, seed_value)
		var repeated := ReflexSession.new(definition, seed_value)
		ok = ok and session._centers == repeated._centers
		layouts[str(session._centers)] = true
		var t: int = 100000
		for hit: int in session.hits_needed:
			ok = ok and session.zone_center() >= 0.32 and session.zone_center() <= 0.68
			_reflex_strike_at(session, t, _reflex_center_msec(session, t))
			ok = ok and session.last_result == "perfect"
			t += 10000
		ok = ok and session.solved and session.attempts_used == 3
	check("reflexo: seeds 0–99 reproduzíveis, diversas e solucionáveis mirando o centro",
		ok and layouts.size() > 90)
	# Limites de zona: borda perfeita, borda aceitável e fora.
	var edge := ReflexSession.new(definition, 7)
	var t0: int = 200000
	var center_at: int = _reflex_center_msec(edge, t0)
	# Deslocamento em ms equivalente a uma distância na barra (subida).
	var ms_per_unit: float = float(edge.period_ms()) * 0.5
	_reflex_strike_at(edge, t0, center_at + int(0.07 * ms_per_unit))
	check("reflexo: borda da zona perfeita conta como perfeito",
		edge.last_result == "perfect")
	_reflex_strike_at(edge, t0 + 10000,
		_reflex_center_msec(edge, t0 + 10000)
		+ int(0.16 * float(edge.period_ms()) * 0.5))
	check("reflexo: dentro da zona aceitável conta como acerto",
		edge.last_result == "acceptable" and edge.hits == 2)
	_reflex_strike_at(edge, t0 + 20000,
		_reflex_center_msec(edge, t0 + 20000)
		+ int(0.25 * float(edge.period_ms()) * 0.5))
	check("reflexo: fora das zonas é erro com feedback de direção",
		edge.last_result == "miss" and edge.hits == 2
		and edge.feedback.contains("já tinha passado"))
	# Antecipada não consome tentativa; rodada expirada consome.
	var early := ReflexSession.new(definition, 3)
	early.advance_time(300000)
	early.apply_action("arm", {})
	early.advance_time(300100)
	early.apply_action("strike", {})
	check("reflexo: conjuração antecipada não consome tentativa",
		early.last_result == "early" and early.attempts_used == 0
		and early.phase == "ready")
	early.advance_time(310000)
	early.apply_action("arm", {})
	early.advance_time(310000 + ReflexSession.LEAD_MS + early.period_ms() * 2 + 1)
	check("reflexo: rodada sem conjuração expira e consome tentativa",
		early.last_result == "expired" and early.attempts_used == 1
		and early.phase == "ready")
	check("reflexo: conjurar sem preparar é recusado",
		not early.apply_action("strike", {}))
	# Fraude: payload com timestamp/posição/resultado é ignorado —
	# o julgamento é só pela chegada no relógio da sessão/servidor.
	var fraud := ReflexSession.new(definition, 9)
	var fraud_center: int = _reflex_center_msec(fraud, 400000)
	_reflex_strike_at(fraud, 400000, fraud_center + 900,
		{"timestamp": fraud_center, "position": fraud.zone_center(),
		"result": "perfect", "client_now": 0})
	check("reflexo: timestamp/posição forjados no payload são ignorados",
		fraud.last_result == "miss" and fraud.hits == 0)
	_reflex_strike_at(fraud, 410000, _reflex_center_msec(fraud, 410000),
		{"timestamp": 0, "position": 0.0, "result": "miss"})
	check("reflexo: payload forjado não derruba acerto legítimo",
		fraud.last_result == "perfect" and fraud.hits == 1)
	# Justiça em rede (ADR-0009): chegada atrasada de 0/150/300 ms
	# mirando o centro continua acerto; a tolerância centra o erro.
	var fair: bool = true
	for delay: int in [0, 150, 300]:
		var net := ReflexSession.new(definition, 11, true)
		_reflex_strike_at(net, 500000, _reflex_center_msec(net, 500000) + delay)
		fair = fair and net.hits == 1 and net.last_result != "miss"
	check("reflexo rede: atraso de 0/150/300 ms mirando o centro ainda acerta", fair)
	var net150 := ReflexSession.new(definition, 11, true)
	_reflex_strike_at(net150, 500000, _reflex_center_msec(net150, 500000) + 150)
	check("reflexo rede: 150 ms (referência) fica no máximo a meia tolerância do centro",
		net150.last_result == "perfect")
	# Tentativas esgotadas falham sem bloquear; reset não as restaura.
	var tired := ReflexSession.new(definition, 5)
	var tt: int = 600000
	for i: int in tired.max_attempts:
		_reflex_strike_at(tired, tt, _reflex_center_msec(tired, tt) + 1200)
		tt += 10000
	check("reflexo: esgotar tentativas falha e recusa novas ações",
		tired.failed and not tired.apply_action("arm", {}))
	var keeper := ReflexSession.new(definition, 5)
	_reflex_strike_at(keeper, 700000, _reflex_center_msec(keeper, 700000))
	keeper.advance_time(710000)
	keeper.apply_action("arm", {})
	keeper.reset()
	check("reflexo: recomeçar cancela a rodada e preserva acertos/tentativas",
		keeper.phase == "ready" and keeper.hits == 1 and keeper.attempts_used == 1)
	# Acessível solo: mais lento, zonas maiores, sem limite de tentativas.
	var access := ReflexSession.new(definition, 5, false, true)
	var at: int = 800000
	for i: int in 12:
		_reflex_strike_at(access, at, _reflex_center_msec(access, at) + 1500)
		at += 12000
	check("reflexo acessível: período maior, zonas maiores e tentativas sem limite",
		access.accessible and access.period_ms() > 4200
		and access._acceptable_half > 0.17 and not access.failed
		and access.attempts_used == 12)
	# Lifecycle em rede: concorrência serializada, recompensa única,
	# prazo do servidor e seed fora do estado público.
	var run := PuzzleRun.new(definition, "reflex-net", 21, true)
	var session_net: ReflexSession = run.session
	var arm_a: Dictionary = envelope(run, "arm", {})
	var arm_b: Dictionary = envelope(run, "arm", {})
	arm_b["revision"] = arm_a["revision"]
	var now: int = Time.get_ticks_msec()
	check("reflexo rede: armar concorrente é serializado (um prepara, outro é recusado sem erro de estado)",
		run.dispatch(arm_a, 1, now).is_empty()
		and not run.dispatch(arm_b, 2, now).is_empty()
		and session_net.phase == "running")
	check("reflexo: seed ausente do estado público",
		not JSON.stringify(run.public_state(now)).contains("\"seed\":"))
	for hit: int in session_net.hits_needed:
		if session_net.phase != "running":
			run.dispatch(envelope(run, "arm", {}), 1, Time.get_ticks_msec())
		# Alinha a rodada no servidor para o centro chegar agora
		# (white-box, como o segredo do MP05): o strike real viaja
		# pela rede de teste nas sessões solo/rede abaixo.
		session_net._round_start_msec = Time.get_ticks_msec() \
			- int(session_net.zone_center() * float(session_net.period_ms()) * 0.5) \
			+ session_net.allowance_ms
		run.dispatch(envelope(run, "strike", {"timestamp": 0}), 2, Time.get_ticks_msec())
	check("reflexo rede: três acertos resolvem e recompensa é única",
		run.status == "SOLVED" and run.take_reward() and not run.take_reward())
	var deadline_run := PuzzleRun.new(definition, "reflex-deadline", 21, true)
	deadline_run.expire(deadline_run.deadline_msec)
	check("reflexo rede: prazo do servidor encerra o puzzle",
		deadline_run.status == "FAILED")


func _test_mirrors() -> void:
	var ok: bool = true
	for seed_value: int in 100:
		var session := MirrorsSession.new(PuzzleRegistry.DEFINITIONS["moon_mirrors"], seed_value)
		var repeated := MirrorsSession.new(PuzzleRegistry.DEFINITIONS["moon_mirrors"], seed_value)
		ok = ok and not session.solved and session.mirrors == repeated.mirrors
		for cell: int in session.mirrors.keys():
			session.apply_action("toggle", {"cell": cell})
		ok = ok and session.solved and session.beam[-1] == int(session.layout["target"])
		session.reset()
		ok = ok and not session.solved
	check("espelhos: seeds 0–99 reproduzíveis, solucionáveis, não triviais e reset", ok)
	var session := MirrorsSession.new(PuzzleRegistry.DEFINITIONS["moon_mirrors"], 0)
	check("espelhos: célula sem espelho e tipo inválido recusados",
		not session.apply_action("toggle", {"cell": 0})
		and not session.apply_action("toggle", {"cell": []}))
	# Ciclo: quatro espelhos em quadrado não travam o traçado.
	session.layout = {"source": 5, "dir": 1, "target": 15,
		"mirrors": {6: 1, 10: 0, 9: 1, 5: 0}, "obstacles": []}
	session.mirrors = {6: 1, 10: 0, 9: 1, 5: 0}
	session._trace()
	check("espelhos: ciclo de feixe termina sem vencer", not session.solved)
	# Obstáculo absorve o feixe.
	session.layout = {"source": 0, "dir": 1, "target": 3,
		"mirrors": {}, "obstacles": [2]}
	session.mirrors = {}
	session._trace()
	check("espelhos: obstáculo bloqueia o feixe",
		not session.solved and session.beam == [0, 1])



func _garden_definition(parameters: Dictionary) -> PuzzleDefinition:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["enchanted_garden"].duplicate(true)
	if not parameters.is_empty():
		definition.parameters = parameters
	return definition


func _test_garden() -> void:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["enchanted_garden"]
	check("jardim: recompensa é recarga elemental já suportada",
		definition.reward_kind == "recharge" and definition.reward_points == 0)
	# Fácil/médio/difícil por parâmetros: seeds 0–99 reproduzíveis,
	# diversas, solucionáveis pela rede mínima do solver, iniciais
	# não resolvidas e abrir tudo estoura o estoque sem vencer.
	var difficulties: Array[Dictionary] = [
		{"name": "fácil", "parameters": {}, "sources": 1, "plants": 3, "slack": 2},
		{"name": "médio", "parameters": {"columns": 5, "rows": 5, "sources": 1,
			"plants": 4, "obstacles": 5, "demand_min": 1, "demand_max": 3,
			"capacity_slack": 1}, "sources": 1, "plants": 4, "slack": 1},
		{"name": "difícil", "parameters": {"columns": 6, "rows": 5, "sources": 2,
			"plants": 5, "obstacles": 6, "demand_min": 1, "demand_max": 3,
			"capacity_slack": 1}, "sources": 2, "plants": 5, "slack": 1},
	]
	for difficulty: Dictionary in difficulties:
		var tuned: PuzzleDefinition = _garden_definition(difficulty["parameters"])
		var ok: bool = true
		var layouts: Dictionary = {}
		for seed_value: int in 100:
			var session := GardenSession.new(tuned, seed_value)
			var repeated := GardenSession.new(tuned, seed_value)
			layouts[str([session.sources, session.plants, session.obstacles])] = true
			ok = ok and session.sources == repeated.sources \
				and session.plants == repeated.plants \
				and session.obstacles == repeated.obstacles \
				and session.capacity == repeated.capacity
			ok = ok and session.sources.size() == int(difficulty["sources"]) \
				and session.plants.size() == int(difficulty["plants"])
			ok = ok and not session.solved and session.watered_cells.is_empty() \
				and session.consumption == 0 and session.open_cells.is_empty()
			ok = ok and session._solution.size() == session._min_channels \
				and session.capacity == session.demand_total \
					+ session._min_channels + int(difficulty["slack"])
			# Abrir tudo: rega todas, mas o consumo dos canais
			# estoura o estoque e não vence.
			session.open_cells = session.channels.duplicate()
			session._refresh()
			ok = ok and not session.solved \
				and session.watered_cells.size() == session.plants.size() \
				and session.consumption > session.capacity
			session.reset()
			ok = ok and session.open_cells.is_empty() and session.consumption == 0
			for cell: int in session._solution:
				session.apply_action("toggle", {"cell": cell})
			ok = ok and session.solved and session.consumption <= session.capacity
		check("jardim %s: seeds 0–99 reproduzíveis, diversas, solucionáveis, não triviais e abrir tudo estoura" % difficulty["name"],
			ok and layouts.size() > 90)
	# Otimalidade do solver conferida por força bruta independente
	# (todos os subconjuntos de canais) nas seeds 0–4 do fácil.
	var optimal: bool = true
	for seed_value: int in 5:
		var session := GardenSession.new(definition, seed_value)
		var best: int = 999
		for mask: int in 1 << session.channels.size():
			var open: Array[int] = []
			for i: int in session.channels.size():
				if mask & (1 << i):
					open.append(session.channels[i])
			session.open_cells = open
			session._refresh()
			if session.watered_cells.size() == session.plants.size():
				best = mini(best, session.wet_cells.size())
		optimal = optimal and best == session._min_channels
	check("jardim: rede mínima do solver confere com força bruta (seeds 0–4)", optimal)
	# Demandas diferentes no difícil (e variadas sempre que há faixa).
	var hard := GardenSession.new(_garden_definition(difficulties[2]["parameters"]), 42)
	var demands: Dictionary = {}
	for plant: Dictionary in hard.plants:
		demands[int(plant["demand"])] = true
	check("jardim difícil: duas fontes e demandas diferentes",
		hard.sources.size() == 2 and demands.size() >= 2)
	# Ciclo + dois caminhos: demanda contada uma única vez.
	var cycle := GardenSession.new(definition, 0)
	cycle.columns = 3
	cycle.rows = 3
	cycle.sources = [0]
	cycle.plants = [{"cell": 8, "demand": 2}]
	cycle.obstacles = [4]
	cycle.channels = [1, 2, 3, 5, 6, 7]
	cycle.capacity = 10
	cycle.open_cells = [1, 2, 5, 7, 6, 3]
	cycle._refresh()
	check("jardim: ciclo termina e planta com dois caminhos consome a demanda uma vez",
		cycle.watered_cells == [8] and cycle.consumption == 8 and cycle.solved)
	# Capacidade excedida não vence; fechar o redundante corrige.
	var tight := GardenSession.new(definition, 7)
	tight.open_cells = tight.channels.duplicate()
	tight._refresh()
	var over_capacity: bool = not tight.solved and tight.consumption > tight.capacity \
		and tight.feedback.contains("estoque")
	for cell: int in tight.channels:
		if cell not in tight._solution:
			tight.apply_action("toggle", {"cell": cell})
	check("jardim: acima da capacidade não vence e fechar redundantes resolve",
		over_capacity and tight.solved)
	# Planta isolada: solver recusa e sessão não rega nem vence.
	var isolated: Dictionary = GardenSession.solve_min_channels(3, 3, [0], [8], [5, 7])
	var dry := GardenSession.new(definition, 0)
	dry.columns = 3
	dry.rows = 3
	dry.sources = [0]
	dry.plants = [{"cell": 8, "demand": 1}]
	dry.obstacles = [5, 7]
	dry.channels = [1, 2, 3, 4, 6]
	dry.capacity = 99
	dry.open_cells = dry.channels.duplicate()
	dry._refresh()
	check("jardim: planta isolada é insolúvel para o solver e não rega",
		int(isolated["cost"]) == -1 and dry.watered_cells.is_empty() and not dry.solved)
	# Entrada inválida por tipo/faixa/alvo.
	var session := GardenSession.new(definition, 3)
	var plant_cell: int = int(session.plants[0]["cell"])
	check("jardim: fonte/planta/pedra/fora da grade/tipo inválido recusados",
		not session.apply_action("toggle", {"cell": session.sources[0]})
		and not session.apply_action("toggle", {"cell": plant_cell})
		and not session.apply_action("toggle", {"cell": session.obstacles[0]})
		and not session.apply_action("toggle", {"cell": -1})
		and not session.apply_action("toggle", {"cell": session.columns * session.rows})
		and not session.apply_action("toggle", {"cell": []})
		and not session.apply_action("toggle", {"cell": "1"})
		and not session.apply_action("toggle", {"cell": 1.5})
		and not session.apply_action("abrir_tudo", {"cell": session.channels[0]})
		and session.open_cells.is_empty())
	# Fallback determinístico válido nos três parâmetros.
	var fallback_ok: bool = true
	for difficulty: Dictionary in difficulties:
		var tuned: PuzzleDefinition = _garden_definition(difficulty["parameters"])
		var rescued := GardenSession.new(tuned, 0)
		var params: Dictionary = tuned.parameters
		var layout: Dictionary = rescued._fallback_layout(
			int(params.get("sources", 1)), int(params.get("plants", 3)),
			int(params.get("obstacles", 3)), int(params.get("demand_min", 1)),
			int(params.get("demand_max", 2)))
		fallback_ok = fallback_ok and rescued._adopt_layout(layout, false)
		rescued.open_cells = rescued.channels.duplicate()
		rescued._refresh()
		fallback_ok = fallback_ok and not rescued.solved \
			and rescued.consumption > rescued.capacity
		rescued.reset()
		for cell: int in rescued._solution:
			rescued.apply_action("toggle", {"cell": cell})
		fallback_ok = fallback_ok and rescued.solved
	check("jardim: fallback fixo é solucionável e abrir tudo estoura", fallback_ok)
	# Lifecycle em rede: segredo/seed/solução fora do JSON público,
	# concorrência serializada, prazo e recompensa única.
	var run := PuzzleRun.new(definition, "garden-net", 42, true)
	var garden: GardenSession = run.session
	var public_json: String = JSON.stringify(run.public_state(Time.get_ticks_msec()))
	check("jardim: seed e solução ausentes do estado público",
		not public_json.contains("\"seed\":") and not public_json.contains("\"solution\"")
		and not run.public_state(Time.get_ticks_msec())["board"].has("solution"))
	var first_gate: int = garden._solution[0]
	var second_gate: int = garden._solution[1]
	var actor_a: Dictionary = envelope(run, "toggle", {"cell": first_gate})
	var actor_b: Dictionary = envelope(run, "toggle", {"cell": second_gate})
	actor_b["revision"] = actor_a["revision"]
	check("jardim: ações concorrentes de dois jogadores são serializadas",
		run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and run.dispatch(actor_b, 2, Time.get_ticks_msec()).is_empty()
		and first_gate in garden.open_cells and second_gate in garden.open_cells)
	var deadline_run := PuzzleRun.new(definition, "garden-deadline", 42, true)
	deadline_run.expire(deadline_run.deadline_msec)
	check("jardim: prazo do servidor encerra sem prêmio",
		deadline_run.status == "FAILED"
		and not deadline_run.dispatch(envelope(deadline_run, "toggle",
			{"cell": (deadline_run.session as GardenSession).channels[0]}),
			1, Time.get_ticks_msec()).is_empty()
		and not deadline_run.take_reward())
	var reward_run := PuzzleRun.new(definition, "garden-reward", 5, true)
	for action: Dictionary in solution_actions(reward_run.session):
		reward_run.dispatch(envelope(reward_run, action["action"], action["payload"]),
			1, Time.get_ticks_msec())
	check("jardim: recompensa uma única vez",
		reward_run.status == "SOLVED" and reward_run.take_reward()
		and not reward_run.take_reward())

func _maze_definition(parameters: Dictionary) -> PuzzleDefinition:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["arcane_maze"].duplicate(true)
	if not parameters.is_empty():
		definition.parameters = parameters
	return definition


func _test_maze() -> void:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["arcane_maze"]
	check("labirinto: recompensa é a Visão do futuro (revelar próximas peças)",
		definition.reward_kind == "reveal_next" and definition.reward_points == 0
		and definition.reward_label.contains("3 próximas peças"))
	check("labirinto: seleção anti-repetição tem 20 tipos",
		PuzzleRegistry.ORDER.size() == 20 and "arcane_maze" in PuzzleRegistry.ORDER)
	# Fácil/médio/difícil por parâmetros: seeds 0–99 reproduzíveis,
	# diversas, conectadas, solucionáveis por BFS (posição+inventário
	# no difícil), iniciais não resolvidas e limite compatível.
	var difficulties: Array[Dictionary] = [
		{"name": "fácil", "parameters": {}, "keys": 0, "limit_percent": 0},
		{"name": "médio", "parameters": {"columns": 7, "rows": 5, "keys": 0,
			"braid_percent": 15, "move_limit_percent": 160,
			"move_limit_bonus": 4}, "keys": 0, "limit_percent": 160},
		{"name": "difícil", "parameters": {"columns": 8, "rows": 6, "keys": 1,
			"braid_percent": 35, "move_limit_percent": 200,
			"move_limit_bonus": 6}, "keys": 1, "limit_percent": 200},
	]
	for difficulty: Dictionary in difficulties:
		var tuned: PuzzleDefinition = _maze_definition(difficulty["parameters"])
		var ok: bool = true
		var layouts: Dictionary = {}
		for seed_value: int in 100:
			var session := MazeSession.new(tuned, seed_value)
			var repeated := MazeSession.new(tuned, seed_value)
			layouts[str([session.walls, session.key_cell, session.door_cell])] = true
			ok = ok and session.walls == repeated.walls \
				and session.key_cell == repeated.key_cell \
				and session.door_cell == repeated.door_cell \
				and session.move_limit == repeated.move_limit
			ok = ok and not session.solved and not session.failed \
				and session.player_cell == session.start_cell \
				and session.moves_used == 0 and not session.has_key
			ok = ok and MazeSession.flood_cells(session.columns, session.rows,
				session.walls, session.start_cell).size() \
				== session.columns * session.rows
			var bfs: Array[int] = MazeSession.solve_path(session.columns,
				session.rows, session.walls, session.start_cell,
				session.exit_cell, session.key_cell, session.door_cell)
			ok = ok and bfs.size() == session._solution.size() \
				and bfs.size() >= session.columns + session.rows
			if int(difficulty["keys"]) > 0:
				ok = ok and session.key_cell >= 0 and session.door_cell >= 0 \
					and session.key_cell != session.door_cell \
					and session.key_cell != session.start_cell \
					and session.door_cell != session.exit_cell
				# Sem a chave a porta fecha de verdade a saída.
				ok = ok and MazeSession.solve_path(session.columns,
					session.rows, session.walls, session.start_cell,
					session.exit_cell, -1, session.door_cell).is_empty()
			else:
				ok = ok and session.key_cell == -1 and session.door_cell == -1
			if int(difficulty["limit_percent"]) > 0:
				ok = ok and session.move_limit >= bfs.size() + 4 \
					and session.move_limit == maxi(
						ceili(bfs.size() * int(difficulty["limit_percent"]) / 100.0)
						+ int(tuned.parameters.get("move_limit_bonus", 4)),
						bfs.size() + 4)
			else:
				ok = ok and session.move_limit == 0
			for direction: int in session._solution:
				session.apply_action("move", {"direction": direction})
			ok = ok and session.solved and session.player_cell == session.exit_cell \
				and session.moves_used == bfs.size()
			session.reset()
			ok = ok and not session.solved and session.moves_used == 0 \
				and session.player_cell == session.start_cell \
				and not session.has_key and session.visited == [session.start_cell]
		check("labirinto %s: seeds 0–99 reproduzíveis, diversas, conectadas, solucionáveis por BFS e reset" % difficulty["name"],
			ok and layouts.size() > 90)
	# Colisão: parede/borda não avança nem consome movimento.
	var session := MazeSession.new(definition, 3)
	var wall_ok: bool = session.apply_action("move", {"direction": 3}) \
		and session.player_cell == session.start_cell \
		and session.moves_used == 0 and session.feedback.contains("Parede")
	wall_ok = wall_ok and session.apply_action("move", {"direction": 2}) \
		and session.moves_used == 0
	# Parede interna: teleporta (white-box) para uma célula com parede.
	for cell: int in session.columns * session.rows:
		for direction: int in 4:
			if session.walls[cell] & (1 << direction) \
					and MazeSession.neighbor_of(cell, direction,
						session.columns, session.rows) >= 0:
				session.player_cell = cell
				wall_ok = wall_ok and session.apply_action("move",
					{"direction": direction}) \
					and session.player_cell == cell and session.moves_used == 0
				break
		if session.player_cell != session.start_cell:
			break
	check("labirinto: parede e borda impedem sem consumir movimento", wall_ok)
	# Entrada inválida por tipo/faixa/ação.
	session.reset()
	check("labirinto: direção inválida recusada sem mover",
		not session.apply_action("move", {"direction": -1})
		and not session.apply_action("move", {"direction": 4})
		and not session.apply_action("move", {"direction": []})
		and not session.apply_action("move", {"direction": "1"})
		and not session.apply_action("move", {"direction": 1.5})
		and not session.apply_action("teleportar", {"direction": 0})
		and session.player_cell == session.start_cell
		and session.moves_used == 0)
	# Limite esgotado falha sem bloquear; vencer no limite exato vale.
	var medium := MazeSession.new(_maze_definition(difficulties[1]["parameters"]), 11)
	var first_step: int = medium._solution[0]
	var back_step: int = (first_step + 2) % 4
	var toggle: bool = false
	while not medium.failed and not medium.solved:
		medium.apply_action("move",
			{"direction": back_step if toggle else first_step})
		toggle = not toggle
	check("labirinto médio: esgotar o limite falha e não aceita mais movimentos",
		medium.failed and not medium.solved
		and medium.moves_used == medium.move_limit
		and not medium.apply_action("move", {"direction": first_step}))
	medium.reset()
	medium.move_limit = medium._solution.size()
	for direction: int in medium._solution:
		medium.apply_action("move", {"direction": direction})
	check("labirinto médio: alcançar a saída no último movimento vence",
		medium.solved and not medium.failed)
	# Chave/porta: sem chave não passa (sem consumir), com chave passa;
	# coletar a chave andando sobre ela.
	var hard := MazeSession.new(_maze_definition(difficulties[2]["parameters"]), 7)
	var door_entry: Array[int] = _maze_entry(hard, hard.door_cell)
	hard.player_cell = door_entry[0]
	var blocked: bool = hard.apply_action("move", {"direction": door_entry[1]}) \
		and hard.player_cell == door_entry[0] and hard.moves_used == 0 \
		and hard.feedback.contains("Porta trancada")
	hard.has_key = true
	var entered: bool = hard.apply_action("move", {"direction": door_entry[1]}) \
		and hard.player_cell == hard.door_cell and hard.moves_used == 1
	hard.reset()
	var key_entry: Array[int] = _maze_entry(hard, hard.key_cell)
	hard.player_cell = key_entry[0]
	var collected: bool = hard.apply_action("move", {"direction": key_entry[1]}) \
		and hard.has_key and hard.player_cell == hard.key_cell
	hard.reset()
	check("labirinto difícil: porta sem chave bloqueia sem consumir, com chave passa e chave é coletada",
		blocked and entered and collected and not hard.has_key
		and hard.player_cell == hard.start_cell and hard.moves_used == 0)
	# Fallback determinístico válido nos três parâmetros.
	var fallback_ok: bool = true
	for difficulty: Dictionary in difficulties:
		var rescued := MazeSession.new(_maze_definition(difficulty["parameters"]), 0)
		fallback_ok = fallback_ok and rescued._adopt(rescued._fallback())
		if int(difficulty["keys"]) > 0:
			fallback_ok = fallback_ok and rescued.key_cell >= 0 \
				and rescued.door_cell >= 0 \
				and MazeSession.solve_path(rescued.columns, rescued.rows,
					rescued.walls, rescued.start_cell, rescued.exit_cell,
					-1, rescued.door_cell).is_empty()
		for direction: int in rescued._solution:
			rescued.apply_action("move", {"direction": direction})
		fallback_ok = fallback_ok and rescued.solved
	check("labirinto: fallback fixo é solucionável (com chave/porta no difícil)",
		fallback_ok)
	# Controles da vista: teclado e deslize viram a mesma direção.
	check("labirinto: setas/WASD e deslize mapeiam direções, toque curto não move",
		MazeView.direction_for_key(KEY_UP) == 0
		and MazeView.direction_for_key(KEY_D) == 1
		and MazeView.direction_for_key(KEY_S) == 2
		and MazeView.direction_for_key(KEY_LEFT) == 3
		and MazeView.direction_for_key(KEY_SPACE) == -1
		and MazeView.direction_for_swipe(Vector2(40, 5)) == 1
		and MazeView.direction_for_swipe(Vector2(-5, -40)) == 0
		and MazeView.direction_for_swipe(Vector2(3, 3)) == -1)
	# Lifecycle em rede: seed/solução fora do JSON público,
	# concorrência serializada, prazo e recompensa única.
	var run := PuzzleRun.new(definition, "maze-net", 42, true)
	var maze: MazeSession = run.session
	var public_state: Dictionary = run.public_state(Time.get_ticks_msec())
	var public_json: String = JSON.stringify(public_state)
	check("labirinto: seed, solução e caminho ausentes do estado público",
		not public_json.contains("\"seed\":")
		and not public_json.contains("\"solution\"")
		and not public_state["board"].has("solution")
		and not public_state["board"].has("path")
		and public_state["board"].has("walls"))
	var actor_a: Dictionary = envelope(run, "move",
		{"direction": maze._solution[0]})
	var actor_b: Dictionary = envelope(run, "move",
		{"direction": maze._solution[1]})
	actor_b["revision"] = actor_a["revision"]
	check("labirinto: movimentos concorrentes de dois jogadores são serializados",
		run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and run.dispatch(actor_b, 2, Time.get_ticks_msec()).is_empty()
		and maze.moves_used == 2)
	var deadline_run := PuzzleRun.new(definition, "maze-deadline", 42, true)
	deadline_run.expire(deadline_run.deadline_msec)
	check("labirinto: prazo do servidor encerra sem prêmio",
		deadline_run.status == "FAILED"
		and not deadline_run.dispatch(envelope(deadline_run, "move",
			{"direction": (deadline_run.session as MazeSession)._solution[0]}),
			1, Time.get_ticks_msec()).is_empty()
		and not deadline_run.take_reward())
	var reward_run := PuzzleRun.new(definition, "maze-reward", 5, true)
	for action: Dictionary in solution_actions(reward_run.session):
		reward_run.dispatch(envelope(reward_run, action["action"], action["payload"]),
			1, Time.get_ticks_msec())
	check("labirinto: recompensa uma única vez",
		reward_run.status == "SOLVED" and reward_run.take_reward()
		and not reward_run.take_reward())


## Célula vizinha alcançável de `target` e direção para entrar nela.
func _maze_entry(session: MazeSession, target: int) -> Array[int]:
	for direction: int in 4:
		var from_cell: int = MazeSession.neighbor_of(target,
			(direction + 2) % 4, session.columns, session.rows)
		if from_cell >= 0 and not session.walls[from_cell] & (1 << direction):
			return [from_cell, direction]
	return [-1, -1]


func _cursed_definition(parameters: Dictionary) -> PuzzleDefinition:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["cursed_runes"].duplicate(true)
	if not parameters.is_empty():
		definition.parameters = parameters
	return definition


func _test_cursed_runes() -> void:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["cursed_runes"]
	check("runas amaldiçoadas: prêmio é +300 pontos compartilhados e prazo de rede 90 s",
		definition.reward_kind == "points" and definition.reward_points == 300
		and definition.reward_label == "+300 pontos compartilhados"
		and definition.network_seconds == 90
		and int(definition.parameters.get("size", 0)) == 3)
	check("runas amaldiçoadas: seleção anti-repetição tem 20 tipos",
		PuzzleRegistry.ORDER.size() == 20 and "cursed_runes" in PuzzleRegistry.ORDER)
	# Fácil 3×3 em jogo; médio 4×4 e difícil 5×5 só por parâmetros.
	# Seeds 0–99: reproduzíveis, diversas, iniciais não resolvidas e
	# não triviais, solucionáveis pela solução (paridade) e pela
	# sequência de geração, reset restaura a inicial. A diversidade
	# do 3×3 tem teto combinatório (embaralhamento curto), por isso
	# o limiar menor que o dos tamanhos maiores.
	var difficulties: Array[Dictionary] = [
		{"name": "fácil 3×3", "parameters": {}, "size": 3,
			"min_dark": 3, "min_solution": 3, "min_layouts": 60},
		{"name": "médio 4×4", "parameters": {"size": 4,
			"scramble_moves": 8, "min_dark": 4, "min_solution": 4},
			"size": 4, "min_dark": 4, "min_solution": 4, "min_layouts": 90},
		{"name": "difícil 5×5", "parameters": {"size": 5,
			"scramble_moves": 12, "min_dark": 5, "min_solution": 6},
			"size": 5, "min_dark": 5, "min_solution": 6, "min_layouts": 90},
	]
	for difficulty: Dictionary in difficulties:
		var tuned: PuzzleDefinition = _cursed_definition(difficulty["parameters"])
		var ok: bool = true
		var layouts: Dictionary = {}
		for seed_value: int in 100:
			var session := CursedRunesSession.new(tuned, seed_value)
			var repeated := CursedRunesSession.new(tuned, seed_value)
			layouts[str(session.initial_cells)] = true
			ok = ok and session.size == int(difficulty["size"]) \
				and session.initial_cells == repeated.initial_cells \
				and session._solution == repeated._solution \
				and session._generation_moves == repeated._generation_moves
			ok = ok and not session.solved and not session.failed \
				and session.cells == session.initial_cells \
				and session.moves_used == 0 \
				and session.progress == session.lit_count() \
				and session.sequence_length() == session.size * session.size
			ok = ok and session.size * session.size - session.lit_count() \
				>= int(difficulty["min_dark"]) \
				and session._solution.size() >= int(difficulty["min_solution"])
			# Geração sem repetir a célula anterior (não cancela em
			# seguida) e solução = células de paridade ímpar.
			for i: int in range(1, session._generation_moves.size()):
				ok = ok and session._generation_moves[i] \
					!= session._generation_moves[i - 1]
			# Solução de geração (paridade) vence.
			for cell: int in session._solution:
				ok = ok and session.apply_action("toggle", {"cell": cell})
			ok = ok and session.solved \
				and session.lit_count() == session.size * session.size \
				and session.moves_used == session._solution.size()
			session.reset()
			ok = ok and not session.solved and session.moves_used == 0 \
				and session.cells == session.initial_cells
			# Repetir a sequência de geração também vence.
			var replay := CursedRunesSession.new(tuned, seed_value)
			for cell: int in replay._generation_moves:
				replay.apply_action("toggle", {"cell": cell})
			ok = ok and replay.solved
		check("runas amaldiçoadas %s: seeds 0–99 reproduzíveis, diversas, não resolvidas/triviais, solucionáveis e reset" % difficulty["name"],
			ok and layouts.size() > int(difficulty["min_layouts"]))
	# Bordas: canto alterna 3, borda 4, centro 5 — e só essas.
	var borders_ok: bool = true
	for board_size: int in [3, 4, 5]:
		borders_ok = borders_ok \
			and CursedRunesSession.affected_cells(0, board_size).size() == 3 \
			and CursedRunesSession.affected_cells(1, board_size).size() == 4 \
			and CursedRunesSession.affected_cells(
				(board_size / 2) * board_size + board_size / 2,
				board_size).size() == 5
	var session := CursedRunesSession.new(definition, 3)
	session.cells.fill(1)
	session.progress = 9
	borders_ok = borders_ok and session.apply_action("toggle", {"cell": 0})
	var dark_cells: Array[int] = []
	for i: int in session.cells.size():
		if session.cells[i] == 0:
			dark_cells.append(i)
	borders_ok = borders_ok and dark_cells == [0, 1, 3] and not session.solved
	# Alternar de volta acende tudo: vitória por qualquer sequência.
	borders_ok = borders_ok and session.apply_action("toggle", {"cell": 0}) \
		and session.solved and session.progress == 9
	check("runas amaldiçoadas: canto/borda/centro alternam 3/4/5 e só a cruz",
		borders_ok)
	# Comutatividade, toggle duplo e sequência alternativa.
	var first := CursedRunesSession.new(definition, 7)
	var second := CursedRunesSession.new(definition, 7)
	var trio: Array[int] = first._solution.slice(0, 3)
	for cell: int in trio:
		first.apply_action("toggle", {"cell": cell})
	for cell: int in [trio[2], trio[0], trio[1]]:
		second.apply_action("toggle", {"cell": cell})
	var commutative: bool = first.cells == second.cells
	first.reset()
	second.reset()
	for cell: int in first._solution:
		first.apply_action("toggle", {"cell": cell})
	var reversed_solution: Array[int] = second._solution.duplicate()
	reversed_solution.reverse()
	for cell: int in reversed_solution:
		second.apply_action("toggle", {"cell": cell})
	commutative = commutative and first.solved and second.solved
	var doubled := CursedRunesSession.new(definition, 7)
	doubled.apply_action("toggle", {"cell": 4})
	doubled.apply_action("toggle", {"cell": 4})
	var alternative := CursedRunesSession.new(definition, 7)
	var extra: int = -1
	for cell: int in 9:
		if cell not in alternative._solution:
			extra = cell
			break
	alternative.apply_action("toggle", {"cell": extra})
	for cell: int in alternative._solution:
		alternative.apply_action("toggle", {"cell": cell})
	alternative.apply_action("toggle", {"cell": extra})
	check("runas amaldiçoadas: ordem não importa, toggle duplo cancela e sequência alternativa vence",
		commutative and doubled.cells == doubled.initial_cells \
		and doubled.moves_used == 2 and not doubled.solved \
		and alternative.solved)
	# Entrada inválida por tipo/faixa/ação, sem alterar a grade.
	var guarded := CursedRunesSession.new(definition, 3)
	var before: Array[int] = guarded.cells.duplicate()
	check("runas amaldiçoadas: célula inválida recusada sem alterar",
		not guarded.apply_action("toggle", {"cell": -1})
		and not guarded.apply_action("toggle", {"cell": 9})
		and not guarded.apply_action("toggle", {"cell": []})
		and not guarded.apply_action("toggle", {"cell": "1"})
		and not guarded.apply_action("toggle", {"cell": 1.5})
		and not guarded.apply_action("toggle", {})
		and not guarded.apply_action("press", {"cell": 0})
		and guarded.cells == before and guarded.moves_used == 0)
	# Parâmetros extremos: tamanho limitado e fallback solucionável.
	var extreme := CursedRunesSession.new(_cursed_definition(
		{"size": 99, "scramble_moves": 1, "min_dark": 25,
		"min_solution": 25}), 0)
	var extreme_ok: bool = extreme.size == 5 and not extreme.solved
	for cell: int in extreme._solution:
		extreme.apply_action("toggle", {"cell": cell})
	extreme_ok = extreme_ok and extreme.solved
	var tiny := CursedRunesSession.new(_cursed_definition({"size": 1}), 0)
	check("runas amaldiçoadas: parâmetros limitados e fallback válido",
		extreme_ok and tiny.size == 3 and not tiny.solved)
	# Vista: prévia da cruz e selecionar → confirmar (toque sem hover).
	var view := CursedRunesView.new()
	add_child(view)
	view.set_board(CursedRunesSession.new(definition, 3).board_state())
	var emitted: Array[Dictionary] = []
	view.action_requested.connect(func(action: String, payload: Dictionary) -> void:
		emitted.append({"action": action, "payload": payload}))
	var view_ok: bool = view._selected == 4
	view._press_cell(0)
	view_ok = view_ok and emitted.is_empty() and view._selected == 0 \
		and view._tiles[0].preview == 2 and view._tiles[1].preview == 1 \
		and view._tiles[3].preview == 1 and view._tiles[4].preview == 0
	view._press_cell(0)
	view_ok = view_ok and emitted.size() == 1 \
		and emitted[0]["action"] == "toggle" \
		and int(emitted[0]["payload"]["cell"]) == 0 and view._selected == -1
	view._preview_cell(8)
	view_ok = view_ok and view._tiles[8].preview == 2 \
		and view._tiles[5].preview == 1 and view._tiles[7].preview == 1 \
		and emitted.size() == 1
	remove_child(view)
	view.free()
	check("runas amaldiçoadas: vista mostra a cruz e só confirma no segundo toque",
		view_ok)
	# Lifecycle em rede: seed/solução fora do JSON público,
	# concorrência serializada (toggles somam), reset, prazo e
	# recompensa única.
	var run := PuzzleRun.new(definition, "cursed-net", 42, true)
	var cursed: CursedRunesSession = run.session
	var public_state: Dictionary = run.public_state(Time.get_ticks_msec())
	var public_json: String = JSON.stringify(public_state)
	check("runas amaldiçoadas: seed, solução e geração ausentes do estado público",
		not public_json.contains("\"seed\":")
		and not public_json.contains("\"solution\"")
		and not public_json.contains("generation")
		and not public_state["board"].has("solution")
		and public_state["board"].has("cells")
		and int(public_state["length"]) == 9)
	var expected: Array[int] = cursed.initial_cells.duplicate()
	for cell: int in [cursed._solution[0], cursed._solution[1]]:
		for affected: int in CursedRunesSession.affected_cells(cell, cursed.size):
			expected[affected] ^= 1
	var actor_a: Dictionary = envelope(run, "toggle",
		{"cell": cursed._solution[0]})
	var actor_b: Dictionary = envelope(run, "toggle",
		{"cell": cursed._solution[1]})
	actor_b["revision"] = actor_a["revision"]
	check("runas amaldiçoadas: toggles concorrentes de dois jogadores somam",
		run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and run.dispatch(actor_b, 2, Time.get_ticks_msec()).is_empty()
		and cursed.cells == expected and cursed.moves_used == 2)
	check("runas amaldiçoadas: reset restaura a configuração inicial",
		run.dispatch(envelope(run, "reset", {}), 1,
			Time.get_ticks_msec()).is_empty()
		and cursed.cells == cursed.initial_cells and cursed.moves_used == 0
		and not cursed.solved)
	var deadline_run := PuzzleRun.new(definition, "cursed-deadline", 42, true)
	deadline_run.expire(deadline_run.deadline_msec)
	check("runas amaldiçoadas: prazo do servidor encerra sem prêmio",
		deadline_run.status == "FAILED"
		and not deadline_run.dispatch(envelope(deadline_run, "toggle",
			{"cell": (deadline_run.session as CursedRunesSession)._solution[0]}),
			1, Time.get_ticks_msec()).is_empty()
		and not deadline_run.take_reward())
	var reward_run := PuzzleRun.new(definition, "cursed-reward", 5, true)
	for action: Dictionary in solution_actions(reward_run.session):
		reward_run.dispatch(envelope(reward_run, action["action"], action["payload"]),
			1, Time.get_ticks_msec())
	check("runas amaldiçoadas: recompensa uma única vez",
		reward_run.status == "SOLVED" and reward_run.take_reward()
		and not reward_run.take_reward())


func _odd_definition(parameters: Dictionary) -> PuzzleDefinition:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["odd_piece"].duplicate(true)
	if not parameters.is_empty():
		definition.parameters = parameters
	return definition


## Unicidade da intrusa numa rodada gerada: exatamente uma peça
## viola o atributo da regra, e é a intrusa registrada; glifo +
## nome legíveis em todas; explicação em uma frase. No padrão
## alternado, só corrigir a intrusa restaura a alternância.
func _odd_round_ok(session: OddPieceSession, round_data: Dictionary) -> bool:
	var items: Array = round_data["items"]
	var odd_index: int = int(round_data["odd_index"])
	if items.size() != session.item_count or odd_index < 0 \
			or odd_index >= items.size():
		return false
	if str(round_data["family"]) not in OddPieceSession.FAMILIES:
		return false
	var explanation: String = str(round_data["explanation"])
	if explanation.is_empty() or explanation.count(".") != 1 \
			or not explanation.ends_with("."):
		return false
	var violators: Array[int] = []
	var glyphs: Array[String] = []
	for i: int in items.size():
		var entry: Dictionary = items[i]
		if str(entry["glyph"]).is_empty() or str(entry["name"]).is_empty():
			return false
		glyphs.append(str(entry["glyph"]))
		if entry["attr"] != entry["expected"]:
			violators.append(i)
	if violators != [odd_index]:
		return false
	# Fora do padrão alternado, glifos distintos no fácil (banco
	# maior que o conjunto): nenhuma peça se confunde com outra.
	if str(round_data["family"]) != "alternado" and session.item_count <= 6:
		var distinct: Dictionary = {}
		for glyph: String in glyphs:
			distinct[glyph] = true
		if distinct.size() != glyphs.size():
			return false
	if str(round_data["family"]) == "alternado":
		var symbols: Dictionary = {}
		for entry: Dictionary in items:
			symbols[str(entry["expected"])] = true
		if symbols.size() != 2:
			return false
		var restored: Array[int] = []
		for j: int in glyphs.size():
			var candidate: Array[String] = glyphs.duplicate()
			for symbol: String in symbols:
				if symbol != glyphs[j]:
					candidate[j] = symbol
			var alternating: bool = candidate[0] != candidate[1]
			for k: int in candidate.size():
				alternating = alternating and candidate[k] == candidate[k % 2]
			if alternating:
				restored.append(j)
		if restored != [odd_index]:
			return false
	return true


func _test_odd_piece() -> void:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["odd_piece"]
	check("peça intrusa: prêmio é +300 pontos compartilhados e prazo de rede 90 s",
		definition.reward_kind == "points" and definition.reward_points == 300
		and definition.reward_label == "+300 pontos compartilhados"
		and definition.network_seconds == 90
		and int(definition.parameters.get("rounds", 0)) == 3
		and int(definition.parameters.get("items", 0)) == 6)
	check("peça intrusa: seleção anti-repetição tem 20 tipos",
		PuzzleRegistry.ORDER.size() == 20 and "odd_piece" in PuzzleRegistry.ORDER
		and PuzzleRegistry.DEFINITIONS.size() == 19)
	# Fácil 3 rodadas × 6 peças em jogo; média/difícil só por
	# parâmetros (7–8 peças) e variante curta (2 rodadas × 5).
	# Seeds 0–99: reproduzíveis, diversas, intrusa única em todas
	# as rodadas/regras, família e regra sem repetir em seguida,
	# vitória acertando as rodadas e reset restaurando o início.
	var difficulties: Array[Dictionary] = [
		{"name": "fácil 3×6", "parameters": {}},
		{"name": "médio 3×7", "parameters": {"rounds": 3, "items": 7}},
		{"name": "difícil 3×8", "parameters": {"rounds": 3, "items": 8}},
		{"name": "curto 2×5", "parameters": {"rounds": 2, "items": 5}},
	]
	var families_seen: Dictionary = {}
	for difficulty: Dictionary in difficulties:
		var tuned: PuzzleDefinition = _odd_definition(difficulty["parameters"])
		var ok: bool = true
		var layouts: Dictionary = {}
		for seed_value: int in 100:
			var session := OddPieceSession.new(tuned, seed_value)
			var repeated := OddPieceSession.new(tuned, seed_value)
			session._ensure_round(5)
			repeated._ensure_round(5)
			ok = ok and str(session._round_cache) == str(repeated._round_cache) \
				and session._solution == repeated._solution \
				and not session.solved and not session.failed \
				and session.round_number == 1 and session.progress == 0 \
				and session.sequence_length() == session.rounds_needed
			var first_items: Array[String] = []
			for entry: Dictionary in session._round_cache[0]["items"]:
				first_items.append(str(entry["glyph"]) + ":" + str(entry["name"]))
			layouts["|".join(first_items) + "#" \
				+ str(session._round_cache[0]["odd_index"])] = true
			for i: int in session._round_cache.size():
				var round_data: Dictionary = session._round_cache[i]
				families_seen[str(round_data["family"])] = true
				ok = ok and _odd_round_ok(session, round_data)
				if i > 0:
					var previous: Dictionary = session._round_cache[i - 1]
					ok = ok and str(round_data["family"]) != str(previous["family"]) \
						and str(round_data["rule_id"]) != str(previous["rule_id"])
			# Vitória acertando as rodadas em sequência.
			var player := OddPieceSession.new(tuned, seed_value)
			var initial_board: Dictionary = player.board_state()
			for i: int in player.rounds_needed:
				ok = ok and player.apply_action("choose",
					{"item": player._solution[i], "round": i + 1})
			ok = ok and player.solved and player.progress == player.rounds_needed \
				and player.answers_used == player.rounds_needed \
				and player.mistakes == 0 and player.last_result == "correct"
			player.reset()
			ok = ok and not player.solved and player.progress == 0 \
				and player.round_number == 1 and player.answers_used == 0 \
				and player.mistakes == 0 \
				and player.board_state()["items"] == initial_board["items"]
		check("peça intrusa %s: seeds 0–99 reproduzíveis, diversas, intrusa única, sem repetir regra, vitória e reset" % difficulty["name"],
			ok and layouts.size() > 85)
	check("peça intrusa: banco curado cobre as cinco famílias de regras",
		families_seen.size() == OddPieceSession.FAMILIES.size()
		and OddPieceSession.FAMILIES.size() >= 4)
	# Erro: feedback explica a regra da rodada, progresso preservado,
	# rodada nova de outra família, tentativas/erros contados.
	var session := OddPieceSession.new(definition, 11)
	var first_rule: String = session._rule_text
	var first_family: String = session._family
	var wrong_item: int = (session._odd_index + 1) % session.item_count
	check("peça intrusa: erro explica a regra, avança a rodada e não trava",
		session.apply_action("choose", {"item": wrong_item, "round": 1})
		and session.feedback.contains(first_rule)
		and session.last_result == "wrong" and session.mistakes == 1
		and session.answers_used == 1 and session.progress == 0
		and session.round_number == 2 and session._family != first_family
		and not session.solved and not session.failed)
	# Acerto após erro mantém o caminho: vitória com rodada extra.
	var recovered := OddPieceSession.new(definition, 11)
	recovered.apply_action("choose", {"item": wrong_item, "round": 1})
	var recovered_ok: bool = true
	for i: int in recovered.rounds_needed:
		recovered._ensure_round(recovered.round_number - 1)
		recovered_ok = recovered_ok and recovered.apply_action("choose", {
			"item": int(recovered._round_cache[recovered.round_number - 1]["odd_index"]),
			"round": recovered.round_number})
	check("peça intrusa: vitória após erro, com acertos preservados",
		recovered_ok and recovered.solved and recovered.mistakes == 1
		and recovered.answers_used == recovered.rounds_needed + 1
		and recovered.feedback.contains("Você achou as 3 intrusas!"))
	# Entrada inválida por tipo/faixa/ação/rodada, sem alterar nada.
	var guarded := OddPieceSession.new(definition, 3)
	check("peça intrusa: resposta inválida recusada sem alterar",
		not guarded.apply_action("choose", {"item": -1, "round": 1})
		and not guarded.apply_action("choose", {"item": 6, "round": 1})
		and not guarded.apply_action("choose", {"item": [], "round": 1})
		and not guarded.apply_action("choose", {"item": "1", "round": 1})
		and not guarded.apply_action("choose", {"item": 1.5, "round": 1})
		and not guarded.apply_action("choose", {"round": 1})
		and not guarded.apply_action("choose", {"item": 0})
		and not guarded.apply_action("choose", {"item": 0, "round": []})
		and not guarded.apply_action("choose", {"item": 0, "round": 2})
		and not guarded.apply_action("press", {"item": 0, "round": 1})
		and guarded.round_number == 1 and guarded.answers_used == 0
		and guarded.progress == 0 and guarded.mistakes == 0)
	# Parâmetros extremos limitados à faixa da especificação.
	var extreme := OddPieceSession.new(_odd_definition(
		{"rounds": 99, "items": 99}), 0)
	var tiny := OddPieceSession.new(_odd_definition(
		{"rounds": 0, "items": 1}), 0)
	check("peça intrusa: parâmetros limitados (2–3 rodadas, 5–8 peças)",
		extreme.rounds_needed == 3 and extreme.item_count == 8
		and tiny.rounds_needed == 2 and tiny.item_count == 5
		and _odd_round_ok(extreme, extreme._round_cache[0])
		and _odd_round_ok(tiny, tiny._round_cache[0]))
	# Vista: glifo + número/nome por peça, toque emite a resposta da
	# rodada atual e a trava local ignora o toque duplo acidental.
	var view := OddPieceView.new()
	add_child(view)
	var view_session := OddPieceSession.new(definition, 42)
	view.set_board(view_session.board_state())
	var emitted: Array[Dictionary] = []
	view.action_requested.connect(func(action: String, payload: Dictionary) -> void:
		emitted.append({"action": action, "payload": payload}))
	var view_ok: bool = view._tiles.size() == view_session.item_count
	for i: int in view._tiles.size():
		var entry: Dictionary = view_session.board_state()["items"][i]
		view_ok = view_ok and view._glyph_labels[i].text == str(entry["glyph"]) \
			and view._name_labels[i].text == "%d · %s" % [i + 1, str(entry["name"])]
	view._press(2)
	view._press(3)
	view_ok = view_ok and emitted.size() == 1 \
		and emitted[0]["action"] == "choose" \
		and int(emitted[0]["payload"]["item"]) == 2 \
		and int(emitted[0]["payload"]["round"]) == 1
	view._ignore_until_msec = 0
	view_session.apply_action("choose",
		{"item": view_session._odd_index, "round": 1})
	view.set_board(view_session.board_state())
	view._press(0)
	view_ok = view_ok and emitted.size() == 2 \
		and int(emitted[1]["payload"]["round"]) == 2 \
		and view._status.text.contains("Acertos: 1 de 3") \
		and view._feedback.text.contains("Certo!")
	remove_child(view)
	view.free()
	check("peça intrusa: vista mostra glifo+nome, responde a rodada e trava toque duplo",
		view_ok)
	# Lifecycle em rede: alvo/regra/família/seed fora do JSON
	# público antes da resposta; depois do erro, o feedback traz a
	# regra da rodada encerrada, nunca a da rodada atual.
	var run := PuzzleRun.new(definition, "odd-net", 42, true)
	var odd: OddPieceSession = run.session
	var public_state: Dictionary = run.public_state(Time.get_ticks_msec())
	var public_json: String = JSON.stringify(public_state)
	var board_keys: Array = public_state["board"].keys()
	board_keys.sort()
	var item_keys_ok: bool = true
	for entry: Dictionary in public_state["board"]["items"]:
		var keys: Array = entry.keys()
		keys.sort()
		item_keys_ok = item_keys_ok and keys == ["glyph", "name"]
	check("peça intrusa: alvo, regra, família e seed ausentes do estado público",
		not public_json.contains("\"seed\"")
		and not public_json.contains("\"rule")
		and not public_json.contains("\"family\"")
		and not public_json.contains("\"odd_index\"")
		and not public_json.contains("\"odd\":")
		and not public_json.contains("\"target\"")
		and not public_json.contains(odd._rule_text)
		and not public_json.contains(odd._rule_id)
		and board_keys == ["answers_used", "feedback", "hits", "items",
			"last_result", "mistakes", "round", "rounds_needed"]
		and item_keys_ok
		and int(public_state["length"]) == 3)
	var answered_rule: String = odd._rule_text
	var wrong: int = (odd._odd_index + 1) % odd.item_count
	run.dispatch(envelope(run, "choose", {"item": wrong, "round": 1}),
		1, Time.get_ticks_msec())
	var after_json: String = JSON.stringify(
		run.public_state(Time.get_ticks_msec()))
	check("peça intrusa: após erro o feedback explica a regra encerrada, sem vazar a atual",
		after_json.contains(answered_rule)
		and not after_json.contains(odd._rule_text)
		and odd.round_number == 2 and odd.mistakes == 1)
	# Concorrência: a primeira resposta válida decide a rodada; a
	# segunda, da rodada encerrada, é recusada sem punir.
	var race := PuzzleRun.new(definition, "odd-race", 7, true)
	var race_odd: OddPieceSession = race.session
	var first_msg: Dictionary = envelope(race, "choose",
		{"item": race_odd._odd_index, "round": 1})
	var second_msg: Dictionary = envelope(race, "choose",
		{"item": (race_odd._odd_index + 1) % race_odd.item_count, "round": 1})
	second_msg["revision"] = first_msg["revision"]
	check("peça intrusa: primeira resposta decide a rodada, segunda é antiga",
		race.dispatch(first_msg, 1, Time.get_ticks_msec()).is_empty()
		and not race.dispatch(second_msg, 2, Time.get_ticks_msec()).is_empty()
		and race_odd.progress == 1 and race_odd.mistakes == 0
		and race_odd.answers_used == 1 and race_odd.round_number == 2)
	var race_wrong := PuzzleRun.new(definition, "odd-race-wrong", 7, true)
	var race_wrong_odd: OddPieceSession = race_wrong.session
	var wrong_first: Dictionary = envelope(race_wrong, "choose", {
		"item": (race_wrong_odd._odd_index + 1) % race_wrong_odd.item_count,
		"round": 1})
	var correct_second: Dictionary = envelope(race_wrong, "choose",
		{"item": race_wrong_odd._odd_index, "round": 1})
	correct_second["revision"] = wrong_first["revision"]
	check("peça intrusa: erro primeiro também decide; acerto antigo não conta",
		race_wrong.dispatch(wrong_first, 1, Time.get_ticks_msec()).is_empty()
		and not race_wrong.dispatch(correct_second, 2,
			Time.get_ticks_msec()).is_empty()
		and race_wrong_odd.progress == 0 and race_wrong_odd.mistakes == 1
		and race_wrong_odd.answers_used == 1)
	# Reset pela rede restaura a sequência inicial da seed.
	check("peça intrusa: reset restaura a primeira rodada",
		race.dispatch(envelope(race, "reset", {}), 1,
			Time.get_ticks_msec()).is_empty()
		and race_odd.round_number == 1 and race_odd.progress == 0
		and race_odd.answers_used == 0 and not race_odd.solved)
	# Prazo do servidor e recompensa única.
	var deadline_run := PuzzleRun.new(definition, "odd-deadline", 42, true)
	deadline_run.expire(deadline_run.deadline_msec)
	check("peça intrusa: prazo do servidor encerra sem prêmio",
		deadline_run.status == "FAILED"
		and not deadline_run.dispatch(envelope(deadline_run, "choose", {
			"item": (deadline_run.session as OddPieceSession)._odd_index,
			"round": 1}), 1, Time.get_ticks_msec()).is_empty()
		and not deadline_run.take_reward())
	var reward_run := PuzzleRun.new(definition, "odd-reward", 5, true)
	for action: Dictionary in solution_actions(reward_run.session):
		reward_run.dispatch(envelope(reward_run, action["action"], action["payload"]),
			1, Time.get_ticks_msec())
	check("peça intrusa: recompensa uma única vez",
		reward_run.status == "SOLVED" and reward_run.take_reward()
		and not reward_run.take_reward())


func _symmetric_definition(parameters: Dictionary) -> PuzzleDefinition:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["symmetric_crown"].duplicate(true)
	if not parameters.is_empty():
		definition.parameters = parameters
	return definition


func _test_symmetric_crown() -> void:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["symmetric_crown"]
	check("coroa simétrica: prêmio é escolha da próxima peça e prazo de rede 90 s",
		definition.reward_kind == "choose_next" and definition.reward_points == 0
		and definition.reward_label == "Escolha a próxima peça entre até 3 da sua fila"
		and definition.network_seconds == 90
		and int(definition.parameters.get("columns", 0)) == 4
		and int(definition.parameters.get("rows", 0)) == 4)
	check("coroa simétrica: seleção anti-repetição tem 20 tipos",
		PuzzleRegistry.ORDER.size() == 20 and "symmetric_crown" in PuzzleRegistry.ORDER
		and PuzzleRegistry.DEFINITIONS.size() == 19)
	# Fácil 4×4 (eixo sorteado) em jogo; médio irregular, difícil
	# dois eixos com setas orientadas e eixo central ímpar só por
	# parâmetros. Seeds 0–99: reproduzíveis, diversas, início não
	# resolvido/não trivial com células já certas, solução é o
	# espelho exato da referência, vitória alternando e reset.
	var difficulties: Array[Dictionary] = [
		{"name": "fácil 4×4", "parameters": {}, "min_wrong": 4},
		{"name": "médio irregular 6×4", "parameters": {"columns": 6,
			"rows": 4, "axis": "vertical", "symbols": 3,
			"irregular": true, "min_wrong": 6, "min_filled": 4},
			"min_wrong": 6},
		{"name": "difícil dois eixos orientado 6×6", "parameters": {
			"columns": 6, "rows": 6, "axis": "both", "symbols": 2,
			"oriented": true, "min_wrong": 5, "min_filled": 4},
			"min_wrong": 5},
		{"name": "eixo central 5×4", "parameters": {"columns": 5,
			"rows": 4, "axis": "vertical", "symbols": 2,
			"min_wrong": 4, "min_filled": 3}, "min_wrong": 4},
	]
	var easy_axes: Dictionary = {}
	for difficulty: Dictionary in difficulties:
		var tuned: PuzzleDefinition = _symmetric_definition(difficulty["parameters"])
		var ok: bool = true
		var layouts: Dictionary = {}
		for seed_value: int in 100:
			var session := SymmetricCrownSession.new(tuned, seed_value)
			var repeated := SymmetricCrownSession.new(tuned, seed_value)
			layouts[session.axis + str(session.initial_cells)] = true
			if difficulty["name"] == "fácil 4×4":
				easy_axes[session.axis] = true
			ok = ok and session.axis == repeated.axis \
				and session.initial_cells == repeated.initial_cells \
				and session._solution == repeated._solution \
				and session.cells == session.initial_cells \
				and not session.solved and not session.failed \
				and session.moves_used == 0 \
				and session.progress == session.correct_count() \
				and session.sequence_length() == session.editable_total()
			var wrong: int = session.editable_total() - session.correct_count()
			ok = ok and wrong >= int(difficulty["min_wrong"]) \
				and session.correct_count() >= 1
			# Invariante do espelho: solução editável = reflexão da
			# correspondente; fixas já nascem certas; fora da figura
			# é simétrico e nunca editável.
			for cell: int in session.cells.size():
				var mirror: int = SymmetricCrownSession.mirror_cell(
					cell, session.columns, session.rows, session.axis)
				ok = ok and (session.cells[cell] == SymmetricCrownSession.INACTIVE) \
					== (session.cells[mirror] == SymmetricCrownSession.INACTIVE)
				if session.editable[cell] == 1:
					ok = ok and session._solution[cell] == \
						SymmetricCrownSession.reflect_symbol(
							session._solution[mirror], session.axis)
				elif session.cells[cell] != SymmetricCrownSession.INACTIVE:
					ok = ok and session.cells[cell] == session._solution[cell]
			# Vitória alternando só as células erradas.
			for action: Dictionary in solution_actions(session):
				ok = ok and session.apply_action(action["action"], action["payload"])
			ok = ok and session.solved \
				and session.progress == session.editable_total() \
				and session.cells == session._solution
			session.reset()
			ok = ok and not session.solved and session.moves_used == 0 \
				and session.cells == session.initial_cells
		check("coroa simétrica %s: seeds 0–99 reproduzíveis, diversas, espelho exato, vitória e reset" % difficulty["name"],
			ok and layouts.size() > 90)
	check("coroa simétrica: fácil sorteia eixo vertical e horizontal",
		easy_axes.has("vertical") and easy_axes.has("horizontal"))
	# Símbolo orientado: seta inverte no eixo da reflexão e só nele;
	# formas simétricas nunca mudam.
	check("coroa simétrica: seta espelhada inverte o sentido no eixo",
		SymmetricCrownSession.reflect_symbol(4, "vertical") == 5
		and SymmetricCrownSession.reflect_symbol(5, "vertical") == 4
		and SymmetricCrownSession.reflect_symbol(6, "vertical") == 6
		and SymmetricCrownSession.reflect_symbol(6, "horizontal") == 7
		and SymmetricCrownSession.reflect_symbol(7, "horizontal") == 6
		and SymmetricCrownSession.reflect_symbol(4, "horizontal") == 4
		and SymmetricCrownSession.reflect_symbol(4, "both") == 5
		and SymmetricCrownSession.reflect_symbol(6, "both") == 7
		and SymmetricCrownSession.reflect_symbol(1, "both") == 1
		and SymmetricCrownSession.reflect_symbol(0, "vertical") == 0)
	# Bordas: cantos espelham nos cantos opostos do eixo.
	check("coroa simétrica: bordas e cantos espelham certo",
		SymmetricCrownSession.mirror_cell(0, 4, 4, "vertical") == 3
		and SymmetricCrownSession.mirror_cell(12, 4, 4, "vertical") == 15
		and SymmetricCrownSession.mirror_cell(0, 4, 4, "horizontal") == 12
		and SymmetricCrownSession.mirror_cell(3, 4, 4, "horizontal") == 15
		and SymmetricCrownSession.mirror_cell(0, 4, 4, "both") == 15
		and SymmetricCrownSession.mirror_cell(2, 5, 4, "vertical") == 2)
	# Toque alterna na ordem da paleta e volta ao início.
	var cycling := SymmetricCrownSession.new(definition, 3)
	var editable_cell: int = cycling.editable.find(1)
	var start_value: int = cycling.cells[editable_cell]
	var cycle_ok: bool = true
	for turn: int in cycling.palette.size():
		cycle_ok = cycle_ok and cycling.apply_action("cycle", {"cell": editable_cell})
	check("coroa simétrica: toque percorre vazio/losango/estrela e volta",
		cycle_ok and cycling.cells[editable_cell] == start_value
		and cycling.moves_used == cycling.palette.size())
	# Célula fixa, linha central do eixo, fora da figura e entrada
	# inválida recusam sem alterar nada.
	var guarded := SymmetricCrownSession.new(definition, 3)
	var fixed_cell: int = guarded.editable.find(0)
	var before: Array[int] = guarded.cells.duplicate()
	var central := SymmetricCrownSession.new(_symmetric_definition(
		{"columns": 5, "rows": 4, "axis": "vertical"}), 3)
	var irregular_session: SymmetricCrownSession = null
	for seed_value: int in 100:
		var candidate := SymmetricCrownSession.new(_symmetric_definition(
			{"columns": 6, "rows": 4, "axis": "vertical", "symbols": 3,
			"irregular": true, "min_wrong": 6, "min_filled": 4}), seed_value)
		if candidate.cells.has(SymmetricCrownSession.INACTIVE):
			irregular_session = candidate
			break
	check("coroa simétrica: fixa, eixo central, fora da figura e inválida recusados",
		not guarded.apply_action("cycle", {"cell": fixed_cell})
		and not guarded.apply_action("cycle", {"cell": -1})
		and not guarded.apply_action("cycle", {"cell": 16})
		and not guarded.apply_action("cycle", {"cell": []})
		and not guarded.apply_action("cycle", {"cell": "1"})
		and not guarded.apply_action("cycle", {"cell": 1.5})
		and not guarded.apply_action("cycle", {})
		and not guarded.apply_action("toggle", {"cell": editable_cell})
		and guarded.cells == before and guarded.moves_used == 0
		and central.editable[2] == 0
		and not central.apply_action("cycle", {"cell": 2})
		and irregular_session != null
		and not irregular_session.apply_action("cycle",
			{"cell": irregular_session.cells.find(SymmetricCrownSession.INACTIVE)}))
	# Parâmetros extremos limitados, com fallback solucionável.
	var extreme := SymmetricCrownSession.new(_symmetric_definition(
		{"columns": 99, "rows": 1, "axis": "diagonal", "symbols": 99,
		"min_wrong": 99, "min_filled": 99}), 0)
	var extreme_ok: bool = extreme.columns == 6 and extreme.rows == 4 \
		and extreme.axis in ["vertical", "horizontal"] \
		and extreme.palette.size() == 4 and not extreme.solved
	for action: Dictionary in solution_actions(extreme):
		extreme.apply_action(action["action"], action["payload"])
	extreme_ok = extreme_ok and extreme.solved
	var tiny := SymmetricCrownSession.new(_symmetric_definition(
		{"columns": 1, "rows": 1, "symbols": 0}), 0)
	check("coroa simétrica: parâmetros limitados e fallback válido",
		extreme_ok and tiny.columns == 4 and tiny.rows == 4
		and tiny.palette == [0, 1] and not tiny.solved)
	# Vista: eixo e contornos distinguem referência de editável,
	# legenda traz glifo+nome e só editável emite intenção.
	var view := SymmetricCrownView.new()
	add_child(view)
	var view_session := SymmetricCrownSession.new(definition, 42)
	view.set_board(view_session.board_state())
	var emitted: Array[Dictionary] = []
	view.action_requested.connect(func(action: String, payload: Dictionary) -> void:
		emitted.append({"action": action, "payload": payload}))
	var view_ok: bool = view._tiles.size() == 16 \
		and view._status.text.contains("Eixo") \
		and view._status.text.contains("Células certas:") \
		and view._legend.text.contains("◆ losango") \
		and view._legend.text.contains("★ estrela")
	for cell: int in 16:
		if view_session.editable[cell] == 1:
			view_ok = view_ok and not view._tiles[cell].disabled \
				and view._tiles[cell].preview == 1
		else:
			view_ok = view_ok and view._tiles[cell].disabled
	view._press_cell(view_session.editable.find(0))
	view_ok = view_ok and emitted.is_empty()
	view._press_cell(view_session.editable.find(1))
	view_ok = view_ok and emitted.size() == 1 \
		and emitted[0]["action"] == "cycle" \
		and int(emitted[0]["payload"]["cell"]) == view_session.editable.find(1)
	var oriented_session := SymmetricCrownSession.new(_symmetric_definition(
		{"columns": 4, "rows": 4, "axis": "vertical", "oriented": true}), 5)
	view.set_board(oriented_session.board_state())
	view_ok = view_ok and view._legend.text.contains("inverte o sentido") \
		and view._legend.text.contains("▶")
	remove_child(view)
	view.free()
	check("coroa simétrica: vista mostra eixo, contorno editável, glifo+nome e regra da seta",
		view_ok)
	# Lifecycle em rede: seed/solução fora do JSON público,
	# concorrência serializada, reset, prazo e recompensa única.
	var run := PuzzleRun.new(definition, "symmetric-net", 42, true)
	var crown: SymmetricCrownSession = run.session
	var public_state: Dictionary = run.public_state(Time.get_ticks_msec())
	var public_json: String = JSON.stringify(public_state)
	var board_keys: Array = public_state["board"].keys()
	board_keys.sort()
	check("coroa simétrica: seed e solução ausentes do estado público",
		not public_json.contains("\"seed\"")
		and not public_json.contains("\"solution\"")
		and not public_json.contains("\"target\"")
		and not public_json.contains("\"expected\"")
		and not public_json.contains("\"initial\"")
		and board_keys == ["axis", "cells", "columns", "correct_count",
			"editable", "feedback", "moves_used", "oriented", "palette",
			"rows", "total"]
		and int(public_state["length"]) == crown.editable_total())
	var shared_cell: int = crown.editable.find(1)
	var shared_start: int = crown.cells[shared_cell]
	var actor_a: Dictionary = envelope(run, "cycle", {"cell": shared_cell})
	var actor_b: Dictionary = envelope(run, "cycle", {"cell": shared_cell})
	actor_b["revision"] = actor_a["revision"]
	var expected_value: int = crown.palette[
		(crown.palette.find(shared_start) + 2) % crown.palette.size()]
	check("coroa simétrica: toques concorrentes na mesma célula somam",
		run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and run.dispatch(actor_b, 2, Time.get_ticks_msec()).is_empty()
		and crown.cells[shared_cell] == expected_value
		and crown.moves_used == 2)
	check("coroa simétrica: reset restaura a figura inicial",
		run.dispatch(envelope(run, "reset", {}), 1,
			Time.get_ticks_msec()).is_empty()
		and crown.cells == crown.initial_cells and crown.moves_used == 0
		and not crown.solved)
	var deadline_run := PuzzleRun.new(definition, "symmetric-deadline", 42, true)
	deadline_run.expire(deadline_run.deadline_msec)
	check("coroa simétrica: prazo do servidor encerra sem prêmio",
		deadline_run.status == "FAILED"
		and not deadline_run.dispatch(envelope(deadline_run, "cycle",
			{"cell": (deadline_run.session as SymmetricCrownSession).editable.find(1)}),
			1, Time.get_ticks_msec()).is_empty()
		and not deadline_run.take_reward())
	var reward_run := PuzzleRun.new(definition, "symmetric-reward", 5, true)
	for action: Dictionary in solution_actions(reward_run.session):
		reward_run.dispatch(envelope(reward_run, action["action"], action["payload"]),
			1, Time.get_ticks_msec())
	check("coroa simétrica: recompensa uma única vez",
		reward_run.status == "SOLVED" and reward_run.take_reward()
		and not reward_run.take_reward())


func _shadow_definition(parameters: Dictionary) -> PuzzleDefinition:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["shadow_portals"].duplicate(true)
	if not parameters.is_empty():
		definition.parameters = parameters
	return definition


func _test_shadow_portals() -> void:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["shadow_portals"]
	check("portal das sombras: prêmio +300 e prazo de rede 90 s",
		definition.reward_kind == "points" and definition.reward_points == 300
		and definition.reward_label == "+300 pontos compartilhados"
		and definition.network_seconds == 90
		and int(definition.parameters.get("columns", 0)) == 5
		and int(definition.parameters.get("rows", 0)) == 5
		and int(definition.parameters.get("pairs", 0)) == 3)
	check("portal das sombras: seleção anti-repetição tem 20 tipos",
		PuzzleRegistry.ORDER.size() == 20 and "shadow_portals" in PuzzleRegistry.ORDER
		and PuzzleRegistry.DEFINITIONS.size() == 19)
	# Fácil 5×5/3 pares em jogo; médio 6×6/5 pares e difícil 7×6/5
	# pares com obstáculos só por parâmetros. Seeds 0–99:
	# reproduzíveis, diversas, extremos distintos e distantes,
	# caminhos-solução disjuntos sem tocar obstáculo (logo existe
	# solução sem cruzamento), vitória desenhando e reset. Preencher
	# a grade não é objetivo: a vitória chega com células livres.
	var difficulties: Array[Dictionary] = [
		{"name": "fácil 5×5/3 pares", "parameters": {}, "obstacles": 0},
		{"name": "médio 6×6/5 pares", "parameters": {"columns": 6,
			"rows": 6, "pairs": 5, "obstacles": 0, "min_path": 4,
			"max_path": 6}, "obstacles": 0},
		{"name": "difícil 7×6/5 pares com pedras", "parameters": {
			"columns": 7, "rows": 6, "pairs": 5, "obstacles": 4,
			"min_path": 4, "max_path": 7}, "obstacles": 4},
	]
	for difficulty: Dictionary in difficulties:
		var tuned: PuzzleDefinition = _shadow_definition(difficulty["parameters"])
		var ok: bool = true
		var layouts: Dictionary = {}
		for seed_value: int in 100:
			var session := ShadowPortalsSession.new(tuned, seed_value)
			var repeated := ShadowPortalsSession.new(tuned, seed_value)
			layouts[str(session.portal_ends) + str(session.obstacles)] = true
			ok = ok and session.portal_ends == repeated.portal_ends \
				and session.obstacles == repeated.obstacles \
				and str(session._solution_paths) == str(repeated._solution_paths) \
				and not session.solved and not session.failed \
				and session.active_pair == -1 and session.moves_used == 0 \
				and session.progress == 0 \
				and session.sequence_length() == session.pairs_count \
				and session.obstacles.count(1) == int(difficulty["obstacles"])
			var ends_seen: Dictionary = {}
			var reserved: Dictionary = {}
			for pair: int in session.pairs_count:
				var first: int = session.portal_ends[pair * 2]
				var last: int = session.portal_ends[pair * 2 + 1]
				var a: Vector2i = session.cell_pos(first)
				var b: Vector2i = session.cell_pos(last)
				ok = ok and first != last \
					and absi(a.x - b.x) + absi(a.y - b.y) >= 3 \
					and not ends_seen.has(first) and not ends_seen.has(last) \
					and session.obstacles[first] == 0 \
					and session.obstacles[last] == 0 \
					and (session.paths[pair] as Array) == [first]
				ends_seen[first] = true
				ends_seen[last] = true
				var path: Array = session._solution_paths[pair]
				ok = ok and int(path[0]) == first \
					and int(path[path.size() - 1]) == last
				for i: int in path.size():
					var cell: int = int(path[i])
					ok = ok and not reserved.has(cell) \
						and session.obstacles[cell] == 0 \
						and (session.portal_pair[cell] < 0
							or session.portal_pair[cell] == pair)
					if i > 0:
						ok = ok and session.are_adjacent(
							int(path[i - 1]), cell)
					reserved[cell] = true
			for action: Dictionary in solution_actions(session):
				ok = ok and session.apply_action(action["action"], action["payload"])
			ok = ok and session.solved \
				and session.progress == session.pairs_count \
				and session.connected_count() == session.pairs_count
			session.reset()
			ok = ok and not session.solved and session.active_pair == -1 \
				and session.moves_used == 0 and session.progress == 0
		check("portal das sombras %s: seeds 0–99 reproduzíveis, diversas, solução sem cruzamento, vitória e reset" % difficulty["name"],
			ok and layouts.size() > 90)
	# Tabuleiro manual (white-box) para as regras de ocupação:
	# par0 ◆ 0↔12, par1 ★ 4↔20, par2 ● 24↔18, pedra em 6.
	var manual := ShadowPortalsSession.new(definition, 3)
	manual.portal_ends = [0, 12, 4, 20, 24, 18]
	manual.portal_pair.fill(-1)
	for pair: int in 3:
		manual.portal_pair[manual.portal_ends[pair * 2]] = pair
		manual.portal_pair[manual.portal_ends[pair * 2 + 1]] = pair
	manual.obstacles.fill(0)
	manual.obstacles[6] = 1
	manual.reset()
	# Selecionar, trocar a origem para o outro extremo e recusar
	# repetição, célula sem portal e entrada inválida.
	check("portal das sombras: selecionar troca origem e recusa inválida",
		manual.apply_action("select", {"cell": 0})
		and manual.active_pair == 0
		and not manual.apply_action("select", {"cell": 0})
		and manual.apply_action("select", {"cell": 12})
		and (manual.paths[0] as Array) == [12]
		and not manual.apply_action("select", {"cell": 12})
		and manual.apply_action("select", {"cell": 0})
		and (manual.paths[0] as Array) == [0]
		and not manual.apply_action("select", {"cell": 1})
		and not manual.apply_action("select", {"cell": -1})
		and not manual.apply_action("select", {"cell": 25})
		and not manual.apply_action("select", {"cell": []})
		and not manual.apply_action("select", {"cell": "0"})
		and not manual.apply_action("select", {"cell": 0.5})
		and not manual.apply_action("select", {})
		and not manual.apply_action("toggle", {"cell": 0}))
	# Desenhar: vizinha livre entra; pedra, salto, fora e o próprio
	# caminho recusam sem alterar nada.
	check("portal das sombras: pedra, salto e próprio caminho recusados",
		manual.apply_action("extend", {"cell": 5})
		and not manual.apply_action("extend", {"cell": 6})
		and not manual.apply_action("extend", {"cell": 15})
		and not manual.apply_action("extend", {"cell": 0})
		and not manual.apply_action("extend", {"cell": -5})
		and not manual.apply_action("extend", {"cell": "10"})
		and (manual.paths[0] as Array) == [0, 5]
		and manual.moves_used == 1)
	# Desfazer segmento a segmento e limpar o par.
	check("portal das sombras: desfazer e limpar devolvem à origem",
		manual.apply_action("extend", {"cell": 10})
		and manual.apply_action("undo", {})
		and (manual.paths[0] as Array) == [0, 5]
		and manual.apply_action("clear", {})
		and (manual.paths[0] as Array) == [0]
		and not manual.apply_action("undo", {})
		and not manual.apply_action("clear", {}))
	# Conectar o par0 (0-1-2-7-12): conectado não estende além do
	# portal; desfazer o fecho desconecta e refazer reconecta.
	var connect_ok: bool = true
	for cell: int in [1, 2, 7, 12]:
		connect_ok = connect_ok and manual.apply_action("extend", {"cell": cell})
	check("portal das sombras: conectar, não passar do portal, desfazer fecho",
		connect_ok and manual.pair_connected(0) and manual.progress == 1
		and not manual.solved
		and not manual.apply_action("extend", {"cell": 13})
		and manual.apply_action("undo", {})
		and not manual.pair_connected(0) and manual.progress == 0
		and manual.apply_action("extend", {"cell": 12})
		and manual.pair_connected(0))
	# Cruzamento e par incorreto: o par1 (4-3-8) não entra no caminho
	# do par0 (7) nem no portal do par2 (18, vizinho de 13).
	check("portal das sombras: cruzar caminho e portal alheio recusados",
		manual.apply_action("select", {"cell": 4})
		and manual.apply_action("extend", {"cell": 3})
		and manual.apply_action("extend", {"cell": 8})
		and not manual.apply_action("extend", {"cell": 7})
		and manual.apply_action("extend", {"cell": 13})
		and not manual.apply_action("extend", {"cell": 18})
		and not manual.apply_action("extend", {"cell": 12})
		and (manual.paths[1] as Array) == [4, 3, 8, 13])
	manual.reset()
	check("portal das sombras: reset limpa caminhos e seleção",
		manual.active_pair == -1 and manual.progress == 0
		and (manual.paths[0] as Array) == [0]
		and (manual.paths[1] as Array) == [4]
		and not manual.apply_action("extend", {"cell": 1})
		and not manual.apply_action("undo", {}))
	# Parâmetros extremos limitados, com fallback solucionável.
	var extreme := ShadowPortalsSession.new(_shadow_definition(
		{"columns": 99, "rows": 1, "pairs": 99, "obstacles": 99,
		"min_path": 99, "max_path": 99}), 0)
	var extreme_ok: bool = extreme.columns == 7 and extreme.rows == 5 \
		and extreme.pairs_count == 5 and not extreme.solved
	for action: Dictionary in solution_actions(extreme):
		extreme.apply_action(action["action"], action["payload"])
	extreme_ok = extreme_ok and extreme.solved
	var tiny := ShadowPortalsSession.new(_shadow_definition(
		{"columns": 1, "rows": 1, "pairs": 0}), 0)
	check("portal das sombras: parâmetros limitados e fallback válido",
		extreme_ok and tiny.columns == 5 and tiny.rows == 5 \
		and tiny.pairs_count == 3 and not tiny.solved)
	# Vista: portal com glifo+número, legenda com nome, toque-a-toque,
	# arraste interpolado e teclado emitem só intenções.
	var view := ShadowPortalsView.new()
	add_child(view)
	var view_session := ShadowPortalsSession.new(definition, 42)
	view.set_board(view_session.board_state())
	var emitted: Array[Dictionary] = []
	view.action_requested.connect(func(action: String, payload: Dictionary) -> void:
		emitted.append({"action": action, "payload": payload}))
	var first_end: int = view_session.portal_ends[0]
	var view_ok: bool = view._tiles.size() == 25 \
		and view._status.text.contains("Portais conectados: 0 de 3") \
		and view._legend.text.contains("◆1 losango") \
		and view._legend.text.contains("▣ pedra") \
		and view._tiles[first_end].text == "◆1" \
		and view._undo_button.disabled
	view._press_cell(first_end)
	view_ok = view_ok and emitted.size() == 1 \
		and emitted[0]["action"] == "select" \
		and int(emitted[0]["payload"]["cell"]) == first_end
	view_session.apply_action("select", {"cell": first_end})
	view.set_board(view_session.board_state())
	var next_cell: int = int((view_session._solution_paths[0] as Array)[1])
	view._press_cell(next_cell)
	view_ok = view_ok and emitted.size() == 2 \
		and emitted[1]["action"] == "extend" \
		and int(emitted[1]["payload"]["cell"]) == next_cell
	# Arraste que pula duas células emite os dois segmentos em ordem.
	emitted.clear()
	view._drag_cell = first_end
	var drag_target: int = first_end + 2 * view_session.columns
	if drag_target >= 25:
		drag_target = first_end - 2 * view_session.columns
	view._drag_to(drag_target)
	view_ok = view_ok and emitted.size() == 2 \
		and emitted.all(func(e: Dictionary) -> bool: return e["action"] == "extend")
	# Teclado: número seleciona o par, Z desfaz.
	emitted.clear()
	view_ok = view_ok and view._handle_key(KEY_2) \
		and emitted.size() == 1 and emitted[0]["action"] == "select" \
		and int(emitted[0]["payload"]["cell"]) == view_session.portal_ends[2] \
		and view._handle_key(KEY_Z) \
		and emitted[1]["action"] == "undo"
	remove_child(view)
	view.free()
	check("portal das sombras: vista glifo+número, toque-a-toque, arraste e teclado",
		view_ok)
	# Lifecycle em rede: seed/solução fora do JSON público,
	# concorrência serializada, reset, prazo e recompensa única.
	var run := PuzzleRun.new(definition, "shadow-net", 42, true)
	var portals: ShadowPortalsSession = run.session
	var public_state: Dictionary = run.public_state(Time.get_ticks_msec())
	var public_json: String = JSON.stringify(public_state)
	var board_keys: Array = public_state["board"].keys()
	board_keys.sort()
	check("portal das sombras: seed e solução ausentes do estado público",
		not public_json.contains("\"seed\"")
		and not public_json.contains("\"solution\"")
		and not public_json.contains("\"target\"")
		and not public_json.contains("\"expected\"")
		and not public_json.contains("\"initial\"")
		and board_keys == ["active_pair", "columns", "connected_count",
			"feedback", "moves_used", "obstacles", "pairs", "rows", "total"]
		and int(public_state["length"]) == portals.pairs_count)
	# Dois atores com a mesma revisão estendem para a mesma célula:
	# o primeiro entra, o segundo é recusado sem duplicar o segmento;
	# segmentos seguintes de atores diferentes somam na ordem.
	var solution0: Array = portals._solution_paths[0]
	run.dispatch(envelope(run, "select", {"cell": int(solution0[0])}),
		1, Time.get_ticks_msec())
	var actor_a: Dictionary = envelope(run, "extend",
		{"cell": int(solution0[1])})
	var actor_b: Dictionary = envelope(run, "extend",
		{"cell": int(solution0[1])})
	actor_b["revision"] = actor_a["revision"]
	var actor_c: Dictionary = envelope(run, "extend",
		{"cell": int(solution0[2])})
	actor_c["revision"] = actor_a["revision"]
	check("portal das sombras: concorrência serializada sem cruzar",
		run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and not run.dispatch(actor_b, 2, Time.get_ticks_msec()).is_empty()
		and run.dispatch(actor_c, 2, Time.get_ticks_msec()).is_empty()
		and (portals.paths[0] as Array).size() == 3
		and portals.moves_used == 2)
	check("portal das sombras: reset restaura tabuleiro inicial",
		run.dispatch(envelope(run, "reset", {}), 1,
			Time.get_ticks_msec()).is_empty()
		and portals.active_pair == -1 and portals.moves_used == 0
		and not portals.solved)
	var deadline_run := PuzzleRun.new(definition, "shadow-deadline", 42, true)
	deadline_run.expire(deadline_run.deadline_msec)
	check("portal das sombras: prazo do servidor encerra sem prêmio",
		deadline_run.status == "FAILED"
		and not deadline_run.dispatch(envelope(deadline_run, "select",
			{"cell": (deadline_run.session as ShadowPortalsSession).portal_ends[0]}),
			1, Time.get_ticks_msec()).is_empty()
		and not deadline_run.take_reward())
	var reward_run := PuzzleRun.new(definition, "shadow-reward", 5, true)
	for action: Dictionary in solution_actions(reward_run.session):
		reward_run.dispatch(envelope(reward_run, action["action"], action["payload"]),
			1, Time.get_ticks_msec())
	check("portal das sombras: recompensa uma única vez",
		reward_run.status == "SOLVED" and reward_run.take_reward()
		and not reward_run.take_reward())


func _gravity_definition(parameters: Dictionary) -> PuzzleDefinition:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["lost_gravity"].duplicate(true)
	if not parameters.is_empty():
		definition.parameters = parameters
	return definition


func _test_lost_gravity() -> void:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["lost_gravity"]
	check("gravidade perdida: prêmio +300 e prazo de rede 90 s",
		definition.reward_kind == "points" and definition.reward_points == 300
		and definition.reward_label == "+300 pontos compartilhados"
		and definition.network_seconds == 90
		and int(definition.parameters.get("columns", 0)) == 6
		and int(definition.parameters.get("rows", 0)) == 5
		and int(definition.parameters.get("move_limit_percent", -1)) == 0)
	check("gravidade perdida: seleção anti-repetição tem 20 tipos",
		PuzzleRegistry.ORDER.size() == 20 and "lost_gravity" in PuzzleRegistry.ORDER
		and PuzzleRegistry.DEFINITIONS.size() == 19)
	# Fácil 6×5 sem limite em jogo; médio 7×6 e difícil 7×6 com
	# limite de mudanças só por parâmetros. Seeds 0–99: reproduzíveis,
	# diversas, solução BFS dentro da faixa (nem trivial nem longa),
	# vitória deslizando e reset.
	var difficulties: Array[Dictionary] = [
		{"name": "fácil 6×5 sem limite", "parameters": {},
			"walls": 6, "pits": 1, "min": 3, "max": 8, "limit": false},
		{"name": "médio 7×6", "parameters": {"columns": 7, "rows": 6,
			"walls": 9, "pits": 2, "min_solution": 4, "max_solution": 9,
			"move_limit_percent": 0},
			"walls": 9, "pits": 2, "min": 4, "max": 9, "limit": false},
		{"name": "difícil 7×6 com limite", "parameters": {"columns": 7,
			"rows": 6, "walls": 11, "pits": 3, "min_solution": 4,
			"max_solution": 10, "move_limit_percent": 150,
			"move_limit_bonus": 4},
			"walls": 11, "pits": 3, "min": 4, "max": 10, "limit": true},
	]
	for difficulty: Dictionary in difficulties:
		var tuned: PuzzleDefinition = _gravity_definition(difficulty["parameters"])
		var ok: bool = true
		var layouts: Dictionary = {}
		for seed_value: int in 100:
			var session := LostGravitySession.new(tuned, seed_value)
			var repeated := LostGravitySession.new(tuned, seed_value)
			layouts[str(session.walls) + str(session.pits)
				+ str(session.start_cell) + "/" + str(session.exit_cell)] = true
			ok = ok and session.walls == repeated.walls \
				and session.pits == repeated.pits \
				and session.start_cell == repeated.start_cell \
				and session.exit_cell == repeated.exit_cell \
				and session._solution == repeated._solution \
				and not session.solved and not session.failed \
				and session.crystal_cell == session.start_cell \
				and session.start_cell != session.exit_cell \
				and session.walls[session.start_cell] == 0 \
				and session.walls[session.exit_cell] == 0 \
				and session.pits[session.start_cell] == 0 \
				and session.pits[session.exit_cell] == 0 \
				and session.walls.count(1) == int(difficulty["walls"]) \
				and session.pits.count(1) == int(difficulty["pits"]) \
				and session._solution.size() >= int(difficulty["min"]) \
				and session._solution.size() <= int(difficulty["max"]) \
				and session.moves_used == 0 and session.falls == 0 \
				and session.gravity == 2
			if bool(difficulty["limit"]):
				ok = ok and session.move_limit >= session._solution.size() + 4 \
					and session.sequence_length() == session.move_limit
			else:
				ok = ok and session.move_limit == 0
			for action: Dictionary in solution_actions(session):
				ok = ok and session.apply_action(action["action"], action["payload"])
			ok = ok and session.solved \
				and session.crystal_cell == session.exit_cell \
				and session.moves_used == session._solution.size() \
				and session.falls == 0
			session.reset()
			ok = ok and not session.solved and not session.failed \
				and session.crystal_cell == session.start_cell \
				and session.moves_used == 0 and session.last_path.is_empty()
		check("gravidade perdida %s: seeds 0–99 reproduzíveis, diversas, solução BFS na faixa, vitória e reset" % difficulty["name"],
			ok and layouts.size() > 90)
	# Tabuleiro manual (white-box) 6×5: início 24 (0,4), saída 5
	# (5,0), pedra 11 (5,1) sob a saída, poço 8 (2,1).
	var manual := LostGravitySession.new(definition, 3)
	manual.walls.fill(0)
	manual.pits.fill(0)
	manual.walls[11] = 1
	manual.pits[8] = 1
	manual.start_cell = 24
	manual.exit_cell = 5
	manual.move_limit = 0
	manual.reset()
	# Bloqueio imediato (borda) não gasta mudança; entrada inválida
	# recusada sem alterar nada.
	check("gravidade perdida: borda imediata e entrada inválida sem gastar",
		manual.apply_action("gravity", {"direction": 3})
		and manual.crystal_cell == 24 and manual.moves_used == 0
		and manual.gravity == 3
		and manual.feedback.contains("sem gastar mudança")
		and not manual.apply_action("gravity", {"direction": -1})
		and not manual.apply_action("gravity", {"direction": 4})
		and not manual.apply_action("gravity", {"direction": []})
		and not manual.apply_action("gravity", {"direction": "1"})
		and not manual.apply_action("gravity", {"direction": 0.5})
		and not manual.apply_action("gravity", {})
		and not manual.apply_action("move", {"direction": 1})
		and manual.moves_used == 0)
	# Deslize até a borda, parada antes da pedra e rastro público.
	check("gravidade perdida: desliza até borda e para antes da pedra",
		manual.apply_action("gravity", {"direction": 1})
		and manual.crystal_cell == 29 and manual.moves_used == 1
		and manual.last_path == [25, 26, 27, 28, 29]
		and manual.apply_action("gravity", {"direction": 0})
		and manual.crystal_cell == 17 and manual.moves_used == 2
		and manual.last_path == [23, 17])
	# Poço no caminho: cai, volta ao início, conta a mudança e a
	# queda, gravidade volta para baixo — sem falhar o puzzle.
	manual.crystal_cell = 2
	check("gravidade perdida: poço devolve ao início sem falhar",
		manual.apply_action("gravity", {"direction": 2})
		and manual.crystal_cell == 24 and manual.falls == 1
		and manual.moves_used == 3 and manual.gravity == 2
		and not manual.failed and not manual.solved
		and manual.feedback.contains("poço"))
	# Saída é ponto de parada: vence mesmo com caminho além dela.
	manual.exit_cell = 2
	manual.crystal_cell = 0
	check("gravidade perdida: parar na saída vence com caminho além",
		manual.apply_action("gravity", {"direction": 1})
		and manual.solved and manual.crystal_cell == 2
		and not manual.apply_action("gravity", {"direction": 1}))
	# Limite (só avançado): esgotar sem resolver falha; resolver na
	# última mudança vence.
	manual.exit_cell = 5
	manual.reset()
	manual.move_limit = 1
	check("gravidade perdida: limite esgotado falha sem bloquear",
		manual.apply_action("gravity", {"direction": 1})
		and manual.failed and not manual.solved
		and not manual.apply_action("gravity", {"direction": 0}))
	manual.reset()
	manual.move_limit = 1
	manual.crystal_cell = 0
	check("gravidade perdida: resolver na última mudança vence",
		manual.apply_action("gravity", {"direction": 1})
		and manual.solved and not manual.failed)
	# Parâmetros extremos limitados, com fallback solucionável.
	var extreme := LostGravitySession.new(_gravity_definition(
		{"columns": 99, "rows": 1, "walls": 99, "pits": 99,
		"min_solution": 99, "max_solution": 99,
		"move_limit_percent": 999}), 0)
	var extreme_ok: bool = extreme.columns == 7 and extreme.rows == 4 \
		and not extreme.solved
	for action: Dictionary in solution_actions(extreme):
		extreme.apply_action(action["action"], action["payload"])
	extreme_ok = extreme_ok and extreme.solved
	var tiny := LostGravitySession.new(_gravity_definition(
		{"columns": 1, "rows": 1, "walls": 0, "pits": 0}), 0)
	for action: Dictionary in solution_actions(tiny):
		tiny.apply_action(action["action"], action["payload"])
	check("gravidade perdida: parâmetros limitados e fallback válido",
		extreme_ok and tiny.columns == 5 and tiny.rows == 4 and tiny.solved)
	# Vista: glifos com legenda nomeada, cruz de setas, teclado e
	# deslize emitem só intenções; gravidade atual com contorno.
	var view := LostGravityView.new()
	add_child(view)
	var view_session := LostGravitySession.new(definition, 42)
	view.set_board(view_session.board_state())
	var emitted: Array[Dictionary] = []
	view.action_requested.connect(func(action: String, payload: Dictionary) -> void:
		emitted.append({"action": action, "payload": payload}))
	var view_ok: bool = view._tiles.size() == 30 \
		and view._status.text.contains("Gravidade: ↓ baixo") \
		and view._status.text.contains("sem limite") \
		and view._legend.text.contains("◆ cristal") \
		and view._legend.text.contains("○ poço") \
		and view._legend.text.contains("★ saída") \
		and view._tiles[view_session.crystal_cell].text == "◆" \
		and view._tiles[view_session.exit_cell].text == "★" \
		and view._pad_buttons[2].preview == 2 \
		and view._pad_buttons[0].preview == 0
	view._pad_buttons[1].pressed.emit()
	view_ok = view_ok and emitted.size() == 1 \
		and emitted[0]["action"] == "gravity" \
		and int(emitted[0]["payload"]["direction"]) == 1 \
		and LostGravityView.direction_for_key(KEY_UP) == 0 \
		and LostGravityView.direction_for_key(KEY_A) == 3 \
		and LostGravityView.direction_for_key(KEY_SPACE) == -1 \
		and LostGravityView.direction_for_swipe(Vector2(60, 5)) == 1 \
		and LostGravityView.direction_for_swipe(Vector2(3, -60)) == 0 \
		and LostGravityView.direction_for_swipe(Vector2(4, 4)) == -1
	remove_child(view)
	view.free()
	check("gravidade perdida: vista glifo+nome, cruz de setas, teclado e deslize",
		view_ok)
	# Lifecycle em rede: seed/solução fora do JSON público,
	# concorrência serializada, reset, prazo e recompensa única.
	var run := PuzzleRun.new(definition, "gravity-net", 42, true)
	var gravity_session: LostGravitySession = run.session
	var public_state: Dictionary = run.public_state(Time.get_ticks_msec())
	var public_json: String = JSON.stringify(public_state)
	var board_keys: Array = public_state["board"].keys()
	board_keys.sort()
	check("gravidade perdida: seed e solução ausentes do estado público",
		not public_json.contains("\"seed\"")
		and not public_json.contains("\"solution\"")
		and not public_json.contains("\"target\"")
		and not public_json.contains("\"expected\"")
		and board_keys == ["columns", "crystal", "exit", "falls",
			"feedback", "gravity", "last_path", "move_limit",
			"moves_left", "moves_used", "pits", "rows", "start", "walls"])
	# Dois atores com a mesma revisão escolhem a mesma gravidade: o
	# primeiro desliza; o segundo, já encostado, só recebe o feedback
	# de bloqueio — sem gastar outra mudança nem duplicar o deslize.
	var first_direction: int = gravity_session._solution[0]
	var actor_a: Dictionary = envelope(run, "gravity",
		{"direction": first_direction})
	var actor_b: Dictionary = envelope(run, "gravity",
		{"direction": first_direction})
	actor_b["revision"] = actor_a["revision"]
	check("gravidade perdida: concorrência serializada sem duplicar deslize",
		run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and run.dispatch(actor_b, 2, Time.get_ticks_msec()).is_empty()
		and gravity_session.moves_used == 1
		and gravity_session.feedback.contains("sem gastar mudança"))
	check("gravidade perdida: reset restaura tabuleiro inicial",
		run.dispatch(envelope(run, "reset", {}), 1,
			Time.get_ticks_msec()).is_empty()
		and gravity_session.crystal_cell == gravity_session.start_cell
		and gravity_session.moves_used == 0 and not gravity_session.solved)
	var deadline_run := PuzzleRun.new(definition, "gravity-deadline", 42, true)
	deadline_run.expire(deadline_run.deadline_msec)
	check("gravidade perdida: prazo do servidor encerra sem prêmio",
		deadline_run.status == "FAILED"
		and not deadline_run.dispatch(envelope(deadline_run, "gravity",
			{"direction": 1}), 1, Time.get_ticks_msec()).is_empty()
		and not deadline_run.take_reward())
	var reward_run := PuzzleRun.new(definition, "gravity-reward", 5, true)
	for action: Dictionary in solution_actions(reward_run.session):
		reward_run.dispatch(envelope(reward_run, action["action"], action["payload"]),
			1, Time.get_ticks_msec())
	check("gravidade perdida: recompensa uma única vez",
		reward_run.status == "SOLVED" and reward_run.take_reward()
		and not reward_run.take_reward())


func _grimoire_definition(parameters: Dictionary) -> PuzzleDefinition:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["torn_grimoire"].duplicate(true)
	if not parameters.is_empty():
		definition.parameters = parameters
	return definition


func _test_torn_grimoire() -> void:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["torn_grimoire"]
	check("grimório rasgado: prêmio +300 e prazo de rede 90 s",
		definition.reward_kind == "points" and definition.reward_points == 300
		and definition.reward_label == "+300 pontos compartilhados"
		and definition.network_seconds == 90
		and int(definition.parameters.get("columns", 0)) == 3
		and int(definition.parameters.get("rows", 0)) == 2
		and int(definition.parameters.get("rotation", -1)) == 0)
	check("grimório rasgado: seleção anti-repetição tem 20 tipos",
		PuzzleRegistry.ORDER.size() == 20 and "torn_grimoire" in PuzzleRegistry.ORDER
		and PuzzleRegistry.DEFINITIONS.size() == 19)
	# Fácil 3×2 sem rotação em jogo; médio 3×3 e difícil 4×4 com
	# rotação só por parâmetros. Seeds 0–99: reproduzíveis, diversas,
	# bandeja é permutação fora da ordem da ilustração, marcas de
	# borda coerentes (vizinhos partilham, borda externa sem marca),
	# uma só coroa, vitória encaixando e reset.
	var difficulties: Array[Dictionary] = [
		{"name": "fácil 3×2", "parameters": {}, "rotation": false},
		{"name": "médio 3×3", "parameters": {"columns": 3, "rows": 3,
			"rotation": 0}, "rotation": false},
		{"name": "difícil 4×4 com rotação", "parameters": {"columns": 4,
			"rows": 4, "rotation": 1}, "rotation": true},
	]
	for difficulty: Dictionary in difficulties:
		var tuned: PuzzleDefinition = _grimoire_definition(difficulty["parameters"])
		var ok: bool = true
		var layouts: Dictionary = {}
		for seed_value: int in 100:
			var session := TornGrimoireSession.new(tuned, seed_value)
			var repeated := TornGrimoireSession.new(tuned, seed_value)
			layouts[str(session.tray) + str(session.preview)
				+ str(session.rotations)] = true
			var sorted_tray: Array[int] = session.tray.duplicate()
			sorted_tray.sort()
			var crowns: int = 0
			var misplaced: int = 0
			var edges_ok: bool = true
			for cell: int in session.total():
				var content: Dictionary = session.preview[cell]
				if int(content["motif"]) == TornGrimoireSession.MOTIF_CROWN:
					crowns += 1
				if session._home[session.tray[cell]] != cell:
					misplaced += 1
				var edges: Array = content["edges"]
				var x: int = cell % session.columns
				var y: int = cell / session.columns
				if x == 0:
					edges_ok = edges_ok and int(edges[3]) == 0
				if x == session.columns - 1:
					edges_ok = edges_ok and int(edges[1]) == 0
				else:
					edges_ok = edges_ok and int(edges[1]) >= 1 \
						and int(edges[1]) == int(
							session.preview[cell + 1]["edges"][3])
				if y == 0:
					edges_ok = edges_ok and int(edges[0]) == 0
				if y == session.rows - 1:
					edges_ok = edges_ok and int(edges[2]) == 0
				else:
					edges_ok = edges_ok and int(edges[2]) >= 1 \
						and int(edges[2]) == int(
							session.preview[cell + session.columns]["edges"][0])
			var turned: int = 0
			for rotation: int in session.rotations:
				if rotation != 0:
					turned += 1
			ok = ok and session.tray == repeated.tray \
				and session.preview == repeated.preview \
				and session.pieces == repeated.pieces \
				and session.rotations == repeated.rotations \
				and not session.solved and not session.failed \
				and session.grid.count(-1) == session.total() \
				and sorted_tray == range(session.total()) \
				and misplaced * 2 >= session.total() \
				and crowns == 1 and edges_ok \
				and session.correct == 0 and session.moves == 0
			if bool(difficulty["rotation"]):
				ok = ok and session.rotation_enabled \
					and turned * 2 >= session.total()
			else:
				ok = ok and not session.rotation_enabled and turned == 0
			for action: Dictionary in solution_actions(session):
				ok = ok and session.apply_action(action["action"], action["payload"])
			ok = ok and session.solved and session.correct == session.total() \
				and session.tray.count(-1) == session.total()
			session.reset()
			ok = ok and not session.solved and session.moves == 0 \
				and session.grid.count(-1) == session.total() \
				and session.tray == repeated.tray \
				and session.rotations == repeated.rotations
		check("grimório rasgado %s: seeds 0–99 reproduzíveis, diversas, marcas coerentes, vitória e reset" % difficulty["name"],
			ok and layouts.size() > 90)
	# Regras manuais no fácil: encaixar, trocar com ocupante, mover,
	# devolver e entrada inválida sem alterar nada.
	var manual := TornGrimoireSession.new(definition, 7)
	var first_piece: int = manual.tray[0]
	var second_piece: int = manual.tray[1]
	check("grimório rasgado: encaixar e trocar com o ocupante",
		manual.apply_action("place", {"slot": 0, "cell": 0})
		and manual.grid[0] == first_piece and manual.tray[0] == -1
		and manual.apply_action("place", {"slot": 1, "cell": 0})
		and manual.grid[0] == second_piece and manual.tray[1] == first_piece
		and manual.moves == 2)
	check("grimório rasgado: mover troca células e devolver volta à bandeja",
		manual.apply_action("move", {"from": 0, "to": 3})
		and manual.grid[3] == second_piece and manual.grid[0] == -1
		and manual.apply_action("return", {"cell": 3})
		and manual.grid[3] == -1 and second_piece in manual.tray)
	var tray_before: Array[int] = manual.tray.duplicate()
	var grid_before: Array[int] = manual.grid.duplicate()
	check("grimório rasgado: entrada inválida recusada sem alterar",
		not manual.apply_action("place", {"slot": -1, "cell": 0})
		and not manual.apply_action("place", {"slot": 0, "cell": 6})
		and not manual.apply_action("place", {"slot": [], "cell": 0})
		and not manual.apply_action("place", {"slot": "0", "cell": 0})
		and not manual.apply_action("place", {"slot": 0.5, "cell": 0})
		and not manual.apply_action("place", {"cell": 0})
		and not manual.apply_action("move", {"from": 0, "to": 0})
		and not manual.apply_action("move", {"from": 0, "to": 1})
		and not manual.apply_action("return", {"cell": 0})
		and not manual.apply_action("rotate", {"piece": 0})
		and not manual.apply_action("swap", {"a": 0, "b": 1})
		and manual.tray == tray_before and manual.grid == grid_before)
	# Fragmento certo conta no feedback; equivalente intercambiável
	# também vence (conteúdo igual, id diferente).
	var home_slot: int = manual.tray.find(
		manual._home.find(0))
	manual.apply_action("place", {"slot": home_slot, "cell": 0})
	check("grimório rasgado: fragmento certo conta e feedback nomeia o total",
		manual.correct == 1 and manual.feedback.contains("1 de 6"))
	var twin := TornGrimoireSession.new(definition, 11)
	# Força dois fragmentos idênticos: o da célula 1 vira cópia do 0.
	var piece_zero: int = twin._home.find(0)
	var piece_one: int = twin._home.find(1)
	twin.pieces[piece_one] = twin.pieces[piece_zero].duplicate(true)
	twin.preview[1] = twin.preview[0].duplicate(true)
	for action: Dictionary in solution_actions(twin):
		twin.apply_action(action["action"], action["payload"])
	check("grimório rasgado: fragmentos equivalentes são intercambiáveis",
		twin.solved and twin.correct == twin.total())
	# Difícil: fragmento girado no lugar certo não conta; girar até
	# endireitar resolve. Girar cicla 0→1→2→3→0.
	var hard := TornGrimoireSession.new(_grimoire_definition(
		{"columns": 4, "rows": 4, "rotation": 1}), 5)
	for action: Dictionary in solution_actions(hard):
		hard.apply_action(action["action"], action["payload"])
	var some_piece: int = hard.grid[0]
	check("grimório rasgado difícil: girado não conta, endireitar resolve",
		hard.solved
		and not hard.apply_action("rotate", {"piece": some_piece}))
	hard.solved = false
	hard.apply_action("rotate", {"piece": some_piece})
	var turned_ok: bool = not hard.solved and hard.correct == hard.total() - 1 \
		and hard.rotations[some_piece] == 1
	hard.apply_action("rotate", {"piece": some_piece})
	hard.apply_action("rotate", {"piece": some_piece})
	hard.apply_action("rotate", {"piece": some_piece})
	check("grimório rasgado difícil: giro cicla e volta a resolver",
		turned_ok and hard.solved and hard.rotations[some_piece] == 0
		and not hard.apply_action("rotate", {"piece": 16}))
	# Parâmetros extremos limitados, ainda solucionáveis.
	var extreme := TornGrimoireSession.new(_grimoire_definition(
		{"columns": 99, "rows": 1, "rotation": 7}), 0)
	var extreme_ok: bool = extreme.columns == 4 and extreme.rows == 2 \
		and not extreme.rotation_enabled and not extreme.solved
	for action: Dictionary in solution_actions(extreme):
		extreme.apply_action(action["action"], action["payload"])
	check("grimório rasgado: parâmetros limitados e solucionável",
		extreme_ok and extreme.solved)
	# Vista: prévia, grade e bandeja desenhadas; toque seleciona e
	# encaixa só por intenções; botão de girar só no difícil.
	var view := TornGrimoireView.new()
	add_child(view)
	var view_session := TornGrimoireSession.new(definition, 42)
	view.set_board(view_session.board_state())
	var emitted: Array[Dictionary] = []
	view.action_requested.connect(func(action: String, payload: Dictionary) -> void:
		emitted.append({"action": action, "payload": payload}))
	var view_ok: bool = view._preview_tiles.size() == 6 \
		and view._grid_tiles.size() == 6 and view._tray_tiles.size() == 6 \
		and view._status.text.contains("0 de 6") \
		and view._legend.text.contains("Marcas") \
		and not view._rotate_button.visible \
		and view._tray_tiles[0].fragment_motif >= 0 \
		and view._grid_tiles[0].fragment_motif == -1
	view._tray_tiles[0].pressed.emit()
	view_ok = view_ok and view._tray_tiles[0].preview == 2 \
		and emitted.is_empty()
	view._grid_tiles[2].pressed.emit()
	view_ok = view_ok and emitted.size() == 1 \
		and emitted[0]["action"] == "place" \
		and int(emitted[0]["payload"]["slot"]) == 0 \
		and int(emitted[0]["payload"]["cell"]) == 2
	var hard_view_session := TornGrimoireSession.new(_grimoire_definition(
		{"columns": 4, "rows": 4, "rotation": 1}), 42)
	view.set_board(hard_view_session.board_state())
	view._tray_tiles[0].pressed.emit()
	view._rotate_button.pressed.emit()
	view_ok = view_ok and view._grid_tiles.size() == 16 \
		and view._rotate_button.visible and emitted.size() == 2 \
		and emitted[1]["action"] == "rotate" \
		and int(emitted[1]["payload"]["piece"]) == hard_view_session.tray[0]
	remove_child(view)
	view.free()
	check("grimório rasgado: vista prévia/grade/bandeja, selecionar-encaixar e girar",
		view_ok)
	# Lifecycle em rede: seed/casa fora do JSON público (a prévia é
	# pública por desenho), concorrência serializada, reset, prazo
	# e recompensa única.
	var run := PuzzleRun.new(definition, "grimoire-net", 42, true)
	var grimoire_session: TornGrimoireSession = run.session
	var public_state: Dictionary = run.public_state(Time.get_ticks_msec())
	var public_json: String = JSON.stringify(public_state)
	var board_keys: Array = public_state["board"].keys()
	board_keys.sort()
	check("grimório rasgado: seed, solução e casa ausentes do estado público",
		not public_json.contains("\"seed\"")
		and not public_json.contains("\"solution\"")
		and not public_json.contains("\"home\"")
		and not public_json.contains("\"target\"")
		and board_keys == ["columns", "correct", "feedback", "grid",
			"moves", "pieces", "preview", "rotation", "rotations",
			"rows", "total", "tray"])
	# Dois atores encaixam o mesmo lugar da bandeja com a mesma
	# revisão: o primeiro encaixa, o segundo encontra o lugar vazio
	# e é recusado sem duplicar o movimento.
	var actor_a: Dictionary = envelope(run, "place", {"slot": 0, "cell": 0})
	var actor_b: Dictionary = envelope(run, "place", {"slot": 0, "cell": 1})
	actor_b["revision"] = actor_a["revision"]
	check("grimório rasgado: concorrência serializada sem duplicar encaixe",
		run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and not run.dispatch(actor_b, 2, Time.get_ticks_msec()).is_empty()
		and grimoire_session.moves == 1
		and grimoire_session.grid[0] >= 0 and grimoire_session.grid[1] == -1)
	check("grimório rasgado: reset restaura bandeja inicial",
		run.dispatch(envelope(run, "reset", {}), 1,
			Time.get_ticks_msec()).is_empty()
		and grimoire_session.grid.count(-1) == grimoire_session.total()
		and grimoire_session.moves == 0 and not grimoire_session.solved)
	var deadline_run := PuzzleRun.new(definition, "grimoire-deadline", 42, true)
	deadline_run.expire(deadline_run.deadline_msec)
	check("grimório rasgado: prazo do servidor encerra sem prêmio",
		deadline_run.status == "FAILED"
		and not deadline_run.dispatch(envelope(deadline_run, "place",
			{"slot": 0, "cell": 0}), 1, Time.get_ticks_msec()).is_empty()
		and not deadline_run.take_reward())
	var reward_run := PuzzleRun.new(definition, "grimoire-reward", 5, true)
	for action: Dictionary in solution_actions(reward_run.session):
		reward_run.dispatch(envelope(reward_run, action["action"], action["payload"]),
			1, Time.get_ticks_msec())
	check("grimório rasgado: recompensa uma única vez",
		reward_run.status == "SOLVED" and reward_run.take_reward()
		and not reward_run.take_reward())


func _forge_definition(parameters: Dictionary) -> PuzzleDefinition:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["ancestral_forge"].duplicate(true)
	if not parameters.is_empty():
		definition.parameters = parameters
	return definition


## Busca discreta (BFS) sobre os valores: prova independente de que
## existe caminho até os três na faixa, sem usar a solução guardada.
func _forge_bfs_depth(session: AncestralForgeSession) -> int:
	var start: Array[int] = session.values.duplicate()
	if AncestralForgeSession._count_in_band(start, session.band_low,
			session.band_high) == AncestralForgeSession.GAUGE_COUNT:
		return 0
	var visited: Dictionary = {str(start): 0}
	var queue: Array[Array] = [start]
	var head: int = 0
	while head < queue.size():
		var current: Array[int] = queue[head]
		head += 1
		var depth: int = int(visited[str(current)])
		if session.action_limit > 0 and depth >= session.action_limit:
			continue
		for gauge: int in AncestralForgeSession.GAUGE_COUNT:
			for direction: int in [-1, 1]:
				if (direction < 0 and current[gauge] <= 0) \
						or (direction > 0 and current[gauge] >= 100):
					continue
				var next: Array[int] = AncestralForgeSession.adjusted(
					current, gauge, direction, session.step, session.coupling)
				if visited.has(str(next)):
					continue
				if AncestralForgeSession._count_in_band(next,
						session.band_low, session.band_high) \
						== AncestralForgeSession.GAUGE_COUNT:
					return depth + 1
				visited[str(next)] = depth + 1
				queue.append(next)
	return -1


func _test_ancestral_forge() -> void:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["ancestral_forge"]
	check("forja ancestral: prêmio +300 e prazo de rede 90 s",
		definition.reward_kind == "points" and definition.reward_points == 300
		and definition.reward_label == "+300 pontos compartilhados"
		and definition.network_seconds == 90
		and int(definition.parameters.get("step", 0)) == 10
		and int(definition.parameters.get("coupling", -1)) == 0
		and int(definition.parameters.get("band_width", 0)) == 20
		and int(definition.parameters.get("stability_ms", -1)) == 0)
	check("forja ancestral: seleção anti-repetição tem 20 tipos",
		PuzzleRegistry.ORDER.size() == 20 and "ancestral_forge" in PuzzleRegistry.ORDER
		and PuzzleRegistry.DEFINITIONS.size() == 19)
	# Fácil independente em jogo; médio com acoplamento e difícil com
	# faixa estreita, limite de ajustes e estabilidade de 1 s só por
	# parâmetros. Seeds 0–99: reproduzíveis, diversas, nascem com
	# pelo menos dois fora da faixa, solução conhecida resolve sem
	# clamp e reset restaura.
	var difficulties: Array[Dictionary] = [
		{"name": "fácil independente", "parameters": {},
			"step": 10, "coupling": 0, "band_width": 20,
			"min_solution": 4, "max_solution": 8, "stability_ms": 0},
		{"name": "médio acoplado", "parameters": {"step": 10,
			"coupling": 5, "band_width": 20, "min_solution": 6,
			"max_solution": 10, "action_limit_percent": 0,
			"stability_ms": 0},
			"step": 10, "coupling": 5, "band_width": 20,
			"min_solution": 6, "max_solution": 10, "stability_ms": 0},
		{"name": "difícil acoplado com limite e estabilidade",
			"parameters": {"step": 5, "coupling": 5, "band_width": 10,
			"min_solution": 8, "max_solution": 14,
			"action_limit_percent": 150, "stability_ms": 1000},
			"step": 5, "coupling": 5, "band_width": 10,
			"min_solution": 8, "max_solution": 14, "stability_ms": 1000},
	]
	for difficulty: Dictionary in difficulties:
		var tuned: PuzzleDefinition = _forge_definition(difficulty["parameters"])
		var ok: bool = true
		var layouts: Dictionary = {}
		for seed_value: int in 100:
			var session := AncestralForgeSession.new(tuned, seed_value)
			var repeated := AncestralForgeSession.new(tuned, seed_value)
			layouts[str(session.values) + str(session.band_low)] = true
			var presses: int = 0
			for count: int in session._solution_presses:
				presses += absi(count)
			ok = ok and session.values == repeated.values \
				and session.band_low == repeated.band_low \
				and session.band_high == repeated.band_high \
				and session._solution_presses == repeated._solution_presses \
				and not session.solved and not session.failed \
				and session.in_band <= 1 and session.actions_used == 0 \
				and session.step == int(difficulty["step"]) \
				and session.coupling == int(difficulty["coupling"]) \
				and session.stability_ms == int(difficulty["stability_ms"]) \
				and presses >= int(difficulty["min_solution"]) \
				and presses <= int(difficulty["max_solution"])
			for gauge: int in AncestralForgeSession.GAUGE_COUNT:
				ok = ok and session.values[gauge] >= 5 \
					and session.values[gauge] <= 95 \
					and session.band_low[gauge] >= 0 \
					and session.band_high[gauge] <= 100 \
					and session.band_high[gauge] - session.band_low[gauge] \
						== int(difficulty["band_width"])
			if session.action_limit > 0:
				ok = ok and session.action_limit >= presses
			for action: Dictionary in solution_actions(session):
				# A faixa tem largura: pode entrar antes do último
				# ajuste líquido; quem joga para e segura a forja.
				if session.solved or (session.stability_ms > 0 \
						and session.in_band == 3):
					break
				ok = ok and session.apply_action(action["action"], action["payload"])
			ok = ok and session.in_band == 3 \
				and session.actions_used <= presses and not session.failed
			if session.stability_ms > 0:
				# Na faixa não basta: só resolve após 1 s estável no
				# relógio injetado.
				ok = ok and not session.solved \
					and session.advance_time(session.stability_ms) \
					and session.solved
			else:
				ok = ok and session.solved
			session.reset()
			ok = ok and not session.solved and not session.failed \
				and session.actions_used == 0 \
				and session.values == repeated.values
		check("forja ancestral %s: seeds 0–99 reproduzíveis, diversas, solucionáveis e reset" % difficulty["name"],
			ok and layouts.size() > 90)
		# Busca discreta independente nas primeiras seeds: caminho
		# existe, não passa do limite e não é maior que a solução
		# conhecida do gerador.
		var bfs_ok: bool = true
		for seed_value: int in 10:
			var session := AncestralForgeSession.new(tuned, seed_value)
			var presses: int = 0
			for count: int in session._solution_presses:
				presses += absi(count)
			var depth: int = _forge_bfs_depth(session)
			bfs_ok = bfs_ok and depth > 0 and depth <= presses \
				and (session.action_limit == 0 or depth <= session.action_limit)
		check("forja ancestral %s: BFS confirma solução dentro do limite" % difficulty["name"],
			bfs_ok)
	# Acoplamento conhecido, efeito a efeito, e o inverso desfaz.
	var coupled := AncestralForgeSession.new(_forge_definition(
		{"step": 10, "coupling": 5, "band_width": 20,
		"min_solution": 6, "max_solution": 10}), 3)
	coupled.values = [50, 50, 50]
	coupled.band_low = [0, 0, 0]
	coupled.band_high = [10, 10, 10]
	check("forja ancestral: acoplamento Calor→Pressão→Fluxo→Calor e inverso",
		coupled.apply_action("adjust", {"gauge": 0, "direction": 1})
		and coupled.values == [60, 55, 50]
		and coupled.apply_action("adjust", {"gauge": 1, "direction": 1})
		and coupled.values == [60, 65, 45]
		and coupled.apply_action("adjust", {"gauge": 2, "direction": 1})
		and coupled.values == [55, 65, 55]
		and coupled.apply_action("adjust", {"gauge": 2, "direction": -1})
		and coupled.values == [60, 65, 45]
		and coupled.apply_action("adjust", {"gauge": 1, "direction": -1})
		and coupled.values == [60, 55, 50]
		and coupled.apply_action("adjust", {"gauge": 0, "direction": -1})
		and coupled.values == [50, 50, 50] and coupled.actions_used == 6
		and coupled.feedback.contains("de 3 na faixa"))
	var independent := AncestralForgeSession.new(definition, 3)
	independent.values = [50, 50, 50]
	independent.band_low = [0, 0, 0]
	independent.band_high = [10, 10, 10]
	check("forja ancestral fácil: indicadores independentes",
		independent.apply_action("adjust", {"gauge": 0, "direction": 1})
		and independent.values == [60, 50, 50]
		and independent.apply_action("adjust", {"gauge": 2, "direction": -1})
		and independent.values == [60, 50, 40])
	# Clamps 0–100 e controle no limite recusado sem gastar ajuste.
	var clamped := AncestralForgeSession.new(_forge_definition(
		{"step": 10, "coupling": 5, "band_width": 20,
		"min_solution": 6, "max_solution": 10}), 3)
	clamped.values = [98, 98, 2]
	clamped.band_low = [0, 0, 0]
	clamped.band_high = [10, 10, 10]
	check("forja ancestral: clamp 0–100 e limite recusa sem gastar ajuste",
		clamped.apply_action("adjust", {"gauge": 0, "direction": 1})
		and clamped.values == [100, 100, 2]
		and not clamped.apply_action("adjust", {"gauge": 0, "direction": 1})
		and clamped.apply_action("adjust", {"gauge": 2, "direction": -1})
		and clamped.values == [100, 100, 0]
		and not clamped.apply_action("adjust", {"gauge": 2, "direction": -1})
		and clamped.actions_used == 2)
	var invalid := AncestralForgeSession.new(definition, 3)
	var values_before: Array[int] = invalid.values.duplicate()
	check("forja ancestral: entrada inválida recusada sem alterar",
		not invalid.apply_action("adjust", {"gauge": -1, "direction": 1})
		and not invalid.apply_action("adjust", {"gauge": 3, "direction": 1})
		and not invalid.apply_action("adjust", {"gauge": [], "direction": 1})
		and not invalid.apply_action("adjust", {"gauge": "0", "direction": 1})
		and not invalid.apply_action("adjust", {"gauge": 0.5, "direction": 1})
		and not invalid.apply_action("adjust", {"gauge": 0, "direction": 0})
		and not invalid.apply_action("adjust", {"gauge": 0, "direction": 2})
		and not invalid.apply_action("adjust", {"gauge": 0, "direction": "1"})
		and not invalid.apply_action("adjust", {"gauge": 0})
		and not invalid.apply_action("set", {"gauge": 0, "value": 50})
		and not invalid.apply_action("hold", {})
		and invalid.values == values_before and invalid.actions_used == 0)
	# Difícil: limite de ajustes falha fora da faixa; entrar na faixa
	# no último ajuste não falha e a estabilidade resolve.
	var hard_params: Dictionary = {"step": 5, "coupling": 5,
		"band_width": 10, "min_solution": 8, "max_solution": 14,
		"action_limit_percent": 150, "stability_ms": 1000}
	var limited := AncestralForgeSession.new(
		_forge_definition(hard_params), 5)
	limited.band_low = [45, 45, 45]
	limited.band_high = [55, 55, 55]
	limited.values = [10, 50, 50]
	limited.actions_used = limited.action_limit - 1
	var limit_failed: bool = limited.apply_action("adjust",
		{"gauge": 0, "direction": 1}) and limited.failed \
		and not limited.apply_action("adjust", {"gauge": 0, "direction": 1})
	limited.reset()
	check("forja ancestral difícil: limite esgotado fora da faixa falha e reset restaura",
		limit_failed and not limited.failed and limited.actions_used == 0)
	var steady := AncestralForgeSession.new(
		_forge_definition(hard_params), 5)
	steady.band_low = [45, 45, 45]
	steady.band_high = [55, 55, 55]
	steady.values = [40, 50, 50]
	steady.actions_used = steady.action_limit - 1
	steady.advance_time(1000)
	var entered: bool = steady.apply_action("adjust",
		{"gauge": 0, "direction": 1}) and steady.values == [45, 55, 50] \
		and steady.in_band == 3 and not steady.failed \
		and not steady.solved
	check("forja ancestral difícil: entrar na faixa no limite não falha; 1 s estável resolve",
		entered and not steady.advance_time(1999) and not steady.solved
		and steady.advance_time(2000) and steady.solved)
	# Mexer na forja reinicia a contagem de estabilidade; "hold" só
	# cabe com os três na faixa e não julga tempo pelo cliente.
	var restarted := AncestralForgeSession.new(
		_forge_definition(hard_params), 5)
	restarted.band_low = [45, 45, 45]
	restarted.band_high = [55, 55, 55]
	restarted.values = [40, 50, 50]
	var hold_outside: bool = not restarted.apply_action("hold", {})
	restarted.apply_action("adjust", {"gauge": 0, "direction": 1})
	restarted.advance_time(500)
	restarted.apply_action("adjust", {"gauge": 0, "direction": -1})
	restarted.apply_action("adjust", {"gauge": 0, "direction": 1})
	check("forja ancestral difícil: ajustar reinicia a estabilidade e hold não antecipa",
		hold_outside and restarted.apply_action("hold", {})
		and not restarted.advance_time(1499) and not restarted.solved
		and restarted.advance_time(1500) and restarted.solved)
	# Parâmetros extremos limitados, ainda solucionáveis.
	var extreme := AncestralForgeSession.new(_forge_definition(
		{"step": 99, "coupling": 99, "band_width": 99,
		"min_solution": 0, "max_solution": 99,
		"action_limit_percent": 999, "stability_ms": 99999}), 0)
	var extreme_ok: bool = extreme.step == 20 and extreme.coupling == 10 \
		and extreme.band_high[0] - extreme.band_low[0] == 30 \
		and extreme.stability_ms == 5000 and not extreme.solved
	for action: Dictionary in solution_actions(extreme):
		extreme_ok = extreme_ok and extreme.apply_action(
			action["action"], action["payload"])
	extreme.advance_time(extreme.stability_ms)
	check("forja ancestral: parâmetros limitados e solucionável",
		extreme_ok and extreme.solved)
	# Vista: nomes/glifos/estado nomeado, botões emitem intenções,
	# limites desabilitam, teclas mapeadas e hold periódico.
	var view := AncestralForgeView.new()
	add_child(view)
	var view_session := AncestralForgeSession.new(definition, 42)
	view.set_board(view_session.board_state())
	var emitted: Array[Dictionary] = []
	view.action_requested.connect(func(action: String, payload: Dictionary) -> void:
		emitted.append({"action": action, "payload": payload}))
	var view_ok: bool = view._name_labels[0].text.contains("▲ Calor") \
		and view._name_labels[1].text.contains("● Pressão") \
		and view._name_labels[2].text.contains("✦ Fluxo mágico") \
		and view._state_labels[0].text.contains("faixa") \
		and view._legend.text.contains("Sem acoplamento") \
		and view._status.text.contains("de 3")
	view._plus_buttons[0].pressed.emit()
	view._minus_buttons[2].pressed.emit()
	view_ok = view_ok and emitted.size() == 2 \
		and emitted[0]["action"] == "adjust" \
		and int(emitted[0]["payload"]["gauge"]) == 0 \
		and int(emitted[0]["payload"]["direction"]) == 1 \
		and int(emitted[1]["payload"]["gauge"]) == 2 \
		and int(emitted[1]["payload"]["direction"]) == -1 \
		and AncestralForgeView.adjust_for_key(KEY_Q) == [0, -1] \
		and AncestralForgeView.adjust_for_key(KEY_A) == [0, 1] \
		and AncestralForgeView.adjust_for_key(KEY_W) == [1, -1] \
		and AncestralForgeView.adjust_for_key(KEY_S) == [1, 1] \
		and AncestralForgeView.adjust_for_key(KEY_E) == [2, -1] \
		and AncestralForgeView.adjust_for_key(KEY_D) == [2, 1] \
		and AncestralForgeView.adjust_for_key(KEY_X).is_empty()
	view.set_board({"values": [0, 50, 100], "band_low": [40, 40, 40],
		"band_high": [60, 60, 60], "step": 5, "coupling": 5,
		"actions_used": 3, "action_limit": 12, "stability_ms": 1000,
		"stabilizing": 0, "in_band": 1, "feedback": "teste"})
	view_ok = view_ok and view._minus_buttons[0].disabled \
		and view._plus_buttons[2].disabled \
		and not view._plus_buttons[0].disabled \
		and not view._minus_buttons[2].disabled \
		and view._state_labels[0].text.contains("abaixo") \
		and view._state_labels[1].text.contains("na faixa") \
		and view._state_labels[2].text.contains("acima") \
		and view._legend.text.contains("Acoplamento de 5") \
		and view._status.text.contains("3/12")
	emitted.clear()
	view.set_board({"values": [50, 50, 50], "band_low": [45, 45, 45],
		"band_high": [55, 55, 55], "step": 5, "coupling": 5,
		"actions_used": 9, "action_limit": 12, "stability_ms": 1000,
		"stabilizing": 1, "in_band": 3, "feedback": "segurando"})
	view._process(0.31)
	view._process(0.1)
	view_ok = view_ok and emitted.size() == 1 \
		and emitted[0]["action"] == "hold" \
		and view._status.text.contains("segurando estável")
	remove_child(view)
	view.free()
	check("forja ancestral: vista indicadores/botões/teclas/limites/hold",
		view_ok)
	# Lifecycle em rede: seed/solução fora do JSON público (faixas
	# são públicas por desenho), concorrência serializada, replay,
	# reset, prazo e recompensa única.
	var run := PuzzleRun.new(definition, "forge-net", 42, true)
	var forge_session: AncestralForgeSession = run.session
	var public_state: Dictionary = run.public_state(Time.get_ticks_msec())
	var public_json: String = JSON.stringify(public_state)
	var board_keys: Array = public_state["board"].keys()
	board_keys.sort()
	check("forja ancestral: seed e solução ausentes do estado público",
		not public_json.contains("\"seed\"")
		and not public_json.contains("\"solution\"")
		and not public_json.contains("\"presses\"")
		and not public_json.contains("\"target\"")
		and board_keys == ["action_limit", "actions_used", "band_high",
			"band_low", "coupling", "feedback", "in_band",
			"stability_ms", "stabilizing", "step", "values"])
	var actor_a: Dictionary = envelope(run, "adjust",
		{"gauge": 0, "direction": 1})
	var actor_b: Dictionary = envelope(run, "adjust",
		{"gauge": 1, "direction": 1})
	actor_b["revision"] = actor_a["revision"]
	check("forja ancestral: concorrência serializada e replay recusado",
		run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and run.dispatch(actor_b, 2, Time.get_ticks_msec()).is_empty()
		and forge_session.actions_used == 2
		and not run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and forge_session.actions_used == 2)
	check("forja ancestral: reset restaura indicadores iniciais",
		run.dispatch(envelope(run, "reset", {}), 1,
			Time.get_ticks_msec()).is_empty()
		and forge_session.actions_used == 0
		and forge_session.values == AncestralForgeSession.new(
			definition, 42).values)
	var deadline_run := PuzzleRun.new(definition, "forge-deadline", 42, true)
	deadline_run.expire(deadline_run.deadline_msec)
	check("forja ancestral: prazo do servidor encerra sem prêmio",
		deadline_run.status == "FAILED"
		and not deadline_run.dispatch(envelope(deadline_run, "adjust",
			{"gauge": 0, "direction": 1}), 1,
			Time.get_ticks_msec()).is_empty()
		and not deadline_run.take_reward())
	var reward_run := PuzzleRun.new(definition, "forge-reward", 5, true)
	for action: Dictionary in solution_actions(reward_run.session):
		reward_run.dispatch(envelope(reward_run, action["action"],
			action["payload"]), 1, Time.get_ticks_msec())
	check("forja ancestral: recompensa uma única vez",
		reward_run.status == "SOLVED" and reward_run.take_reward()
		and not reward_run.take_reward())
	# Estabilidade difícil julgada pelo relógio do servidor no
	# PuzzleRun: ações deixam ACTIVE, o tempo resolve e o prêmio
	# continua único.
	var steady_run := PuzzleRun.new(_forge_definition(hard_params),
		"forge-steady", 5, true)
	for action: Dictionary in solution_actions(steady_run.session):
		if (steady_run.session as AncestralForgeSession).in_band == 3:
			break
		steady_run.dispatch(envelope(steady_run, action["action"],
			action["payload"]), 1, Time.get_ticks_msec())
	var steady_before: bool = steady_run.status == "ACTIVE"
	steady_run.expire(Time.get_ticks_msec() + 1001)
	check("forja ancestral difícil: estabilidade resolve pelo relógio do servidor",
		steady_before and steady_run.status == "SOLVED"
		and steady_run.take_reward() and not steady_run.take_reward())


func _mushroom_definition(parameters: Dictionary) -> PuzzleDefinition:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["protect_mushroom"].duplicate(true)
	if not parameters.is_empty():
		definition.parameters = parameters
	return definition


## Busca independente (subconjuntos de barreiras sobre as
## trajetórias previstas, nas duas rotações): prova de que existe
## montagem dentro do estoque que protege, sem usar a solução
## guardada pelo gerador.
func _mushroom_search(session: ProtectMushroomSession,
		candidates: Array, start: int, barriers: Array[int],
		slots_left: int) -> bool:
	var all_safe: bool = true
	for i: int in session.emitter_cells.size():
		var result: Dictionary = ProtectMushroomSession.simulate(
			session.columns, session.rows, session.mushroom_cell,
			session.stones, barriers, session.emitter_cells[i],
			session.emitter_dx[i], session.emitter_dy[i])
		if result["outcome"] == ProtectMushroomSession.OUTCOME_HIT:
			all_safe = false
			break
	if all_safe:
		return true
	if slots_left <= 0:
		return false
	for index: int in range(start, candidates.size()):
		var candidate: Array = candidates[index]
		var cell: int = int(candidate[0])
		if barriers[cell] >= 0:
			continue
		barriers[cell] = int(candidate[1])
		if _mushroom_search(session, candidates, index + 1, barriers,
				slots_left - 1):
			return true
		barriers[cell] = -1
	return false


func _mushroom_solver_ok(session: ProtectMushroomSession) -> bool:
	var candidate_cells: Dictionary = {}
	for path: Array in session.preview_paths:
		for step: int in range(1, path.size() - 1):
			candidate_cells[int(path[step])] = true
	var candidates: Array = []
	for cell: int in candidate_cells:
		candidates.append([cell, ProtectMushroomSession.ORIENTATION_HORIZONTAL])
		candidates.append([cell, ProtectMushroomSession.ORIENTATION_VERTICAL])
	var barriers: Array[int] = []
	barriers.resize(session.columns * session.rows)
	barriers.fill(-1)
	return _mushroom_search(session, candidates, 0, barriers,
		session.barrier_stock)


func _test_protect_mushroom() -> void:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["protect_mushroom"]
	check("proteja o cogumelo: prêmio +300 e prazo de rede 90 s",
		definition.reward_kind == "points" and definition.reward_points == 300
		and definition.reward_label == "+300 pontos compartilhados"
		and definition.network_seconds == 90
		and int(definition.parameters.get("projectiles", 0)) == 1
		and int(definition.parameters.get("diagonal", -1)) == 0
		and int(definition.parameters.get("barriers", 0)) == 2)
	check("proteja o cogumelo: seleção anti-repetição tem 20 tipos",
		PuzzleRegistry.ORDER.size() == 20 and "protect_mushroom" in PuzzleRegistry.ORDER
		and PuzzleRegistry.DEFINITIONS.size() == 19)
	# Fácil em jogo (1 trajetória ortogonal, estoque 2); médio (2
	# ortogonais, estoque 2) e difícil (2 diagonais com ricochete,
	# estoque 3) só por parâmetros. Seeds 0–99: reproduzíveis,
	# diversas, trajetória prevista atinge o cogumelo sem barreiras,
	# pedras fora da prévia, solução de referência protege ao
	# confirmar e reset limpa a montagem.
	var difficulties: Array[Dictionary] = [
		{"name": "fácil uma trajetória", "parameters": {},
			"projectiles": 1, "diagonal": false, "stock": 2},
		{"name": "médio duas trajetórias", "parameters": {"columns": 7,
			"rows": 5, "projectiles": 2, "diagonal": 0, "barriers": 2,
			"stones": 3},
			"projectiles": 2, "diagonal": false, "stock": 2},
		{"name": "difícil ricochetes diagonais", "parameters": {"columns": 7,
			"rows": 5, "projectiles": 2, "diagonal": 1, "barriers": 3,
			"stones": 3},
			"projectiles": 2, "diagonal": true, "stock": 3},
	]
	for difficulty: Dictionary in difficulties:
		var tuned: PuzzleDefinition = _mushroom_definition(difficulty["parameters"])
		var ok: bool = true
		var layouts: Dictionary = {}
		for seed_value: int in 100:
			var session := ProtectMushroomSession.new(tuned, seed_value)
			var repeated := ProtectMushroomSession.new(tuned, seed_value)
			layouts[str(session.mushroom_cell) + str(session.emitter_cells)
				+ str(session.emitter_dx) + str(session.emitter_dy)
				+ str(session.stones)] = true
			var stone_total: int = 0
			for stone: int in session.stones:
				stone_total += stone
			ok = ok and session.mushroom_cell == repeated.mushroom_cell \
				and session.emitter_cells == repeated.emitter_cells \
				and session.emitter_dx == repeated.emitter_dx \
				and session.emitter_dy == repeated.emitter_dy \
				and session.stones == repeated.stones \
				and session.preview_paths == repeated.preview_paths \
				and session._solution == repeated._solution \
				and not session.solved and not session.failed \
				and session.placed() == 0 and session.simulations == 0 \
				and session.emitter_cells.size() == int(difficulty["projectiles"]) \
				and session.diagonal == bool(difficulty["diagonal"]) \
				and session.barrier_stock == int(difficulty["stock"]) \
				and session._solution.size() <= session.barrier_stock \
				and stone_total == 3 \
				and session.stones[session.mushroom_cell] == 0
			var empty_barriers: Array[int] = []
			empty_barriers.resize(session.columns * session.rows)
			empty_barriers.fill(-1)
			for i: int in session.emitter_cells.size():
				var path: Array = session.preview_paths[i]
				var unprotected: Dictionary = ProtectMushroomSession.simulate(
					session.columns, session.rows, session.mushroom_cell,
					session.stones, empty_barriers, session.emitter_cells[i],
					session.emitter_dx[i], session.emitter_dy[i])
				ok = ok and int(path[0]) == session.emitter_cells[i] \
					and int(path[-1]) == session.mushroom_cell \
					and unprotected["outcome"] == ProtectMushroomSession.OUTCOME_HIT \
					and session.stones[session.emitter_cells[i]] == 0
				for cell: Variant in path:
					ok = ok and session.stones[int(cell)] == 0
			for action: Dictionary in solution_actions(session):
				ok = ok and session.apply_action(action["action"], action["payload"])
			ok = ok and session.solved \
				and session.safe_count == session.emitter_cells.size() \
				and session.simulations == 1 \
				and session.feedback.contains("intacto")
			session.reset()
			ok = ok and not session.solved and session.placed() == 0 \
				and session.simulations == 0 and session.last_outcomes.is_empty()
		check("proteja o cogumelo %s: seeds 0–99 reproduzíveis, diversas, solucionáveis e reset" % difficulty["name"],
			ok and layouts.size() > 90)
		var solver_ok: bool = true
		for seed_value: int in 10:
			solver_ok = solver_ok and _mushroom_solver_ok(
				ProtectMushroomSession.new(tuned, seed_value))
		check("proteja o cogumelo %s: busca independente confirma montagem no estoque" % difficulty["name"],
			solver_ok)
	# Regras da simulação lógica, caso a caso (grade 7×6 manual).
	var no_stones: Array[int] = []
	no_stones.resize(42)
	var manual_barriers: Array[int] = []
	manual_barriers.resize(42)
	manual_barriers.fill(-1)
	manual_barriers[2 * 7 + 3] = ProtectMushroomSession.ORIENTATION_VERTICAL
	var blocked_h: Dictionary = ProtectMushroomSession.simulate(7, 6, 2 * 7 + 6,
		no_stones, manual_barriers, 2 * 7, 1, 0)
	manual_barriers[2 * 7 + 3] = ProtectMushroomSession.ORIENTATION_HORIZONTAL
	var parallel_h: Dictionary = ProtectMushroomSession.simulate(7, 6, 2 * 7 + 6,
		no_stones, manual_barriers, 2 * 7, 1, 0)
	manual_barriers.fill(-1)
	manual_barriers[3 * 7 + 3] = ProtectMushroomSession.ORIENTATION_HORIZONTAL
	var blocked_v: Dictionary = ProtectMushroomSession.simulate(7, 6, 5 * 7 + 3,
		no_stones, manual_barriers, 3, 0, 1)
	manual_barriers[3 * 7 + 3] = ProtectMushroomSession.ORIENTATION_VERTICAL
	var parallel_v: Dictionary = ProtectMushroomSession.simulate(7, 6, 5 * 7 + 3,
		no_stones, manual_barriers, 3, 0, 1)
	check("proteja o cogumelo: barreira perpendicular bloqueia e paralela passa",
		blocked_h["outcome"] == ProtectMushroomSession.OUTCOME_BLOCKED
		and parallel_h["outcome"] == ProtectMushroomSession.OUTCOME_HIT
		and blocked_v["outcome"] == ProtectMushroomSession.OUTCOME_BLOCKED
		and parallel_v["outcome"] == ProtectMushroomSession.OUTCOME_HIT)
	manual_barriers.fill(-1)
	manual_barriers[3 * 7 + 3] = ProtectMushroomSession.ORIENTATION_VERTICAL
	var deflect_v: Dictionary = ProtectMushroomSession.simulate(7, 6, 5 * 7 + 5,
		no_stones, manual_barriers, 7, 1, 1)
	manual_barriers[3 * 7 + 3] = ProtectMushroomSession.ORIENTATION_HORIZONTAL
	var deflect_h: Dictionary = ProtectMushroomSession.simulate(7, 6, 5 * 7 + 5,
		no_stones, manual_barriers, 7, 1, 1)
	check("proteja o cogumelo: diagonal ricocheteia na barreira e desvia",
		deflect_v["outcome"] == ProtectMushroomSession.OUTCOME_DEVIATED
		and deflect_h["outcome"] == ProtectMushroomSession.OUTCOME_DEVIATED)
	manual_barriers.fill(-1)
	var wall_bounce: Dictionary = ProtectMushroomSession.simulate(7, 6, 5 * 7 + 6,
		no_stones, manual_barriers, 7, 1, -1)
	var side_exit: Dictionary = ProtectMushroomSession.simulate(7, 6, 5 * 7 + 6,
		no_stones, manual_barriers, 2 * 7, -1, 0)
	var trapped: Dictionary = ProtectMushroomSession.simulate(7, 6, 5 * 7,
		no_stones, manual_barriers, 3, 0, 1)
	var stone_cells: Array[int] = no_stones.duplicate()
	stone_cells[2 * 7 + 3] = 1
	var stone_block: Dictionary = ProtectMushroomSession.simulate(7, 6, 2 * 7 + 6,
		stone_cells, manual_barriers, 2 * 7, 1, 0)
	check("proteja o cogumelo: parede ricocheteia, lateral desvia, pedra bloqueia e ciclo prende",
		wall_bounce["outcome"] == ProtectMushroomSession.OUTCOME_HIT
		and 1 in wall_bounce["path"]
		and side_exit["outcome"] == ProtectMushroomSession.OUTCOME_DEVIATED
		and trapped["outcome"] == ProtectMushroomSession.OUTCOME_TRAPPED
		and stone_block["outcome"] == ProtectMushroomSession.OUTCOME_BLOCKED)
	# Montar, confirmar, falhar sem perda, girar e confirmar de novo.
	var retry := ProtectMushroomSession.new(definition, 42)
	var solution_cell: int = int(retry._solution[0][0])
	var solution_orientation: int = int(retry._solution[0][1])
	var attempts_before: int = retry.attempts
	var retry_ok: bool = retry.apply_action("place",
		{"cell": solution_cell, "orientation": 1 - solution_orientation}) \
		and retry.apply_action("confirm", {}) and not retry.solved \
		and retry.attempts == attempts_before + 1 \
		and retry.feedback.contains("atingiu o cogumelo") \
		and retry.placed() == 1 \
		and retry.apply_action("rotate", {"cell": solution_cell}) \
		and retry.last_outcomes.is_empty() \
		and retry.apply_action("confirm", {}) and retry.solved \
		and not retry.apply_action("confirm", {}) \
		and not retry.apply_action("remove", {"cell": solution_cell})
	check("proteja o cogumelo: confirmar, falhar sem perda, girar e vencer",
		retry_ok)
	var invalid := ProtectMushroomSession.new(definition, 42)
	var stone_cell: int = invalid.stones.find(1)
	check("proteja o cogumelo: entrada inválida recusada sem alterar",
		not invalid.apply_action("place", {"cell": invalid.mushroom_cell, "orientation": 1})
		and not invalid.apply_action("place", {"cell": invalid.emitter_cells[0], "orientation": 1})
		and not invalid.apply_action("place", {"cell": stone_cell, "orientation": 1})
		and not invalid.apply_action("place", {"cell": -1, "orientation": 1})
		and not invalid.apply_action("place", {"cell": 42, "orientation": 1})
		and not invalid.apply_action("place", {"cell": [], "orientation": 1})
		and not invalid.apply_action("place", {"cell": "3", "orientation": 1})
		and not invalid.apply_action("place", {"cell": 3.5, "orientation": 1})
		and not invalid.apply_action("place", {"cell": 0, "orientation": 2})
		and not invalid.apply_action("place", {"cell": 0})
		and not invalid.apply_action("rotate", {"cell": 0})
		and not invalid.apply_action("remove", {"cell": 0})
		and not invalid.apply_action("set", {"cell": 0, "orientation": 1})
		and invalid.placed() == 0 and invalid.simulations == 0)
	# Estoque limita a montagem; remover devolve a barreira.
	var stock_session := ProtectMushroomSession.new(definition, 7)
	var free_cells: Array[int] = []
	for cell: int in stock_session.columns * stock_session.rows:
		if cell != stock_session.mushroom_cell \
				and cell not in stock_session.emitter_cells \
				and stock_session.stones[cell] == 0:
			free_cells.append(cell)
	var stock_ok: bool = stock_session.apply_action("place",
		{"cell": free_cells[0], "orientation": 1}) \
		and stock_session.apply_action("place",
			{"cell": free_cells[1], "orientation": 0}) \
		and not stock_session.apply_action("place",
			{"cell": free_cells[2], "orientation": 1}) \
		and not stock_session.apply_action("place",
			{"cell": free_cells[0], "orientation": 0}) \
		and stock_session.apply_action("remove", {"cell": free_cells[0]}) \
		and stock_session.apply_action("place",
			{"cell": free_cells[2], "orientation": 1}) \
		and stock_session.placed() == stock_session.barrier_stock
	check("proteja o cogumelo: estoque de barreiras e remoção devolve",
		stock_ok)
	# Isolamento: sessões não compartilham montagem nem resultado.
	var isolated_a := ProtectMushroomSession.new(definition, 42)
	var isolated_b := ProtectMushroomSession.new(definition, 42)
	isolated_a.apply_action("place",
		{"cell": int(isolated_a._solution[0][0]),
		"orientation": int(isolated_a._solution[0][1])})
	isolated_a.apply_action("confirm", {})
	check("proteja o cogumelo: sessões isoladas uma da outra",
		isolated_a.solved and not isolated_b.solved
		and isolated_b.placed() == 0 and isolated_b.simulations == 0)
	# Parâmetros extremos limitados, ainda solucionáveis.
	var extreme := ProtectMushroomSession.new(_mushroom_definition(
		{"columns": 99, "rows": 99, "projectiles": 99, "diagonal": 1,
		"barriers": 99, "stones": 99}), 0)
	var extreme_ok: bool = extreme.columns == 8 and extreme.rows == 6 \
		and extreme.emitter_cells.size() == 3 and extreme.diagonal \
		and extreme.barrier_stock == 5 and not extreme.solved
	for action: Dictionary in solution_actions(extreme):
		extreme_ok = extreme_ok and extreme.apply_action(
			action["action"], action["payload"])
	check("proteja o cogumelo: parâmetros limitados e solucionável",
		extreme_ok and extreme.solved)
	# Vista: cogumelo/emissor numerado/tracejado, botões de rotação,
	# remover, confirmar e teclado emitem intenções.
	var view := ProtectMushroomView.new()
	add_child(view)
	var view_session := ProtectMushroomSession.new(definition, 42)
	view.set_board(view_session.board_state())
	var emitted: Array[Dictionary] = []
	view.action_requested.connect(func(action: String, payload: Dictionary) -> void:
		emitted.append({"action": action, "payload": payload}))
	var preview_cell: int = int(view_session.preview_paths[0][1])
	var view_ok: bool = view._cells.size() == 35 \
		and view._cells[view_session.mushroom_cell].kind \
			== ProtectMushroomView.KIND_MUSHROOM \
		and view._cells[view_session.emitter_cells[0]].kind \
			== ProtectMushroomView.KIND_EMITTER \
		and view._cells[view_session.emitter_cells[0]].emitter_number == 1 \
		and view._cells[preview_cell].path_number == 1 \
		and view._status.text.contains("Esferas: 1") \
		and view._status.text.contains("Barreiras: 0/2") \
		and view._legend.text.contains("ricocheteia") \
		and view._vertical_button.preview == 2
	view._cells[preview_cell].pressed.emit()
	view._horizontal_button.pressed.emit()
	view_ok = view_ok and emitted.size() == 1 \
		and emitted[0]["action"] == "place" \
		and int(emitted[0]["payload"]["cell"]) == preview_cell \
		and int(emitted[0]["payload"]["orientation"]) == 1 \
		and view._horizontal_button.preview == 2 \
		and view._vertical_button.preview == 0
	view_session.apply_action("place",
		{"cell": preview_cell, "orientation": 1})
	view.set_board(view_session.board_state())
	view._cells[preview_cell].pressed.emit()
	view._remove_button.pressed.emit()
	view._cells[preview_cell].pressed.emit()
	view._confirm_button.pressed.emit()
	view_ok = view_ok and emitted.size() == 4 \
		and emitted[1]["action"] == "rotate" \
		and emitted[2]["action"] == "remove" \
		and emitted[3]["action"] == "confirm" \
		and view._remove_button.preview == 2
	var key_event := InputEventKey.new()
	key_event.keycode = KEY_R
	key_event.pressed = true
	view._input(key_event)
	key_event.keycode = KEY_ENTER
	view._input(key_event)
	view_ok = view_ok and emitted.size() == 5 \
		and emitted[4]["action"] == "confirm" \
		and view._vertical_button.preview == 2 \
		and ProtectMushroomView.cursor_step_for_key(KEY_UP) == Vector2i(0, -1) \
		and ProtectMushroomView.cursor_step_for_key(KEY_D) == Vector2i(1, 0) \
		and ProtectMushroomView.cursor_step_for_key(KEY_X) == Vector2i.ZERO
	remove_child(view)
	view.free()
	check("proteja o cogumelo: vista grade/botões/remover/confirmar/teclado",
		view_ok)
	# Lifecycle em rede: seed/solução fora do JSON público (prévia é
	# pública por desenho), concorrência serializada, replay, reset,
	# prazo e recompensa única.
	var run := PuzzleRun.new(definition, "mushroom-net", 42, true)
	var mushroom_session: ProtectMushroomSession = run.session
	var public_state: Dictionary = run.public_state(Time.get_ticks_msec())
	var public_json: String = JSON.stringify(public_state)
	var board_keys: Array = public_state["board"].keys()
	board_keys.sort()
	check("proteja o cogumelo: seed e solução ausentes do estado público",
		not public_json.contains("\"seed\"")
		and not public_json.contains("\"solution\"")
		and board_keys == ["barriers", "columns", "diagonal", "emitter_cells",
			"emitter_dx", "emitter_dy", "feedback", "last_outcomes",
			"last_paths", "mushroom", "placed", "preview_dirs",
			"preview_paths", "projectiles", "rows", "safe_count",
			"simulations", "stock", "stones"])
	var actor_cells: Array[int] = []
	for cell: int in mushroom_session.columns * mushroom_session.rows:
		if cell != mushroom_session.mushroom_cell \
				and cell not in mushroom_session.emitter_cells \
				and mushroom_session.stones[cell] == 0:
			actor_cells.append(cell)
	var actor_a: Dictionary = envelope(run, "place",
		{"cell": actor_cells[0], "orientation": 1})
	var actor_b: Dictionary = envelope(run, "place",
		{"cell": actor_cells[1], "orientation": 0})
	actor_b["revision"] = actor_a["revision"]
	check("proteja o cogumelo: concorrência serializada e replay recusado",
		run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and run.dispatch(actor_b, 2, Time.get_ticks_msec()).is_empty()
		and mushroom_session.placed() == 2
		and not run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and mushroom_session.placed() == 2)
	check("proteja o cogumelo: reset limpa a montagem",
		run.dispatch(envelope(run, "reset", {}), 1,
			Time.get_ticks_msec()).is_empty()
		and mushroom_session.placed() == 0
		and mushroom_session.simulations == 0)
	var deadline_run := PuzzleRun.new(definition, "mushroom-deadline", 42, true)
	deadline_run.expire(deadline_run.deadline_msec)
	check("proteja o cogumelo: prazo do servidor encerra sem prêmio",
		deadline_run.status == "FAILED"
		and not deadline_run.dispatch(envelope(deadline_run, "confirm", {}), 1,
			Time.get_ticks_msec()).is_empty()
		and not deadline_run.take_reward())
	var reward_run := PuzzleRun.new(definition, "mushroom-reward", 5, true)
	for action: Dictionary in solution_actions(reward_run.session):
		reward_run.dispatch(envelope(reward_run, action["action"],
			action["payload"]), 1, Time.get_ticks_msec())
	check("proteja o cogumelo: recompensa uma única vez",
		reward_run.status == "SOLVED" and reward_run.take_reward()
		and not reward_run.take_reward())


func _knight_definition(parameters: Dictionary) -> PuzzleDefinition:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["knight_path"].duplicate(true)
	if not parameters.is_empty():
		definition.parameters = parameters
	return definition


## Busca independente (backtracking com Warnsdorff próprio, sem usar
## a solução do gerador): prova que existe caminho simples do
## início à chegada cobrindo todas as casas livres, com a chegada
## como última casa.
func _knight_solver_ok(session: KnightPathSession) -> bool:
	var visited: Dictionary = {session.start_cell: true}
	var path: Array[int] = [session.start_cell]
	var nodes: Array[int] = [0]
	return _knight_search(session, path, visited, nodes)


func _knight_search(session: KnightPathSession, path: Array[int],
		visited: Dictionary, nodes: Array[int]) -> bool:
	if path.size() == session.total():
		return path[-1] == session.finish_cell
	nodes[0] += 1
	if nodes[0] > 200000:
		return false
	var head: int = path[-1]
	var head_pos := Vector2i(head % session.columns, head / session.columns)
	var deltas: Array[Vector2i] = KnightPathSession.KNIGHT_STEPS \
		if session.knight_jump else KnightPathSession.ORTHOGONAL_STEPS
	var scored: Array = []
	for delta: Vector2i in deltas:
		var pos: Vector2i = head_pos + delta
		if pos.x < 0 or pos.y < 0 or pos.x >= session.columns \
				or pos.y >= session.rows:
			continue
		var next: int = pos.y * session.columns + pos.x
		if session.obstacles[next] == 1 or visited.has(next):
			continue
		if next == session.finish_cell and path.size() < session.total() - 1:
			continue
		var onward: int = 0
		for delta2: Vector2i in deltas:
			var pos2: Vector2i = pos + delta2
			if pos2.x < 0 or pos2.y < 0 or pos2.x >= session.columns \
					or pos2.y >= session.rows:
				continue
			var beyond: int = pos2.y * session.columns + pos2.x
			if session.obstacles[beyond] == 0 and not visited.has(beyond) \
					and beyond != next:
				onward += 1
		scored.append([onward, next])
	scored.sort_custom(func(a: Array, b: Array) -> bool:
		return int(a[0]) < int(b[0]))
	for entry: Array in scored:
		var next: int = int(entry[1])
		visited[next] = true
		path.append(next)
		if _knight_search(session, path, visited, nodes):
			return true
		path.pop_back()
		visited.erase(next)
		if nodes[0] > 200000:
			return false
	return false


func _test_knight_path() -> void:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["knight_path"]
	check("caminho do cavaleiro: prêmio escolha da próxima peça e prazo de rede 90 s",
		definition.reward_kind == "choose_next" and definition.reward_points == 0
		and definition.reward_label == "Escolha a próxima peça entre até 3 da sua fila"
		and definition.network_seconds == 90
		and int(definition.parameters.get("columns", 0)) == 3
		and int(definition.parameters.get("rows", 0)) == 3
		and int(definition.parameters.get("obstacles", -1)) == 0
		and int(definition.parameters.get("knight_jump", -1)) == 0)
	check("caminho do cavaleiro: seleção anti-repetição tem 20 tipos",
		PuzzleRegistry.ORDER.size() == 20 and "knight_path" in PuzzleRegistry.ORDER
		and PuzzleRegistry.DEFINITIONS.size() == 19)
	# Fácil em jogo (3×3 sem pedras); médio (4×4), difícil (5×4 com
	# pedras e desvios) e variante de salto em L (5×5) só por
	# parâmetros. Seeds 0–99: reproduzíveis, diversas, percurso
	# gerado vence passo a passo e reset volta ao início. No 3×3 os
	# tabuleiros possíveis são poucos por construção (pontas do
	# percurso), por isso o limiar de diversidade é menor.
	var difficulties: Array[Dictionary] = [
		{"name": "fácil 3×3", "parameters": {}, "total": 9, "stones": 0,
			"knight": false, "min_boards": 12, "min_solutions": 18,
			"solver_seeds": 10},
		{"name": "médio 4×4", "parameters": {"columns": 4, "rows": 4,
			"obstacles": 0, "knight_jump": 0}, "total": 16, "stones": 0,
			"knight": false, "min_boards": 50, "min_solutions": 60,
			"solver_seeds": 10},
		{"name": "difícil pedras e desvios", "parameters": {"columns": 5,
			"rows": 4, "obstacles": 4, "knight_jump": 0}, "total": 16,
			"stones": 4, "knight": false, "min_boards": 90,
			"min_solutions": 90, "solver_seeds": 10},
		{"name": "variante salto em L", "parameters": {"columns": 5,
			"rows": 5, "obstacles": 0, "knight_jump": 1}, "total": 25,
			"stones": 0, "knight": true, "min_boards": 40,
			"min_solutions": 70, "solver_seeds": 5},
	]
	for difficulty: Dictionary in difficulties:
		var tuned: PuzzleDefinition = _knight_definition(difficulty["parameters"])
		var ok: bool = true
		var boards: Dictionary = {}
		var solutions: Dictionary = {}
		for seed_value: int in 100:
			var session := KnightPathSession.new(tuned, seed_value)
			var repeated := KnightPathSession.new(tuned, seed_value)
			boards[str(session.obstacles) + str(session.start_cell)
				+ "/" + str(session.finish_cell)] = true
			solutions[str(session._solution)] = true
			ok = ok and session.obstacles == repeated.obstacles \
				and session.start_cell == repeated.start_cell \
				and session.finish_cell == repeated.finish_cell \
				and session._solution == repeated._solution \
				and not session.solved and not session.failed \
				and session.path == [session.start_cell] \
				and session.total() == int(difficulty["total"]) \
				and session.obstacles.count(1) == int(difficulty["stones"]) \
				and session.knight_jump == bool(difficulty["knight"]) \
				and session._solution.size() == session.total() \
				and session._solution[0] == session.start_cell \
				and session._solution[-1] == session.finish_cell \
				and not session.next_cells().is_empty() \
				and session.finish_cell not in session.next_cells()
			for action: Dictionary in solution_actions(session):
				ok = ok and session.apply_action(action["action"], action["payload"])
			ok = ok and session.solved and session.path == session._solution \
				and session.feedback.contains("Caminho completo")
			session.reset()
			ok = ok and not session.solved \
				and session.path == [session.start_cell] and session.progress == 0
		check("caminho do cavaleiro %s: seeds 0–99 reproduzíveis, diversas, solucionáveis e reset" % difficulty["name"],
			ok and boards.size() >= int(difficulty["min_boards"])
			and solutions.size() >= int(difficulty["min_solutions"]))
		var solver_ok: bool = true
		for seed_value: int in int(difficulty["solver_seeds"]):
			solver_ok = solver_ok and _knight_solver_ok(
				KnightPathSession.new(tuned, seed_value))
		check("caminho do cavaleiro %s: busca independente confirma caminho completo" % difficulty["name"],
			solver_ok)
	# Regras caso a caso em tabuleiro manual 3×3 (início 0, chegada 1).
	var manual := KnightPathSession.new(definition, 42)
	manual.columns = 3
	manual.rows = 3
	manual.obstacles = [0, 0, 0, 0, 0, 0, 0, 0, 0]
	manual.start_cell = 0
	manual.finish_cell = 1
	manual.knight_jump = false
	manual.reset()
	var rules_ok: bool = manual.apply_action("undo", {}) \
		and manual.feedback.contains("Nada para desfazer") \
		and manual.path == [0] \
		and manual.apply_action("step", {"cell": 1}) \
		and manual.feedback.contains("última casa") and manual.path == [0] \
		and manual.apply_action("step", {"cell": 4}) \
		and manual.feedback.contains("Passo ilegal") and manual.path == [0] \
		and manual.apply_action("step", {"cell": 3}) and manual.path == [0, 3] \
		and manual.apply_action("step", {"cell": 0}) \
		and manual.feedback.contains("já visitada") and manual.path == [0, 3] \
		and not manual.solved \
		and manual.apply_action("undo", {}) and manual.path == [0]
	manual.finish_cell = 8
	manual.reset()
	rules_ok = rules_ok and manual.apply_action("step", {"cell": 3}) \
		and manual.apply_action("step", {"cell": 4}) \
		and manual.apply_action("step", {"cell": 7}) \
		and manual.apply_action("step", {"cell": 6}) \
		and manual.feedback.contains("Beco sem saída") and not manual.solved \
		and manual.apply_action("undo", {}) and manual.path[-1] == 7
	check("caminho do cavaleiro: chegada cedo, diagonal, revisita, desfazer e beco",
		rules_ok)
	# Passo que corta casas restantes avisa sem falhar (4×4 manual).
	var cut := KnightPathSession.new(definition, 42)
	cut.columns = 4
	cut.rows = 4
	cut.obstacles = []
	cut.obstacles.resize(16)
	cut.start_cell = 0
	cut.finish_cell = 3
	cut.knight_jump = false
	cut.reset()
	var cut_ok: bool = true
	for cell: int in [1, 2, 6, 10, 14, 13, 12, 8, 4]:
		cut_ok = cut_ok and cut.apply_action("step", {"cell": cell})
	check("caminho do cavaleiro: passo que corta casas avisa para desfazer",
		cut_ok and cut.feedback.contains("cortou casas") and not cut.solved
		and not cut.failed and cut.apply_action("undo", {}))
	# Pedra e salto ilegal na variante em L: feedback, caminho intacto.
	var hard := KnightPathSession.new(_knight_definition(
		{"columns": 5, "rows": 4, "obstacles": 4, "knight_jump": 0}), 42)
	var stone_cell: int = hard.obstacles.find(1)
	var jumper := KnightPathSession.new(_knight_definition(
		{"columns": 5, "rows": 5, "obstacles": 0, "knight_jump": 1}), 42)
	var orthogonal_cell: int = -1
	for next: int in KnightPathSession.neighbors_of(jumper.start_cell, 5, 5, false):
		if next != jumper.finish_cell:
			orthogonal_cell = next
			break
	check("caminho do cavaleiro: pedra bloqueia e ortogonal é salto ilegal no L",
		hard.apply_action("step", {"cell": stone_cell})
		and hard.feedback.contains("Pedra") and hard.path.size() == 1
		and jumper.apply_action("step", {"cell": orthogonal_cell})
		and jumper.feedback.contains("Salto ilegal") and jumper.path.size() == 1
		and jumper.apply_action("step", {"cell": jumper.next_cells()[0]})
		and jumper.path.size() == 2)
	# Entrada inválida recusada sem alterar; após vencer, tudo recusado.
	var invalid := KnightPathSession.new(definition, 42)
	var invalid_ok: bool = not invalid.apply_action("step", {"cell": -1}) \
		and not invalid.apply_action("step", {"cell": 9}) \
		and not invalid.apply_action("step", {"cell": []}) \
		and not invalid.apply_action("step", {"cell": "3"}) \
		and not invalid.apply_action("step", {"cell": 1.5}) \
		and not invalid.apply_action("step", {}) \
		and not invalid.apply_action("jump", {"cell": 1}) \
		and invalid.path.size() == 1
	for action: Dictionary in solution_actions(invalid):
		invalid_ok = invalid_ok and invalid.apply_action(
			action["action"], action["payload"])
	check("caminho do cavaleiro: entrada inválida recusada e vitória é terminal",
		invalid_ok and invalid.solved
		and not invalid.apply_action("undo", {})
		and not invalid.apply_action("step", {"cell": invalid.start_cell}))
	# Isolamento entre sessões e parâmetros extremos limitados.
	var isolated_a := KnightPathSession.new(definition, 42)
	var isolated_b := KnightPathSession.new(definition, 42)
	isolated_a.apply_action("step", {"cell": isolated_a._solution[1]})
	var extreme := KnightPathSession.new(_knight_definition(
		{"columns": 99, "rows": 99, "obstacles": 99, "knight_jump": 1}), 0)
	var extreme_ok: bool = extreme.columns == 6 and extreme.rows == 6 \
		and extreme.obstacles.count(1) <= 12 and not extreme.solved
	for action: Dictionary in solution_actions(extreme):
		extreme_ok = extreme_ok and extreme.apply_action(
			action["action"], action["payload"])
	check("caminho do cavaleiro: sessões isoladas e parâmetros limitados solucionáveis",
		isolated_a.path.size() == 2 and isolated_b.path.size() == 1
		and extreme_ok and extreme.solved)
	# Vista: glifos, contorno do próximo passo, toque, arraste,
	# desfazer e teclado emitem intenções; variante em L ensina o salto.
	var view := KnightPathView.new()
	add_child(view)
	var view_session := KnightPathSession.new(definition, 42)
	view.set_board(view_session.board_state())
	var emitted: Array[Dictionary] = []
	view.action_requested.connect(func(action: String, payload: Dictionary) -> void:
		emitted.append({"action": action, "payload": payload}))
	var next_cell: int = view_session.next_cells()[0]
	var view_ok: bool = view._tiles.size() == 9 \
		and view._tiles[view_session.start_cell].text == "♞" \
		and view._tiles[view_session.finish_cell].text == "★" \
		and view._tiles[next_cell].preview == 1 \
		and view._tiles[view_session.start_cell].preview == 2 \
		and view._status.text.contains("Casas visitadas: 1 de 9") \
		and view._legend.text.contains("cavaleiro") \
		and view._legend.text.contains("chegada") \
		and view._undo_button.disabled
	view._press_cell(next_cell)
	view_session.apply_action("step", {"cell": next_cell})
	view.set_board(view_session.board_state())
	view_ok = view_ok and emitted.size() == 1 \
		and emitted[0]["action"] == "step" \
		and int(emitted[0]["payload"]["cell"]) == next_cell \
		and view._tiles[next_cell].text == "♞" \
		and view._tiles[view_session.start_cell].text == "1" \
		and not view._undo_button.disabled
	view._press_cell(view_session.start_cell)
	view._undo_button.pressed.emit()
	var key_event := InputEventKey.new()
	key_event.keycode = KEY_Z
	key_event.pressed = true
	view._input(key_event)
	view_ok = view_ok and emitted.size() == 4 \
		and emitted[1]["action"] == "undo" \
		and emitted[2]["action"] == "undo" \
		and emitted[3]["action"] == "undo" \
		and KnightPathView.direction_for_key(KEY_UP) == 0 \
		and KnightPathView.direction_for_key(KEY_D) == 1 \
		and KnightPathView.direction_for_key(KEY_X) == -1
	# Arraste a partir do cavaleiro emite o passo e voltar desfaz.
	view_session.reset()
	view.set_board(view_session.board_state())
	view._dragging = true
	view._drag_cell = view_session.start_cell
	view._drag_path = [view_session.start_cell]
	view._drag_to(next_cell)
	view._drag_to(view_session.start_cell)
	view._dragging = false
	view_ok = view_ok and emitted.size() == 6 \
		and emitted[4]["action"] == "step" \
		and int(emitted[4]["payload"]["cell"]) == next_cell \
		and emitted[5]["action"] == "undo"
	var jumper_view_session := KnightPathSession.new(_knight_definition(
		{"columns": 5, "rows": 5, "obstacles": 0, "knight_jump": 1}), 42)
	view.set_board(jumper_view_session.board_state())
	var emitted_before: int = emitted.size()
	key_event.keycode = KEY_RIGHT
	view._input(key_event)
	view_ok = view_ok and view._tiles.size() == 25 \
		and view._legend.text.contains("salto em L") \
		and emitted.size() == emitted_before
	remove_child(view)
	view.free()
	check("caminho do cavaleiro: vista glifos/toque/arraste/desfazer/teclado/L",
		view_ok)
	# Lifecycle em rede: seed/solução fora do JSON público,
	# concorrência serializada, replay, reset, prazo e recompensa única.
	var run := PuzzleRun.new(definition, "knight-net", 42, true)
	var knight_session: KnightPathSession = run.session
	var public_state: Dictionary = run.public_state(Time.get_ticks_msec())
	var public_json: String = JSON.stringify(public_state)
	var board_keys: Array = public_state["board"].keys()
	board_keys.sort()
	check("caminho do cavaleiro: seed e solução ausentes do estado público",
		not public_json.contains("\"seed\"")
		and not public_json.contains("\"solution\"")
		and board_keys == ["columns", "feedback", "finish", "knight_jump",
			"next_cells", "obstacles", "path", "rows", "start", "total",
			"visited_count"])
	var actor_a: Dictionary = envelope(run, "step",
		{"cell": knight_session._solution[1]})
	var actor_b: Dictionary = envelope(run, "step",
		{"cell": knight_session._solution[1]})
	actor_b["revision"] = actor_a["revision"]
	check("caminho do cavaleiro: concorrência serializada e replay recusado",
		run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and run.dispatch(actor_b, 2, Time.get_ticks_msec()).is_empty()
		and knight_session.path.size() == 2
		and knight_session.feedback.contains("já está aqui")
		and not run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and knight_session.path.size() == 2)
	check("caminho do cavaleiro: reset volta ao início",
		run.dispatch(envelope(run, "reset", {}), 1,
			Time.get_ticks_msec()).is_empty()
		and knight_session.path == [knight_session.start_cell])
	var deadline_run := PuzzleRun.new(definition, "knight-deadline", 42, true)
	deadline_run.expire(deadline_run.deadline_msec)
	check("caminho do cavaleiro: prazo do servidor encerra sem prêmio",
		deadline_run.status == "FAILED"
		and not deadline_run.dispatch(envelope(deadline_run, "undo", {}), 1,
			Time.get_ticks_msec()).is_empty()
		and not deadline_run.take_reward())
	var reward_run := PuzzleRun.new(definition, "knight-reward", 5, true)
	for action: Dictionary in solution_actions(reward_run.session):
		reward_run.dispatch(envelope(reward_run, action["action"],
			action["payload"]), 1, Time.get_ticks_msec())
	check("caminho do cavaleiro: recompensa uma única vez",
		reward_run.status == "SOLVED" and reward_run.take_reward()
		and not reward_run.take_reward())


func _sort_definition(parameters: Dictionary) -> PuzzleDefinition:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["elemental_sort"].duplicate(true)
	if not parameters.is_empty():
		definition.parameters = parameters
	return definition


## Busca independente em largura (estado canônico com recipientes
## ordenados, sem usar a solução do gerador): prova que existe
## sequência de transferências legais que agrupa cada elemento.
func _sort_solver_ok(session: ElementalSortSession) -> bool:
	var start: Array = []
	for tube: Array in session.tubes:
		start.append(tube.duplicate())
	var visited: Dictionary = {_sort_key(start): true}
	var queue: Array = [start]
	var cursor: int = 0
	while cursor < queue.size() and cursor < 200000:
		var state: Array = queue[cursor]
		cursor += 1
		var occupied: int = 0
		var pure: bool = true
		for tube: Array in state:
			if tube.is_empty():
				continue
			occupied += 1
			for crystal: int in tube:
				pure = pure and crystal == int(tube[0])
		if occupied == session.elements and pure:
			return true
		for from_tube: int in state.size():
			if state[from_tube].is_empty():
				continue
			for to_tube: int in state.size():
				if from_tube == to_tube \
						or state[to_tube].size() >= session.capacity \
						or (not state[to_tube].is_empty()
							and int(state[to_tube][-1])
								!= int(state[from_tube][-1])):
					continue
				if state[to_tube].is_empty():
					var only_pure: bool = true
					for crystal: int in state[from_tube]:
						only_pure = only_pure \
							and crystal == int(state[from_tube][0])
					if only_pure:
						continue
				var next_state: Array = []
				for tube: Array in state:
					next_state.append(tube.duplicate())
				next_state[to_tube].append(next_state[from_tube].pop_back())
				var key: String = _sort_key(next_state)
				if not visited.has(key):
					visited[key] = true
					queue.append(next_state)
	return false


func _sort_key(state: Array) -> String:
	var parts: Array[String] = []
	for tube: Array in state:
		parts.append(str(tube))
	parts.sort()
	return "|".join(parts)


func _test_elemental_sort() -> void:
	var definition: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["elemental_sort"]
	check("ordenação elemental: prêmio +300 pontos e prazo de rede 90 s",
		definition.reward_kind == "points" and definition.reward_points == 300
		and definition.reward_label == "+300 pontos compartilhados"
		and definition.network_seconds == 90
		and int(definition.parameters.get("elements", 0)) == 3
		and int(definition.parameters.get("capacity", 0)) == 4
		and int(definition.parameters.get("aux_tubes", 0)) == 2)
	check("ordenação elemental: seleção anti-repetição tem 20 tipos",
		PuzzleRegistry.ORDER.size() == 20 and "elemental_sort" in PuzzleRegistry.ORDER
		and PuzzleRegistry.DEFINITIONS.size() == 19)
	# Fácil em jogo (3 elementos, capacidade 4, 2 auxiliares);
	# médio (4 elementos), difícil (5 elementos, 1 auxiliar) e
	# capacidade 3 só por parâmetros. Seeds 0–99: reproduzíveis,
	# diversas, invariantes de inventário, solução gerada vence e
	# reset restaura o tabuleiro inicial.
	var difficulties: Array[Dictionary] = [
		{"name": "fácil 3 elementos", "parameters": {}, "elements": 3,
			"capacity": 4, "aux": 2, "min_boards": 50, "solver_seeds": 10},
		{"name": "médio 4 elementos", "parameters": {"elements": 4,
			"capacity": 4, "aux_tubes": 2}, "elements": 4,
			"capacity": 4, "aux": 2, "min_boards": 80, "solver_seeds": 5},
		{"name": "difícil 5 elementos 1 auxiliar", "parameters": {
			"elements": 5, "capacity": 4, "aux_tubes": 1},
			"elements": 5, "capacity": 4, "aux": 1,
			"min_boards": 80, "solver_seeds": 3},
		{"name": "capacidade 3", "parameters": {"elements": 4,
			"capacity": 3, "aux_tubes": 2}, "elements": 4,
			"capacity": 3, "aux": 2, "min_boards": 80, "solver_seeds": 5},
	]
	for difficulty: Dictionary in difficulties:
		var tuned: PuzzleDefinition = _sort_definition(difficulty["parameters"])
		var ok: bool = true
		var boards: Dictionary = {}
		for seed_value: int in 100:
			var session := ElementalSortSession.new(tuned, seed_value)
			var repeated := ElementalSortSession.new(tuned, seed_value)
			boards[str(session.tubes)] = true
			var counts: Array[int] = []
			counts.resize(session.elements)
			var mixed: int = 0
			var complete: int = 0
			for tube: Array in session.tubes:
				ok = ok and tube.size() <= session.capacity
				var pure: bool = not tube.is_empty()
				for crystal: int in tube:
					counts[crystal] += 1
					pure = pure and crystal == int(tube[0])
				if not tube.is_empty() and not pure:
					mixed += 1
				if tube.size() == session.capacity and pure:
					complete += 1
			for count: int in counts:
				ok = ok and count == session.capacity
			ok = ok and session.tubes == repeated.tubes \
				and session._solution == repeated._solution \
				and not session.solved and not session.failed \
				and session.elements == int(difficulty["elements"]) \
				and session.capacity == int(difficulty["capacity"]) \
				and session.aux_tubes == int(difficulty["aux"]) \
				and session.tube_count() == session.elements + session.aux_tubes \
				and mixed >= session.elements and complete == 0 \
				and session.grouped_count() == 0 and session.moves == 0
			for action: Dictionary in solution_actions(session):
				ok = ok and session.apply_action(action["action"],
					action["payload"])
			ok = ok and session.solved \
				and session.grouped_count() == session.elements \
				and session.feedback.contains("Cristais separados")
			session.reset()
			ok = ok and not session.solved and session.moves == 0 \
				and session.selected == -1 \
				and session.tubes == session._initial
		check("ordenação elemental %s: seeds 0–99 reproduzíveis, diversas, conservadas, solucionáveis e reset" % difficulty["name"],
			ok and boards.size() >= int(difficulty["min_boards"]))
		var solver_ok: bool = true
		for seed_value: int in int(difficulty["solver_seeds"]):
			solver_ok = solver_ok and _sort_solver_ok(
				ElementalSortSession.new(tuned, seed_value))
		check("ordenação elemental %s: busca independente confirma agrupamento" % difficulty["name"],
			solver_ok)
	# Regras caso a caso em tabuleiro manual (capacidade 3).
	var manual := ElementalSortSession.new(definition, 42)
	manual.elements = 3
	manual.capacity = 3
	manual.aux_tubes = 2
	manual._initial = [[0, 1, 0], [1, 2], [2, 0, 2], [], [1]]
	manual.reset()
	var rules_ok: bool = manual.apply_action("select", {"tube": 3}) \
		and manual.feedback.contains("vazio") and manual.selected == -1 \
		and manual.apply_action("select", {"tube": 0}) \
		and manual.selected == 0 \
		and manual.legal_destinations() == [3] \
		and manual.feedback.contains("Fogo") \
		and manual.apply_action("select", {"tube": 1}) \
		and manual.feedback.contains("Topo incompatível") \
		and manual.selected == 0 and manual.moves == 0 \
		and manual.apply_action("select", {"tube": 0}) \
		and manual.selected == -1 \
		and manual.apply_action("move", {"from": 0, "to": 0}) \
		and manual.feedback.contains("mesmo recipiente") \
		and manual.apply_action("move", {"from": 3, "to": 4}) \
		and manual.feedback.contains("vazio") \
		and manual.apply_action("move", {"from": 0, "to": 2}) \
		and manual.feedback.contains("cheio") and manual.moves == 0 \
		and manual.apply_action("undo", {}) \
		and manual.feedback.contains("Nada para desfazer") \
		and manual.apply_action("select", {"tube": 0}) \
		and manual.apply_action("select", {"tube": 3}) \
		and manual.tubes[3] == [0] and manual.moves == 1 \
		and manual.selected == -1 \
		and manual.apply_action("undo", {}) \
		and manual.tubes == manual._initial and manual.moves == 0
	check("ordenação elemental: seleção, topo incompatível, cheio, vazio, mesmo recipiente e desfazer",
		rules_ok)
	# Elemento dividido em recipientes puros não vence; juntar vence
	# (solução alternativa fora da sequência gerada).
	manual._initial = [[0, 0], [1, 1, 1], [2, 2, 2], [0], []]
	manual.reset()
	check("ordenação elemental: dividido não vence, agrupar vence",
		not manual.solved and manual.grouped_count() == 2
		and manual.apply_action("move", {"from": 3, "to": 0})
		and manual.solved and manual.grouped_count() == 3)
	# Beco sem movimentos úteis avisa sem falhar.
	var stuck := ElementalSortSession.new(definition, 42)
	stuck.elements = 3
	stuck.capacity = 2
	stuck.aux_tubes = 0
	stuck._initial = [[0, 1], [1, 2], [2, 0]]
	stuck.reset()
	stuck._refresh("")
	check("ordenação elemental: beco avisa para desfazer sem falhar",
		stuck.feedback.contains("Sem movimentos úteis")
		and not stuck.solved and not stuck.failed)
	# Entrada inválida recusada sem alterar; após vencer, terminal.
	var invalid := ElementalSortSession.new(definition, 42)
	var invalid_ok: bool = not invalid.apply_action("select", {"tube": -1}) \
		and not invalid.apply_action("select", {"tube": 5}) \
		and not invalid.apply_action("select", {"tube": []}) \
		and not invalid.apply_action("select", {"tube": "1"}) \
		and not invalid.apply_action("select", {"tube": 1.5}) \
		and not invalid.apply_action("select", {}) \
		and not invalid.apply_action("move", {"from": 0}) \
		and not invalid.apply_action("move", {"from": 0, "to": 99}) \
		and not invalid.apply_action("pour", {"tube": 0}) \
		and invalid.moves == 0 and invalid.selected == -1
	for action: Dictionary in solution_actions(invalid):
		invalid_ok = invalid_ok and invalid.apply_action(
			action["action"], action["payload"])
	check("ordenação elemental: entrada inválida recusada e vitória é terminal",
		invalid_ok and invalid.solved
		and not invalid.apply_action("undo", {})
		and not invalid.apply_action("select", {"tube": 0}))
	# Isolamento entre sessões e parâmetros extremos limitados.
	var isolated_a := ElementalSortSession.new(definition, 42)
	var isolated_b := ElementalSortSession.new(definition, 42)
	var first_step: Array = isolated_a._solution[0]
	isolated_a.apply_action("move", {"from": int(first_step[0]),
		"to": int(first_step[1])})
	var extreme := ElementalSortSession.new(_sort_definition(
		{"elements": 99, "capacity": 99, "aux_tubes": 99}), 0)
	var extreme_ok: bool = extreme.elements == 5 and extreme.capacity == 4 \
		and extreme.aux_tubes == 2 and not extreme.solved
	for action: Dictionary in solution_actions(extreme):
		extreme_ok = extreme_ok and extreme.apply_action(
			action["action"], action["payload"])
	check("ordenação elemental: sessões isoladas e parâmetros limitados solucionáveis",
		isolated_a.moves == 1 and isolated_b.moves == 0
		and extreme_ok and extreme.solved)
	# Vista: glifos, marcadores de origem/destino, legenda com
	# nomes, toque, teclado e desfazer emitem intenções.
	var view := ElementalSortView.new()
	add_child(view)
	var view_session := ElementalSortSession.new(definition, 42)
	view.set_board(view_session.board_state())
	var emitted: Array[Dictionary] = []
	view.action_requested.connect(func(action: String, payload: Dictionary) -> void:
		emitted.append({"action": action, "payload": payload}))
	var origin: int = int(view_session._solution[0][0])
	var dest: int = int(view_session._solution[0][1])
	view_session.apply_action("select", {"tube": origin})
	view.set_board(view_session.board_state())
	var top_element: int = view_session.top_of(origin)
	var view_ok: bool = view._tube_panels.size() == 5 \
		and view._markers[origin].text == "▼" \
		and view._markers[dest].text == "◇" \
		and view._legend.text.contains("▲ Fogo") \
		and view._legend.text.contains("● Gelo") \
		and view._legend.text.contains("■ Natureza") \
		and view._status.text.contains("Agrupados: 0 de 3") \
		and view._undo_button.disabled
	var top_label: Label = view._crystal_labels[origin][
		view_session.capacity - view_session.tubes[origin].size()]
	view_ok = view_ok and top_label.text \
		== ElementalSortSession.ELEMENT_GLYPHS[top_element]
	view._press_tube(dest)
	view_session.apply_action("select", {"tube": dest})
	view.set_board(view_session.board_state())
	view_ok = view_ok and emitted.size() == 1 \
		and emitted[0]["action"] == "select" \
		and int(emitted[0]["payload"]["tube"]) == dest \
		and not view._undo_button.disabled
	view._undo_button.pressed.emit()
	var key_event := InputEventKey.new()
	key_event.keycode = KEY_2
	key_event.pressed = true
	view._input(key_event)
	key_event.keycode = KEY_Z
	view._input(key_event)
	view_ok = view_ok and emitted.size() == 4 \
		and emitted[1]["action"] == "undo" \
		and emitted[2]["action"] == "select" \
		and int(emitted[2]["payload"]["tube"]) == 1 \
		and emitted[3]["action"] == "undo" \
		and ElementalSortView.tube_for_key(KEY_1) == 0 \
		and ElementalSortView.tube_for_key(KEY_7) == 6 \
		and ElementalSortView.tube_for_key(KEY_X) == -1
	# Recipiente agrupado mostra ✓ na legenda do recipiente.
	view_session._initial = [[0, 0, 0, 0], [1, 1], [2, 2], [], []]
	view_session.reset()
	view.set_board(view_session.board_state())
	view_ok = view_ok and view._tube_captions[0].text == "1 ✓"
	remove_child(view)
	view.free()
	check("ordenação elemental: vista glifos/marcadores/toque/teclado/desfazer/agrupado",
		view_ok)
	# Lifecycle em rede: seed/solução fora do JSON público,
	# seleção compartilhada entre atores, replay, reset, prazo e
	# recompensa única.
	var run := PuzzleRun.new(definition, "sort-net", 42, true)
	var sort_session: ElementalSortSession = run.session
	var public_state: Dictionary = run.public_state(Time.get_ticks_msec())
	var public_json: String = JSON.stringify(public_state)
	var board_keys: Array = public_state["board"].keys()
	board_keys.sort()
	check("ordenação elemental: seed e solução ausentes do estado público",
		not public_json.contains("\"seed\"")
		and not public_json.contains("\"solution\"")
		and board_keys == ["aux_tubes", "capacity", "destinations",
			"elements", "feedback", "grouped", "moves", "selected",
			"tubes"])
	var net_origin: int = int(sort_session._solution[0][0])
	var net_dest: int = int(sort_session._solution[0][1])
	var actor_a: Dictionary = envelope(run, "select", {"tube": net_origin})
	var actor_b: Dictionary = envelope(run, "select", {"tube": net_dest})
	actor_b["revision"] = actor_a["revision"]
	check("ordenação elemental: seleção compartilhada serializada e replay recusado",
		run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and sort_session.selected == net_origin
		and run.dispatch(actor_b, 2, Time.get_ticks_msec()).is_empty()
		and sort_session.moves == 1 and sort_session.selected == -1
		and not run.dispatch(actor_a, 1, Time.get_ticks_msec()).is_empty()
		and sort_session.moves == 1)
	check("ordenação elemental: reset restaura recipientes",
		run.dispatch(envelope(run, "reset", {}), 1,
			Time.get_ticks_msec()).is_empty()
		and sort_session.tubes == sort_session._initial
		and sort_session.moves == 0)
	var deadline_run := PuzzleRun.new(definition, "sort-deadline", 42, true)
	deadline_run.expire(deadline_run.deadline_msec)
	check("ordenação elemental: prazo do servidor encerra sem prêmio",
		deadline_run.status == "FAILED"
		and not deadline_run.dispatch(envelope(deadline_run, "undo", {}), 1,
			Time.get_ticks_msec()).is_empty()
		and not deadline_run.take_reward())
	var reward_run := PuzzleRun.new(definition, "sort-reward", 5, true)
	for action: Dictionary in solution_actions(reward_run.session):
		reward_run.dispatch(envelope(reward_run, action["action"],
			action["payload"]), 1, Time.get_ticks_msec())
	check("ordenação elemental: recompensa uma única vez",
		reward_run.status == "SOLVED" and reward_run.take_reward()
		and not reward_run.take_reward())


func _balance_solution(target: int, stock: Array = [3, 2, 1],
		exact_pieces: int = 0) -> Array:
	for a: int in int(stock[0]) + 1:
		for b: int in int(stock[1]) + 1:
			for c: int in int(stock[2]) + 1:
				if a + b * 2 + c * 3 != target:
					continue
				if exact_pieces > 0 and a + b + c != exact_pieces:
					continue
				return [a, b, c]
	return []


func envelope(run: PuzzleRun, action: String, payload: Dictionary) -> Dictionary:
	action_serial += 1
	return {"version": 1, "instance_id": run.instance_id, "revision": run.revision,
		"action_id": action_serial, "action": action, "payload": payload}



## Busca independente de encaixe exato (qualquer layout/dificuldade).
func _crown_fit_solution(session: CrownFitSession) -> Array[Dictionary]:
	var placed: Array = []
	for i: int in session.shapes.size():
		placed.append(null)
	var occupied: Dictionary = {}
	if _crown_search(session, 0, placed, occupied):
		var actions: Array[Dictionary] = []
		for i: int in placed.size():
			actions.append({"action": "place", "payload": placed[i]})
		return actions
	return []


func _crown_search(session: CrownFitSession, piece: int, placed: Array,
		occupied: Dictionary) -> bool:
	if piece >= session.shapes.size():
		return occupied.size() == session.mask.size()
	for rotation: int in 4:
		var cells: Array[Vector2i] = CrownFitSession.rotated_cells(
			session.shapes[piece], rotation)
		for y: int in session.height:
			for x: int in session.width:
				var fits: bool = true
				for offset: Vector2i in cells:
					var cell: int = (y + offset.y) * session.width + x + offset.x
					if x + offset.x >= session.width or y + offset.y >= session.height \
							or cell not in session.mask or occupied.has(cell):
						fits = false
						break
				if not fits:
					continue
				for offset: Vector2i in cells:
					occupied[(y + offset.y) * session.width + x + offset.x] = piece
				placed[piece] = {"piece": piece, "x": x, "y": y,
					"rotation": rotation}
				if _crown_search(session, piece + 1, placed, occupied):
					return true
				for offset: Vector2i in cells:
					occupied.erase((y + offset.y) * session.width + x + offset.x)
				placed[piece] = null
	return false


## Catálogo elegível, bolsa embaralhada, dificuldade por fase e
## presets médio/difícil solucionáveis (entrega que fecha a expansão).
func _test_catalog_selection() -> void:
	var legacy: PuzzleDefinition = load("res://puzzles/data/durante_fase1.tres")
	# Mapeamento fase -> dificuldade/bioma nos dados.
	var mapping: Array = []
	for stage: StageDefinition in StageCatalog.all():
		mapping.append([stage.biome, stage.puzzle_difficulty])
	check("catálogo: Floresta fase 1 fácil, 2 média, 3 difícil",
		mapping == [["floresta", 1], ["floresta", 2], ["floresta", 3]])
	# Elegibilidade estrita: 20 tipos em todo contexto atual; a
	# dificuldade aplicada é a da fase, exceto o teto de rede do
	# MP06 (justiça temporal, ADR-0009), que entra fácil em rede.
	var eligible_ok: bool = true
	for difficulty: int in [1, 2, 3]:
		for network: bool in [false, true]:
			for players: int in [1, 2, 3, 4]:
				var selector := PuzzleSelector.new(7)
				var entries: Array[Dictionary] = selector.eligible(
					legacy, "floresta", difficulty, network, players)
				eligible_ok = eligible_ok and entries.size() == 20
				for entry: Dictionary in entries:
					var expected: int = 1 if network \
						and str(entry["kind"]) == "arcane_reflex" else difficulty
					eligible_ok = eligible_ok \
						and int(entry["difficulty"]) == expected
	check("catálogo: 20 tipos elegíveis por fase/modo/jogadores (MP06 fácil em rede)",
		eligible_ok)
	check("catálogo: bioma sem tipos e jogadores fora da faixa esvaziam o filtro",
		PuzzleSelector.new(7).eligible(legacy, "deserto", 1, false, 1).is_empty()
		and PuzzleSelector.new(7).eligible(legacy, "floresta", 1, true, 5).is_empty())
	# Fallback declarado: relaxa bioma, depois jogadores; nunca trava.
	var biome_fallback: Dictionary = PuzzleSelector.new(11).draw(
		legacy, "deserto", 2, false, 1)
	var players_fallback: Dictionary = PuzzleSelector.new(11).draw(
		legacy, "floresta", 3, true, 5)
	check("catálogo: fallback de bioma e de jogadores sem travar",
		str(biome_fallback["fallback"]) == "bioma"
		and int(biome_fallback["difficulty"]) == 2
		and str(players_fallback["fallback"]) == "jogadores")
	# Fallback de dificuldade: tipo que só suporta fácil recebe a
	# mais próxima; teto de rede limita sem excluir.
	var fake := PuzzleDefinition.new()
	fake.supported_difficulties = [1]
	var probe := PuzzleSelector.new(1)
	check("catálogo: dificuldade relaxa para a suportada mais próxima",
		probe._applied_difficulty(fake, 3, false, true) == 1
		and probe._applied_difficulty(fake, 3, false, false) == 0)
	# Bolsa embaralhada: 20 sem repetir, virada sem repetir o último,
	# determinística com seed fixa e diferente com outra seed.
	var first_run: Array[String] = []
	var selector_a := PuzzleSelector.new(4242)
	for i: int in 40:
		first_run.append(str(selector_a.draw(legacy, "floresta", 1, false, 1)["kind"]))
	var second_run: Array[String] = []
	var selector_b := PuzzleSelector.new(4242)
	for i: int in 40:
		second_run.append(str(selector_b.draw(legacy, "floresta", 1, false, 1)["kind"]))
	var other_seed: Array[String] = []
	var selector_c := PuzzleSelector.new(99)
	for i: int in 20:
		other_seed.append(str(selector_c.draw(legacy, "floresta", 1, false, 1)["kind"]))
	var bag_one: Dictionary = {}
	var bag_two: Dictionary = {}
	for i: int in 20:
		bag_one[first_run[i]] = true
		bag_two[first_run[20 + i]] = true
	check("bolsa: cada tipo uma vez por bolsa, virada sem repetir o último",
		bag_one.size() == 20 and bag_two.size() == 20
		and first_run[20] != first_run[19])
	check("bolsa: seed fixa reproduz a ordem; outra seed embaralha diferente",
		first_run == second_run and other_seed != first_run.slice(0, 20))
	# Troca de contexto no meio da bolsa: continua sem repetir e a
	# dificuldade aplicada acompanha a fase (MP06 fácil em rede).
	var mixed := PuzzleSelector.new(2024)
	var seen: Dictionary = {}
	var mixed_ok: bool = true
	for i: int in 10:
		var drawn: Dictionary = mixed.draw(legacy, "floresta", 1, false, 1)
		seen[str(drawn["kind"])] = true
		mixed_ok = mixed_ok and int(drawn["difficulty"]) == 1
	for i: int in 10:
		var drawn: Dictionary = mixed.draw(legacy, "floresta", 3, true, 4)
		seen[str(drawn["kind"])] = true
		var expected: int = 1 if str(drawn["kind"]) == "arcane_reflex" else 3
		mixed_ok = mixed_ok and int(drawn["difficulty"]) == expected
	check("bolsa: troca de fase/modo mantém anti-repetição e dificuldade",
		mixed_ok and seen.size() == 20)
	# Cópia ajustada não muta o catálogo compartilhado.
	var base_circuit: PuzzleDefinition = PuzzleRegistry.DEFINITIONS["rune_circuit"]
	var tuned_circuit: PuzzleDefinition = PuzzleRegistry.tuned_definition(base_circuit, 3)
	check("catálogo: cópia difícil não contamina a definição base",
		tuned_circuit.difficulty == 3
		and int(tuned_circuit.parameters["size"]) == 5
		and base_circuit.difficulty == 1
		and int(base_circuit.parameters["size"]) == 3)
	# Presets médio/difícil de todos os tipos: geram e resolvem.
	for difficulty: int in [2, 3]:
		var presets_ok: bool = true
		for kind: String in PuzzleRegistry.ORDER:
			var base: PuzzleDefinition = PuzzleRegistry.base_definition(kind, legacy)
			var tuned: PuzzleDefinition = PuzzleRegistry.tuned_definition(base, difficulty)
			for seed_value: int in [0, 1, 42]:
				var session: PuzzleSession = PuzzleRegistry.create_session(
					tuned, seed_value, false, false)
				if session.solved:
					presets_ok = false
					continue
				if kind == "memoria":
					for rune_id: String in session.sequence:
						session.apply_action("press", {"rune": rune_id})
				elif kind == "arcane_reflex":
					_solve_reflex(session)
				else:
					for action: Dictionary in solution_actions(session):
						if not session.solved:
							session.apply_action(action["action"], action["payload"])
					# Forja difícil resolve por estabilidade julgada
					# pelo relógio da sessão/servidor (ADR-0009).
					session.advance_time(session.now_msec + 2000)
				presets_ok = presets_ok and session.solved
		check("presets %s: 20 tipos geram e resolvem (seeds 0/1/42)" \
			% ("médio" if difficulty == 2 else "difícil"), presets_ok)
	# Justiça temporal do MP06 por dificuldade (ADR-0009): mirar o
	# centro continua acerto com 0/150/300 ms só no fácil; médio e
	# difícil reprovam em 300 ms, por isso o teto de rede é 1.
	var fairness: Array[bool] = []
	for difficulty: int in [1, 2, 3]:
		var tuned: PuzzleDefinition = PuzzleRegistry.tuned_definition(
			PuzzleRegistry.DEFINITIONS["arcane_reflex"], difficulty)
		var all_hit: bool = true
		for delay: int in [0, 150, 300]:
			var session := ReflexSession.new(tuned, 5, true, false)
			for hit: int in session.hits_needed:
				var arm_at: int = 100000 + hit * 30000
				session.advance_time(arm_at)
				session.apply_action("arm", {})
				var center_at: int = arm_at + ReflexSession.LEAD_MS \
					+ int(session.zone_center() * float(session.period_ms()) * 0.5)
				session.advance_time(center_at + delay)
				session.apply_action("strike", {})
				all_hit = all_hit and session.hits == hit + 1
		fairness.append(all_hit)
	check("MP06: justiça ADR-0009 passa no fácil e reprova médio/difícil em rede",
		fairness == [true, false, false]
		and PuzzleRegistry.DEFINITIONS["arcane_reflex"].network_max_difficulty == 1)
	# Estado público difícil: dificuldade exposta, segredo/seed fora.
	var hard_lock: PuzzleDefinition = PuzzleRegistry.tuned_definition(
		PuzzleRegistry.DEFINITIONS["crystal_lock"], 3)
	var lock_run := PuzzleRun.new(hard_lock, "lock-hard", 42, true)
	var lock_json: String = JSON.stringify(
		lock_run.public_state(Time.get_ticks_msec()))
	check("catálogo: estado público expõe dificuldade sem segredo/seed",
		int(lock_run.public_state(Time.get_ticks_msec())["difficulty"]) == 3
		and str(lock_run.public_state(Time.get_ticks_msec())["difficulty_label"]) == "Difícil"
		and not lock_json.contains("\"secret\"")
		and not lock_json.contains("\"seed\""))


## Resolve o MP06 mirando o centro pelo relógio da sessão (solo).
func _solve_reflex(session: ReflexSession) -> void:
	for hit: int in session.hits_needed:
		var arm_at: int = 200000 + hit * 30000
		session.advance_time(arm_at)
		session.apply_action("arm", {})
		var center_at: int = arm_at + ReflexSession.LEAD_MS \
			+ int(session.zone_center() * float(session.period_ms()) * 0.5)
		session.advance_time(center_at)
		session.apply_action("strike", {})


func _test_lifecycle() -> void:
	var run := PuzzleRun.new(PuzzleRegistry.DEFINITIONS["rune_circuit"], "test", 5, true)
	var message: Dictionary = envelope(run, "rotate", {"cell": 0})
	check("sessão: ação válida", run.dispatch(message, 1, Time.get_ticks_msec()).is_empty())
	var revision: int = run.revision
	check("sessão: replay não gira novamente", not run.dispatch(message, 1, Time.get_ticks_msec()).is_empty() and run.revision == revision)
	message = envelope(run, "rotate", {"cell": 1})
	message["revision"] = run.revision + 5
	check("sessão: revisão futura recusada", not run.dispatch(message, 2, Time.get_ticks_msec()).is_empty())
	# Concorrência: dois atores com a mesma revisão (snapshot igual)
	# têm as ações serializadas, sem punir quem clicou por último.
	var stale_revision: int = run.revision
	var first: Dictionary = envelope(run, "rotate", {"cell": 2})
	var second: Dictionary = envelope(run, "rotate", {"cell": 3})
	first["revision"] = stale_revision
	second["revision"] = stale_revision
	check("sessão: ações concorrentes com mesma revisão são serializadas",
		run.dispatch(first, 1, Time.get_ticks_msec()).is_empty()
		and run.dispatch(second, 2, Time.get_ticks_msec()).is_empty()
		and run.revision == stale_revision + 2)
	message = envelope(run, "rotate", {"cell": 1})
	message["instance_id"] = "outra-partida"
	check("sessão: partida antiga recusada", not run.dispatch(message, 2, Time.get_ticks_msec()).is_empty())
	run.expire(run.deadline_msec)
	check("sessão: deadline do servidor encerra", run.status == "FAILED" and not run.dispatch(envelope(run, "rotate", {"cell": 0}), 1, Time.get_ticks_msec()).is_empty())
	run = PuzzleRun.new(PuzzleRegistry.DEFINITIONS["ancestral_balance"], "reward", 0, false)
	for action: Dictionary in solution_actions(run.session):
		run.dispatch(envelope(run, action["action"], action["payload"]), 1, Time.get_ticks_msec())
	check("sessão: recompensa só uma vez", run.take_reward() and not run.take_reward())
	var secret := PuzzleRun.new(load("res://puzzles/data/entre_fase1.tres"), "order", 1, true, true)
	check("sessão: ordenação não expõe resposta", not secret.public_state(Time.get_ticks_msec()).has("sequence"))
	secret.cancel()
	check("sessão: cancelamento terminal", secret.status == "CANCELLED")


func solution_actions(session: PuzzleSession) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	if session is CircuitSession:
		var circuit: CircuitSession = session
		for i: int in circuit.cells.size():
			var mask: int = circuit.cells[i]
			for turn: int in 4:
				if mask == circuit.solution[i]:
					break
				actions.append({"action": "rotate", "payload": {"cell": i}})
				mask = CircuitSession.rotated(mask)
	elif session is BalanceSession:
		var balance: BalanceSession = session
		for target: int in balance.targets:
			var solution: Array = _balance_solution(target,
				balance.stock, balance.exact_pieces)
			for i: int in solution.size():
				for n: int in int(solution[i]):
					actions.append({"action": "add", "payload": {"material": i}})
	elif session is CrownFitSession:
		actions = _crown_fit_solution(session)
	elif session is AlchemySession:
		for recipe: Dictionary in (session as AlchemySession)._recipes:
			for ingredient: String in recipe["pair"]:
				actions.append({"action": "select", "payload": {"ingredient": ingredient}})
			actions.append({"action": "confirm", "payload": {}})
	elif session is CrystalLockSession:
		var lock: CrystalLockSession = session
		for i: int in lock.positions:
			actions.append({"action": "set",
				"payload": {"position": i, "symbol": lock._secret[i]}})
		actions.append({"action": "confirm", "payload": {}})
	elif session is MirrorsSession:
		for cell: int in (session as MirrorsSession).mirrors.keys():
			actions.append({"action": "toggle", "payload": {"cell": cell}})
	elif session is MazeSession:
		for direction: int in (session as MazeSession)._solution:
			actions.append({"action": "move", "payload": {"direction": direction}})
	elif session is CursedRunesSession:
		for cell: int in (session as CursedRunesSession)._solution:
			actions.append({"action": "toggle", "payload": {"cell": cell}})
	elif session is SymmetricCrownSession:
		var crown: SymmetricCrownSession = session
		for cell: int in crown.cells.size():
			if crown.editable[cell] == 1:
				var turns: int = posmod(crown.palette.find(crown._solution[cell])
					- crown.palette.find(crown.cells[cell]), crown.palette.size())
				for turn: int in turns:
					actions.append({"action": "cycle", "payload": {"cell": cell}})
	elif session is ShadowPortalsSession:
		var portals: ShadowPortalsSession = session
		for pair: int in portals.pairs_count:
			var path: Array = portals._solution_paths[pair]
			actions.append({"action": "select",
				"payload": {"cell": int(path[0])}})
			for i: int in range(1, path.size()):
				actions.append({"action": "extend",
					"payload": {"cell": int(path[i])}})
	elif session is LostGravitySession:
		for direction: int in (session as LostGravitySession)._solution:
			actions.append({"action": "gravity", "payload": {"direction": direction}})
	elif session is TornGrimoireSession:
		# Gira tudo para 0 e encaixa célula a célula simulando o
		# estado: fragmento equivalente serve (conteúdo, não id).
		var grimoire: TornGrimoireSession = session
		var sim_grid: Array[int] = grimoire.grid.duplicate()
		var sim_tray: Array[int] = grimoire.tray.duplicate()
		if grimoire.rotation_enabled:
			for piece: int in grimoire.total():
				for turn: int in (4 - grimoire.rotations[piece]) % 4:
					actions.append({"action": "rotate",
						"payload": {"piece": piece}})
		for cell: int in grimoire.total():
			if sim_grid[cell] >= 0 and TornGrimoireSession.same_content(
					grimoire.pieces[sim_grid[cell]], grimoire.preview[cell]):
				continue
			var chosen: int = -1
			for piece: int in grimoire.total():
				if not TornGrimoireSession.same_content(
						grimoire.pieces[piece], grimoire.preview[cell]):
					continue
				var placed_at: int = sim_grid.find(piece)
				if placed_at >= 0 and TornGrimoireSession.same_content(
						grimoire.pieces[piece], grimoire.preview[placed_at]):
					continue
				chosen = piece
				break
			var slot: int = sim_tray.find(chosen)
			if slot >= 0:
				actions.append({"action": "place",
					"payload": {"slot": slot, "cell": cell}})
				sim_tray[slot] = sim_grid[cell]
				sim_grid[cell] = chosen
			else:
				var from_cell: int = sim_grid.find(chosen)
				actions.append({"action": "move",
					"payload": {"from": from_cell, "to": cell}})
				sim_grid[from_cell] = sim_grid[cell]
				sim_grid[cell] = chosen
	elif session is AncestralForgeSession:
		# Solução líquida por controle, na ordem dos indicadores
		# (a mesma conferida pelo gerador, sem clamp no caminho).
		var forge: AncestralForgeSession = session
		for gauge: int in AncestralForgeSession.GAUGE_COUNT:
			var presses: int = forge._solution_presses[gauge]
			for press: int in absi(presses):
				actions.append({"action": "adjust", "payload": {
					"gauge": gauge, "direction": signi(presses)}})
	elif session is ProtectMushroomSession:
		# Barreiras de referência do gerador e confirmação da
		# simulação (a vitória só vem no "confirm").
		var mushroom: ProtectMushroomSession = session
		for barrier: Array in mushroom._solution:
			actions.append({"action": "place", "payload": {
				"cell": int(barrier[0]),
				"orientation": int(barrier[1])}})
		actions.append({"action": "confirm", "payload": {}})
	elif session is KnightPathSession:
		# Percurso gerado casa a casa (a chegada é a última).
		var knight: KnightPathSession = session
		for i: int in range(1, knight._solution.size()):
			actions.append({"action": "step",
				"payload": {"cell": knight._solution[i]}})
	elif session is ElementalSortSession:
		# Sequência inversa do embaralhamento, transferência a
		# transferência pelas regras reais.
		var sort_session: ElementalSortSession = session
		for step: Array in sort_session._solution:
			actions.append({"action": "move", "payload": {
				"from": int(step[0]), "to": int(step[1])}})
	elif session is OddPieceSession:
		# Sessão nova: acertar as primeiras rodadas em sequência.
		var odd: OddPieceSession = session
		for i: int in odd.rounds_needed:
			actions.append({"action": "choose",
				"payload": {"item": odd._solution[i], "round": i + 1}})
	elif session is GardenSession:
		var garden: GardenSession = session
		var remaining: Array[int] = garden._solution.duplicate()
		var reached: Array[int] = garden.sources.duplicate()
		while not remaining.is_empty():
			var progressed: bool = false
			for cell: int in remaining.duplicate():
				var touches: bool = false
				for next: int in garden._neighbors(cell):
					touches = touches or next in reached
				if touches:
					actions.append({"action": "toggle", "payload": {"cell": cell}})
					reached.append(cell)
					remaining.erase(cell)
					progressed = true
			if not progressed:
				for cell: int in remaining:
					actions.append({"action": "toggle", "payload": {"cell": cell}})
				break
	return actions


func _test_solo() -> void:
	for kind: String in PuzzleRegistry.DEFINITIONS:
		var arena := ForestArena.new()
		arena.requested_stage_index = 0
		arena.progress_enabled = false
		add_child(arena)
		arena._max_height_ratio = 0.5
		arena._sim._open_net_puzzle(PuzzleRegistry.DEFINITIONS[kind], -1)
		var run: PuzzleRun = arena._sim.puzzle_run
		check("solo %s: abre e pausa" % kind, arena.open_during_puzzle() and get_tree().paused)
		if kind == "arcane_reflex":
			# MP06 é temporal: arma, fecha (pausa a rodada sem consumir
			# tentativa), reabre e acerta 3× alinhando a rodada no
			# relógio da simulação (white-box, como o segredo do MP05).
			var reflex: ReflexSession = run.session
			arena._construction_panel.action_requested.emit("arm", {})
			arena._construction_panel.close_panel()
			check("solo arcane_reflex: fechar pausa a rodada sem consumir tentativa",
				reflex.phase == "ready" and reflex.attempts_used == 0
				and not get_tree().paused)
			arena.open_during_puzzle()
			for hit: int in reflex.hits_needed:
				arena._construction_panel.action_requested.emit("arm", {})
				reflex._round_start_msec = Time.get_ticks_msec() \
					- int(reflex.zone_center() * float(reflex.period_ms()) * 0.5)
				arena._construction_panel.action_requested.emit("strike", {})
			check("solo arcane_reflex: recompensa autoritativa (Tempo Arcano)",
				run.status == "REWARDED" and arena._puzzle_done
				and arena._sim.slow_fall_timer > 0.0)
			arena._construction_panel.close_panel()
			check("solo arcane_reflex: fechar retoma construção", not get_tree().paused)
			arena.restart_match()
			check("solo arcane_reflex: reinício limpa efeito e sessão",
				arena._sim.puzzle_run == null and arena._sim.slow_fall_timer == 0.0
				and arena.stage.piece_queue == arena._sim.original_queue)
			arena.queue_free()
			await get_tree().process_frame
			continue
		var actions: Array[Dictionary] = solution_actions(run.session)
		var first: Dictionary = actions.pop_front()
		arena._construction_panel.action_requested.emit(first["action"], first["payload"])
		var revision: int = run.revision
		arena._construction_panel.close_panel()
		arena.open_during_puzzle()
		check("solo %s: reabrir preserva sessão/progresso" % kind, arena._sim.puzzle_run == run and run.revision == revision)
		for action: Dictionary in actions:
			if not run.session.solved:
				arena._construction_panel.action_requested.emit(action["action"], action["payload"])
		check("solo %s: recompensa autoritativa" % kind, run.status == "REWARDED" and arena._puzzle_done)
		if kind == "ancestral_balance":
			check("solo: reserva +1 sem duplicar", arena.stage.piece_queue.size() == arena._sim.original_queue.size() + 1)
		if kind == "crown_fit":
			var count: int = arena.stage.piece_queue.size()
			var expected: String = run.choice_options[-1]
			arena._construction_panel.action_requested.emit("choose_next", {"option": run.choice_options.size() - 1})
			check("solo: escolha conserva fila", arena.stage.piece_queue.size() == count and arena.stage.piece_queue[arena._queue_index] == expected)
		if kind == "arcane_maze":
			# Visão do futuro: janela de 3 próximas peças a partir da
			# "A seguir", fila intacta, HUD mostra as extras e a
			# janela encolhe conforme as peças nascem.
			var sim: ArenaSimulation = arena._sim
			var revealed_before: int = sim.revealed_queue_entries().size()
			var queue_before: Array[String] = arena.stage.piece_queue.duplicate()
			check("solo arcane_maze: Visão do futuro revela próximas peças sem mudar a fila",
				sim.reveal_end_index == mini(sim.queue_index + 3,
					arena.stage.piece_queue.size())
				and revealed_before == sim.reveal_end_index - sim.queue_index - 1
				and arena.stage.piece_queue == queue_before
				and arena._hud_state()["reveal_text"].begins_with("✦ Depois:"))
			arena.drop_ghost()
			arena.force_spawn_next()
			check("solo arcane_maze: janela revelada encolhe ao nascer peça",
				sim.revealed_queue_entries().size() == revealed_before - 1)
		arena._construction_panel.close_panel()
		check("solo %s: fechar retoma construção" % kind, not get_tree().paused)
		arena.restart_match()
		check("solo %s: reinício limpa efeito e sessão" % kind, arena._sim.puzzle_run == null and arena.stage.piece_queue == arena._sim.original_queue and arena._sim.reveal_end_index == 0)
		arena.queue_free()
		await get_tree().process_frame


	# Dificuldade por fase no solo: fase 2 sorteia médio (tipo
	# forçado pelo hook de teste) e resolve pelo painel com pausa.
	var medium_arena := ForestArena.new()
	medium_arena.requested_stage_index = 1
	medium_arena.progress_enabled = false
	add_child(medium_arena)
	medium_arena._sim.puzzle_selector = PuzzleSelector.new(777)
	medium_arena._sim.puzzle_selector.forced_kind = "shadow_portals"
	medium_arena._max_height_ratio = 0.5
	var medium_run: PuzzleRun = medium_arena._sim.ensure_during_puzzle()
	check("solo fase 2: puzzle médio do catálogo elegível",
		medium_run != null and medium_run.definition.difficulty == 2
		and medium_run.definition.difficulty_label() == "Média"
		and int(medium_run.public_state(Time.get_ticks_msec())["difficulty"]) == 2)
	medium_arena.open_during_puzzle()
	for action: Dictionary in solution_actions(medium_run.session):
		if not medium_run.session.solved:
			medium_arena._construction_panel.action_requested.emit(
				action["action"], action["payload"])
	check("solo fase 2: médio resolve e recompensa uma vez",
		medium_run.status == "REWARDED" and medium_arena._puzzle_done)
	medium_arena._construction_panel.close_panel()
	medium_arena.queue_free()
	await get_tree().process_frame


func _send(peer: WebSocketPeer, message: Dictionary) -> void:
	peer.send_text(JSON.stringify(message))


func _poll(peers: Array[WebSocketPeer], seconds: float = 0.08) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < until:
		for peer: WebSocketPeer in peers:
			peer.poll()
			while peer.get_available_packet_count() > 0:
				peer.get_packet()
		await get_tree().process_frame


func _test_network() -> void:
	var server: NetSession = NetSession.current
	check("rede: servidor local iniciou", server.start_server(18921))
	var peers: Array[WebSocketPeer] = []
	for i: int in 4:
		var peer := WebSocketPeer.new()
		peer.connect_to_url("ws://127.0.0.1:18921")
		peers.append(peer)
	await _poll(peers, 0.4)
	_send(peers[0], {"type": "create_room", "name": "P0", "mage_id": "gelo", "stage_index": 0})
	await _poll(peers)
	if server._rooms.is_empty():
		check("rede: criação de sala", false)
		return
	var room: Dictionary = server._rooms.values()[0]
	for i: int in range(1, 4):
		_send(peers[i], {"type": "join_room", "code": room["code"], "name": "P%d" % i, "mage_id": "gelo"})
		await _poll(peers)
	check("rede: quatro magos repetidos entram", server._connected_count(room) == 4)
	_send(peers[0], {"type": "intent", "intent": "start_match"})
	await _poll(peers)
	var arena: ForestArena = room["arena"]
	for kind: String in PuzzleRegistry.DEFINITIONS:
		arena._sim._open_net_puzzle(PuzzleRegistry.DEFINITIONS[kind], 90)
		var run: PuzzleRun = arena._sim.puzzle_run
		if kind == "arcane_reflex":
			# MP06 em rede: jogadores alternam armar/conjurar; a rodada
			# é alinhada no servidor (white-box) para o centro chegar
			# com o strike — o julgamento continua sendo do servidor.
			var reflex: ReflexSession = run.session
			var replay_reflex: Dictionary = {}
			for hit: int in reflex.hits_needed:
				var arm_msg: Dictionary = envelope(run, "arm", {})
				arm_msg["type"] = "intent"
				arm_msg["intent"] = "puzzle_action"
				_send(peers[hit % 4], arm_msg)
				await _poll(peers, 0.15)
				reflex._round_start_msec = Time.get_ticks_msec() \
					- int(reflex.zone_center() * float(reflex.period_ms()) * 0.5) \
					+ reflex.allowance_ms
				var strike_msg: Dictionary = envelope(run, "strike",
					{"timestamp": 0, "position": 0.0})
				strike_msg["type"] = "intent"
				strike_msg["intent"] = "puzzle_action"
				_send(peers[(hit + 1) % 4], strike_msg)
				replay_reflex = strike_msg
				await _poll(peers, 0.15)
			check("rede arcane_reflex: quatro jogadores contribuem fora da vez",
				run.status == "REWARDED" and arena._sim.slow_fall_timer > 0.0)
			var reflex_revision: int = run.revision
			_send(peers[0], replay_reflex)
			await _poll(peers)
			check("rede arcane_reflex: replay não concede prêmio novamente",
				run.revision == reflex_revision)
			peers[3].close()
			await _poll(peers)
			peers[3] = WebSocketPeer.new()
			peers[3].connect_to_url("ws://127.0.0.1:18921")
			await _poll(peers)
			_send(peers[3], {"type": "join_room", "code": room["code"],
				"name": "P3", "mage_id": "gelo"})
			await _poll(peers)
			check("rede arcane_reflex: reconexão mantém slot e recompensa",
				server._connected_count(room) == 4
				and arena._sim.puzzle_run == run
				and run.revision == reflex_revision)
			continue
		var actions: Array[Dictionary] = solution_actions(run.session)
		var index: int = 0
		var replay: Dictionary
		for action: Dictionary in actions:
			if run.session.solved:
				break
			var message: Dictionary = envelope(run, action["action"], action["payload"])
			message["type"] = "intent"
			message["intent"] = "puzzle_action"
			_send(peers[index % 4], message)
			replay = message
			index += 1
			await _poll(peers, 0.15)
		check("rede %s: quatro jogadores contribuem fora da vez" % kind, run.status == "REWARDED")
		if kind == "arcane_maze":
			# Visão do futuro no servidor: janela ativa e texto no
			# snapshot do HUD, sem mudar a fila da sala.
			var snapshot: Dictionary = arena.snapshot_state()
			check("rede arcane_maze: Visão do futuro vai no snapshot do HUD",
				arena._sim.reveal_end_index > arena._sim.queue_index
				and int(snapshot["reveal_end_index"]) == arena._sim.reveal_end_index
				and str(snapshot["hud"]["reveal_text"]).begins_with("✦ Depois:"))
		var revision: int = run.revision
		_send(peers[(index - 1) % 4], replay)
		await _poll(peers)
		check("rede %s: replay não concede prêmio novamente" % kind, run.revision == revision)
		# Reconexão após prêmio mantém instância/status e não reaplica efeito.
		peers[3].close()
		await _poll(peers)
		peers[3] = WebSocketPeer.new()
		peers[3].connect_to_url("ws://127.0.0.1:18921")
		await _poll(peers)
		_send(peers[3], {"type": "join_room", "code": room["code"], "name": "P3", "mage_id": "gelo"})
		await _poll(peers)
		check("rede %s: reconexão mantém slot e recompensa" % kind, server._connected_count(room) == 4 and arena._sim.puzzle_run == run and run.revision == revision)
		if run.choice_pending:
			var choice: Dictionary = envelope(run, "choose_next", {"option": 1})
			choice["type"] = "intent"
			choice["intent"] = "puzzle_action"
			_send(peers[2], choice)
			await _poll(peers)
			check("rede: escolha compartilhada e única", not run.choice_pending)
	# Dificuldade por fase em rede: fase 3 sorteia difícil no
	# servidor (tipo forçado pelo operador), 4 peers resolvem e a
	# reconexão preserva tipo/dificuldade da instância.
	arena._sim.stage = StageCatalog.get_stage(2).duplicate()
	arena._sim.puzzle_selector = PuzzleSelector.new(31337)
	arena._sim.puzzle_selector.forced_kind = "rune_circuit"
	arena._sim.player_count = 4
	arena._sim.puzzle_done = false
	if arena._sim.puzzle_run != null:
		arena._sim.puzzle_run.cancel()
		arena._sim.puzzle_run = null
	arena._sim.max_height_ratio = 0.5
	var hard_run: PuzzleRun = arena._sim.ensure_during_puzzle()
	check("rede fase 3: servidor sorteia difícil do catálogo elegível",
		hard_run != null and hard_run.definition.difficulty == 3
		and (hard_run.session as CircuitSession).size == 5
		and str(hard_run.public_state(Time.get_ticks_msec())["difficulty_label"]) == "Difícil")
	var hard_index: int = 0
	for action: Dictionary in solution_actions(hard_run.session):
		if hard_run.session.solved:
			break
		var message: Dictionary = envelope(hard_run, action["action"], action["payload"])
		message["type"] = "intent"
		message["intent"] = "puzzle_action"
		_send(peers[hard_index % 4], message)
		hard_index += 1
		await _poll(peers, 0.1)
	check("rede fase 3: difícil resolvido pelos 4 peers",
		hard_run.status == "REWARDED")
	var hard_revision: int = hard_run.revision
	peers[3].close()
	await _poll(peers)
	peers[3] = WebSocketPeer.new()
	peers[3].connect_to_url("ws://127.0.0.1:18921")
	await _poll(peers)
	_send(peers[3], {"type": "join_room", "code": room["code"],
		"name": "P3", "mage_id": "gelo"})
	await _poll(peers)
	check("rede fase 3: reconexão preserva tipo e dificuldade",
		server._connected_count(room) == 4
		and arena._sim.puzzle_run == hard_run
		and hard_run.definition.difficulty == 3
		and hard_run.revision == hard_revision)
	for peer: WebSocketPeer in peers:
		peer.close()
	await _poll(peers, 0.2)
	server._tcp.stop()
	server.mode = NetSession.Mode.SOLO
	await get_tree().process_frame
