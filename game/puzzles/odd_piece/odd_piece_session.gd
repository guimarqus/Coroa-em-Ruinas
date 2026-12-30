class_name OddPieceSession
extends PuzzleSession
## MP11 — Peça Intrusa (especificação §4): identificar, num conjunto
## mostrado por inteiro e sem ocultar nada, o símbolo que viola a
## regra dedutível da rodada. Banco de regras curado com cinco
## famílias: número de lados, preenchido/vazado, padrão alternado
## ABAB, atributo contável (quantidade de símbolos) e curvas × lados
## retos. Cada peça tem glifo + nome legível, cor uniforme (nunca só
## cor) e exatamente uma intrusa por construção: todas as outras
## compartilham o atributo da regra e só a intrusa o viola.
##
## Fácil (definição atual): 3 rodadas para vencer, 6 peças por
## rodada. Média/difícil são parâmetros ainda não selecionados em
## jogo (7–8 peças; dificuldade por atributos/padrões, não só
## tempo). Prêmio: pontos (+300 compartilhados, contrato "points"
## já existente, como MP05/MP07/MP10).
##
## Decisão de erro e concorrência (registrada): qualquer resposta
## válida decide a rodada. Acerto soma progresso; erro não tira
## progresso nem trava — o feedback explica a regra da rodada em
## uma frase e uma rodada nova começa (tentativas e erros contados,
## sem limite de erros: o prazo de rede é o teto). Como a resposta
## carrega o número da rodada, dois jogadores respondendo ao mesmo
## tempo são serializados de forma determinística: a primeira
## resposta válida decide a rodada e a segunda, da rodada já
## encerrada, é recusada como antiga, sem punir ninguém.
##
## Geração determinística por seed: a sequência de rodadas é a
## mesma acertando ou errando, nunca repete a família da rodada
## anterior e o reset restaura a sequência inicial (sem novo
## sorteio). Seed, família, regra, explicação da rodada atual e
## índice da intrusa são privados: o estado público traz só as
## peças (glifo + nome), rodada, acertos e o feedback da rodada já
## respondida.

const FAMILIES: Array[String] = ["lados", "preenchimento",
	"alternado", "contagem", "curvas"]
const NUMBER_WORDS: Dictionary = {1: "um", 2: "dois", 3: "três",
	4: "quatro", 5: "cinco", 6: "seis"}
const INITIAL_FEEDBACK: String = "Observe o conjunto: uma peça quebra a regra. Toque nela."

## Família lados: conformes têm quatro lados (mesmo estilo de
## preenchimento na rodada); a intrusa tem outro número de lados.
const SIDES_FILLED: Array = [
	{"glyph": "■", "name": "Quadrado", "article": "o"},
	{"glyph": "◆", "name": "Losango", "article": "o"},
	{"glyph": "▬", "name": "Retângulo", "article": "o"},
	{"glyph": "▰", "name": "Paralelogramo", "article": "o"},
	{"glyph": "⬥", "name": "Losango largo", "article": "o"},
	{"glyph": "▮", "name": "Retângulo em pé", "article": "o"},
]
const SIDES_FILLED_ODD: Array = [
	{"glyph": "▲", "name": "Triângulo", "article": "o", "attr": 3,
		"explain": "Todas têm quatro lados; o triângulo tem três."},
	{"glyph": "⬟", "name": "Pentágono", "article": "o", "attr": 5,
		"explain": "Todas têm quatro lados; o pentágono tem cinco."},
	{"glyph": "⬢", "name": "Hexágono", "article": "o", "attr": 6,
		"explain": "Todas têm quatro lados; o hexágono tem seis."},
	{"glyph": "●", "name": "Círculo", "article": "o", "attr": 0,
		"explain": "Todas têm quatro lados retos; o círculo não tem lados."},
]
const SIDES_HOLLOW: Array = [
	{"glyph": "□", "name": "Quadrado", "article": "o"},
	{"glyph": "◇", "name": "Losango", "article": "o"},
	{"glyph": "▭", "name": "Retângulo", "article": "o"},
	{"glyph": "▱", "name": "Paralelogramo", "article": "o"},
	{"glyph": "⬦", "name": "Losango largo", "article": "o"},
	{"glyph": "▯", "name": "Retângulo em pé", "article": "o"},
]
const SIDES_HOLLOW_ODD: Array = [
	{"glyph": "△", "name": "Triângulo", "article": "o", "attr": 3,
		"explain": "Todas têm quatro lados; o triângulo tem três."},
	{"glyph": "⬠", "name": "Pentágono", "article": "o", "attr": 5,
		"explain": "Todas têm quatro lados; o pentágono tem cinco."},
	{"glyph": "⬡", "name": "Hexágono", "article": "o", "attr": 6,
		"explain": "Todas têm quatro lados; o hexágono tem seis."},
	{"glyph": "○", "name": "Círculo", "article": "o", "attr": 0,
		"explain": "Todas têm quatro lados retos; o círculo não tem lados."},
]

