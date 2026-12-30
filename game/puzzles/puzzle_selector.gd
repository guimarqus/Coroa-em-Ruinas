class_name PuzzleSelector
extends RefCounted
## Seleção do minipuzzle do marco de 40% (especificação §3):
## catálogo elegível por bioma/dificuldade/modo/jogadores + bolsa
## embaralhada anti-repetição. Vive na simulação solo (GameSession)
## ou na sala do servidor — o cliente nunca influencia o sorteio.
## A seed nasce com entropia do processo; testes injetam seed fixa
## para distribuição reproduzível.
##
## Fallback declarado quando o filtro esvazia o catálogo, nesta
## ordem (nunca trava a partida, nunca sorteia tipo incompatível
## com o modo solo/rede):
##   1. relaxa a dificuldade (mais próxima da alvo, preferindo menor);
##   2. relaxa o bioma;
##   3. relaxa a faixa de jogadores;
##   4. memória de runas da fase (legado), que suporta solo e rede.

var bag: Array[String] = []
var history: Array[String] = []
var last_kind: String = ""
## Só para testes/operador do servidor (--puzzle-kind): força o tipo
## mantendo a dificuldade da fase. Cliente não tem como definir isto.
var forced_kind: String = ""
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	if seed_value == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_value


## Sorteia e devolve {definition (cópia ajustada), kind, difficulty,
## fallback}. `legacy` é a definição de memória da fase atual.
func draw(legacy: PuzzleDefinition, biome: String, difficulty: int,
		network: bool, players: int) -> Dictionary:
	var target: int = clampi(difficulty, 1, 3)
	if forced_kind in PuzzleRegistry.ORDER:
		var forced: Dictionary = _entry(legacy, forced_kind, target,
			network, true)
		if not forced.is_empty():
			return _commit(legacy, forced, "forced")
	var levels: Array[Dictionary] = [
		{"biome": true, "closest": false, "players": true, "name": ""},
		{"biome": true, "closest": true, "players": true,
			"name": "dificuldade"},
		{"biome": false, "closest": true, "players": true,
			"name": "bioma"},
		{"biome": false, "closest": true, "players": false,
			"name": "jogadores"},
	]
	for level: Dictionary in levels:
		var candidates: Array[Dictionary] = _candidates(legacy, biome,
			target, network, players, level)
		if candidates.is_empty():
			continue
		var chosen: Dictionary = _draw_from_bag(candidates)
		return _commit(legacy, chosen, str(level["name"]))
	# Último recurso: memória da fase, na dificuldade mais próxima
	# que ela suporta. Só acontece se o catálogo inteiro for
	# incompatível com o modo — não é o caso dos 20 tipos atuais.
	var legacy_entry: Dictionary = _entry(legacy, "memoria", target,
		network, true)
	if legacy_entry.is_empty():
		legacy_entry = {"kind": "memoria", "difficulty": 1}
	return _commit(legacy, legacy_entry, "legado")


## Catálogo elegível estrito (sem fallback), para testes e auditoria:
## lista de {kind, difficulty} que satisfaz todos os filtros.
func eligible(legacy: PuzzleDefinition, biome: String, difficulty: int,
		network: bool, players: int) -> Array[Dictionary]:
	return _candidates(legacy, biome, clampi(difficulty, 1, 3), network,
		players, {"biome": true, "closest": false, "players": true})


func _candidates(legacy: PuzzleDefinition, biome: String, target: int,
		network: bool, players: int, level: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for kind: String in PuzzleRegistry.ORDER:
		var base: PuzzleDefinition = PuzzleRegistry.base_definition(kind, legacy)
		if base == null:
			continue
		if network and not base.supports_network:
			continue
		if not network and not base.supports_solo:
			continue
		if bool(level["biome"]) and biome not in base.eligible_biomes:
			continue
		if bool(level["players"]) and (players < base.min_players
				or players > base.max_players):
			continue
		var applied: int = _applied_difficulty(base, target, network,
			bool(level["closest"]))
		if applied <= 0:
			continue
		result.append({"kind": kind, "difficulty": applied})
	return result


func _entry(legacy: PuzzleDefinition, kind: String, target: int,
		network: bool, closest: bool) -> Dictionary:
	var base: PuzzleDefinition = PuzzleRegistry.base_definition(kind, legacy)
	if base == null:
		return {}
	if network and not base.supports_network:
		return {}
	if not network and not base.supports_solo:
		return {}
	var applied: int = _applied_difficulty(base, target, network, closest)
	if applied <= 0:
		return {}
	return {"kind": kind, "difficulty": applied}


## Dificuldade aplicada a um tipo: a alvo se suportada; em rede o
## teto do tipo (network_max_difficulty, justiça temporal do
## ADR-0009) limita a dificuldade aplicada sem tirar o tipo do
## catálogo — o painel mostra a dificuldade real. Com `closest`
## (fallback), a suportada mais próxima da alvo, preferindo a
## menor em empate. 0 = tipo fora do suporte.
func _applied_difficulty(base: PuzzleDefinition, target: int,
		network: bool, closest: bool) -> int:
	var cap: int = base.network_max_difficulty if network else 3
	var effective: int = mini(target, cap)
	var order: Array[int] = [effective, effective - 1, effective + 1,
		effective - 2, effective + 2]
	for candidate: int in order:
		if candidate < 1 or candidate > 3 or candidate > cap:
			continue
		if not closest and candidate != effective:
			continue
		if candidate in base.supported_difficulties:
			return candidate
	return 0


## Bolsa embaralhada: cada tipo elegível aparece uma vez antes de
## repetir. Ao trocar de contexto (fase/modo), entradas inelegíveis
## saem da bolsa e o restante continua; ao reembaralhar, o primeiro
## da bolsa nova nunca repete o último sorteado se houver alternativa.
func _draw_from_bag(candidates: Array[Dictionary]) -> Dictionary:
	var by_kind: Dictionary = {}
	for candidate: Dictionary in candidates:
		by_kind[str(candidate["kind"])] = candidate
	var kept: Array[String] = []
	for kind: String in bag:
		if by_kind.has(kind) and kind not in kept:
			kept.append(kind)
	bag = kept
	if bag.is_empty():
		bag = []
		for candidate: Dictionary in candidates:
			bag.append(str(candidate["kind"]))
		_shuffle(bag)
		if bag.size() > 1 and bag[0] == last_kind:
			var swap_index: int = _rng.randi_range(1, bag.size() - 1)
			var first: String = bag[0]
			bag[0] = bag[swap_index]
			bag[swap_index] = first
	var kind: String = bag.pop_front()
	return by_kind[kind]


func _shuffle(values: Array[String]) -> void:
	for i: int in range(values.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var held: String = values[i]
		values[i] = values[j]
		values[j] = held


func _commit(legacy: PuzzleDefinition, entry: Dictionary,
		fallback: String) -> Dictionary:
	var kind: String = str(entry["kind"])
	var applied: int = int(entry["difficulty"])
	last_kind = kind
	history.append(kind)
	while history.size() > 40:
		history.pop_front()
	var base: PuzzleDefinition = PuzzleRegistry.base_definition(kind, legacy)
	return {"definition": PuzzleRegistry.tuned_definition(base, applied),
		"kind": kind, "difficulty": applied, "fallback": fallback}
