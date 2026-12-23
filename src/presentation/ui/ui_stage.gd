class_name UiStage
extends Control
## Turntable with a live 3D model over a drafting circle. Falls back to a drawing if the model is missing.

const KARAKURI := "res://src/presentation/actors/karakuri_model.gd"
const HUMAN := "res://src/presentation/actors/human_model.gd"

var _view: SubViewport
var _table: Node3D
var _camera: Camera3D
var _model: Node3D
var _showing := ""
var _height := 1.1
var _fallback := ""
var _tween: Tween


static func make(width := 420.0) -> UiStage:
	var node := UiStage.new()
	node.custom_minimum_size = Vector2(width, 300)
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


func _init() -> void:
	resized.connect(func() -> void: _frame(_height))
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	holder.add_child(_view)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0, 0, 0, 0)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("b9bfe8")
	world.environment.ambient_light_energy = 0.75
	_view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 155, 0)
	sun.light_color = Color("fff3dc")
	sun.shadow_enabled = true
	_view.add_child(sun)
	_camera = Camera3D.new()
	_camera.fov = 26.0
	_view.add_child(_camera)
	_table = Node3D.new()
	_table.rotation.y = -0.45
	_view.add_child(_table)
	for ring in [[0.5, 0.05, Color("6f7a90"), -0.025], [0.54, 0.03, Color("39415c"), -0.065]]:
		var disc := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = ring[0]
		mesh.bottom_radius = ring[0]
		mesh.height = ring[1]
		mesh.radial_segments = 8
		mesh.rings = 1
		disc.mesh = mesh
		disc.position.y = ring[3]
		var paint := StandardMaterial3D.new()
		paint.albedo_color = ring[2]
		paint.roughness = 0.8
		disc.material_override = paint
		_table.add_child(disc)


func show_karakuri(families: Dictionary, color: Color, broken: Array = []) -> void:
	var key := "k%s%s%s" % [families, color, broken]
	if key == _showing:
		return
	_showing = key
	_frame(1.1)
	_fallback = "torso"
	if _place(KARAKURI, [families, color]):
		for slot in broken:
			_model.call("set_broken", slot, true)


func show_human(look: Dictionary) -> void:
	var key := "h%s" % look
	if key == _showing:
		return
	_showing = key
	_frame(1.6)
	_fallback = "top"
	_place(HUMAN, [look])


func react(anim: String) -> void:
	if _model:
		_model.call("play", anim)


func _place(path: String, arguments: Array) -> bool:
	if _model:
		_model.free()
		_model = null
	queue_redraw()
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
		_model.scale = Vector3.ONE * 0.94
		_tween = create_tween()
		_tween.tween_property(_model, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return true


func _frame(height: float) -> void:
	_height = height
	var middle := height * 0.46
	var half := tan(deg_to_rad(13.0))
	var shape := size.x / size.y if size.x > 1.0 and size.y > 1.0 else 0.7
	var distance := maxf(height * 0.66 / half, maxf(height * 0.42, 0.6) / (half * shape))
	# Models face -Z, so the camera waits there.
	_camera.position = Vector3(0, middle + distance * 0.09, -distance)
	_camera.basis = Basis.looking_at(Vector3(0, middle, 0) - _camera.position)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_table.rotation.y += delta * (0.35 + 2.4 * Input.get_axis("look_left", "look_right"))


func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.5)
	var radius := minf(size.x, size.y) * 0.46
	var ink := Color(UiTheme.INDIGO, 0.4)
	draw_circle(center, radius, Color(UiTheme.SHEET, 0.75))
	draw_arc(center, radius, 0, TAU, 90, ink, 2.0, true)
	draw_arc(center, radius * 0.93, 0, TAU, 90, Color(ink, 0.2), 1.2, true)
	for i in 60:
		var way := Vector2.from_angle(i * TAU / 60.0)
		draw_line(center + way * radius, center + way * (radius * (0.93 if i % 5 == 0 else 0.965)), ink, 2.0 if i % 5 == 0 else 1.0, true)
	draw_dashed_line(Vector2(center.x, center.y - radius - 12), Vector2(center.x, center.y + radius + 12), Color(ink, 0.25), 1.2, 9.0)
	draw_dashed_line(Vector2(center.x - radius - 12, center.y), Vector2(center.x + radius + 12, center.y), Color(ink, 0.25), 1.2, 9.0)
	if _fallback != "":
		UiIcon.paint(self, _fallback, Rect2(center - Vector2(radius, radius) * 0.5, Vector2(radius, radius)), Color(UiTheme.INDIGO, 0.6))
