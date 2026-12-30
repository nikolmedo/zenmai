class_name UiStage
extends Control
## Live 3D model on a round lit platform. mount() turns it into the backdrop of a whole screen: the workshop
## bay fills the window and the lens is shifted so the model stands where this control is in the layout.

const KARAKURI := "res://src/presentation/actors/karakuri_model.gd"
const HUMAN := "res://src/presentation/actors/human_model.gd"
const FOV := 26.0
const NEAR := 0.1
## Place of each callout inside the stage, 0-1, and the side its line leaves from.
const CALLOUTS := {"torso": [Vector2(0.0, 0.10), 1], "arm_r": [Vector2(0.0, 0.76), 1], "head": [Vector2(1.0, 0.03), -1],
	"arm_l": [Vector2(1.0, 0.66), -1], "legs": [Vector2(1.0, 1.0), -1]}

var _holder: SubViewportContainer
var _view: SubViewport
var _table: Node3D
var _camera: Camera3D
var _model: Node3D
var _bay: Node3D
var _marks: Control
var _captions := {} ## slot -> small text
var _lit := ""
var _showing := ""
var _height := 1.1
var _fallback := ""
var _tween: Tween
var _framed := Rect2()


static func make(width := 420.0) -> UiStage:
	var node := UiStage.new()
	node.custom_minimum_size = Vector2(width, 300)
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


func _init() -> void:
	_holder = SubViewportContainer.new()
	_holder.stretch = true
	_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_holder.add_child(_view)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0, 0, 0, 0)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("86a6c9")
	world.environment.ambient_light_energy = 0.58
	Toon.grade(world.environment)
	world.environment.glow_hdr_threshold = 1.25
	world.environment.glow_bloom = 0.04
	_view.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, 146, 0)
	key.light_color = Color("fff3dc")
	key.light_energy = 1.16
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 12.0
	key.shadow_blur = 2.4
	key.shadow_normal_bias = 1.4
	_view.add_child(key)
	# Cyan strips behind the model draw a cold edge on it.
	var back := DirectionalLight3D.new()
	back.rotation_degrees = Vector3(-16, -36, 0)
	back.light_color = UiTheme.CYAN
	back.light_energy = 1.45
	_view.add_child(back)
	_camera = Camera3D.new()
	_view.add_child(_camera)
	_table = Node3D.new()
	_table.rotation.y = -0.32
	_view.add_child(_table)
	_view.add_child(UiBay.platform())
	_marks = Control.new()
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	add_child(_marks)


## Fills `screen` with the workshop bay, behind everything else.
func mount(screen: Control) -> void:
	remove_child(_holder)
	screen.add_child(_holder)
	screen.move_child(_holder, 0)
	_view.transparent_bg = false
	_bay = UiBay.room()
	_view.add_child(_bay)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_holder) and _holder.get_parent() != self:
		if _holder.is_inside_tree():
			_holder.queue_free()
		else:
			_holder.free()


func _process(_delta: float) -> void:
	_frame()
	if not _captions.is_empty():
		_marks.queue_redraw()


func show_karakuri(families: Dictionary, color: Color, broken: Array = []) -> void:
	var key := "k%s%s%s" % [families, color, broken]
	if key == _showing:
		return
	_showing = key
	_height = 1.1
	_fallback = "torso"
	if _place(KARAKURI, [families, color]):
		for slot in broken:
			_model.call("set_broken", slot, true)


func show_human(look: Dictionary) -> void:
	var key := "h%s" % look
	if key == _showing:
		return
	_showing = key
	_height = 1.62
	_fallback = "top"
	_place(HUMAN, [look.merged({"watch": true}, true)])


## Labels tied to each part of the robot. captions: slot -> name of the part; `lit` is the open slot.
func set_callouts(captions: Dictionary, lit := "") -> void:
	_captions = captions
	_lit = lit
	_marks.queue_redraw()


func react(anim: String) -> void:
	if _model:
		_model.call("play", anim)


