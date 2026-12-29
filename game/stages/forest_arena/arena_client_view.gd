class_name ArenaClientView
extends Node2D
## Apresentação do cliente (extraída da ForestArena no P1-3): réplicas
## interpoladas das peças, um mago por jogador ocupado, reprodução dos
## eventos autoritativos e linhas das raízes a partir do snapshot.
## Não decide estado: a arena aplica o snapshot na simulação-espelho e
## delega aqui só o desenho. Réplicas/magos são filhos deste nó
## (origem, mesmas coordenadas lógicas de sempre).

var replicas: Dictionary = {}  # id -> PieceReplica

var _sim: ArenaSimulation
var _effects: ArenaEffects
var _roots_lines: Array[Line2D] = []
var _solo_mage: MageActor
var _mage_actors: Dictionary = {}  # slot -> MageActor
var _mage_labels: Dictionary = {}  # slot -> Label
var _mage_actors_key: String = ""
var _last_event_seq_seen: int = -1  # eventos já reproduzidos


func setup(sim: ArenaSimulation, effects: ArenaEffects,
		roots_lines: Array[Line2D], solo_mage: MageActor) -> void:
	_sim = sim
	_effects = effects
	_roots_lines = roots_lines
	_solo_mage = solo_mage


func invalidate_mage_actors() -> void:
	_mage_actors_key = ""


## CLIENT: um sprite v4 por jogador ocupado (até 4, 1 draw call cada),


## com nome/mago/vez embaixo. Reconstrói só quando a sala muda.


func sync_mage_actors(snapshot: Dictionary) -> void:
	var players: Array[Dictionary] = SafeConvert.as_dict_array(
		snapshot.get("players", []))
	var turn: int = SafeConvert.as_int(snapshot.get("turn", -1), -1)
	var key_parts: Array[String] = [str(_sim.stage_index)]
	for player: Dictionary in players:
		key_parts.append("%d:%s:%s:%s" % [
			SafeConvert.as_int(player.get("slot", -1), -1),
			SafeConvert.as_string(player.get("mage_id", ""), ""),
			SafeConvert.as_string(player.get("name", ""), ""),
			str(SafeConvert.as_bool(player.get("connected", false), false))])
	var key: String = "|".join(key_parts)
	if _solo_mage != null:
		_solo_mage.visible = false
	if key != _mage_actors_key:
		_mage_actors_key = key
		for slot: int in _mage_actors.keys():
			(_mage_actors[slot] as Node).queue_free()
			(_mage_labels[slot] as Node).queue_free()
		_mage_actors.clear()
		_mage_labels.clear()
		var offsets: Array[float] = [-452.0, -322.0, 322.0, 452.0]
		for player: Dictionary in players:
			if not SafeConvert.as_bool(player.get("occupied", false), false):
				continue
			var slot: int = SafeConvert.as_int(player.get("slot", 0), 0)
			if slot < 0 or slot >= offsets.size():
				continue
			var def: MageDefinition = MageCatalog.get_mage(
				SafeConvert.as_string(player.get("mage_id", "gelo"), "gelo"))
			var actor := MageActor.new()
			actor.setup(def)
			actor.position = Vector2(_sim.center_x + offsets[slot],
				_sim.base_top_y + 18.0)
			var facing: float = -1.0 if slot >= 2 else 1.0
			actor.scale = Vector2(0.66 * facing, 0.66)
			actor.modulate = Color(1, 1, 1, 1) \
				if SafeConvert.as_bool(player.get("connected", false), false) \
				else Color(0.55, 0.55, 0.6, 0.55)
			actor.z_index = 5
			add_child(actor)
			_mage_actors[slot] = actor
			var label := Label.new()
			label.text = "J%d %s %s" % [slot + 1, def.ability_icon,
				SafeConvert.as_string(player.get("name", ""), "")]
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.position = Vector2(_sim.center_x + offsets[slot] - 80.0,
				_sim.base_top_y - 196.0)
			label.size = Vector2(160, 26)
			label.add_theme_font_size_override("font_size", 17)
			label.add_theme_color_override("font_color",
				Color(1.0, 0.97, 0.88))
			label.add_theme_color_override("font_shadow_color",
				Color(0, 0, 0, 0.85))
			label.add_theme_constant_override("shadow_offset_x", 1)
			label.add_theme_constant_override("shadow_offset_y", 1)
			label.z_index = 6
			add_child(label)
			_mage_labels[slot] = label
	for slot: int in _mage_labels.keys():
		var label: Label = _mage_labels[slot]
		var base_text: String = label.text.trim_suffix(" ▼ VEZ")
		var wanted: String = base_text + (" ▼ VEZ" if slot == turn else "")
		if label.text != wanted:
			label.text = wanted
		var color: Color = Color(1.0, 0.85, 0.35) if slot == turn \
			else Color(1.0, 0.97, 0.88)
		if label.get_theme_color("font_color") != color:
			label.add_theme_color_override("font_color", color)


## CLIENT: reproduz eventos autoritativos novos (magia/puzzle/resultado)


## uma única vez, por número de sequência do servidor.


