class_name SafeConvert
extends RefCounted
## Conversão segura de dado externo (JSON de save/rede, ConfigFile).
## P1-1 (auditoria 2026-12-29): int([])/float({})/bool([]) não existem
## em GDScript — geram SCRIPT ERROR e abortam a função no meio. Todo
## valor vindo de fora passa por aqui: tipo errado cai no padrão seguro
## (save/config) ou é recusado por quem chama (rede), nunca quebra.
## Compatibilidade: números, booleanos e strings numéricas legítimas
## ("5", "0.5") continuam convertendo como convertiam com int()/float().

const _MAX_EXACT_FLOAT: float = 4.5e15


static func is_number_like(raw: Variant) -> bool:
	match typeof(raw):
		TYPE_INT:
			return true
		TYPE_FLOAT:
			return is_finite(raw)
		TYPE_STRING:
			var text: String = (raw as String).strip_edges()
			return text.is_valid_int() or text.is_valid_float()
		_:
			return false


static func as_int(raw: Variant, fallback: int = 0) -> int:
	match typeof(raw):
		TYPE_INT:
			return raw
		TYPE_FLOAT:
			if is_finite(raw):
				return int(clampf(raw, -_MAX_EXACT_FLOAT, _MAX_EXACT_FLOAT))
		TYPE_BOOL:
			return 1 if raw else 0
		TYPE_STRING:
			var text: String = (raw as String).strip_edges()
			if text.is_valid_int():
				return text.to_int()
			if text.is_valid_float():
				return int(clampf(text.to_float(),
					-_MAX_EXACT_FLOAT, _MAX_EXACT_FLOAT))
	return fallback


static func as_float(raw: Variant, fallback: float = 0.0) -> float:
	match typeof(raw):
		TYPE_FLOAT:
			if is_finite(raw):
				return raw
		TYPE_INT:
			return float(raw)
		TYPE_BOOL:
			return 1.0 if raw else 0.0
		TYPE_STRING:
			var text: String = (raw as String).strip_edges()
			if text.is_valid_float() or text.is_valid_int():
				var value: float = text.to_float()
				if is_finite(value):
					return value
	return fallback


static func as_bool(raw: Variant, fallback: bool = false) -> bool:
	match typeof(raw):
		TYPE_BOOL:
			return raw
		TYPE_INT, TYPE_FLOAT:
			return as_float(raw, 0.0) != 0.0
		TYPE_STRING:
			match (raw as String).strip_edges().to_lower():
				"true", "1", "sim", "yes":
					return true
				"false", "0", "nao", "não", "no", "":
					return false
	return fallback


## String de verdade ou escalar simples (número/bool viram texto, como
## str() fazia); array/objeto/null caem no padrão em vez de virar "[]".
static func as_string(raw: Variant, fallback: String = "") -> String:
	match typeof(raw):
		TYPE_STRING:
			return raw
		TYPE_INT, TYPE_FLOAT, TYPE_BOOL:
			return str(raw)
	return fallback


static func as_dict(raw: Variant) -> Dictionary:
	return raw if typeof(raw) == TYPE_DICTIONARY else {}


static func as_array(raw: Variant) -> Array:
	return raw if typeof(raw) == TYPE_ARRAY else []


## Só os itens que são Dictionary (players/pieces/events de snapshot):
## item de tipo errado é ignorado, não aborta a iteração tipada.
static func as_dict_array(raw: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if typeof(raw) == TYPE_ARRAY:
		for item: Variant in raw:
			if typeof(item) == TYPE_DICTIONARY:
				result.append(item)
	return result


## JSON externo sem ruído: JSON.parse_string imprime ERROR do motor
## para entrada inválida; aqui o erro vira só retorno (null).
static func parse_json(text: String) -> Variant:
	var json := JSON.new()
	if json.parse(text) != OK:
		return null
	return json.data
