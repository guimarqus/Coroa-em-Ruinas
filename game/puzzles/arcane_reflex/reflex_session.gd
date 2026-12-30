class_name ReflexSession
extends PuzzleSession
## MP06 — Reflexo Arcano (especificação §4): acertar a zona de uma
## barra com marcador oscilante, 3 acertos por rodada.
##
## JUSTIÇA TEMPORAL (ADR-0009): o marcador é função determinística do
## relógio monotônico da simulação/servidor. O cliente envia só a
## intenção "strike" — nenhum timestamp, posição ou resultado do
## payload é lido. O servidor julga pela hora de CHEGADA da intenção,
## com tolerância fixa limitada (allowance_ms, só em rede) que centra
## o erro de latência: quem tem 0 ms erra -allowance, quem tem
## 2×allowance erra +allowance. No nível fácil (período longo, zona
## ampla) mirar o centro continua acerto aceitável com 150 ms e até
## 300 ms de atraso artificial — provado em teste. Sem premiar atraso
## além do teto: latência maior que 2×allowance volta a prejudicar,
## como em qualquer julgamento por chegada.
##
## Acessibilidade: solo já é mais lento/amplo que a rede; com
## "reduzir efeitos" (accessible) o período alonga, as zonas alargam
## e as tentativas deixam de ter limite. Zona perfeita/aceitável se
## distinguem por glifo e rótulo, nunca só por cor; sem flashes.

const LEAD_MS: int = 500
const ROUND_WINDOW_PERIODS: float = 2.0

var hits_needed: int = 3
var max_attempts: int = 9
var hits: int = 0
var attempts_used: int = 0
var phase: String = "ready"  # ready | running
var feedback: String = ""
var last_result: String = ""  # "" | perfect | acceptable | miss | early | expired
var network: bool = false
var accessible: bool = false
var allowance_ms: int = 0
var _period_base_ms: int = 4200
var _perfect_half: float = 0.07
var _acceptable_half: float = 0.17
var _speed_factor: float = 0.88
var _centers: Array[float] = []
var _round_start_msec: int = -1
var _last_position: float = 0.0


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0,
		p_network: bool = false, p_accessible: bool = false) -> void:
	super(p_definition)
	network = p_network
	accessible = p_accessible and not p_network
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	hits_needed = clampi(SafeConvert.as_int(params.get("hits_needed", 3), 3), 1, 5)
	max_attempts = clampi(SafeConvert.as_int(params.get("max_attempts", 9), 9), 3, 20)
	_speed_factor = clampf(SafeConvert.as_float(params.get("speed_factor", 0.88), 0.88), 0.7, 1.0)
	if network:
		_period_base_ms = clampi(SafeConvert.as_int(params.get("network_period_ms", 3600), 3600), 2400, 6000)
		allowance_ms = clampi(SafeConvert.as_int(params.get("allowance_ms", 75), 75), 0, 150)
	elif accessible:
		_period_base_ms = clampi(SafeConvert.as_int(params.get("accessible_period_ms", 5400), 5400), 3000, 9000)
		_perfect_half = 0.10
		_acceptable_half = 0.22
		max_attempts = 0  # sem limite: sem pressão de tentativas
	else:
		_period_base_ms = clampi(SafeConvert.as_int(params.get("solo_period_ms", 4200), 4200), 2400, 6000)
	_perfect_half = clampf(SafeConvert.as_float(
		params.get("accessible_perfect_half" if accessible else "perfect_half", _perfect_half),
		_perfect_half), 0.03, 0.15)
	_acceptable_half = clampf(SafeConvert.as_float(
		params.get("accessible_acceptable_half" if accessible else "acceptable_half", _acceptable_half),
		_acceptable_half), _perfect_half + 0.03, 0.30)
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	for i: int in hits_needed:
		_centers.append(rng.randf_range(0.32, 0.68))


func period_ms() -> int:
	return int(round(float(_period_base_ms) * pow(_speed_factor, float(hits))))


func zone_center() -> float:
	return _centers[mini(hits, _centers.size() - 1)]


