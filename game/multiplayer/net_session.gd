class_name NetSession
extends Node
## Sessão de rede (autoload NetSession): servidor autoritativo headless e
## cliente, sobre WebSocketPeer com mensagens JSON em texto.
## Fase 2: prova com 2 jogadores. Etapa C da Fase 3 (GDD §15): salas por
## código com até 4 jogadores, lobby (nome/mago por jogador, anfitrião
## escolhe a fase), entrada rápida, várias salas por processo (cada uma
## com simulação física isolada num SubViewport) e reconexão ao slot.
## Clientes enviam só intenções; o servidor valida turno/regra e replica
## snapshots a 20 Hz.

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
const MAX_PLAYERS: int = 4
const MAX_ROOMS: int = 8
# Limites do servidor (P1-2, auditoria 2026-12-29; docs/MULTIPLAYER.md).
# Teto de conexões: 8 salas x 4 jogadores = 32, + margem p/ reconexão
# e probes. Acima disso, recusa legível e fechamento limpo.
const MAX_PEERS: int = 48
const MAX_REJECTED_PEERS: int = 16  # fila de recusa (handshake) tolerada
# Peer conectado que nunca entra em sala cai em 90 s (ping não salva:
# cliente legítimo cria/entra na sala logo ao conectar).
const PEER_NO_ROOM_TIMEOUT_MSEC: int = 90000
# Sem nenhuma mensagem válida: lobby 10 min; partida 30 min (cliente
# legítimo pinga a cada 0,5 s — só cliente morto/travado cai nisso).
const PEER_LOBBY_IDLE_TIMEOUT_MSEC: int = 600000
const PEER_PLAYING_IDLE_TIMEOUT_MSEC: int = 1800000
# Sala em lobby sem começar e sem atividade expira em 10 min.
const LOBBY_ROOM_EXPIRY_MSEC: int = 600000
# Rate-limit de TODAS as mensagens (janela de 1 s por peer). Cliente
# legítimo: intenções até ~60/s (arrastar), ping 2/s, operações de
# sala pontuais. Excedente é descartado; flood persistente desconecta.
const MAX_MESSAGES_PER_SECOND: int = 120
const MAX_PINGS_PER_SECOND: int = 10
const MAX_ROOM_OPS_PER_SECOND: int = 10
const RATE_FLOOD_DISCONNECT_DROPS: int = 200
# Força bruta de código: 4 erros livres (digitação), depois espera
# progressiva 10 s, 20 s, 40 s... até 120 s por peer. Por IP (quando
# acessível), 30 erros em 10 min bloqueiam novas tentativas por 60 s.
const JOIN_FAILURES_FREE: int = 4
const JOIN_LOCKOUT_BASE_MSEC: int = 10000
const JOIN_LOCKOUT_MAX_MSEC: int = 120000
const IP_JOIN_FAILURES_FREE: int = 30
const IP_JOIN_LOCKOUT_MSEC: int = 60000
const IP_FAILURE_WINDOW_MSEC: int = 600000
const RESTART_COOLDOWN_MSEC: int = 5000
const CODE_ALPHABET: String = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const MAGE_IDS: Array[String] = ["fogo", "gelo", "natureza", "arcano"]
# Índices espelham ForestArena.Intent. "ability" é a intenção genérica
# com id do mago; "freeze" continua aceito por compatibilidade.
const INTENT_NAMES: Array[String] = [
	"move_to", "move_by", "rotate", "drop", "freeze", "restart",
	"menu", "ability", "puzzle", "start_match", "set_stage",
	"next_stage", "to_lobby", "puzzle_rune", "set_mage"]

var mode: int = Mode.SOLO
var server_requested: bool = false
var server_port: int = DEFAULT_PORT
var fixed_room_code: String = ""
var artificial_latency_ms: int = 0
## Só operador do servidor/testes (--puzzle-kind=<kind>): força o
## tipo do puzzle do marco de 40% mantendo a dificuldade da fase.
## Cliente não tem mensagem para definir isto.
var forced_puzzle_kind: String = ""

# Estado do cliente (também lido por HUD/menu/bots de teste).
var my_slot: int = -1
var my_name: String = ""
var my_mage_id: String = "gelo"
var room_code: String = ""
var room_state: String = ""  # "" | "lobby" | "playing"
var host_slot: int = -1
var last_snapshot: Dictionary = {}
var status_text: String = ""
var last_error: String = ""
var is_connected: bool = false

var _client_peer: WebSocketPeer
var _client_state: String = "idle"  # idle | connecting | open | closing
var _pending_action: String = ""
var _pending_code: String = ""
var _pending_name: String = ""
var _pending_mage_id: String = "gelo"
var _pending_stage_index: int = 0
var _connect_deadline_msec: int = 0
var _intent_seq: int = 0
var _ping_timer: float = 0.0
var _outgoing_queue: Array[Dictionary] = []

# Estatísticas do cliente (medições; método nos relatórios).
var _stats_start_msec: int = 0
var _bytes_in: int = 0
var _bytes_out: int = 0
var _snapshots_received: int = 0
var _snapshot_bytes: int = 0
var _first_snapshot_msec: int = 0
var _last_snapshot_msec: int = 0
var _rtt_samples_ms: Array[float] = []
var _rejected_received: int = 0

# Estado do servidor: várias salas, cada uma com sua arena isolada.
# Sala: {code, state, stage_index, host_slot, slots[4], turn,
#        turn_switch_pending, arena, viewport, restart_ready_msec,
#        created_msec}
# Slot: {peer_id, occupied, connected, name, mage_id}
var _tcp: TCPServer
var _peers: Dictionary = {}  # peer_id -> {peer, room_code, slot, ...}
var _next_peer_id: int = 1
var _rooms: Dictionary = {}  # code -> sala
var _snapshot_accum: float = 0.0
var _snapshot_seq: int = 0
var _server_snapshots_sent: int = 0
var _server_bytes_out: int = 0
var _server_bytes_in: int = 0
var _server_rejected: int = 0
var _rooms_completed: int = 0
var _rooms_created: int = 0
var _server_rate_dropped: int = 0
var _server_timeouts: int = 0
var _server_rooms_expired: int = 0
var _server_join_lockouts: int = 0
var _ip_join_state: Dictionary = {}  # ip -> {failures, window_start_msec, lockout_until_msec}

