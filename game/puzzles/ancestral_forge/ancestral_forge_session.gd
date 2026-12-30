class_name AncestralForgeSession
extends PuzzleSession
## MP16 — Forja Ancestral (especificação §4): regular três
## indicadores fictícios — Calor ▲, Pressão ● e Fluxo mágico ✦, na
## escala 0–100 — até os três ficarem simultaneamente dentro das
## faixas-alvo douradas, com botões grandes de − e + por indicador.
## Nenhum cálculo escondido: passo, faixa e acoplamento são públicos
## e mostrados na vista; o estado de cada indicador é nomeado
## (abaixo ↓ / na faixa ✓ / acima ↑), nunca só cor.
##
## Fácil (definição atual): indicadores independentes, passo 10,
## faixa de largura 20, sem limite de ajustes nem estabilidade.
## Médio (parâmetros, ainda não selecionado em jogo): acoplamento
## conhecido de 5 — Calor empurra a Pressão, Pressão estrangula o
## Fluxo, Fluxo esfria o Calor; inverter o ajuste inverte o efeito.
## Difícil (parâmetros): passo 5, faixa de largura 10, acoplamento
## de 5, limite de ajustes (150% da solução + folga) e estabilidade
## de 1 s com os três na faixa, julgada só pelo relógio injetado da
## simulação/servidor (ADR-0009) — o cliente só envia a intenção
## "hold", nunca um timestamp. Prêmio: +300 pontos (reward_kind
## "points", como MP13/MP14/MP15) — a especificação pede "reforço
## temporário", mas não há sistema de reforço de estabilidade no
## jogo e criar um mexeria na simulação sem aprovação/balanceamento;
## decisão registrada no plano de expansão.
##
## Geração determinística por seed a partir de estado alcançável:
## sorteia os centros das faixas e uma sequência líquida de ajustes
## por controle, e o estado inicial é o centro menos o efeito dessa
## sequência — logo a solução existe por construção e é conferida
## por simulação discreta (sem clamp no caminho, pelo menos dois
## indicadores fora da faixa ao nascer). Seed e
## solução são privados e nunca vão ao estado público; as faixas são
## públicas por desenho do puzzle.

const GAUGE_NAMES: Array[String] = ["Calor", "Pressão", "Fluxo mágico"]
const GAUGE_GLYPHS: Array[String] = ["▲", "●", "✦"]
const GAUGE_COUNT: int = 3

var step: int = 10
var coupling: int = 0
var band_width: int = 20
var stability_ms: int = 0
var values: Array[int] = [50, 50, 50]
var band_low: Array[int] = [40, 40, 40]
var band_high: Array[int] = [60, 60, 60]
var actions_used: int = 0
var action_limit: int = 0
var in_band: int = 0
var feedback: String = ""
var _initial_values: Array[int] = []
var _solution_presses: Array[int] = [0, 0, 0]
var _stable_since_msec: int = -1


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	step = _multiple_of_five(SafeConvert.as_int(params.get("step", 10), 10), 5, 20)
	coupling = _multiple_of_five(
		SafeConvert.as_int(params.get("coupling", 0), 0), 0, 10)
	band_width = clampi(SafeConvert.as_int(params.get("band_width", 20), 20), 10, 30)
	band_width = maxi(10, (band_width / 10) * 10)
	stability_ms = clampi(
		SafeConvert.as_int(params.get("stability_ms", 0), 0), 0, 5000)
	var min_solution: int = clampi(
		SafeConvert.as_int(params.get("min_solution", 4), 4), 1, 12)
	var max_solution: int = clampi(
		SafeConvert.as_int(params.get("max_solution", 8), 8), min_solution, 16)
	var limit_percent: int = clampi(
		SafeConvert.as_int(params.get("action_limit_percent", 0), 0), 0, 300)
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	_generate(rng, min_solution, max_solution, limit_percent)
	reset()
	attempts = 1


static func _multiple_of_five(value: int, minimum: int, maximum: int) -> int:
	return clampi((value / 5) * 5, minimum, maximum)


## Indicador afetado pelo acoplamento do controle: Calor→Pressão,
## Pressão→Fluxo, Fluxo→Calor.
static func coupled_gauge(gauge: int) -> int:
	return (gauge + 1) % GAUGE_COUNT


## Sinal do efeito acoplado num ajuste positivo: calor sobe a
## pressão; pressão derruba o fluxo; fluxo esfria o calor.
static func coupling_sign(gauge: int) -> int:
	return 1 if gauge == 0 else -1


