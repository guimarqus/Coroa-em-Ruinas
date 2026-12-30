class_name ReflexView
extends PuzzleView
## Apresentação do MP06: barra com zona ◇ aceitável e ◆ perfeita
## (glifo + rótulo, nunca só cor) e marcador extrapolado localmente a
## partir do estado autoritativo — mover um Control por frame, sem
## _draw e sem decidir resultado (o servidor/simulação julga).

var _status: Label
var _feedback: Label
var _bar: Control
var _acceptable: ColorRect
var _perfect: ColorRect
var _marker: ColorRect
var _action: Button
var _phase: String = "ready"
var _marker_pos: float = 0.0
var _base_pos: float = 0.0
var _direction: int = 0
var _period_ms: int = 4200
var _starts_in_ms: int = 0
var _received_msec: int = 0
var _center: float = 0.5
var _perfect_half: float = 0.07
var _acceptable_half: float = 0.17


func _ready() -> void:
	_status = label("", 18)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	var legend := label("◇ zona aceitável    ◆ zona perfeita", 16)
	add_child(legend)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(0, 72)
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_bar)
	var track := ColorRect.new()
	track.color = Color(0.16, 0.12, 0.30)
	track.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar.add_child(track)
	_acceptable = ColorRect.new()
	_acceptable.color = Color(0.25, 0.64, 0.30, 0.85)
	_bar.add_child(_acceptable)
	_perfect = ColorRect.new()
	_perfect.color = Color(0.96, 0.73, 0.23, 0.95)
	_bar.add_child(_perfect)
	_marker = ColorRect.new()
	_marker.color = Color(0.77, 0.30, 0.94)
	_bar.add_child(_marker)
	_bar.resized.connect(_layout_bar)
	_action = button("Preparar marcador", func() -> void:
		action_requested.emit("arm" if _phase == "ready" else "strike", {}),
		Vector2(320, 76))
	_action.add_theme_font_size_override("font_size", 26)
	_action.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_action)
	_feedback = label("", 17)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_feedback)


func _layout_bar() -> void:
	var width: float = _bar.size.x
	if width <= 0.0:
		return
	_acceptable.position = Vector2((_center - _acceptable_half) * width, 10)
	_acceptable.size = Vector2(_acceptable_half * 2.0 * width, 52)
	_perfect.position = Vector2((_center - _perfect_half) * width, 4)
	_perfect.size = Vector2(_perfect_half * 2.0 * width, 64)
	_marker.size = Vector2(8, 72)
	_marker.position = Vector2(clampf(_marker_pos, 0.0, 1.0) * width - 4.0, 0)


func _process(_delta: float) -> void:
	if _phase != "running" or not visible:
		return
	# Extrapolação visual determinística do estado autoritativo; o
	# julgamento continua sendo do servidor/simulação (ADR-0009).
	var elapsed: int = Time.get_ticks_msec() - _received_msec - _starts_in_ms
	if elapsed <= 0:
		_marker_pos = 0.0
	else:
		var base_phase: float = _base_pos * 0.5 if _direction >= 0 \
			else 1.0 - _base_pos * 0.5
		var frac: float = fmod(base_phase + float(elapsed) / float(maxi(1, _period_ms)), 1.0)
		_marker_pos = frac * 2.0 if frac < 0.5 else 2.0 - frac * 2.0
	_layout_bar()


func set_board(state: Dictionary) -> void:
	var new_phase: String = SafeConvert.as_string(state.get("phase"), "ready")
	_marker_pos = clampf(SafeConvert.as_float(state.get("marker"), 0.0), 0.0, 1.0)
	_base_pos = _marker_pos
	_direction = SafeConvert.as_int(state.get("direction"), 0)
	_period_ms = maxi(1, SafeConvert.as_int(state.get("period_ms"), 4200))
	_starts_in_ms = maxi(0, SafeConvert.as_int(state.get("starts_in_ms"), 0))
	_received_msec = Time.get_ticks_msec()
	_center = clampf(SafeConvert.as_float(state.get("zone_center"), 0.5), 0.0, 1.0)
	_perfect_half = clampf(SafeConvert.as_float(state.get("perfect_half"), 0.07), 0.01, 0.3)
	_acceptable_half = clampf(SafeConvert.as_float(state.get("acceptable_half"), 0.17), 0.02, 0.4)
	var hits: int = SafeConvert.as_int(state.get("hits"), 0)
	var needed: int = SafeConvert.as_int(state.get("hits_needed"), 3)
	var used: int = SafeConvert.as_int(state.get("attempts_used"), 0)
	var maximum: int = SafeConvert.as_int(state.get("max_attempts"), 9)
	var pips: String = ""
	for i: int in needed:
		pips += "◆ " if i < hits else "◇ "
	_status.text = "Acertos: %s(%d de %d) · Tentativas: %s" % [pips, hits, needed,
		"%d de %d" % [used, maximum] if maximum > 0 else "sem limite (modo acessível)"]
	_feedback.text = SafeConvert.as_string(state.get("feedback"), "")
	_feedback.visible = not _feedback.text.is_empty()
	if new_phase != _phase:
		_phase = new_phase
		_action.text = "Preparar marcador" if _phase == "ready" else "✦ Conjurar agora!"
		_action.grab_focus()
	_layout_bar()
