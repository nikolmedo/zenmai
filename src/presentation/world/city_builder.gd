class_name CityBuilder
extends Node3D
## Builds Shiokaze, an original seaside canal town, entirely from code.
## Lighting belongs to the caller (Toon.add_daylight); pass its Environment to apply_sky().

const CHUNK := 40.0

var water := CityMesh.new()
var body: StaticBody3D
var seats: Array[Dictionary] = [] ## {at: Transform3D, pose: String}
var meetings: Array[Vector3] = [] ## open ground where a group can stand
var fitted: Array[Vector3] = [] ## where something is made fast to a prop: a line on a bollard or a cleat, cloths on a lamp
var rings: Array[Vector3] = [] ## centres of the duel rings, the plaza one first
var rolling := false ## set before `build`: the service bots are left out, for Sweeper to send round their `sweepers`
var sweepers: Array[Transform3D] = [] ## where each of them is at home
var _layout := CityLayout.new()
var _props: CityProps
var _room: PhysicsShapeQueryParameters3D
var _chunks := {}
var _mirror: WaterMirror
var _built := false
## How high the town stands over its ground, for what flies over it. Surveyed on the side when `surveyed` is
## set before `build`; `skyline.ready` tells when it can be asked.
var skyline := CitySkyline.new()
var surveyed := false
var _survey := -1


