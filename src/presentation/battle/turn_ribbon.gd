class_name TurnRibbon
extends Control
## Upcoming turns along a dimension line, numbered like the steps of an assembly sheet.

const TAG := Vector2(124, 40)
const COUNT := 7

var _order: Array[Fighter] = []
var _slide := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(TAG.x * COUNT + 90, 84)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_order(order: Array[Fighter]) -> void:
	_order = order
	create_tween().tween_method(func(v: float) -> void:
		_slide = v
		queue_redraw(), 1.0, 0.0, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _draw() -> void:
	if _order.is_empty():
		return
	var sheet := PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x - 22, 78), Vector2(22, 78)])
	draw_colored_polygon(sheet, Color(UiTheme.SHEET, 0.93))
	draw_polyline(PackedVector2Array([sheet[0], sheet[3], sheet[2], sheet[1]]), UiTheme.INK, 2.0, true)
	BattleInk.dimension(self, Vector2(40, 18), Vector2(size.x - 40, 18), Color(UiTheme.INK, 0.75))
	var x := 40.0 + _slide * TAG.x * 0.6
	for i in _order.size():
		var who := _order[i]
		var first := i == 0
		var box := Rect2(x, 31, TAG.x + (30 if first else -10), TAG.y)
		if box.end.x > size.x - 26:
			break
		draw_line(Vector2(box.position.x + 14, 10), Vector2(box.position.x + 14, 31), UiTheme.INK, 1.5)
		var tone := BattleInk.TEAM[who.team]
		var tag := PackedVector2Array([box.position, Vector2(box.end.x - 9, box.position.y), Vector2(box.end.x, box.position.y + 9), box.end, Vector2(box.position.x + 9, box.end.y), Vector2(box.position.x, box.end.y - 9)])
		draw_colored_polygon(tag, tone if first else Color.WHITE)
		tag.append(tag[0])
		draw_polyline(tag, UiTheme.INK if first else tone, 2.0, true)
		var hub := Vector2(box.position.x + 18, box.get_center().y)
		for ring: Array in [[9.0, UiTheme.SHEET if first else UiTheme.INK], [6.5, Color(who.kokoro.color)]]:
			var core := PackedVector2Array()
			for p in BattleFx.hexagon(ring[0]):
				core.append(hub + p)
			draw_colored_polygon(core, ring[1])
		BattleInk.text(self, hub + Vector2(15, 0), BattleInk.short_name(who.label, box.size.x - 42, 19 if first else 16), 19 if first else 16, UiTheme.SHEET if first else UiTheme.INK,
			HORIZONTAL_ALIGNMENT_LEFT, null, box.size.x - 42)
		x += box.size.x + 8
