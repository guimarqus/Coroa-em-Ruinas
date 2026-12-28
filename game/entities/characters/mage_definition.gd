class_name MageDefinition
extends Resource
## Definição de um mago jogável (GDD §14.3): identidade, sprite v4 e
## parâmetros da habilidade. Estado por partida fica na simulação.

@export var id: StringName = &"gelo"
@export var display_name: String = "Mago do Gelo"
@export var element_label: String = "Gelo"
@export var personality: String = ""
@export var ability_name: String = "Congelar"
@export var ability_icon: String = "❄"
@export var ability_description: String = ""
@export var drawback: String = ""
@export var cooldown_seconds: float = 12.0
## Duração do efeito (congelar/raízes) ou janela de uso (arcano).
@export var duration_seconds: float = 6.0
## Raio do efeito (explosão do Fogo) ou alcance máx. (raízes).
@export var effect_radius: float = 0.0
## Intensidade (impulso da explosão, px/s de referência).
@export var effect_strength: float = 0.0
@export var color: Color = Color(0.16, 0.42, 0.68)
@export var texture_path: String = ""
@export var display_height: float = 254.0
## Ponta do feixe de magia em px de exibição, origem nos pés.
@export var cast_tip: Vector2 = Vector2(12, -228)