## Posição do marcador (0..1) num instante do relógio da simulação:
## onda triangular determinística, ida e volta por período.
func marker_position_at(at_msec: int) -> float:
	if phase != "running" or _round_start_msec < 0:
		return _last_position
	var elapsed: int = at_msec - _round_start_msec
	if elapsed <= 0:
		return 0.0
	var frac: float = fmod(float(elapsed), float(period_ms())) / float(period_ms())
	return frac * 2.0 if frac < 0.5 else 2.0 - frac * 2.0


func marker_direction_at(at_msec: int) -> int:
	if phase != "running" or _round_start_msec < 0 or at_msec < _round_start_msec:
		return 0
	var frac: float = fmod(float(at_msec - _round_start_msec),
		float(period_ms())) / float(period_ms())
	return 1 if frac < 0.5 else -1


## Avança o relógio da sessão; rodada sem conjuração dentro da janela
## consome uma tentativa. Retorna true se o estado público mudou.
func advance_time(at_msec: int) -> bool:
	super.advance_time(at_msec)
	if phase == "running" and _round_start_msec >= 0 \
			and now_msec > _round_start_msec + int(float(period_ms()) * ROUND_WINDOW_PERIODS):
		_last_position = marker_position_at(now_msec)
		phase = "ready"
		last_result = "expired"
		feedback = "O marcador passou sem conjuração. Prepare de novo!"
		_consume_attempt()
		return true
	return false


func apply_action(action: String, payload: Dictionary) -> bool:
	if solved or failed:
		return false
	match action:
		"arm":
			if phase != "ready":
				return false
			phase = "running"
			_round_start_msec = now_msec + LEAD_MS
			_last_position = 0.0
			last_result = ""
			feedback = "O marcador vai partir… conjure na zona ◆!"
		"strike":
			# Payload é ignorado por completo: timestamp/posição/
			# resultado vindos do cliente nunca são lidos (ADR-0009).
			if phase != "running":
				return false
			if now_msec < _round_start_msec:
				phase = "ready"
				last_result = "early"
				feedback = "Cedo demais — o marcador nem partiu. Prepare de novo!"
				return true
			_judge(now_msec)
		_:
			return false
	return true


func _judge(arrival_msec: int) -> void:
	var judged_msec: int = maxi(_round_start_msec, arrival_msec - allowance_ms)
	var position: float = marker_position_at(judged_msec)
	_last_position = position
	phase = "ready"
	var distance: float = absf(position - zone_center())
	if distance <= _perfect_half:
		last_result = "perfect"
		hits += 1
		feedback = "◆ Acerto perfeito! %d de %d." % [hits, hits_needed]
	elif distance <= _acceptable_half:
		last_result = "acceptable"
		hits += 1
		feedback = "◇ Acerto! %d de %d." % [hits, hits_needed]
	else:
		last_result = "miss"
		feedback = "Fora da zona — %s. Tente de novo!" % (
			"o marcador ainda não tinha chegado" if position < zone_center()
			else "o marcador já tinha passado")
	progress = hits
	_consume_attempt()
	if hits >= hits_needed:
		solved = true
		feedback = "✦ Reflexo arcano completo! O tempo desacelera…"


func _consume_attempt() -> void:
	attempts_used += 1
	attempts = attempts_used + 1
	if not solved and max_attempts > 0 and attempts_used >= max_attempts:
		failed = true
		phase = "ready"
		feedback = "As tentativas terminaram. O reflexo escapa desta vez."


## Recomeçar/fechar o painel solo cancela só a rodada em andamento:
## acertos e tentativas permanecem (limite não é contornável).
func reset() -> void:
	if phase == "running":
		phase = "ready"
		feedback = "Rodada pausada. Prepare o marcador quando quiser."


func board_state() -> Dictionary:
	return {"phase": phase, "hits": hits, "hits_needed": hits_needed,
		"attempts_used": attempts_used, "max_attempts": max_attempts,
		"marker": snappedf(marker_position_at(now_msec), 0.001),
		"direction": marker_direction_at(now_msec),
		"period_ms": period_ms(), "zone_center": snappedf(zone_center(), 0.001),
		"perfect_half": _perfect_half, "acceptable_half": _acceptable_half,
		"starts_in_ms": maxi(0, _round_start_msec - now_msec) if phase == "running" else 0,
		"allowance_ms": allowance_ms, "accessible": accessible,
		"last_result": last_result, "feedback": feedback}
