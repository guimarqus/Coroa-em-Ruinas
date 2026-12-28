class_name PieceDefinition
extends Resource
## Forma geométrica original de uma peça, em coordenadas locais (px, centro na origem).

@export var id: StringName = &"tabua"
@export var display_name: String = "Tábua"
@export var polygon: PackedVector2Array = PackedVector2Array()


func area_px2() -> float:
	var total: float = 0.0
	var count: int = polygon.size()
	for i: int in count:
		var a: Vector2 = polygon[i]
		var b: Vector2 = polygon[(i + 1) % count]
		total += a.x * b.y - b.x * a.y
	return absf(total) * 0.5


func bounds_size() -> Vector2:
	var min_p: Vector2 = polygon[0]
	var max_p: Vector2 = polygon[0]
	for p: Vector2 in polygon:
		min_p = min_p.min(p)
		max_p = max_p.max(p)
	return max_p - min_p