func build() -> void:
	if _built:
		return
	_built = true
	body = StaticBody3D.new()
	body.name = "Solids"
	body.collision_layer = 1
	body.collision_mask = 0

	CityGround.new(_layout).build(self)
	var paving := _chunks
	_chunks = {}
	CityBuildings.doors.clear()
	CityBuildings.stalls.clear()
	CityBuildings.escapes.clear()
	CityWalls.reset()
	var houses := CityBuildings.new()
	houses.lots = _layout.lots
	var shops := CityShops.new(houses)
	for lot in _layout.lots:
		var c := lot.center()
		if CityLayout.is_shop(lot.kind):
			shops.build(at(c.x, c.y), lot)
		else:
			houses.build(at(c.x, c.y), lot)
	var dials := CityMesh.new()
	CityLandmarks.lighthouse(at(CityLayout.LIGHTHOUSE.x, CityLayout.LIGHTHOUSE.z), dials)
	var teal := CityMesh.new()
	var coral := CityMesh.new()
	CityLandmarks.stadium(at(CityLayout.STADIUM.x, CityLayout.STADIUM.z), teal, coral)
	CityLandmarks.shrine(at(20, -110))
	for c in CityLayout.RINGS:
		CityLandmarks.duel_ring(at(c.x, c.y), houses.holo, houses.light, c)
		rings.append(Vector3(c.x, 0.05, c.y))
	var viaduct := CityMesh.new()
	CityRail.build(self, _layout, viaduct)
	var line := CityMesh.new()
	CityLandmarks.cable_line(line)
	for b in _layout.bridges:
		CityLandmarks.bridge(at(CityLayout.canal_x(b.z), b.z), b)
	var props := CityProps.new()
	_props = props
	props.rolling = rolling
	sweepers = props.sweepers
	CityDressing.new(_layout, props, self).dress()
	var slopes := CityMesh.new()
	_outskirts(slopes, props)
	# What stands proud of the fronts is read off the finished chunks on the side, while their meshes are made.
	var walls := CityCollision.new(_layout, self)
	var fronts := WorkerThreadPool.add_task(walls.measure_fronts.bind(_chunks.values()))

	var matte := CityMaterials.building_groups()
	var floor_paint := CityMaterials.ground_groups()
	for key: Vector2i in _chunks:
		_add_mesh("Chunk_%d_%d" % [key.x, key.y], _chunks[key], matte, false)
		_add_caster(key, _chunks[key])
	for key: Vector2i in paving:
		_add_mesh("Ground_%d_%d" % [key.x, key.y], paving[key], floor_paint, false)
	for group: Dictionary in [_chunks, paving]:
		for key: Vector2i in group:
			var k: CityMesh = group[key]
			if k.fine_mesh:
				var trim := _add_mesh("Fine_%d_%d" % [key.x, key.y], k.fine_mesh, floor_paint if is_same(group, paving) else matte, false)
				trim.visibility_range_end = 58.0
			if k.shadow:
				var node := _add_mesh("Shade_%d_%d" % [key.x, key.y], k.shadow, CityMaterials.shade(), false)
				node.visibility_range_end = 80.0
	_add_mesh("CableLine", line, matte, true)
	_add_mesh("Viaduct", viaduct, matte, false)
	_add_mesh("Holograms", houses.holo, CityMaterials.barrier(), false)
	_add_mesh("HoloSymbols", houses.light, matte, false)
	var uptown := CityMesh.new()
	CityGround.new(_layout).uptown(uptown)
	_add_mesh("Uptown", uptown, CityMaterials.far_surface(), false)
	_add_mesh("Dials", dials, Toon.material(Color("fff3d4"), {"glow": 0.5, "rim": 0.0}), false)
	_add_mesh("ArenaTeal", teal, Toon.material(Color("2fc4c4"), {"glow": 0.45, "rim": 0.0}), false)
	_add_mesh("ArenaCoral", coral, Toon.material(Color("ff7a5c"), {"glow": 0.4, "rim": 0.0}), false)
	_add_mesh("Outskirts", slopes, matte, false)
	var land := CityMesh.new()
	CityGround.new(_layout).terrain(land)
	_add_mesh("Terrain", land, CityMaterials.far_surface(), false)
	var far := CityMesh.new()
	CityGround.new(_layout).backdrop(far)
	_add_mesh("Backdrop", far, CityMaterials.backdrop(), false)
	var sea := ShaderMaterial.new()
	sea.shader = preload("res://src/presentation/world/water.gdshader")
	sea.set_shader_parameter("grain", CityMaterials.grain())
	sea.set_shader_parameter("sun_dir", CityMaterials.sun_dir())
	_add_mesh("Water", water, sea, false)
	props.flush(self, body)
	var trains := RailTrains.new()
	_mirror = WaterMirror.new(sea)
	for node in get_children():
		var id := String(node.name).get_slice("_", 0)
		if id in ["Chunk", "Ground", "Viaduct", "Uptown", "Outskirts", "Terrain", "Backdrop"] or id in ["tree", "tall", "blossom", "boat"]:
			_mirror.show_node(node)
		elif id in ["Dials", "ArenaTeal", "ArenaCoral"]:
			_mirror.show_node(node, true)
	for node in trains.get_children():
		_mirror.show_flat(node)
	var solid: Array[CityMesh] = [teal, coral]
	solid.append_array(_chunks.values())
	WorkerThreadPool.wait_for_task_completion(fronts)
	walls.build(solid)
	if surveyed:
		var stands := props.stands()
		# All that is drawn standing over the ground: houses, what is raised of the paving, the trim of both,
		# the stadium and the slopes at the edge of town. Not what is only light: holograms are flown through.
		var drawn: Array = _chunks.values() + paving.values() + [teal, coral, dials, slopes]
		for k: CityMesh in _chunks.values() + paving.values():
			if k.fine_mesh:
				drawn.append(k.fine_mesh)
		_survey = WorkerThreadPool.add_task(skyline.survey.bind(_layout, drawn, viaduct, stands))
	add_child(body)
	add_child(GondolaLine.new())
	add_child(trains)
	add_child(_mirror)
	add_child(Atmosphere.for_city(CityMaterials.sun_dir()))
	_add_occluders()
	_chunks.clear()


## Dressing of the outer slopes that can be seen from close by: one mesh in the house paint, so it carries ink.
func _outskirts(k: CityMesh, props: CityProps) -> void:
	for b in CityGround.outskirts():
		var near := minf(_gap(b.at, Rect2(-116, -70, 232, 146)), _gap(b.at, Rect2(6, -127, 28, 51)))
		if near < 48.0:
			_block_foot(k, b)
	_east_hill(k, props)


static func _gap(p: Vector2, r: Rect2) -> float:
	return p.distance_to(p.clamp(r.position, r.end))


