class_name UiKit
extends RefCounted

## Colours, type and controls shared by the score strip and the menus.

const INK := Color(0.055, 0.086, 0.106)
const CHALK := Color(0.965, 0.972, 0.955)
const BALL := Color(0.863, 0.929, 0.196)
const QUIET := Color(0.70, 0.76, 0.77)

const BOLD: FontFile = preload("res://presentation/ui/fonts/BarlowCondensed-Bold.ttf")
const MEDIUM: FontFile = preload("res://presentation/ui/fonts/BarlowCondensed-SemiBold.ttf")


static func text(content: String, size: int, color: Color = CHALK, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = content
	label.add_theme_font_override("font", BOLD if bold else MEDIUM)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


static func fill(color: Color, corner: int = 0, pad: Vector2 = Vector2.ZERO) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(corner)
	box.content_margin_left = pad.x
	box.content_margin_right = pad.x
	box.content_margin_top = pad.y
	box.content_margin_bottom = pad.y
	return box


static func button(content: String, size: int = 28, chosen: bool = false) -> Button:
	var made := Button.new()
	made.text = content
	made.add_theme_font_override("font", BOLD)
	made.add_theme_font_size_override("font_size", size)
	made.custom_minimum_size.y = size + 22.0
	paint(made, chosen)
	return made


static func paint(made: Button, chosen: bool) -> void:
	var pad := Vector2(18.0, 6.0)
	made.add_theme_stylebox_override("normal", fill(BALL if chosen else Color(1, 1, 1, 0.13), 3, pad))
	made.add_theme_stylebox_override("hover", fill(BALL if chosen else Color(1, 1, 1, 0.26), 3, pad))
	made.add_theme_stylebox_override("pressed", fill(BALL, 3, pad))
	var ring := fill(Color.TRANSPARENT, 3, pad)
	ring.set_border_width_all(3)
	ring.border_color = CHALK
	made.add_theme_stylebox_override("focus", ring)
	for state in ["font_color", "font_hover_color", "font_focus_color"]:
		made.add_theme_color_override(state, INK if chosen else CHALK)
	made.add_theme_color_override("font_pressed_color", INK)
