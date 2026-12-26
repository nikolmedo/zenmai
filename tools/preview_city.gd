extends SceneTree
## Builds the city, checks its contract, and saves one PNG per viewpoint.
## Extra args after "--": names of the views to render (all by default), or "name:x,y,z,x,y,z" for a new one.
## Headless it only checks; "part:points", "part:passages", "part:arms" or "part:climb" runs that part alone, so they can go in parallel.

const REQUIRED: Array[String] = ["spawn", "workshop", "bazaar", "boutique", "clinic", "plaza", "stadium", "pier", "shrine", "lighthouse", "cable_car", "ramen"]
const VIEWS := {
	"canal": [Vector3(-1.4, 2.2, 49), Vector3(3.5, 2.4, 20)],
	"canal_north": [Vector3(3.8, 2.4, 2), Vector3(-16, 3.0, -40)],
	"plaza": [Vector3(26.5, 3.4, 51), Vector3(42, 3.6, 28)],
	"spawn": [Vector3(20.5, 2.6, 29), Vector3(60, 10, 72)],
	"shops": [Vector3(31, 2.2, 38), Vector3(29.5, 4.0, 26)],
	"east_shops": [Vector3(45, 2.4, 43), Vector3(58, 3.6, 42)],
	"front_workshop": [Vector3(25.6, 1.65, 32.2), Vector3(24.7, 1.75, 26)],
	"front_bazaar": [Vector3(34.6, 1.65, 32.0), Vector3(36.6, 1.75, 26)],
	"front_boutique": [Vector3(49.6, 1.65, 32.2), Vector3(48.4, 1.75, 26)],
	"front_clinic": [Vector3(51.4, 1.65, 36.4), Vector3(58, 1.75, 35)],
	"front_ramen": [Vector3(52.0, 1.65, 46.6), Vector3(58, 1.75, 49.4)],
	"shelf": [Vector3(33.4, 1.6, 28.6), Vector3(33.0, 1.15, 26)],
	"harbour": [Vector3(-22, 7, 112), Vector3(60, 14, 100)],
	"docks": [Vector3(-108, 3, 87), Vector3(-50, 5, 80)],
	"shrine": [Vector3(20, 3.0, -62), Vector3(20, 9, -100)],
	"shrine_top": [Vector3(26, 14.6, -101.5), Vector3(18, 14.6, -114)],
	"stadium": [Vector3(77.6, 2.4, 8), Vector3(86, 9.5, -30)],
	"rail": [Vector3(66.5, 5.5, 25), Vector3(71, 10.5, 4)],
	"rail_north": [Vector3(48.5, 16.5, -76), Vector3(56, 11, -100)],
	"bay": [Vector3(-26, 2.6, 90), Vector3(60, 8, 230)],
	"canal_wall": [Vector3(-1.6, 2.6, 60), Vector3(15, -0.8, 47)],
	"arcade": [Vector3(-55, 2.2, 31.8), Vector3(-20, 3.2, 29.5)],
	"street": [Vector3(-108, 2.4, 3), Vector3(-60, 4, -2)],
	"forecourt": [Vector3(80.5, 5.5, 35.5), Vector3(90, 8, -8)],
	"crossing": [Vector3(-70, 1.9, 5.2), Vector3(-56, 1.6, -4)],
	"gate": [Vector3(66, 9, 8), Vector3(84, 9, -30)],
	"back_lot": [Vector3(-85, 9, 44), Vector3(-86, 0, 56)],
	"skyline": [Vector3(-60, 26, 40), Vector3(60, 24, -80)],
	"props": [Vector3(84.2, 1.8, 24.2), Vector3(78.6, 1.2, 23.6)],
	"wall_foot": [Vector3(9.5, 1.7, -6.5), Vector3(20, 1.4, -14)],
	"paving": [Vector3(20, 1.6, 53), Vector3(30, 0.0, 46)],
	"kerb": [Vector3(-90, 1.7, 5.6), Vector3(-80, 0.0, 2.5)],
	"vista": [Vector3(-3.0, 3.6, 24), Vector3(-19, 9.0, -20)],
	"aerial": [Vector3(-105, 78, 150), Vector3(15, 0, 0)],
}

