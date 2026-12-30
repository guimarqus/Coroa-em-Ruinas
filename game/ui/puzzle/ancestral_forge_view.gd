class_name AncestralForgeView
extends PuzzleView
## Apresentação do MP16: três indicadores (Calor ▲, Pressão ●,
## Fluxo mágico ✦) com barra 0–100, faixa-alvo dourada marcada por
## borda e hachura, marcador em losango ◆ e estado nomeado
## (abaixo ↓ / na faixa ✓ / acima ↑) — nunca só cor. Botões grandes
## de − e + emitem a intenção "adjust"; teclas Q/A, W/S e E/D fazem
## o mesmo por indicador (a arena já ignora teclas com o painel
## aberto). No difícil, com os três na faixa, a vista só reenvia a
## intenção "hold" a cada 0,3 s: quem julga a estabilidade de 1 s é
## o relógio da simulação/servidor (ADR-0009), nunca o cliente.
## Barras redesenham só quando o estado muda, sem _draw por frame.

const GAUGE_COLORS: Array[Color] = [
	Color(0.90, 0.38, 0.18), Color(0.30, 0.62, 0.88),
	Color(0.66, 0.38, 0.94)]
const HOLD_INTERVAL_SECONDS: float = 0.3


## Barra de um indicador: trilha, faixa-alvo hachurada com borda
## dourada e marcador ◆ no valor. Desenha só sob queue_redraw.
class GaugeBar:
	extends Control
	var value: int = 50
	var band_low: int = 40
	var band_high: int = 60
	var fill_color: Color = Color.WHITE

	func _draw() -> void:
		var track := Rect2(2.0, size.y * 0.5 - 7.0, size.x - 4.0, 14.0)
		draw_rect(track, Color(0.08, 0.07, 0.16, 0.95))
		# Preenchimento até o valor, na cor do indicador (atrás da
		# faixa, para a hachura continuar visível sobre ele).
		var value_x: float = track.position.x \
			+ track.size.x * float(clampi(value, 0, 100)) / 100.0
		draw_rect(Rect2(track.position, Vector2(
			value_x - track.position.x, track.size.y)), fill_color)
		draw_rect(track, MedievalUI.OUTLINE, false, 2.0)
		var band_x: float = track.position.x \
			+ track.size.x * float(band_low) / 100.0
		var band_w: float = track.size.x \
			* float(band_high - band_low) / 100.0
		var band := Rect2(band_x, track.position.y - 3.0, band_w,
			track.size.y + 6.0)
		draw_rect(band, Color(0.957, 0.725, 0.259, 0.30))
		# Hachura: a faixa se reconhece pela forma, não só pela cor.
		var hatch_x: float = band.position.x + 4.0
		while hatch_x < band.position.x + band.size.x - 2.0:
			draw_line(Vector2(hatch_x, band.position.y + band.size.y - 2.0),
				Vector2(hatch_x + 5.0, band.position.y + 2.0),
				Color(0.957, 0.725, 0.259, 0.85), 2.0)
			hatch_x += 9.0
		draw_rect(band, MedievalUI.GOLD, false, 2.5)
		# Marcador ◆ com contorno, visível sobre faixa e trilha.
		var center := Vector2(value_x, size.y * 0.5)
		var diamond := PackedVector2Array([
			center + Vector2(0, -11), center + Vector2(8, 0),
			center + Vector2(0, 11), center + Vector2(-8, 0)])
		draw_colored_polygon(diamond, MedievalUI.PARCHMENT)
		diamond.append(diamond[0])
		draw_polyline(diamond, MedievalUI.OUTLINE, 2.0)


var _status: Label
var _legend: Label
var _feedback: Label
var _name_labels: Array[Label] = []
var _state_labels: Array[Label] = []
var _bars: Array[GaugeBar] = []
var _minus_buttons: Array[Button] = []
var _plus_buttons: Array[Button] = []
var _step: int = 10
var _stability_ms: int = 0
var _in_band: int = 0
var _hold_accum: float = 0.0


func _ready() -> void:
	_status = label("", 17)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)
	for gauge: int in AncestralForgeSession.GAUGE_COUNT:
		add_child(_gauge_row(gauge))
	_legend = label("", 13)
	_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_legend)
	_feedback = label("", 15)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_feedback)


func _gauge_row(gauge: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	var minus := _adjust_button("−", gauge, -1)
	row.add_child(minus)
	_minus_buttons.append(minus)
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 1)
	var name_label := label("", 17)
	center.add_child(name_label)
	_name_labels.append(name_label)
	var bar := GaugeBar.new()
	bar.custom_minimum_size = Vector2(220, 24)
	bar.fill_color = GAUGE_COLORS[gauge]
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(bar)
	_bars.append(bar)
	var state_label := label("", 13)
	center.add_child(state_label)
	_state_labels.append(state_label)
	row.add_child(center)
	var plus := _adjust_button("+", gauge, 1)
	row.add_child(plus)
	_plus_buttons.append(plus)
	return row


func _adjust_button(caption: String, gauge: int, direction: int) -> Button:
	# PuzzleTile tem margem de conteúdo compacta; um Button comum
	# com o tema de madeira inflaria a linha além do painel.
	var result := PuzzleTile.new()
	result.text = caption
	result.custom_minimum_size = Vector2(56, 56)
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	MedievalUI.style_button(result, MedievalUI.WOOD, 32)
	result.tooltip_text = "%s %s %s" % [
		"Aumentar" if direction > 0 else "Diminuir",
		AncestralForgeSession.GAUGE_GLYPHS[gauge],
		AncestralForgeSession.GAUGE_NAMES[gauge]]
	result.pressed.connect(func() -> void:
		action_requested.emit("adjust",
			{"gauge": gauge, "direction": direction}))
	return result