# Limites como variáveis de instância (inicializadas das constantes)
# para os testes reduzirem valores sem esperas reais longas.
var max_peers: int = MAX_PEERS
var max_intents_per_second: int = MAX_INTENTS_PER_SECOND
var max_messages_per_second: int = MAX_MESSAGES_PER_SECOND
var max_pings_per_second: int = MAX_PINGS_PER_SECOND
var max_room_ops_per_second: int = MAX_ROOM_OPS_PER_SECOND
var rate_flood_disconnect_drops: int = RATE_FLOOD_DISCONNECT_DROPS
var peer_no_room_timeout_msec: int = PEER_NO_ROOM_TIMEOUT_MSEC
var peer_lobby_idle_timeout_msec: int = PEER_LOBBY_IDLE_TIMEOUT_MSEC
var peer_playing_idle_timeout_msec: int = PEER_PLAYING_IDLE_TIMEOUT_MSEC
var lobby_room_expiry_msec: int = LOBBY_ROOM_EXPIRY_MSEC
var join_failures_free: int = JOIN_FAILURES_FREE
var join_lockout_base_msec: int = JOIN_LOCKOUT_BASE_MSEC
var join_lockout_max_msec: int = JOIN_LOCKOUT_MAX_MSEC
var ip_join_failures_free: int = IP_JOIN_FAILURES_FREE
var ip_join_lockout_msec: int = IP_JOIN_LOCKOUT_MSEC
var ip_failure_window_msec: int = IP_FAILURE_WINDOW_MSEC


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
		elif arg.begins_with("--puzzle-kind="):
			forced_puzzle_kind = arg.trim_prefix("--puzzle-kind=").strip_edges()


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
	print("[SERVIDOR] Coroa em Ruínas — servidor autoritativo ws://0.0.0.0:%d (snapshots %.0f Hz, até %d jogadores/sala, até %d salas/processo)" % [
		port, SNAPSHOT_RATE_HZ, MAX_PLAYERS, MAX_ROOMS])
	return true


func _new_peer_entry(peer: WebSocketPeer, ip: String, now: int,
		reject_full: bool = false) -> Dictionary:
	return {"peer": peer, "room_code": "", "slot": -1, "ip": ip,
		"connected_msec": now, "last_msg_msec": now,
		"rate_window_start": now, "rate_counts": {}, "rate_drops": 0,
		"rate_notified_window": -1, "join_failures": 0,
		"lockout_until_msec": 0, "reject_full": reject_full,
		"reject_deadline_msec": now + 5000 if reject_full else 0,
		"closing_deadline_msec": 0, "closing_reason": ""}


func _active_peer_count() -> int:
	var count: int = 0
	for peer_id: int in _peers.keys():
		var entry: Dictionary = _peers[peer_id]
		if not bool(entry.get("reject_full", false)) \
				and int(entry.get("closing_deadline_msec", 0)) == 0:
			count += 1
	return count


## Fecha com mensagem legível: envia o erro e só derruba depois de um
## prazo curto, para o WebSocket fazer flush antes do close (erro e
## close no mesmo frame descartam a mensagem). Sem peer aberto
## (testes unitários), derruba na hora.
func _close_peer_gracefully(peer_id: int, reason: String,
		error_message: String, now: int) -> void:
	if not _peers.has(peer_id):
		return
	var entry: Dictionary = _peers[peer_id]
	var peer: WebSocketPeer = entry.get("peer")
	if peer == null or peer.get_ready_state() != WebSocketPeer.STATE_OPEN:
		if not error_message.is_empty():
			_send_error(peer_id, error_message)
		_drop_peer(peer_id, reason)
		return
	if not error_message.is_empty():
		_send_error(peer_id, error_message)
	entry["closing_deadline_msec"] = now + 500
	entry["closing_reason"] = reason


func _poll_server(delta: float) -> void:
	if _tcp == null:
		return
	var now: int = Time.get_ticks_msec()
	while _tcp.is_connection_available():
		var stream: StreamPeerTCP = _tcp.take_connection()
		# Teto de conexões (P1-2): acima dele, aceita só para recusar
		# com mensagem legível assim que o handshake abre; flood de
		# handshakes além da fila de recusa é fechado na hora.
		if _peers.size() >= max_peers + MAX_REJECTED_PEERS:
			stream.disconnect_from_host()
			continue
		var ip: String = stream.get_connected_host()
		var peer := WebSocketPeer.new()
		peer.inbound_buffer_size = 65536
		peer.outbound_buffer_size = 262144
		var err: Error = peer.accept_stream(stream)
		if err != OK:
			push_warning("[SERVIDOR] accept_stream falhou: %d" % err)
			continue
		var peer_id: int = _next_peer_id
		_next_peer_id += 1
		var reject_full: bool = _active_peer_count() >= max_peers
		_peers[peer_id] = _new_peer_entry(peer, ip, now, reject_full)
		if reject_full:
			print("[SERVIDOR] Conexão acima do teto de %d peers (peer %d); recusando." % [
				max_peers, peer_id])
		else:
			print("[SERVIDOR] Conexão WebSocket aceita (peer %d)." % peer_id)
	for peer_id: int in _peers.keys():
		if not _peers.has(peer_id):
			continue
		var entry: Dictionary = _peers[peer_id]
		var peer: WebSocketPeer = entry["peer"]
		peer.poll()
		var state: int = peer.get_ready_state()
		if int(entry.get("closing_deadline_msec", 0)) > 0:
			if state == WebSocketPeer.STATE_CLOSED \
					or now >= int(entry["closing_deadline_msec"]):
				_drop_peer(peer_id, str(entry.get("closing_reason", "")))
			continue
		if bool(entry.get("reject_full", false)):
			if state == WebSocketPeer.STATE_OPEN:
				_close_peer_gracefully(peer_id, "acima do teto de conexões",
					"Servidor cheio: limite de %d conexões simultâneas. Tente de novo em instantes." % max_peers,
					now)
			elif state == WebSocketPeer.STATE_CLOSED \
					or now >= int(entry.get("reject_deadline_msec", 0)):
				_drop_peer(peer_id, "acima do teto de conexões")
			continue
		if state == WebSocketPeer.STATE_OPEN:
			while peer.get_available_packet_count() > 0:
				var packet: PackedByteArray = peer.get_packet()
				_server_bytes_in += packet.size()
				_handle_server_message(peer_id, packet, now)
				if not _peers.has(peer_id):
					break
		elif state == WebSocketPeer.STATE_CLOSED:
			_drop_peer(peer_id, "conexão fechada")
	_run_server_maintenance(now)
	# Troca de vez quando a próxima peça nasce (após um drop válido):
	# rotação entre conectados, pulando desconectados.
	for code: String in _rooms.keys():
		var room: Dictionary = _rooms[code]
		if bool(room.get("turn_switch_pending", false)) \
				and room.get("arena") != null:
			var arena: ForestArena = room["arena"]
			if bool(arena.debug_state().get("has_ghost", false)):
				room["turn_switch_pending"] = false
				var next_slot: int = _next_connected_slot(room,
					int(room["turn"]))
				if next_slot >= 0:
					room["turn"] = next_slot
					print("[SERVIDOR] Sala %s: vez do Jogador %d." % [
						code, next_slot + 1])
	_snapshot_accum += delta
	if _snapshot_accum >= 1.0 / SNAPSHOT_RATE_HZ:
		_snapshot_accum -= 1.0 / SNAPSHOT_RATE_HZ
		for code: String in _rooms.keys():
			_broadcast_snapshot(_rooms[code])


