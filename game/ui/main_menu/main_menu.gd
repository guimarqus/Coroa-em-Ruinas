extends Control
## Menu principal: floresta ao fundo, painel de pergaminho, coroa rachada e
## botões de madeira — mesma linguagem visual do HUD (MedievalUI).
## Fase 2: Solo / Criar sala / Entrar com código (servidor WebSocket local/LAN).
## Com `-- --server --port=8910` este menu vira o servidor headless e abre a
## arena em modo SERVER (sem interface de jogo).

const GAME_VERSION: String = "0.2.1-assets-v3"
const TARGET_GODOT_VERSION: String = "4.7.2-stable"
const ARENA_SCENE: String = "res://stages/forest_arena/forest_arena.tscn"

@onready var _info_label: Label = $CenterContainer/VBoxContainer/InfoLabel
@onready var _play_button: Button = $CenterContainer/VBoxContainer/StatusButton
@onready var _title_label: Label = $CenterContainer/VBoxContainer/TitleLabel
@onready var _subtitle_label: Label = $CenterContainer/VBoxContainer/SubtitleLabel
@onready var _vbox: VBoxContainer = $CenterContainer/VBoxContainer
@onready var _crown: Control = $CenterContainer/VBoxContainer/CrownIcon

var _server_field: LineEdit
var _code_field: LineEdit
var _net_status_label: Label
var _create_button: Button
var _join_button: Button


func _ready() -> void:
	if NetSession.current.server_requested:
		if NetSession.current.start_server(NetSession.current.server_port):
			get_tree().change_scene_to_file.call_deferred(ARENA_SCENE)
		else:
			get_tree().quit(1)
		return
	_build_backdrop()
	var engine_version: String = str(Engine.get_version_info().get("string", "desconhecida"))
	_info_label.text = "Empilhe peças, alcance a runa e segure estável por 3 s.\nMouse/toque move · clique ou SOLTAR solta · Q/E ou ⟳ gira · F congela · R reinicia\nVersão %s · Godot %s (alvo %s)" % [
		GAME_VERSION, engine_version, TARGET_GODOT_VERSION
	]
	MedievalUI.style_title(_title_label, 66)
	MedievalUI.style_label(_subtitle_label, 27, Color(0.36, 0.20, 0.38))
	MedievalUI.style_label(_info_label, 20, MedievalUI.INK.lightened(0.12))
	_crown.custom_minimum_size = Vector2(220, 86)
	_play_button.text = "▶ Jogar solo"
	_play_button.custom_minimum_size = Vector2(440, 60)
	MedievalUI.style_button(_play_button, MedievalUI.NATURE, 28)
	_play_button.pressed.connect(_on_play_button_pressed)
	_build_multiplayer_controls()
	_build_credits()
	NetSession.current.status_changed.connect(_on_net_status_changed)
	NetSession.current.room_ready.connect(_on_room_ready)
	NetSession.current.connection_failed.connect(_on_connection_failed)
	print("[Coroa em Ruínas] Menu carregado. Versão ", GAME_VERSION)


## Créditos dos assets licenciados (CC0; atribuição voluntária, mas
## registrada também em docs/ASSET_LICENSES.md).
func _build_credits() -> void:
	var credits := Label.new()
	credits.text = "Arte licenciada (CC0): GDQuest · Drummyfish · Kenney — detalhes em docs/ASSET_LICENSES.md"
	credits.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	credits.position = Vector2(16, -34)
	credits.add_theme_font_size_override("font_size", 15)
	credits.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86, 0.85))
	credits.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	credits.add_theme_constant_override("shadow_offset_x", 1)
	credits.add_theme_constant_override("shadow_offset_y", 1)
	add_child(credits)


## Controles de sala: endereço do servidor, código e criar/entrar.
func _build_multiplayer_controls() -> void:
	var title := Label.new()
	title.text = "— Multiplayer cooperativo (2 jogadores, mesma estrutura) —"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalUI.style_label(title, 21, Color(0.36, 0.20, 0.38))
	_vbox.add_child(title)

	var fields := HBoxContainer.new()
	fields.alignment = BoxContainer.ALIGNMENT_CENTER
	fields.add_theme_constant_override("separation", 10)
	_vbox.add_child(fields)
	_server_field = _make_field("ws://127.0.0.1:8910", "Endereço do servidor", 330)
	fields.add_child(_server_field)
	_code_field = _make_field("", "Código da sala", 190)
	_code_field.max_length = 8
	fields.add_child(_code_field)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	_vbox.add_child(buttons)
	_create_button = _make_menu_button("✦ Criar sala", MedievalUI.ICE)
	_create_button.pressed.connect(_on_create_pressed)
	buttons.add_child(_create_button)
	_join_button = _make_menu_button("➜ Entrar com código", MedievalUI.WOOD)
	_join_button.pressed.connect(_on_join_pressed)
	buttons.add_child(_join_button)

	_net_status_label = Label.new()
	_net_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_net_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_net_status_label.custom_minimum_size = Vector2(760, 30)
	MedievalUI.style_label(_net_status_label, 19, MedievalUI.INK.lightened(0.1))
	_net_status_label.text = "Na mesma rede: servidor no PC (ws://IP-do-PC:8910) e página por HTTP local."
	_vbox.add_child(_net_status_label)


