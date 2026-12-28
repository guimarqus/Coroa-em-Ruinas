class_name RuneCatalog
extends RefCounted
## As seis runas da floresta. Distinguíveis por forma + ícone + nome,
## nunca só por cor (GDD §10/§14.4).

const ORDER: Array[String] = [
	"losango", "triangulo", "circulo", "quadrado", "estrela", "lua",
]

const RUNES: Dictionary = {
	"losango": {"glyph": "◆", "name": "Losango",
		"color": Color(0.55, 0.25, 0.75)},
	"triangulo": {"glyph": "▲", "name": "Triângulo",
		"color": Color(0.18, 0.52, 0.28)},
	"circulo": {"glyph": "●", "name": "Círculo",
		"color": Color(0.80, 0.30, 0.24)},
	"quadrado": {"glyph": "■", "name": "Quadrado",
		"color": Color(0.62, 0.40, 0.16)},
	"estrela": {"glyph": "★", "name": "Estrela",
		"color": Color(0.85, 0.60, 0.10)},
	"lua": {"glyph": "☾", "name": "Lua",
		"color": Color(0.16, 0.42, 0.68)},
}


static func glyph(rune_id: String) -> String:
	return str((RUNES.get(rune_id, {}) as Dictionary).get("glyph", "?"))


static func rune_name(rune_id: String) -> String:
	return str((RUNES.get(rune_id, {}) as Dictionary).get("name", rune_id))


static func color(rune_id: String) -> Color:
	return (RUNES.get(rune_id, {}) as Dictionary).get(
		"color", Color(0.4, 0.3, 0.2))


static func label(rune_id: String) -> String:
	return "%s %s" % [glyph(rune_id), rune_name(rune_id)]
