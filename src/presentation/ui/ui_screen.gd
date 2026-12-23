class_name UiScreen
extends Control
## Base of every full-screen menu: manual page, header, footer hints, focus and closing.
## Subclasses fill `body` in _build() and choose the starting control in _first_focus().

signal closed

const MAX_WIDTH := 1680.0

var body: BoxContainer
var _built := false
var _locale := ""
var _page: MarginContainer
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
	_page = MarginContainer.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_page)
	_page.minimum_size_changed.connect(_snap, CONNECT_DEFERRED)
	var column := UiTheme.box(true, 18)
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
	_status = UiTheme.label("", 21, UiTheme.SEAL_TEXT, "bold")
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
	_title = UiTheme.label(title, 42, UiTheme.INDIGO, "heading")
	_subtitle = UiTheme.label(subtitle, 20, UiTheme.SOFT)
	words.add_child(_title)
	words.add_child(_subtitle)
	_header.add_child(words)
	_money = null
	if wallet and session():
		var level_box := UiTheme.box(true, 4)
		level_box.custom_minimum_size.x = 210
		level_box.alignment = BoxContainer.ALIGNMENT_CENTER
		_level = UiTheme.label("", 19, UiTheme.INK, "bold")
		_level_bar = UiStatBar.make(0, UiTheme.INDIGO, 12)
		level_box.add_child(_level)
		level_box.add_child(_level_bar)
		_header.add_child(level_box)
		var purse := UiTheme.panel({"pad": Vector2(18, 8), "notch": 8.0, "drop": Vector2(2, 3)})
		purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var row := UiTheme.box(false, 10)
		row.add_child(UiIcon.make("ryo", 28, Color("8a6020")))
		_money = UiTheme.label("", 27, UiTheme.INK, "heading")
		row.add_child(_money)
		row.add_child(UiTheme.label("ryo", 18, UiTheme.SOFT))
		purse.add_child(row)
		_header.add_child(purse)


func refresh_wallet() -> void:
	if _money == null or session() == null:
		return
	var trainer: Dictionary = session().state.trainer
	_money.text = UiTheme.money(session().state.ryo)
	_level.text = UiTheme.t("Artesano nivel %d") % trainer.level
	var top: bool = trainer.level >= Progression.CAPS.trainer
	_level_bar.set_ratio(1.0 if top else float(trainer.xp) / Progression.needed("trainer", trainer.level))


## hints: [[action, caption], ...]. The one for ui_cancel is also a touch target.
func set_hints(hints: Array) -> void:
	for child in _hints.get_children():
		child.queue_free()
	for hint in hints:
		var row := UiTheme.box(false, 8)
		row.custom_minimum_size.y = 48
		row.add_child(UiGlyph.make(hint[0]))
		row.add_child(UiTheme.label(hint[1], 19, UiTheme.INK, "bold"))
		if hint[0] == "ui_cancel":
			row.mouse_filter = Control.MOUSE_FILTER_STOP
			row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			row.gui_input.connect(func(event: InputEvent) -> void:
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
					_cancel())
		_hints.add_child(row)


func say(text: String, good := false) -> void:
	_status.text = UiTheme.t(text)
	_status.add_theme_color_override("font_color", UiTheme.GOOD if good else UiTheme.SEAL_TEXT)
	if is_inside_tree():
		_status.modulate.a = 0.0
		_status.create_tween().tween_property(_status, "modulate:a", 1.0, 0.15)


## Asks before something that cannot be undone. Focus goes back to where it was.
func confirm(text: String, yes: String, action: Callable) -> void:
	if _confirm:
		return
	var before := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	_page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_confirm = UiConfirm.make(text, yes)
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
	_page.add_theme_constant_override("margin_left", int(maxf(side, 88.0)))
	_page.add_theme_constant_override("margin_right", int(side))
	_page.add_theme_constant_override("margin_top", 30)
	_page.add_theme_constant_override("margin_bottom", 20)
	queue_redraw()


