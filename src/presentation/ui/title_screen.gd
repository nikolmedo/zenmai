class_name TitleScreen
extends UiScreen
## Main menu over a render of Shiokaze (made by tools/preview_ui.gd -- title_art).

const ART := "res://assets/ui/title.webp"
const TITLE_EYE := Vector3(10.5, 0.62, 83.0)
const TITLE_AIM := Vector3(0.965, 0.18, 0.235)
const _DRIFT_SHADER := """
shader_type canvas_item;
uniform vec2 shift = vec2(0.0);
uniform float zoom = 1.035;
void fragment() {
	vec2 uv = (UV - 0.5) / zoom + 0.5 + shift;
	COLOR = texture(TEXTURE, clamp(uv, vec2(0.001), vec2(0.999)));
}
"""

signal new_game
signal load_requested(slot: String)
signal quit_requested

var _menu: VBoxContainer
var _section: VBoxContainer
var _tagline: Control
var _gap: Control
var _return_to := ""
var _time := 0.0
var _art: TextureRect
var _art_mat: ShaderMaterial
var _stage: SubViewportContainer
var _camera: Camera3D
var _robot: KarakuriModel
var _update_wait: Control
var _update_slot: BoxContainer


func _ready() -> void:
	super()
	add_child(UiUpdateNote.new())
	Updates.changed.connect(_show_update)
	_show_update()


func _build() -> void:
	UiSettings.apply()
	_veil.hide() # the picture stays bright; the wash below only darkens the menu side
	if _art == null and ResourceLoader.exists(ART):
		_art = TextureRect.new()
		_art.texture = load(ART)
		_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var drift_shader := Shader.new()
		drift_shader.code = _DRIFT_SHADER
		_art_mat = ShaderMaterial.new()
		_art_mat.shader = drift_shader
		_art.material = _art_mat
		add_child(_art)
		move_child(_art, 0)
		_build_hero_stage()
		var wash := Control.new()
		wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wash.draw.connect(_draw_wash.bind(wash))
		add_child(wash)
		move_child(wash, 2)
	var left := UiTheme.box(true, 12)
	left.custom_minimum_size.x = 560
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(left)
	var logo := UiTheme.label("ZENMAI", 108, UiTheme.TEXT, "heading")
	logo.add_theme_constant_override("line_spacing", 0)
	left.add_child(logo)
	var line := UiTheme.box(false, 14)
	line.add_child(UiIcon.make("key", 40, UiTheme.CYAN))
	line.add_child(UiTheme.label("Wind-Up Heart", 34, UiTheme.CYAN, "heading"))
	left.add_child(line)
	_tagline = line
	_gap = Control.new()
	_gap.custom_minimum_size.y = 26
	left.add_child(_gap)
	_menu = UiTheme.box(true, 14) as VBoxContainer
	_menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(_menu)
	_section = UiTheme.box(true, 14) as VBoxContainer
	_section.custom_minimum_size.x = 680
	_section.hide()
	left.add_child(_section)
	_fill_menu()


func _snapshot() -> Dictionary:
	return {"section": _return_to if _section.visible else ""}


func _restore(state: Dictionary) -> void:
	if state.section != "":
		_open(state.section)


func _fill_menu() -> void:
	var latest := UiSections.latest_slot()
	var rows := [["new", "New game", new_game.emit], ["options", "Options", _open.bind("options")], ["quit", "Exit", quit_requested.emit]]
	if latest != "":
		rows.push_front(["load", "Load game", _open.bind("load")])
		rows.push_front(["continue", "Continue", func() -> void: load_requested.emit(latest)])
	for i in rows.size():
		var button := UiButton.make(rows[i][1], rows[i][2], i == 0)
		button.name = rows[i][0]
		button.custom_minimum_size = Vector2(400, 54)
		_menu.add_child(button)
	var language := UiSections.language()
	language.custom_minimum_size.x = 400
	_menu.add_child(language)
	# Its room is kept from the start, so that no button moves under the pointer when the row arrives.
	_update_slot = UiTheme.box(true, 0)
	_update_slot.custom_minimum_size.y = 54
	_menu.add_child(_update_slot)
	_add_update_row()
	set_hints([["ui_accept", "Select"]])


## The corner note tells how the download goes. Once it is here, asks a single time; after that it waits in the menu.
func _show_update() -> void:
	_add_update_row()
	if _update_wait:
		_update_wait.queue_free()
		_update_wait = null
	if Updates.state == Updates.State.READY and not Updates.asked:
		Updates.asked = true
		confirm("Restart now to use it, or update whenever you like. Your saved games stay as they are.",
			"Restart and update", Updates.install, "Play this version", UiUpdateNote.heading())
	var installing: bool = Updates.state == Updates.State.INSTALLING
	_page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if installing or _confirm else Control.FOCUS_BEHAVIOR_INHERITED
	if installing:
		_update_wait = UiUpdateNote.wait_card()
		add_child(_update_wait)
	elif _confirm == null and get_viewport().gui_get_focus_owner() == null:
		focus_first()


