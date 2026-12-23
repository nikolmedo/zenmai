class_name ActionRow
extends Button
## One line of the work order: element stamp, name, origin and cost in springs.

var action := {}
var note := ""


static func make(data: Dictionary, small: String, chosen: Callable) -> ActionRow:
	var node := ActionRow.new()
	node.action = data
	node.note = small
	node.custom_minimum_size = Vector2(440, 52)
	# Unusable actions stay focusable so their description can be read; pressing them only sounds.
	node.focus_mode = Control.FOCUS_ALL
	node.pressed.connect(func() -> void:
		if data.usable:
			chosen.call()
		else:
			Audio.play("cancel"))
	node.mouse_entered.connect(node.grab_focus)
	node.focus_entered.connect(func() -> void: Audio.play("move"))
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		node.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	return node


func _draw() -> void:
	var tone := UiTheme.INK if action.usable else Color(UiTheme.INK, 0.5)
	if has_focus():
		var arrow := PackedVector2Array([Vector2(0, 3), Vector2(size.x - 14, 3), Vector2(size.x, 17), Vector2(size.x, size.y - 3), Vector2(14, size.y - 3), Vector2(0, size.y - 17)])
		draw_colored_polygon(arrow, BattleInk.LIT if action.usable else Color(UiTheme.AGED, 0.8))
		arrow.append(arrow[0])
		draw_polyline(arrow, UiTheme.SEAL if action.usable else Color(UiTheme.INK, 0.4), 2.5, true)
	else:
		draw_line(Vector2(4, size.y), Vector2(size.x - 4, size.y), Color(UiTheme.INDIGO, 0.3), 1.0)
	BattleInk.element(self, Vector2(30, size.y * 0.5), 18, action.get("element", ""), not action.usable)
	BattleInk.text(self, Vector2(60, 17), I18n.text(action.name), 21, tone, HORIZONTAL_ALIGNMENT_LEFT, null, 250)
	BattleInk.text(self, Vector2(60, 38), note, 15, UiTheme.SOFT if action.usable else UiTheme.SEAL_TEXT, HORIZONTAL_ALIGNMENT_LEFT, UiTheme.body_font(), 250)
	var cost: int = action.get("cost", 0)
	if action.id == "wind":
		BattleInk.text(self, Vector2(size.x - 84, size.y * 0.5), "+3", 20, UiTheme.GOOD, HORIZONTAL_ALIGNMENT_RIGHT)
		BattleInk.coils(self, Vector2(size.x - 66, size.y * 0.5), 22, 3, 3, 20)
	elif cost > 0:
		BattleInk.coils(self, Vector2(size.x - 26 - (cost - 1) * 20, size.y * 0.5), 22, cost if action.usable else 0, cost, 20)