## Height of the hills as they are drawn: wide facets, each cut from its south-west to its north-east corner.
static func _slope(p: Vector2) -> float:
	var side := CityGround.LAND_STEP
	if CityGround.FINE_LAND.has_point(p):
		return CityLayout.hill_y(p) - 0.06
	var o := Vector2(-280, -250) + ((p - Vector2(-280, -250)) / side).floor() * side
	var u := (p - o) / side
	var sw := CityGround.land_y(o + Vector2(0, side))
	var ne := CityGround.land_y(o + Vector2(side, 0))
	if u.x + u.y > 1.0:
		var se := CityGround.land_y(o + Vector2(side, side))
		return se + (sw - se) * (1.0 - u.x) + (ne - se) * (1.0 - u.y) - 0.06
	var nw := CityGround.land_y(o)
	return nw + (ne - nw) * u.x + (sw - nw) * u.y - 0.06


## Retaining wall under a block of flats, and quoins and a cornice that draw its edges.
func _block_foot(k: CityMesh, b: Dictionary) -> void:
	var s: Vector3 = b.size
	var floor_y := CityLayout.hill_y(b.at)
	var t := Transform3D(Basis(Vector3.UP, b.yaw), Vector3(b.at.x, 0, b.at.y))
	var wide := Vector2(s.x + 2.0, s.z + 2.0)
	var low := floor_y
	var high := floor_y
	for x: float in [-0.5, 0.0, 0.5]:
		for z: float in [-0.5, 0.0, 0.5]:
			var c := t * Vector3(x * wide.x, 0, z * wide.y)
			var y := _slope(Vector2(c.x, c.z))
			low = minf(low, y)
			high = maxf(high, y)
	# On a steep slope the wall stops half way up and the block goes into the hill behind it.
	var top := minf(high, low + 4.5) + 0.35
	var stone := Color("a79c90")
	k.kind = CityMesh.STONE
	k.box(t, 0, low - 0.6, 0, wide.x, top - low + 0.6, wide.y, stone)
	k.kind = CityMesh.PAINT
	k.box(t, 0, top, 0, wide.x + 0.3, 0.22, wide.y + 0.3, CityMesh.shade(stone, 0.3))
	for x: float in [-0.4, 0.0, 0.4]:
		for z: float in [-1.0, 1.0]:
			k.box(t, x * wide.x, low - 0.6, z * wide.y * 0.5, 0.7, top - low + 0.6, 0.35, CityMesh.shade(stone, -0.15))
	var tint: Color = [Color("d8cfbf"), Color("b98a72"), Color("c3cbd0"), Color("cbb897"), Color("a7746a"), Color("b5bfae")][b.tint]
	var roof := floor_y + s.y
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.box(t, x * (s.x * 0.5 - 0.2), top, z * (s.z * 0.5 - 0.2), 0.56, roof - top, 0.56, CityMesh.shade(tint, -0.12))
	k.box(t, 0, roof - 0.4, 0, s.x + 0.7, 0.4, s.z + 0.7, CityMesh.shade(tint, 0.25))
	k.box(t, 0, roof + 0.9, 0, s.x + 0.55, 0.14, s.z + 0.55, CityMesh.shade(tint, -0.4))


