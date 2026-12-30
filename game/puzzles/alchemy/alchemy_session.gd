class_name AlchemySession
extends PuzzleSession
## MP04 — Alquimia Elemental (especificação §4): deduzir a receita
## pela pista do grimório. Ingredientes fictícios do universo do jogo;
## ordem da mistura não importa. Errar não destrói recurso algum.

const INGREDIENTS: Array[String] = ["fogo", "gelo", "natureza", "arcano"]
const LABELS: Dictionary = {
	"fogo": "▲ Fogo", "gelo": "◆ Gelo",
	"natureza": "● Natureza", "arcano": "★ Arcano",
}
## Receitas determinísticas: par normalizado -> resultado e pista.
const RECIPES: Array[Dictionary] = [
	{"pair": ["fogo", "gelo"], "result": "Vapor",
		"clue": "O calor desperta aquilo que o frio aprisionou."},
	{"pair": ["gelo", "natureza"], "result": "Raízes cristalizadas",
		"clue": "A floresta adormece sob o manto branco, mas continua viva."},
	{"pair": ["arcano", "natureza"], "result": "Flora flutuante",
		"clue": "Folhas que sonham com estrelas aprendem a voar."},
	{"pair": ["arcano", "fogo"], "result": "Energia concentrada",
		"clue": "Chama e mistério, juntos, viram um coração que pulsa."},
]
const NEEDED: int = 2

var recipe: Dictionary
var selected: Array[String] = []
var feedback: String = ""


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	recipe = RECIPES[absi(puzzle_seed) % RECIPES.size()]


func apply_action(action: String, payload: Dictionary) -> bool:
	match action:
		"select":
			var ingredient: String = SafeConvert.as_string(payload.get("ingredient"), "")
			if ingredient not in INGREDIENTS:
				return false
			if ingredient in selected:
				selected.erase(ingredient)
			elif selected.size() < NEEDED:
				selected.append(ingredient)
			else:
				return false
			feedback = ""
		"clear":
			if selected.is_empty():
				return false
			selected.clear()
			feedback = ""
		"confirm":
			if selected.size() != NEEDED:
				return false
			var pair: Array = selected.duplicate()
			pair.sort()
			if pair == recipe["pair"]:
				solved = true
				feedback = "✦ %s! A mistura deu certo." % recipe["result"]
			else:
				attempts += 1
				selected.clear()
				feedback = "A mistura borbulhou e virou fumaça. Releia a pista e tente outra combinação."
		_:
			return false
	progress = selected.size()
	return true


func reset() -> void:
	super()
	selected.clear()
	feedback = ""


func board_state() -> Dictionary:
	# A pista viaja; a receita certa, nunca.
	return {"clue": recipe["clue"], "needed": NEEDED,
		"ingredients": INGREDIENTS.duplicate(), "labels": LABELS.duplicate(),
		"selected": selected.duplicate(), "feedback": feedback}
