class_name TurnRibbon
extends Control
## Upcoming turns, one glass tag each; the first is the robot acting now.

const FIRST := Vector2(152, 40) ## the acting robot, named
const NAMED := 118.0
const HEAD := 36.0 ## compact: those waiting are a head each, leaving an arena's screen clear
const COUNT := 7
const GAP := 6.0

var portraits := {} ## fighter id -> UiShot owned by its status card
var _order: Array[Fighter] = []
var _slide := 0.0
var _next := NAMED
var whole := false ## a round: every turn that is left has to be in the picture


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fit(false)


func fit(compact: bool) -> void:
	_next = HEAD if compact else NAMED
	# Seven named tags need more than the middle of the screen; the last one is dropped.
	var shown := COUNT if compact else COUNT - 1
	custom_minimum_size = Vector2(FIRST.x + (_next + GAP) * (shown - 1) + 12, 52)
	size = custom_minimum_size


func show_order(order: Array[Fighter]) -> void:
	_order = order
	create_tween().tween_method(func(v: float) -> void:
		_slide = v
		queue_redraw(), 1.0, 0.0, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _draw() -> void:
	if _order.is_empty():
		return
	draw_line(Vector2(0, 4), Vector2(size.x, 4), Color(UiTheme.TEXT, 0.35), 1.0)
	var wide := minf(_next, (size.x - FIRST.x - 12.0) / (_order.size() - 1) - GAP) if whole and _order.size() > 1 else _next
	var x := _slide * wide
	for i in _order.size() if whole else mini(_order.size(), COUNT):
		var who := _order[i]
		var first := i == 0
		var box := Rect2(Vector2(x, 4), FIRST if first else Vector2(wide, HEAD))
		if box.end.x > size.x:
			break
		var tone := BattleInk.TEAM[who.team]
		draw_style_box(UiNotch.make({"fill": UiTheme.AMBER if first else UiTheme.GLASS, "line": UiTheme.TEXT if first else Color(tone, 0.8), "notch": 8.0}), box)
		# Family colour behind the head of the robot.
		var plate := Rect2(box.position, Vector2(box.size.y, box.size.y))
		if not first:
			plate = plate.grow(-3.0)
		var family: Color = UiTheme.FAMILIES.get(who.families.torso, UiTheme.CYAN)
		draw_rect(plate, family)
		if portraits.has(who.id) and portraits[who.id].is_inside_tree():
			portraits[who.id].paint(self, plate.grow(-1.0))
		if first:
			var room := box.size.x - plate.size.x - 16
			BattleInk.text(self, Vector2(plate.end.x + 8, box.get_center().y), BattleInk.short_name(who.label, room, 17), 17, UiTheme.DEEP, HORIZONTAL_ALIGNMENT_LEFT, null, room)
		else:
			# A bar in the team's colour tells friend from rival at a glance.
			draw_rect(Rect2(box.position.x, box.end.y - 4, box.size.x - 8, 4), tone)
			var room := box.size.x - plate.size.x - 14
			if room > 20:
				BattleInk.text(self, Vector2(plate.end.x + 7, box.get_center().y - 1), BattleInk.short_name(who.label, room, 14), 14, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_LEFT, null, room)
		x += box.size.x + GAP