## The hill over the end of the quay: dry-stone terraces, a stair path up to a wind-key pavilion, and boulders
## against the sea at its foot.
func _east_hill(k: CityMesh, props: CityProps) -> void:
	var stone := Color("b3a797")
	var blocks := CityGround.far_grounds()
	for level: float in [3.0, 6.5, 10.5, 15.0, 20.0, 25.0]:
		# Along the slope that faces the town first, then round the corner along the one that faces the sea.
		var line: Array[Vector2] = []
		for i in 19:
			var p := Vector2(126, i * 4.0)
			while p.x < 214.0 and _slope(p) < level:
				p.x += 0.5
			line.append(p)
		while line[-1].x < 214.0:
			var p := Vector2(line[-1].x + 4.0, 74)
			while _slope(p) > level:
				p.y += 0.5
			line.append(p)
		for i in line.size() - 1:
			var mid := (line[i] + line[i + 1]) * 0.5
			var free := _path_gap(mid) > 3.0 and not CityRail.covers(mid, 3.0) and maxf(line[i].x, line[i + 1].x) < 216.0
			# Gaps keep the rows from reading as rings.
			if not free or (i + int(level)) % 6 == 0 or line[i].distance_to(line[i + 1]) > 12.0 or blocks.any(func(g: Dictionary) -> bool: return g.at.distance_to(mid) < 12.0):
				continue
			var from := Vector3(line[i].x, level, line[i].y)
			var to := Vector3(line[i + 1].x, level, line[i + 1].y)
			k.kind = CityMesh.STONE
			k.strut(from - Vector3(0, 0.1, 0), to - Vector3(0, 0.1, 0), 0.6, 1.7, stone)
			k.kind = CityMesh.PAINT
			k.strut(from + Vector3(0, 0.8, 0), to + Vector3(0, 0.8, 0), 0.8, 0.18, CityMesh.shade(stone, 0.3))
	for i in PATH.size() - 1:
		var steps := int(PATH[i].distance_to(PATH[i + 1]) / 1.6)
		for n in steps:
			var p := PATH[i].lerp(PATH[i + 1], (n + 0.5) / steps)
			var dir := (PATH[i + 1] - PATH[i]).normalized()
			k.box(Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), Vector3(p.x, _slope(p) - 0.5, p.y)), 0, 0, 0, 2.0, 0.75, 1.5, Color("d9cbb0") if n % 2 else Color("cbbca2"))
	var top := PATH[PATH.size() - 1] + Vector2(3.6, 0)
	var t := Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(top.x, _slope(top), top.y))
	k.kind = CityMesh.STONE
	k.cylinder(t.translated(Vector3(0, -2.6, 0)), 3.9, 3.6, 3.2, 8, stone, true)
	k.kind = CityMesh.PAINT
	for i in 6:
		var a := TAU * (i + 0.5) / 6
		k.box(t, cos(a) * 2.6, 0.6, sin(a) * 2.6, 0.3, 3.0, 0.3, Color("c2503f"))
	k.cylinder(t.translated(Vector3(0, 3.5, 0)), 3.7, 0.4, 1.7, 6, Color("2f8086"), true)
	k.under(t.translated(Vector3(0, 3.5, 0)), 3.7, Color("2f8086"), 6)
	k.wind_key(t.translated(Vector3(0, 5.1, 0)), 2.6, Color("d9a854"))
	# Boulders from the town's sea wall round to the far side.
	var rng := RandomNumberGenerator.new()
	rng.seed = CityLayout.SEED + 77
	for i in 80:
		var x := 125.0 + (i / 2) * 2.3 + rng.randf_range(-0.6, 0.6)
		var z := 74.0
		while z < 104.0 and _slope(Vector2(x, z)) > -0.9:
			z += 0.5
		z += -1.4 if i % 2 else 0.6
		var size := rng.randf_range(1.3, 2.7)
		var turn := Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0, TAU), rng.randf_range(-0.4, 0.4)))
		k.beam(Transform3D(turn, Vector3(x, _slope(Vector2(x, z)) + 0.25, z)), Vector3(size, size * 0.75, size * 0.85), CityMesh.shade(Color("8f8a88"), rng.randf_range(-0.15, 0.2)))
	for i in 22:
		var p := Vector2(rng.randf_range(131, 178), rng.randf_range(30, 82))
		var kind := "bush" if i % 3 else "hill_%d" % (i / 3 % 3)
		var size := rng.randf_range(1.2, 1.9)
		var at := Vector3(p.x, _slope(p) - (0.05 if i % 3 else 2.3 * size), p.y)
		if at.y > -4.5 and _slope(p) > 0.4 and _path_gap(p) > 5.0 and p.distance_to(top) > 9.0 and not blocks.any(func(g: Dictionary) -> bool: return g.at.distance_to(p) < 14.0) and not CityRail.covers(p, 4.0) and not props.crowds(kind, at, i, size):
			props.put(kind, at, i, size)