func _make_field(text: String, placeholder: String, width: float) -> LineEdit:
	var field := LineEdit.new()
	field.text = text
	field.placeholder_text = placeholder
	field.custom_minimum_size = Vector2(width, 52)
	field.add_theme_font_size_override("font_size", 21)
	field.add_theme_color_override("font_color", MedievalUI.INK)
	field.add_theme_color_override("font_placeholder_color", Color(0.45, 0.35, 0.25))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.97, 0.88)
	style.border_color = MedievalUI.WOOD
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	field.add_theme_stylebox_override("normal", style)
	var focus: StyleBoxFlat = style.duplicate() as StyleBoxFlat
	focus.border_color = MedievalUI.GOLD
	focus.set_border_width_all(4)
	field.add_theme_stylebox_override("focus", focus)
	return field


func _make_menu_button(text: String, base: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(300, 58)
	MedievalUI.style_button(button, base, 24)
	return button


func _set_net_buttons_enabled(enabled: bool) -> void:
	_create_button.disabled = not enabled
	_join_button.disabled = not enabled
	_play_button.disabled = not enabled


func _on_create_pressed() -> void:
	_set_net_buttons_enabled(false)
	NetSession.current.connect_client(_server_field.text, "create")


func _on_join_pressed() -> void:
	var code: String = _code_field.text.strip_edges().to_upper()
	if code.is_empty():
		_net_status_label.text = "Digite o código da sala que o outro jogador criou."
		return
	_set_net_buttons_enabled(false)
	NetSession.current.connect_client(_server_field.text, "join", code)


func _on_net_status_changed(text: String) -> void:
	if is_instance_valid(_net_status_label):
		_net_status_label.text = text


func _on_room_ready() -> void:
	get_tree().change_scene_to_file(ARENA_SCENE)


func _on_connection_failed(message: String) -> void:
	_net_status_label.text = "⚠ " + message
	_set_net_buttons_enabled(true)


func _build_backdrop() -> void:
	var view: Vector2 = get_viewport_rect().size
	# Floresta completa atrás do painel (mesma cena visual da arena).
	var background := ForestBackground.new()
	background.view_size = view
	add_child(background)
	move_child(background, 0)
	# Mago do Gelo guardando o menu, à esquerda do painel.
	var mage := IceMage.new()
	mage.position = Vector2(view.x * 0.09, view.y - 66.0)
	mage.scale = Vector2.ONE * 1.12
	add_child(mage)
	move_child(mage, 1)
	# Painel central de pergaminho com borda de madeira e sombra.
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", MedievalUI.parchment_panel(0.97))
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -470
	panel.offset_right = 470
	panel.offset_top = -322
	panel.offset_bottom = 322
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	move_child(panel, 2)
	# Moldura dourada externa (atrás do pergaminho).
	var frame := Panel.new()
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.78, 0.52, 0.14)
	frame_style.border_color = Color(0.42, 0.26, 0.08)
	frame_style.set_border_width_all(3)
	frame_style.set_corner_radius_all(22)
	frame_style.shadow_color = Color(0.05, 0.03, 0.10, 0.55)
	frame_style.shadow_size = 14
	frame_style.shadow_offset = Vector2(0, 6)
	frame.add_theme_stylebox_override("panel", frame_style)
	frame.anchor_left = 0.5
	frame.anchor_right = 0.5
	frame.anchor_top = 0.5
	frame.anchor_bottom = 0.5
	frame.offset_left = -482
	frame.offset_right = 482
	frame.offset_top = -334
	frame.offset_bottom = 334
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	move_child(frame, 2)


func _on_play_button_pressed() -> void:
	NetSession.current.leave_room()
	NetSession.current.mode = NetSession.Mode.SOLO
	get_tree().change_scene_to_file(ARENA_SCENE)