## Família preenchimento: pares cheio/vazado da mesma forma. A
## intrusa usa uma forma ausente entre as conformes (sem par).
const FILL_PAIRS: Array = [
	{"name": "Círculo", "article": "o", "filled": "●", "hollow": "○"},
	{"name": "Quadrado", "article": "o", "filled": "■", "hollow": "□"},
	{"name": "Triângulo", "article": "o", "filled": "▲", "hollow": "△"},
	{"name": "Losango", "article": "o", "filled": "◆", "hollow": "◇"},
	{"name": "Estrela", "article": "a", "filled": "★", "hollow": "☆"},
	{"name": "Coração", "article": "o", "filled": "♥", "hollow": "♡"},
	{"name": "Flor", "article": "a", "filled": "✿", "hollow": "❀"},
	{"name": "Pentágono", "article": "o", "filled": "⬟", "hollow": "⬠"},
	{"name": "Hexágono", "article": "o", "filled": "⬢", "hollow": "⬡"},
	{"name": "Brilho", "article": "o", "filled": "✦", "hollow": "✧"},
]

## Família alternado: sequência ABAB… lida da esquerda para a
## direita, de cima para baixo (peças numeradas na vista). Só a
## posição intrusa foge da alternância; corrigir qualquer outra
## posição não restaura o padrão.
const PATTERN_PAIRS: Array = [
	[{"glyph": "★", "name": "Estrela", "article": "a"},
		{"glyph": "☾", "name": "Lua", "article": "a"}],
	[{"glyph": "●", "name": "Círculo", "article": "o"},
		{"glyph": "■", "name": "Quadrado", "article": "o"}],
	[{"glyph": "▲", "name": "Triângulo", "article": "o"},
		{"glyph": "◆", "name": "Losango", "article": "o"}],
	[{"glyph": "♥", "name": "Coração", "article": "o"},
		{"glyph": "✿", "name": "Flor", "article": "a"}],
	[{"glyph": "✦", "name": "Brilho", "article": "o"},
		{"glyph": "●", "name": "Círculo", "article": "o"}],
	[{"glyph": "◆", "name": "Losango", "article": "o"},
		{"glyph": "★", "name": "Estrela", "article": "a"}],
]

## Família contagem: cada peça repete um símbolo; conformes têm a
## mesma quantidade, a intrusa tem uma a mais ou uma a menos, de
## um tipo ausente entre as conformes.
const COUNT_TYPES: Array = [
	{"glyph": "✦", "name": "Brilhos"},
	{"glyph": "★", "name": "Estrelas"},
	{"glyph": "●", "name": "Pontos"},
	{"glyph": "♥", "name": "Corações"},
	{"glyph": "✿", "name": "Flores"},
	{"glyph": "▲", "name": "Triângulos"},
	{"glyph": "◆", "name": "Losangos"},
	{"glyph": "■", "name": "Quadrados"},
]

