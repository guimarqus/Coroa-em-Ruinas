class_name PuzzleDefinition
extends Resource
## Definição de um puzzle de runas (GDD §14.4). Arquitetura modular:
## novos puzzles = novo Resource + o mesmo painel reutilizável
## (ui/puzzle/rune_puzzle_panel.gd) e a mesma lógica (PuzzleSession).

## "memoria" = sequência mostrada e reproduzida (durante a fase);
## "ordem" = ordenar pela pista textual (entre fases).
@export var id: StringName = &"durante_fase1"
@export var kind: String = "memoria"
@export var title: String = "Runas da Clareira"
@export var instruction: String = ""
@export var clue: String = ""
## Ids das runas na ordem certa (ver RuneCatalog).
@export var sequence: Array[String] = []
@export var reward_points: int = 300

## Novos tipos mantêm definições imutáveis e estado separado por partida.
@export var configuration_version: int = 1
@export var difficulty: int = 1
@export var parameters: Dictionary = {}
@export var reward_kind: String = "recharge"
@export var reward_label: String = "Recarga da habilidade +300 pontos"
@export var expected_seconds: int = 20
@export var network_seconds: int = 60
@export var supports_network: bool = true
