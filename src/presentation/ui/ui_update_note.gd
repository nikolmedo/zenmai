class_name UiUpdateNote
extends PanelContainer
## Corner note of the title about a new version, kin to UiSaveBadge: a gear and a gauge while it downloads, or why it
## could not, or has to be done by hand. The question and the wait before restarting are cards made here too.

var _icon: UiIcon
var _head: Label
var _detail: Label
var _bar: UiStatBar
var _shown := Updates.State.NONE


func _init() -> void:
	theme = UiTheme.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_theme_stylebox_override("panel", UiNotch.make({"fill": Color(UiTheme.GLASS, 0.94), "line": UiTheme.LINE, "accent": UiTheme.CYAN, "notch": 12.0, "pad": Vector2(22, 14)}))
	var row := UiTheme.box(false, 16)
	add_child(row)
	_icon = UiIcon.make("gear", 38, UiTheme.CYAN)
	_icon.pivot_offset = Vector2(19, 19)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_icon)
	var words := UiTheme.box(true, 6)
	words.custom_minimum_size.x = 320
	row.add_child(words)
	_head = UiTheme.label("", 21, UiTheme.TEXT, "bold")
	_detail = UiTheme.paragraph("", 18, UiTheme.SOFT)
	_bar = UiStatBar.make(0.0, UiTheme.CYAN, 8)
	for node: Control in [_head, _detail, _bar]:
		words.add_child(node)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_left = -48
	offset_right = -48
	offset_top = 36
	offset_bottom = 36
	minimum_size_changed.connect(reset_size, CONNECT_DEFERRED) # a wrapped line asks for too much height at first
	hide()


func _ready() -> void:
	Updates.changed.connect(refresh)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _head and is_inside_tree():
		refresh()


func _process(delta: float) -> void:
	if _shown == Updates.State.DOWNLOADING:
		_icon.rotation += delta * 2.0
		_tell_progress()


func refresh() -> void:
	var before := _shown
	_shown = Updates.state
	visible = _shown in [Updates.State.DOWNLOADING, Updates.State.BY_HAND, Updates.State.CUT]
	if not visible:
		return
	var loading := _shown == Updates.State.DOWNLOADING
	_icon.id = "gear" if loading else "bang"
	_icon.rotation = 0.0
	_icon.queue_redraw()
	_bar.visible = loading
	if loading:
		_head.text = UiTheme.t("Downloading version %s") % Updates.version
		_tell_progress()
	elif _shown == Updates.State.CUT:
		_head.text = UiTheme.t("Version %s could not be downloaded") % Updates.version
		_detail.text = UiTheme.t("It will try again next time you play.")
	else:
		_head.text = UiTheme.t("Version %s is out") % Updates.version
		_detail.text = UiTheme.t("Move the game to Applications so that it can update itself.") if Updates.is_translocated() \
			else UiTheme.t("The game cannot update itself in this folder: download it from the menu.")
	reset_size()
	if _shown != before and is_inside_tree():
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.2)


func _tell_progress() -> void:
	_detail.text = UiTheme.t("%d %% · you can play meanwhile") % int(Updates.progress * 100.0)
	_bar.set_ratio(Updates.progress, false)


## Top of the card that asks whether to restart: what is ready, and from which version to which.
static func heading() -> Control:
	var row := UiTheme.box(false, 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(UiPlate.make("level", UiTheme.CYAN, 76))
	var words := UiTheme.box(true, 8)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	words.add_child(UiTheme.label("New version ready", 32, UiTheme.TEXT, "heading"))
	var jump := UiTheme.box(false, 10)
	words.add_child(jump)
	jump.add_child(_tag(Updates.installed, UiTheme.SOFT, Color(UiTheme.TEXT, 0.2)))
	var arrow := UiIcon.make("right", 18, UiTheme.CYAN)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	jump.add_child(arrow)
	jump.add_child(_tag(Updates.version, UiTheme.CYAN, UiTheme.CYAN))
	return row


## Covers the title from the moment the player accepts until the game restarts.
static func wait_card() -> Control:
	var cover := Control.new()
	var row := UiTheme.box(false, 24)
	UiConfirm.lay_card(cover, row)
	var gear := UiIcon.make("gear", 56, UiTheme.CYAN)
	gear.pivot_offset = Vector2(28, 28)
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(gear)
	gear.tree_entered.connect(func() -> void: gear.create_tween().set_loops().tween_property(gear, "rotation", TAU, 2.0).from(0.0))
	var words := UiTheme.box(true, 6)
	row.add_child(words)
	words.add_child(UiTheme.label(UiTheme.t("Updating to version %s") % Updates.version, 28, UiTheme.TEXT, "heading"))
	words.add_child(UiTheme.label("The game restarts by itself in a moment.", 20, UiTheme.SOFT))
	return cover


static func _tag(text: String, ink: Color, line: Color) -> Control:
	var tag := UiTheme.chip({"pad": Vector2(12, 3), "line": line})
	tag.add_child(UiTheme.label(text, 19, ink, "bold"))
	return tag