func _place(path: String, arguments: Array) -> bool:
	if _model:
		_model.free()
		_model = null
	queue_redraw()
	_framed = Rect2()
	if not ResourceLoader.exists(path):
		return false
	var script: GDScript = load(path)
	if script == null or not script.can_instantiate():
		return false
	_model = script.new()
	_table.add_child(_model)
	_model.callv("build", arguments)
	_model.call("play", "idle")
	_fallback = ""
	if is_inside_tree():
		if _tween:
			_tween.kill()
		_model.scale = Vector3.ONE * 0.95
		_tween = create_tween()
		_tween.tween_property(_model, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return true


## Models face -Z, so the camera waits there. The frustum is shifted instead of turned: the robot stays frontal.
func _frame() -> void:
	var window := _holder.size
	var spot := Rect2(get_global_rect().position - _holder.global_position, size)
	if window.y < 2.0 or spot.size.y < 2.0 or spot == _framed:
		return
	_framed = spot
	var tall := maxf(_height * (1.2 if _bay == null else 1.12), _height * 0.88 * spot.size.y / spot.size.x)
	if _bay == null: # nothing behind it, so the whole platform has to fit
		tall = maxf(tall, 2.05 * spot.size.y / spot.size.x)
	var visible_height := tall * window.y / spot.size.y
	var distance := visible_height * 0.5 / tan(deg_to_rad(FOV * 0.5))
	var near_height := 2.0 * NEAR * tan(deg_to_rad(FOV * 0.5))
	var middle := spot.get_center() + Vector2(0, spot.size.y * 0.02)
	var shift := (window * 0.5 - middle) / window.y * near_height
	_camera.set_frustum(near_height, Vector2(shift.x, -shift.y), NEAR, 60.0)
	var look := Vector3(0, _height * 0.46, 0)
	_camera.position = look + Vector3(0, distance * 0.1, -distance)
	_camera.basis = Basis.looking_at(look - _camera.position)


func _label_rect(slot: String) -> Rect2:
	var wide := UiTheme.body_font().get_string_size(_captions[slot], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var area := Vector2(clampf(wide + 24, 110, 200), 50)
	var at: Vector2 = CALLOUTS[slot][0]
	return Rect2(at * (size - area), area)


func _draw_marks() -> void:
	if _model == null or _captions.is_empty() or not _camera.is_inside_tree():
		return
	var font := UiTheme.heading_font()
	for slot: String in _captions:
		var rect := _label_rect(slot)
		var on := slot == _lit
		var ink := UiTheme.AMBER if on else UiTheme.CYAN
		var spot: Vector3 = _model.call("slot_position", slot)
		if slot == "legs": # its centre is the gap between both legs
			spot += _table.basis * Vector3(-0.12, -0.05, 0)
		var tip: Vector2 = _camera.unproject_position(spot) + _holder.global_position - global_position
		var side: int = CALLOUTS[slot][1]
		var start := Vector2(rect.end.x if side > 0 else rect.position.x, rect.get_center().y)
		var elbow := start + Vector2(22 * side, 0)
		if (tip.x - start.x) * side < 22.0: # the part is above or below its own label
			var up := tip.y < rect.position.y
			start = Vector2(clampf(tip.x, rect.position.x + 14, rect.end.x - 14), rect.position.y if up else rect.end.y)
			elbow = start + Vector2(0, -12 if up else 12)
		_marks.draw_polyline(PackedVector2Array([start, elbow, tip]), Color(ink, 0.9), 2.0 if on else 1.4, true)
		_marks.draw_circle(tip, 5.0, UiTheme.DEEP)
		_marks.draw_circle(tip, 3.4, ink)
		_marks.draw_style_box(UiNotch.make({"fill": Color(UiTheme.DEEP, 0.82), "line": ink if on else UiTheme.LINE, "notch": 8.0, "accent": ink if on else Color.TRANSPARENT}), rect)
		_marks.draw_string(font, rect.position + Vector2(13, 21), UiTheme.t(UiTheme.SLOT_NAMES[slot]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20, 15, ink)
		_marks.draw_string(UiTheme.body_font(), rect.position + Vector2(13, 40), _captions[slot], HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20, 14, UiTheme.TEXT)


func _draw() -> void:
	if _fallback == "":
		return
	var side := minf(size.x, size.y) * 0.5
	UiIcon.paint(self, _fallback, Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side)), Color(UiTheme.CYAN, 0.5))