# ------------------------------------------------- limites (P1-2)
# Funções com relógio injetável (now em msec) para teste unitário sem
# esperas reais; o _poll_server passa Time.get_ticks_msec().

func _rate_category(msg_type: String) -> String:
	match msg_type:
		"intent":
			return "intent"
		"ping":
			return "ping"
		"create_room", "join_room", "join_quick", "leave":
			return "room_op"
		_:
			return "other"


func _rate_limit_for(category: String) -> int:
	match category:
		"intent":
			return max_intents_per_second
		"ping":
			return max_pings_per_second
		"room_op":
			return max_room_ops_per_second
		_:
			return max_room_ops_per_second


## Janela fixa de 1 s por peer, por categoria e no total. Retorna
## false quando a mensagem deve ser descartada por excesso.
func _rate_limit_allows(entry: Dictionary, category: String,
		now: int) -> bool:
	if now - SafeConvert.as_int(entry.get("rate_window_start", 0), 0) >= 1000:
		entry["rate_window_start"] = now
		entry["rate_counts"] = {}
	var counts: Dictionary = SafeConvert.as_dict(entry.get("rate_counts", {}))
	entry["rate_counts"] = counts
	var total: int = SafeConvert.as_int(counts.get("total", 0), 0) + 1
	var own: int = SafeConvert.as_int(counts.get(category, 0), 0) + 1
	counts["total"] = total
	counts[category] = own
	return own <= _rate_limit_for(category) \
		and total <= max_messages_per_second


## Excedente: descarta sem derrubar (avisa 1x por janela, exceto
## intenções, que já eram descartadas em silêncio). Flood persistente
## (rate_flood_disconnect_drops descartes) desconecta o peer.
func _register_rate_drop(peer_id: int, entry: Dictionary,
		category: String, now: int) -> void:
	_server_rate_dropped += 1
	_server_rejected += 1
	entry["rate_drops"] = SafeConvert.as_int(entry.get("rate_drops", 0), 0) + 1
	if int(entry["rate_drops"]) >= rate_flood_disconnect_drops:
		_close_peer_gracefully(peer_id, "flood de mensagens",
			"Desconectado: mensagens demais (limite do servidor).", now)
		return
	var window: int = SafeConvert.as_int(entry.get("rate_window_start", 0), 0)
	if category != "intent" \
			and SafeConvert.as_int(entry.get("rate_notified_window", -1), -1) != window:
		entry["rate_notified_window"] = window
		_reject(peer_id, "mensagem",
			"muitas mensagens; aguarde um instante")


func _join_lockout_remaining_msec(state: Dictionary, now: int) -> int:
	return maxi(0, SafeConvert.as_int(
		state.get("lockout_until_msec", 0), 0) - now)


## Registra uma tentativa com código inválido. Erros livres primeiro
## (digitação); depois espera progressiva dobrando até o teto.
## Devolve a espera aplicada em msec (0 = ainda livre).
func _register_join_failure(state: Dictionary, now: int,
		free_failures: int, base_msec: int, max_msec: int) -> int:
	var failures: int = SafeConvert.as_int(state.get("join_failures", 0), 0) + 1
	state["join_failures"] = failures
	if failures <= free_failures:
		return 0
	var exponent: int = mini(failures - free_failures - 1, 20)
	var lockout: int = mini(max_msec, base_msec * (1 << exponent))
	state["lockout_until_msec"] = now + lockout
	_server_join_lockouts += 1
	return lockout


func _ip_state_for(ip: String, now: int) -> Dictionary:
	if ip.is_empty():
		return {}
	var state: Dictionary = SafeConvert.as_dict(_ip_join_state.get(ip, {}))
	if state.is_empty():
		state = {"join_failures": 0, "window_start_msec": now,
			"lockout_until_msec": 0}
		_ip_join_state[ip] = state
	elif now - SafeConvert.as_int(state.get("window_start_msec", now), now) \
			>= ip_failure_window_msec \
			and _join_lockout_remaining_msec(state, now) == 0:
		state["join_failures"] = 0
		state["window_start_msec"] = now
	return state


## "" = peer pode ficar; senão o motivo do timeout. Partida em
## andamento tem janela generosa (30 min sem nenhuma mensagem).
func _peer_timeout_reason(entry: Dictionary, room_state: String,
		now: int) -> String:
	if SafeConvert.as_int(entry.get("slot", -1), -1) < 0:
		if now - SafeConvert.as_int(entry.get("connected_msec", now), now) \
				>= peer_no_room_timeout_msec:
			return "tempo esgotado sem entrar em sala"
		return ""
	var idle: int = now - SafeConvert.as_int(
		entry.get("last_msg_msec", now), now)
	if room_state == "playing":
		if idle >= peer_playing_idle_timeout_msec:
			return "sem mensagens durante a partida"
	elif idle >= peer_lobby_idle_timeout_msec:
		return "ocioso no lobby"
	return ""


func _lobby_room_expired(room: Dictionary, now: int) -> bool:
	if str(room.get("state", "")) != "lobby":
		return false
	var last_activity: int = maxi(
		SafeConvert.as_int(room.get("created_msec", now), now),
		SafeConvert.as_int(room.get("last_activity_msec", 0), 0))
	return now - last_activity >= lobby_room_expiry_msec


func _run_server_maintenance(now: int) -> void:
	for peer_id: int in _peers.keys():
		if not _peers.has(peer_id):
			continue
		var entry: Dictionary = _peers[peer_id]
		if bool(entry.get("reject_full", false)) \
				or int(entry.get("closing_deadline_msec", 0)) > 0:
			continue
		var room_state: String = ""
		var code: String = str(entry.get("room_code", ""))
		if _rooms.has(code):
			room_state = str(_rooms[code].get("state", ""))
		var reason: String = _peer_timeout_reason(entry, room_state, now)
		if not reason.is_empty():
			_server_timeouts += 1
			_close_peer_gracefully(peer_id, reason,
				"Desconectado: %s." % reason, now)
	for code: String in _rooms.keys():
		if _rooms.has(code) and _lobby_room_expired(_rooms[code], now):
			_expire_lobby_room(_rooms[code], now)
	# Poda estados de IP velhos para o mapa não crescer sem limite.
	for ip: String in _ip_join_state.keys():
		var state: Dictionary = _ip_join_state[ip]
		if now - SafeConvert.as_int(state.get("window_start_msec", now), now) \
				>= ip_failure_window_msec \
				and _join_lockout_remaining_msec(state, now) == 0:
			_ip_join_state.erase(ip)


