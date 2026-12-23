class_name UiWheel
extends Control
## Who beats whom: golpe > disparo > corte > golpe, and chispa apart.

const ORDER := ["golpe", "disparo", "corte"]

var highlight := ""


static func make(element := "") -> UiWheel:
	var node := UiWheel.new()
	node.highlight = element
	node.custom_minimum_size = Vector2(260, 78)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


func _draw() -> void:
	var font := UiTheme.bold_font()
	var gap := size.x / 4.0
	for i in 4:
		var id: String = (ORDER + ["golpe"])[i]
		var at := Vector2(gap * (i + 0.5), 28)
		var on := id == highlight
		var tone: Color = UiTheme.ELEMENTS[id]
		var ring := UiIcon.hexagon(at, 25.0 if on else 19.0, PI / 6.0)
		draw_colored_polygon(ring, tone if on else UiTheme.DEEP.lerp(tone, 0.2))
		ring.append(ring[0])
		draw_polyline(ring, tone, 1.5, true)
		UiIcon.paint(self, id, Rect2(at - Vector2(11, 11), Vector2(22, 22)), UiTheme.DEEP if on else tone)
		draw_string(font, Vector2(gap * i, 72), UiTheme.t(UiTheme.ELEMENT_NAMES[id]), HORIZONTAL_ALIGNMENT_CENTER, gap, 15, UiTheme.TEXT if on else UiTheme.SOFT)
		if i < 3:
			var mid := Vector2(gap * (i + 1), 28)
			draw_line(mid - Vector2(11, 0), mid + Vector2(5, 0), UiTheme.SOFT, 1.5)
			draw_colored_polygon(PackedVector2Array([mid + Vector2(11, 0), mid + Vector2(4, -5), mid + Vector2(4, 5)]), UiTheme.SOFT)
