extends Control
## Tela inicial placeholder da Fase 0.
## Sem gameplay: apenas valida projeto, cena principal, UI e exportação Web.
## O protótipo jogável é a Fase 1, após aprovação explícita do gate da Fase 0.

const GAME_VERSION: String = "0.0.1-fase0"
const TARGET_GODOT_VERSION: String = "4.7.2-stable"

@onready var _info_label: Label = $CenterContainer/VBoxContainer/InfoLabel
@onready var _status_button: Button = $CenterContainer/VBoxContainer/StatusButton


func _ready() -> void:
	var engine_version: String = str(Engine.get_version_info().get("string", "desconhecida"))
	_info_label.text = "Fase 0: correções do gate aplicadas, aguardando aprovação para a Fase 1.\nVersão %s · Godot %s (alvo %s) · Compatibility" % [
		GAME_VERSION, engine_version, TARGET_GODOT_VERSION
	]
	_status_button.pressed.connect(_on_status_button_pressed)
	print("[Coroa em Ruínas] Cena principal carregada. Versão ", GAME_VERSION)


func _on_status_button_pressed() -> void:
	_info_label.text = "O protótipo (Fase 1) começa após a aprovação explícita do gate da Fase 0.\nEmpilhar com física é divertido? É a pergunta que ele vai responder."
