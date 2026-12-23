class_name UiPhotoLab
extends SubViewport
## Contact sheet of pictures taken from the real models. Each picture is set up once, one per frame, and
## all share a texture that stays on the GPU, so cards never wait for a render or a read-back.

signal developed(key: String)

const CELL := Vector2(256, 200)
const GRID := Vector2i(8, 11)
## First and last cell of each kind. Parts never repeat; the others take turns when their row is full.
const SHELVES := {"part": [0, 39], "portrait": [40, 63], "item": [64, 87]}
const KARAKURI := "res://src/presentation/actors/karakuri_model.gd"
const HUMAN := "res://src/presentation/actors/human_model.gd"
const OWNERS := {"head": ["head"], "torso": ["chest"], "arm_r": ["arm_r", "fore_r"], "arm_l": ["arm_l", "fore_l"],
	"legs": ["hips", "thigh_r", "thigh_l", "shin_r", "shin_l", "foot_r", "foot_l"]}

static var _shared: UiPhotoLab

var _cells := {} ## key -> cell index
var _ready_keys := {}
var _faces := {} ## key -> region around the head
var _queue: Array[Dictionary] = []
var _subjects := {} ## cell index -> Node3D
var _next := {} ## shelf -> next free cell
var _printing: Array[String] = []


## The lab lives under the root window and is created on first use.
static func shared(tree: SceneTree) -> UiPhotoLab:
	if not is_instance_valid(_shared):
		_shared = UiPhotoLab.new()
		tree.root.add_child.call_deferred(_shared)
	return _shared


func _init() -> void:
	name = "UiPhotoLab"
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2i(CELL) * GRID
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_2X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	light(self)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = GRID.y # one unit per cell row
	camera.position = Vector3(0, 0, -20)
	camera.rotation.y = PI
	camera.far = 40.0
	add_child(camera)


## Neutral studio light over a transparent ground, shared with the technical sheet.
static func light(room: Node) -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0, 0, 0, 0)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("b4c4e0")
	world.environment.ambient_light_energy = 0.8
	room.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	room.add_child(sun)


func is_ready(key: String) -> bool:
	return _ready_keys.has(key)


## False when the picture was never ordered or lost its cell to a newer one.
func knows(key: String) -> bool:
	return _cells.has(key)


func region(key: String) -> Rect2:
	var index: int = _cells.get(key, 0)
	return Rect2(Vector2(index % GRID.x, index / GRID.x) * CELL, CELL)


## Close-up of the head inside the picture of a robot or a person.
func face(key: String) -> Rect2:
	return _faces.get(key, region(key))


## job: {key, path, arguments, slot?, bust?, broken?, show? (joints), turn? (degrees), shelf?}
func order(job: Dictionary) -> void:
	if _cells.has(job.key):
		return
	var shelf: String = job.get("shelf", "part" if job.has("slot") else "portrait")
	var limits: Array = SHELVES[shelf]
	var index: int = _next.get(shelf, limits[0])
	_next[shelf] = index + 1 if index < limits[1] else limits[0]
	for old: String in _cells.keys():
		if _cells[old] == index:
			_cells.erase(old)
			_ready_keys.erase(old)
	_cells[job.key] = index
	_queue.append(job)


func _process(_delta: float) -> void:
	# What was posed on the previous frame has been drawn by now.
	if not _printing.is_empty():
		for key in _printing:
			if _cells.has(key):
				_ready_keys[key] = true
				developed.emit(key)
		_printing.clear()
	var job: Dictionary = {}
	while not _queue.is_empty() and job.is_empty():
		var next: Dictionary = _queue.pop_front()
		job = next if _cells.has(next.key) else {}
	if job.is_empty():
		return
	_pose(job, _cells[job.key])
	_printing.append(job.key)
	render_target_update_mode = SubViewport.UPDATE_ONCE


func _pose(job: Dictionary, index: int) -> void:
	if _subjects.has(index):
		_subjects[index].free()
	var pivot := Node3D.new()
	_subjects[index] = pivot
	add_child(pivot)
	var model: Node3D = load(job.path).new()
	pivot.add_child(model)
	model.callv("build", job.arguments)
	for slot: String in job.get("broken", []):
		model.call("set_broken", slot, true)
	model.call("snap", "idle", 0.0)
	model.process_mode = Node.PROCESS_MODE_DISABLED
	var joints: Dictionary = model.get("joints")
	var shown: Array = joints.keys()
	if job.has("slot"):
		shown = OWNERS[job.slot]
		_arrange(joints, job.slot)
	elif job.has("show"):
		shown = job.show
		for side: String in ["r", "l"]:
			joints["arm_" + side].rotation = Vector3(0, 0, 0.3 if side == "r" else -0.3)
	elif job.get("bust", false):
		shown = ["head", "chest", "arm_r", "arm_l"]
		for side: String in ["r", "l"]:
			joints["arm_" + side].rotation = Vector3(0, 0, 0.12 if side == "r" else -0.12)
	for id: String in joints:
		for child in joints[id].get_children():
			if child is Node3D and child not in joints.values():
				child.visible = id in shown
	pivot.rotation_degrees = {"arm_r": Vector3(-8, 62, 0), "arm_l": Vector3(-8, -62, 0), "legs": Vector3(-8, -28, 0)}.get(job.get("slot", ""), Vector3(-6, job.get("turn", -26.0), 0))
	var bounds := Rect2()
	var head := Rect2()
	var first := true
	var head_first := true
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not node.is_visible_in_tree() or node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		for surface in node.mesh.get_surface_count():
			var points: PackedVector3Array = node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for i in range(0, points.size(), 5): # a sample is enough to frame it
				var at := node.global_transform * points[i]
				var flat := Vector2(-at.x, at.y) # the camera looks towards +Z
				bounds = Rect2(flat, Vector2.ZERO) if first else bounds.expand(flat)
				first = false
				if joints.has("head") and node.get_parent() == joints.head:
					head = Rect2(flat, Vector2.ZERO) if head_first else head.expand(flat)
					head_first = false
	var aspect := CELL.x / CELL.y
	var zoom := minf(0.92 * aspect / maxf(bounds.size.x, 0.01), 0.92 / maxf(bounds.size.y, 0.01))
	var cell := Vector2((index % GRID.x + 0.5 - GRID.x * 0.5) * aspect, GRID.y * 0.5 - index / GRID.x - 0.5)
	var center := bounds.get_center() * zoom
	if job.get("bust", false):
		# Picture units to pixels: one unit is one row, and y points down.
		var middle := region(job.key).get_center() + (head.get_center() - bounds.get_center()) * Vector2(1, -1) * zoom * CELL.y
		var side := maxf(head.size.x, head.size.y) * zoom * CELL.y * 1.12
		_faces[job.key] = Rect2(middle - Vector2(side, side) * 0.5, Vector2(side, side)).intersection(region(job.key))
	pivot.scale = Vector3.ONE * zoom
	pivot.position = Vector3(-(cell.x - center.x), cell.y - center.y, 0)


## Display poses: arms lie almost level so their tools read at a small size.
func _arrange(joints: Dictionary, slot: String) -> void:
	for id: String in joints:
		joints[id].rotation = Vector3.ZERO
	if slot.begins_with("arm"):
		joints[slot].rotation_degrees.x = 58
		joints["fore" + slot.right(2)].rotation_degrees.x = 22
	elif slot == "legs":
		joints.thigh_r.rotation_degrees = Vector3(12, 0, 8)
		joints.thigh_l.rotation_degrees = Vector3(-6, 0, -8)
