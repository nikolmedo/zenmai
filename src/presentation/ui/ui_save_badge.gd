class_name UiSaveBadge
extends PanelContainer
## Corner note of the automatic save: a gear turns while it saves, then a tick or a cross tells how it went.

const TURNING := 1.1 ## seconds the gear stays at least, so the note can be read

var stage := "" ## "", "saving", "done", "failed"
var _icon: UiIcon
var _words: Label
var _tween: Tween


func _init() -> void:
	theme = UiTheme.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UiNotch.make({"fill": Color(UiTheme.GLASS, 0.92), "line": UiTheme.LINE, "accent": UiTheme.CYAN, "notch": 9.0, "pad": Vector2(18, 9)}))
	var row := UiTheme.box(false, 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_icon = UiIcon.make("gear", 30, UiTheme.CYAN)
	_icon.pivot_offset = Vector2(15, 15)
	row.add_child(_icon)
	_words = UiTheme.label("", 19, UiTheme.TEXT, "bold")
	row.add_child(_words)
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_right = -22
	offset_left = -22
	offset_bottom = -22
	offset_top = -22
	hide()


func _process(delta: float) -> void:
	if stage == "saving":
		_icon.rotation += delta * 4.5


## The file is already written (or not) when this starts: the note only tells it calmly.
func run(ok: bool) -> void:
	if _tween:
		_tween.kill()
	_show("saving", "gear", UiTheme.CYAN, "Guardando partida...")
	modulate.a = 1.0
	show()
	_tween = create_tween()
	_tween.tween_interval(TURNING)
	if ok:
		_tween.tween_callback(_show.bind("done", "check", UiTheme.GOOD, "Partida guardada"))
	else:
		_tween.tween_callback(_show.bind("failed", "cross", UiTheme.DANGER, "No se pudo guardar la partida"))
	_tween.tween_interval(1.8 if ok else 4.0)
	_tween.tween_property(self, "modulate:a", 0.0, 0.25)
	_tween.tween_callback(func() -> void:
		stage = ""
		hide())


func _show(next: String, icon: String, tint: Color, text: String) -> void:
	stage = next
	_icon.id = icon
	_icon.color = tint
	_icon.rotation = 0.0
	_icon.queue_redraw()
	_words.text = UiTheme.t(text)
	reset_size()
