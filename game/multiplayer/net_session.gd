class_name NetSession
extends Node
## Sessão de rede da Fase 2 (autoload NetSession): servidor autoritativo
## headless e cliente, sobre WebSocketPeer com mensagens JSON em texto.
## Uma sala ativa por processo de servidor (ADR-0006). Clientes enviam só
## intenções; o servidor valida a vez/regra e replica snapshots a 20 Hz.

## Instância do autoload (NetSessionAutoload). Acesso via NetSession.current
## mantém tipagem e permite --check-only sem autoload carregado.
static var current: NetSession

signal status_changed(text: String)
signal room_ready
signal connection_failed(message: String)
signal snapshot_received(snapshot: Dictionary)
signal intent_rejected(intent: String, reason: String)
signal disconnected

enum Mode { SOLO, SERVER, CLIENT }

const DEFAULT_PORT: int = 8910
const SNAPSHOT_RATE_HZ: float = 20.0
const PING_INTERVAL_SEC: float = 0.5
const CONNECT_TIMEOUT_SEC: float = 8.0
const MAX_MESSAGE_BYTES: int = 8192
const MAX_INTENTS_PER_SECOND: int = 90
const CODE_ALPHABET: String = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
# Índices espelham ForestArena.Intent. "ability" é a intenção genérica
# com id do mago (Etapa B); "freeze" continua aceito por compatibilidade.
const INTENT_NAMES: Array[String] = [
	"move_to", "move_by", "rotate", "drop", "freeze", "restart",
	"menu", "ability", "puzzle"]

var mode: int = Mode.SOLO
var server_requested: bool = false
var server_port: int = DEFAULT_PORT
var fixed_room_code: String = ""
var artificial_latency_ms: int = 0

# Estado do cliente (também lido por HUD/menu/bots de teste).
var my_slot: int = -1
var room_code: String = ""
var last_snapshot: Dictionary = {}
var status_text: String = ""
var last_error: String = ""
var is_connected: bool = false

var _client_peer: WebSocketPeer
var _client_state: String = "idle"  # idle | connecting | open | closing
var _pending_action: String = ""
var _pending_code: String = ""
var _connect_deadline_msec: int = 0
var _intent_seq: int = 0
var _ping_timer: float = 0.0
var _outgoing_queue: Array[Dictionary] = []

# Estatísticas do cliente (medições da Fase 2; método no relatório).
var _stats_start_msec: int = 0
var _bytes_in: int = 0
var _bytes_out: int = 0
var _snapshots_received: int = 0
var _snapshot_bytes: int = 0
var _first_snapshot_msec: int = 0
var _last_snapshot_msec: int = 0
var _rtt_samples_ms: Array[float] = []
var _rejected_received: int = 0

# Estado do servidor.
var _tcp: TCPServer
var _peers: Dictionary = {}  # peer_id -> {peer, slot, intent_window_start, intent_count}
var _next_peer_id: int = 1
var _slots: Array[Dictionary] = [
	{"peer_id": -1, "occupied": false, "connected": false},
	{"peer_id": -1, "occupied": false, "connected": false},
]
var _turn_slot: int = 0
var _turn_switch_pending: bool = false
var _server_arena: ForestArena
var _snapshot_accum: float = 0.0
var _snapshot_seq: int = 0
var _server_snapshots_sent: int = 0
var _server_bytes_out: int = 0
var _server_bytes_in: int = 0
var _server_rejected: int = 0
var _rooms_completed: int = 0


func _init() -> void:
	current = self


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--server":
			server_requested = true
		elif arg.begins_with("--port="):
			server_port = clampi(int(arg.trim_prefix("--port=")), 1, 65535)
		elif arg.begins_with("--room-code="):
			fixed_room_code = arg.trim_prefix("--room-code=").strip_edges().to_upper()
		elif arg.begins_with("--latency-ms="):
			artificial_latency_ms = maxi(0, int(arg.trim_prefix("--latency-ms=")))


func _process(delta: float) -> void:
	if mode == Mode.SERVER:
		_poll_server(delta)
	elif mode == Mode.CLIENT:
		_poll_client(delta)


# ---------------------------------------------------------------- servidor

