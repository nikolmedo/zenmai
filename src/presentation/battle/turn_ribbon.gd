class_name TurnRibbon
extends Control
## Upcoming turns, one glass tag each; the first is the robot acting now.

const TAG := Vector2(112, 30)
const COUNT := 7

var _order: Array[Fighter] = []
var _slide := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(TAG.x * COUNT + 40, 56)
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
	draw_line(Vector2(0, 14), Vector2(size.x, 14), Color(UiTheme.TEXT, 0.35), 1.0)
	var x := 4.0 + _slide * TAG.x * 0.6
	for i in _order.size():
		var who := _order[i]
		var first := i == 0
		var box := Rect2(x, 14, TAG.x + (26 if first else -8), TAG.y + (6 if first else 0))
		if box.end.x > size.x:
			break
		var tone := BattleInk.TEAM[who.team]
		draw_style_box(UiNotch.make({"fill": UiTheme.AMBER if first else UiTheme.GLASS, "line": UiTheme.TEXT if first else Color(tone, 0.8), "notch": 8.0}), box)
		if not first:
			draw_rect(Rect2(box.position, Vector2(box.size.x - 8, 3)), tone)
		var hub := Vector2(box.position.x + 15, box.get_center().y)
		for ring: Array in [[8.0, UiTheme.DEEP], [5.8, Color(who.kokoro.color)]]:
			var core := PackedVector2Array()
			for p in BattleFx.hexagon(ring[0]):
				core.append(hub + p)
			draw_colored_polygon(core, ring[1])
		var points := 17 if first else 14
		BattleInk.text(self, hub + Vector2(13, 0), BattleInk.short_name(who.label, box.size.x - 36, points), points, UiTheme.DEEP if first else UiTheme.TEXT,
			HORIZONTAL_ALIGNMENT_LEFT, null, box.size.x - 36)
		x += box.size.x + 6
