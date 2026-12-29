class_name MedievalUI
extends RefCounted
## Linguagem visual da interface (v4): pergaminho e madeira pintados na
## mesma linguagem dos magos/fundo (arte original gerada por IA;
## docs/ASSET_LICENSES.md), contorno quente e gemas — legibilidade e
## alvos de toque grandes no mobile. Compartilhado entre HUD e menu.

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
const OUTLINE: Color = Color(0.23, 0.13, 0.07)


static func dark_panel() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.09, 0.18, 0.88)
	style.border_color = GOLD.darkened(0.18)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(12)
	return style


static func parchment_panel(alpha: float = 0.96) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = TEX_PARCHMENT
	style.texture_margin_left = 30.0
	style.texture_margin_right = 30.0
	style.texture_margin_top = 30.0
	style.texture_margin_bottom = 30.0
	style.modulate_color = Color(1.0, 0.99, 0.96, alpha)
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	return style


static func wood_panel(alpha: float = 0.95) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = TEX_WOOD_PANEL
	style.texture_margin_left = 30.0
	style.texture_margin_right = 30.0
	style.texture_margin_top = 30.0
	style.texture_margin_bottom = 30.0
	style.modulate_color = Color(1.0, 1.0, 1.0, alpha)
	return style


## Botão medieval: tábua de madeira pintada tingida na cor da variante,
## com estados distintos e texto de alto contraste.
static func style_button(button: Button, base: Color = WOOD, font_size: int = 24) -> void:
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.92, 0.72))
	button.add_theme_color_override("font_disabled_color", Color(0.78, 0.76, 0.82))
	button.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	button.add_theme_constant_override("shadow_offset_x", 2)
	button.add_theme_constant_override("shadow_offset_y", 2)
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_stylebox_override("normal", _button_style(base, 1.0))
	button.add_theme_stylebox_override("hover", _button_style(base.lightened(0.28), 1.08))
	button.add_theme_stylebox_override("pressed", _button_style(base.darkened(0.30), 0.92, 3.0))
	var disabled := _button_style(Color(0.42, 0.42, 0.50), 0.85)
	disabled.modulate_color.a = 0.88
	button.add_theme_stylebox_override("disabled", disabled)
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color.TRANSPARENT
	focus.border_color = GOLD
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(8)
	button.add_theme_stylebox_override("focus", focus)


static func _button_style(base: Color, brightness: float,
		content_top: float = 0.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = TEX_WOOD_PANEL
	style.texture_margin_left = 26.0
	style.texture_margin_right = 26.0
	style.texture_margin_top = 26.0
	style.texture_margin_bottom = 26.0
	# A textura já é madeira saturada; o tinte multiplica para a variante
	# (gelo azul, natureza verde) sem apagar o grão.
	style.modulate_color = Color(
		minf(base.r * 2.3 * brightness, 1.0),
		minf(base.g * 2.3 * brightness, 1.0),
		minf(base.b * 2.3 * brightness, 1.0))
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
