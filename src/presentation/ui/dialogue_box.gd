class_name DialogueBox
extends Control
## Speech panel at the bottom. play() shows [speaker, text] lines; ask() waits for a choice.
## Cancel on a question picks the last option, which should be the polite "no".

signal finished
signal _answered(index: int)

const SPEEDS := [32.0, 58.0, 110.0, 100000.0]

var _lines: Array = []
var _index := 0
var _typing := 0.0
var _asking := false
var _sheet: Control
var _name_tag: PanelContainer
var _name: Label
var _text: Label
var _more: UiGlyph
var _options: VBoxContainer


func _ready() -> void:
	prepare()


func prepare() -> void:
	if _sheet:
		return
	theme = UiTheme.theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet = Control.new()
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)
	var panel := UiTheme.panel({"pad": Vector2(44, 34), "fill": Color(UiTheme.GLASS, 0.88)})
	panel.name = "panel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(panel)
	_text = UiTheme.paragraph("", 27)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	panel.add_child(_text)
	# Wrapped text asks for too much height until it knows its width.
	panel.minimum_size_changed.connect(_place, CONNECT_DEFERRED)
	_name_tag = UiTheme.panel({"brackets": false, "notch": 8.0})
	_sheet.add_child(_name_tag)
	_name = UiTheme.label("", 23, UiTheme.DEEP, "heading")
	_name_tag.add_child(_name)
	_more = UiGlyph.make("ui_accept")
	_sheet.add_child(_more)
	_options = UiTheme.box(true, 12) as VBoxContainer
	_sheet.add_child(_options)
	resized.connect(_place)
	hide()


func play(lines: Array) -> void:
	prepare()
	_lines = lines
	_index = -1
	_clear_options()
	if lines.is_empty():
		finished.emit.call_deferred()
		return
	show()
	mouse_filter = Control.MOUSE_FILTER_STOP
	if is_inside_tree():
		if get_viewport().gui_get_focus_owner():
			get_viewport().gui_release_focus()
	_advance()
	UiFx.appear(_sheet)


## Shows a question and returns the chosen index. kinds marks the options that move a story on: "main", "side" or "".
func ask(text: String, options: Array, kinds: Array = []) -> int:
	prepare()
	_clear_options()
	_asking = true
	show()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_say("", text)
	_typing = text.length()
	_text.visible_ratio = 1.0
	for i in options.size():
		var button := UiButton.make(str(options[i]), _answer.bind(i))
		button.custom_minimum_size = Vector2(330, 56)
		if i < kinds.size() and kinds[i] != "":
			_mark_story(button, kinds[i])
		_options.add_child(button)
	_place()
	UiFx.appear(_sheet)
	if is_inside_tree() and not options.is_empty():
		UiFx.quiet = true
		_options.get_child(0).grab_focus()
		UiFx.quiet = false
	var choice: int = await _answered
	return choice


## The answer that opens a scene of the story: bright face, its sign and a caption over the title.
func _mark_story(button: UiButton, kind: String) -> void:
	var tint: Color = UiPointers.STORY[kind]
	button.name = "story"
	button.custom_minimum_size = Vector2(400, 78)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state in {"normal": tint, "hover": tint.lightened(0.2), "pressed": tint.darkened(0.2)}:
		var face := UiNotch.make({"fill": {"normal": tint, "hover": tint.lightened(0.2), "pressed": tint.darkened(0.2)}[state], "line": Color.WHITE, "sheen": 0.25, "glow": 8.0})
		face.content_margin_left = 74
		face.content_margin_right = 26
		face.content_margin_top = 30
		face.content_margin_bottom = 9
		button.add_theme_stylebox_override(state, face)
	button.add_theme_stylebox_override("focus", UiNotch.make({"fill": Color.TRANSPARENT, "line": Color.WHITE, "width": 3.0, "grow": 6.0, "glow": 10.0}))
	for ink in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(ink, UiTheme.DEEP)
	button.add_theme_font_override("font", UiTheme.heading_font())
	button.add_theme_font_size_override("font_size", 23)
	var mark := UiIcon.make("bang", 42, UiTheme.DEEP)
	mark.position = Vector2(18, 18)
	button.add_child(mark)
	var caption := UiTheme.label("HISTORIA PRINCIPAL" if kind == "main" else "HISTORIA SECUNDARIA", 14, UiTheme.DEEP, "bold")
	caption.position = Vector2(74, 10)
	button.add_child(caption)


func is_busy() -> bool:
	return visible


func _answer(index: int) -> void:
	_asking = false
	_clear_options()
	hide()
	_answered.emit(index)


func _clear_options() -> void:
	for child in _options.get_children():
		_options.remove_child(child)
		child.queue_free()


func _advance() -> void:
	_index += 1
	if _index >= _lines.size():
		hide()
		finished.emit()
		return
	_say(str(_lines[_index][0]), str(_lines[_index][1]))
	UiFx.play("talk")


func _say(speaker: String, text: String) -> void:
	var player: String = Game.session.state.trainer.name if Game.session else ""
	var own := speaker == "{nombre}"
	_name.text = UiTheme.t(speaker).replace("{nombre}", player)
	_name_tag.visible = speaker != ""
	_name_tag.add_theme_stylebox_override("panel", UiNotch.make({"fill": UiTheme.TEXT if own else UiTheme.CYAN, "line": UiTheme.TEXT, "notch": 8.0, "pad": Vector2(22, 5)}))
	_text.text = UiTheme.t(text).replace("{nombre}", player)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if speaker != "" or _asking else HORIZONTAL_ALIGNMENT_CENTER
	_text.visible_characters = 0
	_typing = 0.0
	_place()


func _process(delta: float) -> void:
	if not visible:
		return
	var total := _text.text.length()
	if _typing < total:
		var before := int(_typing)
		_typing = minf(_typing + delta * SPEEDS[clampi(int(UiSettings.value("text_speed")), 0, 3)], total)
		_text.visible_characters = -1 if _typing >= total else int(_typing)
		if int(_typing) / 5 != before / 5 and _typing < total:
			UiFx.play("talk")
	_more.visible = _typing >= total and not _asking
	_more.modulate.a = 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.006)


func _place() -> void:
	var panel: Control = _sheet.get_node("panel")
	var wide := minf(size.x - 120.0, 1160.0)
	_text.custom_minimum_size.x = wide - 88.0
	var tall := maxf(176.0, panel.get_combined_minimum_size().y)
	var at := Vector2((size.x - wide) * 0.5, size.y - tall - 38.0)
	panel.position = at
	panel.size = Vector2(wide, tall)
	_name_tag.reset_size()
	_name_tag.position = at + Vector2(38, -26)
	_more.size = _more.custom_minimum_size
	_more.position = at + Vector2(wide - _more.size.x - 28, tall - 46)
	_options.reset_size()
	_options.position = at + Vector2(wide - maxf(_options.size.x, 330.0) - 26, -_options.get_combined_minimum_size().y - 16)


func _next() -> void:
	if _typing < _text.text.length():
		_typing = _text.text.length()
		_text.visible_characters = -1
	else:
		_advance()


func _gui_input(event: InputEvent) -> void:
	if not _asking and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_next()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.is_echo():
		return
	if _asking:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			UiFx.play("cancel")
			_answer(_options.get_child_count() - 1)
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_next()
