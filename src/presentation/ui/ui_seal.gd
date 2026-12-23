class_name UiSeal
extends Control
## Bright tag with a short word: solid for the chosen item, outlined for the rest.

var text := ""
var tint := UiTheme.AMBER


static func make(word: String, color := UiTheme.AMBER, font_size := 24) -> UiSeal:
	var node := UiSeal.new()
	node.text = UiTheme.t(word).to_upper()
	node.tint = color
	node.set_meta("font", font_size)
	var wide := UiTheme.heading_font().get_string_size(node.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	node.custom_minimum_size = Vector2(wide.x + font_size * 1.2, font_size * 1.65)
	node.size = node.custom_minimum_size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


func _draw() -> void:
	var font := UiTheme.heading_font()
	var points: int = get_meta("font")
	var solid := tint == UiTheme.AMBER
	var shape := UiNotch.outline(Rect2(Vector2.ZERO, size), points * 0.35)
	draw_colored_polygon(shape, tint if solid else Color(UiTheme.DEEP, 0.7))
	shape.append(shape[0])
	draw_polyline(shape, tint, 1.5, true)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	draw_string(font, Vector2((size.x - wide) * 0.5, size.y * 0.5 + (font.get_ascent(points) - font.get_descent(points)) * 0.5), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, points, UiTheme.DEEP if solid else tint)