var _fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	Toon.add_daylight(world)
	var city := CityBuilder.new()
	world.add_child(city)
	var start := Time.get_ticks_usec()
	city.build()
	print("build_ms=%d" % ((Time.get_ticks_usec() - start) / 1000.0))
	for n in world.find_children("*", "WorldEnvironment", true, false):
		CityBuilder.apply_sky((n as WorldEnvironment).environment)
	await physics_frame
	await physics_frame
	await _check(city)
	if DisplayServer.get_name() == "headless":
		quit(_fails)
		return
	while city.get_children().any(func(n: Node) -> bool: return String(n.name).begins_with("Fitting")):
		await process_frame # the shop windows are still getting their finished robots
	var camera := Camera3D.new()
	camera.fov = 62
	camera.far = 1400
	world.add_child(camera)
	camera.make_current()
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var only := OS.get_cmdline_user_args()
	if only.has("prof"):
		await _prof(city, camera)
		quit()
		return
	var views := VIEWS.duplicate()
	for arg in only:
		# "name:x,y,z,x,y,z" looks from the first point to the second.
		var n := arg.get_slice(":", 1).split_floats(",") if ":" in arg else PackedFloat64Array()
		if n.size() == 6:
			only.append(arg.get_slice(":", 0))
			views[arg.get_slice(":", 0)] = [Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5])]
	for id: String in views:
		if only.size() > 0 and not only.has(id):
			continue
		camera.look_at_from_position(views[id][0], views[id][1])
		for i in 8:
			await process_frame
		var t := Time.get_ticks_usec()
		for i in 20:
			await process_frame
		var frame := (Time.get_ticks_usec() - t) / 20000.0
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/city_%s.png" % id)
		print("%s draws=%d prims=%dk frame=%.1fms gpu=%sms" % [id, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, frame, await _gpu()])
	if only.is_empty() or only.has("shimmer"):
		await _shimmer(camera)
	quit(_fails)


## Cost of each mesh family: hides it, then removes only its shadow.
func _prof(city: CityBuilder, camera: Camera3D) -> void:
	for id: String in ["arcade", "street", "canal"]:
		camera.look_at_from_position(VIEWS[id][0], VIEWS[id][1])
		print(id, " base ", await _gpu())
		var ink: float = 46.0
		for v: float in [0.0, ink, 0.0, ink]:
			CityMaterials.surface().set_shader_parameter("ink_range", v)
			print("  ink_range=%d %s" % [v, await _gpu()])
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
		print("  very low shadow filter ", await _gpu())
		RenderingServer.directional_soft_shadow_filter_set_quality(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"))
		var plain := Toon.material(Color.WHITE)
		var painted := city.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D and (n as MeshInstance3D).mesh.surface_get_material(0) == CityMaterials.surface())
		for n: MeshInstance3D in painted:
			n.material_override = plain
		print("  flat material ", await _gpu())
		for n: MeshInstance3D in painted:
			n.material_override = null
		for family: String in ["Caster", "Chunk", "Ground", "Fine", "Shade", "holo", "pole", "tree", "tall", "hill", "blossom", "Backdrop", "Water", "contact", "planter", "lamp"]:
			var nodes := city.get_children().filter(func(n: Node) -> bool: return String(n.name).begins_with(family))
			for n: Node3D in nodes:
				n.visible = false
			var hidden := await _gpu()
			var casts := {}
			for n: GeometryInstance3D in nodes:
				n.visible = true
				casts[n] = n.cast_shadow
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			print("  %s hidden=%s no_shadow=%s" % [family, hidden, await _gpu()])
			for n: GeometryInstance3D in nodes:
				n.cast_shadow = casts[n]


## Slides the camera 2 cm and counts pixels that jump: high values would crawl in motion.
## Only flicker caused by a 2 cm camera step: time stands still, so real movement does not count.
func _shimmer(camera: Camera3D) -> void:
	Engine.time_scale = 0.0
	for id: String in ["street", "canal", "arcade"]:
		var shots: Array[Image] = []
		for step in 2:
			camera.look_at_from_position(VIEWS[id][0] + Vector3(0.02, 0, 0) * step, VIEWS[id][1] + Vector3(0.02, 0, 0) * step)
			for i in 4:
				await process_frame
			await RenderingServer.frame_post_draw
			shots.append(root.get_texture().get_image())
		var jumps := 0
		var total := 0
		for y in range(0, shots[0].get_height(), 3):
			for x in range(0, shots[0].get_width(), 3):
				total += 1
				if absf(shots[0].get_pixel(x, y).get_luminance() - shots[1].get_pixel(x, y).get_luminance()) > 0.12:
					jumps += 1
		print("shimmer %s %.2f%%" % [id, 100.0 * jumps / total])
	Engine.time_scale = 1.0


