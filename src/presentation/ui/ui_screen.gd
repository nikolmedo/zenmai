class_name UiScreen
extends Control
## Base of every full-screen menu: dark veil or 3D backdrop, header, footer hints, focus and closing.
## Subclasses fill `body` in _build() and choose the starting control in _first_focus().

signal closed

const MAX_WIDTH := 1680.0

var body: BoxContainer
var _built := false
var _locale := ""
var _page: MarginContainer
var _veil: Control
var _staged := false
var _header: HBoxContainer
var _title: Label
var _subtitle: Label
var _money: Label
var _level: Label
var _level_bar: UiStatBar
var _hints: HBoxContainer
var _status: Label
var _confirm: UiConfirm


func _ready() -> void:
	prepare()
	resized.connect(_fit)
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			refresh()
			focus_first())
	_fit()
	UiFx.appear(_page, Vector2.ZERO)
	focus_first()


## Builds the page once. Tests call it directly because their nodes never enter the tree.
func prepare() -> void:
	if _built:
		return
	_built = true
	_locale = TranslationServer.get_locale()
	theme = UiTheme.theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_staged = false
	if _veil == null:
		_veil = Control.new()
		_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_veil.draw.connect(_draw_veil)
		add_child(_veil)
	_page = MarginContainer.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_page)
	_page.minimum_size_changed.connect(_snap, CONNECT_DEFERRED)
	var column := UiTheme.box(true, 14)
	_page.add_child(column)
	_header = UiTheme.box(false, 18)
	column.add_child(_header)
	body = UiTheme.box(false, 24)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	var footer := UiTheme.box(false, 22)
	footer.custom_minimum_size.y = 48
	column.add_child(footer)
	_hints = UiTheme.box(false, 22)
	footer.add_child(_hints)
	_status = UiTheme.label("", 21, UiTheme.DANGER, "bold")
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	footer.add_child(_status)
	_build()
	refresh()
	_fit()


func _build() -> void:
	pass


## Extra room under the header, for screens without tabs.
func loosen_header() -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	body.get_parent().add_child(gap)
	body.get_parent().move_child(gap, body.get_index())


## Uses the model of `stage` as the backdrop of the whole screen.
func show_backdrop(stage: UiStage) -> void:
	stage.mount(self)
	_staged = true
	_veil.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _built and _locale != TranslationServer.get_locale():
		relocalize.call_deferred()


## What the player had open, to restore it after changing the language.
func _snapshot() -> Dictionary:
	return {}


func _restore(_state: Dictionary) -> void:
	pass


## Rebuilds the page in the new language, keeping the section and the focused control.
func relocalize() -> void:
	var state := _snapshot()
	var path := _focus_path()
	_page.free()
	if _confirm:
		_confirm.free()
		_confirm = null
	_built = false
	prepare()
	_restore(state)
	var target: Node = self
	for index in path:
		target = target.get_child(index) if index < target.get_child_count() else null
		if target == null:
			break
	if is_inside_tree() and is_visible_in_tree():
		if target is Control and target != self and target.focus_mode == Control.FOCUS_ALL:
			UiFx.quiet = true
			target.grab_focus()
			UiFx.quiet = false
		else:
			focus_first()


func _focus_path() -> Array[int]:
	var path: Array[int] = []
	var node: Node = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if node == null or not is_ancestor_of(node):
		return path
	while node != self:
		path.push_front(node.get_index())
		node = node.get_parent()
	return path


## Re-reads the session. Called on opening and after every change.
func refresh() -> void:
	refresh_wallet()


func _first_focus() -> Control:
	return find_next_valid_focus()


func focus_first() -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var target := _first_focus()
	if target and target.is_inside_tree():
		UiFx.quiet = true
		target.grab_focus()
		UiFx.quiet = false


func close() -> void:
	UiFx.play("cancel")
	closed.emit()


func session() -> GameSession:
	return Game.session


# --- Page furniture ---

