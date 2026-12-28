extends Control
## Menu principal: floresta ao fundo, painel de pergaminho, coroa rachada e
## botão de madeira — mesma linguagem visual do HUD (MedievalUI).

const GAME_VERSION: String = "0.1.0-fase1"
const TARGET_GODOT_VERSION: String = "4.7.2-stable"
const ARENA_SCENE: String = "res://stages/forest_arena/forest_arena.tscn"

@onready var _info_label: Label = $CenterContainer/VBoxContainer/InfoLabel
@onready var _play_button: Button = $CenterContainer/VBoxContainer/StatusButton
@onready var _title_label: Label = $CenterContainer/VBoxContainer/TitleLabel
@onready var _subtitle_label: Label = $CenterContainer/VBoxContainer/SubtitleLabel


func _ready() -> void:
	_build_backdrop()
	var engine_version: String = str(Engine.get_version_info().get("string", "desconhecida"))
	_info_label.text = "Protótipo Fase 1: empilhe peças, alcance a runa e segure estável por 3 s.\nMouse/toque move · clique ou SOLTAR solta · Q/E ou ⟳ gira · F congela · R reinicia\nVersão %s · Godot %s (alvo %s)" % [
		GAME_VERSION, engine_version, TARGET_GODOT_VERSION
	]
	MedievalUI.style_title(_title_label, 66)
	MedievalUI.style_label(_subtitle_label, 27, Color(0.36, 0.20, 0.38))
	MedievalUI.style_label(_info_label, 22, MedievalUI.INK.lightened(0.12))
	_play_button.text = "▶ Jogar protótipo"
	MedievalUI.style_button(_play_button, MedievalUI.NATURE, 30)
	_play_button.pressed.connect(_on_play_button_pressed)
	print("[Coroa em Ruínas] Menu carregado. Versão ", GAME_VERSION)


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
	panel.offset_left = -446
	panel.offset_right = 446
	panel.offset_top = -238
	panel.offset_bottom = 238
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
	frame.offset_left = -458
	frame.offset_right = 458
	frame.offset_top = -250
	frame.offset_bottom = 250
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	move_child(frame, 2)


func _on_play_button_pressed() -> void:
	get_tree().change_scene_to_file(ARENA_SCENE)
