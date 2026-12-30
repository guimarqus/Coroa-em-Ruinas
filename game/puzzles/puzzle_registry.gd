class_name PuzzleRegistry
extends RefCounted
## Registro fechado: nunca recebe caminhos de rede/save.

const DEFINITIONS: Dictionary = {
	"rune_circuit": preload("res://puzzles/data/rune_circuit.tres"),
	"ancestral_balance": preload("res://puzzles/data/ancestral_balance.tres"),
	"crown_fit": preload("res://puzzles/data/crown_fit.tres"),
	"elemental_alchemy": preload("res://puzzles/data/elemental_alchemy.tres"),
	"crystal_lock": preload("res://puzzles/data/crystal_lock.tres"),
	"arcane_reflex": preload("res://puzzles/data/arcane_reflex.tres"),
	"moon_mirrors": preload("res://puzzles/data/moon_mirrors.tres"),
	"enchanted_garden": preload("res://puzzles/data/enchanted_garden.tres"),
	"arcane_maze": preload("res://puzzles/data/arcane_maze.tres"),
	"cursed_runes": preload("res://puzzles/data/cursed_runes.tres"),
	"odd_piece": preload("res://puzzles/data/odd_piece.tres"),
	"symmetric_crown": preload("res://puzzles/data/symmetric_crown.tres"),
	"shadow_portals": preload("res://puzzles/data/shadow_portals.tres"),
	"lost_gravity": preload("res://puzzles/data/lost_gravity.tres"),
	"torn_grimoire": preload("res://puzzles/data/torn_grimoire.tres"),
	"ancestral_forge": preload("res://puzzles/data/ancestral_forge.tres"),
	"protect_mushroom": preload("res://puzzles/data/protect_mushroom.tres"),
	"knight_path": preload("res://puzzles/data/knight_path.tres"),
	"elemental_sort": preload("res://puzzles/data/elemental_sort.tres"),
}
const ORDER: Array[String] = ["memoria", "rune_circuit", "ancestral_balance",
	"crown_fit", "elemental_alchemy", "crystal_lock", "arcane_reflex",
	"moon_mirrors", "enchanted_garden", "arcane_maze", "cursed_runes",
	"odd_piece", "symmetric_crown", "shadow_portals", "lost_gravity",
	"torn_grimoire", "ancestral_forge", "protect_mushroom", "knight_path",
	"elemental_sort"]


## Definição base (imutável) de um tipo. "memoria" é a definição da
## fase atual (título/sequência próprios), passada pelo chamador.
static func base_definition(kind: String,
		legacy: PuzzleDefinition) -> PuzzleDefinition:
	if kind == "memoria":
		return legacy
	return DEFINITIONS.get(kind)


## Cópia da definição ajustada à dificuldade: parâmetros do preset
## mesclados sobre os do fácil e instrução substituída quando o
## texto cita quantidades. Nunca muta o Resource do catálogo —
## salas/partidas simultâneas não se contaminam. Prazo de rede e
## recompensa não mudam com a dificuldade (decisão registrada no
## plano de expansão: a especificação não os diferencia).
static func tuned_definition(base: PuzzleDefinition,
		difficulty: int) -> PuzzleDefinition:
	var tuned: PuzzleDefinition = base.duplicate(true)
	tuned.difficulty = clampi(difficulty, 1, 3)
	var merged: Dictionary = base.parameters.duplicate(true)
	var preset: Dictionary = SafeConvert.as_dict(
		base.difficulty_parameters.get(str(tuned.difficulty), {}))
	for key: Variant in preset:
		merged[key] = preset[key]
	tuned.parameters = merged
	var instruction: String = SafeConvert.as_string(
		base.difficulty_instructions.get(str(tuned.difficulty), ""), "")
	if not instruction.is_empty():
		tuned.instruction = instruction
	return tuned


static func create_session(definition: PuzzleDefinition, puzzle_seed: int,
		network: bool = false, accessible: bool = false) -> PuzzleSession:
	match definition.kind:
		"rune_circuit": return CircuitSession.new(definition, puzzle_seed)
		"ancestral_balance": return BalanceSession.new(definition, puzzle_seed)
		"crown_fit": return CrownFitSession.new(definition, puzzle_seed)
		"elemental_alchemy": return AlchemySession.new(definition, puzzle_seed)
		"crystal_lock": return CrystalLockSession.new(definition, puzzle_seed)
		"arcane_reflex": return ReflexSession.new(definition, puzzle_seed, network, accessible)
		"moon_mirrors": return MirrorsSession.new(definition, puzzle_seed)
		"enchanted_garden": return GardenSession.new(definition, puzzle_seed)
		"arcane_maze": return MazeSession.new(definition, puzzle_seed)
		"cursed_runes": return CursedRunesSession.new(definition, puzzle_seed)
		"odd_piece": return OddPieceSession.new(definition, puzzle_seed)
		"symmetric_crown": return SymmetricCrownSession.new(definition, puzzle_seed)
		"shadow_portals": return ShadowPortalsSession.new(definition, puzzle_seed)
		"lost_gravity": return LostGravitySession.new(definition, puzzle_seed)
		"torn_grimoire": return TornGrimoireSession.new(definition, puzzle_seed)
		"ancestral_forge": return AncestralForgeSession.new(definition, puzzle_seed)
		"protect_mushroom": return ProtectMushroomSession.new(definition, puzzle_seed)
		"knight_path": return KnightPathSession.new(definition, puzzle_seed)
		"elemental_sort": return ElementalSortSession.new(definition, puzzle_seed)
		_: return PuzzleSession.new(definition, puzzle_seed)