func _gpu() -> String:
	var sum := 0.0
	for i in 6:
		await process_frame
	for i in 14:
		await process_frame
		sum += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
	return "%.1f" % (sum / 14)


func _fail(message: String) -> void:
	_fails += 1
	if _fails < 25:
		print("FAIL ", message)


func _wanted(part: String) -> bool:
	var parts := Array(OS.get_cmdline_user_args()).filter(func(arg: String) -> bool: return arg.begins_with("part:"))
	return parts.is_empty() or "part:" + part in parts


func _check(city: CityBuilder) -> void:
	var space := city.get_world_3d().direct_space_state
	var ids := REQUIRED.duplicate()
	for i in 16:
		ids.append("npc_%02d" % (i + 1))
	for id in ids:
		if not city.has_point(id):
			_fail("missing " + id)
			continue
		var t := city.point(id)
		_ground(space, id, t.origin)
		if _blocked(space, t.origin, 1.5, 0.9):
			_fail("clearance " + id)
		var ray := PhysicsRayQueryParameters3D.create(t.origin + Vector3.UP, t.origin + Vector3.UP - t.basis.z * 2.0, 1)
		if space.intersect_ray(ray):
			_fail("faces a wall " + id)
	var walks := city.routes()
	for r in walks.size():
		for p in walks[r]:
			_ground(space, "route %d %s" % [r, p], p)
			if _blocked(space, p, 0.35, 0.8):
				_fail("route %d blocked at %s" % [r, p])
	if not _wanted("points"):
		pass
	elif DisplayServer.get_name() != "headless": # The dummy renderer keeps no copies.
		_loose_props(city)
	if _wanted("points"):
		_flood(space, city, ids)
	if _wanted("passages"):
		_passages(space)
	if _wanted("arms"):
		await _camera_arm(space, city, ids)
	if _wanted("climb"):
		await _climb(city)
	print("checked points=%d routes=%d shapes=%d solids=%d fails=%d" % [ids.size(), walks.size(), city.map_shapes().size(), city.body.get_child_count(), _fails])


## What looks open is open: the light of the duel rings, logos included, and the ground between the legs of a crane.
func _passages(space: PhysicsDirectSpaceState3D) -> void:
	var stops := {}
	var slab := PhysicsShapeQueryParameters3D.new()
	slab.shape = BoxShape3D.new()
	slab.shape.size = Vector3(5.0, 1.5, 0.5)
	slab.collision_mask = 1
	for ring in CityLayout.RINGS:
		for i in 8:
			if i % 4 == 1:
				continue
			var a := TAU * (i + 1) / 8
			slab.transform = Transform3D(Basis(Vector3.UP, PI / 2 - a), Vector3(ring.x, 1.4, ring.y) + Vector3(cos(a), 0, sin(a)) * 9.0 * cos(PI / 8))
			if not space.intersect_shape(slab, 1).is_empty():
				stops["the light of a duel ring stops people at %s" % slab.transform.origin] = true
	for at in CityLandmarks.CRANES:
		for way: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
			for step in range(-30, 31):
				for aside: float in [-1.0, 0.0, 1.0]:
					var p := at + way * step * 0.1 + way.cross(Vector3.UP) * aside
					if _blocked(space, p, 0.35, 0.3):
						stops["no way under the crane at %s" % at] = true
	for line: String in stops:
		_fail(line)


