class_name UiStatBar
extends Control
## Ruler-like gauge: outlined, with tick marks every tenth.

var ratio := 1.0
var tint := UiTheme.SEA
var ticks := true


static func make(value: float, color: Color, height := 14.0, with_ticks := true) -> UiStatBar:
	var node := UiStatBar.new()
	node.ratio = clampf(value, 0.0, 1.0)
	node.tint = color
	node.ticks = with_ticks
	node.custom_minimum_size = Vector2(60, height)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func health_color(value: float) -> Color:
	return UiTheme.SEAL if value <= 0.3 else (UiTheme.BRASS if value <= 0.65 else Color("5c9a48"))


func set_ratio(value: float, animate := true) -> void:
	value = clampf(value, 0.0, 1.0)
	if animate and is_inside_tree():
		create_tween().tween_method(_apply, ratio, value, 0.22)
	else:
		_apply(value)


func _apply(value: float) -> void:
	ratio = value
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiTheme.AGED)
	if ratio > 0.0:
		draw_rect(Rect2(0, 0, size.x * ratio, size.y), tint)
		draw_rect(Rect2(0, 0, size.x * ratio, size.y * 0.32), Color(1, 1, 1, 0.22))
	if ticks:
		for i in range(1, 10):
			draw_line(Vector2(size.x * i / 10.0, size.y * 0.55), Vector2(size.x * i / 10.0, size.y), Color(UiTheme.INK, 0.45), 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), UiTheme.INK, false, 1.6)