func set_title(title: String, subtitle := "", wallet := true) -> void:
	for child in _header.get_children():
		child.queue_free()
	var words := UiTheme.box(true, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title = UiTheme.label(title, 38, UiTheme.TEXT, "heading")
	_subtitle = UiTheme.label(subtitle, 18, UiTheme.SOFT)
	words.add_child(_title)
	words.add_child(_subtitle)
	_header.add_child(words)
	_money = null
	if wallet and session():
		var level_box := UiTheme.box(true, 6)
		level_box.custom_minimum_size.x = 190
		level_box.alignment = BoxContainer.ALIGNMENT_CENTER
		_level = UiTheme.label("", 18, UiTheme.TEXT, "bold")
		_level_bar = UiStatBar.make(0, UiTheme.CYAN, 8)
		level_box.add_child(_level)
		level_box.add_child(_level_bar)
		_header.add_child(level_box)
		var purse := UiTheme.chip({"pad": Vector2(16, 6)})
		purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var row := UiTheme.box(false, 9)
		row.add_child(UiIcon.make("ryo", 24, UiTheme.CYAN))
		_money = UiTheme.label("", 25, UiTheme.TEXT, "heading")
		row.add_child(_money)
		row.add_child(UiTheme.label("ryo", 16, UiTheme.SOFT))
		purse.add_child(row)
		_header.add_child(purse)


func refresh_wallet() -> void:
	if _money == null or session() == null:
		return
	var trainer: Dictionary = session().state.trainer
	_money.text = UiTheme.money(session().state.ryo)
	_level.text = UiTheme.t("Artisan level %d") % trainer.level
	var top: bool = trainer.level >= Progression.CAPS.trainer
	_level_bar.set_ratio(1.0 if top else float(trainer.xp) / Progression.needed("trainer", trainer.level))


## hints: [[action, caption, on_click?], ...]. The one for ui_cancel is always a touch target.
func set_hints(hints: Array) -> void:
	for child in _hints.get_children():
		child.queue_free()
	for hint in hints:
		var row := UiTheme.box(false, 8)
		row.custom_minimum_size.y = 48
		row.add_child(UiGlyph.make(hint[0]))
		row.add_child(UiTheme.label(hint[1], 18, UiTheme.TEXT, "bold"))
		if hint[0] == "ui_cancel" or hint.size() > 2:
			row.mouse_filter = Control.MOUSE_FILTER_STOP
			row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			row.gui_input.connect(func(event: InputEvent) -> void:
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
					_cancel() if hint.size() < 3 else hint[2].call())
		_hints.add_child(row)


func say(text: String, good := false) -> void:
	_status.text = UiTheme.t(text)
	_status.add_theme_color_override("font_color", UiTheme.GOOD if good else UiTheme.DANGER)
	if is_inside_tree():
		_status.modulate.a = 0.0
		_status.create_tween().tween_property(_status, "modulate:a", 1.0, 0.15)


## Asks before something that cannot be undone. Focus goes back to where it was.
func confirm(text: String, yes: String, action: Callable, no := "Never mind", heading: Control = null) -> void:
	if _confirm:
		return
	var before := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	_page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_confirm = UiConfirm.make(text, yes, no, heading)
	add_child(_confirm)
	_confirm.answered.connect(func(accepted: bool) -> void:
		_confirm.queue_free()
		_confirm = null
		_page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		if is_instance_valid(before) and before.is_inside_tree():
			before.grab_focus()
		if accepted:
			action.call())


# --- Input and drawing ---

func _cancel() -> void:
	close()


func _on_tab(_direction: int) -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _confirm or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()
	elif event.is_action_pressed("tab_left") or event.is_action_pressed("tab_right"):
		get_viewport().set_input_as_handled()
		_on_tab(-1 if event.is_action_pressed("tab_left") else 1)


## Wrapped labels ask for too much height at first; this returns the page to the window size.
func _snap() -> void:
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _fit() -> void:
	if _page == null:
		return
	var side := maxf(48.0, (size.x - MAX_WIDTH) * 0.5)
	_page.add_theme_constant_override("margin_left", int(side))
	_page.add_theme_constant_override("margin_right", int(side))
	_page.add_theme_constant_override("margin_top", 22)
	_page.add_theme_constant_override("margin_bottom", 10)
	_veil.queue_redraw()


## Over the city: a dark glass sheet. Over a 3D backdrop: only bands behind the header and the footer.
func _draw_veil() -> void:
	var area := _veil.size
	if not _staged:
		_veil.draw_rect(Rect2(Vector2.ZERO, area), Color(UiTheme.DEEP, 0.72))
	if _staged: # the room behind is busy up high: the titles get a solid ground
		_veil.draw_rect(Rect2(0, 0, area.x, 94), Color(UiTheme.DEEP, 0.62))
	for band: Array in [[0.0, 130.0, 0.92, 0.0], [area.y - 96.0, area.y, 0.0, 0.92]]:
		var high := Color(UiTheme.DEEP, band[2])
		var low := Color(UiTheme.DEEP, band[3])
		_veil.draw_polygon(PackedVector2Array([Vector2(0, band[0]), Vector2(area.x, band[0]), Vector2(area.x, band[1]), Vector2(0, band[1])]), PackedColorArray([high, high, low, low]))
	# Header line: it steps down next to the title.
	var left := maxf(48.0, (area.x - MAX_WIDTH) * 0.5)
	var line := Color(UiTheme.CYAN, 0.5)
	_veil.draw_polyline(PackedVector2Array([Vector2(0, 94), Vector2(left + 640, 94), Vector2(left + 654, 82), Vector2(area.x, 82)]), line, 1.5, true)
	_veil.draw_line(Vector2(0, area.y - 62), Vector2(area.x, area.y - 62), Color(UiTheme.CYAN, 0.22), 1.0)