## Q/A = Calor, W/S = Pressão, E/D = Fluxo (−/+ por linha do
## teclado). Retorna [indicador, direção] ou [] se não é tecla da
## forja.
static func adjust_for_key(keycode: Key) -> Array[int]:
	match keycode:
		KEY_Q: return [0, -1]
		KEY_A: return [0, 1]
		KEY_W: return [1, -1]
		KEY_S: return [1, 1]
		KEY_E: return [2, -1]
		KEY_D: return [2, 1]
	return []


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey:
		var key: InputEventKey = event
		if not key.pressed or key.echo:
			return
		var adjust: Array[int] = adjust_for_key(key.keycode)
		if not adjust.is_empty():
			action_requested.emit("adjust",
				{"gauge": adjust[0], "direction": adjust[1]})
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	# Estabilidade (difícil): só reenvia a intenção de segurar; o
	# julgamento temporal é do servidor/simulação. Sem estabilidade
	# ou fora da faixa, nenhum tráfego nem redesenho por frame.
	if not is_visible_in_tree() or _stability_ms <= 0 \
			or _in_band != AncestralForgeSession.GAUGE_COUNT:
		_hold_accum = 0.0
		return
	_hold_accum += delta
	if _hold_accum >= HOLD_INTERVAL_SECONDS:
		_hold_accum = 0.0
		action_requested.emit("hold", {})


static func _int_at(source: Array, index: int, fallback: int) -> int:
	if index < 0 or index >= source.size():
		return fallback
	return SafeConvert.as_int(source[index], fallback)


func set_board(state: Dictionary) -> void:
	var values: Array = SafeConvert.as_array(state.get("values", []))
	var lows: Array = SafeConvert.as_array(state.get("band_low", []))
	var highs: Array = SafeConvert.as_array(state.get("band_high", []))
	_step = clampi(SafeConvert.as_int(state.get("step", 10), 10), 1, 50)
	var coupling: int = clampi(
		SafeConvert.as_int(state.get("coupling", 0), 0), 0, 50)
	_stability_ms = clampi(
		SafeConvert.as_int(state.get("stability_ms", 0), 0), 0, 10000)
	_in_band = clampi(SafeConvert.as_int(state.get("in_band", 0), 0),
		0, AncestralForgeSession.GAUGE_COUNT)
	var actions_used: int = maxi(0,
		SafeConvert.as_int(state.get("actions_used", 0), 0))
	var action_limit: int = maxi(0,
		SafeConvert.as_int(state.get("action_limit", 0), 0))
	var stabilizing: bool = SafeConvert.as_int(
		state.get("stabilizing", 0), 0) == 1
	for gauge: int in AncestralForgeSession.GAUGE_COUNT:
		var value: int = clampi(_int_at(values, gauge, 50), 0, 100)
		var low: int = clampi(_int_at(lows, gauge, 40), 0, 100)
		var high: int = clampi(_int_at(highs, gauge, 60), low, 100)
		_name_labels[gauge].text = "%s %s — %d" % [
			AncestralForgeSession.GAUGE_GLYPHS[gauge],
			AncestralForgeSession.GAUGE_NAMES[gauge], value]
		_name_labels[gauge].add_theme_color_override("font_color",
			GAUGE_COLORS[gauge].lightened(0.35))
		var state_text: String
		var state_color: Color
		if value < low:
			state_text = "↓ abaixo da faixa %d–%d · faltam %d" \
				% [low, high, low - value]
			state_color = Color(0.75, 0.88, 1.0)
		elif value > high:
			state_text = "↑ acima da faixa %d–%d · sobram %d" \
				% [low, high, value - high]
			state_color = Color(1.0, 0.72, 0.55)
		else:
			state_text = "✓ na faixa %d–%d" % [low, high]
			state_color = Color(0.62, 0.95, 0.62)
		_state_labels[gauge].text = state_text
		_state_labels[gauge].add_theme_color_override(
			"font_color", state_color)
		var bar: GaugeBar = _bars[gauge]
		bar.value = value
		bar.band_low = low
		bar.band_high = high
		bar.queue_redraw()
		_minus_buttons[gauge].disabled = value <= 0
		_plus_buttons[gauge].disabled = value >= 100
		_minus_buttons[gauge].tooltip_text = "Diminuir %s %s em %d" % [
			AncestralForgeSession.GAUGE_GLYPHS[gauge],
			AncestralForgeSession.GAUGE_NAMES[gauge], _step]
		_plus_buttons[gauge].tooltip_text = "Aumentar %s %s em %d" % [
			AncestralForgeSession.GAUGE_GLYPHS[gauge],
			AncestralForgeSession.GAUGE_NAMES[gauge], _step]
	var status_text: String = "Na faixa: %d de 3 · ajustes: %d" \
		% [_in_band, actions_used]
	if action_limit > 0:
		status_text += "/%d · restam %d" % [action_limit,
			maxi(0, action_limit - actions_used)]
	if stabilizing:
		status_text += " · segurando estável…"
	_status.text = status_text
	_status.add_theme_color_override("font_color",
		Color(1.0, 0.55, 0.45) if action_limit > 0 \
			and action_limit - actions_used <= 3 else MedievalUI.PARCHMENT)
	if coupling > 0:
		_legend.text = "Acoplamento de %d: Calor ▲→Pressão ●+ · Pressão ●→Fluxo ✦− · Fluxo ✦→Calor ▲−. Teclas Q/A, W/S, E/D." % coupling
	else:
		_legend.text = "Sem acoplamento (passo de %d). Teclas Q/A, W/S, E/D." % _step
	_feedback.text = SafeConvert.as_string(state.get("feedback"), "")
	_feedback.visible = not _feedback.text.is_empty()
