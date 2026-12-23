class_name UiStatBar
extends Control
## Short gauge split in slanted segments. With a reference it also marks what would be won or lost.

var ratio := 1.0
var tint := UiTheme.CYAN
var segments := 10
var reference := -1.0 ## 0-1, or negative for none
var less_is_better := false


static func make(value: float, color: Color, height := 10.0, with_ticks := true) -> UiStatBar:
	var node := UiStatBar.new()
	node.ratio = clampf(value, 0.0, 1.0)
	node.tint = color
	node.segments = 10 if with_ticks else 1
	node.custom_minimum_size = Vector2(60, height)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func health_color(value: float) -> Color:
	return UiTheme.DANGER if value <= 0.3 else (Color("ffd24d") if value <= 0.65 else UiTheme.GOOD)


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
	paint(self, Rect2(Vector2.ZERO, size), ratio, tint, segments)
	if reference >= 0.0 and absf(reference - ratio) > 0.004:
		var better := (ratio < reference) == less_is_better
		paint(self, Rect2(Vector2.ZERO, size), maxf(ratio, reference), UiTheme.GOOD if better else UiTheme.DANGER, segments, minf(ratio, reference), false)


## Fills from `start` to `value`; other controls draw their gauges with it.
static func paint(ci: CanvasItem, rect: Rect2, value: float, color: Color, parts := 10, start := 0.0, track := true) -> void:
	var gap := 2.0 if parts > 1 else 0.0
	var wide := (rect.size.x + gap) / parts - gap
	var lean := minf(rect.size.y * 0.35, wide * 0.4)
	for i in parts:
		var x := rect.position.x + i * (wide + gap)
		if track:
			_piece(ci, x, rect, wide, lean, UiTheme.TRACK)
		var from := clampf(start * parts - i, 0.0, 1.0)
		var to := clampf(value * parts - i, 0.0, 1.0)
		if to - from > 0.02:
			_piece(ci, x + wide * from, rect, wide * (to - from), lean, color)


static func _piece(ci: CanvasItem, x: float, rect: Rect2, wide: float, lean: float, color: Color) -> void:
	var top := rect.position.y
	var low := rect.end.y
	lean = minf(lean, wide * 0.5)
	ci.draw_primitive(PackedVector2Array([Vector2(x + lean, top), Vector2(x + wide, top), Vector2(x + wide - lean, low), Vector2(x, low)]),
		PackedColorArray([color.lightened(0.18), color.lightened(0.18), color, color]), PackedVector2Array())