func start_server(port: int) -> bool:
	if OS.has_feature("web"):
		push_error("[SERVIDOR] Servidor não roda na build Web; use a Godot desktop/headless.")
		return false
	mode = Mode.SERVER
	Engine.max_fps = 60
	_tcp = TCPServer.new()
	var err: Error = _tcp.listen(port, "*")
	if err != OK:
		push_error("[SERVIDOR] Falha ao escutar na porta %d (erro %d). Porta ocupada?" % [port, err])
		return false
	print("[SERVIDOR] Coroa em Ruínas — servidor autoritativo escutando ws://0.0.0.0:%d (snapshots %.0f Hz, 1 sala/processo)" % [port, SNAPSHOT_RATE_HZ])
	return true


func register_server_arena(arena: ForestArena) -> void:
	_server_arena = arena
	print("[SERVIDOR] Arena registrada; aguardando criação de sala.")


func _poll_server(delta: float) -> void:
	if _tcp == null:
		return
	while _tcp.is_connection_available():
		var stream: StreamPeerTCP = _tcp.take_connection()
		var peer := WebSocketPeer.new()
		peer.inbound_buffer_size = 65536
		peer.outbound_buffer_size = 262144
		var err: Error = peer.accept_stream(stream)
		if err != OK:
			push_warning("[SERVIDOR] accept_stream falhou: %d" % err)
			continue
		var peer_id: int = _next_peer_id
		_next_peer_id += 1
		_peers[peer_id] = {"peer": peer, "slot": -1,
			"intent_window_start": Time.get_ticks_msec(), "intent_count": 0}
		print("[SERVIDOR] Conexão WebSocket aceita (peer %d)." % peer_id)
	for peer_id: int in _peers.keys():
		var entry: Dictionary = _peers[peer_id]
		var peer: WebSocketPeer = entry["peer"]
		peer.poll()
		var state: int = peer.get_ready_state()
		if state == WebSocketPeer.STATE_OPEN:
			while peer.get_available_packet_count() > 0:
				var packet: PackedByteArray = peer.get_packet()
				_server_bytes_in += packet.size()
				_handle_server_message(peer_id, packet)
				if not _peers.has(peer_id):
					break
		elif state == WebSocketPeer.STATE_CLOSED:
			_drop_peer(peer_id, "conexão fechada")
	# Troca de vez quando a próxima peça nasce (após um drop válido).
	if _turn_switch_pending and _server_arena != null:
		var arena_state: Dictionary = _server_arena.debug_state()
		if bool(arena_state.get("has_ghost", false)):
			_turn_switch_pending = false
			var other: int = 1 - _turn_slot
			if bool(_slots[other]["connected"]):
				_turn_slot = other
				print("[SERVIDOR] Vez do Jogador %d." % (_turn_slot + 1))
	_snapshot_accum += delta
	if _snapshot_accum >= 1.0 / SNAPSHOT_RATE_HZ:
		_snapshot_accum -= 1.0 / SNAPSHOT_RATE_HZ
		_broadcast_snapshot()


