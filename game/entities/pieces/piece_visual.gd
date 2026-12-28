class_name PieceVisual
extends Node2D
## Visual em cache de uma peça (v4): polígono texturizado com a textura
## pintada do material + contorno quente + sombra de contato.
## Substitui o PiecePainter procedural, que reconstruía dezenas de
## comandos de desenho por peça a cada frame. Aqui são 3 draw calls
## por peça (sombra, corpo, contorno) e nenhum _draw/_process.
## Usado pela peça física, pela réplica multiplayer e pelo fantasma.

const TEXTURES: Dictionary = {
	&"madeira": preload("res://entities/pieces/art/madeira.png"),
	&"pedra": preload("res://entities/pieces/art/pedra.png"),
	&"cogumelo": preload("res://entities/pieces/art/cogumelo.png"),
}
const TEX_ICE: Texture2D = preload("res://entities/pieces/art/gelo.png")
const OUTLINE: Color = Color(0.23, 0.13, 0.07)
const OUTLINE_FROZEN: Color = Color(0.62, 0.88, 1.0)
const OUTLINE_ROOTED: Color = Color(0.24, 0.55, 0.26)

var _body: Polygon2D
var _ice_overlay: Polygon2D
var _outline: Line2D


func setup(definition: PieceDefinition, material_def: MaterialDefinition) -> void:
	for child: Node in get_children():
		child.queue_free()
	var polygon: PackedVector2Array = definition.polygon
	var uvs := PackedVector2Array()
	for point: Vector2 in polygon:
		# UV em px da textura 256: o desenho do material acompanha a peça.
		uvs.append(point + Vector2(128, 128))

	var shadow := Polygon2D.new()
	shadow.polygon = polygon
	shadow.color = Color(0.03, 0.04, 0.08, 0.30)
	shadow.position = Vector2(5, 8)
	add_child(shadow)

	_body = Polygon2D.new()
	_body.polygon = polygon
	_body.uv = uvs
	_body.texture = TEXTURES.get(material_def.id, TEXTURES[&"madeira"])
	_body.antialiased = true
	_body.modulate = Color(0.96, 0.93, 0.90)
	add_child(_body)

	_ice_overlay = Polygon2D.new()
	_ice_overlay.polygon = polygon
	_ice_overlay.uv = uvs
	_ice_overlay.texture = TEX_ICE
	_ice_overlay.modulate = Color(1, 1, 1, 0.62)
	_ice_overlay.antialiased = true
	_ice_overlay.visible = false
	add_child(_ice_overlay)

	_outline = Line2D.new()
	var closed: PackedVector2Array = polygon.duplicate()
	closed.append(polygon[0])
	_outline.points = closed
	_outline.width = 5.0
	_outline.default_color = OUTLINE
	_outline.joint_mode = Line2D.LINE_JOINT_ROUND
	_outline.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_outline.end_cap_mode = Line2D.LINE_CAP_ROUND
	_outline.antialiased = true
	add_child(_outline)


## Estado congelado/escorregadio: textura de gelo + contorno claro
## (nunca só cor — ART_DIRECTION.md).
func set_frozen(frozen: bool, slippery: bool = false) -> void:
	if _ice_overlay == null:
		return
	_ice_overlay.visible = frozen or slippery
	_ice_overlay.modulate.a = 0.68 if frozen else 0.38
	_outline.default_color = OUTLINE_FROZEN if frozen else OUTLINE
	_outline.width = 6.0 if frozen else 5.0


## Estado enraizado (Natureza): contorno verde grosso de raiz.
func set_rooted(rooted: bool) -> void:
	if _outline == null:
		return
	_outline.default_color = OUTLINE_ROOTED if rooted else OUTLINE
	_outline.width = 7.0 if rooted else 5.0