func _draw() -> void:
	draw_page(self, size)


## Drawing sheet: fine grid, ruled frame with zone marks, and a dimensioned joint in the corner.
static func draw_page(ci: Control, area: Vector2) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, area), UiTheme.PAPER)
	draw_grid(ci, area)
	_sketch_joint(ci, area - Vector2(190, 150))
	var ink := Color(UiTheme.INK, 0.8)
	ci.draw_rect(Rect2(Vector2(52, 12), area - Vector2(64, 24)), ink, false, 1.8)
	ci.draw_rect(Rect2(Vector2(12, 12), Vector2(40, area.y - 24)), UiTheme.INDIGO)
	ci.draw_rect(Rect2(Vector2(12, 12), Vector2(40, area.y - 24)), ink, false, 1.8)
	var zones := 6
	var tall := (area.y - 24.0) / zones
	for i in zones:
		var y := 12.0 + tall * i
		if i > 0:
			ci.draw_line(Vector2(12, y), Vector2(52, y), UiTheme.PAPER, 1.5)
		ci.draw_string(UiTheme.heading_font(), Vector2(12, y + tall * 0.5 + 7), "ABCDEF"[i], HORIZONTAL_ALIGNMENT_CENTER, 40, 20, UiTheme.PAPER)


## Hairlines (width -1) so the grid survives scaled windows.
static func draw_grid(ci: CanvasItem, area: Vector2) -> void:
	for x in range(20, int(area.x), 20):
		ci.draw_line(Vector2(x, 0), Vector2(x, area.y), Color(UiTheme.INDIGO, 0.12 if x % 100 == 0 else 0.05), -1.0)
	for y in range(20, int(area.y), 20):
		ci.draw_line(Vector2(0, y), Vector2(area.x, y), Color(UiTheme.INDIGO, 0.12 if y % 100 == 0 else 0.05), -1.0)


static func _sketch_joint(ci: CanvasItem, at: Vector2) -> void:
	var line := Color(UiTheme.INDIGO, 0.2)
	for radius in [132.0, 120.0, 74.0, 30.0]:
		ci.draw_arc(at, radius, 0, TAU, 72, line, 1.6, true)
	for i in 6:
		var bolt := at + Vector2.from_angle(i * TAU / 6.0 + 0.26) * 97.0
		var hex := UiIcon.hexagon(bolt, 13.0, i * 0.4)
		hex.append(hex[0])
		ci.draw_polyline(hex, line, 1.5, true)
		ci.draw_arc(bolt, 6.0, 0, TAU, 16, line, 1.2, true)
	ci.draw_dashed_line(at - Vector2(160, 0), at + Vector2(160, 0), line, 1.2, 14.0)
	ci.draw_dashed_line(at - Vector2(0, 160), at + Vector2(0, 130), line, 1.2, 14.0)
	draw_dimension(ci, at + Vector2(-132, -150), at + Vector2(132, -150), "Ø 264", line)


## Dimension line with arrowheads and a centred figure.
static func draw_dimension(ci: CanvasItem, from: Vector2, to: Vector2, text: String, color: Color) -> void:
	var way := (to - from).normalized()
	var side := way.orthogonal()
	ci.draw_line(from, to, color, 1.4, true)
	for tip in [[from, way], [to, -way]]:
		ci.draw_colored_polygon(PackedVector2Array([tip[0], tip[0] + tip[1] * 12 + side * 3.5, tip[0] + tip[1] * 12 - side * 3.5]), color)
		ci.draw_line(tip[0] - side * 9, tip[0] + side * 9, color, 1.4, true)
	var font := UiTheme.heading_font()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var place := Vector2(-wide * 0.5, -6) if absf(way.x) > absf(way.y) else Vector2(9, 5)
	ci.draw_string(font, (from + to) * 0.5 + place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)
