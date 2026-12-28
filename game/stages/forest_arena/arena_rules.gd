class_name ArenaRules
extends Resource
## Regras mensuráveis do protótipo (GDD seção 12). Fila fixa = playtest comparável.

@export var base_width: float = 520.0
@export var goal_height: float = 360.0
@export var stability_seconds: float = 3.0
@export var stable_linear_speed: float = 30.0
@export var stable_angular_speed: float = 0.3
@export var lost_piece_limit: int = 4
@export var spawn_height: float = 110.0
## Sequência determinística: pares "forma:material".
@export var piece_queue: Array[String] = [
	"tabua:madeira", "bloco:pedra", "bloco:madeira", "tabua:pedra",
	"ele:madeira", "pilar:madeira", "triangulo:pedra", "tabua:madeira",
	"bloco:pedra", "ele:pedra", "pilar:pedra", "tabua:madeira",
	"bloco:madeira", "tabua_longa:pedra",
]
