class_name UiSeal
extends Control
## Tilted ink stamp with a short word.

var text := ""
var tint := UiTheme.SEAL


static func make(word: String, color := UiTheme.SEAL, font_size := 24) -> UiSeal:
	var node := UiSeal.new()
	node.text = UiTheme.t(word).to_upper()
	node.tint = color
	node.set_meta("font", font_size)
	var wide := UiTheme.heading_font().get_string_size(node.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	node.custom_minimum_size = Vector2(wide.x + font_size * 1.3, font_size * 1.8)
	node.size = node.custom_minimum_size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


func _draw() -> void:
	var font := UiTheme.heading_font()
	var points: int = get_meta("font")
	var rect := Rect2(Vector2.ZERO, size)
	draw_set_transform(size * 0.5 - (size * 0.5).rotated(-0.06), -0.06)
	draw_colored_polygon(UiNotch.outline(rect, 5.0), Color(UiTheme.SHEET, 0.92))
	for inset in [[1.0, 3.0], [6.0, 1.2]] if points > 20 else [[1.0, 2.2]]:
		var line := UiNotch.outline(rect.grow(-inset[0]), 5.0)
		line.append(line[0])
		draw_polyline(line, tint, inset[1], true)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	draw_string(font, Vector2((size.x - wide) * 0.5, size.y * 0.5 + font.get_ascent(points) * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, tint)