## Way up the east hill, bend by bend.
const PATH: Array[Vector2] = [Vector2(127, 72), Vector2(140, 66), Vector2(150, 76), Vector2(160, 66), Vector2(168, 74), Vector2(177, 65)]


static func _path_gap(p: Vector2) -> float:
	var best := INF
	for i in PATH.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, PATH[i], PATH[i + 1]).distance_to(p))
	return best


func _enter_tree() -> void:
	get_viewport().use_occlusion_culling = true


## Building cores hide whatever stands behind them; this pays for the street density.
func _add_occluders() -> void:
	for lot in _layout.lots:
		if lot.kind == "ramen":
			continue # Open counter: the box would hide what stands under its roof.
		var h := CityBuildings.GROUND_H + (lot.floors - 1) * CityBuildings.FLOOR_H - 0.2
		var node := OccluderInstance3D.new()
		var core := BoxOccluder3D.new()
		# Where a front stands open, the core begins behind the room: whoever keeps shop in there is seen.
		var open: float = CityLayout.OPEN_DEPTH.get(lot.kind, 0.0)
		var middle := lot.center() - lot.facing * open * 0.5
		core.size = Vector3(lot.width - 0.4, h, lot.depth - 0.4 - open)
		node.occluder = core
		node.transform = Transform3D(lot.transform().basis, Vector3(middle.x, h / 2, middle.y))
		add_child(node)


func _add_caster(key: Vector2i, k: CityMesh) -> void:
	if k.is_empty():
		return
	var node := MeshInstance3D.new()
	node.name = "Caster_%d_%d" % [key.x, key.y]
	node.mesh = k.caster()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(node)


## Lets go of the survey's thread once the skyline is ready.
func close_survey() -> void:
	if _survey >= 0:
		WorkerThreadPool.wait_for_task_completion(_survey)
		_survey = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		close_survey()


## Buffer of the chunk that owns a ground position.
func at(x: float, z: float) -> CityMesh:
	var key := Vector2i(floori(x / CHUNK), floori(z / CHUNK))
	if not _chunks.has(key):
		_chunks[key] = CityMesh.new()
	return _chunks[key]


func solid_box(center: Vector3, size: Vector3, basis := Basis()) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = Transform3D(basis, center)
	body.add_child(node)


## A solid with those corners, for what no box fits.
func solid_hull(corners: PackedVector3Array) -> void:
	var shape := ConvexPolygonShape3D.new()
	shape.points = corners
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)


## True when a round body of that girth would touch a prop at `at`, felt or not.
func touches(at: Vector3, girth: float) -> bool:
	return _props.touches(at, girth)


## True when somebody that wide can stand at `at`: on firm ground and clear of every prop, wall, rail and counter.
## Colliders alone cannot tell, since many props have none; the props know where each of them stands. The one that
## stands at `but` is passed over.
func clear(at: Vector3, girth := 0.3, but := Vector3.INF) -> bool:
	if _props.touches(at, girth, 1.2, but):
		return false
	var flat := Vector2(at.x, at.z)
	# The floor that is felt runs on under the canal: between its rails there is only water, but for the bridges.
	if at.y < 0.5 and at.z > CityLayout.CANAL_START and at.z < CityLayout.QUAY_Z and not _layout.on_bridge(flat) \
			and absf(CityLayout.canal_distance(flat)) < CityLayout.CANAL_HALF + 0.3 + girth:
		return false
	var space := get_world_3d().direct_space_state
	if _room == null:
		_room = PhysicsShapeQueryParameters3D.new()
		_room.shape = CylinderShape3D.new()
		_room.shape.height = 0.9
		_room.collision_mask = 1
	_room.shape.radius = girth + 0.08 # sills, plinths and steps stand a hand proud of the wall that is felt
	_room.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.8)
	if not space.intersect_shape(_room, 1).is_empty():
		return false
	return not space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 0.5, 1)).is_empty()


