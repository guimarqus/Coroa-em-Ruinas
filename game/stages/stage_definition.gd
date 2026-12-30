class_name StageDefinition
extends Resource
## Definição de uma fase (GDD §14.1): parâmetros mensuráveis em dados,
## não em código. Fila fixa e determinística = playtest comparável.

@export var id: StringName = &"fase1"
@export var display_name: String = "Clareira dos Cogumelos"
@export var subtitle: String = ""
@export var description: String = ""
@export var base_width: float = 560.0
@export var goal_height: float = 300.0
@export var stability_seconds: float = 3.0
@export var stable_linear_speed: float = 30.0
@export var stable_angular_speed: float = 0.3
@export var lost_piece_limit: int = 4
@export var spawn_height: float = 110.0
## Sequência determinística: pares "forma:material".
@export var piece_queue: Array[String] = []
## Vento leve (fase 3): aceleração horizontal oscilante máx. (px/s²),
## aplicada a peças acima de wind_min_height px da base. 0 = sem vento.
@export var wind_max_accel: float = 0.0
@export var wind_period_seconds: float = 9.0
@export var wind_min_height: float = 180.0
## Limiares de pontuação para 2★ e 3★ (1★ = vencer).
@export var star2_score: int = 1400
@export var star3_score: int = 1800
## Puzzles da fase (definições em Resource; vazio = sem puzzle).
@export var during_puzzle_path: String = ""
@export var between_puzzle_path: String = ""
## Catálogo elegível (especificação §3): bioma da fase e dificuldade
## alvo do minipuzzle do marco de 40% (1 fácil, 2 média, 3 difícil).
## Floresta: fase 1 fácil, fase 2 média, fase 3 difícil.
@export var biome: String = "floresta"
@export var puzzle_difficulty: int = 1