## Transição discreta pura (com clamp 0–100), compartilhada pela
## sessão, pelo gerador e pela busca de verificação dos testes.
static func adjusted(source: Array[int], gauge: int, direction: int,
		p_step: int, p_coupling: int) -> Array[int]:
	var result: Array[int] = source.duplicate()
	result[gauge] = clampi(result[gauge] + direction * p_step, 0, 100)
	if p_coupling > 0:
		var other: int = coupled_gauge(gauge)
		result[other] = clampi(
			result[other] + direction * coupling_sign(gauge) * p_coupling,
			0, 100)
	return result


func _generate(rng: RandomNumberGenerator, min_solution: int,
		max_solution: int, limit_percent: int) -> void:
	var centers: Array[int] = []
	if step >= 10:
		centers.assign([30, 40, 50, 60, 70])
	else:
		centers.assign([30, 35, 40, 45, 50, 55, 60, 65, 70])
	for attempt: int in 512:
		var center: Array[int] = []
		var presses: Array[int] = []
		var total_presses: int = 0
		for gauge: int in GAUGE_COUNT:
			center.append(centers[rng.randi_range(0, centers.size() - 1)])
			var count: int = rng.randi_range(-max_solution, max_solution)
			presses.append(count)
			total_presses += absi(count)
		if total_presses < min_solution or total_presses > max_solution:
			continue
		if _try_layout(center, presses, limit_percent):
			return
	# Fallback fixo alcançável (conferido para os extremos de
	# parâmetros): nunca loop infinito, nunca estado insolúvel.
	var fallback_center: Array[int] = [50, 50, 50]
	var fallback_presses: Array[int] = [2, -2, 1]
	_try_layout(fallback_center, fallback_presses, limit_percent)


## Monta faixas/estado inicial a partir dos centros e da solução
## líquida; aceita só se a simulação da solução não bater no clamp
## e nascer com pelo menos dois indicadores fora da faixa.
func _try_layout(center: Array[int], presses: Array[int],
		limit_percent: int) -> bool:
	var half: int = band_width / 2
	var lows: Array[int] = []
	var highs: Array[int] = []
	var start: Array[int] = []
	for gauge: int in GAUGE_COUNT:
		lows.append(center[gauge] - half)
		highs.append(center[gauge] + half)
		var predecessor: int = (gauge + GAUGE_COUNT - 1) % GAUGE_COUNT
		var delta: int = step * presses[gauge] \
			+ coupling_sign(predecessor) * coupling * presses[predecessor]
		start.append(center[gauge] - delta)
	for value: int in start:
		if value < 5 or value > 95:
			return false
	if _count_in_band(start, lows, highs) > 1:
		return false
	# Simula a solução na ordem dos controles (a mesma que os testes
	# e o solver usam): nenhum clamp no caminho. Entrar na faixa
	# antes do último ajuste líquido é legítimo (a faixa tem
	# largura): quem joga para aí, e o limite conta a solução toda.
	var simulated: Array[int] = start.duplicate()
	for gauge: int in GAUGE_COUNT:
		var direction: int = signi(presses[gauge])
		for press: int in absi(presses[gauge]):
			var raw_main: int = simulated[gauge] + direction * step
			var other: int = coupled_gauge(gauge)
			var raw_other: int = simulated[other] \
				+ direction * coupling_sign(gauge) * coupling
			if raw_main < 0 or raw_main > 100 \
					or raw_other < 0 or raw_other > 100:
				return false
			simulated = adjusted(simulated, gauge, direction, step, coupling)
	if _count_in_band(simulated, lows, highs) != GAUGE_COUNT:
		return false
	band_low = lows
	band_high = highs
	_initial_values = start
	_solution_presses = presses.duplicate()
	var total_presses: int = 0
	for count: int in presses:
		total_presses += absi(count)
	action_limit = 0
	if limit_percent > 0:
		action_limit = maxi(total_presses,
			int(ceil(float(total_presses * limit_percent) / 100.0)) + 2)
	return true


static func _count_in_band(source: Array[int], lows: Array[int],
		highs: Array[int]) -> int:
	var count: int = 0
	for gauge: int in GAUGE_COUNT:
		if source[gauge] >= lows[gauge] and source[gauge] <= highs[gauge]:
			count += 1
	return count