## True when the level floor of the town lies open at `p`: outside every plot, off the duel rings, and with
## nothing taller than a kerb within a step of it, or within `reach` when that is less. A `calm` place has two
## steps clear and is, besides, off the roads, off the ways people stroll and away from where somebody stands
## or sits. Needs the skyline.
func open_ground(p: Vector2, reach: float, calm := false) -> bool:
	if not CityLayout.TOWN.grow(-2.0).has_point(p) or p.y > CityLayout.QUAY_Z - 1.5 or _layout.on_bridge(p):
		return false
	if _layout.in_lot(p, reach):
		return false
	if skyline.top_near(p, minf(reach, 1.8 if calm else 1.0)) > 0.45:
		return false
	for ring in CityLayout.RINGS:
		if ring.distance_to(p) < CityLayout.RING_FLOOR.x + 1.5 + reach:
			return false
	if calm:
		if CityLayout.in_road(p, 1.2):
			return false
		if _layout.near_walk(p, reach - 0.4):
			return false
		if _layout.near_point(p, 3.0):
			return false
		for spot in meetings:
			if Vector2(spot.x, spot.z).distance_to(p) < reach + 2.0:
				return false
		for seat in seats:
			if Vector2(seat.at.origin.x, seat.at.origin.z).distance_to(p) < reach + 1.2:
				return false
	return true


## True when the service bot that is at home at `home` may roll over `at`: level floor, clear for that girth, off the
## roads and the duel rings with whoever watches them, and away from doors, from where people stroll and from where
## somebody stands or sits.
func sweepable(at: Vector3, girth: float, home: Vector3) -> bool:
	var p := Vector2(at.x, at.z)
	if _layout.on_bridge(p) or CityLayout.in_road(p, 0.62) or _layout.near_point(p, 2.2) or _layout.near_walk(p, 0.98):
		return false
	for ring in CityLayout.RINGS:
		if ring.distance_to(p) < 12.3:
			return false
	for spot in meetings:
		if Vector2(spot.x, spot.z).distance_to(p) < 2.0:
			return false
	for seat in seats:
		if Vector2(seat.at.origin.x, seat.at.origin.z).distance_to(p) < 1.5:
			return false
	for door in CityBuildings.doors:
		if Vector2(door.x, door.y).distance_to(p) < 1.6:
			return false
	return clear(at, girth, home)


## True where somebody who stays would stand in the way of the strollers.
func on_walk(at: Vector3) -> bool:
	return absf(at.y) < 1.0 and _layout.near_walk(Vector2(at.x, at.z), 0.95)


## How far over the floor the ground is drawn under `at`: nothing for whoever is off the floor, on a deck or a stair.
## Whoever is not `still` strides over the kerb stones.
func lift(at: Vector3, still := true) -> float:
	# A deck leaves the street from under the paving of the bank: the feet stay on whichever is on top. Walkers cross
	# in straight steps between the points of their walk, a little under the crown and a little over the toes.
	var flat := Vector2(at.x, at.z)
	if _layout.on_bridge(flat):
		var ground := maxf(_layout.ground_y(flat) + 0.02, _layout.lift(flat, still))
		if at.y > ground - 0.2 and at.y < ground + 0.1:
			return ground - at.y
	if absf(at.y) < 0.03:
		return _layout.lift(Vector2(at.x, at.z), still)
	if absf(at.y - CityLayout.PLATEAU_Y) < 0.03:
		if CityLayout.SHRINE_WAY.has_point(Vector2(at.x, at.z)):
			return CityLayout.SHRINE_WAY_Y
		if absf(at.z - CityLayout.STAIR_Z1) < 0.2 and absf(at.x - CityLayout.STAIR_X) < 14.0: # the kerb at the head of the stair
			return 0.03
	return 0.0


## Shop and landmark points look away from their door; -Z is the facing side.
func point(id: String) -> Transform3D:
	return global_transform_or_local() * _layout.place(id)


func has_point(id: String) -> bool:
	return _layout.points.has(id) or CityLayout.POSTS.has(id)


func point_ids() -> Array[String]:
	var out: Array[String] = []
	out.assign(_layout.points.keys())
	return out