func _handle_server_message(peer_id: int, packet: PackedByteArray) -> void:
	if packet.size() > MAX_MESSAGE_BYTES:
		_reject(peer_id, "mensagem", "mensagem grande demais")
		return
	var parsed: Variant = JSON.parse_string(packet.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		_reject(peer_id, "mensagem", "JSON inválido")
		return
	var msg: Dictionary = parsed
	match str(msg.get("type", "")):
		"create_room":
			_handle_create_room(peer_id)
		"join_room":
			_handle_join_room(peer_id, str(msg.get("code", "")).strip_edges().to_upper())
		"intent":
			_handle_intent(peer_id, msg)
		"ping":
			_send_to_peer(peer_id, {"type": "pong", "t": int(msg.get("t", 0))})
		"leave":
			_drop_peer(peer_id, "saiu da sala")
		_:
			# Tentativa de ditar estado (ex.: enviar snapshot/posição) cai aqui.
			_reject(peer_id, str(msg.get("type", "?")),
				"tipo de mensagem não aceito; cliente só envia intenções")


func _handle_create_room(peer_id: int) -> void:
	if int(_peers[peer_id]["slot"]) >= 0:
		_send_error(peer_id, "Você já está em uma sala.")
		return
	if not room_code.is_empty():
		_send_error(peer_id,
			"Servidor ocupado: já existe uma sala ativa (uma sala por servidor nesta prova).")
		return
	room_code = fixed_room_code if not fixed_room_code.is_empty() else _generate_code()
	_turn_slot = 0
	_turn_switch_pending = false
	if _server_arena != null:
		_server_arena.restart_match()
	_assign_slot(peer_id, 0, false)
	print("[SERVIDOR] Sala criada: código %s (Jogador 1 conectado)." % room_code)


func _handle_join_room(peer_id: int, code: String) -> void:
	if int(_peers[peer_id]["slot"]) >= 0:
		_send_error(peer_id, "Você já está em uma sala.")
		return
	if room_code.is_empty():
		_send_error(peer_id, "Nenhuma sala ativa neste servidor. Crie uma sala primeiro.")
		return
	if code != room_code:
		_send_error(peer_id, "Código de sala inválido.")
		return
	# Reconexão: slot ocupado mas desconectado volta para o mesmo jogador.
	for slot: int in 2:
		if bool(_slots[slot]["occupied"]) and not bool(_slots[slot]["connected"]):
			_assign_slot(peer_id, slot, true)
			print("[SERVIDOR] Jogador %d reconectou à sala %s." % [slot + 1, room_code])
			return
	for slot: int in 2:
		if not bool(_slots[slot]["occupied"]):
			_assign_slot(peer_id, slot, false)
			print("[SERVIDOR] Jogador %d entrou na sala %s." % [slot + 1, room_code])
			return
	_send_error(peer_id, "Sala cheia (2 jogadores nesta prova).")


func _assign_slot(peer_id: int, slot: int, reconnected: bool) -> void:
	_peers[peer_id]["slot"] = slot
	_slots[slot] = {"peer_id": peer_id, "occupied": true, "connected": true}
	_send_to_peer(peer_id, {"type": "welcome", "slot": slot, "code": room_code,
		"reconnected": reconnected, "snapshot_rate_hz": SNAPSHOT_RATE_HZ})
	_broadcast_snapshot()


func _handle_intent(peer_id: int, msg: Dictionary) -> void:
	var entry: Dictionary = _peers[peer_id]
	var slot: int = int(entry["slot"])
	var intent_name: String = str(msg.get("intent", ""))
	if slot < 0:
		_reject(peer_id, intent_name, "sem sala")
		return
	# Limite simples anti-spam por peer.
	var now: int = Time.get_ticks_msec()
	if now - int(entry["intent_window_start"]) >= 1000:
		entry["intent_window_start"] = now
		entry["intent_count"] = 0
	entry["intent_count"] = int(entry["intent_count"]) + 1
	if int(entry["intent_count"]) > MAX_INTENTS_PER_SECOND:
		_server_rejected += 1
		return
	if _server_arena == null:
		_reject(peer_id, intent_name, "arena indisponível")
		return
	var value: float = float(msg.get("value", 0.0))
	if not is_finite(value):
		_reject(peer_id, intent_name, "valor inválido")
		return
	var both_connected: bool = bool(_slots[0]["connected"]) and bool(_slots[1]["connected"])
	match intent_name:
		"move_to", "move_by", "rotate", "drop":
			if slot != _turn_slot:
				_reject(peer_id, intent_name, "fora de turno (vez do Jogador %d)" % (_turn_slot + 1))
				return
			if intent_name == "drop":
				if _server_arena.drop_ghost() == null:
					_reject(peer_id, intent_name, "sem peça ativa para soltar")
					return
				_turn_switch_pending = true
				print("[SERVIDOR] Jogador %d soltou uma peça." % (slot + 1))
			else:
				_server_arena.apply_intent(INTENT_NAMES.find(intent_name), value)
		"freeze", "ability":
			# Habilidade é do jogador fora da vez (regra da Fase 2).
			# Etapa C: cada jogador terá seu mago; hoje o servidor só
			# aceita a habilidade do mago da sala (Gelo).
			var mage_id: String = str(msg.get("mage_id", "gelo"))
			if intent_name == "ability" and mage_id != _server_arena.mage_id:
				_reject(peer_id, intent_name,
					"habilidade de outro mago ainda não sincronizada")
				return
			if both_connected and slot == _turn_slot:
				_reject(peer_id, intent_name,
					"Habilidade é do jogador fora da vez")
				return
			if not _server_arena.cast_ability(mage_id):
				_reject(peer_id, intent_name, "Habilidade indisponível (recarga/sem alvo)")
				return
			print("[SERVIDOR] Jogador %d usou a habilidade (%s)." % [slot + 1, mage_id])
		"restart":
			_server_arena.restart_match()
			_turn_slot = 0
			_turn_switch_pending = false
			print("[SERVIDOR] Jogador %d reiniciou a partida." % (slot + 1))
		_:
			_reject(peer_id, intent_name, "intenção desconhecida")
			return
	_broadcast_snapshot()


func _drop_peer(peer_id: int, reason: String) -> void:
	if not _peers.has(peer_id):
		return
	var entry: Dictionary = _peers[peer_id]
	var slot: int = int(entry["slot"])
	var peer: WebSocketPeer = entry["peer"]
	if peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		peer.close(1000, "adeus")
	_peers.erase(peer_id)
	if slot < 0:
		print("[SERVIDOR] Peer %d desconectou (%s), sem sala." % [peer_id, reason])
		return
	_slots[slot]["connected"] = false
	_slots[slot]["peer_id"] = -1
	print("[SERVIDOR] Jogador %d desconectou (%s). Slot reservado p/ reconexão." % [slot + 1, reason])
	var other: int = 1 - slot
	if _turn_slot == slot and bool(_slots[other]["connected"]):
		_turn_slot = other
		_turn_switch_pending = false
		print("[SERVIDOR] Vez transferida ao Jogador %d (parceiro caiu)." % (_turn_slot + 1))
	if not bool(_slots[0]["connected"]) and not bool(_slots[1]["connected"]):
		_reset_room()
	else:
		_broadcast_snapshot()


func _reset_room() -> void:
	_rooms_completed += 1
	print("[SERVIDOR] Sala %s encerrada (todos saíram). Salas concluídas: %d; snapshots enviados: %d; bytes enviados: %d; intenções recusadas: %d." % [
		room_code, _rooms_completed, _server_snapshots_sent, _server_bytes_out, _server_rejected])
	room_code = ""
	_slots = [
		{"peer_id": -1, "occupied": false, "connected": false},
		{"peer_id": -1, "occupied": false, "connected": false},
	]
	_turn_slot = 0
	_turn_switch_pending = false
	if _server_arena != null:
		_server_arena.restart_match()


func _broadcast_snapshot() -> void:
	if room_code.is_empty() or _server_arena == null:
		return
	_snapshot_seq += 1
	var snapshot: Dictionary = _server_arena.snapshot_state()
	snapshot["type"] = "snapshot"
	snapshot["seq"] = _snapshot_seq
	snapshot["server_time_ms"] = Time.get_ticks_msec()
	snapshot["code"] = room_code
	snapshot["turn"] = _turn_slot
	snapshot["players"] = [
		{"slot": 0, "occupied": bool(_slots[0]["occupied"]),
			"connected": bool(_slots[0]["connected"])},
		{"slot": 1, "occupied": bool(_slots[1]["occupied"]),
			"connected": bool(_slots[1]["connected"])},
	]
	var text: String = JSON.stringify(snapshot)
	for peer_id: int in _peers.keys():
		if int(_peers[peer_id]["slot"]) >= 0:
			_send_text_to_peer(peer_id, text)


func _send_to_peer(peer_id: int, msg: Dictionary) -> void:
	_send_text_to_peer(peer_id, JSON.stringify(msg))


func _send_text_to_peer(peer_id: int, text: String) -> void:
	if not _peers.has(peer_id):
		return
	var peer: WebSocketPeer = _peers[peer_id]["peer"]
	if peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		peer.send_text(text)
		_server_bytes_out += text.to_utf8_buffer().size()
		if text.contains("\"snapshot\""):
			_server_snapshots_sent += 1


func _send_error(peer_id: int, message: String) -> void:
	print("[SERVIDOR] Erro p/ peer %d: %s" % [peer_id, message])
	_send_to_peer(peer_id, {"type": "error", "message": message})


func _reject(peer_id: int, intent_name: String, reason: String) -> void:
	_server_rejected += 1
	print("[SERVIDOR] Intenção recusada (%s): %s" % [intent_name, reason])
	_send_to_peer(peer_id, {"type": "rejected", "intent": intent_name, "reason": reason})


func _generate_code() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var code: String = ""
	for i: int in 5:
		code += CODE_ALPHABET[rng.randi_range(0, CODE_ALPHABET.length() - 1)]
	return code


func server_stats() -> Dictionary:
	return {"snapshots_sent": _server_snapshots_sent, "bytes_out": _server_bytes_out,
		"bytes_in": _server_bytes_in, "rejected": _server_rejected,
		"rooms_completed": _rooms_completed, "code": room_code, "turn": _turn_slot}


# ----------------------------------------------------------------- cliente

## action: "create" ou "join" (code obrigatório no join).
func connect_client(url: String, action: String, code: String = "") -> void:
	mode = Mode.CLIENT
	Engine.max_fps = 60
	last_error = ""
	_pending_action = action
	_pending_code = code.strip_edges().to_upper()
	var address: String = url.strip_edges()
	if not address.begins_with("ws://") and not address.begins_with("wss://"):
		address = "ws://" + address
	_client_peer = WebSocketPeer.new()
	_client_peer.inbound_buffer_size = 262144
	_client_peer.outbound_buffer_size = 65536
	var err: Error = _client_peer.connect_to_url(address)
	if err != OK:
		_fail_client("Não foi possível conectar a %s (erro %d). Confira o endereço." % [address, err])
		return
	_client_state = "connecting"
	_connect_deadline_msec = Time.get_ticks_msec() + int(CONNECT_TIMEOUT_SEC * 1000.0)
	if _stats_start_msec == 0:
		_stats_start_msec = Time.get_ticks_msec()
	_set_status("Conectando a %s…" % address)


func leave_room() -> void:
	if mode == Mode.CLIENT and _client_peer != null \
			and _client_peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_send_client_text(JSON.stringify({"type": "leave"}), true)
		_client_peer.close(1000, "sair")
	_client_state = "idle"
	is_connected = false
	my_slot = -1
	room_code = ""
	last_snapshot = {}
	_outgoing_queue.clear()


func send_intent(intent: int, value: float) -> void:
	if intent < 0 or intent >= INTENT_NAMES.size():
		return
	_intent_seq += 1
	_send_client_text(JSON.stringify({"type": "intent",
		"intent": INTENT_NAMES[intent], "value": value, "seq": _intent_seq}))


## Intenção genérica de habilidade com o id do mago (GDD §14.3).
func send_ability(mage_id: String) -> void:
	_intent_seq += 1
	_send_client_text(JSON.stringify({"type": "intent",
		"intent": "ability", "mage_id": mage_id, "value": 0.0,
		"seq": _intent_seq}))


## Só para o teste de trapaça simples: envia uma mensagem crua qualquer.
func send_raw_for_test(msg: Dictionary) -> void:
	_send_client_text(JSON.stringify(msg))


func _poll_client(delta: float) -> void:
	_flush_outgoing_queue()
	if _client_peer == null:
		return
	_client_peer.poll()
	var state: int = _client_peer.get_ready_state()
	if _client_state == "connecting":
		if state == WebSocketPeer.STATE_OPEN:
			_client_state = "open"
			is_connected = true
			if _pending_action == "create":
				_send_client_text(JSON.stringify({"type": "create_room"}))
				_set_status("Conectado. Criando sala…")
			else:
				_send_client_text(JSON.stringify(
					{"type": "join_room", "code": _pending_code}))
				_set_status("Conectado. Entrando na sala %s…" % _pending_code)
		elif state == WebSocketPeer.STATE_CLOSED:
			_fail_client("Conexão recusada/fechada. O servidor está rodando nesse endereço?")
			return
		elif Time.get_ticks_msec() > _connect_deadline_msec:
			_client_peer.close()
			_fail_client("Tempo esgotado ao conectar. Confira endereço, porta e se o servidor está rodando.")
			return
	if state == WebSocketPeer.STATE_OPEN:
		while _client_peer.get_available_packet_count() > 0:
			var packet: PackedByteArray = _client_peer.get_packet()
			_bytes_in += packet.size()
			_handle_client_message(packet)
		_ping_timer += delta
		if _ping_timer >= PING_INTERVAL_SEC:
			_ping_timer = 0.0
			_send_client_text(JSON.stringify(
				{"type": "ping", "t": Time.get_ticks_msec()}))
	elif state == WebSocketPeer.STATE_CLOSED and _client_state == "open":
		_client_state = "idle"
		is_connected = false
		_set_status("Desconectado do servidor.")
		disconnected.emit()


func _handle_client_message(packet: PackedByteArray) -> void:
	var parsed: Variant = JSON.parse_string(packet.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var msg: Dictionary = parsed
	match str(msg.get("type", "")):
		"welcome":
			my_slot = int(msg.get("slot", -1))
			room_code = str(msg.get("code", ""))
			_set_status("Sala %s · você é o Jogador %d%s" % [room_code, my_slot + 1,
				" (reconectado)" if bool(msg.get("reconnected", false)) else ""])
			room_ready.emit()
		"snapshot":
			var now: int = Time.get_ticks_msec()
			if _first_snapshot_msec == 0:
				_first_snapshot_msec = now
			_last_snapshot_msec = now
			_snapshots_received += 1
			_snapshot_bytes += packet.size()
			last_snapshot = msg
			snapshot_received.emit(msg)
		"pong":
			var rtt: float = float(Time.get_ticks_msec() - int(msg.get("t", 0)))
			if rtt >= 0.0 and _rtt_samples_ms.size() < 20000:
				_rtt_samples_ms.append(rtt)
		"rejected":
			_rejected_received += 1
			intent_rejected.emit(str(msg.get("intent", "")), str(msg.get("reason", "")))
		"error":
			_fail_client(str(msg.get("message", "Erro do servidor.")))


func _send_client_text(text: String, immediate: bool = false) -> void:
	if artificial_latency_ms > 0 and not immediate:
		_outgoing_queue.append({"release_msec":
			Time.get_ticks_msec() + artificial_latency_ms, "text": text})
		return
	_send_client_text_now(text)


func _flush_outgoing_queue() -> void:
	if _outgoing_queue.is_empty():
		return
	var now: int = Time.get_ticks_msec()
	var remaining: Array[Dictionary] = []
	for item: Dictionary in _outgoing_queue:
		if now >= int(item["release_msec"]):
			_send_client_text_now(str(item["text"]))
		else:
			remaining.append(item)
	_outgoing_queue = remaining


func _send_client_text_now(text: String) -> void:
	if _client_peer != null and _client_peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_client_peer.send_text(text)
		_bytes_out += text.to_utf8_buffer().size()


func _fail_client(message: String) -> void:
	last_error = message
	_set_status(message)
	if _client_peer != null and _client_peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_client_peer.close(1000, "erro")
	_client_state = "idle"
	is_connected = false
	connection_failed.emit(message)


func _set_status(text: String) -> void:
	status_text = text
	status_changed.emit(text)


func rtt_last_ms() -> float:
	return _rtt_samples_ms[-1] if not _rtt_samples_ms.is_empty() else -1.0


func client_stats() -> Dictionary:
	var rtt_avg: float = 0.0
	var rtt_min: float = 0.0
	var rtt_max: float = 0.0
	if not _rtt_samples_ms.is_empty():
		rtt_min = _rtt_samples_ms[0]
		rtt_max = _rtt_samples_ms[0]
		var total: float = 0.0
		for sample: float in _rtt_samples_ms:
			total += sample
			rtt_min = minf(rtt_min, sample)
			rtt_max = maxf(rtt_max, sample)
		rtt_avg = total / float(_rtt_samples_ms.size())
	var duration_sec: float = 0.0
	if _stats_start_msec > 0:
		duration_sec = float(Time.get_ticks_msec() - _stats_start_msec) / 1000.0
	var snapshot_span_sec: float = 0.0
	if _last_snapshot_msec > _first_snapshot_msec:
		snapshot_span_sec = float(_last_snapshot_msec - _first_snapshot_msec) / 1000.0
	return {
		"duration_sec": duration_sec,
		"bytes_in": _bytes_in, "bytes_out": _bytes_out,
		"bytes_in_per_sec": float(_bytes_in) / duration_sec if duration_sec > 0.0 else 0.0,
		"bytes_out_per_sec": float(_bytes_out) / duration_sec if duration_sec > 0.0 else 0.0,
		"snapshots_received": _snapshots_received,
		"snapshot_avg_bytes": float(_snapshot_bytes) / float(_snapshots_received)
			if _snapshots_received > 0 else 0.0,
		"snapshot_rate_hz": float(_snapshots_received - 1) / snapshot_span_sec
			if snapshot_span_sec > 0.0 else 0.0,
		"rtt_count": _rtt_samples_ms.size(), "rtt_avg_ms": rtt_avg,
		"rtt_min_ms": rtt_min, "rtt_max_ms": rtt_max,
		"rejected_received": _rejected_received,
		"artificial_latency_ms": artificial_latency_ms,
	}
