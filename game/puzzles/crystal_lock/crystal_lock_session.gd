class_name CrystalLockSession
extends PuzzleSession
## MP05 — Fechadura dos Cristais (especificação §4): descobrir a
## combinação secreta por dedução. O segredo vive só nesta sessão
## (simulação local no solo, servidor em rede): board_state() expõe
## paleta, palpite atual, histórico e contagens — nunca o segredo,
## a seed nem qualquer campo do qual ele seja dedutível além do
## feedback exato/fora de lugar que a especificação prevê.
##
## Fácil (definição atual): 3 posições, 4 símbolos, sem repetição,
## 8 tentativas. Média/difícil são parâmetros da definição
## (4 posições/5 símbolos; repetições com 6 símbolos), ainda não
## selecionadas em jogo — a seleção por dificuldade é pacote futuro.

var positions: int = 3
var symbols: Array[String] = []
var max_attempts: int = 8
var allow_repeats: bool = false
var current: Array[String] = []
var history: Array[Dictionary] = []
var feedback: String = ""
var _secret: Array[String] = []


func _init(p_definition: PuzzleDefinition, puzzle_seed: int = 0) -> void:
	super(p_definition)
	var params: Dictionary = p_definition.parameters if p_definition != null else {}
	positions = clampi(SafeConvert.as_int(params.get("positions", 3), 3), 3, 4)
	var symbol_count: int = clampi(
		SafeConvert.as_int(params.get("symbols", 4), 4), positions, RuneCatalog.ORDER.size())
	max_attempts = clampi(SafeConvert.as_int(params.get("max_attempts", 8), 8), 6, 10)
	allow_repeats = SafeConvert.as_bool(params.get("allow_repeats", false), false)
	symbols = RuneCatalog.ORDER.slice(0, symbol_count)
	var rng := RandomNumberGenerator.new()
	rng.seed = puzzle_seed
	if allow_repeats:
		for i: int in positions:
			_secret.append(symbols[rng.randi_range(0, symbols.size() - 1)])
	else:
		var pool: Array[String] = symbols.duplicate()
		# Fisher-Yates com o RNG da seed: reproduzível em teste.
		for i: int in range(pool.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i)
			var swap: String = pool[i]
			pool[i] = pool[j]
			pool[j] = swap
		_secret = pool.slice(0, positions)
	current.resize(positions)
	current.fill("")


## Contagem da especificação: primeiro os exatos; o restante é
## multiconjunto, para repetição nunca contar duas vezes.
static func score_guess(secret: Array, guess: Array) -> Vector2i:
	var exact: int = 0
	var secret_rest: Dictionary = {}
	var guess_rest: Dictionary = {}
	for i: int in mini(secret.size(), guess.size()):
		if str(secret[i]) == str(guess[i]):
			exact += 1
		else:
			secret_rest[secret[i]] = int(secret_rest.get(secret[i], 0)) + 1
			guess_rest[guess[i]] = int(guess_rest.get(guess[i], 0)) + 1
	var misplaced: int = 0
	for symbol: Variant in guess_rest:
		misplaced += mini(int(guess_rest[symbol]), int(secret_rest.get(symbol, 0)))
	return Vector2i(exact, misplaced)


func apply_action(action: String, payload: Dictionary) -> bool:
	if solved or failed:
		return false
	match action:
		"set":
			if not PuzzleRun.valid_integer(payload.get("position"), 0, positions - 1):
				return false
			var symbol: String = SafeConvert.as_string(payload.get("symbol"), "")
			if symbol not in symbols:
				return false
			var position: int = int(payload["position"])
			if current[position] == symbol:
				return false
			if not allow_repeats:
				# Sem repetição, escolher um símbolo já usado move-o
				# para a nova posição em vez de duplicar o palpite.
				var previous: int = current.find(symbol)
				if previous >= 0:
					current[previous] = ""
			current[position] = symbol
			feedback = ""
		"clear":
			if current.all(func(entry: String) -> bool: return entry.is_empty()):
				return false
			current.fill("")
			feedback = ""
		"confirm":
			if current.any(func(entry: String) -> bool: return entry.is_empty()):
				return false
			var score: Vector2i = score_guess(_secret, current)
			history.append({"guess": current.duplicate(),
				"exact": score.x, "misplaced": score.y})
			attempts = history.size() + 1
			progress = score.x
			if score.x == positions:
				solved = true
				feedback = "✦ A fechadura se abriu!"
			elif history.size() >= max_attempts:
				failed = true
				feedback = "As tentativas terminaram. A fechadura continua guardando o baú."
			else:
				feedback = "%d no lugar certo · %d fora do lugar. Restam %d tentativas." % [
					score.x, score.y, max_attempts - history.size()]
			current.fill("")
		_:
			return false
	return true


## Recomeçar limpa só o palpite em edição: histórico, tentativas e
## segredo permanecem (senão o limite de tentativas seria contornável).
func reset() -> void:
	current.fill("")
	feedback = ""


func board_state() -> Dictionary:
	return {"positions": positions, "symbols": symbols.duplicate(),
		"current": current.duplicate(), "history": history.duplicate(true),
		"max_attempts": max_attempts, "guesses_used": history.size(),
		"allow_repeats": allow_repeats, "feedback": feedback}
