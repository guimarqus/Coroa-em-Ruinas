class_name ForestArena
extends Node2D
## Protótipo da Fase 1: uma arena, Mago do Gelo, madeira/pedra, altura + estabilidade.
## Entrada (teclado/mouse/toque/HUD) só produz intenções; esta simulação decide o estado.
## Na Fase 2 o servidor autoritativo receberá as mesmas intenções (sem rede aqui).

enum Intent { MOVE_TO, MOVE_BY, ROTATE, DROP, FREEZE, RESTART }
enum Phase { PLAYING, WON, LOST }

const PIECE_SCENE_PATH: String = "res://entities/pieces/piece.gd"
const DATA_DIR: String = "res://entities/pieces/data/"
const ROTATE_STEP: float = PI / 12.0
const KEY_MOVE_SPEED: float = 340.0

var rules: ArenaRules = preload("res://stages/forest_arena/regras_arena.tres")
var freeze_ability: FreezeAbilityDefinition = preload(
	"res://entities/characters/ice_mage/congelar.tres")

var _definitions: Dictionary = {}
var _materials: Dictionary = {}
var _background: ForestBackground
var _mage: IceMage
var _hud: Hud
var _pieces_root: Node2D

var _phase: Phase = Phase.PLAYING
var _queue_index: int = 0
var _pieces: Array[Piece] = []
var _lost_count: int = 0
var _ghost_def: PieceDefinition
var _ghost_material: MaterialDefinition
var _ghost_pos: Vector2 = Vector2.ZERO
var _ghost_rotation: float = 0.0
var _has_ghost: bool = false
var _pending_spawn_timer: float = -1.0
var _last_dropped: Piece
var _stable_timer: float = 0.0
var _settled_timer: float = 0.0
var _freeze_cooldown: float = 0.0
var _frozen_piece: Piece
var _freeze_timer: float = 0.0
var _message: String = ""
var _cast_beam_timer: float = 0.0
var _cast_target: Vector2 = Vector2.ZERO
var _impacts: Array[Dictionary] = []
var _time: float = 0.0
var _center_x: float = 640.0
var _base_top_y: float = 640.0


func _ready() -> void:
	var view: Vector2 = get_viewport_rect().size
	_center_x = view.x * 0.5
	_base_top_y = view.y - 80.0
	_load_catalog()
	_background = ForestBackground.new()
	_background.view_size = view
	_background.z_index = -10
	add_child(_background)
	_build_base()
	_mage = IceMage.new()
	_mage.position = Vector2(_center_x - rules.base_width * 0.5 - 72.0, _base_top_y + 8.0)
	_mage.z_index = 5
	add_child(_mage)
	_pieces_root = Node2D.new()
	add_child(_pieces_root)
	_hud = Hud.new()
	_hud.intent_requested.connect(apply_intent)
	add_child(_hud)
	restart_match()
	print("[Coroa em Ruínas] Protótipo Fase 1 carregado. Peças na fila: ", rules.piece_queue.size())


func _load_catalog() -> void:
	for shape_id: String in ["tabua", "tabua_longa", "bloco", "pilar", "triangulo", "ele"]:
		_definitions[shape_id] = load(DATA_DIR + shape_id + ".tres")
	for material_id: String in ["madeira", "pedra"]:
		_materials[material_id] = load(DATA_DIR + material_id + ".tres")


func _build_base() -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(_center_x, _base_top_y + 22.0)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(rules.base_width, 44.0)
	shape.shape = rect
	body.add_child(shape)
	var phys := PhysicsMaterial.new()
	phys.friction = 1.0
	body.physics_material_override = phys
	add_child(body)


func goal_y() -> float:
	return _base_top_y - rules.goal_height


func restart_match() -> void:
	for piece: Piece in _pieces:
		if is_instance_valid(piece):
			piece.queue_free()
	_pieces.clear()
	_phase = Phase.PLAYING
	_queue_index = 0
	_lost_count = 0
	_stable_timer = 0.0
	_settled_timer = 0.0
	_freeze_cooldown = 0.0
	_frozen_piece = null
	_freeze_timer = 0.0
	_last_dropped = null
	_pending_spawn_timer = -1.0
	_message = ""
	_spawn_ghost()
	_push_hud()


func apply_intent(intent: int, value: float) -> void:
	match intent:
		Intent.MOVE_TO:
			if _has_ghost and _phase == Phase.PLAYING:
				_ghost_pos.x = clampf(value, _center_x - 330.0, _center_x + 330.0)
		Intent.MOVE_BY:
			apply_intent(Intent.MOVE_TO, _ghost_pos.x + value)
		Intent.ROTATE:
			if _has_ghost and _phase == Phase.PLAYING:
				_ghost_rotation = wrapf(_ghost_rotation + ROTATE_STEP * signf(value), -PI, PI)
		Intent.DROP:
			drop_ghost()
		Intent.FREEZE:
			cast_freeze()
		Intent.RESTART:
			restart_match()
	queue_redraw()
	_push_hud()


