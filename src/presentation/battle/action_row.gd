class_name ActionRow
extends Button
## One line of the command menu: element stamp, name, origin and cost in springs.

var action := {}
var note := ""


static func make(data: Dictionary, small: String, chosen: Callable) -> ActionRow:
	var node := ActionRow.new()
	node.action = data
	node.note = small
	node.custom_minimum_size = Vector2(372, 44)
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
	var tone := UiTheme.TEXT if action.usable else Color(UiTheme.TEXT, 0.45)
	if has_focus():
		var plate := UiNotch.make({"fill": Color(UiTheme.AMBER, 0.3) if action.usable else UiTheme.TRACK, "line": UiTheme.AMBER if action.usable else UiTheme.SOFT, "width": 2.0, "notch": 9.0})
		draw_style_box(plate, Rect2(Vector2(0, 1), size - Vector2(0, 2)))
	else:
		draw_line(Vector2(4, size.y), Vector2(size.x - 4, size.y), Color(UiTheme.CYAN, 0.16), 1.0)
	BattleInk.element(self, Vector2(25, size.y * 0.5), 15, "strike" if action.id == "ram" else action.get("element", ""), not action.usable)
	BattleInk.text(self, Vector2(50, 14), I18n.text(action.name), 18, tone, HORIZONTAL_ALIGNMENT_LEFT, null, 215)
	BattleInk.text(self, Vector2(50, 32), note, 13, UiTheme.SOFT if action.usable else UiTheme.DANGER, HORIZONTAL_ALIGNMENT_LEFT, UiTheme.body_font(), 215)
	var cost: int = action.get("cost", 0)
	if action.id == "wind":
		BattleInk.text(self, Vector2(size.x - 74, size.y * 0.5), "+3", 18, UiTheme.GOOD, HORIZONTAL_ALIGNMENT_RIGHT)
		BattleInk.coils(self, Vector2(size.x - 58, size.y * 0.5), 18, 3, 3, 17)
	elif cost > 0:
		BattleInk.coils(self, Vector2(size.x - 24 - (cost - 1) * 17, size.y * 0.5), 18, cost if action.usable else 0, cost, 17)
