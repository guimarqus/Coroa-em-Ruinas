class_name SaveGame
extends RefCounted
## Progresso do jogador: JSON versionado em user:// (GDD §14.5).
## Save é dado, nunca código: nada de carregar .tres/.gd de user://.
## Validação de tipos e faixas em toda leitura; arquivo corrompido ou de
## versão futura volta ao padrão (cópia .corrompido preservada) e campos
## ausentes de versão antiga são preenchidos com o padrão.

const VERSION: int = 1
const DEFAULT_PATH: String = "user://progresso.json"
const MAGE_IDS: Array[String] = ["fogo", "gelo", "natureza", "arcano"]
const STAGE_IDS: Array[String] = ["fase1", "fase2", "fase3"]
const MAX_SCORE: int = 100000

static var path_override: String = ""
static var _data: Dictionary = {}
static var _loaded: bool = false


static func save_path() -> String:
	return path_override if not path_override.is_empty() else DEFAULT_PATH


static func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"selected_mage": "gelo",
		"unlocked_stage": 0,
		"stages": {},
		"pending_bonus": 0,
		"between_puzzles_done": [],
	}


## Lê (uma vez) e devolve o dicionário validado. force relê do disco.
static func load_data(force: bool = false) -> Dictionary:
	if _loaded and not force:
		return _data
	_loaded = true
	_data = defaults()
	var path: String = save_path()
	if not FileAccess.file_exists(path):
		return _data
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _data
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = SafeConvert.parse_json(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_preserve_corrupt(path)
		return _data
	var raw: Dictionary = parsed
	# version de tipo errado (ex.: []) não é versão futura nem quebra:
	# cai em 0 e os campos são validados um a um em validate().
	if SafeConvert.as_int(raw.get("version", 0), 0) > VERSION:
		# Save de uma versão futura do jogo: não tentar interpretar.
		_preserve_corrupt(path)
		return _data
	_data = validate(raw)
	return _data


static func _preserve_corrupt(path: String) -> void:
	var backup: String = path + ".corrompido"
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(
			ProjectSettings.globalize_path(path),
			ProjectSettings.globalize_path(backup))
	push_warning("[Save] Progresso inválido em %s; usando padrão (cópia em %s)."
		% [path, backup])


## Sanitiza qualquer dicionário (inclusive de versão antiga) para o
## formato atual. Valores fora de tipo/faixa caem para o padrão.
static func validate(raw: Dictionary) -> Dictionary:
	var data: Dictionary = defaults()
	var mage: String = SafeConvert.as_string(raw.get("selected_mage", "gelo"), "gelo")
	if MAGE_IDS.has(mage):
		data["selected_mage"] = mage
	data["unlocked_stage"] = clampi(
		SafeConvert.as_int(raw.get("unlocked_stage", 0), 0),
		0, STAGE_IDS.size() - 1)
	data["pending_bonus"] = clampi(
		SafeConvert.as_int(raw.get("pending_bonus", 0), 0), 0, 5000)
	var stages_raw: Variant = raw.get("stages", {})
	if typeof(stages_raw) == TYPE_DICTIONARY:
		var stages: Dictionary = {}
		for stage_id: String in STAGE_IDS:
			var entry: Variant = (stages_raw as Dictionary).get(stage_id, null)
			if typeof(entry) == TYPE_DICTIONARY:
				var e: Dictionary = entry
				stages[stage_id] = {
					"best_score": clampi(SafeConvert.as_int(
						e.get("best_score", 0), 0), 0, MAX_SCORE),
					"stars": clampi(SafeConvert.as_int(
						e.get("stars", 0), 0), 0, 3),
					"completed": SafeConvert.as_bool(
						e.get("completed", false), false),
				}
		data["stages"] = stages
	var done_raw: Variant = raw.get("between_puzzles_done", [])
	if typeof(done_raw) == TYPE_ARRAY:
		var done: Array = []
		for item: Variant in done_raw:
			var puzzle_id: String = SafeConvert.as_string(item, "")
			if STAGE_IDS.has(puzzle_id) and not done.has(puzzle_id):
				done.append(puzzle_id)
		data["between_puzzles_done"] = done
	data["version"] = VERSION
	return data


static func save_data() -> bool:
	load_data()
	var file: FileAccess = FileAccess.open(save_path(), FileAccess.WRITE)
	if file == null:
		push_warning("[Save] Não foi possível gravar %s." % save_path())
		return false
	file.store_string(JSON.stringify(_data, "\t"))
	file.close()
	return true


# ------------------------------------------------------------ consultas

static func selected_mage() -> String:
	return SafeConvert.as_string(load_data().get("selected_mage", "gelo"), "gelo")


static func set_selected_mage(mage_id: String) -> void:
	if not MAGE_IDS.has(mage_id):
		return
	load_data()
	_data["selected_mage"] = mage_id
	save_data()


static func unlocked_stage() -> int:
	return SafeConvert.as_int(load_data().get("unlocked_stage", 0), 0)


static func is_unlocked(stage_index: int) -> bool:
	return stage_index >= 0 and stage_index <= unlocked_stage()


static func stage_record(stage_id: String) -> Dictionary:
	var stages: Dictionary = SafeConvert.as_dict(load_data().get("stages", {}))
	var entry: Variant = stages.get(stage_id, null)
	if typeof(entry) == TYPE_DICTIONARY:
		return entry
	return {"best_score": 0, "stars": 0, "completed": false}


static func pending_bonus() -> int:
	return SafeConvert.as_int(load_data().get("pending_bonus", 0), 0)


static func set_pending_bonus(points: int) -> void:
	load_data()
	_data["pending_bonus"] = clampi(points, 0, 5000)
	save_data()


## Consome o bônus entre fases (aplicado uma vez, na fase seguinte).
static func consume_pending_bonus() -> int:
	var points: int = pending_bonus()
	if points != 0:
		load_data()
		_data["pending_bonus"] = 0
		save_data()
	return points


static func between_puzzle_done(stage_id: String) -> bool:
	return SafeConvert.as_array(
		load_data().get("between_puzzles_done", [])).has(stage_id)


static func mark_between_puzzle_done(stage_id: String) -> void:
	if not STAGE_IDS.has(stage_id):
		return
	load_data()
	var done: Array = SafeConvert.as_array(_data.get("between_puzzles_done", []))
	if not done.has(stage_id):
		done.append(stage_id)
		_data["between_puzzles_done"] = done
	save_data()


## Registra o resultado de uma fase. Vitória desbloqueia a seguinte.
## Recorde/estrelas só melhoram. Devolve true se desbloqueou fase nova.
static func record_stage_result(stage_index: int, stage_id: String,
		score: int, stars: int, won: bool) -> bool:
	load_data()
	var stages: Dictionary = SafeConvert.as_dict(_data.get("stages", {}))
	var previous: Dictionary = stage_record(stage_id)
	stages[stage_id] = {
		"best_score": maxi(SafeConvert.as_int(previous.get("best_score", 0), 0),
			clampi(score, 0, MAX_SCORE)),
		"stars": maxi(SafeConvert.as_int(previous.get("stars", 0), 0),
			clampi(stars, 0, 3)),
		"completed": SafeConvert.as_bool(previous.get("completed", false), false) or won,
	}
	_data["stages"] = stages
	var unlocked_new: bool = false
	if won and stage_index + 1 < STAGE_IDS.size() \
			and SafeConvert.as_int(_data.get("unlocked_stage", 0), 0) < stage_index + 1:
		_data["unlocked_stage"] = stage_index + 1
		unlocked_new = true
	save_data()
	return unlocked_new


## Só para testes: aponta o save para um arquivo isolado e limpa o cache.
static func use_path_for_test(path: String) -> void:
	path_override = path
	_loaded = false
	_data = {}