func drop_ghost() -> Piece:
	if not _has_ghost or _phase != Phase.PLAYING:
		return null
	var piece := Piece.new()
	piece.setup(_ghost_def, _ghost_material)
	piece.position = _ghost_pos
	piece.rotation = _ghost_rotation
	_pieces_root.add_child(piece)
	_pieces.append(piece)
	_last_dropped = piece
	piece.first_contact.connect(_on_piece_first_contact)
	piece.impacted.connect(_on_piece_impacted)
	_has_ghost = false
	_pending_spawn_timer = 3.0
	_push_hud()
	return piece


func cast_freeze() -> bool:
	if _phase != Phase.PLAYING or _freeze_cooldown > 0.0:
		return false
	var target: Piece = _highest_piece()
	if target == null or target.is_frozen:
		return false
	target.apply_freeze(freeze_ability)
	_frozen_piece = target
	_freeze_timer = freeze_ability.duration_seconds
	_freeze_cooldown = freeze_ability.cooldown_seconds
	_cast_target = target.global_position
	_cast_beam_timer = 0.6
	_mage.play_cast()
	_push_hud()
	return true


func _highest_piece() -> Piece:
	var best: Piece = null
	var best_top: float = INF
	for piece: Piece in _pieces:
		if not is_instance_valid(piece) or piece.is_lost:
			continue
		var top: float = piece.top_y()
		if top < best_top:
			best_top = top
			best = piece
	return best


func _spawn_ghost() -> void:
	if _queue_index >= rules.piece_queue.size():
		_has_ghost = false
		return
	var parts: PackedStringArray = rules.piece_queue[_queue_index].split(":")
	_ghost_def = _definitions[parts[0]]
	_ghost_material = _materials[parts[1]]
	_queue_index += 1
	_ghost_pos = Vector2(_center_x, rules.spawn_height)
	_ghost_rotation = 0.0
	_has_ghost = true


func _on_piece_first_contact(piece: Piece) -> void:
	if piece == _last_dropped and _pending_spawn_timer > 0.4:
		_pending_spawn_timer = 0.4


func _on_piece_impacted(piece: Piece, strength: float) -> void:
	_impacts.append({"pos": piece.global_position, "age": 0.0, "strength": strength})


func _process(delta: float) -> void:
	_time += delta
	_background.parallax_offset = clampf((_center_x - _ghost_pos.x) * 0.04, -14.0, 14.0)
	_cast_beam_timer = maxf(0.0, _cast_beam_timer - delta)
	for impact: Dictionary in _impacts:
		impact["age"] = float(impact["age"]) + delta
	_impacts = _impacts.filter(func(i: Dictionary) -> bool: return float(i["age"]) < 0.45)
	if _phase == Phase.PLAYING:
		var move: float = Input.get_axis("ui_left", "ui_right")
		if move != 0.0 and _has_ghost:
			apply_intent(Intent.MOVE_BY, move * KEY_MOVE_SPEED * delta)
		_update_timers(delta)
	queue_redraw()
	_push_hud()


func _update_timers(delta: float) -> void:
	_freeze_cooldown = maxf(0.0, _freeze_cooldown - delta)
	if _frozen_piece != null:
		_freeze_timer -= delta
		if _freeze_timer <= 0.0 or not is_instance_valid(_frozen_piece) or _frozen_piece.is_lost:
			if is_instance_valid(_frozen_piece) and _frozen_piece.is_frozen:
				_frozen_piece.release_freeze(freeze_ability)
			_frozen_piece = null
	if _pending_spawn_timer > 0.0:
		_pending_spawn_timer -= delta
		if _pending_spawn_timer <= 0.0:
			_pending_spawn_timer = -1.0
			_spawn_ghost()


