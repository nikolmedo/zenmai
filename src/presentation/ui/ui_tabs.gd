class_name UiTabs
extends HBoxContainer
## Notebook index tabs. tab_left and tab_right are forwarded by the screen through step().

signal changed(index: int)

var current := 0
var _buttons: Array[Button] = []


## tabs: [[icon, caption], ...]; an empty caption leaves only the icon.
static func make(tabs: Array) -> UiTabs:
	var node := UiTabs.new()
	node.add_theme_constant_override("separation", 6)
	node.add_child(UiGlyph.make("tab_left"))
	for i in tabs.size():
		var tab := UiButton.make("", node.select.bind(i))
		tab.sound = ""
		var text := UiTheme.label(tabs[i][1], 19, UiTheme.INK, "bold")
		var row := UiTheme.box(false, 8)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		if tabs[i][0] != "":
			row.add_child(UiIcon.make(tabs[i][0], 24))
		row.add_child(text)
		tab.add_child(row)
		var wide := UiTheme.bold_font().get_string_size(UiTheme.t(tabs[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		tab.custom_minimum_size = Vector2(wide + (62 if tabs[i][0] != "" else 34), 50)
		node._buttons.append(tab)
		node.add_child(tab)
	node.add_child(UiGlyph.make("tab_right"))
	node._paint()
	return node


func step(direction: int) -> void:
	select(posmod(current + direction, _buttons.size()))


func select(index: int) -> void:
	if index == current:
		return
	current = index
	_paint()
	UiFx.play("move")
	changed.emit(index)


func button(index: int) -> Button:
	return _buttons[index]


func _paint() -> void:
	for i in _buttons.size():
		var on := i == current
		var style := UiNotch.make({"fill": UiTheme.INDIGO if on else UiTheme.AGED, "line": UiTheme.INK, "notch": 8.0,
			"drop": Vector2.ZERO if on else Vector2(1, 2)})
		for state in ["normal", "hover", "pressed"]:
			_buttons[i].add_theme_stylebox_override(state, style)
		var ink := UiTheme.SHEET if on else UiTheme.INK
		for child in _buttons[i].get_child(0).get_children():
			if child is UiIcon:
				child.color = ink
				child.queue_redraw()
			else:
				child.add_theme_color_override("font_color", ink)