func _expire_lobby_room(room: Dictionary, now: int) -> void:
	_server_rooms_expired += 1
	print("[SERVIDOR] Sala %s expirou no lobby (sem atividade); código liberado." % room["code"])
	for slot: int in MAX_PLAYERS:
		var peer_id: int = int(room["slots"][slot]["peer_id"])
		if peer_id >= 0 and _peers.has(peer_id):
			_close_peer_gracefully(peer_id, "sala em lobby expirada",
				"A sala expirou por inatividade no lobby. Crie ou entre em outra sala.",
				now)
	_close_room(room)


## Campo string de mensagem externa: ausente ou escalar simples é
## aceitável (número vira texto, como antes); array/objeto não.
func _field_string_ok(msg: Dictionary, key: String) -> bool:
	if not msg.has(key):
		return true
	return typeof(msg[key]) in [TYPE_STRING, TYPE_INT, TYPE_FLOAT, TYPE_BOOL]


func _handle_server_message(peer_id: int, packet: PackedByteArray,
		now: int = -1) -> void:
	if now < 0:
		now = Time.get_ticks_msec()
	if not _peers.has(peer_id):
		return
	var entry: Dictionary = _peers[peer_id]
	if bool(entry.get("reject_full", false)) \
			or int(entry.get("closing_deadline_msec", 0)) > 0:
		return
	if packet.size() > MAX_MESSAGE_BYTES:
		if _rate_limit_allows(entry, "other", now):
			_reject(peer_id, "mensagem", "mensagem grande demais")
		else:
			_register_rate_drop(peer_id, entry, "other", now)
		return
	var parsed: Variant = SafeConvert.parse_json(packet.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		if _rate_limit_allows(entry, "other", now):
			_reject(peer_id, "mensagem", "JSON inválido")
		else:
			_register_rate_drop(peer_id, entry, "other", now)
		return
	var msg: Dictionary = parsed
	var msg_type: String = SafeConvert.as_string(msg.get("type", ""), "")
	var category: String = _rate_category(msg_type)
	if not _rate_limit_allows(entry, category, now):
		_register_rate_drop(peer_id, entry, category, now)
		return
	entry["last_msg_msec"] = now
	match msg_type:
		"create_room":
			_handle_create_room(peer_id, msg, now)
		"join_room":
			_handle_join_room(peer_id, msg, now)
		"join_quick":
			_handle_join_quick(peer_id, msg, now)
		"intent":
			_handle_intent(peer_id, msg, now)
		"ping":
			if msg.has("t") and not SafeConvert.is_number_like(msg["t"]):
				_reject(peer_id, "ping", "ping inválido (campo t não numérico)")
			else:
				_send_to_peer(peer_id, {"type": "pong",
					"t": SafeConvert.as_int(msg.get("t", 0), 0)})
		"leave":
			_drop_peer(peer_id, "saiu da sala")
		_:
			# Tentativa de ditar estado (ex.: enviar snapshot/posição) cai aqui.
			_reject(peer_id, msg_type.substr(0, 32) if not msg_type.is_empty() else "?",
				"tipo de mensagem não aceito; cliente só envia intenções")


func _sanitize_name(raw: String) -> String:
	var clean: String = ""
	for i: int in raw.length():
		var code: int = raw.unicode_at(i)
		if code >= 32 and code != 127:
			clean += raw[i]
	clean = clean.strip_edges()
	if clean.length() > 16:
		clean = clean.substr(0, 16).strip_edges()
	return clean


func _valid_mage_id(raw: String) -> String:
	return raw if raw in MAGE_IDS else ""


func _valid_stage_index(raw: Variant) -> int:
	if typeof(raw) != TYPE_FLOAT and typeof(raw) != TYPE_INT:
		return -1
	if typeof(raw) == TYPE_FLOAT and not is_finite(raw):
		return -1
	var index: int = int(raw)
	return index if index >= 0 and index < StageCatalog.count() else -1


func _new_room(stage_index: int, now: int = -1) -> Dictionary:
	if now < 0:
		now = Time.get_ticks_msec()
	var code: String = ""
	if not fixed_room_code.is_empty() and not _rooms.has(fixed_room_code):
		code = fixed_room_code
	else:
		while code.is_empty() or _rooms.has(code):
			code = _generate_code()
	var slots: Array[Dictionary] = []
	for i: int in MAX_PLAYERS:
		slots.append({"peer_id": -1, "occupied": false, "connected": false,
			"name": "", "mage_id": "gelo"})
	var room: Dictionary = {
		"code": code, "state": "lobby", "stage_index": stage_index,
		"host_slot": 0, "slots": slots, "turn": 0,
		"turn_switch_pending": false, "arena": null, "viewport": null,
		"restart_ready_msec": 0, "created_msec": now,
		"last_activity_msec": now,
	}
	_rooms[code] = room
	_rooms_created += 1
	return room


func _handle_create_room(peer_id: int, msg: Dictionary, now: int) -> void:
	if int(_peers[peer_id]["slot"]) >= 0:
		_send_error(peer_id, "Você já está em uma sala.")
		return
	if _rooms.size() >= MAX_ROOMS:
		_send_error(peer_id,
			"Servidor cheio: %d salas ativas. Tente de novo em instantes." % MAX_ROOMS)
		return
	if not _field_string_ok(msg, "mage_id") or not _field_string_ok(msg, "name"):
		_send_error(peer_id, "Mago ou nome inválidos.")
		return
	var mage_id: String = _valid_mage_id(
		SafeConvert.as_string(msg.get("mage_id", "gelo"), ""))
	var stage_index: int = _valid_stage_index(msg.get("stage_index", 0))
	if mage_id.is_empty() or stage_index < 0:
		_send_error(peer_id, "Mago ou fase inválidos.")
		return
	var room: Dictionary = _new_room(stage_index, now)
	_assign_slot(peer_id, room, 0, false,
		_sanitize_name(SafeConvert.as_string(msg.get("name", ""), "")), mage_id, now)
	print("[SERVIDOR] Sala criada: código %s (fase %d, anfitrião %s/%s). Salas ativas: %d" % [
		room["code"], stage_index + 1, room["slots"][0]["name"], mage_id,
		_rooms.size()])


func _handle_join_room(peer_id: int, msg: Dictionary, now: int) -> void:
	var peer_entry: Dictionary = _peers[peer_id]
	if int(peer_entry["slot"]) >= 0:
		_send_error(peer_id, "Você já está em uma sala.")
		return
	# Trava anti-força-bruta: espera progressiva por peer e por IP.
	var ip_state: Dictionary = _ip_state_for(str(peer_entry.get("ip", "")), now)
	var wait_msec: int = maxi(_join_lockout_remaining_msec(peer_entry, now),
		_join_lockout_remaining_msec(ip_state, now) if not ip_state.is_empty() else 0)
	if wait_msec > 0:
		_send_error(peer_id,
			"Muitas tentativas com código inválido. Aguarde %d s e tente de novo." % int(ceilf(wait_msec / 1000.0)))
		return
	if not _field_string_ok(msg, "code") or not _field_string_ok(msg, "mage_id") \
			or not _field_string_ok(msg, "name"):
		_register_join_failure(peer_entry, now, join_failures_free,
			join_lockout_base_msec, join_lockout_max_msec)
		if not ip_state.is_empty():
			_register_join_failure(ip_state, now, ip_join_failures_free,
				ip_join_lockout_msec, ip_join_lockout_msec)
		_send_error(peer_id, "Código, mago ou nome inválidos.")
		return
	var code: String = SafeConvert.as_string(msg.get("code", ""), "") \
		.strip_edges().to_upper()
	var mage_id: String = _valid_mage_id(
		SafeConvert.as_string(msg.get("mage_id", "gelo"), ""))
	if mage_id.is_empty():
		_send_error(peer_id, "Mago inválido.")
		return
	if not _rooms.has(code):
		var lockout: int = _register_join_failure(peer_entry, now,
			join_failures_free, join_lockout_base_msec, join_lockout_max_msec)
		if not ip_state.is_empty():
			_register_join_failure(ip_state, now, ip_join_failures_free,
				ip_join_lockout_msec, ip_join_lockout_msec)
		if lockout > 0:
			_send_error(peer_id,
				"Código de sala inválido ou sala encerrada. Muitas tentativas: aguarde %d s." % int(ceilf(lockout / 1000.0)))
		else:
			_send_error(peer_id, "Código de sala inválido ou sala encerrada.")
		return
	var room: Dictionary = _rooms[code]
	var player_name: String = _sanitize_name(
		SafeConvert.as_string(msg.get("name", ""), ""))
	# Reconexão: mesmo código + mesmo nome devolve o slot reservado
	# (com o mago original), mesmo com a sala cheia.
	for slot: int in MAX_PLAYERS:
		var entry: Dictionary = room["slots"][slot]
		if bool(entry["occupied"]) and not bool(entry["connected"]) \
				and not player_name.is_empty() \
				and str(entry["name"]).to_lower() == player_name.to_lower():
			_assign_slot(peer_id, room, slot, true,
				str(entry["name"]), str(entry["mage_id"]), now)
			print("[SERVIDOR] Jogador %d (%s) reconectou à sala %s." % [
				slot + 1, player_name, code])
			return
	for slot: int in MAX_PLAYERS:
		if not bool(room["slots"][slot]["occupied"]):
			_assign_slot(peer_id, room, slot, false, player_name, mage_id, now)
			print("[SERVIDOR] Jogador %d (%s/%s) entrou na sala %s." % [
				slot + 1, room["slots"][slot]["name"], mage_id, code])
			return
	_send_error(peer_id,
		"Sala cheia (%d jogadores). Se você caiu, entre com o mesmo nome para reconectar." % MAX_PLAYERS)


func _handle_join_quick(peer_id: int, msg: Dictionary, now: int) -> void:
	if int(_peers[peer_id]["slot"]) >= 0:
		_send_error(peer_id, "Você já está em uma sala.")
		return
	if not _field_string_ok(msg, "mage_id") or not _field_string_ok(msg, "name"):
		_send_error(peer_id, "Mago ou nome inválidos.")
		return
	var mage_id: String = _valid_mage_id(
		SafeConvert.as_string(msg.get("mage_id", "gelo"), ""))
	var stage_index: int = _valid_stage_index(msg.get("stage_index", 0))
	if mage_id.is_empty() or stage_index < 0:
		_send_error(peer_id, "Mago ou fase inválidos.")
		return
	# Sala em lobby com vaga mais cheia (desempate: mais antiga).
	var best: Dictionary = {}
	var best_connected: int = -1
	for code: String in _rooms.keys():
		var room: Dictionary = _rooms[code]
		if str(room["state"]) != "lobby":
			continue
		var has_free: bool = false
		for slot: int in MAX_PLAYERS:
			if not bool(room["slots"][slot]["occupied"]):
				has_free = true
		if not has_free:
			continue
		var connected: int = _connected_count(room)
		if connected > best_connected:
			best = room
			best_connected = connected
	if best.is_empty():
		_handle_create_room(peer_id, msg, now)
		return
	var player_name: String = _sanitize_name(
		SafeConvert.as_string(msg.get("name", ""), ""))
	for slot: int in MAX_PLAYERS:
		if not bool(best["slots"][slot]["occupied"]):
			_assign_slot(peer_id, best, slot, false, player_name, mage_id, now)
			print("[SERVIDOR] Entrada rápida: Jogador %d (%s) na sala %s." % [
				slot + 1, best["slots"][slot]["name"], best["code"]])
			return


func _assign_slot(peer_id: int, room: Dictionary, slot: int,
		reconnected: bool, player_name: String, mage_id: String,
		now: int = -1) -> void:
	if now < 0:
		now = Time.get_ticks_msec()
	var final_name: String = player_name
	if final_name.is_empty():
		final_name = "Jogador %d" % (slot + 1)
	_peers[peer_id]["slot"] = slot
	_peers[peer_id]["room_code"] = str(room["code"])
	# Entrada legítima (incl. reconexão) zera a trava do peer.
	_peers[peer_id]["join_failures"] = 0
	_peers[peer_id]["lockout_until_msec"] = 0
	room["last_activity_msec"] = now
	room["slots"][slot] = {"peer_id": peer_id, "occupied": true,
		"connected": true, "name": final_name, "mage_id": mage_id}
	_send_to_peer(peer_id, {"type": "welcome", "slot": slot,
		"code": str(room["code"]), "reconnected": reconnected,
		"room_state": str(room["state"]),
		"stage_index": int(room["stage_index"]),
		"host_slot": int(room["host_slot"]), "name": final_name,
		"mage_id": mage_id, "snapshot_rate_hz": SNAPSHOT_RATE_HZ})
	_broadcast_snapshot(room)


func _connected_count(room: Dictionary) -> int:
	var count: int = 0
	for slot: int in MAX_PLAYERS:
		if bool(room["slots"][slot]["connected"]):
			count += 1
	return count


func _first_connected_slot(room: Dictionary) -> int:
	for slot: int in MAX_PLAYERS:
		if bool(room["slots"][slot]["connected"]):
			return slot
	return -1


func _next_connected_slot(room: Dictionary, after_slot: int) -> int:
	for step: int in range(1, MAX_PLAYERS + 1):
		var slot: int = (after_slot + step) % MAX_PLAYERS
		if bool(room["slots"][slot]["connected"]):
			return slot
	return -1


func _start_match(room: Dictionary, pending_bonus: int = 0) -> void:
	_destroy_arena(room)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.disable_3d = true
	viewport.gui_disable_input = true
	# Mundo físico próprio: salas não colidem entre si.
	viewport.own_world_3d = true
	add_child(viewport)
	var arena := ForestArena.new()
	arena.requested_stage_index = int(room["stage_index"])
	arena.progress_enabled = false
	if not room.has("puzzle_selector"):
		var selector := PuzzleSelector.new()
		selector.forced_kind = forced_puzzle_kind
		room["puzzle_selector"] = selector
	arena._sim.puzzle_selector = room["puzzle_selector"]
	arena._sim.player_count = maxi(1, _connected_count(room))
	viewport.add_child(arena)
	arena._room_pending_bonus = pending_bonus
	arena.restart_match()
	room["viewport"] = viewport
	room["arena"] = arena
	room["state"] = "playing"
	room["turn"] = maxi(0, _first_connected_slot(room))
	room["turn_switch_pending"] = false
	room["restart_ready_msec"] = 0
	print("[SERVIDOR] Sala %s: partida iniciada (fase %d, %d jogadores, vez do Jogador %d)." % [
		room["code"], int(room["stage_index"]) + 1,
		_connected_count(room), int(room["turn"]) + 1])


func _destroy_arena(room: Dictionary) -> void:
	var viewport: SubViewport = room.get("viewport")
	if viewport != null and is_instance_valid(viewport):
		viewport.queue_free()
	room["viewport"] = null
	room["arena"] = null


func _handle_intent(peer_id: int, msg: Dictionary, now: int) -> void:
	var entry: Dictionary = _peers[peer_id]
	var slot: int = int(entry["slot"])
	var intent_name: String = SafeConvert.as_string(
		msg.get("intent", ""), "").substr(0, 32)
	if slot < 0 or not _rooms.has(str(entry.get("room_code", ""))):
		_reject(peer_id, intent_name, "sem sala")
		return
	# Rate-limit já aplicado em _handle_server_message (todas as
	# mensagens); aqui só validação de tipo/regra da intenção.
	var room: Dictionary = _rooms[str(entry["room_code"])]
	if msg.has("value") and not SafeConvert.is_number_like(msg["value"]):
		_reject(peer_id, intent_name, "valor inválido (não numérico)")
		return
	var value: float = SafeConvert.as_float(msg.get("value", 0.0), 0.0)
	var is_host: bool = slot == int(room["host_slot"])
	var in_lobby: bool = str(room["state"]) == "lobby"
	if in_lobby:
		room["last_activity_msec"] = now
	var arena: ForestArena = room.get("arena")
	match intent_name:
		"set_mage":
			if not in_lobby:
				_reject(peer_id, intent_name,
					"mago só muda no lobby da sala")
				return
			var mage_id: String = _valid_mage_id(
				SafeConvert.as_string(msg.get("mage_id", ""), ""))
			if mage_id.is_empty():
				_reject(peer_id, intent_name, "mago inválido")
				return
			room["slots"][slot]["mage_id"] = mage_id
			print("[SERVIDOR] Sala %s: Jogador %d trocou para %s." % [
				room["code"], slot + 1, mage_id])
		"set_stage":
			if not is_host or not in_lobby:
				_reject(peer_id, intent_name,
					"só o anfitrião escolhe a fase, no lobby")
				return
			var stage_index: int = _valid_stage_index(value)
			if stage_index < 0:
				_reject(peer_id, intent_name, "fase inválida")
				return
			room["stage_index"] = stage_index
			print("[SERVIDOR] Sala %s: anfitrião escolheu a fase %d." % [
				room["code"], stage_index + 1])
		"start_match":
			if not is_host or not in_lobby:
				_reject(peer_id, intent_name,
					"só o anfitrião inicia a partida, a partir do lobby")
				return
			_start_match(room)
		"next_stage":
			if not is_host or in_lobby or arena == null:
				_reject(peer_id, intent_name,
					"só o anfitrião avança de fase")
				return
			if int(arena.debug_state()["phase"]) != ForestArena.Phase.WON:
				_reject(peer_id, intent_name,
					"próxima fase só após vencer")
				return
			if int(room["stage_index"]) + 1 >= StageCatalog.count():
				_reject(peer_id, intent_name, "não há próxima fase no MVP")
				return
			var bonus: int = arena._room_pending_bonus
			room["stage_index"] = int(room["stage_index"]) + 1
			_start_match(room, bonus)
		"to_lobby":
			if not is_host or in_lobby:
				_reject(peer_id, intent_name,
					"só o anfitrião volta ao lobby da sala")
				return
			_destroy_arena(room)
			room["state"] = "lobby"
			room["turn_switch_pending"] = false
			room["last_activity_msec"] = now
			print("[SERVIDOR] Sala %s: voltou ao lobby." % room["code"])
		"move_to", "move_by", "rotate", "drop":
			if in_lobby or arena == null:
				_reject(peer_id, intent_name, "partida não iniciada")
				return
			if slot != int(room["turn"]):
				_reject(peer_id, intent_name,
					"fora de turno (vez do Jogador %d)" % (int(room["turn"]) + 1))
				return
			if intent_name == "drop":
				if arena.drop_ghost() == null:
					_reject(peer_id, intent_name, "sem peça ativa para soltar")
					return
				room["turn_switch_pending"] = true
				print("[SERVIDOR] Sala %s: Jogador %d soltou uma peça." % [
					room["code"], slot + 1])
			else:
				arena.apply_intent(INTENT_NAMES.find(intent_name), value)
		"freeze", "ability":
			if in_lobby or arena == null:
				_reject(peer_id, intent_name, "partida não iniciada")
				return
			# Habilidade é do jogador fora da vez, do próprio mago,
			# com cooldown individual (GDD §15).
			var own_mage: String = str(room["slots"][slot]["mage_id"])
			var mage_id: String = SafeConvert.as_string(
				msg.get("mage_id", own_mage), "")
			if intent_name == "freeze":
				mage_id = own_mage
			if mage_id != own_mage:
				_reject(peer_id, intent_name,
					"habilidade de outro mago (o seu é %s)" % own_mage)
				return
			if _connected_count(room) >= 2 and slot == int(room["turn"]):
				_reject(peer_id, intent_name,
					"Habilidade é do jogador fora da vez")
				return
			if not arena.cast_ability_as(slot, mage_id):
				_reject(peer_id, intent_name,
					"Habilidade indisponível (recarga/sem alvo)")
				return
			print("[SERVIDOR] Sala %s: Jogador %d usou a habilidade (%s)." % [
				room["code"], slot + 1, mage_id])
		"puzzle_action", "puzzle_rune":
			if in_lobby or arena == null:
				_reject(peer_id, intent_name, "partida não iniciada")
				return
			var result: String = arena._sim.apply_puzzle_action(msg, peer_id)
			if not result.is_empty():
				_reject(peer_id, intent_name, result)
				_broadcast_snapshot(room)
				return
		"restart":
			if in_lobby or arena == null:
				_reject(peer_id, intent_name, "partida não iniciada")
				return
			var finished: bool = int(arena.debug_state()["phase"]) \
				!= ForestArena.Phase.PLAYING
			if not finished and now < int(room["restart_ready_msec"]):
				_reject(peer_id, intent_name,
					"aguarde alguns segundos para reiniciar de novo")
				return
			room["restart_ready_msec"] = now + RESTART_COOLDOWN_MSEC
			arena.restart_match()
			room["turn"] = maxi(0, _first_connected_slot(room))
			room["turn_switch_pending"] = false
			print("[SERVIDOR] Sala %s: Jogador %d reiniciou a partida." % [
				room["code"], slot + 1])
		_:
			_reject(peer_id, intent_name, "intenção desconhecida")
			return
	# Movimento do fantasma vai no snapshot periódico de 20 Hz (banda);
	# ações discretas replicam na hora.
	if intent_name not in ["move_to", "move_by"]:
		_broadcast_snapshot(room)


func _drop_peer(peer_id: int, reason: String) -> void:
	if not _peers.has(peer_id):
		return
	var entry: Dictionary = _peers[peer_id]
	var slot: int = int(entry["slot"])
	var code: String = str(entry.get("room_code", ""))
	var peer: WebSocketPeer = entry.get("peer")
	if peer != null and peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		peer.close(1000, "adeus")
	_peers.erase(peer_id)
	if slot < 0 or not _rooms.has(code):
		print("[SERVIDOR] Peer %d desconectou (%s), sem sala." % [peer_id, reason])
		return
	var room: Dictionary = _rooms[code]
	room["slots"][slot]["connected"] = false
	room["slots"][slot]["peer_id"] = -1
	print("[SERVIDOR] Sala %s: Jogador %d (%s) desconectou (%s). Slot reservado p/ reconexão." % [
		code, slot + 1, room["slots"][slot]["name"], reason])
	if _connected_count(room) == 0:
		_close_room(room)
		return
	# Anfitrião caiu: passa ao próximo conectado (reconexão volta como
	# convidado). Vez do desconectado passa adiante.
	if int(room["host_slot"]) == slot:
		room["host_slot"] = _next_connected_slot(room, slot)
		print("[SERVIDOR] Sala %s: anfitrião agora é o Jogador %d." % [
			code, int(room["host_slot"]) + 1])
	if int(room["turn"]) == slot:
		room["turn"] = _next_connected_slot(room, slot)
		room["turn_switch_pending"] = false
		print("[SERVIDOR] Sala %s: vez transferida ao Jogador %d." % [
			code, int(room["turn"]) + 1])
	_broadcast_snapshot(room)


func _close_room(room: Dictionary) -> void:
	_rooms_completed += 1
	print("[SERVIDOR] Sala %s encerrada (todos saíram). Salas criadas: %d; concluídas: %d; snapshots enviados: %d; bytes enviados: %d; intenções recusadas: %d." % [
		room["code"], _rooms_created, _rooms_completed,
		_server_snapshots_sent, _server_bytes_out, _server_rejected])
	_destroy_arena(room)
	_rooms.erase(str(room["code"]))


func _players_snapshot(room: Dictionary) -> Array[Dictionary]:
	var arena: ForestArena = room.get("arena")
	var players: Array[Dictionary] = []
	for slot: int in MAX_PLAYERS:
		var entry: Dictionary = room["slots"][slot]
		players.append({
			"slot": slot, "occupied": bool(entry["occupied"]),
			"connected": bool(entry["connected"]),
			"name": str(entry["name"]), "mage_id": str(entry["mage_id"]),
			"host": slot == int(room["host_slot"]),
			"cooldown": snappedf(arena.ability_cooldown_for(slot), 0.1)
				if arena != null else 0.0,
		})
	return players


func _broadcast_snapshot(room: Dictionary) -> void:
	_snapshot_seq += 1
	var snapshot: Dictionary
	var arena: ForestArena = room.get("arena")
	if str(room["state"]) == "playing" and arena != null:
		# Elegibilidade por jogadores usa quem está conectado (pode
		# agir no puzzle); entrada/saída durante a partida atualiza.
		arena._sim.player_count = maxi(1, _connected_count(room))
		snapshot = arena.snapshot_state()
	else:
		snapshot = {"phase": ForestArena.Phase.PLAYING, "message": "",
			"pieces": [], "ghost": {}, "hud": {}, "puzzle": {},
			"result": {}, "events": [], "roots": []}
	snapshot["type"] = "snapshot"
	snapshot["seq"] = _snapshot_seq
	snapshot["server_time_ms"] = Time.get_ticks_msec()
	snapshot["code"] = str(room["code"])
	snapshot["room_state"] = str(room["state"])
	snapshot["stage_index"] = int(room["stage_index"])
	snapshot["host_slot"] = int(room["host_slot"])
	snapshot["turn"] = int(room["turn"])
	snapshot["players"] = _players_snapshot(room)
	var text: String = JSON.stringify(snapshot)
	var puzzle: Dictionary = SafeConvert.as_dict(snapshot.get("puzzle", {}))
	var board_key: String = "%s/%s" % [puzzle.get("instance_id", ""), puzzle.get("revision", -1)]
	var compact: Dictionary = snapshot.duplicate(true)
	(compact.get("puzzle", {}) as Dictionary).erase("board")
	var compact_text: String = JSON.stringify(compact)
	for slot: int in MAX_PLAYERS:
		var peer_id: int = int(room["slots"][slot]["peer_id"])
		if peer_id >= 0 and bool(room["slots"][slot]["connected"]):
			var same_board: bool = _peers[peer_id].get("puzzle_board_key", "") == board_key
			_send_text_to_peer(peer_id, compact_text if same_board else text)
			_peers[peer_id]["puzzle_board_key"] = board_key


func _send_to_peer(peer_id: int, msg: Dictionary) -> void:
	_send_text_to_peer(peer_id, JSON.stringify(msg))


func _send_text_to_peer(peer_id: int, text: String) -> void:
	if not _peers.has(peer_id):
		return
	var peer: WebSocketPeer = _peers[peer_id].get("peer")
	if peer != null and peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		peer.send_text(text)
		_server_bytes_out += text.to_utf8_buffer().size()
		if text.contains("\"snapshot\""):
			_server_snapshots_sent += 1


func _send_error(peer_id: int, message: String) -> void:
	_server_rejected += 1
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
		"rooms_created": _rooms_created,
		"rooms_completed": _rooms_completed, "rooms_active": _rooms.size(),
		"peers_active": _active_peer_count(),
		"rate_dropped": _server_rate_dropped,
		"timeouts": _server_timeouts,
		"rooms_expired": _server_rooms_expired,
		"join_lockouts": _server_join_lockouts}


