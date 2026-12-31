class_name Cyclist
extends Node3D
## A person riding a bicycle or a cargo trike along a closed route. Corners are rounded inside the route, never outside it.

const SIGHT := 60.0 ## meters from the camera beyond which it is neither drawn nor moved
const WHEEL := 0.31
const REAR := Vector3(0, WHEEL, 0.5)
const FRONT := Vector3(0, WHEEL, -0.58)
const GEAR := 3.4 ## meters per turn of the pedals
const CORNER := 3.0 ## meters before a corner where the turn begins
const LOOK := 7.0 ## meters of road ahead that have to be clear to keep the pace
const HALT := 1.8 ## distance kept from whoever stands on it
const BRAKE := 3.0 ## meters per second squared of an unhurried stop
const SOUND_REACH := 22.0 ## meters beyond which bicycle rolling sound fades out completely
const TRIKE_FRONT := Vector3(0.4, WHEEL, -0.8) ## right front wheel of a trike, either side of its box
const TRIKE_ROOM := 0.7 ## meters a trike reaches further ahead than a bicycle, box and all

static var _cache := {}
static var _lock := Mutex.new()

var model := HumanModel.new()
var speed := randf_range(3.4, 4.4)
var _bike := Node3D.new()
var _wheels: Array[Node3D] = []
var _crank: Node3D
var _path := Curve3D.new()
var _along := 0.0
var _pace := 0.0
var _heading := 0.0
var _lean := 0.0
var _shaded := false
var _inked := true
var _cargo := false
var _body_shape: CollisionShape3D
var _roll_sfx: AudioStreamPlayer3D
var _roll_level := 0.0
var _bell_cooldown := 0.0
var _was_braking := false
## Tells how far over the floor the ground is drawn under a point: `lift.call(point, standing still)`. See CityBuilder.lift().
var lift := Callable()
var _raised := 0.0 ## how far it rides over its route, where that crosses paving


## Builds the meshes ahead of time. Safe on a worker thread.
static func prepare(look: Dictionary, color: Color, cargo := false) -> void:
	HumanModel.prepare(look)
	for part: String in ["trike" if cargo else "frame", "wheel", "crank"]:
		_part(part, color)


func setup(look: Dictionary, route: PackedVector3Array, color: Color, cargo := false) -> void:
	_cargo = cargo
	if cargo:
		speed = randf_range(2.7, 3.2)
	add_child(model)
	var worn := look.duplicate()
	if worn.get("top", "") == "haori" or worn.get("bottom", "") == "skirt": # its long halves would part over the saddle; under a skirt go shorts
		worn.seated = true
	model.build(worn)
	model.cast_coarse(false)
	model.play("ride")
	var size: float = model.joints.rig.scale.y
	add_child(_bike)
	_bike.scale = Vector3.ONE * size
	_attach(_bike, "trike" if cargo else "frame", color)
	for at: Vector3 in [REAR, TRIKE_FRONT, TRIKE_FRONT * Vector3(-1, 1, 1)] if cargo else [REAR, FRONT]:
		var wheel := Node3D.new()
		wheel.position = at
		_bike.add_child(wheel)
		_attach(wheel, "wheel", color)
		_wheels.append(wheel)
	_crank = Node3D.new()
	_crank.position = HumanModel.CRANK
	_bike.add_child(_crank)
	_attach(_crank, "crank", color)
	_follow(route)
	model.snap("ride", 0.0)
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	_body_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.95, 1.5, 2.1) if cargo else Vector3(0.55, 1.5, 1.55)
	_body_shape.shape = box
	_body_shape.position = Vector3(0, 0.78, -0.25 if cargo else -0.05)
	body.add_child(_body_shape)
	add_child(body)
	_roll_sfx = Audio.make_loop_3d("bike_roll", SOUND_REACH + 2.0, 3.5)
	_roll_sfx.position = Vector3(0, 0.5, 0)
	add_child(_roll_sfx)
	Traffic.ride(self)


func _exit_tree() -> void:
	if _roll_sfx:
		_roll_sfx.stop()
		_roll_sfx.volume_db = Audio.SILENCE
		_roll_level = 0.0
	Traffic.park(self)


