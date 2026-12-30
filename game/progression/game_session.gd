class_name GameSession
extends RefCounted
## Pedidos de navegação entre cenas (menu → arena → resultado → menu),
## sem acoplar as cenas entre si. Valores consumidos ao abrir a cena.

static var next_stage_index: int = -1
static var next_mage_id: String = ""
static var requested_menu_screen: String = ""
## Bolsa anti-repetição dos puzzles durante a sessão solo (atravessa
## fases; não altera o save v1). Criada com entropia do processo.
static var puzzle_selector: PuzzleSelector = PuzzleSelector.new()


static func request_stage(stage_index: int, mage_id: String) -> void:
	next_stage_index = stage_index
	next_mage_id = mage_id