## Família curvas: peças só com curvas × peças só com lados retos.
const CURVED: Array = [
	{"glyph": "●", "name": "Círculo", "article": "o"},
	{"glyph": "♥", "name": "Coração", "article": "o"},
	{"glyph": "☾", "name": "Lua", "article": "a"},
	{"glyph": "✿", "name": "Flor", "article": "a"},
	{"glyph": "♣", "name": "Trevo", "article": "o"},
	{"glyph": "☁", "name": "Nuvem", "article": "a"},
]
const STRAIGHT: Array = [
	{"glyph": "■", "name": "Quadrado", "article": "o"},
	{"glyph": "▲", "name": "Triângulo", "article": "o"},
	{"glyph": "◆", "name": "Losango", "article": "o"},
	{"glyph": "★", "name": "Estrela", "article": "a"},
	{"glyph": "⬟", "name": "Pentágono", "article": "o"},
	{"glyph": "⬢", "name": "Hexágono", "article": "o"},
]

var rounds_needed: int = 3
var item_count: int = 6
## Rodada atual (1, 2, 3…): cresce também após erro, sem teto;
## a vitória é por acertos (progress), não por rodadas jogadas.
var round_number: int = 1
var answers_used: int = 0
var mistakes: int = 0
var last_result: String = ""
var feedback: String = ""
var _seed: int = 0
var _rng := RandomNumberGenerator.new()
var _round_cache: Array[Dictionary] = []
## Índices das intrusas das primeiras rodadas (solução de teste).
var _solution: Array[int] = []
var _odd_index: int = -1
var _family: String = ""
var _rule_id: String = ""
var _rule_text: String = ""


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	rounds_needed = clampi(SafeConvert.as_int(params.get("rounds", 3), 3), 2, 3)
	item_count = clampi(SafeConvert.as_int(params.get("items", 6), 6), 5, 8)
	_seed = puzzle_seed
	_start()
	attempts = 1


## (Re)começa a sequência de rodadas da mesma seed: reset restaura
## o estado inicial sem sortear rodadas novas.
func _start() -> void:
	_rng.seed = _seed
	_round_cache.clear()
	round_number = 1
	answers_used = 0
	mistakes = 0
	last_result = ""
	feedback = INITIAL_FEEDBACK
	_ensure_round(rounds_needed - 1)
	_solution.clear()
	for i: int in rounds_needed:
		_solution.append(int(_round_cache[i]["odd_index"]))
	_sync_current()


func reset() -> void:
	super()
	_start()


func _sync_current() -> void:
	_ensure_round(round_number - 1)
	var current: Dictionary = _round_cache[round_number - 1]
	_odd_index = int(current["odd_index"])
	_family = str(current["family"])
	_rule_id = str(current["rule_id"])
	_rule_text = str(current["explanation"])


## Rodadas são geradas em fluxo determinístico e guardadas: a
## rodada N é a mesma acertando ou errando nas anteriores.
func _ensure_round(index: int) -> void:
	while _round_cache.size() <= index:
		_round_cache.append(_generate_round(_round_cache.size()))


func _generate_round(index: int) -> Dictionary:
	var previous_family: String = ""
	if index > 0:
		previous_family = str(_round_cache[index - 1]["family"])
	var candidates: Array[String] = []
	for family: String in FAMILIES:
		if family != previous_family:
			candidates.append(family)
	var family: String = candidates[_rng.randi_range(0, candidates.size() - 1)]
	var round_data: Dictionary
	match family:
		"lados": round_data = _make_sides()
		"preenchimento": round_data = _make_fill()
		"alternado": round_data = _make_pattern()
		"contagem": round_data = _make_count()
		_: round_data = _make_curves()
	round_data["family"] = family
	return round_data


func _item(glyph: String, item_name: String, attr: Variant,
		expected: Variant) -> Dictionary:
	return {"glyph": glyph, "name": item_name, "attr": attr,
		"expected": expected}