# ----------------------------------------------------------------- cliente

## action: "create", "join" (code obrigatório) ou "quick".
func connect_client(url: String, action: String, code: String = "",
		player_name: String = "", mage_id: String = "gelo",
		stage_index: int = 0) -> void:
	mode = Mode.CLIENT
	Engine.max_fps = 60
	last_error = ""
	_pending_action = action
	_pending_code = code.strip_edges().to_upper()
	_pending_name = player_name
	_pending_mage_id = mage_id if mage_id in MAGE_IDS else "gelo"
	_pending_stage_index = clampi(stage_index, 0, StageCatalog.count() - 1)
	my_mage_id = _pending_mage_id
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
	room_state = ""
	host_slot = -1
	last_snapshot = {}
	_outgoing_queue.clear()


func is_host() -> bool:
	return my_slot >= 0 and my_slot == host_slot


func send_intent(intent: int, value: float) -> void:
	if intent < 0 or intent >= INTENT_NAMES.size():
		return
	_intent_seq += 1
	_send_client_text(JSON.stringify({"type": "intent",
		"intent": INTENT_NAMES[intent], "value": value, "seq": _intent_seq}))


## Intenção genérica de habilidade com o id do mago (GDD §14.3/§15).
func send_ability(mage_id: String) -> void:
	_intent_seq += 1
	_send_client_text(JSON.stringify({"type": "intent",
		"intent": "ability", "mage_id": mage_id, "value": 0.0,
		"seq": _intent_seq}))


