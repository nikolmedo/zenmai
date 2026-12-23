class_name Hud
extends Control
## Exploration overlay: objective, compass map, purse, karakuri condition, prompt and toasts.
## Follows Game.changed by itself; the scene forwards notices to toast(). Never takes focus or mouse.

const MARGIN := 28.0

var _map: UiMiniMap
var _objective: PanelContainer
var _objective_title: Label
var _objective_text: Label
var _objective_distance: Label
var _purse: PanelContainer
var _money: Label
var _level: Label
var _xp: UiStatBar
var _condition: UiCondition
var _prompt: PanelContainer
var _prompt_text: Label
var _toasts: VBoxContainer
var _built := false


func _ready() -> void:
	prepare()
	Game.changed.connect(refresh)


func prepare() -> void:
	if _built:
		return
	_built = true
	theme = UiTheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_objective()
	_map = UiMiniMap.new()
	_corner(_map, Control.PRESET_TOP_RIGHT, Vector2(212, 212))
	_build_purse()
	_condition = UiCondition.new()
	_corner(_condition, Control.PRESET_BOTTOM_LEFT, Vector2(268, 128))
	_build_prompt()
	_toasts = UiTheme.box(true, 8) as VBoxContainer
	add_child(_toasts)
	_toasts.anchor_left = 1.0
	_toasts.anchor_right = 1.0
	_toasts.offset_left = -MARGIN - 400
	_toasts.offset_right = -MARGIN
	_toasts.offset_top = 326
	_ignore_mouse(self)
	refresh()


func _corner(node: Control, preset: Control.LayoutPreset, area: Vector2) -> void:
	node.custom_minimum_size = area
	add_child(node)
	node.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, int(MARGIN))


func _ignore_mouse(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(child)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		refresh()


func _build_objective() -> void:
	_objective = UiTheme.panel({"pad": Vector2(22, 14), "notch": 9.0, "drop": Vector2(3, 4)})
	_objective.position = Vector2(MARGIN, MARGIN)
	_objective.custom_minimum_size.x = 420
	add_child(_objective)
	var row := UiTheme.box(false, 14)
	_objective.add_child(row)
	row.add_child(UiIcon.make("flag", 34, UiTheme.SEAL))
	var words := UiTheme.box(true, 1)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	_objective_title = UiTheme.label("", 21, UiTheme.INDIGO, "heading")
	_objective_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_objective_title)
	_objective_text = UiTheme.paragraph("", 19)
	words.add_child(_objective_text)
	_objective_distance = UiTheme.label("", 21, UiTheme.SEAL_TEXT, "heading")
	_objective_distance.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_objective_distance)
	# Wrapped text asks for too much height until it knows its width.
	_objective.minimum_size_changed.connect(_objective.reset_size, CONNECT_DEFERRED)
	_objective.hide()


func _build_purse() -> void:
	_purse = UiTheme.panel({"pad": Vector2(16, 8), "notch": 8.0, "drop": Vector2(3, 4)})
	_purse.custom_minimum_size.x = 212
	add_child(_purse)
	_purse.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	_purse.offset_top = MARGIN + 222
	_purse.offset_bottom = _purse.offset_top
	var column := UiTheme.box(true, 4)
	_purse.add_child(column)
	var row := UiTheme.box(false, 8)
	column.add_child(row)
	row.add_child(UiIcon.make("ryo", 24, Color("8a6020")))
	_money = UiTheme.label("", 24, UiTheme.INK, "heading")
	_money.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_money)
	_level = UiTheme.label("", 20, UiTheme.INDIGO, "heading")
	row.add_child(_level)
	_xp = UiStatBar.make(0.0, UiTheme.INDIGO, 9, false)
	column.add_child(_xp)


func _build_prompt() -> void:
	_prompt = UiTheme.panel({"pad": Vector2(20, 9), "notch": 8.0, "drop": Vector2(3, 4)})
	add_child(_prompt)
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt.offset_bottom = -54
	_prompt.offset_top = -54
	var row := UiTheme.box(false, 12)
	_prompt.add_child(row)
	row.add_child(UiGlyph.make("interact"))
	_prompt_text = UiTheme.label("", 23, UiTheme.INK, "bold")
	row.add_child(_prompt_text)
	_prompt.hide()


## Re-reads purse, level and damage. Connected to Game.changed.
func refresh() -> void:
	var game: GameSession = Game.session
	if game == null or not _built:
		return
	var trainer: Dictionary = game.state.trainer
	_money.text = UiTheme.money(game.state.ryo)
	_level.text = UiTheme.t("Nv. %d") % trainer.level
	_xp.set_ratio(1.0 if trainer.level >= Progression.CAPS.trainer else float(trainer.xp) / Progression.needed("trainer", trainer.level))
	_condition.read(game)


# --- Contract used by the exploration scene ---

func setup(map_shapes: Array) -> void:
	prepare()
	_map.shapes = map_shapes
	_map.queue_redraw()


func update_player(position: Vector3, yaw: float) -> void:
	_map.move(Vector2(position.x, position.z), yaw)


## markers: [{position: Vector3, kind}]; kinds: main, side, taller, bazar, boutique, clinica, duel, friend.
func set_markers(markers: Array) -> void:
	_map.markers = markers
	_map.overlay.queue_redraw()


## Empty text hides the line.
func set_prompt(source: String) -> void:
	var text := UiTheme.t(source)
	if _prompt_text.text == text and _prompt.visible == (text != ""):
		return
	var was_hidden := not _prompt.visible
	_prompt_text.text = text
	_prompt.visible = text != ""
	_prompt.reset_size()
	if text != "" and was_hidden and is_inside_tree():
		_prompt.modulate.a = 0.0
		_prompt.create_tween().tween_property(_prompt, "modulate:a", 1.0, 0.12)


## Zero or less hides the distance; an empty title hides the card.
## The dialogue box covers the bottom of the screen.
func set_talking(value: bool) -> void:
	_condition.visible = not value


func set_objective(title: String, source: String, distance: float) -> void:
	var text := UiTheme.t(source)
	_objective.visible = title != ""
	_objective_title.text = UiTheme.t(title)
	if _objective_text.text != text:
		_objective_text.text = text
		_objective.reset_size()
	_objective_distance.text = "" if distance <= 0.0 else "%d m" % roundi(distance)


func toast(source: String) -> void:
	var text := UiTheme.t(source)
	if not _built or text == "":
		return
	while _toasts.get_child_count() >= 4:
		_toasts.get_child(0).free()
	var note := UiTheme.panel({"pad": Vector2(18, 8), "notch": 8.0, "drop": Vector2(2, 3), "fill": Color("fff9ea")})
	note.size_flags_horizontal = Control.SIZE_SHRINK_END
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words := UiTheme.label(text, 20, UiTheme.INK, "bold")
	if UiTheme.bold_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x > 350.0:
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size.x = 350
	note.add_child(words)
	_toasts.add_child(note)
	if not is_inside_tree():
		return
	note.modulate.a = 0.0
	var tween := note.create_tween()
	tween.tween_property(note, "modulate:a", 1.0, 0.15)
	tween.tween_interval(3.2)
	tween.tween_property(note, "modulate:a", 0.0, 0.2)
	tween.tween_callback(note.queue_free)
