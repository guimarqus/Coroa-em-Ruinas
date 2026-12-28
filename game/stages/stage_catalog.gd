class_name StageCatalog
extends RefCounted
## Catálogo das fases do MVP, criado em tempo de edição (nunca listar
## pastas em runtime — quebra no export). Ordem = progressão.

const PATHS: Array[String] = [
	"res://stages/forest_arena/data/fase1.tres",
	"res://stages/forest_arena/data/fase2.tres",
	"res://stages/forest_arena/data/fase3.tres",
]

static var _cache: Array[StageDefinition] = []


static func all() -> Array[StageDefinition]:
	if _cache.is_empty():
		for path: String in PATHS:
			_cache.append(load(path) as StageDefinition)
	return _cache


static func count() -> int:
	return PATHS.size()


static func get_stage(index: int) -> StageDefinition:
	return all()[clampi(index, 0, count() - 1)]


static func index_of_id(stage_id: String) -> int:
	for i: int in count():
		if str(get_stage(i).id) == stage_id:
			return i
	return 0
