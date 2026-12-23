class_name UiPlate
extends Control
## Dark hex plate with a coloured rim holding an icon.

var icon := ""
var tint := UiTheme.CYAN


static func make(icon_id: String, color: Color, side := 60.0) -> UiPlate:
	var node := UiPlate.new()
	node.icon = icon_id
	node.tint = color
	node.custom_minimum_size = Vector2(side, side)
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


func _draw() -> void:
	paint(self, size * 0.5, minf(size.x, size.y), icon, tint)


static func paint(ci: CanvasItem, center: Vector2, side: float, icon_id: String, color: Color) -> void:
	# Very dark dyes would vanish against the glass.
	var ink := color.lightened(0.35) if color.get_luminance() < 0.12 else color
	var ring := UiIcon.hexagon(center, side * 0.5, PI / 6.0)
	ci.draw_colored_polygon(ring, UiTheme.DEEP.lerp(color, 0.22))
	ring.append(ring[0])
	ci.draw_polyline(ring, ink, maxf(side * 0.035, 1.5), true)
	UiIcon.paint(ci, icon_id, Rect2(center - Vector2(side, side) * 0.27, Vector2(side, side) * 0.54), ink)