func _add_update_row() -> void:
	var by_hand: bool = Updates.state == Updates.State.BY_HAND
	for row in _update_slot.get_children():
		_update_slot.remove_child(row)
		row.queue_free()
	if not by_hand and Updates.state != Updates.State.READY:
		return
	var button := UiButton.make(UiTheme.t("Get version %s" if by_hand else "Update to version %s") % Updates.version, Updates.open_page if by_hand else Updates.install)
	button.custom_minimum_size = Vector2(400, 54)
	_update_slot.add_child(button)


func _open(section: String) -> void:
	_return_to = section
	for child in _section.get_children():
		_section.remove_child(child)
		child.queue_free()
	_section.add_child(UiTheme.label("Load game" if section == "load" else "Options", 30, UiTheme.TEXT, "heading"))
	_section.add_child(UiSections.options() if section == "options" else UiSections.slots(false, func(slot: String, _info: Dictionary) -> void: load_requested.emit(slot)))
	_menu.hide()
	_section.show()
	_tagline.visible = section != "options" # eight rows need the room
	_gap.visible = _tagline.visible
	set_hints([["ui_accept", "Select"], ["ui_cancel", "Back"]])
	focus_first()


func _first_focus() -> Control:
	if _section.visible:
		for child in _section.get_child(1).get_children():
			if child.focus_mode == Control.FOCUS_ALL:
				return child
	return _menu.get_child(0)


func _cancel() -> void:
	if not _section.visible:
		return
	UiFx.play("cancel")
	_section.hide()
	_tagline.show()
	_gap.show()
	_menu.show()
	set_hints([["ui_accept", "Select"]])
	_menu.get_node(_return_to).grab_focus()


## Lightweight live 3D viewport for the hero karakuri so it breathes, turns its key, and blinks over the port backdrop.
func _build_hero_stage() -> void:
	if _stage != null:
		return
	_stage = SubViewportContainer.new()
	_stage.stretch = true
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_stage.add_child(view)
	var world := Node3D.new()
	view.add_child(world)
	Toon.add_daylight(world)
	for node in world.find_children("*", "WorldEnvironment", true, false):
		node.environment.background_mode = Environment.BG_CLEAR_COLOR
	_camera = Camera3D.new()
	_camera.fov = 49.0
	_camera.far = 100.0
	world.add_child(_camera)
	_camera.look_at_from_position(TITLE_EYE, TITLE_EYE + TITLE_AIM * 40.0)
	_camera.make_current()
	_robot = KarakuriModel.new()
	world.add_child(_robot)
	_robot.build({"head": "tsubame", "torso": "tsubame", "arm_r": "kamado", "arm_l": "tsubame", "legs": "hanabi"}, Color("ff7a4d"))
	_robot.play("idle")
	var ahead := Vector3(TITLE_AIM.x, 0.0, TITLE_AIM.z).normalized()
	var pos := Vector3(TITLE_EYE.x, 0.0, TITLE_EYE.z) + ahead * 2.15 + ahead.cross(Vector3.UP) * 0.74
	_robot.look_at_from_position(pos, Vector3(TITLE_EYE.x, 0.0, TITLE_EYE.z) - ahead.cross(Vector3.UP) * 1.2)
	add_child(_stage)
	move_child(_stage, 1)


## Smooth sub-pixel UV drift on the backdrop synced with continuous 3D camera parallax on the live hero karakuri.
func _process(delta: float) -> void:
	_time += delta
	var sway_x := sin(_time * 0.24)
	var sway_y := cos(_time * 0.19)
	if _art_mat:
		# Sub-pixel GPU bilinear shift eliminates integer control-offset stepping completely.
		var spare := maxf(size.x * 9.0 / 16.0 - size.y, 0.0) / maxf(size.x * 9.0 / 16.0, 1.0)
		_art_mat.set_shader_parameter("shift", Vector2(-sway_x * 0.0085, -sway_y * 0.0055 - spare * 0.18))
	if _camera:
		var ahead := Vector3(TITLE_AIM.x, 0.0, TITLE_AIM.z).normalized()
		var right := ahead.cross(Vector3.UP).normalized()
		var eye_offset := right * (sway_x * 0.055) + Vector3.UP * (sway_y * 0.024)
		var aim_offset := right * (sway_x * 0.12) + Vector3.UP * (sway_y * 0.06)
		_camera.look_at_from_position(TITLE_EYE + eye_offset, TITLE_EYE + TITLE_AIM * 40.0 + aim_offset)


func _draw_wash(sheet: Control) -> void:
	var w := sheet.size.x
	var h := sheet.size.y
	var dark := Color(UiTheme.DEEP, 0.86)
	var none := Color(UiTheme.DEEP, 0.0)
	for band: Array in [[0.0, 0.30, dark, Color(dark, 0.74)], [0.30, 0.56, Color(dark, 0.74), none]]:
		sheet.draw_polygon(PackedVector2Array([Vector2(w * band[0], 0), Vector2(w * band[1], 0), Vector2(w * band[1], h), Vector2(w * band[0], h)]),
			PackedColorArray([band[2], band[3], band[3], band[2]]))