## Bikes have no body, so the walks and roads are tested against the drawn copies.
func _loose_props(city: CityBuilder) -> void:
	var count := 0
	var near := {Vector2(-1, 45): 99.0, Vector2(-70, 3): 99.0} # Spots of two old mistakes.
	for n in city.get_children():
		if not String(n.name).begins_with("bike_"):
			continue
		var many := (n as MultiMeshInstance3D).multimesh
		for i in many.instance_count:
			var t := (n as Node3D).transform * many.get_instance_transform(i)
			count += 1
			for spot: Vector2 in near:
				near[spot] = minf(near[spot], spot.distance_to(Vector2(t.origin.x, t.origin.z)))
			for end: float in [-0.8, 0.0, 0.8]:
				var p := t * Vector3(0, 0, end)
				var q := Vector2(p.x, p.z)
				var lane := absf(absf(CityLayout.canal_distance(q)) - 9.2)
				if CityLayout.in_road(q) or city._layout.near_walk(q, 0.6) or lane < 1.4 and q.y > -70.0:
					_fail("bike in the way at %s" % p)
					break
	for i in 72:
		var a := TAU * i / 72
		var rim := Vector2(CityLayout.STADIUM.x + cos(a) * 24.4, CityLayout.STADIUM.z + sin(a) * 24.4)
		if CityRail.covers(rim, 0.0):
			_fail("stadium cornice in the train gauge at %s" % rim)
	print("nearest_bikes=", near)
	print("bikes=%d meetings=%d seats=%d rings=%d" % [count, city.meetings.size(), city.seats.size(), city.rings.size()])


## The player walks and runs up every outdoor stair without jumping: a lip of a few centimetres where the ramp under
## the steps meets the floor above is enough to stop the feet, and no query sees it.
func _climb(city: CityBuilder) -> void:
	root.get_node("Game").start_new("Noa", {"hair": "short"}, "ember", "tsubame")
	var lamp := CityLayout.LIGHTHOUSE
	var hall: Vector3 = CityLayout.CABLE[0]
	var flank := hall.x + CityLandmarks.STAIR_IN + CityLandmarks.STAIR_W / 2
	# Name, start and end; the height of the end is the one to reach.
	var ways: Array[Array] = []
	for x: float in [-2.2, 0.0, 2.2]:
		ways.append(["shrine", Vector3(CityLayout.STAIR_X + x, 8.05, -92), Vector3(CityLayout.STAIR_X + x, CityLayout.PLATEAU_Y, -102.5)])
		ways.append(["lighthouse", lamp + Vector3(x * 0.8, 0, -13), lamp + Vector3(x * 0.8, CityLandmarks.LIGHTHOUSE_RISE * 5, -9.2)])
	ways.append(["station", Vector3(flank, 0, hall.z + CityLandmarks.STAIR_FOOT - 1.5), Vector3(flank, CityLandmarks.DECK_Y, hall.z + CityLandmarks.STAIR_TOP + 0.6)])
	for gait: String in ["stroll", "walk", "run"]:
		var walkers: Array[CharacterBody3D] = []
		for way in ways:
			var walker: CharacterBody3D = load("res://src/presentation/explore/player.gd").new()
			city.add_child(walker)
			var ahead: Vector3 = way[2] - way[1]
			walker.place(Transform3D(Basis(Vector3.UP, atan2(-ahead.x, -ahead.z)), way[1]))
			walkers.append(walker)
		Input.action_press("move_forward", 0.45 if gait == "stroll" else 1.0) # barely past the dead zone, 0.26 m a second on a stair: slow feet stop at less
		if gait == "run":
			Input.action_press("run")
		var there := {}
		for tick in 60 * 80:
			await physics_frame
			for i in ways.size():
				var goal: Vector3 = ways[i][2]
				if absf(walkers[i].global_position.z - goal.z) < 0.25 and absf(walkers[i].global_position.y - goal.y) < 0.15:
					there[i] = true
			if there.size() == ways.size():
				break
		Input.action_release("move_forward")
		Input.action_release("run")
		for i in ways.size():
			if not there.has(i):
				_fail("%s stair stops a %s at %s" % [ways[i][0], gait, walkers[i].global_position])
			walkers[i].queue_free()
		print("climb %s: %d of %d" % [gait, there.size(), ways.size()])


