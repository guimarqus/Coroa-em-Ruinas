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
## Receitas de 3 ingredientes (média/difícil): trios normalizados.
const RECIPES_TRIPLE: Array[Dictionary] = [
	{"pair": ["fogo", "gelo", "natureza"], "result": "Chuva morna",
		"clue": "Calor e frio brigam sobre a floresta e ela bebe o resultado."},
	{"pair": ["arcano", "fogo", "gelo"], "result": "Tempestade de cristais",
		"clue": "Mistério, chama e inverno dançando viram pedra que canta."},
	{"pair": ["arcano", "fogo", "natureza"], "result": "Jardim de brasas vivas",
		"clue": "Folhas que sonham com estrelas não temem o fogo amigo."},
	{"pair": ["arcano", "gelo", "natureza"], "result": "Bosque de vidro lunar",
		"clue": "A floresta adormece sob o manto branco e acorda transparente."},
]

var needed: int = 2
var rounds: int = 1
var round_index: int = 0
var recipe: Dictionary
var _recipes: Array[Dictionary] = []
var selected: Array[String] = []
var feedback: String = ""


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition, puzzle_seed)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	needed = clampi(SafeConvert.as_int(params.get("needed", 2), 2), 2, 3)
	rounds = clampi(SafeConvert.as_int(params.get("rounds", 1), 1), 1, 2)
	var pool: Array[Dictionary] = RECIPES if needed == 2 else RECIPES_TRIPLE
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	var first: int = rng.randi_range(0, pool.size() - 1)
	_recipes = [pool[first]]
	if rounds > 1:
		var second: int = (first + 1 + rng.randi_range(0, pool.size() - 2)) % pool.size()
		_recipes.append(pool[second])
	recipe = _recipes[0]


func apply_action(action: String, payload: Dictionary) -> bool:
	match action:
		"select":
			var ingredient: String = SafeConvert.as_string(payload.get("ingredient"), "")
			if ingredient not in INGREDIENTS:
				return false
			if ingredient in selected:
				selected.erase(ingredient)
			elif selected.size() < needed:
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
			if selected.size() != needed:
				return false
			var pair: Array = selected.duplicate()
			pair.sort()
			if pair == recipe["pair"]:
				selected.clear()
				if round_index + 1 < _recipes.size():
					round_index += 1
					recipe = _recipes[round_index]
					feedback = "✦ %s! O grimório vira a página: nova pista." % _recipes[round_index - 1]["result"]
				else:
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
	round_index = 0
	recipe = _recipes[0]


func board_state() -> Dictionary:
	# A pista viaja; a receita certa, nunca.
	return {"clue": recipe["clue"], "needed": needed,
		"round": round_index + 1, "rounds": _recipes.size(),
		"ingredients": INGREDIENTS.duplicate(), "labels": LABELS.duplicate(),
		"selected": selected.duplicate(), "feedback": feedback}