## The town is put away for a duel and brought back: the rider is on the road again.
func _enter_tree() -> void:
	if _body_shape:
		Traffic.ride(self)


## Starts `meters` along the route, to spread several riders on one.
func start_at(meters: float) -> void:
	_along = meters
	_place(0.0)


func _follow(route: PackedVector3Array) -> void:
	_path.bake_interval = 0.25
	var count := route.size()
	if count == 1:
		position = route[0]
	if count < 2:
		return
	for i in count:
		var at := route[i]
		var before := route[(i + count - 1) % count] - at
		var after := route[(i + 1) % count] - at
		var cut := minf(CORNER, minf(before.length(), after.length()) * 0.5)
		var from := at + before.normalized() * cut
		var to := at + after.normalized() * cut
		_path.add_point(from, Vector3.ZERO, (at - from) * 0.6)
		_path.add_point(to, (at - to) * 0.6, Vector3.ZERO)
	_path.add_point(_path.get_point_position(0))
	_pace = speed
	_place(0.0)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var distance := camera.global_position.distance_to(global_position) if camera else INF
	var near := distance < SIGHT
	visible = near
	if _body_shape:
		_body_shape.disabled = not near
	model.set_process(near)
	model.every = ActorRig.every_for(camera, global_position)
	if near and _shaded != ActorRig.shadow_for(camera, global_position):
		_shaded = not _shaded
		model.cast_coarse(_shaded)
		for part: MeshInstance3D in _bike.find_children("*", "MeshInstance3D", true, false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _shaded else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if near and _inked != (distance < ActorRig.INK_REACH):
		_inked = not _inked
		ActorRig.ink(self, _inked)
	# Keeps riding while hidden, at no cost, or it would wait out of sight for ever.
	if near:
		_place(delta)
		_update_sound(distance, delta)
	elif _path.point_count > 0:
		if _roll_sfx and _roll_sfx.playing:
			_roll_sfx.stop()
			_roll_level = 0.0
		_along += speed * delta
		position = _path.sample_baked(fposmod(_along, _path.get_baked_length()))


func _place(delta: float) -> void:
	if _path.point_count == 0:
		return
	var length := _path.get_baked_length()
	var here := _path.sample_baked(fposmod(_along, length), true)
	var ahead := _path.sample_baked(fposmod(_along + 0.9, length), true) - here
	var further := _path.sample_baked(fposmod(_along + 3.2, length), true) - _path.sample_baked(fposmod(_along + 2.3, length), true)
	var want := atan2(-ahead.x, -ahead.z)
	# Eases off when the road ahead bends.
	var bend := absf(angle_difference(want, atan2(-further.x, -further.z)))
	_pace = lerpf(_pace, speed * clampf(1.0 - bend * 0.55, 0.45, 1.0), 1.0 - exp(-delta * 2.5))
	# Brakes for whoever is on the road ahead, and waits until they move.
	var room := _room(length) - (TRIKE_ROOM if _cargo else 0.0)
	var braking := room < LOOK
	if braking:
		if not _was_braking and _pace > 1.2 and _bell_cooldown <= 0.0:
			_bell_cooldown = randf_range(5.0, 9.0)
			Audio.play_at("bike_bell", global_position + Vector3(0, 1.0, 0), 22.0, 4.0, -4.5)
		var limit := sqrt(2.0 * BRAKE * maxf(room - HALT, 0.0))
		_pace = 0.0 if room < HALT - 0.4 else minf(_pace, maxf(limit, _pace - 9.0 * delta))
	_was_braking = braking
	var from := _heading
	_heading = lerp_angle(from, want, 1.0 - exp(-delta * 9.0)) if delta > 0.0 else want
	var turning := angle_difference(from, _heading) / delta if delta > 0.0 else 0.0
	# A turning bike leans until gravity balances the turn.
	if not _cargo:
		_lean = lerpf(_lean, clampf(atan(_pace * turning / 9.8), -0.4, 0.4), 1.0 - exp(-delta * 5.0))
	var slope := atan2(ahead.y, Vector2(ahead.x, ahead.z).length())
	if lift.is_valid():
		_raised = lerpf(_raised, lift.call(here, false), 1.0 - exp(-delta * 12.0))
	position = here + Vector3.UP * _raised
	rotation = Vector3(slope, _heading, _lean)
	var step := _pace * delta
	_along = fposmod(_along + step, length)
	for wheel in _wheels:
		wheel.rotation.x = wrapf(wheel.rotation.x - step / (WHEEL * _bike.scale.x), -PI, PI)
	model.stride = wrapf(model.stride + TAU * step / GEAR, 0.0, TAU)
	_crank.rotation.x = -model.stride


func _update_sound(distance: float, delta: float) -> void:
	if _bell_cooldown > 0.0:
		_bell_cooldown -= delta
	if _roll_sfx == null:
		return
	var target := 0.0
	if distance < SOUND_REACH and _pace > 0.25:
		var speed_factor := clampf(_pace / maxf(speed, 0.1), 0.0, 1.0)
		var dist_factor := 1.0 - smoothstep(4.0, SOUND_REACH, distance)
		target = speed_factor * dist_factor * dist_factor
	_roll_level = lerpf(_roll_level, target, 1.0 - exp(-delta * 6.0))
	if target <= 0.001 and _roll_level < 0.005:
		_roll_level = 0.0
	if _roll_level <= 0.0:
		if _roll_sfx.playing:
			_roll_sfx.stop()
		return
	_roll_sfx.pitch_scale = lerpf(0.82, 1.12, clampf(_pace / 4.4, 0.0, 1.0))
	_roll_sfx.volume_db = -10.5 + linear_to_db(_roll_level)
	if not _roll_sfx.playing and _roll_sfx.stream != null:
		_roll_sfx.play(randf() * maxf(_roll_sfx.stream.get_length() - 0.1, 0.0))


## Meters of the route ahead with nobody on them.
func _room(length: float) -> float:
	if not Traffic.near(position, LOOK + 1.0) and not Traffic.rider_near(self, position, LOOK + 2.5) and not Traffic.walker_near(position, LOOK + 1.0):
		return INF
	var d := 0.4
	while d < LOOK:
		var spot := _path.sample_baked(fposmod(_along + d, length), true)
		# A bike waiting ahead is as long as this one, so it is given more room than a person.
		# Somebody walking along the pavement beside the lane, or stopped at a window, is passed: braking is for
		# whoever is on the road or crossing it.
		var on := _path.sample_baked(fposmod(_along + d + 0.4, length), true) - spot
		var along := Vector3(on.x, 0.0, on.z).normalized()
		if Traffic.near(spot, 1.0 if _cargo else 0.8) or Traffic.rider_near(self, spot, 1.3) or Traffic.walker_near(spot, 0.9, along, 0.82 if _cargo else 0.62):
			return d
		d += 0.4
	return INF


func _attach(parent: Node3D, part: String, color: Color) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _part(part, color)
	node.set_surface_override_material(0, Toon.robot_material(Color.WHITE, {"gloss": 0.56, "metal": 0.85, "rim": 0.18, "grain": 0.42}))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # until somebody is near enough to see its shadow
	parent.add_child(node)


static func _part(part: String, color: Color) -> ArrayMesh:
	var key := part + (color.to_html() if part in ["frame", "trike"] else "")
	_lock.lock()
	var known: ArrayMesh = _cache.get(key)
	_lock.unlock()
	if known:
		return known
	var k := MeshKit.new()
	match part:
		"frame":
			_frame(k, color)
		"trike":
			_trike(k, color)
		"wheel":
			_wheel(k)
		"crank":
			_pedals(k)
	var mesh := k.to_mesh()
	_lock.lock()
	_cache[key] = mesh
	_lock.unlock()
	return mesh


static func _bar(k: MeshKit, points: PackedVector3Array, r: float, color: Color) -> void:
	var radii := PackedFloat32Array()
	radii.resize(points.size())
	radii.fill(r)
	k.tube(points, radii, color, 1.0, Vector3.RIGHT if absf((points[1] - points[0]).normalized().x) < 0.9 else Vector3.UP, 8, 3 if points.size() > 2 else 1)


## What a bike and a trike share: the frame from the head tube back, saddle, rack, rear mudguard and chain guard.
static func _rear_half(k: MeshKit, color: Color) -> void:
	var dark := Color("322e38")
	var steel := Color("c3ccdb")
	var crank := HumanModel.CRANK
	var seat := HumanModel.SADDLE + Vector3(0, -0.13, 0.03)
	var neck := Vector3(0, 0.74, -0.4)
	_bar(k, [neck, Vector3(0, 0.5, -0.27), crank + Vector3(0, 0.03, -0.02)], 0.021, color)
	_bar(k, [neck + Vector3(0, -0.09, -0.01), Vector3(0, 0.42, -0.2), crank], 0.015, color)
	_bar(k, [crank, seat + Vector3(0, -0.12, -0.02)], 0.018, color)
	_bar(k, [seat + Vector3(0, -0.13, -0.02), seat], 0.012, steel)
	_bar(k, [neck + Vector3(0, -0.1, -0.015), neck + Vector3(0, 0.05, 0.015)], 0.024, color)
	for s: float in [-1.0, 1.0]:
		var side := Vector3(s * 0.045, 0, 0)
		_bar(k, [crank + side * 0.6, REAR + side], 0.0095, color)
		_bar(k, [seat + Vector3(s * 0.012, -0.16, -0.02), REAR + side], 0.0085, color)
		var grip := HumanModel.GRIP * Vector3(s, 1, 1)
		_bar(k, [grip + Vector3(0, 0.006, -0.05), grip + Vector3(s * 0.004, -0.004, 0.06)], 0.0155, dark)
		_bar(k, [REAR + side + Vector3(0, 0.0, 0.02), REAR + Vector3(s * 0.05, 0.36, 0.1)], 0.006, steel)
		_bar(k, [REAR + Vector3(s * 0.05, 0.36, -0.12), REAR + Vector3(s * 0.05, 0.36, 0.2)], 0.007, steel)
	for z: float in [-0.1, 0.0, 0.1, 0.19]:
		_bar(k, [REAR + Vector3(-0.055, 0.362, z), REAR + Vector3(0.055, 0.362, z)], 0.006, steel)
	_guard(k, REAR, -40.0, 100.0, color)
	# Saddle: wide at the back, narrow nose.
	k.rbox(seat + Vector3(0, 0.012, 0.045), Vector3(0.17, 0.05, 0.13), 0.022, dark, Vector3.ZERO, Vector2(0.84, 0.86))
	k.rbox(seat + Vector3(0, 0.014, -0.06), Vector3(0.062, 0.042, 0.17), 0.019, dark)
	k.ball(REAR + Vector3(0, 0.33, 0.215), Vector3(0.022, 0.022, 0.014), Color("e2543b"), Vector3.ZERO, 10)
	# Chain guard on the right.
	k.rbox(Vector3(0.05, 0.3, 0.2), Vector3(0.012, 0.075, 0.44), 0.005, Color("f6ead2"))


## Mudguard hugging a wheel between two angles, measured from the top backward.
static func _guard(k: MeshKit, hub: Vector3, from: float, to: float, color: Color) -> void:
	var arc := PackedVector3Array()
	var size := PackedFloat32Array()
	for i in 9:
		var a := deg_to_rad(lerpf(from, to, i / 8.0))
		arc.append(hub + Vector3(0, cos(a), sin(a)) * (WHEEL + 0.03))
		size.append(0.03)
	k.tube(arc, size, color, 0.28, Vector3.UP, 8, 1)


## City bike: low step-through frame, mudguards, rack, basket and lamp.
static func _frame(k: MeshKit, color: Color) -> void:
	var dark := Color("322e38")
	var steel := Color("c3ccdb")
	var cream := Color("f6ead2")
	var neck := Vector3(0, 0.74, -0.4)
	_rear_half(k, color)
	_guard(k, FRONT, -65.0, 75.0, color)
	for s: float in [-1.0, 1.0]:
		var side := Vector3(s * 0.045, 0, 0)
		_bar(k, [neck + side + Vector3(0, -0.1, -0.02), FRONT + side + Vector3(0, 0.12, 0.045), FRONT + side], 0.011, steel)
		# Handlebar swept back to the grips.
		var grip := HumanModel.GRIP * Vector3(s, 1, 1)
		_bar(k, [neck + Vector3(0, 0.2, 0.02), Vector3(s * 0.12, grip.y + 0.015, neck.z - 0.01), grip + Vector3(0, 0.006, -0.05), grip], 0.0095, steel)
	_bar(k, [neck, neck + Vector3(0, 0.21, 0.02)], 0.013, steel)
	# Basket with a cream lining band, lamp below it.
	var basket := Vector3(0, 0.86, -0.57)
	k.rbox(basket, Vector3(0.29, 0.19, 0.2), 0.026, Color("a9733f"), Vector3.ZERO, Vector2(1.14, 1.12))
	k.rbox(basket + Vector3(0, 0.088, 0), Vector3(0.345, 0.026, 0.24), 0.012, Color("cf9152"))
	k.rbox(basket + Vector3(0, 0.099, 0), Vector3(0.3, 0.012, 0.195), 0.005, dark)
	for y: float in [-0.045, 0.02]:
		k.rbox(basket + Vector3(0, y, 0), Vector3(0.31 + y * 0.2, 0.014, 0.219 + y * 0.13), 0.006, Color("7c5230"))
	k.ball(Vector3(0, 0.68, -0.49), Vector3(0.036, 0.036, 0.034), steel, Vector3.ZERO, 12)
	k.ball(Vector3(0, 0.68, -0.512), Vector3(0.027, 0.027, 0.02), cream, Vector3.ZERO, 12)


## Delivery trike: a slatted wooden box of parcels between two front wheels, pushed by its handlebar.
static func _trike(k: MeshKit, color: Color) -> void:
	var dark := Color("322e38")
	var steel := Color("c3ccdb")
	var cream := Color("f6ead2")
	var wood := Color("cf9152")
	var hold := Vector3(0, 0.62, -0.82)
	_rear_half(k, color)
	_bar(k, [Vector3(0, 0.66, -0.4), Vector3(0, 0.4, -0.52)], 0.022, color)
	_bar(k, [TRIKE_FRONT * Vector3(-1, 1, 1), TRIKE_FRONT], 0.017, dark)
	k.rbox(hold + Vector3(0, -0.2, 0), Vector3(0.62, 0.05, 0.74), 0.014, dark)
	k.rbox(hold, Vector3(0.6, 0.36, 0.72), 0.02, wood, Vector3.ZERO, Vector2(1.08, 1.06))
	for y: float in [-0.07, 0.05]:
		k.rbox(hold + Vector3(0, y, 0), Vector3(0.625 + y * 0.12, 0.012, 0.745 + y * 0.1), 0.004, wood.darkened(0.35))
	k.rbox(hold + Vector3(0, 0.17, 0), Vector3(0.68, 0.045, 0.79), 0.016, color)
	k.rbox(hold + Vector3(0, 0.186, 0), Vector3(0.6, 0.02, 0.71), 0.006, dark)
	# Painted panel with a parcel tied in a cross, on both flanks and on the front.
	for face: Array in [[Vector3(0.312, -0.01, 0), 90.0], [Vector3(-0.312, -0.01, 0), -90.0], [Vector3(0, -0.01, -0.374), 180.0]]:
		var turn := Vector3(0, face[1], 0)
		var out: Vector3 = Vector3(0, 0, 0.007).rotated(Vector3.UP, deg_to_rad(face[1]))
		k.rbox(hold + face[0], Vector3(0.4, 0.22, 0.012), 0.005, cream, turn)
		k.rbox(hold + face[0] + out, Vector3(0.13, 0.13, 0.01), 0.004, color, turn)
		k.rbox(hold + face[0] + out * 1.7, Vector3(0.13, 0.018, 0.01), 0.003, cream, turn)
		k.rbox(hold + face[0] + out * 1.7, Vector3(0.018, 0.13, 0.01), 0.003, cream, turn)
	# Load: parcels, a crate of oranges and a roll of cloth.
	k.rbox(hold + Vector3(-0.14, 0.27, 0.16), Vector3(0.28, 0.2, 0.3), 0.012, Color("b98a5a"), Vector3(0, 6, 0))
	k.rbox(hold + Vector3(-0.14, 0.27, 0.16), Vector3(0.05, 0.206, 0.306), 0.004, cream, Vector3(0, 6, 0))
	k.rbox(hold + Vector3(-0.13, 0.42, 0.17), Vector3(0.2, 0.11, 0.2), 0.01, Color("d9b98a"), Vector3(0, -12, 0))
	k.rbox(hold + Vector3(0.15, 0.24, -0.17), Vector3(0.24, 0.13, 0.28), 0.01, wood.darkened(0.2))
	for i in 6:
		k.ball(hold + Vector3(0.09 + 0.115 * (i % 2), 0.325, -0.26 + 0.09 * (i / 2)), Vector3.ONE * 0.05, Color("f0913c"), Vector3.ZERO, 10)
	k.tube([hold + Vector3(-0.24, 0.24, -0.24), hold + Vector3(0.0, 0.25, -0.27)], [0.055, 0.055], Color("5b86a8"), 1.0, Vector3.UP, 10, 1)
	k.tube([hold + Vector3(0.12, 0.25, 0.2), hold + Vector3(0.24, 0.25, 0.2)], [0.07, 0.07], cream, 1.0, Vector3.UP, 10, 1)
	for s: float in [-1.0, 1.0]:
		_guard(k, TRIKE_FRONT * Vector3(s, 1, 1), -70.0, 80.0, color)
		var grip := HumanModel.GRIP * Vector3(s, 1, 1)
		_bar(k, [Vector3(s * 0.24, 0.72, -0.43), Vector3(s * 0.23, grip.y - 0.03, -0.41), grip + Vector3(0, 0.006, -0.05), grip], 0.0115, steel)
		k.ball(hold + Vector3(s * 0.24, -0.13, -0.385), Vector3(0.036, 0.036, 0.024), cream, Vector3.ZERO, 12)
	_bar(k, [Vector3(-0.23, 0.9, -0.415), Vector3(0.23, 0.9, -0.415)], 0.0095, steel)
	# Pennant on a whip, so it is seen over parked things.
	_bar(k, [Vector3(-0.24, 0.5, 0.42), Vector3(-0.24, 1.75, 0.46)], 0.006, steel)
	_bar(k, [Vector3(-0.24, 0.52, 0.42), Vector3(-0.05, 0.6, 0.42)], 0.006, steel)
	k.plate([Vector2(0, 0), Vector2(0, 0.17), Vector2(0.24, 0.085)], 0.008, color, MeshKit.at(Vector3(-0.24, 1.57, 0.46), Vector3(0, -90, 0)), 1, 0.003)


static func _wheel(k: MeshKit) -> void:
	var flat := MeshKit.at(Vector3.ZERO, Vector3(0, 0, 90))
	k.torus(flat, WHEEL - 0.022, 0.022, Color("322e38"), 1.0, 1.0, 28)
	k.torus(flat, WHEEL - 0.046, 0.0085, Color("dfe5f1"), 1.0, 1.0, 28)
	for i in 10:
		var a := TAU * i / 10.0
		var out := Vector3(0, cos(a), sin(a))
		k.tube([out * 0.02 + Vector3(0.014 if i % 2 else -0.014, 0, 0), out * (WHEEL - 0.05)], [0.0035, 0.0035], Color("c3ccdb"), 1.0, Vector3.RIGHT, 4, 1)
	k.tube([Vector3(-0.05, 0, 0), Vector3(0.05, 0, 0)], [0.017, 0.017], Color("8a93a6"), 1.0, Vector3.UP, 8, 1)


static func _pedals(k: MeshKit) -> void:
	var steel := Color("c3ccdb")
	k.torus(MeshKit.at(Vector3(0.036, 0, 0), Vector3(0, 0, 90)), 0.068, 0.008, Color("8a93a6"), 1.0, 1.0, 18)
	k.tube([Vector3(-0.055, 0, 0), Vector3(0.055, 0, 0)], [0.019, 0.019], steel, 1.0, Vector3.UP, 8, 1)
	for s: float in [-1.0, 1.0]:
		var end := Vector3(s * 0.062, HumanModel.CRANK_R * s, 0)
		k.tube([Vector3(s * 0.055, 0, 0), end], [0.012, 0.0095], steel, 1.0, Vector3.RIGHT, 7, 1)
		k.tube([end, end + Vector3(s * 0.085, 0, 0)], [0.016, 0.016], Color("322e38"), 1.0, Vector3.UP, 7, 1)
