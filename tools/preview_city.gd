extends SceneTree
## Builds the city, checks its contract, and saves one PNG per viewpoint.
## Extra args after "--": names of the views to render (all by default).

const REQUIRED: Array[String] = ["spawn", "taller", "bazar", "boutique", "clinica", "plaza", "estadio", "muelle", "santuario", "faro", "teleferico", "ramen"]
const VIEWS := {
	"canal": [Vector3(-1.4, 2.2, 49), Vector3(3.5, 2.4, 20)],
	"canal_north": [Vector3(3.8, 2.4, 2), Vector3(-16, 3.0, -40)],
	"plaza": [Vector3(26.5, 3.4, 51), Vector3(42, 3.6, 28)],
	"spawn": [Vector3(20.5, 2.6, 29), Vector3(60, 10, 72)],
	"shops": [Vector3(31, 2.2, 38), Vector3(29.5, 4.0, 26)],
	"east_shops": [Vector3(45, 2.4, 43), Vector3(58, 3.6, 42)],
	"harbour": [Vector3(-22, 7, 112), Vector3(60, 14, 100)],
	"docks": [Vector3(-108, 3, 87), Vector3(-50, 5, 80)],
	"shrine": [Vector3(20, 3.0, -62), Vector3(20, 9, -100)],
	"shrine_top": [Vector3(26, 14.6, -101.5), Vector3(18, 14.6, -114)],
	"stadium": [Vector3(70, 5, 12), Vector3(84, 11.5, -30)],
	"arcade": [Vector3(-55, 2.2, 31.8), Vector3(-20, 3.2, 29.5)],
	"street": [Vector3(-108, 2.4, 3), Vector3(-60, 4, -2)],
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
	_check(city)
	if DisplayServer.get_name() == "headless":
		quit(_fails)
		return
	var camera := Camera3D.new()
	camera.fov = 62
	camera.far = 1400
	world.add_child(camera)
	camera.make_current()
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var only := OS.get_cmdline_user_args()
	for id: String in VIEWS:
		if only.size() > 0 and not only.has(id):
			continue
		camera.look_at_from_position(VIEWS[id][0], VIEWS[id][1])
		for i in 8:
			await process_frame
		var t := Time.get_ticks_usec()
		for i in 20:
			await process_frame
		var frame := (Time.get_ticks_usec() - t) / 20000.0
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://artifacts/city_%s.png" % id)
		print("%s draws=%d prims=%dk frame=%.1fms gpu=%.1fms" % [id, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, frame, RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())])
	quit(_fails)


func _fail(message: String) -> void:
	_fails += 1
	if _fails < 25:
		print("FAIL ", message)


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
	_flood(space, city, ids)
	print("checked points=%d routes=%d shapes=%d solids=%d fails=%d" % [ids.size(), walks.size(), city.map_shapes().size(), city.body.get_child_count(), _fails])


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
