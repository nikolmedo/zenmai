class_name ActorRig
extends Node3D
## Joint tree plus code-driven animation: subclasses describe a target pose, this blends toward it.

signal anim_finished(anim: String)

## Rotation conventions, front is -Z: +X swings a limb forward, -X leans a body forward.
var joints := {}
var anim := "idle"
var clock := 0.0
## Multiplies playback, e.g. to match the walking speed.
var tempo := 1.0

# What the body is doing in the world, read by the "move" and "jump" poses.
var pace := 0.0 ## meters per second, eased
var stride := 0.0 ## phase of the step cycle, advanced by the distance covered so feet do not slide
var bank := 0.0 ## degrees leaned into a turn
var rise := 0.0 ## vertical speed while in the air
var brace := 0.0 ## crouch held on purpose, 0 to 1
var squash := 0.0 ## current crouch; a spring that follows `brace` and takes landings
var _squash_speed := 0.0

## Finds the stair under a point: `stairs.call(point)`, see CityStairs.at(). Bodies without it walk on level ground only.
var stairs := Callable():
	set(value):
		stairs = value
		gait = StairGait.new() if value.is_valid() else null
var paving := Callable() ## how far over the floor the ground is drawn, see CityBuilder.lift()
var gait: StairGait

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


## Advances the step cycle. `turning` is the heading change in radians per second.
func travel(delta: float, speed: float, turning := 0.0) -> void:
	pace = lerpf(pace, speed, 1.0 - exp(-delta * 11.0))
	stride = wrapf(stride + TAU * pace * delta / step_cycle(), 0.0, TAU)
	# Once halted, the last step closes instead of freezing half way. Not before: whoever still moves has to step.
	if speed < 0.15 and pace < 3.0:
		stride = move_toward(stride, roundf(stride / PI) * PI, delta * 11.0)
	bank = lerpf(bank, clampf(turning * pace * 0.45, -11.0, 11.0), 1.0 - exp(-delta * 7.0))


## Meters of a full cycle right now, on the level or on a stair.
func step_cycle() -> float:
	return gait.cycle if gait and gait.cycle > 0.0 else _cycle(pace)


## What a StairGait needs to know of a body, in meters of the world: the way from the hips to the sole with the leg
## straight, how far below the middle of the hips it starts, how far out the feet stand and where a sole is.
func leg() -> float:
	return 1.0


func hip_drop() -> float:
	return 0.0


func gauge() -> float:
	return 0.1


## How far a shoe reaches from the ball of the foot to its toe and to its heel.
func shoe() -> Vector2:
	return Vector2(0.1, 0.1)


## And how far to its sides.
func shoe_side() -> float:
	return CityStairs.EDGE


## The same, measured on the sole of a mesh whose ball lies at `ball`.
static func _measure_shoe(mesh: Mesh, ball: float, size: float) -> Vector2:
	var box := mesh.get_aabb()
	var out := Vector2.ZERO
	for p: Vector3 in (mesh.create_convex_shape(true, false) as ConvexPolygonShape3D).points:
		if p.y < box.position.y + 0.05:
			out = Vector2(maxf(out.x, ball - p.z), maxf(out.y, p.z - ball))
	return out * size


func sole(_side: String) -> Vector3:
	return global_position


## Bends a leg so that its sole comes to `at`; `weight` 0 leaves it as it is. `swing` is the part done of the way
## through the air, 1 on the ground.
func put_foot(_side: String, _at: Vector3, _weight: float, _swing: float) -> void:
	pass


## Takes the blow of a fall at `speed` meters per second.
func land(speed: float) -> void:
	_squash_speed += minf(speed, 12.0) * 2.9


## Meters covered by one full cycle, both steps.
func _cycle(_speed: float) -> float:
	return 1.5


## Frames between poses: far or unseen bodies move in fewer, larger steps.
var every := 1
var _owed := 0.0

