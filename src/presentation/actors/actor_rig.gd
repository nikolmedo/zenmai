class_name ActorRig
extends Node3D
## Joint tree plus code-driven animation: subclasses describe a target pose, this blends towards it.

signal anim_finished(anim: String)

## Rotation conventions, front is -Z: +X swings a limb forward, -X leans a body forward.
var joints := {}
var anim := "idle"
var clock := 0.0
## Multiplies playback, e.g. to match the walking speed.
var tempo := 1.0

var _spin := {}
var _shift := {}
var _rest := {}
var _blend := 14.0
var _seed := randf() * TAU
var _reported := false


## Seconds for each anim that ends; looping ones are absent.
func _durations() -> Dictionary:
	return {}


## Anims that keep their pose or loop after reporting their end.
func _sustained() -> PackedStringArray:
	return []


func _anims() -> PackedStringArray:
	return ["idle"]


func _pose(_name: String, _t: float) -> void:
	pass


func play(next: String) -> void:
	if next not in _anims():
		next = "idle"
	var ends := _durations().has(anim)
	if next == anim and not ends:
		return
	var interrupted := anim if ends and not _reported else ""
	anim = next
	clock = 0.0
	_reported = false
	# Callers may be awaiting the anim that was just cut short.
	if interrupted != "":
		anim_finished.emit(interrupted)


func _process(delta: float) -> void:
	clock += delta * tempo
	_apply(1.0 - exp(-delta * _blend))
	if _durations().has(anim) and not _reported and clock >= _durations()[anim]:
		var done := anim
		_reported = true
		if done not in _sustained():
			anim = "idle"
			clock = 0.0
			_reported = false
		anim_finished.emit(done)


## Jumps to a moment of an anim without blending (previews, portraits).
func snap(name_: String, time: float) -> void:
	anim = name_
	clock = time
	_apply(1.0)


func _apply(weight: float) -> void:
	if joints.is_empty():
		return
	_spin.clear()
	_shift.clear()
	_blend = 14.0
	_pose(anim, clock)
	for id: String in joints:
		var node: Node3D = joints[id]
		node.rotation = node.rotation.lerp(_spin.get(id, Vector3.ZERO), weight)
		node.position = node.position.lerp(_rest[id] + _shift.get(id, Vector3.ZERO), weight)


func _joint(id: String, parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = id
	node.position = at
	parent.add_child(node)
	joints[id] = node
	_rest[id] = at
	return node


func _mesh(parent: Node3D, mesh: Mesh, material: Material, at := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	if mesh.get_surface_count() > 0:
		node.set_surface_override_material(0, material)
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	joints.clear()
	_rest.clear()


## Degrees, added to whatever the pose already set.
func _turn(id: String, x: float, y := 0.0, z := 0.0) -> void:
	_spin[id] = _spin.get(id, Vector3.ZERO) + Vector3(x, y, z) * PI / 180.0


## Same turn for "_r" and mirrored for "_l".
func _pair(id: String, x: float, y := 0.0, z := 0.0) -> void:
	_turn(id + "_r", x, y, z)
	_turn(id + "_l", x, -y, -z)


func _move(id: String, by: Vector3) -> void:
	_shift[id] = _shift.get(id, Vector3.ZERO) + by


## Shifts the rig so the lowest sole touches the floor (`sole` is the height below an ankle joint); `air` lifts it on purpose.
func _plant(hips_y: float, thigh: float, shin: float, toe: float, heel: float, air := 0.0, sole := 0.0) -> void:
	var lean: float = _spin.get("rig", Vector3.ZERO).x
	var lowest := INF
	for side: String in ["r", "l"]:
		var a: float = lean + _spin.get("thigh_" + side, Vector3.ZERO).x
		var b: float = a + _spin.get("shin_" + side, Vector3.ZERO).x
		var c: float = b + _spin.get("foot_" + side, Vector3.ZERO).x
		for z: float in [-toe, heel]:
			lowest = minf(lowest, hips_y * cos(lean) - thigh * cos(a) - shin * cos(b) - sole * cos(c) - z * sin(c))
	_shift["rig"] = Vector3(_shift.get("rig", Vector3.ZERO).x, air - lowest, _shift.get("rig", Vector3.ZERO).z)


## Eased value at `t` from flat [time, value, time, value...] keys.
static func _keys(t: float, k: PackedFloat32Array) -> float:
	for i in range(2, k.size(), 2):
		if t < k[i]:
			return lerpf(k[i - 1], k[i + 1], smoothstep(k[i - 2], k[i], t))
	return k[k.size() - 1]


## Transform of a joint relative to the scene when inside the tree, or to this node's parent.
func _world(node: Node3D) -> Transform3D:
	if is_inside_tree():
		return node.global_transform
	var xf := Transform3D.IDENTITY
	var step: Node = node
	while step != self:
		xf = (step as Node3D).transform * xf
		step = step.get_parent()
	return transform * xf


## GPU draws in the colour pass: every surface times its material passes.
func draw_calls() -> int:
	var total := 0
	for node: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if not node.is_visible_in_tree() and is_inside_tree():
			continue
		for i in node.mesh.get_surface_count():
			var mat := node.get_active_material(i)
			while mat:
				total += 1
				mat = mat.next_pass
	return total
