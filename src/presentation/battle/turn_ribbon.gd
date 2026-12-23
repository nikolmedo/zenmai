class_name TurnRibbon
extends Control
## Upcoming turns, one glass tag each; the first is the robot acting now.

const TAG := Vector2(126, 34)
const COUNT := 7

var portraits := {} ## fighter id -> UiShot owned by its status card
var _order: Array[Fighter] = []
var _slide := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(TAG.x * COUNT + 48, 60)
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
		# Family colour behind the head of the robot.
		var plate := Rect2(box.position + Vector2(0, 3 if not first else 0), Vector2(box.size.y, box.size.y - (3 if not first else 0)))
		var family: Color = UiTheme.FAMILIES.get(who.families.torso, UiTheme.CYAN)
		draw_rect(plate, family)
		if portraits.has(who.id) and portraits[who.id].is_inside_tree():
			portraits[who.id].paint(self, plate.grow(-1.0))
		if not first:
			draw_rect(Rect2(box.position.x, box.end.y - 3, box.size.x, 3), family)
		var hub := Vector2(plate.end.x - 6, box.get_center().y)
		var points := 17 if first else 14
		BattleInk.text(self, hub + Vector2(13, 0), BattleInk.short_name(who.label, box.size.x - plate.size.x - 14, points), points, UiTheme.DEEP if first else UiTheme.TEXT,
			HORIZONTAL_ALIGNMENT_LEFT, null, box.size.x - plate.size.x - 14)
		x += box.size.x + 6
