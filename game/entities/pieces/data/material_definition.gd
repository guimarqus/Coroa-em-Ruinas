class_name MaterialDefinition
extends Resource
## Definição somente-leitura de um material de peça (GDD seção 4).
## Estado por instância nunca fica aqui; fica na peça.

@export var id: StringName = &"madeira"
@export var display_name: String = "Madeira"
## Massa = área do polígono (px²) / 10000 * density.
@export var density: float = 0.6
@export var friction: float = 0.8
@export var bounce: float = 0.05
@export var fill_color: Color = Color(0.72, 0.47, 0.26)
@export var edge_color: Color = Color(0.42, 0.25, 0.12)
@export var detail_color: Color = Color(0.55, 0.34, 0.17)
