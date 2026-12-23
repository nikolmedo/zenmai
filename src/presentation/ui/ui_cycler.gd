class_name UiCycler
extends Control
## One focusable row to pick a value with left and right. Shows a name or a colour chip.

signal changed(value: Variant)

var caption := ""
var options: Array = [] ## [{value, label?, swatch?}]
var index := 0


static func make(title: String, choices: Array, current: Variant, action: Callable) -> UiCycler:
	var node := UiCycler.new()
	node.caption = UiTheme.t(title)
	node.options = choices
	for i in choices.size():
		if choices[i].value == current:
			node.index = i
	node.custom_minimum_size = Vector2(320, 54)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.focus_mode = Control.FOCUS_ALL
	node.changed.connect(action)
	return node


func _ready() -> void:
	focus_entered.connect(func() -> void:
		UiFx.play("move")
		queue_redraw())
	focus_exited.connect(queue_redraw)
	mouse_entered.connect(grab_focus)


func value() -> Variant:
	return options[index].value


func step(direction: int) -> void:
	if options.size() < 2:
		return
	index = posmod(index + direction, options.size())
	UiFx.play("move")
	queue_redraw()
	changed.emit(value())


func _gui_input(event: InputEvent) -> void:
	var direction := 0
	if event.is_action_pressed("ui_left", true):
		direction = -1
	elif event.is_action_pressed("ui_right", true) or event.is_action_pressed("ui_accept"):
		direction = 1
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		direction = -1 if event.position.x < _left_edge() + 60.0 and event.position.x > _left_edge() - 10.0 else 1
	if direction != 0:
		accept_event()
		step(direction)


func _left_edge() -> float:
	return maxf(size.x * 0.42, UiTheme.bold_font().get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 34.0)


func _draw() -> void:
	draw_style_box(get_theme_stylebox("normal", "Button"), Rect2(Vector2.ZERO, size))
	if has_focus():
		draw_style_box(get_theme_stylebox("focus", "Button"), Rect2(Vector2.ZERO, size))
	var font := UiTheme.bold_font()
	var base := size.y * 0.5 + 7.0
	draw_string(font, Vector2(20, base), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiTheme.SOFT)
	var left := _left_edge()
	var ink := UiTheme.CYAN if has_focus() else UiTheme.SOFT
	if options.size() > 1:
		UiIcon.paint(self, "left", Rect2(left + 12, size.y * 0.5 - 11, 22, 22), ink)
		UiIcon.paint(self, "right", Rect2(size.x - 36, size.y * 0.5 - 11, 22, 22), ink)
	var area := Rect2(left + 44, 0, size.x - left - 90, size.y)
	var option: Dictionary = options[index]
	if option.has("swatch"):
		# All chips in a row, the chosen one raised.
		var gap := minf(area.size.x / options.size(), 40.0)
		var start := area.position.x + (area.size.x - gap * options.size()) * 0.5
		for i in options.size():
			var at := Vector2(start + gap * (i + 0.5), size.y * 0.5)
			var on := i == index
			draw_circle(at, 15.5 if on else 9.5, UiTheme.AMBER if on else Color(UiTheme.DEEP, 0.9))
			draw_circle(at, 12.5 if on else 8.0, options[i].swatch)
	else:
		draw_string(font, Vector2(area.position.x, base), UiTheme.t(option.label), HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 20, UiTheme.TEXT)
