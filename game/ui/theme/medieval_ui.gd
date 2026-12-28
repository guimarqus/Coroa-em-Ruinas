class_name MedievalUI
extends RefCounted
## Linguagem visual da interface (ART_DIRECTION.md): pergaminho, madeira,
## metal dourado e gemas — com legibilidade e alvos de toque grandes no
## mobile. Compartilhado entre HUD e menu para a identidade ser uma só.

const PARCHMENT: Color = Color(0.953, 0.886, 0.722)
const PARCHMENT_DARK: Color = Color(0.90, 0.79, 0.58)
const INK: Color = Color(0.24, 0.14, 0.07)
const WOOD: Color = Color(0.42, 0.26, 0.12)
const WOOD_LIGHT: Color = Color(0.56, 0.36, 0.18)
const GOLD: Color = Color(0.957, 0.725, 0.259)
const ICE: Color = Color(0.16, 0.42, 0.68)
const NATURE: Color = Color(0.18, 0.46, 0.24)


static func parchment_panel(alpha: float = 0.96) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	var bg: Color = PARCHMENT
	bg.a = alpha
	style.bg_color = bg
	style.border_color = WOOD
	style.set_border_width_all(4)
	style.set_corner_radius_all(16)
	style.shadow_color = Color(0.05, 0.03, 0.10, 0.45)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 4)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	return style


static func wood_panel(alpha: float = 0.95) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	var bg: Color = WOOD
	bg.a = alpha
	style.bg_color = bg
	style.border_color = GOLD
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.shadow_color = Color(0.05, 0.03, 0.10, 0.5)
	style.shadow_size = 7
	style.shadow_offset = Vector2(0, 4)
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
	var normal := StyleBoxFlat.new()
	normal.bg_color = base
	normal.border_color = GOLD
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(15)
	normal.shadow_color = Color(0.05, 0.03, 0.10, 0.55)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 4)
	button.add_theme_stylebox_override("normal", normal)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = base.lightened(0.22)
	hover.border_color = Color(1.0, 0.86, 0.45)
	hover.set_border_width_all(4)
	button.add_theme_stylebox_override("hover", hover)
	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = base.darkened(0.28)
	pressed.border_color = GOLD.darkened(0.15)
	pressed.shadow_size = 2
	pressed.shadow_offset = Vector2(0, 1)
	pressed.content_margin_top = 6.0
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.30, 0.28, 0.38, 0.88)
	disabled.border_color = Color(0.55, 0.52, 0.62, 0.9)
	disabled.shadow_size = 2
	button.add_theme_stylebox_override("disabled", disabled)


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