## Embaralha uma cópia do banco curado com o RNG da seed.
func _shuffled(pool: Array) -> Array:
	var result: Array = pool.duplicate()
	for i: int in range(result.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var swap: Variant = result[i]
		result[i] = result[j]
		result[j] = swap
	return result


## Conformes distintos do banco; se o banco é menor que o pedido
## (dificuldade com 8 peças), repete do início embaralhado — a
## unicidade da intrusa não muda.
func _conforming(pool: Array, count: int, attr: Variant,
		expected: Variant) -> Array[Dictionary]:
	var shuffled: Array = _shuffled(pool)
	var result: Array[Dictionary] = []
	for i: int in count:
		var entry: Dictionary = shuffled[i % shuffled.size()]
		result.append(_item(str(entry["glyph"]), str(entry["name"]),
			attr, expected))
	return result


## Insere a intrusa em posição sorteada entre as conformes.
func _assemble(conforming: Array[Dictionary],
		intruder: Dictionary) -> Dictionary:
	var items: Array[Dictionary] = conforming.duplicate()
	var odd_index: int = _rng.randi_range(0, items.size())
	items.insert(odd_index, intruder)
	return {"items": items, "odd_index": odd_index}


func _make_sides() -> Dictionary:
	var filled: bool = _rng.randi_range(0, 1) == 0
	var pool: Array = SIDES_FILLED if filled else SIDES_HOLLOW
	var odd_pool: Array = SIDES_FILLED_ODD if filled else SIDES_HOLLOW_ODD
	var odd_entry: Dictionary = odd_pool[_rng.randi_range(0, odd_pool.size() - 1)]
	var assembled: Dictionary = _assemble(
		_conforming(pool, item_count - 1, 4, 4),
		_item(str(odd_entry["glyph"]), str(odd_entry["name"]),
			int(odd_entry["attr"]), 4))
	assembled["rule_id"] = "lados_cheios" if filled else "lados_vazados"
	assembled["explanation"] = str(odd_entry["explain"])
	return assembled


func _make_fill() -> Dictionary:
	var all_filled: bool = _rng.randi_range(0, 1) == 0
	var pairs: Array = _shuffled(FILL_PAIRS)
	var conforming: Array[Dictionary] = []
	for i: int in item_count - 1:
		var entry: Dictionary = pairs[i]
		conforming.append(_item(
			str(entry["filled"] if all_filled else entry["hollow"]),
			str(entry["name"]), all_filled, all_filled))
	var odd_entry: Dictionary = pairs[item_count - 1]
	var assembled: Dictionary = _assemble(conforming, _item(
		str(odd_entry["hollow"] if all_filled else odd_entry["filled"]),
		str(odd_entry["name"]), not all_filled, all_filled))
	var article: String = str(odd_entry["article"])
	var odd_word: String = ("vazado" if article == "o" else "vazada") \
		if all_filled else ("cheio" if article == "o" else "cheia")
	assembled["rule_id"] = "preenchimento_cheias" if all_filled \
		else "preenchimento_vazadas"
	assembled["explanation"] = "Todas as peças são %s; %s %s é %s." % [
		"cheias" if all_filled else "vazadas", article,
		str(odd_entry["name"]).to_lower(), odd_word]
	return assembled


func _make_pattern() -> Dictionary:
	var pair_index: int = _rng.randi_range(0, PATTERN_PAIRS.size() - 1)
	var pair: Array = PATTERN_PAIRS[pair_index]
	var start: int = _rng.randi_range(0, 1)
	var odd_index: int = _rng.randi_range(0, item_count - 1)
	var items: Array[Dictionary] = []
	for i: int in item_count:
		var expected_entry: Dictionary = pair[(start + i) % 2]
		var shown_entry: Dictionary = expected_entry
		if i == odd_index:
			shown_entry = pair[(start + i + 1) % 2]
		items.append(_item(str(shown_entry["glyph"]),
			str(shown_entry["name"]), str(shown_entry["glyph"]),
			str(expected_entry["glyph"])))
	var first: Dictionary = pair[start]
	var second: Dictionary = pair[(start + 1) % 2]
	return {"items": items, "odd_index": odd_index,
		"rule_id": "alternado_%d" % pair_index,
		"explanation": "A sequência alterna %s %s e %s %s; a peça %d quebra a alternância." % [
			str(first["article"]), str(first["name"]).to_lower(),
			str(second["article"]), str(second["name"]).to_lower(),
			odd_index + 1]}


func _make_count() -> Dictionary:
	var base_count: int = [2, 3][_rng.randi_range(0, 1)]
	var odd_count: int = base_count + (1 if _rng.randi_range(0, 1) == 0 else -1)
	var types: Array = _shuffled(COUNT_TYPES)
	var conforming: Array[Dictionary] = []
	for i: int in item_count - 1:
		var entry: Dictionary = types[i]
		conforming.append(_item(str(entry["glyph"]).repeat(base_count),
			str(entry["name"]), base_count, base_count))
	var odd_entry: Dictionary = types[item_count - 1]
	var assembled: Dictionary = _assemble(conforming, _item(
		str(odd_entry["glyph"]).repeat(odd_count),
		str(odd_entry["name"]), odd_count, base_count))
	assembled["rule_id"] = "contagem_%d_%d" % [base_count, odd_count]
	assembled["explanation"] = "Cada peça tem %s símbolos; a intrusa tem %s." % [
		str(NUMBER_WORDS[base_count]), str(NUMBER_WORDS[odd_count])]
	return assembled


func _make_curves() -> Dictionary:
	var all_curved: bool = _rng.randi_range(0, 1) == 0
	var pool: Array = CURVED if all_curved else STRAIGHT
	var odd_pool: Array = STRAIGHT if all_curved else CURVED
	var odd_entry: Dictionary = odd_pool[_rng.randi_range(0, odd_pool.size() - 1)]
	var assembled: Dictionary = _assemble(
		_conforming(pool, item_count - 1, all_curved, all_curved),
		_item(str(odd_entry["glyph"]), str(odd_entry["name"]),
			not all_curved, all_curved))
	assembled["rule_id"] = "curvas_com" if all_curved else "curvas_sem"
	assembled["explanation"] = ("Todas as peças têm curvas; %s %s só tem lados retos."
		if all_curved else
		"Todas as peças só têm lados retos; %s %s tem curvas.") % [
		str(odd_entry["article"]), str(odd_entry["name"]).to_lower()]
	return assembled


## Resposta válida decide a rodada (ver decisão no cabeçalho): o
## payload precisa trazer a rodada atual e a peça escolhida, por
## tipo e faixa. Resposta de rodada encerrada é recusada.
func apply_action(action: String, payload: Dictionary) -> bool:
	if solved or failed or action != "choose":
		return false
	if not PuzzleRun.valid_integer(payload.get("round"),
			round_number, round_number):
		return false
	if not PuzzleRun.valid_integer(payload.get("item"), 0, item_count - 1):
		return false
	var item: int = int(payload["item"])
	answers_used += 1
	if item == _odd_index:
		progress += 1
		last_result = "correct"
		feedback = "✦ Certo! " + _rule_text
		if progress >= rounds_needed:
			solved = true
			feedback += " Você achou as %d intrusas!" % rounds_needed
		else:
			feedback += " Nova rodada: ache a intrusa."
	else:
		mistakes += 1
		attempts += 1
		last_result = "wrong"
		feedback = "Não foi essa. " + _rule_text \
			+ " Nova rodada: ache a intrusa."
	if not solved:
		round_number += 1
		_sync_current()
	return true


func sequence_length() -> int:
	return rounds_needed


## Projeção pública: peças com glifo + nome, rodada, acertos,
## tentativas e feedback da rodada já respondida. Família, regra,
## explicação da rodada atual, intrusa e seed nunca saem daqui.
func board_state() -> Dictionary:
	_ensure_round(round_number - 1)
	var current_items: Array = _round_cache[round_number - 1]["items"]
	var public_items: Array[Dictionary] = []
	for entry: Dictionary in current_items:
		public_items.append({"glyph": str(entry["glyph"]),
			"name": str(entry["name"])})
	return {"items": public_items, "round": round_number,
		"rounds_needed": rounds_needed, "hits": progress,
		"answers_used": answers_used, "mistakes": mistakes,
		"last_result": last_result, "feedback": feedback}