## Closed loops: after the last vertex walkers return to the first one.
## The shop fronts there are to look at from the pavement, as [middle of the front, the way it faces, half its width].
func shop_fronts() -> Array:
	var out: Array = []
	for lot in _layout.lots:
		if lot.kind == "store" or (CityLayout.is_shop(lot.kind) and lot.kind != "ramen"):
			out.append([Vector3(lot.front.x, 0.0, lot.front.y), Vector3(lot.facing.x, 0.0, lot.facing.y), lot.width * 0.5])
	return out


func routes() -> Array[PackedVector3Array]:
	return _layout.walks


## Invisible walls people cannot cross, as pairs of points (x, z).
var limits: Array = []


func map_shapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append({"kind": "park", "rect": CityLayout.PARK})
	out.append({"kind": "park", "rect": CityLayout.PROMONTORY})
	out.append({"kind": "park", "rect": Rect2(6, -127, 28, 51)})
	for r in CityLayout.ROADS:
		out.append({"kind": "road", "rect": r})
	for r: Rect2 in [CityLayout.QUAY, CityLayout.PLAZA, CityLayout.FORECOURT, CityLayout.LANE]:
		out.append({"kind": "road", "rect": r})
	for r in CityLayout.ARCADES:
		out.append({"kind": "road", "rect": r})
	var z := CityLayout.CANAL_START
	while z < CityLayout.QUAY_Z:
		var half := CityLayout.CANAL_HALF / CityLayout.canal_normal(z + 2).x
		out.append({"kind": "water", "rect": Rect2(CityLayout.canal_x(z + 2) - half, z, half * 2, minf(4.0, CityLayout.QUAY_Z - z))})
		z += 4.0
	out.append({"kind": "water", "rect": Rect2(-130, 92, 214, 38)})
	out.append({"kind": "water", "rect": Rect2(118, 92, 12, 38)})
	for r in CityLayout.PIERS:
		out.append({"kind": "road", "rect": r})
	for b in _layout.bridges:
		out.append({"kind": "road", "rect": Rect2(b.mid - b.half, b.z - b.width / 2, b.half * 2, b.width)})
	for lot in _layout.lots:
		var c := lot.corners()
		var box := Rect2(c[0], Vector2.ZERO)
		for p in c:
			box = box.expand(p)
		out.append({"kind": "building", "rect": box})
	var s := CityLayout.STADIUM
	var r := CityLayout.STADIUM_R
	out.append({"kind": "building", "rect": Rect2(s.x - r, s.z - r, r * 2, r * 2)})
	out.append({"kind": "building", "rect": Rect2(CityLayout.LIGHTHOUSE.x - 10, CityLayout.LIGHTHOUSE.z - 10, 20, 20)})
	out.append({"kind": "building", "rect": Rect2(84.4, 60.4, 15.2, 11.2)})
	return out


## Replaces a flat background with the HDRI atmospheric sky, sky radiance IBL, and synced distance haze.
static func apply_sky(env: Environment, sun_dir := Toon.DEFAULT_SUN_DIR) -> void:
	var sdir := sun_dir.normalized()
	CityMaterials.set_sun(sdir)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/presentation/world/sky/sky.gdshader")
	mat.set_shader_parameter("clouds", preload("res://src/presentation/world/sky/clouds.png"))
	mat.set_shader_parameter("sun_dir", sdir)
	var sky := Sky.new()
	sky.sky_material = mat
	# The clouds move, so this is painted again in every frame: 128 costs 2 ms more and looks the same.
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.62
	env.ambient_light_color = Color("4b6ca8")
	env.ambient_light_energy = 0.28
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = Color("96cce4")
	env.fog_light_energy = 0.88
	env.fog_density = 0.00016
	env.fog_sky_affect = 0.0


func global_transform_or_local() -> Transform3D:
	return global_transform if is_inside_tree() else transform


## `paint` is one material or groups such as those of CityMaterials.building_groups().
func _add_mesh(id: String, k: CityMesh, paint: Variant, shadows: bool) -> MeshInstance3D:
	if k.is_empty():
		return null
	var node := MeshInstance3D.new()
	node.name = id
	node.mesh = k.to_split_mesh(paint) if paint is Array else k.to_mesh(paint)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
