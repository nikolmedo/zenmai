class_name UiPlate
extends Control
## Coloured hex plate holding an icon, like a bolted part tag.

var icon := ""
var tint := UiTheme.INDIGO


static func make(icon_id: String, color: Color, side := 60.0) -> UiPlate:
	var node := UiPlate.new()
	node.icon = icon_id
	node.tint = color
	node.custom_minimum_size = Vector2(side, side)
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


func _draw() -> void:
	var side := minf(size.x, size.y)
	var center := size * 0.5
	var ring := UiIcon.hexagon(center, side * 0.52, PI / 6.0)
	draw_colored_polygon(ring, tint)
	ring.append(ring[0])
	draw_polyline(ring, UiTheme.INK, 2.0, true)
	var inner := UiIcon.hexagon(center, side * 0.44, PI / 6.0)
	inner.append(inner[0])
	draw_polyline(inner, Color(UiTheme.SHEET, 0.6), 1.3, true)
	var ink := UiTheme.INK if tint.get_luminance() > 0.45 else UiTheme.SHEET
	UiIcon.paint(self, icon, Rect2(center - Vector2(side, side) * 0.27, Vector2(side, side) * 0.54), ink)