## Toque numa runa do puzzle coletivo (servidor valida o progresso).
func send_puzzle_rune(rune_id: String) -> void:
	send_puzzle_action(SafeConvert.as_dict(last_snapshot.get("puzzle", {})), "press", {"rune": rune_id})


func send_puzzle_action(puzzle: Dictionary, action: String, payload: Dictionary) -> void:
	_intent_seq += 1
	_send_client_text(JSON.stringify({"type": "intent", "intent": "puzzle_action",
		"version": PuzzleRun.PROTOCOL_VERSION, "instance_id": puzzle.get("instance_id", ""),
		"revision": puzzle.get("revision", -1), "action_id": _intent_seq,
		"action": action, "payload": payload}))


## Troca de mago no lobby da sala.
func send_set_mage(mage_id: String) -> void:
	my_mage_id = mage_id
	_intent_seq += 1
	_send_client_text(JSON.stringify({"type": "intent",
		"intent": "set_mage", "mage_id": mage_id, "value": 0.0,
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
			var hello: Dictionary = {"name": _pending_name,
				"mage_id": _pending_mage_id,
				"stage_index": _pending_stage_index}
			match _pending_action:
				"create":
					hello["type"] = "create_room"
					_set_status("Conectado. Criando sala…")
				"quick":
					hello["type"] = "join_quick"
					_set_status("Conectado. Procurando sala aberta…")
				_:
					hello["type"] = "join_room"
					hello["code"] = _pending_code
					_set_status("Conectado. Entrando na sala %s…" % _pending_code)
			_send_client_text(JSON.stringify(hello))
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
	var parsed: Variant = SafeConvert.parse_json(packet.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var msg: Dictionary = parsed
	# Servidor também é dado externo p/ o cliente: tipo errado cai no
	# padrão seguro, nunca SCRIPT ERROR (P1-1).
	match SafeConvert.as_string(msg.get("type", ""), ""):
		"welcome":
			my_slot = SafeConvert.as_int(msg.get("slot", -1), -1)
			room_code = SafeConvert.as_string(msg.get("code", ""), "")
			room_state = SafeConvert.as_string(msg.get("room_state", "lobby"), "lobby")
			host_slot = SafeConvert.as_int(msg.get("host_slot", -1), -1)
			my_name = SafeConvert.as_string(msg.get("name", my_name), my_name)
			my_mage_id = SafeConvert.as_string(msg.get("mage_id", my_mage_id), my_mage_id)
			_set_status("Sala %s · você é o Jogador %d (%s)%s" % [
				room_code, my_slot + 1, my_name,
				" (reconectado)" if SafeConvert.as_bool(msg.get("reconnected", false), false) else ""])
			room_ready.emit()
		"snapshot":
			var now: int = Time.get_ticks_msec()
			if _first_snapshot_msec == 0:
				_first_snapshot_msec = now
			_last_snapshot_msec = now
			_snapshots_received += 1
			_snapshot_bytes += packet.size()
			var puzzle: Dictionary = SafeConvert.as_dict(msg.get("puzzle", {}))
			var previous: Dictionary = SafeConvert.as_dict(last_snapshot.get("puzzle", {}))
			if not puzzle.has("board") and puzzle.get("instance_id", "") == previous.get("instance_id", "") and puzzle.get("revision", -1) == previous.get("revision", -2):
				puzzle["board"] = SafeConvert.as_dict(previous.get("board", {}))
			msg["puzzle"] = puzzle
			last_snapshot = msg
			room_state = SafeConvert.as_string(msg.get("room_state", room_state), room_state)
			host_slot = SafeConvert.as_int(msg.get("host_slot", host_slot), host_slot)
			snapshot_received.emit(msg)
		"pong":
			var rtt: float = float(Time.get_ticks_msec()
				- SafeConvert.as_int(msg.get("t", 0), 0))
			if rtt >= 0.0 and _rtt_samples_ms.size() < 20000:
				_rtt_samples_ms.append(rtt)
		"rejected":
			_rejected_received += 1
			intent_rejected.emit(SafeConvert.as_string(msg.get("intent", ""), ""),
				SafeConvert.as_string(msg.get("reason", ""), ""))
		"error":
			_fail_client(SafeConvert.as_string(
				msg.get("message", "Erro do servidor."), "Erro do servidor."))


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