## Third-person arm at every point: 8 headings, 5 pitches up to both player limits. The drawn meshes are the
## truth here, on their own layer, so a gap in the game's collision shows up as a failure.
func _camera_arm(space: PhysicsDirectSpaceState3D, city: CityBuilder, ids: Array[String]) -> void:
	var truth := StaticBody3D.new()
	truth.collision_layer = 8
	truth.collision_mask = 0
	for n in city.get_children():
		var id := String(n.name)
		if n is MeshInstance3D and (id.begins_with("Chunk_") or id.begins_with("Arena") or id.begins_with("Ground_")):
			var node := CollisionShape3D.new()
			node.shape = (n as MeshInstance3D).mesh.create_trimesh_shape()
			(node.shape as ConcavePolygonShape3D).backface_collision = true
			truth.add_child(node)
	city.add_child(truth)
	await physics_frame
	await physics_frame
	var ball := SphereShape3D.new()
	ball.radius = 0.2
	var tip := SphereShape3D.new()
	tip.radius = 0.06
	var bad := 0
	var low := 0
	var shortest := 9.0
	for id in ids:
		var pivot := city.point(id).origin + Vector3.UP * 1.55
		for i in 8:
			for pitch: float in [-1.1, -0.6, -0.22, 0.1, 0.35]:
				var back := Basis.from_euler(Vector3(pitch, city.point(id).basis.get_euler().y + TAU * i / 8, 0)).z
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = ball
				q.collision_mask = 1
				q.margin = 0.25
				q.transform.origin = pivot
				q.motion = back * 4.6
				var length := space.cast_motion(q)[0] * 4.6
				var eye := pivot + back * length
				shortest = minf(shortest, length)
				var inside := PhysicsShapeQueryParameters3D.new()
				inside.shape = tip
				inside.collision_mask = 8
				inside.transform.origin = eye
				var hidden := not space.intersect_ray(PhysicsRayQueryParameters3D.create(pivot, eye, 8)).is_empty()
				if hidden or not space.intersect_shape(inside, 1).is_empty():
					# Below step height the arm rests on kerbs and slabs that must stay walkable.
					if eye.y < city.point(id).origin.y + 0.35:
						low += 1
						continue
					bad += 1
					_fail("camera %s at %s heading %d pitch %.2f arm %.1f" % ["behind a wall" if hidden else "inside a mesh", id, i, pitch, length])
	truth.queue_free()
	var faces := 0
	for n in city.body.get_children():
		if n is CollisionShape3D and n.shape is ConcavePolygonShape3D:
			faces += (n.shape as ConcavePolygonShape3D).get_faces().size() / 3
	print("drawn_collision_triangles=%d" % faces)
	print("camera_arm casts=%d bad=%d ankle_height_grazes=%d shortest=%.2f" % [ids.size() * 40, bad, low, shortest])


func _ground(space: PhysicsDirectSpaceState3D, id: String, p: Vector3) -> void:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.DOWN * 2.0, 1))
	if hit.is_empty() or absf(hit.position.y - p.y) > 0.3:
		_fail("no ground at %s (%s)" % [id, hit.get("position", "none")])


## Cylinder query lifted just above slopes.
func _blocked(space: PhysicsDirectSpaceState3D, p: Vector3, radius: float, lift: float) -> bool:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 1.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	q.transform.origin = p + Vector3.UP * (lift + 0.5)
	return not space.intersect_shape(q, 1).is_empty()


## Walks a 1 m grid from spawn with step-height limits; every point must be reached.
func _flood(space: PhysicsDirectSpaceState3D, city: CityBuilder, ids: Array[String]) -> void:
	var s := city.point("spawn").origin
	var open: Array[Vector3] = [Vector3(roundf(s.x), s.y, roundf(s.z))]
	var seen := {Vector2i(roundi(s.x), roundi(s.z)): true}
	var escaped := false
	while not open.is_empty():
		var p: Vector3 = open.pop_back()
		for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			var q := p + d
			var key := Vector2i(roundi(q.x), roundi(q.z))
			if seen.has(key):
				continue
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 1.0, q + Vector3.DOWN * 1.5, 1))
			if hit.is_empty() or absf(hit.position.y - p.y) > 0.75 or _blocked(space, hit.position, 0.3, 0.6):
				continue
			var side := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, hit.position + Vector3.UP * 1.2, 1))
			if side:
				continue
			seen[key] = true
			open.append(hit.position)
			escaped = escaped or absf(q.x) > 125 or q.z > 129 or q.z < -128 or hit.position.y < -0.5
	for id in ids:
		var p := city.point(id).origin
		if not seen.has(Vector2i(roundi(p.x), roundi(p.z))):
			_fail("unreachable " + id)
	if escaped:
		_fail("a walker can leave the map")
	print("walkable_m2=%d" % seen.size())
