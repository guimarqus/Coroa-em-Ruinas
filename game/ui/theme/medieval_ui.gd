class_name MedievalUI
extends RefCounted
## Linguagem visual da interface (ART_DIRECTION.md): pergaminho, madeira,
## metal dourado e gemas — com legibilidade e alvos de toque grandes no
## mobile. Compartilhado entre HUD e menu para a identidade ser uma só.
## Painéis/botões usam sprites do Kenney UI Pack - Adventure (CC0,
## docs/ASSET_LICENSES.md) em StyleBoxTexture 9-slice, tingidos por estado.

const TEX_PARCHMENT: Texture2D = preload("res://ui/theme/art/painel_pergaminho.png")
const TEX_WOOD_PANEL: Texture2D = preload("res://ui/theme/art/painel_madeira.png")

const PARCHMENT: Color = Color(0.953, 0.886, 0.722)
const PARCHMENT_DARK: Color = Color(0.90, 0.79, 0.58)
const INK: Color = Color(0.24, 0.14, 0.07)
const WOOD: Color = Color(0.42, 0.26, 0.12)
const WOOD_LIGHT: Color = Color(0.56, 0.36, 0.18)
const GOLD: Color = Color(0.957, 0.725, 0.259)
const ICE: Color = Color(0.16, 0.42, 0.68)
const NATURE: Color = Color(0.18, 0.46, 0.24)


static func parchment_panel(alpha: float = 0.96) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = TEX_PARCHMENT
	style.texture_margin_left = 20.0
	style.texture_margin_right = 20.0
	style.texture_margin_top = 20.0
	style.texture_margin_bottom = 20.0
	style.modulate_color = Color(1.0, 0.99, 0.96, alpha)
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	return style


static func wood_panel(alpha: float = 0.95) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = TEX_WOOD_PANEL
	style.texture_margin_left = 20.0
	style.texture_margin_right = 20.0
	style.texture_margin_top = 20.0
	style.texture_margin_bottom = 20.0
	style.modulate_color = Color(1.0, 1.0, 1.0, alpha)
	return style


## Botão medieval: madeira/pergaminho com borda dourada e estados distintos.
## `base` permite variantes (gelo p/ congelar, verde p/ soltar).
static func style_button(button: Button, base: Color = WOOD, font_size: int = 24) -> void:
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.92, 0.72))
	button.add_theme_color_override("font_disabled_color", Color(0.78, 0.76, 0.82))
	button.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	button.add_theme_constant_override("shadow_offset_x", 2)
	button.add_theme_constant_override("shadow_offset_y", 2)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_stylebox_override("normal", _button_style(base, 1.0))
	button.add_theme_stylebox_override("hover", _button_style(base.lightened(0.28), 1.06))
	button.add_theme_stylebox_override("pressed", _button_style(base.darkened(0.30), 0.94, 3.0))
	var disabled := _button_style(Color(0.42, 0.42, 0.50), 0.92)
	disabled.modulate_color.a = 0.88
	button.add_theme_stylebox_override("disabled", disabled)


## Botão = painel de madeira Kenney tingido na cor da variante; a textura
## já traz borda, sombra interna e grão — sem retângulo chapado.
static func _button_style(base: Color, brightness: float,
		content_top: float = 0.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = TEX_WOOD_PANEL
	style.texture_margin_left = 20.0
	style.texture_margin_right = 20.0
	style.texture_margin_top = 20.0
	style.texture_margin_bottom = 20.0
	# A textura é marrom-clara; o tinte aproxima da cor pedida mantendo grão.
	var tint: Color = base.lightened(0.42)
	style.modulate_color = Color(
		minf(tint.r * brightness * 1.45, 1.0),
		minf(tint.g * brightness * 1.45, 1.0),
		minf(tint.b * brightness * 1.45, 1.0))
	style.content_margin_top = content_top
	return style


static func style_label(label: Label, font_size: int, color: Color = INK) -> void:
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)


static func style_title(label: Label, font_size: int) -> void:
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.32, 0.16, 0.05))
	label.add_theme_color_override("font_outline_color", Color(0.96, 0.73, 0.25))
	label.add_theme_constant_override("outline_size", 10)
	label.add_theme_color_override("font_shadow_color", Color(0.24, 0.14, 0.07, 0.45))
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 4)