const COARSE := 0.1 ## how soon the copies that cast drop to fewer triangles, against the usual 1
const INK_REACH := 30.0 ## meters past which the line round a figure of the street is under half a pixel wide
var _casting: Array[MeshInstance3D] = [] ## parts still owed a copy, see cast_coarse()
var _coarse: Array[MeshInstance3D] = []


## Bodies behind the camera are posed now and then, and those far down the street on every second or third
## frame: at that size nobody tells the steps apart. Whoever is near and on screen moves every frame.
static func every_for(camera: Camera3D, at: Vector3) -> int:
	if camera == null:
		return 1
	var away := at - camera.global_position
	var distance := away.length()
	if distance > 6.0 and away.dot(-camera.global_basis.z) < distance * 0.45:
		return 8
	return 3 if distance > 40.0 else 2 if distance > 20.0 else 1


## Whether a figure there is owed a shadow: near, and either in front of the camera or so close that
## the shadow could reach into view from behind it.
static func shadow_for(camera: Camera3D, at: Vector3) -> bool:
	if camera == null:
		return false
	var away := at - camera.global_position
	var distance := away.length()
	return distance < 20.0 and (distance < 5.0 or away.dot(-camera.global_basis.z) > distance * 0.4)


func _process(delta: float) -> void:
	_owed += delta
	if every > 1 and (Engine.get_process_frames() + (get_instance_id() >> 24)) % every != 0:
		return
	delta = _owed
	_owed = 0.0
	var tick := minf(delta, 0.033)
	_squash_speed += ((brace - squash) * 210.0 - _squash_speed * 21.0) * tick
	squash += _squash_speed * tick
	var stretch := (0.055 * clampf(rise / 6.0, 0.0, 1.0) if anim == "jump" else 0.0) - 0.05 * clampf(squash, 0.0, 1.0)
	scale = Vector3(1.0 - stretch * 0.5, 1.0 + stretch, 1.0 - stretch * 0.5)
	clock += delta * tempo
	if gait:
		gait.step(self, delta)
	_apply(1.0 - exp(-delta * _blend))
	if gait:
		gait.pose(self, delta)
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
		node.set_meta("no_shadow", true)
	parent.add_child(node)
	return node


## Figures of the street cast through coarse copies of their parts, and through nothing when `on` is false.
## Every split of the shadow map draws its casters again, so a crowd in full detail costs more there than on
## screen, and nobody reads the shadow of a passer-by that closely.
func cast_coarse(on: bool) -> void:
	if _casting.is_empty() and _coarse.is_empty():
		for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
			if part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				_coarse.append(part)
			elif part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and part.mesh:
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_casting.append(part)
	if on: # the copies wait until somebody first comes near
		for part in _casting:
			var copy := MeshInstance3D.new()
			var plain: ArrayMesh = (part.mesh as ArrayMesh).shadow_mesh if part.mesh is ArrayMesh else null
			copy.mesh = plain if plain else part.mesh
			copy.lod_bias = COARSE
			copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			part.add_child(copy)
			if part.skin: # a skirt bends with the legs in its shadow too
				copy.skin = part.skin
				copy.skeleton = copy.get_path_to(part.get_node(part.skeleton))
			_coarse.append(copy)
		_casting.clear()
	for copy in _coarse:
		copy.visible = on


## One in `step` of the vertices of a mesh, where its bones have taken them.
static func points(part: MeshInstance3D, surface: int, step := 1) -> PackedVector3Array:
	var arrays := part.mesh.surface_get_arrays(surface)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bends: Array[Transform3D] = []
	if part.skin and arrays[Mesh.ARRAY_BONES]:
		var skeleton: Skeleton3D = part.get_node(part.skeleton)
		for i in part.skin.get_bind_count():
			bends.append(skeleton.get_bone_global_pose(part.skin.get_bind_bone(i)) * part.skin.get_bind_pose(i))
	var out := PackedVector3Array()
	for i in range(0, verts.size(), step):
		var at := verts[i]
		if not bends.is_empty():
			at = Vector3.ZERO
			for j in range(i * 4, i * 4 + 4):
				if arrays[Mesh.ARRAY_WEIGHTS][j] > 0.0:
					at += bends[arrays[Mesh.ARRAY_BONES][j]] * verts[i] * arrays[Mesh.ARRAY_WEIGHTS][j]
		out.append(at)
	return out


