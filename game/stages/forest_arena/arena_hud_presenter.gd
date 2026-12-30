class_name ArenaHudPresenter
extends RefCounted
## Estado do HUD da arena (extraído da ForestArena no P1-3): monta o
## dicionário que o Hud consome no solo/servidor, adapta o snapshot no
## cliente (minha habilidade/cooldown, vez, status da sala) e espelha
## as regras de vez só para exibição/input local — quem valida de
## verdade é o servidor. Não altera simulação nem rede.

var _sim: ArenaSimulation
var _hud: Hud


func setup(sim: ArenaSimulation, hud: Hud) -> void:
	_sim = sim
	_hud = hud


func can_control(net_state: Dictionary) -> bool:
	return NetSession.current.is_connected and not net_state.is_empty() \
		and SafeConvert.as_int(net_state.get("turn", -1), -1) \
			== NetSession.current.my_slot


func players_connected(net_state: Dictionary) -> int:
	var count: int = 0
	for player: Dictionary in SafeConvert.as_dict_array(
			net_state.get("players", [])):
		if SafeConvert.as_bool(player.get("connected", false), false):
			count += 1
	return count


func can_freeze(net_state: Dictionary) -> bool:
	if not NetSession.current.is_connected or net_state.is_empty():
		return false
	if _sim.phase != ArenaSimulation.Phase.PLAYING:
		return false
	var mine: Dictionary = my_player_entry(net_state)
	if SafeConvert.as_float(mine.get("cooldown", 0.0), 0.0) > 0.0:
		return false
	return not can_control(net_state) or players_connected(net_state) < 2


func my_player_entry(net_state: Dictionary) -> Dictionary:
	for player: Dictionary in SafeConvert.as_dict_array(
			net_state.get("players", [])):
		if SafeConvert.as_int(player.get("slot", -1), -1) \
				== NetSession.current.my_slot:
			return player
	return {}


func _wind_text() -> String:
	if _sim.stage.wind_max_accel <= 0.0:
		return ""
	var accel: float = _sim.wind_accel_at(_sim.elapsed)
	if absf(accel) < 8.0:
		return " · vento calmo"
	var arrows: String = "→→" if accel > 34.0 else "→"
	if accel < 0.0:
		arrows = "←←" if accel < -34.0 else "←"
	return " · vento " + arrows


func hud_state(message: String, result: Dictionary) -> Dictionary:
	var next_text: String = "—"
	var following_text: String = "—"
	if _sim.has_ghost:
		next_text = "%s de %s" % [_sim.ghost_def.display_name, _sim.ghost_material.display_name.to_lower()]
	if _sim.queue_index < _sim.stage.piece_queue.size():
		var parts: PackedStringArray = _sim.stage.piece_queue[_sim.queue_index].split(":")
		following_text = "%s de %s" % [
			(_sim.definitions[parts[0]] as PieceDefinition).display_name,
			(_sim.materials[parts[1]] as MaterialDefinition).display_name.to_lower()]
	# Visão do futuro (MP09): peças reveladas além da "A seguir",
	# lidas da janela da simulação; vazio sem recompensa ativa.
	var reveal_names: Array[String] = []
	for entry: String in _sim.revealed_queue_entries():
		var parts: PackedStringArray = entry.split(":")
		reveal_names.append("%s de %s" % [
			(_sim.definitions[parts[0]] as PieceDefinition).display_name,
			(_sim.materials[parts[1]] as MaterialDefinition).display_name.to_lower()])
	var reveal_text: String = "✦ Depois: " + " · ".join(reveal_names) \
		if not reveal_names.is_empty() else ""
	var ratio: float = _sim.height_ratio()
	return {
		"next_piece": next_text,
		"following_piece": following_text,
		"reveal_text": reveal_text,
		"pieces_left": _sim.stage.piece_queue.size() - _sim.queue_index + (1 if _sim.has_ghost else 0),
		"lost": _sim.lost_count,
		"lost_limit": _sim.stage.lost_piece_limit,
		"objective": "Alcance a runa · altura %d%%%s" % [
			int(ratio * 100.0), _wind_text()],
		"stability_text": "Estável %.1f / %.1f s" % [
			_sim.stable_timer, _sim.stage.stability_seconds],
		"height_ratio": ratio,
		"stability_ratio": clampf(_sim.stable_timer / _sim.stage.stability_seconds, 0.0, 1.0),
		"message": message,
		"ability_icon": _sim.mage_def.ability_icon,
		"ability_name": _sim.mage_def.ability_name,
		"ability_color": _sim.mage_def.color,
		"ability_cooldown": _sim.ability_cooldown,
		"can_ability": _sim.can_cast_ability(),
		"freeze_cooldown": _sim.ability_cooldown,
		"can_freeze": _sim.can_cast_ability(),
		"show_puzzle": not _sim.stage.during_puzzle_path.is_empty(),
		"puzzle_available": _sim.puzzle_available() if _sim.mode == ArenaSimulation.Mode.SOLO \
			else bool(_sim.net_puzzle.get("active", false)),
		"puzzle_done": _sim.puzzle_done,
		"net_puzzle": {},
		"result": result if _sim.mode == ArenaSimulation.Mode.SOLO else {},
		"can_control": true,
		"net_status": "",
	}


