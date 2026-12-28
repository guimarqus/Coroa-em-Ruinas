class_name MageCatalog
extends RefCounted
## Catálogo dos 4 magos (tempo de edição; nunca listar pastas em runtime).

const PATHS: Array[String] = [
	"res://entities/characters/data/fogo.tres",
	"res://entities/characters/data/gelo.tres",
	"res://entities/characters/data/natureza.tres",
	"res://entities/characters/data/arcano.tres",
]

static var _cache: Array[MageDefinition] = []


static func all() -> Array[MageDefinition]:
	if _cache.is_empty():
		for path: String in PATHS:
			_cache.append(load(path) as MageDefinition)
	return _cache


static func get_mage(mage_id: String) -> MageDefinition:
	for mage: MageDefinition in all():
		if str(mage.id) == mage_id:
			return mage
	return all()[1]  # Gelo: padrão histórico do protótipo.