## -1 abaixo da faixa, 0 na faixa, 1 acima da faixa.
func gauge_status(gauge: int) -> int:
	if values[gauge] < band_low[gauge]:
		return -1
	if values[gauge] > band_high[gauge]:
		return 1
	return 0


func apply_action(action: String, payload: Dictionary) -> bool:
	if solved or failed:
		return false
	match action:
		"adjust":
			if not PuzzleRun.valid_integer(payload.get("gauge"), 0, GAUGE_COUNT - 1) \
					or not PuzzleRun.valid_integer(payload.get("direction"), -1, 1) \
					or int(payload["direction"]) == 0:
				return false
			var gauge: int = int(payload["gauge"])
			var direction: int = int(payload["direction"])
			# Controle no limite não mexe nem no acoplado: recusado
			# sem gastar ajuste (a vista desabilita o botão).
			if (direction < 0 and values[gauge] <= 0) \
					or (direction > 0 and values[gauge] >= 100):
				return false
			values = adjusted(values, gauge, direction, step, coupling)
			actions_used += 1
			_refresh_after_adjust()
			return true
		"hold":
			# Só a intenção de segurar a forja; quem julga o tempo é
			# o relógio injetado (advance_time/dispatch), nunca o
			# cliente. Sem estabilidade ou fora da faixa, não cabe.
			if stability_ms <= 0 or in_band != GAUGE_COUNT:
				return false
			advance_time(now_msec)
			return true
	return false


func _refresh_after_adjust() -> void:
	in_band = _count_in_band(values, band_low, band_high)
	progress = in_band
	if in_band == GAUGE_COUNT:
		if stability_ms <= 0:
			solved = true
			feedback = "✦ Forja equilibrada em %d ajustes!" % actions_used
		else:
			# Mexer na forja reinicia a contagem de estabilidade.
			_stable_since_msec = now_msec
			feedback = "Todos na faixa! Segure a forja estável por %s sem ajustar." \
				% _stability_text()
	elif action_limit > 0 and actions_used >= action_limit:
		failed = true
		_stable_since_msec = -1
		feedback = "A forja esfriou: limite de %d ajustes atingido. Recomece para tentar de novo." \
			% action_limit
	else:
		_stable_since_msec = -1
		# O estado nomeado de cada indicador vai nas linhas da
		# vista; aqui só o placar, para o painel caber nos 720 px.
		feedback = "%d de 3 na faixa." % in_band


## Estabilidade julgada pelo relógio da simulação/servidor injetado
## pelo PuzzleRun (ADR-0009); retorna true só quando resolve.
func advance_time(at_msec: int) -> bool:
	super(at_msec)
	if solved or failed or stability_ms <= 0 or _stable_since_msec < 0:
		return false
	if in_band != GAUGE_COUNT:
		_stable_since_msec = -1
		return false
	if now_msec - _stable_since_msec < stability_ms:
		return false
	solved = true
	feedback = "✦ Forja estável e equilibrada em %d ajustes!" % actions_used
	return true


func _stability_text() -> String:
	if stability_ms % 1000 == 0:
		return "%d s" % (stability_ms / 1000)
	return "%.1f s" % (float(stability_ms) / 1000.0)


func _initial_feedback() -> String:
	var text: String = "Use − e + de cada indicador (passo de %d) até os três ficarem na faixa dourada ao mesmo tempo." % step
	if coupling > 0:
		text += " Acoplamento de %d: Calor ▲ empurra a Pressão ●, Pressão ● estrangula o Fluxo ✦ e Fluxo ✦ esfria o Calor ▲; inverter o ajuste inverte o efeito." % coupling
	if action_limit > 0:
		text += " Limite de %d ajustes." % action_limit
	if stability_ms > 0:
		text += " Ao entrar na faixa, segure estável por %s." % _stability_text()
	return text


func reset() -> void:
	super()
	values = _initial_values.duplicate()
	actions_used = 0
	_stable_since_msec = -1
	in_band = _count_in_band(values, band_low, band_high)
	progress = in_band
	feedback = _initial_feedback()


func sequence_length() -> int:
	return GAUGE_COUNT


func board_state() -> Dictionary:
	return {"values": values.duplicate(), "band_low": band_low.duplicate(),
		"band_high": band_high.duplicate(), "step": step,
		"coupling": coupling, "actions_used": actions_used,
		"action_limit": action_limit, "stability_ms": stability_ms,
		"stabilizing": 1 if _stable_since_msec >= 0 and not solved else 0,
		"in_band": in_band, "feedback": feedback}