func _physics_process(delta: float) -> void:
	if _phase != Phase.PLAYING:
		return
	_check_lost_pieces()
	if _phase != Phase.PLAYING:
		return
	var highest: Piece = _highest_piece()
	var max_speed: float = 0.0
	var max_angular: float = 0.0
	for piece: Piece in _pieces:
		if not is_instance_valid(piece) or piece.is_lost or piece.is_frozen:
			continue
		max_speed = maxf(max_speed, piece.linear_velocity.length())
		max_angular = maxf(max_angular, absf(piece.angular_velocity))
	var is_stable: bool = max_speed < rules.stable_linear_speed \
		and max_angular < rules.stable_angular_speed
	var reached: bool = highest != null and highest.top_y() <= goal_y()
	if reached and is_stable:
		_stable_timer += delta
		if _stable_timer >= rules.stability_seconds:
			_finish(true, "A runa brilha! Estrutura estável por 3 s.\nVocê venceu o protótipo! ↻ para jogar de novo.")
			return
	else:
		_stable_timer = 0.0
	# Derrota: fila esgotada e estrutura assentada abaixo da linha.
	if not _has_ghost and _pending_spawn_timer < 0.0 \
			and _queue_index >= rules.piece_queue.size() and is_stable and _pieces.size() > 0:
		_settled_timer += delta
		if _settled_timer >= 1.0:
			_finish(false, "As peças acabaram abaixo da runa.\n↻ Reinicie e tente outra estrutura!")
	else:
		_settled_timer = 0.0


func _check_lost_pieces() -> void:
	var view_h: float = get_viewport_rect().size.y
	for piece: Piece in _pieces.duplicate():
		if not is_instance_valid(piece) or piece.is_lost:
			continue
		if piece.global_position.y > view_h + 90.0 \
				or absf(piece.global_position.x - _center_x) > 720.0:
			piece.is_lost = true
			_lost_count += 1
			_pieces.erase(piece)
			piece.queue_free()
			if _lost_count >= rules.lost_piece_limit:
				_finish(false, "Quatro peças caíram da arena!\n↻ Reinicie e construa com mais cuidado.")
				return


func _finish(won: bool, message: String) -> void:
	_phase = Phase.WON if won else Phase.LOST
	_message = message
	_has_ghost = false
	_push_hud()
	print("[Coroa em Ruínas] Partida encerrada: ", "VITÓRIA" if won else "DERROTA")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: InputEventKey = event
		match key.keycode:
			KEY_Q:
				apply_intent(Intent.ROTATE, -1.0)
			KEY_E:
				apply_intent(Intent.ROTATE, 1.0)
			KEY_SPACE, KEY_ENTER:
				apply_intent(Intent.DROP, 0.0)
			KEY_F:
				apply_intent(Intent.FREEZE, 0.0)
			KEY_R:
				apply_intent(Intent.RESTART, 0.0)
	elif event is InputEventMouseMotion:
		apply_intent(Intent.MOVE_TO, (event as InputEventMouseMotion).position.x)
	elif event is InputEventMouseButton and event.pressed:
		var button: InputEventMouseButton = event
		if button.button_index == MOUSE_BUTTON_LEFT:
			apply_intent(Intent.MOVE_TO, button.position.x)
			apply_intent(Intent.DROP, 0.0)
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			apply_intent(Intent.ROTATE, 1.0)
	elif event is InputEventScreenDrag:
		apply_intent(Intent.MOVE_TO, (event as InputEventScreenDrag).position.x)


func _push_hud() -> void:
	if _hud == null:
		return
	var next_text: String = "—"
	if _has_ghost:
		next_text = "%s de %s" % [_ghost_def.display_name, _ghost_material.display_name.to_lower()]
	elif _queue_index < rules.piece_queue.size():
		var parts: PackedStringArray = rules.piece_queue[_queue_index].split(":")
		next_text = "%s de %s" % [
			(_definitions[parts[0]] as PieceDefinition).display_name,
			(_materials[parts[1]] as MaterialDefinition).display_name.to_lower()]
	var highest: Piece = _highest_piece()
	var height_ratio: float = 0.0
	if highest != null:
		height_ratio = clampf((_base_top_y - highest.top_y()) / rules.goal_height, 0.0, 1.0)
	_hud.update_state({
		"next_piece": next_text,
		"pieces_left": rules.piece_queue.size() - _queue_index + (1 if _has_ghost else 0),
		"lost": _lost_count,
		"lost_limit": rules.lost_piece_limit,
		"objective": "Alcance a runa · estável 3 s · altura %d%%" % int(height_ratio * 100.0),
		"stability_ratio": clampf(_stable_timer / rules.stability_seconds, 0.0, 1.0),
		"message": _message,
		"freeze_cooldown": _freeze_cooldown,
		"can_freeze": _phase == Phase.PLAYING and _highest_piece() != null,
	})


# --- API de teste (harness headless e screenshot usam as mesmas intenções) ---

func debug_state() -> Dictionary:
	return {
		"phase": int(_phase), "pieces": _pieces.size(), "lost": _lost_count,
		"has_ghost": _has_ghost, "queue_index": _queue_index,
		"freeze_cooldown": _freeze_cooldown, "stable_timer": _stable_timer,
		"goal_y": goal_y(), "base_top_y": _base_top_y, "center_x": _center_x,
	}


