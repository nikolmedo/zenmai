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
var _objective_way: HBoxContainer
var _keys: PanelContainer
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
	_build_purse()
	_condition = UiCondition.new()
	_corner(_condition, Control.PRESET_BOTTOM_LEFT, Vector2(268, 134))
	_build_keys()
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


## Story, what to do and how far, each on its own line.
func _build_objective() -> void:
	_objective = UiTheme.chip({"pad": Vector2(16, 9), "notch": 12.0, "accent": UiTheme.AMBER})
	_objective.position = Vector2(MARGIN, MARGIN)
	add_child(_objective)
	var column := UiTheme.box(true, 5)
	_objective.add_child(column)
	var head := UiTheme.box(false, 8)
	column.add_child(head)
	head.add_child(UiIcon.make("flag", 16, UiTheme.AMBER))
	_objective_title = UiTheme.label("", 18, UiTheme.AMBER, "heading")
	_objective_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_objective_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_objective_title)
	column.add_child(UiTheme.rule(Color(UiTheme.AMBER, 0.35)))
	_objective_text = UiTheme.paragraph("", 18)
	column.add_child(_objective_text)
	_objective_way = UiTheme.box(false, 6) as HBoxContainer
	column.add_child(_objective_way)
	_objective_way.add_child(UiIcon.make("pin", 15, UiTheme.CYAN))
	_objective_distance = UiTheme.label("", 17, UiTheme.CYAN, "heading")
	_objective_way.add_child(_objective_distance)
	# Wrapped text asks for too much height until it knows its width.
	_objective.minimum_size_changed.connect(_objective.reset_size, CONNECT_DEFERRED)
	_objective.hide()


## Gives the card the narrowest width that keeps the objective on as few lines as the widest would, so both come out even.
func _balance_objective() -> void:
	var font := UiTheme.body_font()
	var text := _objective_text.text
	var widest := 340.0
	var tall := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, widest, 18).y
	var width := 180.0
	while width < widest and font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, 18).y > tall:
		width += 4.0
	var title := UiTheme.heading_font().get_string_size(_objective_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 24.0
	_objective_text.custom_minimum_size.x = clampf(maxf(width + 2.0, title), 250.0, widest)
	_objective_text.visible = text != ""
	_objective.reset_size()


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


## The actions always at hand while walking, in the corner; the glyphs follow the device in use.
func _build_keys() -> void:
	_keys = UiTheme.chip({"pad": Vector2(14, 6), "notch": 9.0})
	add_child(_keys)
	_keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	_keys.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_keys.minimum_size_changed.connect(_keys.reset_size, CONNECT_DEFERRED)
	var row := UiTheme.box(false, 18)
	_keys.add_child(row)
	for hint: Array in [["run", "Run"], ["workshop", "Workbench"], ["camera", "Camera"], ["map", "Map"]]:
		var pair := UiTheme.box(false, 8)
		pair.add_child(UiGlyph.make(hint[0]))
		var words := UiTheme.label(hint[1], 17, UiTheme.TEXT, "bold")
		words.set_meta("source", hint[1])
		pair.add_child(words)
		row.add_child(pair)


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
	for pair in _keys.get_child(0).get_children():
		var words: Label = pair.get_child(1)
		words.text = UiTheme.t(words.get_meta("source"))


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
	_keys.visible = not value
	_pointers.visible = not value


## Zero or less hides the distance; an empty title hides the card.
func set_objective(title: String, source: String, distance: float) -> void:
	var text := UiTheme.t(source)
	var head := UiTheme.t(title)
	_objective.visible = title != ""
	_objective_distance.text = "" if distance <= 0.0 else "%d m" % roundi(distance)
	_objective_way.visible = distance > 0.0
	if _objective_text.text != text or _objective_title.text != head:
		_objective_title.text = head
		_objective_text.text = text
		_balance_objective()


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
	tween.tween_interval(3.2 + 1.2 * text.count("\n")) # news of several shops takes longer to read
	tween.tween_property(note, "modulate:a", 0.0, 0.2)
	tween.tween_callback(note.queue_free)