func push(net_state: Dictionary, message: String, local_message: String,
		local_message_until_msec: int, result: Dictionary) -> void:
	if _hud == null:
		return
	if _sim.mode == ArenaSimulation.Mode.CLIENT:
		if net_state.is_empty():
			_hud.update_state({"next_piece": "—", "pieces_left": 0, "lost": 0,
				"lost_limit": _sim.stage.lost_piece_limit,
				"objective": "Conectando à sala…", "stability_ratio": 0.0,
				"message": "", "ability_cooldown": 0.0, "can_ability": false,
				"can_control": false, "net_status": NetSession.current.status_text})
			return
		var state: Dictionary = SafeConvert.as_dict(
			net_state.get("hud", {})).duplicate()
		state["can_control"] = can_control(net_state)
		# Habilidade é a do MEU mago, com meu cooldown individual.
		state["ability_icon"] = _sim.mage_def.ability_icon
		state["ability_name"] = _sim.mage_def.ability_name
		state["ability_color"] = _sim.mage_def.color
		state["ability_cooldown"] = _sim.ability_cooldown
		state["can_ability"] = can_freeze(net_state)
		state["can_freeze"] = state["can_ability"]
		var puzzle: Dictionary = SafeConvert.as_dict(net_state.get("puzzle", {}))
		state["net_puzzle"] = puzzle
		state["puzzle_available"] = SafeConvert.as_bool(
			puzzle.get("active", false), false)
		state["puzzle_done"] = SafeConvert.as_bool(puzzle.get("done", false), false)
		state["show_puzzle"] = true
		state["result"] = SafeConvert.as_dict(net_state.get("result", {}))
		state["message"] = local_message \
			if Time.get_ticks_msec() < local_message_until_msec else message
		state["net_status"] = net_status_text(net_state)
		_hud.update_state(state)
		return
	_hud.update_state(hud_state(message, result))


func net_status_text(net_state: Dictionary) -> String:
	if not NetSession.current.is_connected:
		return "● Desconectado — volte ao menu e entre de novo com o código %s e o mesmo nome" \
			% NetSession.current.room_code
	var turn: int = SafeConvert.as_int(net_state.get("turn", 0), 0)
	var connected: int = players_connected(net_state)
	var rtt: float = NetSession.current.rtt_last_ms()
	var rtt_text: String = " · RTT %.0f ms" % rtt if rtt >= 0.0 else ""
	var player_bits: Array[String] = []
	for player: Dictionary in SafeConvert.as_dict_array(
			net_state.get("players", [])):
		if not SafeConvert.as_bool(player.get("occupied", false), false):
			continue
		var def: MageDefinition = MageCatalog.get_mage(
			SafeConvert.as_string(player.get("mage_id", "gelo"), "gelo"))
		player_bits.append("%sJ%d %s %s%s" % [
			"▼" if SafeConvert.as_int(player.get("slot", -1), -1) == turn else "",
			SafeConvert.as_int(player.get("slot", 0), 0) + 1,
			SafeConvert.as_string(player.get("name", ""), ""), def.ability_icon,
			"" if SafeConvert.as_bool(player.get("connected", false), false) else " (caiu)"])
	return "Sala %s · Fase %d · Você J%d · Vez J%d%s · ●%d/4%s\n%s" % [
		NetSession.current.room_code, _sim.stage_index + 1,
		NetSession.current.my_slot + 1, turn + 1,
		" (sua vez!)" if turn == NetSession.current.my_slot else "",
		connected, rtt_text, " · ".join(player_bits)]