func force_spawn_next() -> void:
	_pending_spawn_timer = -1.0
	if not _has_ghost and _phase == Phase.PLAYING:
		_spawn_ghost()
		_push_hud()


func set_goal_height_for_test(height: float) -> void:
	rules = rules.duplicate() as ArenaRules
	rules.goal_height = height


func set_lost_limit_for_test(limit: int) -> void:
	rules = rules.duplicate() as ArenaRules
	rules.lost_piece_limit = limit


func _draw() -> void:
	_draw_base()
	_draw_goal()
	if _has_ghost and _phase == Phase.PLAYING:
		_draw_ghost()
	if _cast_beam_timer > 0.0:
		var alpha: float = clampf(_cast_beam_timer / 0.6, 0.0, 1.0)
		draw_line(_mage.staff_tip(), _cast_target, Color(0.62, 0.91, 1.0, alpha), 5.0, true)
		draw_circle(_cast_target, 26.0 * alpha + 8.0, Color(0.62, 0.91, 1.0, alpha * 0.5))
	for impact: Dictionary in _impacts:
		var age: float = float(impact["age"])
		draw_arc(impact["pos"], 18.0 + age * 130.0, 0, TAU, 32,
			Color(1, 1, 1, 0.55 * (1.0 - age / 0.45)), 3.0, true)


func _draw_base() -> void:
	var half: float = rules.base_width * 0.5
	var top: float = _base_top_y
	# Pedestal de pedra da clareira.
	draw_colored_polygon(PackedVector2Array([
		Vector2(_center_x - half - 26, top + 44), Vector2(_center_x - half, top),
		Vector2(_center_x + half, top), Vector2(_center_x + half + 26, top + 44),
		Vector2(_center_x + half - 30, top + 96), Vector2(_center_x - half + 30, top + 96)]),
		Color(0.38, 0.40, 0.48))
	draw_rect(Rect2(_center_x - half, top, rules.base_width, 16), Color(0.55, 0.58, 0.65))
	draw_rect(Rect2(_center_x - half, top, rules.base_width, 5), Color(0.35, 0.62, 0.38))
	for i: int in 7:
		var x: float = _center_x - half + 40.0 + float(i) * 72.0
		draw_line(Vector2(x, top + 18), Vector2(x + 18, top + 40), Color(0.28, 0.30, 0.38), 3.0, true)


func _draw_goal() -> void:
	var y: float = goal_y()
	var half: float = rules.base_width * 0.5 + 60.0
	var pulse: float = 0.65 + 0.3 * sin(_time * 3.0)
	var x: float = _center_x - half
	while x < _center_x + half:
		draw_line(Vector2(x, y), Vector2(minf(x + 26.0, _center_x + half), y),
			Color(0.96, 0.73, 0.25, pulse), 4.0, true)
		x += 42.0
	# Runa flutuante (losango dourado com brilho).
	var rune_pos := Vector2(_center_x + half + 6.0, y + sin(_time * 2.2) * 6.0)
	draw_circle(rune_pos, 30.0, Color(0.96, 0.73, 0.25, 0.22 * pulse))
	draw_colored_polygon(PackedVector2Array([
		rune_pos + Vector2(0, -26), rune_pos + Vector2(18, 0),
		rune_pos + Vector2(0, 26), rune_pos + Vector2(-18, 0)]), Color(0.96, 0.73, 0.25))
	draw_colored_polygon(PackedVector2Array([
		rune_pos + Vector2(0, -13), rune_pos + Vector2(9, 0),
		rune_pos + Vector2(0, 13), rune_pos + Vector2(-9, 0)]), Color(0.77, 0.30, 0.94))


func _draw_ghost() -> void:
	# Linha guia até a base.
	var guide_y: float = _ghost_pos.y + 30.0
	while guide_y < _base_top_y:
		draw_line(Vector2(_ghost_pos.x, guide_y), Vector2(_ghost_pos.x, guide_y + 12.0),
			Color(1, 1, 1, 0.35), 2.0, true)
		guide_y += 24.0
	var points := PackedVector2Array()
	for p: Vector2 in _ghost_def.polygon:
		points.append(_ghost_pos + p.rotated(_ghost_rotation))
	var fill: Color = _ghost_material.fill_color
	fill.a = 0.72
	draw_colored_polygon(points, fill)
	var outline: PackedVector2Array = points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, Color.WHITE, 3.0, true)
	draw_circle(_ghost_pos, 5.0, Color.WHITE)