## Draws every figure under `root` with or without its ink line. The line is a second draw of each part:
## past INK_REACH it is too thin to see, and a street full of people is drawn in half the calls without it.
static func ink(root: Node, on: bool) -> void:
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var mat := part.get_surface_override_material(0) as ShaderMaterial if part.mesh and part.mesh.get_surface_count() > 0 else null
		if mat and on and mat.has_meta("inked"):
			part.set_surface_override_material(0, mat.get_meta("inked"))
		elif mat and not on:
			part.set_surface_override_material(0, Toon.bare(mat))


func _clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	joints.clear()
	_rest.clear()
	_casting.clear()
	_coarse.clear()


## Adds the turns made by `part` scaled by `weight`.
func _partly(weight: float, part: Callable) -> void:
	var spin := _spin.duplicate()
	var shift := _shift.duplicate()
	part.call()
	for id: String in _spin:
		_spin[id] = spin.get(id, Vector3.ZERO).lerp(_spin[id], weight)
	for id: String in _shift:
		_shift[id] = shift.get(id, Vector3.ZERO).lerp(_shift[id], weight)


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
		var open := cos(_spin.get("thigh_" + side, Vector3.ZERO).z) # legs apart reach less far down
		for z: float in [-toe, heel]:
			lowest = minf(lowest, hips_y * cos(lean) - thigh * cos(a) * open - shin * (cos(b) - cos(a) * cos(b - a) * (1.0 - open)) - sole * cos(c) - z * sin(c))
	_shift["rig"] = Vector3(_shift.get("rig", Vector3.ZERO).x, air - lowest, _shift.get("rig", Vector3.ZERO).z)


## Two-bone reach in the side plane toward `to`: degrees for the upper bone and, relative to it, the lower one.
## `fold` 1 bends like a knee, -1 like an elbow.
static func _bend(to: Vector3, a: float, b: float, fold := 1.0) -> Vector2:
	var d := clampf(Vector2(to.y, to.z).length(), absf(a - b) + 0.01, a + b - 0.002)
	var aim := atan2(-to.z, -to.y)
	var upper := aim + fold * acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var lower := aim - fold * acos(clampf((b * b + d * d - a * a) / (2.0 * b * d), -1.0, 1.0))
	return Vector2(rad_to_deg(upper), rad_to_deg(lower - upper))


## Two-bone 3D leg IK in hips-local space: keeps the knee hinge upright along +X (projected orthogonal to the leg)
## so lifting a foot high or stepping diagonally never rolls the knee sideways or flips the leg.
## Returns [thigh_basis, knee_rad] where knee_rad <= 0 folds the shin backward around +X.
static func _leg_ik(to: Vector3, upper: float, lower: float) -> Array:
	var d := clampf(to.length(), absf(upper - lower) + 0.02, (upper + lower) * 0.992)
	var dir := to.normalized() if to.length_squared() > 1e-6 else Vector3.DOWN
	var axis_x := Vector3.RIGHT - dir * dir.x
	if axis_x.length_squared() < 1e-4:
		axis_x = Vector3.BACK.cross(dir)
	axis_x = axis_x.normalized()
	var bend_dir := axis_x.cross(dir)
	var cos_a := clampf((upper * upper + d * d - lower * lower) / (2.0 * upper * d), -1.0, 1.0)
	var sin_a := sqrt(maxf(1.0 - cos_a * cos_a, 0.0))
	var cos_k := clampf((upper * upper + lower * lower - d * d) / (2.0 * upper * lower), -1.0, 1.0)
	var knee_rad := -(PI - acos(cos_k))
	var thigh_y := -(dir * cos_a + bend_dir * sin_a)
	var thigh_z := axis_x.cross(thigh_y)
	return [Basis(axis_x, thigh_y, thigh_z), knee_rad]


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


## GPU draws in the color pass: every surface times its material passes.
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
