extends Control
## Tela inicial placeholder da Fase 0.
## Sem gameplay: apenas valida projeto, cena principal, UI e exportação Web.
## O protótipo jogável é a Fase 1, após aprovação do gate da Fase 0.

const GAME_VERSION: String = "0.0.1-fase0"

@onready var _info_label: Label = $CenterContainer/VBoxContainer/InfoLabel
@onready var _status_button: Button = $CenterContainer/VBoxContainer/StatusButton


func _ready() -> void:
	_info_label.text = "Fase 0 concluída: ambiente, projeto e exportação validados.\nVersão %s · Godot 4.7.2 · Compatibility" % GAME_VERSION
	_status_button.pressed.connect(_on_status_button_pressed)
	print("[Coroa em Ruínas] Cena principal carregada. Versão ", GAME_VERSION)


func _on_status_button_pressed() -> void:
	_info_label.text = "O protótipo (Fase 1) começa após a aprovação do gate da Fase 0.\nEmpilhar com física é divertido? É a pergunta que ele vai responder."
