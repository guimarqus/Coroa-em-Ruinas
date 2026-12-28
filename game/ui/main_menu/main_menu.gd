extends Control
## Menu principal: entra no protótipo da Fase 1 (arena da floresta).

const GAME_VERSION: String = "0.1.0-fase1"
const TARGET_GODOT_VERSION: String = "4.7.2-stable"
const ARENA_SCENE: String = "res://stages/forest_arena/forest_arena.tscn"

@onready var _info_label: Label = $CenterContainer/VBoxContainer/InfoLabel
@onready var _play_button: Button = $CenterContainer/VBoxContainer/StatusButton


func _ready() -> void:
	var engine_version: String = str(Engine.get_version_info().get("string", "desconhecida"))
	_info_label.text = "Protótipo Fase 1: empilhe peças, alcance a runa e segure estável por 3 s.\nMouse/toque move · clique ou SOLTAR solta · Q/E ou ⟳ gira · F congela · R reinicia\nVersão %s · Godot %s (alvo %s)" % [
		GAME_VERSION, engine_version, TARGET_GODOT_VERSION
	]
	_play_button.text = "▶ Jogar protótipo"
	_play_button.pressed.connect(_on_play_button_pressed)
	print("[Coroa em Ruínas] Menu carregado. Versão ", GAME_VERSION)


func _on_play_button_pressed() -> void:
	get_tree().change_scene_to_file(ARENA_SCENE)
