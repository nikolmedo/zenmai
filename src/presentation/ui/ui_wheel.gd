class_name UiWheel
extends Control
## Who beats whom: golpe > disparo > corte > golpe, and chispa apart.

const ORDER := ["golpe", "disparo", "corte"]

var highlight := ""


static func make(element := "") -> UiWheel:
	var node := UiWheel.new()
	node.highlight = element
	node.custom_minimum_size = Vector2(260, 82)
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
		draw_circle(at, 26.0 if on else 21.0, UiTheme.INK)
		draw_circle(at, 23.5 if on else 19.5, UiTheme.ELEMENTS[id])
		UiIcon.paint(self, id, Rect2(at - Vector2(13, 13), Vector2(26, 26)), UiTheme.SHEET)
		draw_string(font, Vector2(gap * i, 74), UiTheme.t(UiTheme.ELEMENT_NAMES[id]), HORIZONTAL_ALIGNMENT_CENTER, gap, 17, UiTheme.INK)
		if i < 3:
			var mid := Vector2(gap * (i + 1), 28)
			draw_line(mid - Vector2(12, 0), mid + Vector2(6, 0), UiTheme.INK, 2.5)
			draw_colored_polygon(PackedVector2Array([mid + Vector2(14, 0), mid + Vector2(4, -7), mid + Vector2(4, 7)]), UiTheme.INK)
