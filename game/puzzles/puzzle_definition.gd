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
