class_name Hud
extends Control
## Exploration overlay: objective, compass map, purse, karakuri condition, prompt and toasts.
## Follows Game.changed by itself; the scene forwards notices to toast(). Never takes focus or mouse.

const MARGIN := 22.0

var _map: UiMiniMap
var _objective: PanelContainer
var _objective_title: Label
var _objective_text: Label
var _objective_distance: Label
var _purse: PanelContainer
var _money: Label
var _condition: UiCondition
var _prompt: PanelContainer
var _prompt_text: Label
var _toasts: VBoxContainer
var _prompt_mark: UiIcon
var _pointers: UiPointers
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
	_pointers = UiPointers.new()
	add_child(_pointers)
	_build_objective()
	_map = UiMiniMap.new()
	_corner(_map, Control.PRESET_TOP_RIGHT, Vector2(170, 170))
	var key := UiGlyph.make("map")
	key.position = Vector2(0, 142)
	_map.add_child(key)
	_build_purse()
	_condition = UiCondition.new()
	_corner(_condition, Control.PRESET_BOTTOM_LEFT, Vector2(250, 134))
	_build_prompt()
	_toasts = UiTheme.box(true, 8) as VBoxContainer
	add_child(_toasts)
	_toasts.anchor_left = 1.0
	_toasts.anchor_right = 1.0
	_toasts.offset_left = -MARGIN - 380
	_toasts.offset_right = -MARGIN
	_toasts.offset_top = 250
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
	_objective = UiTheme.chip({"pad": Vector2(18, 9), "notch": 10.0, "accent": UiTheme.CYAN})
	_objective.position = Vector2(MARGIN, MARGIN)
	_objective.custom_minimum_size.x = 340
	add_child(_objective)
	var row := UiTheme.box(false, 12)
	_objective.add_child(row)
	var words := UiTheme.box(true, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	_objective_title = UiTheme.label("", 17, UiTheme.AMBER, "heading")
	_objective_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_objective_title)
	_objective_text = UiTheme.paragraph("", 17)
	words.add_child(_objective_text)
	_objective_distance = UiTheme.label("", 18, UiTheme.CYAN, "heading")
	_objective_distance.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_objective_distance)
	# Wrapped text asks for too much height until it knows its width.
	_objective.minimum_size_changed.connect(_objective.reset_size, CONNECT_DEFERRED)
	_objective.hide()


func _build_purse() -> void:
	_purse = UiTheme.chip({"pad": Vector2(14, 4)})
	add_child(_purse)
	_purse.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	_purse.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_purse.offset_top = MARGIN + 178
	_purse.offset_bottom = _purse.offset_top
	var row := UiTheme.box(false, 7)
	_purse.add_child(row)
	row.add_child(UiIcon.make("ryo", 19, UiTheme.CYAN))
	_money = UiTheme.label("", 20, UiTheme.TEXT, "heading")
	row.add_child(_money)


func _build_prompt() -> void:
	_prompt = UiTheme.chip({"pad": Vector2(16, 6)})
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
	_prompt_mark = UiIcon.make("bang", 24, UiTheme.AMBER)
	row.add_child(_prompt_mark)
	row.add_child(UiGlyph.make("interact"))
	_prompt_text = UiTheme.label("", 20, UiTheme.TEXT, "bold")
	row.add_child(_prompt_text)
	_prompt.hide()


## Re-reads purse, level and damage. Connected to Game.changed.
func refresh() -> void:
	var game: GameSession = Game.session
	if game == null or not _built:
		return
	_money.text = UiTheme.money(game.state.ryo)
	_condition.read(game)


# --- Contract used by the exploration scene ---

func setup(map_shapes: Array) -> void:
	prepare()
	_map.shapes = map_shapes
	_map.queue_redraw()


func update_player(position: Vector3, yaw: float) -> void:
	_map.move(Vector2(position.x, position.z), yaw)


## markers: [{position: Vector3, kind}]; kinds: main, side, workshop, bazaar, boutique, clinic, duel, friend.
func set_markers(markers: Array) -> void:
	_map.markers = markers
	_map.overlay.queue_redraw()


## Way to the destination, in metres (x, z).
func set_route(route: PackedVector2Array) -> void:
	_map.route = route
	_map.overlay.queue_redraw()


## Signs over people and places; see UiPointers.
func set_pointers(pointers: Array) -> void:
	_pointers.pointers = pointers


## Empty text hides the line. story: "main" or "side" when it moves a story on.
func set_prompt(source: String, story := "") -> void:
	if _prompt_mark.visible != (story != "") or _prompt_mark.color != UiPointers.STORY.get(story, UiTheme.AMBER):
		_prompt_mark.visible = story != ""
		_prompt_mark.color = UiPointers.STORY.get(story, UiTheme.AMBER)
		_prompt_mark.queue_redraw()
		_prompt.add_theme_stylebox_override("panel", UiNotch.make({"fill": UiTheme.GLASS, "line": _prompt_mark.color if story != "" else UiTheme.LINE, "width": 2.5 if story != "" else 1.5, "notch": 9.0, "pad": Vector2(16, 6)}))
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


## The dialogue box covers the bottom of the screen.
func set_talking(value: bool) -> void:
	_condition.visible = not value
	_pointers.visible = not value


## Zero or less hides the distance; an empty title hides the card.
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
	var note := UiTheme.chip({"pad": Vector2(16, 7), "accent": UiTheme.AMBER})
	note.size_flags_horizontal = Control.SIZE_SHRINK_END
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words := UiTheme.label(text, 18, UiTheme.TEXT, "bold")
	if UiTheme.bold_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x > 340.0:
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size.x = 340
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