func play_events(snapshot: Dictionary) -> void:
	var events: Array[Dictionary] = SafeConvert.as_dict_array(
		snapshot.get("events", []))
	if _last_event_seq_seen < 0:
		# Primeiro snapshot (entrou/reconectou): não repetir o passado.
		for event: Dictionary in events:
			_last_event_seq_seen = maxi(_last_event_seq_seen,
				SafeConvert.as_int(event.get("seq", 0), 0))
		if _last_event_seq_seen < 0:
			_last_event_seq_seen = 0
		return
	for event: Dictionary in events:
		var seq: int = SafeConvert.as_int(event.get("seq", 0), 0)
		if seq <= _last_event_seq_seen:
			continue
		_last_event_seq_seen = seq
		var kind: String = SafeConvert.as_string(event.get("kind", ""), "")
		var slot: int = SafeConvert.as_int(event.get("slot", -1), -1)
		match kind:
			"cast":
				var def: MageDefinition = MageCatalog.get_mage(
					SafeConvert.as_string(event.get("mage_id", "gelo"), "gelo"))
				var target := Vector2(
					SafeConvert.as_float(event.get("x", 640.0), 640.0),
					SafeConvert.as_float(event.get("y", 300.0), 300.0))
				_effects.cast_from = target + Vector2(-260, 190)
				if _mage_actors.has(slot):
					var actor: MageActor = _mage_actors[slot]
					actor.play_cast()
					_effects.cast_from = actor.staff_tip()
				_effects.play_cast(def.color, target,
					SafeConvert.as_string(event.get("mage_id", ""), "") == "fogo")
				AudioDirector.play_sfx("magic_" + str(def.id))
				_effects.queue_redraw()
			"drop":
				AudioDirector.play_sfx("drop", 0.7)
			"puzzle_ok":
				AudioDirector.play_sfx("puzzle_ok", 0.7)
			"puzzle_wrong":
				AudioDirector.play_sfx("puzzle_erro", 0.7)
			"puzzle_solved":
				AudioDirector.play_sfx("puzzle_ok")
			"won":
				AudioDirector.play_sfx("vitoria")
			"lost":
				AudioDirector.play_sfx("derrota")


## CLIENT: cria/atualiza/remove réplicas interpoladas das peças.


func sync_replicas(snapshot: Dictionary) -> void:
	var seen: Dictionary = {}
	for entry: Dictionary in SafeConvert.as_dict_array(
			snapshot.get("pieces", [])):
		var shape_id: String = SafeConvert.as_string(entry.get("shape", ""), "")
		var material_id: String = SafeConvert.as_string(
			entry.get("material", ""), "")
		if not _sim.definitions.has(shape_id) or not _sim.materials.has(material_id):
			continue
		var piece_id: int = SafeConvert.as_int(entry.get("id", -1), -1)
		seen[piece_id] = true
		var pos := Vector2(SafeConvert.as_float(entry.get("x", 0.0), 0.0),
			SafeConvert.as_float(entry.get("y", 0.0), 0.0))
		var rot: float = SafeConvert.as_float(entry.get("rot", 0.0), 0.0)
		var frozen: bool = SafeConvert.as_bool(entry.get("frozen", false), false)
		var slippery: bool = SafeConvert.as_bool(
			entry.get("slippery", false), false)
		var rooted: bool = SafeConvert.as_bool(entry.get("rooted", false), false)
		if replicas.has(piece_id):
			(replicas[piece_id] as PieceReplica).set_target(
				pos, rot, frozen, slippery, rooted)
		else:
			var replica := PieceReplica.new()
			replica.setup(piece_id, _sim.definitions[shape_id],
				_sim.materials[material_id], pos, rot)
			replica.set_target(pos, rot, frozen, slippery, rooted)
			add_child(replica)
			replicas[piece_id] = replica
	for piece_id: int in replicas.keys():
		if not seen.has(piece_id):
			(replicas[piece_id] as PieceReplica).queue_free()
			replicas.erase(piece_id)


func sync_roots_lines(snapshot: Dictionary) -> void:
	var pairs: Array = SafeConvert.as_array(snapshot.get("roots", []))
	for i: int in _roots_lines.size():
		var line: Line2D = _roots_lines[i]
		if i >= pairs.size():
			line.visible = false
			continue
		var pair: Array = SafeConvert.as_array(pairs[i])
		if pair.size() < 2:
			line.visible = false
			continue
		var a_id: int = SafeConvert.as_int(pair[0], -1)
		var b_id: int = SafeConvert.as_int(pair[1], -1)
		if not replicas.has(a_id) or not replicas.has(b_id):
			line.visible = false
			continue
		var a: Vector2 = (replicas[a_id] as PieceReplica).position
		var b: Vector2 = (replicas[b_id] as PieceReplica).position
		line.points = PackedVector2Array([a, (a + b) * 0.5
			+ Vector2(0, 22), b])
		line.visible = true


## CLIENT (teste): posições atuais das réplicas interpoladas por id.


func replica_positions() -> Dictionary:
	var result: Dictionary = {}
	for piece_id: int in replicas.keys():
		var replica: PieceReplica = replicas[piece_id]
		result[str(piece_id)] = [replica.position.x, replica.position.y,
			rad_to_deg(replica.rotation)]
	return result
