class_name BattleArena
extends Node3D
## Stages built with the town's own kit, so a duel looks like it happens there.
## Fighters stand near the origin along Z; +Z and -Z stay free of barriers for the cameras.

const CYAN := Color("5fe0e6")
const CORAL := Color("ff7a5c")
const INK := Color("2f2730")
const CREAM := Color("f3ead8")
const BRASS := Color("d9a854")
const VERMILION := Color("e2543b")
const STEEL := Color("dfe3e8")
const CONCRETE := Color("c3beb6")
const BLUE := Color("3f8fd0") ## the player's half of a court
const RED := Color("e0654c") ## the rival's half
## Metres from the middle of a stand side to each of its two stairways.
const AISLE := 4.9
const TEXT_SCALE := 0.0042 ## metres per font pixel on the score screen
const BAR := 2.08 ## length of a full bar on it
## Top of the duel ring in the kit; the ring sinks this much so fighters stand on it at y = 0.
const RING_TOP := 0.078

static var _props: CityProps ## prop meshes are slow to build and never change

var _movers: Array[Callable] = [] ## called with the scene clock
var _clock := 0.0
var _board := {} ## texts and bars of the stadium's score screen
var _rng := RandomNumberGenerator.new()
var _houses := CityBuildings.new()
var _body := StaticBody3D.new() ## props bring colliders; a duel has no use for them


static func kind_for(rival_id: String) -> String:
	if rival_id.begins_with("cup_"):
		return "stadium"
	return {"silents_pier": "dock", "collector": "dock", "silents_shrine": "shrine", "lighthouse": "lighthouse", "aya": "lighthouse"}.get(rival_id, "plaza")


func build(kind: String) -> void:
	_rng.seed = 1111
	if _props == null:
		_props = CityProps.new()
	Toon.add_daylight(self)
	for child in get_children():
		if child is WorldEnvironment:
			CityBuilder.apply_sky(child.environment)
		elif child is DirectionalLight3D:
			child.directional_shadow_max_distance = 48.0
	match kind:
		"stadium": _stadium()
		"dock": _dock()
		"shrine": _shrine()
		"lighthouse": _lighthouse()
		_: _plaza()
	_props.flush(self, _body)
	for window in CityShops.windows: # Seen from the ring, the plain figures are enough.
		window.hang(self, false)
	CityShops.windows.clear()
	for id: String in _props.kinds:
		_props.kinds[id].cells.clear()
	_add(_houses.holo, CityMaterials.barrier())
	_body.free()


func tick(delta: float) -> void:
	_clock += delta
	for mover in _movers:
		mover.call(_clock)


# --- Helpers ---

func _add(k: CityMesh, material: Material = null, shadows := false) -> Node3D:
	var holder := Node3D.new()
	add_child(holder)
	if material == null:
		material = CityMaterials.surface()
	for part: Array in [[k, material, shadows], [k.fine_mesh, material, false], [k.shadow, CityMaterials.shade(), false]]:
		if part[0] == null or part[0].is_empty():
			continue
		var node := MeshInstance3D.new()
		node.mesh = part[0].to_mesh(part[1])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if part[2] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(node)
	return holder


static func _at(x: float, y: float, z: float, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))


static func _around(angle: float, radius: float, y := 0.0) -> Vector3:
	return Vector3(sin(angle) * radius, y, -cos(angle) * radius)


static func _floor(k: CityMesh, area: Rect2, y: float, skin: int, col: Color) -> void:
	k.kind = skin
	var a := area.position
	var b := area.end
	k.quad(Vector3(a.x, y, b.y), Vector3(b.x, y, b.y), Vector3(b.x, y, a.y), Vector3(a.x, y, a.y), col)
	k.kind = CityMesh.PAINT


## The plaza's holographic ring.
func _ring() -> void:
	var k := CityMesh.new()
	var veil := CityMesh.new()
	CityLandmarks.duel_ring(k, veil)
	var offset := Vector3(-CityLayout.RING.x, -RING_TOP, -CityLayout.RING.y)
	k.add(_ring_mark(), Transform3D(Basis(), -offset))
	_add(k).position = offset
	_add(veil, CityMaterials.barrier()).position = offset


## A duel's own centre over the town's ring: slate disc, team arcs and the crest.
func _ring_mark() -> CityMesh:
	var k := CityMesh.new()
	k.kind = CityMesh.PAVE
	_arc(k, Vector3(0, 0.002, 0), 0.0, 1.56, 0.0, TAU, 32, Color("69707c"))
	k.kind = CityMesh.PAINT
	_arc(k, Vector3(0, 0.004, 0), 1.56, 1.74, 0.0, TAU, 40, CREAM)
	for s: float in [-1.0, 1.0]:
		var facing := PI if s > 0.0 else 0.0
		_arc(k, Vector3(0, 0.004, 0), 2.64, 2.8, facing - 0.85, facing + 0.85, 12, (BLUE if s > 0.0 else RED).lerp(INK, 0.3))
		k.box(Transform3D.IDENTITY, s * 2.5, -0.006, 0, 1.6, 0.012, 0.1, CREAM)
	_crest(k, 0.006, 1.2, BRASS.lerp(Color("69707c"), 0.25))
	return k


func _building(k: CityMesh, kind: String, x: float, z: float, facing: Vector2, width: float, depth: float, floors: int) -> void:
	var lot := CityLayout.Lot.new()
	lot.front = Vector2(x, z)
	lot.facing = facing
	lot.width = width
	lot.depth = depth
	lot.floors = floors
	lot.kind = kind
	lot.id = absi(int(x * 7.0 + z * 13.0)) # seeds colours and details
	if kind in ["workshop", "bazaar", "boutique", "clinic", "ramen"]:
		CityShops.new(_houses).build(k, lot)
	else:
		_houses.build(k, lot)


## Hazy towers between two angles (0 is -Z, growing clockwise seen from above).
func _skyline(from: float, to: float, count: int, near := 115.0, far := 200.0, base := -4.0) -> void:
	var k := CityMesh.new()
	var tints: Array[Color] = [Color("bcc4c6"), Color("cdc6ba"), Color("a3b2ba"), Color("c2bab0")]
	for i in count:
		var a := lerpf(from, to, (i + _rng.randf_range(0.15, 0.85)) / count)
		var t := Transform3D(Basis(Vector3.UP, -roundf(a / 0.4) * 0.4), _around(a, _rng.randf_range(near, far), base))
		var h := _rng.randf_range(24.0, 52.0)
		var w := _rng.randf_range(9.0, 15.0)
		var c := tints[i % 4].lerp(CityMaterials.HAZE, 0.42)
		k.walls(t, 0, 0, 0, w, h, w * 0.8, c, c, CityMesh.TOWER)
		k.kind = CityMesh.PAINT
		k.box(t, 0, h, 0, w + 0.5, 1.0, w * 0.8 + 0.5, c)
		k.box(t, w * 0.1, h + 1.0, 0, w * 0.45, 3.0, w * 0.4, CityMesh.shade(c, -0.1))
		if i % 3 == 0:
			k.walls(t, w * 0.62, 0, 0, w * 0.5, h * 0.66, w * 0.7, c, c, CityMesh.TOWER)
			k.kind = CityMesh.PAINT
			k.box(t, w * 0.62, h * 0.66, 0, w * 0.5, 0.8, w * 0.7, c)
		if i % 4 == 1:
			k.box(t, 0, h + 4.0, 0, 0.4, 8, 0.4, Color("8c9296"))
	_add(k, CityMaterials.far_surface())


## Two layers of ridges that melt into the horizon.
func _ridges(base: float, land := 1.0) -> void:
	var k := CityMesh.new()
	for layer in 2:
		var far := 330.0 - layer * 50.0
		var tone: Color = [Color("8fc4e2"), Color("7fb8cf")][layer]
		for i in 72:
			var h: Array[float] = []
			for a: float in [TAU * i / 72, TAU * (i + 1) / 72]:
				h.append(base + (34.0 - layer * 12.0) * land * maxf(0.12, 0.55 + 0.28 * sin(a * 6.0 + layer * 2.1) + 0.16 * sin(a * 15.0 + layer)))
			var p := _around(TAU * i / 72, far)
			var q := _around(TAU * (i + 1) / 72, far)
			k.quad2(p + Vector3.UP * (base - 8.0), q + Vector3.UP * (base - 8.0), q + Vector3.UP * h[1], p + Vector3.UP * h[0], CityMaterials.HAZE, tone)
	_add(k, CityMaterials.backdrop())


func _sea(area: Rect2, y: float) -> void:
	var k := CityMesh.new()
	var a := area.position
	var b := area.end
	var p: Array[Vector3] = [Vector3(a.x, y, b.y), Vector3(b.x, y, b.y), Vector3(b.x, y, a.y), Vector3(a.x, y, a.y)]
	k.foam_quad(p, [0.0, 0.0, 0.0, 0.0])
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/presentation/world/water.gdshader")
	mat.set_shader_parameter("grain", CityMaterials.grain())
	_add(k, mat)


func _wire(k: CityMesh, a: Vector3, b: Vector3, sag: float, pendants := 0) -> void:
	var last := a
	for i in range(1, 9):
		var p := a.lerp(b, i / 8.0) + Vector3.DOWN * sin(i / 8.0 * PI) * sag
		k.strut(last, p, 0.04, 0.04, INK)
		last = p
	for i in pendants:
		var u := (i + 0.5) / pendants
		_props.put("pendant", a.lerp(b, u) + Vector3.DOWN * (sin(u * PI) * sag + 0.6))


## People who stopped to watch, just outside the barriers.
func _onlookers(angles: Array[float], radius := 9.9) -> void:
	var seats: Array[Transform3D] = []
	var shaded: Array[Transform3D] = [] ## every fourth one wears a hat
	for a in angles:
		var at := _around(a, radius + _rng.randf_range(-0.2, 0.6), -RING_TOP)
		(shaded if (seats.size() + shaded.size()) % 4 == 2 else seats).append(Transform3D(Basis(Vector3.UP, atan2(-at.x, -at.z) + _rng.randf_range(-0.2, 0.2)).scaled(Vector3.ONE * _rng.randf_range(1.05, 1.28)), at))
		_props.put("contact", at + Vector3.UP * 0.045, 0.0, 0.42)
	_audience(BattleCrowd.STANDING, seats, 0.0)
	_audience(BattleCrowd.SUNHAT, shaded, 0.0)


# --- Audience ---

const BENCH := 0.26 ## height of the benches of the stands


func _audience(kind: int, spots: Array[Transform3D], air: float) -> void:
	if not spots.is_empty():
		add_child(BattleCrowd.make(kind, spots, _rng, air))


## Fills the stands: more than half sit, the rest are up in clusters, some with a hat, a scarf or a flag.
func _spectators() -> void:
	var spots := {}
	for kind in BattleCrowd.KINDS:
		spots[kind] = [] as Array[Transform3D]
	for row in 5:
		var r := 10.25 + row * 1.3
		var count := int(r * 1.1 / 0.66)
		for side in 6:
			var turn := Basis(Vector3.UP, -TAU * side / 6.0)
			for i in count:
				var x := (i - (count - 1) * 0.5) * 0.66 + _rng.randf_range(-0.08, 0.08)
				if _rng.randf() < 0.07 or absf(absf(x) - AISLE) < 0.7:
					continue
				var up := _rng.randf() < 0.4 + 0.3 * sin(x * 1.3 + row * 2.1 + side * 1.7)
				var pick := _rng.randf()
				var kind := BattleCrowd.SEATED if pick < 0.68 else BattleCrowd.SEATED_CAP
				if up:
					kind = BattleCrowd.STANDING if pick < 0.5 else BattleCrowd.SUNHAT if pick < 0.66 else BattleCrowd.SCARF if pick < 0.83 else BattleCrowd.FLAG
				var spot := Vector3(x, 1.05 + row * 0.75 - (0.0 if up else BattleCrowd.SINK), -r + 0.12 if up else -r - 0.2)
				var facing := turn * Basis(Vector3.UP, _rng.randf_range(-0.22, 0.22))
				spots[kind].append(Transform3D(facing.scaled(Vector3.ONE * _rng.randf_range(0.93, 1.1)), turn * spot))
	for kind: int in spots:
		_audience(kind, spots[kind], 0.16)


## Benches of the stands, broken by the stairways.
func _benches(k: CityMesh) -> void:
	for row in 5:
		var r := 10.25 + row * 1.3
		var wood := Color("b98a5a").lerp(Color("66708a"), 0.12 + row * 0.1)
		for side in 6:
			var turn := Transform3D(Basis(Vector3.UP, -TAU * side / 6.0), Vector3(0, 1.05 + row * 0.75, 0))
			var end := r * 0.55 + 0.15
			for span: Vector2 in [Vector2(-AISLE + 0.52, AISLE - 0.52), Vector2(AISLE + 0.52, end), Vector2(-end, -AISLE - 0.52)]:
				if span.y - span.x > 0.4:
					k.box(turn, (span.x + span.y) * 0.5, BENCH - 0.07, -r - 0.28, span.y - span.x, 0.07, 0.36, wood)
					k.box(turn, (span.x + span.y) * 0.5, 0, -r - 0.3, span.y - span.x, BENCH - 0.07, 0.1, wood.darkened(0.5))


# --- Plaza ---

func _plaza() -> void:
	_ring()
	var k := CityMesh.new()
	_floor(k, Rect2(-60, -60, 120, 120), -RING_TOP, CityMesh.PAVE, Color("c3b3a2"))
	var south := Vector2(0, 1)
	_building(k, "store", -18.6, -17.5, south, 8.0, 8.0, 4)
	_building(k, "bazaar", -9.2, -17.5, south, 10.0, 8.0, 2)
	_building(k, "store", 0.2, -17.5, south, 7.6, 8.0, 3)
	_building(k, "ramen", 9.0, -17.0, south, 8.0, 7.0, 1)
	_building(k, "store", 18.4, -17.5, south, 9.0, 8.0, 5)
	for row: Array in [[-1.0, [["house", -8.5, 8.0, 3], ["store", 0.5, 8.0, 2], ["store", 10.0, 9.0, 4]]], [1.0, [["store", -7.5, 8.6, 3], ["house", 1.8, 8.0, 2], ["store", 11.2, 9.0, 3]]]]:
		for item: Array in row[1]:
			_building(k, item[0], row[0] * 20.5, item[1], Vector2(-row[0], 0), item[2], 8.0, item[3])
	for item: Array in [["store", -16.0, 9.0, 3], ["clinic", -5.0, 11.0, 2], ["store", 5.6, 8.6, 4], ["house", 15.6, 9.0, 3]]:
		_building(k, item[0], item[1], 21.0, Vector2(0, -1), item[2], 8.0, item[3])
	for x: float in [-13.4, 13.8]:
		_props.put("pole", Vector3(x, 0, -15.0))
	for y: float in [7.5, 7.1, 6.6]:
		_wire(k, Vector3(-13.4, y, -15.0), Vector3(13.8, y, -15.0), 0.7)
		_wire(k, Vector3(13.8, y, -15.0), Vector3(34, y + 0.5, -14.0), 0.7)
		_wire(k, Vector3(-13.4, y, -15.0), Vector3(-34, y + 0.5, -14.0), 0.7)
	_add(k, null, true)
	_viaduct(-34.0, 9.5)
	_skyline(-1.5, 1.5, 17)
	_skyline(2.2, 4.1, 8)
	for spot: Vector3 in [Vector3(-12.6, 0, -9.4), Vector3(12.8, 0, -8.6), Vector3(-13.6, 0, 9.6), Vector3(13.4, 0, 10.4)]:
		_props.tree("tree_%d" % (_rng.randi() % 3), spot, _rng.randf() * TAU, 0.95)
	_props.tree("blossom", Vector3(-14.6, 0, 0.8), 0.4, 0.9)
	for item: Array in [["hedge_box", -5.0, -13.0, 0.0], ["hedge_box", 4.4, -13.0, 0.0], ["bench", -1.6, -12.6, PI], ["lamp", -7.4, -11.6, 0.0], ["lamp", 8.0, -11.4, 0.0], ["vending", 4.6, -16.6, 0.0],
			["planter", 14.0, -3.4, 0.0], ["planter", 14.0, 3.6, 0.0], ["hedge_box", -13.8, -4.4, PI / 2], ["bike", -4.6, -16.0, 0.4], ["charger", 12.4, -13.0, 0.0], ["bins", 15.6, 6.0, PI / 2],
			["hedge_box", 5.2, 13.6, 0.0], ["hedge_box", -5.4, 13.6, 0.0], ["lamp", 8.4, 12.4, 0.0], ["lamp", -8.6, 12.4, 0.0], ["bench", 0.0, 13.4, 0.0], ["kiosk", -15.4, 14.6, 2.4]]:
		_props.put(item[0], Vector3(item[1], -RING_TOP, item[2]), item[3])
	_onlookers([-1.95, -1.72, -1.2, -1.02, -0.72, 0.62, 0.8, 1.18, 1.36, 1.9, 2.2, -2.3])


## Elevated line with a train that comes by now and then.
func _viaduct(z: float, y: float) -> void:
	var k := CityMesh.new()
	var grey := Color("bdb8b0")
	for i in 9:
		var x := -80.0 + i * 20.0
		k.kind = CityMesh.STONE
		k.box(Transform3D.IDENTITY, x, 0, z, 1.6, y - 1.0, 1.6, grey)
		k.kind = CityMesh.PAINT
		k.box(Transform3D.IDENTITY, x, y - 1.6, z, 2.2, 0.9, 4.4, CityMesh.shade(grey, -0.12))
	k.box(Transform3D.IDENTITY, 0, y - 0.8, z, 190, 0.9, 3.6, grey)
	k.box(Transform3D.IDENTITY, 0, y + 0.1, z + 1.7, 190, 0.5, 0.2, STEEL)
	k.kind = CityMesh.NEON
	k.box(Transform3D.IDENTITY, 0, y - 0.35, z + 1.83, 190, 0.08, 0.04, CYAN)
	_add(k)
	var train := Node3D.new()
	add_child(train)
	for i in 4:
		var car := MeshInstance3D.new()
		car.mesh = CityRail.car(i in [0, 3]).to_mesh(CityMaterials.surface())
		car.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		car.position.x = i * 10.6
		car.rotation.y = PI / 2 if i == 0 else -PI / 2
		train.add_child(car)
	_movers.append(func(clock: float) -> void: train.position = Vector3(96.0 - fmod(clock * 15.0 + 78.0, 260.0), y + 0.2, z))


# --- Dock ---

func _dock() -> void:
	_ring()
	var k := CityMesh.new()
	_floor(k, Rect2(-70, -12.5, 140, 80), -RING_TOP, CityMesh.SLAB, Color("bdb7ae"))
	k.kind = CityMesh.STONE
	k.box(Transform3D.IDENTITY, 0, -3.0, -12.8, 140, 3.05, 0.8, Color("c9c5bd"))
	k.kind = CityMesh.PAINT
	# Timber jetty and the freight that Perpetua keeps out of sight.
	for i in 22:
		k.kind = CityMesh.WOOD
		k.box(Transform3D.IDENTITY, -9.5, -0.32, -14.0 - i * 0.62, 4.2, 0.16, 0.58, Color("a9825c") if i % 2 else Color("9a7552"))
		k.kind = CityMesh.PAINT
	for i in 5:
		for s: float in [-1.0, 1.0]:
			k.cylinder(_at(-9.5 + s * 2.2, -3, -14.4 - i * 3.0), 0.17, 0.15, 3.7, 8, Color("6d4c39"))
	for item: Array in [[12.4, 0.0, -9.6, 0.12, Color("6f97a6")], [12.0, 2.5, -9.4, -0.05, Color("d8d4cb")], [15.8, 0.0, -4.0, 1.5, Color("b9654e")], [-13.8, 0.0, -9.0, -0.2, Color("d8d4cb")], [-16.8, 0.0, -3.4, 1.62, Color("6f97a6")], [16.4, 0.0, 5.2, 1.6, Color("d8d4cb")]]:
		_container(k, _at(item[0], item[1] - RING_TOP, item[2], item[3]), item[4])
	CityLandmarks.crane(k, Vector3(21.5, -RING_TOP, -7.4), 0.5, Color("c9614c"))
	CityLandmarks.crane(k, Vector3(-27.0, -RING_TOP, -7.0), -0.35, Color("3f8f98"))
	for i in 5:
		_building(k, "warehouse", -28.0 + i * 14.0, 21.0, Vector2(0, -1), 13.4, 11.0, 1)
	_wire(k, Vector3(-11.0, 4.3, 11.6), Vector3(11.0, 4.3, 11.6), 0.8, 7)
	for x: float in [-11.0, 11.0]:
		k.cylinder(_at(x, -RING_TOP, 11.6), 0.12, 0.09, 4.5, 8, Color("5c6370"))
	_add(k, null, true)
	var tower := CityMesh.new()
	var dials := CityMesh.new()
	CityLandmarks.lighthouse(tower, dials)
	var shift := Vector3(33, -1.2, -92) - CityLayout.LIGHTHOUSE
	_add(tower).position = shift
	_add(dials, Toon.material(Color("fff3d4"), {"glow": 0.5, "rim": 0.0})).position = shift
	var bridge := CityMesh.new()
	for i in 12:
		bridge.box(Transform3D.IDENTITY, -190.0 + i * 24.0, -2, -128, 2.4, 11, 2.4, Color("b8b4ac"))
	bridge.box(Transform3D.IDENTITY, -60, 9, -128, 290, 1.4, 4.0, Color("cfcac1"))
	_add(bridge)
	_sea(Rect2(-330, -330, 660, 317.5), -1.5)
	_ridges(-2.0, 0.7)
	_skyline(-1.5, -0.62, 9, 180.0, 250.0)
	_skyline(1.05, 1.5, 4, 170.0, 240.0)
	_skyline(1.8, 4.5, 12)
	for item: Array in [[Vector3(-3.0, -1.5, -20), 1.75], [Vector3(6.5, -1.5, -27), 1.3], [Vector3(-22, -1.5, -26), 1.9], [Vector3(20, -1.5, -40), 1.45], [Vector3(-34, -1.5, -52), 1.6]]:
		_props.put("boat", item[0], item[1])
	for x: float in [-5.6, -1.6, 2.4, 6.4]:
		_props.put("bollard", Vector3(x, 0, -11.9))
	for item: Array in [["crate", -11.4, -5.6, 0.2], ["crate", -12.5, -5.2, 0.7], ["barrel", 11.0, -6.2, 0.0], ["barrel", 11.6, -5.4, 0.0], ["crate", 13.0, 8.6, 0.3], ["lamp", 9.2, -11.4, 0.0], ["lamp", -12.0, 12.6, 0.0], ["crate", -13.4, 7.4, 0.5], ["barrel", -12.4, 8.4, 0.0]]:
		_props.put(item[0], Vector3(item[1], -RING_TOP, item[2]), item[3])
	_onlookers([-1.05, 0.95, 1.12])


## Freight box marked with the open ring of Perpetua.
func _container(k: CityMesh, t: Transform3D, col: Color) -> void:
	k.box(t, 0, 0, 0, 5.6, 2.5, 2.3, col)
	for s: float in [-1.0, 1.0]:
		for i in 13:
			k.box(t, -2.55 + i * 0.425, 0.2, s * 1.16, 0.13, 2.1, 0.05, CityMesh.shade(col, -0.12))
		k.box(t, 0, 0.55, s * 1.2, 1.7, 1.5, 0.05, CREAM)
		for i in 14:
			var a := TAU * i / 16.0 + 0.6
			var b := a + TAU / 16.0
			k.strut(t * Vector3(cos(a) * 0.5, 1.3 + sin(a) * 0.5, s * 1.24), t * Vector3(cos(b) * 0.5, 1.3 + sin(b) * 0.5, s * 1.24), 0.14, 0.05, Color("3fa376"), t.basis.z)
	for x: float in [-2.75, 2.75]:
		k.box(t, x, 0, 0, 0.16, 2.56, 2.42, CityMesh.shade(col, -0.25))


# --- Shrine ---

func _shrine() -> void:
	_ring()
	var k := CityMesh.new()
	for ix in range(-7, 8):
		for iz in range(-7, 8):
			var c := CityMesh.shade(Color("bfb9ab"), -0.09 if (ix + iz) % 2 else 0.04)
			k.box(Transform3D.IDENTITY, ix * 2.0, -RING_TOP - 0.3, iz * 2.0, 1.97, 0.3, 1.97, c)
	_hall(k, _at(0, -RING_TOP, -17.5, PI))
	CityLandmarks._gate(k, Vector3(0, -RING_TOP, 15.8), 4.6, 6.4)
	for x: float in [-13.4, 13.4]:
		CityLandmarks._gate(k, Vector3(x, -RING_TOP, -13.4), 2.0, 4.2)
	k.kind = CityMesh.GRASS
	# Hillside around the court, rising towards the back.
	for i in 40:
		for ring in 5:
			var p: Array[Vector3] = []
			for c: Vector2i in [Vector2i(i, ring), Vector2i(i, ring + 1), Vector2i(i + 1, ring + 1), Vector2i(i + 1, ring)]:
				var a := TAU * c.x / 40.0
				var r: float = [15.2, 21.0, 30.0, 46.0, 74.0, 120.0][c.y]
				var lift: float = [-0.12, 0.5, 3.2, 7.5, 12.5, 14.0][c.y]
				p.append(_around(a, r * (1.0 + 0.05 * sin(a * 5.0)), lift * (0.55 + 0.45 * cos(a)) * (0.85 + 0.25 * sin(a * 3.0 + 1.0)) - 0.02))
			k.quad(p[3], p[2], p[1], p[0], Color("93b377"))
	k.kind = CityMesh.PAINT
	_add(k, null, true)
	for i in 34:
		var a := TAU * i / 34.0 + _rng.randf_range(-0.05, 0.05)
		if absf(sin(a)) < 0.42 and cos(a) < 0.0:
			continue
		var r := _rng.randf_range(20.0, 27.0) if absf(sin(a)) > 0.5 else _rng.randf_range(29.0, 36.0)
		var kinds: Array[String] = ["tree_0", "tree_1", "tall_0", "pine_0", "tree_2", "pine_1", "blossom"]
		_props.tree(kinds[_rng.randi() % 7], _around(a, r, 0.4 + maxf(0.0, cos(a)) * (r - 18.0) * 0.32), _rng.randf() * TAU, _rng.randf_range(1.0, 1.5))
	for item: Array in [["blossom", -11.8, -8.8, 1.1], ["blossom", 12.4, -7.6, 1.0], ["pine_0", -13.4, 6.6, 1.0], ["blossom", 13.0, 9.0, 1.0]]:
		_props.tree(item[0], Vector3(item[1], -RING_TOP, item[2]), item[3], item[3])
	for s: float in [-1.0, 1.0]:
		for z: float in [-10.4, 11.6]:
			_props.put("stone_lamp", Vector3(s * 4.6, -RING_TOP, z))
		_props.put("stone_lamp", Vector3(s * 11.2, -RING_TOP, 1.0))
	for i in 26:
		_props.put("bush", _around(TAU * i / 26.0, _rng.randf_range(15.6, 17.6), 0.0), _rng.randf() * TAU, _rng.randf_range(0.8, 1.3))
	_ridges(4.0)
	_skyline(-1.25, -0.35, 7, 110.0, 170.0, 4.0)
	_skyline(0.45, 1.3, 7, 110.0, 170.0, 4.0)
	_skyline(2.3, 4.0, 9, 95.0, 160.0, -14.0)
	_petals()


## Hall of the winding key: stilted platform, red posts and a deep curved roof.
func _hall(k: CityMesh, t: Transform3D) -> void:
	k.box(t, 0, 0, 4, 13, 0.9, 10, Color("bab6b2"))
	for i in 3:
		k.box(t, 0, 0, -1.2 - i * 0.45, 5.0, 0.9 - (i + 1) * 0.22, 0.5, Color("c6c3c0"))
	k.walls(t, 0, 0.9, 4.6, 9.6, 4.2, 6.6, Color("d9c4a2"), CREAM)
	k.kind = CityMesh.PAINT
	for x: float in [-5.6, -2.6, 2.6, 5.6]:
		k.cylinder(t.translated_local(Vector3(x, 0.9, -0.4)), 0.24, 0.22, 4.4, 8, VERMILION)
		k.box(t, x, 5.0, -0.4, 0.8, 0.35, 0.9, Color("7a4f38"))
	k.box(t, 0, 5.2, -0.4, 12.4, 0.35, 0.4, VERMILION)
	for x: float in [-3.4, 3.4]:
		for i in 8:
			k.box(t, x - 0.95 + i * 0.27, 1.2, 1.22, 0.09, 3.2, 0.08, Color("7a4f38"))
	k.box(t, 0, 0.95, 1.22, 2.8, 3.6, 0.1, Color("3f5a78"))
	k.wind_key(t.translated_local(Vector3(0, 1.4, 1.1)), 2.5, BRASS)
	_houses.hip_roof(k, t.translated_local(Vector3(0, 0, -1.4)), 12.4, 11.0, 5.5, 3.6, 1.6, Color("3f7f86"))
	k.box(t, 0, 9.3, 4.1, 3.6, 0.5, 0.7, BRASS)
	for s: float in [-1.0, 1.0]:
		k.beam(t * Transform3D(Basis(Vector3.BACK, s * 0.9), Vector3(s * 1.9, 9.9, 4.1)), Vector3(1.8, 0.24, 0.3), BRASS)


## Blossom petals drifting over the court.
func _petals() -> void:
	const COUNT := 46
	var petal := CityMesh.new()
	petal.quad(Vector3(-0.05, -0.03, 0), Vector3(0.05, -0.03, 0), Vector3(0.05, 0.03, 0), Vector3(-0.05, 0.03, 0), Color.WHITE)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color("f7c3d2")
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = petal.to_mesh(mat)
	multi.instance_count = COUNT
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-14, 0, -14), Vector3(28, 8, 28))
	add_child(node)
	var seeds := PackedVector3Array()
	for i in COUNT:
		seeds.append(Vector3(_rng.randf_range(-13, 13), _rng.randf() * 7.0, _rng.randf_range(-13, 13)))
	_movers.append(func(clock: float) -> void:
		for i in COUNT:
			var p := seeds[i]
			p.y = fposmod(p.y - clock * 0.55, 7.0)
			p.x = wrapf(p.x + clock * 0.5 + sin(clock * 1.3 + i) * 0.4, -13.0, 13.0)
			multi.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(clock * 2.0 + i, clock * 1.4 + i * 2.0, 0)), p)))


# --- Lighthouse ---

func _lighthouse() -> void:
	_ring()
	const SIDES := 16
	const RADIUS := 12.4
	var k := CityMesh.new()
	k.kind = CityMesh.WOOD
	for i in 22:
		var x := -13.0 + i * 1.2
		var half := sqrt(maxf(0.0, 13.4 * 13.4 - x * x))
		k.quad(Vector3(x, -RING_TOP, half), Vector3(x + 1.17, -RING_TOP, half), Vector3(x + 1.17, -RING_TOP, -half), Vector3(x, -RING_TOP, -half), CityMesh.shade(Color("a88a6c"), [-0.06, 0.02, -0.02, 0.05][i % 4]))
	k.kind = CityMesh.PAINT
	# Wall staves with tall windows over the bay between them.
	var wide := 2.0 * RADIUS * tan(PI / SIDES)
	for i in SIDES:
		var a := TAU * i / SIDES
		var t := Transform3D(Basis(Vector3.UP, -a), _around(a, RADIUS, -RING_TOP))
		k.kind = CityMesh.PANEL
		var wall := Color("c9c2b4") if i % 2 else Color("d3ccbd")
		if i % 2 and i != 0:
			k.box(t, 0, 0, 0, wide, 1.5, 0.5, wall)
			k.box(t, 0, 7.0, 0, wide, 7.0, 0.5, wall)
			k.kind = CityMesh.PAINT
			k.box(t, 0, 1.5, 0.1, wide, 0.18, 0.9, BRASS)
			for x: float in [-wide * 0.47, 0.0, wide * 0.47]:
				k.box(t, x, 1.6, 0, 0.16, 5.4, 0.2, Color("3f5a78"))
			for y: float in [4.3, 6.8]:
				k.box(t, 0, y, 0, wide, 0.16, 0.2, Color("3f5a78"))
		else:
			k.box(t, 0, 0, 0, wide + 0.05, 14.0, 0.5, wall)
			k.kind = CityMesh.PAINT
			k.box(t, 0, 0, 0.3, 0.5, 14.0, 0.3, Color("5a6f86"))
			k.box(t, 0, 0, 0.35, 0.9, 0.9, 0.5, INK)
			k.kind = CityMesh.NEON
			k.box(t, 0, 1.4, 0.47, 0.12, 2.4, 0.04, CYAN)
		k.kind = CityMesh.PAINT
		k.box(t, 0, 0, 0.3, wide, 0.45, 0.2, Color("6d4c39"))
		k.box(t, 0, 7.5, 0.35, wide + 0.1, 0.35, 0.5, BRASS)
	# Copper pipes and a drive shaft tie the gears together.
	for s: float in [-1.0, 1.0]:
		k.strut(Vector3(s * 4.6, 0, -11.2), Vector3(s * 4.6, 12, -11.2), 0.22, 0.22, Color("b5764f"))
		k.strut(Vector3(s * 5.0, 0, -11.0), Vector3(s * 5.0, 12, -11.0), 0.14, 0.14, Color("b5764f"))
		k.strut(Vector3(s * 4.6, 9.2, -11.0), Vector3(s * 9.0, 9.2, -8.0), 0.2, 0.2, Color("8a8f98"))
	_add(k)
	_clock_face()
	for item: Array in [[-5.6, 3.7, -9.9, 1.7, 14, 0.35, BRASS], [-4.3, 6.9, -10.4, 1.2, 10, -0.52, Color("b5764f")], [5.8, 3.3, -9.8, 1.5, 12, -0.4, Color("b5764f")],
			[4.6, 6.8, -10.3, 1.7, 15, 0.32, BRASS], [8.6, 8.0, -7.6, 1.6, 13, -0.4, BRASS], [-8.8, 7.8, -7.4, 1.6, 13, 0.4, Color("8a97a8")],
			[-10.6, 8.6, 3.0, 1.9, 16, 0.3, BRASS], [10.8, 8.4, 2.6, 1.8, 15, -0.3, Color("b5764f")], [4.0, 8.6, 10.4, 1.9, 16, 0.3, BRASS], [-4.4, 8.2, 10.4, 1.5, 12, -0.38, Color("8a97a8")]]:
		_gear(Vector3(item[0], item[1], item[2]), item[3], item[4], item[5], item[6])
	_sea(Rect2(-330, -330, 660, 660), -26.0)
	_ridges(-27.0, 0.9)
	_skyline(2.0, 4.4, 16, 90.0, 160.0, -27.0)
	_skyline(-1.6, -0.9, 5, 120.0, 170.0, -27.0)


func _gear(at: Vector3, radius: float, teeth: int, speed: float, color: Color) -> void:
	var k := CityMesh.new()
	k.gear(Transform3D.IDENTITY, radius, teeth, 0.3, color, CityMesh.shade(color, -0.3))
	var node := _add(k, null, true)
	node.position = at
	var yaw := atan2(at.x, at.z)
	_movers.append(func(clock: float) -> void: node.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, clock * speed))


## The Great Clock seen from inside, stopped at 11:11.
func _clock_face() -> void:
	var centre := Vector3(0, 5.3, -11.7)
	var dial := CityMesh.new()
	var k := CityMesh.new()
	for i in 40:
		var a := TAU * i / 40.0
		var b := TAU * (i + 1) / 40.0
		var p := Vector3(cos(a), sin(a), 0)
		var q := Vector3(cos(b), sin(b), 0)
		dial.quad(centre, centre + p * 3.1, centre + q * 3.1, centre, Color.WHITE)
		k.quad(centre + p * 3.05 + Vector3(0, 0, 0.35), centre + p * 3.5 + Vector3(0, 0, 0.35), centre + q * 3.5 + Vector3(0, 0, 0.35), centre + q * 3.05 + Vector3(0, 0, 0.35), BRASS)
		k.quad(centre + p * 3.05, centre + p * 3.05 + Vector3(0, 0, 0.35), centre + q * 3.05 + Vector3(0, 0, 0.35), centre + q * 3.05, CityMesh.shade(BRASS, -0.3))
	_add(dial, Toon.material(Color("fff1cf"), {"glow": 0.3, "rim": 0.0}))
	for i in 12:
		var a := TAU * i / 12.0
		k.box(Transform3D(Basis(Vector3.BACK, -a), centre + Vector3(sin(a), cos(a), 0) * 2.35 + Vector3(0, 0, 0.12)), 0, 0, 0, 0.14, 0.5, 0.06, INK)
	for hand: Array in [[(11.0 + 11.0 / 60.0) / 12.0, 1.5, 0.22], [11.0 / 60.0, 2.3, 0.13]]:
		k.box(Transform3D(Basis(Vector3.BACK, -TAU * hand[0]), centre + Vector3(0, 0, 0.2)), 0, -0.3, 0, hand[2], hand[1] + 0.3, 0.07, INK)
	k.bead(centre + Vector3(0, 0, 0.25), 0.22, VERMILION)
	_add(k)


# --- Stadium ---

## Strip of the hexagon between two apothems and heights; walking outwards or upwards it faces the ring.
func _hex(k: CityMesh, r0: float, y0: float, r1: float, y1: float, panels: int, a: Color, b: Color, gap := 0.0) -> void:
	for i in 6:
		for n in panels:
			var p: Array[Vector3] = []
			for c: Vector3 in [Vector3(n + 1, r0, y0), Vector3(n + 1, r1, y1), Vector3(n, r1, y1), Vector3(n, r0, y0)]:
				var u := lerpf(-1.0, 1.0, c.x / panels) * tan(PI / 6.0) * c.y
				u += gap if c.x == n else -gap
				p.append(Vector3(u, c.z, -c.y).rotated(Vector3.UP, -TAU * i / 6.0))
			k.quad(p[0], p[1], p[2], p[3], a if (i + n) % 2 == 0 else b)


func _stadium() -> void:
	const LOW := -0.35
	var k := CityMesh.new()
	_court(k, LOW)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var post := Transform3D(Basis(Vector3.UP, -a), _around(a, 8.3, LOW))
		k.cylinder(post, 0.42, 0.34, 0.6, 8, INK)
		k.cylinder(post.translated(Vector3(0, 0.6, 0)), 0.2, 0.17, 1.0, 8, STEEL)
		k.kind = CityMesh.NEON
		k.cylinder(post.translated(Vector3(0, 1.6, 0)), 0.21, 0.21, 0.12, 8, CYAN)
		k.kind = CityMesh.PAINT
		if i % 3 == 2:
			continue
		var b := TAU * (i + 1) / 6.0
		var face := Transform3D(Basis(Vector3.UP, -b), _around(b, 7.3, LOW))
		k.box(face, 0, 0, 0, 7.0, 0.34, 0.6, Color("5a5f66"))
		k.kind = CityMesh.NEON
		k.box(face, 0, 0.34, 0, 6.6, 0.05, 0.14, CYAN)
		k.kind = CityMesh.PAINT
		for x: float in [-1.7, 1.7]:
			CityBuildings.holo_panel(k, _houses.holo, face.translated_local(Vector3(x, 1.2, 0)), Vector2(3.3, 1.55), CYAN, (i + int(x > 0.0)) % 4)
	# Wall with light panels, terraces and the upper bowl.
	_hex(k, 9.4, LOW, 9.4, 1.05, 5, Color("d5d2cb"), Color("cdc9c1"))
	_hex(k, 9.4, 1.05, 9.7, 1.05, 1, STEEL, STEEL)
	k.kind = CityMesh.NEON
	_hex(k, 9.385, 0.86, 9.385, 0.92, 1, CYAN, CYAN)
	k.kind = CityMesh.PAINT
	for i in 6:
		for n in 5:
			var t := Transform3D(Basis(Vector3.UP, -TAU * i / 6.0), Vector3.ZERO).translated_local(Vector3((n - 2) * 2.05, LOW + 0.3, -9.36))
			k.box(t, 0, 0, 0, 1.72, 0.72, 0.05, [Color("3a5f7e"), Color("b85a48"), Color("3c8288")][(i + n) % 3])
			_mark(k, t.translated_local(Vector3(0, 0.36, 0.05)), (i * 2 + n) % 4, 0.24, CREAM)
	_stands(k)
	_benches(k)
	# Roof: open crown with a lit lip; sky and skyline show under and over it.
	_hex(k, 19.5, 11.6, 13.4, 10.4, 4, Color("c9ced4"), Color("bcc2c9"))
	_hex(k, 13.4, 10.4, 13.4, 11.3, 2, STEEL, STEEL)
	k.kind = CityMesh.NEON
	_hex(k, 13.38, 10.6, 13.38, 10.78, 1, CYAN, CYAN)
	k.kind = CityMesh.PAINT
	for i in 6:
		for u: float in [-0.94, -0.33, 0.33, 0.94]:
			var turn := Basis(Vector3.UP, -TAU * i / 6.0)
			k.strut(turn * Vector3(u * 9.6, 7.0, -16.9), turn * Vector3(u * 10.4, 11.4, -18.6), 0.3, 0.3, STEEL)
			k.strut(turn * Vector3(u * 9.6, 7.0, -16.9), turn * Vector3(u * 8.0, 10.5, -14.0), 0.2, 0.2, STEEL)
		for x: float in [-4.2, -1.4, 1.4, 4.2]:
			var lamp := Transform3D(Basis(Vector3.UP, -TAU * i / 6.0), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(x, 10.0, -13.5))
			k.box(lamp, 0, 0, 0, 1.5, 0.6, 0.3, INK)
			k.kind = CityMesh.NEON
			k.box(lamp, 0, 0.08, 0.17, 1.3, 0.44, 0.04, Color("fff4d2"))
			k.kind = CityMesh.PAINT
		for s: float in [-1.0, 1.0]:
			_banner(k, Transform3D(Basis(Vector3.UP, -TAU * i / 6.0), Vector3.ZERO).translated_local(Vector3(s * 6.4, 7.3, -15.6)), (i + int(s > 0.0) * 2) % 4)
	_add(k)
	_screen()
	_skyline(0.0, TAU, 24, 120.0, 200.0)
	_spectators()


## A piece of one side of the hexagon: `u` runs -1..1 across the side, `r` is the apothem.
func _plate(k: CityMesh, side: int, u0: float, u1: float, r0: float, r1: float, y: float, col: Color) -> void:
	var p: Array[Vector3] = []
	for c: Vector2 in [Vector2(u1, r0), Vector2(u1, r1), Vector2(u0, r1), Vector2(u0, r0)]:
		p.append(Vector3(c.x * tan(PI / 6.0) * c.y, y, -c.y).rotated(Vector3.UP, -TAU * side / 6.0))
	k.quad(p[0], p[1], p[2], p[3], col)


## Flat arc on the ground; angles as in `_around`.
func _arc(k: CityMesh, centre: Vector3, r0: float, r1: float, from: float, to: float, steps: int, col: Color) -> void:
	for i in steps:
		var a := lerpf(from, to, float(i) / steps)
		var b := lerpf(from, to, float(i + 1) / steps)
		k.quad(centre + _around(b, r0), centre + _around(b, r1), centre + _around(a, r1), centre + _around(a, r0), col)


## Cogwheel and winding key inlaid flat: the mark at the centre of every court.
func _crest(k: CityMesh, y: float, r: float, col: Color) -> void:
	var centre := Vector3(0, y, 0)
	_arc(k, centre, r * 0.78, r * 0.9, 0.0, TAU, 32, col)
	for i in 16:
		var a := TAU * i / 16.0
		_arc(k, centre, r * 0.9, r, a, a + TAU / 32.0, 1, col)
	_mark(k, Transform3D(Basis(Vector3.RIGHT, -PI / 2), centre), 3, r * 0.56, col, 0.008)


## The cup court: panelled rings, one half per duellist and the walkway around it.
func _court(k: CityMesh, low: float) -> void:
	var joint := Color("333b46")
	_hex(k, 0.0, -0.015, 6.5, -0.015, 1, joint, joint)
	_hex(k, 0.02, 0, 1.5, 0, 1, Color("333d4c"), Color("3a4554"))
	_hex(k, 6.3, 0, 6.5, 0, 1, CREAM, CREAM)
	_hex(k, 6.5, 0, 6.5, low, 1, INK, INK)
	for side in 6:
		var team := RED if side == 0 else BLUE
		var own := side % 3 == 0
		# Inner ring: pale tiles with a raised centre plate.
		for n in 3:
			var u := -1.0 + n * 2.0 / 3.0
			var pale := Color("a7aeb8") if (side + n) % 2 else Color("b3b9c1")
			_plate(k, side, u + 0.012, u + 0.655, 1.64, 3.28, 0, pale)
			_plate(k, side, u + 0.11, u + 0.557, 1.94, 2.98, 0.002, CityMesh.shade(pale, 0.05))
		# Middle ring: each duellist's side wears its colour.
		for n in 4:
			var u := -1.0 + n * 0.5
			var paint := Color("9c9fa6") if (side + n) % 2 else Color("a6a9ae")
			if own:
				paint = paint.lerp(team, 0.55)
			_plate(k, side, u + 0.008, u + 0.492, 3.36, 4.96, 0, paint)
		# Apron: dark service plates, every other one a vent grille.
		for n in 4:
			var u := -1.0 + n * 0.5
			_plate(k, side, u + 0.008, u + 0.492, 5.14, 6.28, 0, Color("48515c") if n % 2 else Color("525b66"))
			if n % 3 == 0:
				for slat in 4:
					_plate(k, side, u + 0.1, u + 0.4, 5.34 + slat * 0.22, 5.44 + slat * 0.22, 0.003, joint)
			else:
				for c: Vector2 in [Vector2(0.04, 5.24), Vector2(0.46, 5.24), Vector2(0.04, 6.18), Vector2(0.46, 6.18)]:
					_plate(k, side, u + c.x - 0.008, u + c.x + 0.008, c.y - 0.03, c.y + 0.03, 0.003, STEEL)
		_plate(k, side, -1.0, 1.0, 3.42, 3.5, 0.004, team if own else CREAM)
		_plate(k, side, -1.0, 1.0, 4.82, 4.9, 0.004, team if own else CREAM)
	k.kind = CityMesh.NEON
	_hex(k, 1.55, 0.002, 1.62, 0.002, 1, CYAN, CYAN)
	_hex(k, 5.05, 0.002, 5.12, 0.002, 1, CYAN, CYAN)
	_hex(k, 6.505, -0.14, 6.505, -0.2, 1, CYAN, CYAN)
	k.kind = CityMesh.PAINT
	_crest(k, 0.006, 1.12, BRASS.lerp(joint, 0.3))
	for s: float in [-1.0, 1.0]:
		var team := BLUE if s > 0.0 else RED
		# Halfway line, standing mark and the arrows that point each team inwards.
		k.box(Transform3D.IDENTITY, s * 3.9, -0.004, 0, 4.6, 0.012, 0.1, CREAM)
		var mark := Vector3(0, 0.008, s * 1.75)
		var facing := PI if s > 0.0 else 0.0
		for quarter in 4:
			var from := facing + TAU * quarter / 4.0 + 0.2
			_arc(k, mark, 0.55, 0.66, from, from + TAU / 4.0 - 0.4, 6, team)
		for i in 3:
			var z := s * (3.72 + i * 0.3)
			for wing: float in [-1.0, 1.0]:
				k.strut(Vector3(0, 0.008, z), Vector3(wing * (0.72 - i * 0.14), 0.008, z + s * 0.26), 0.11, 0.008, CREAM)
	# A few scuffs where robots have braced.
	for i in 14:
		var at := _around(_rng.randf() * TAU, _rng.randf_range(1.7, 3.1), 0.004)
		var way := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf_range(-0.5, 0.5) + PI / 2)
		var side := way.cross(Vector3.UP) * 0.025
		var length := _rng.randf_range(0.18, 0.46)
		k.tri(at - side, at + way * length, at + side, Color("7d838c"))
	# Walkway between court and stands: slabs, a drain line and lit hatches.
	k.kind = CityMesh.SLAB
	_hex(k, 6.5, low, 9.4, low, 5, Color("9aa0a7"), Color("939aa1"))
	k.kind = CityMesh.PAINT
	for side in 6:
		_plate(k, side, -1.0, 1.0, 8.62, 8.82, low + 0.004, Color("59626c"))
		for n in 9:
			var u := -0.9 + n * 0.225
			_plate(k, side, u - 0.04, u + 0.04, 8.66, 8.78, low + 0.008, joint)
		for u: float in [-0.55, 0.55]:
			_plate(k, side, u - 0.07, u + 0.07, 7.75, 8.1, low + 0.004, Color("c6cacd"))


## Terraces with nosed risers, two stairways a side, rails and a boarded back wall.
func _stands(k: CityMesh) -> void:
	for row in 5:
		var r := 9.7 + row * 1.3
		var y := 1.05 + row * 0.75
		# The upper rows sit in the roof's shade, painted since the bowl casts none.
		var dusk := Color("66708a")
		var deep: float = [0.0, 0.06, 0.16, 0.34, 0.46][row]
		k.kind = CityMesh.SLAB
		_hex(k, r, y, r + 1.3, y, 6, Color("aaa7a2").lerp(dusk, deep), Color("b1ada7").lerp(dusk, deep))
		k.kind = CityMesh.PAINT
		_hex(k, r + 1.3, y, r + 1.3, y + 0.75, 6, Color("8f939c").lerp(dusk, deep), Color("888c96").lerp(dusk, deep))
		_hex(k, r + 1.29, y + 0.64, r + 1.29, y + 0.75, 1, CREAM.lerp(dusk, deep), CREAM.lerp(dusk, deep))
	for side in 6:
		var turn := Transform3D(Basis(Vector3.UP, -TAU * side / 6.0), Vector3.ZERO)
		for s: float in [-1.0, 1.0]:
			for step in 10:
				var r := 9.7 + step * 0.65
				var top := 1.05 + step * 0.375
				k.box(turn, s * AISLE, top - 0.375, -r - 0.325, 0.95, 0.39, 0.65, Color("767c87").lerp(Color("58627c"), step / 14.0))
				k.box(turn, s * AISLE, top + 0.015, -r - 0.04, 0.97, 0.025, 0.08, BRASS)
		# Front rail on the wall and a second one halfway up.
		for rail: Array in [[9.55, 1.05, 0.52], [13.6, 3.3, 0.45]]:
			var half := tan(PI / 6.0) * float(rail[0])
			var z := -float(rail[0])
			var y: float = rail[1]
			var high: float = rail[2]
			if rail[0] > 10.0 and side % 2 == 0:
				continue
			k.strut(turn * Vector3(-half, y + high, z), turn * Vector3(half, y + high, z), 0.07, 0.07, STEEL)
			for i in 7:
				var x := lerpf(-half, half, i / 6.0)
				k.strut(turn * Vector3(x, y, z), turn * Vector3(x, y + high, z), 0.06, 0.06, Color("8a929c"), turn.basis.z)
		# Boards along the back wall.
		for n in 5:
			var board := turn.translated_local(Vector3((n - 2) * 3.5, 5.75, -16.3))
			var cloth: Color = [Color("2f4a68"), Color("8a4438"), Color("2f6468")][(side + n) % 3]
			k.box(board, 0, -0.55, 0, 3.2, 1.1, 0.08, INK)
			k.box(board, 0, -0.47, 0.03, 3.04, 0.94, 0.08, cloth)
			_mark(k, board.translated_local(Vector3(-0.9, 0, 0.09)), (side + n * 3) % 4, 0.3, CREAM)
			for line in 2:
				k.box(board, 0.45, 0.08 - line * 0.34, 0.08, 1.5 - line * 0.5, 0.15, 0.02, CREAM if line == 0 else BRASS)


## Our four emblems: gear, wave, spring and winding key. Drawn flat, facing +Z.
func _mark(k: CityMesh, t: Transform3D, which: int, size: float, col: Color, relief := 0.04) -> void:
	var lines: Array[PackedVector2Array] = []
	match which:
		0:
			var ring := PackedVector2Array()
			for i in 13:
				ring.append(Vector2.from_angle(TAU * i / 12.0) * 0.62)
			lines.append(ring)
			for i in 6:
				var way := Vector2.from_angle(TAU * i / 6.0)
				lines.append(PackedVector2Array([way * 0.62, way]))
		1:
			for y: float in [-0.45, 0.25]:
				lines.append(PackedVector2Array([Vector2(-1, y), Vector2(-0.5, y + 0.45), Vector2(0, y), Vector2(0.5, y + 0.45), Vector2(1, y)]))
		2:
			lines.append(PackedVector2Array([Vector2(-0.55, -0.9), Vector2(0.55, -0.55), Vector2(-0.55, -0.2), Vector2(0.55, 0.15), Vector2(-0.55, 0.5), Vector2(0.55, 0.85)]))
		3:
			lines.append(PackedVector2Array([Vector2(0, -0.95), Vector2(0, 0.1)]))
			for s: float in [-1.0, 1.0]:
				lines.append(PackedVector2Array([Vector2(0, 0.1), Vector2(s * 0.45, 0.05), Vector2(s * 0.85, 0.4), Vector2(s * 0.45, 0.8), Vector2(0, 0.4)]))
	for line in lines:
		for i in line.size() - 1:
			k.strut(t * Vector3(line[i].x * size, line[i].y * size, 0), t * Vector3(line[i + 1].x * size, line[i + 1].y * size, 0), size * 0.2, relief, col, t.basis.z)


func _banner(k: CityMesh, t: Transform3D, which: int) -> void:
	var cloth: Color = [Color("3b6f97"), Color("c65f49"), Color("3c8d92"), Color("d09a45")][which]
	k.box(t, 0, 0.05, 0, 2.5, 0.12, 0.12, INK)
	k.box(t, 0, -2.6, 0, 2.2, 2.6, 0.05, cloth)
	k.box(t, 0, -2.6, 0.02, 2.2, 0.26, 0.05, CREAM)
	k.tri(t * Vector3(-1.1, -2.6, 0.02), t * Vector3(0, -3.2, 0.02), t * Vector3(1.1, -2.6, 0.02), cloth)
	_mark(k, t.translated_local(Vector3(0, -1.2, 0.05)), which, 0.72, CREAM)


## Hangs over the rival's half of the ring. The orders camera stands far back and holds it whole; every closer
## shot passes under it. On the stands, no height kept it clear of both. Moving it means checking those cameras.
func _screen() -> void:
	var holder := Node3D.new()
	holder.position = Vector3(0, 3.7, -2.8)
	add_child(holder)
	var k := CityMesh.new()
	k.box(Transform3D.IDENTITY, 0, -0.55, -0.12, 4.7, 1.1, 0.2, INK)
	k.box(Transform3D.IDENTITY, 0, -0.5, -0.01, 4.6, 1.0, 0.04, Color("17283c"))
	for s: float in [-1.0, 1.0]:
		k.strut(Vector3(s * 1.7, 0.5, -0.12), Vector3(s * 3.2, 7.0, -0.12), 0.05, 0.05, STEEL)
	k.kind = CityMesh.NEON
	for y: float in [-0.51, 0.48]:
		k.box(Transform3D.IDENTITY, 0, y, 0.02, 4.6, 0.03, 0.03, CYAN)
	for s: float in [-1.0, 1.0]:
		k.box(Transform3D.IDENTITY, s * 2.285, -0.5, 0.02, 0.03, 1.0, 0.03, CYAN)
	k.kind = CityMesh.PAINT
	_mark(k, _at(0, 0.23, 0.03), 0, 0.17, BRASS)
	_add(k).reparent(holder, false)
	for item: Array in [["left", Vector3(-2.15, 0.25, 0.05), 76, Color("8fe3ff")], ["right", Vector3(2.15, 0.25, 0.05), 76, Color("ffa389")], ["middle", Vector3(0, -0.31, 0.05), 58, Color("fff3cf")]]:
		var text := Label3D.new()
		text.font = UiTheme.heading_font()
		text.font_size = item[2]
		text.pixel_size = TEXT_SCALE
		text.modulate = item[3]
		text.outline_size = 0
		text.position = item[1]
		text.shaded = false
		text.horizontal_alignment = {"left": HORIZONTAL_ALIGNMENT_LEFT, "right": HORIZONTAL_ALIGNMENT_RIGHT, "middle": HORIZONTAL_ALIGNMENT_CENTER}[item[0]]
		holder.add_child(text)
		_board[item[0]] = text
	for team in 2:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(BAR, 0.16, 0.03)
		bar.mesh = box
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar.material_override = Toon.material([Color("35b6e8"), Color("ff6b4a")][team], {"glow": 0.5, "rim": 0.0})
		bar.set_meta("pivot", Vector3(-2.15 if team == 0 else 2.15, -0.04, 0.05))
		holder.add_child(bar)
		_board[team] = bar


func set_score(names: Array, ratios: Array, message: String) -> void:
	if _board.is_empty():
		return
	_board.left.text = names[0]
	_board.right.text = names[1]
	_board.middle.text = message
	for side: String in ["left", "right"]: # a long name shrinks before it reaches the emblem
		var text: Label3D = _board[side]
		var wide := text.font.get_string_size(text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, text.font_size).x
		text.pixel_size = minf(TEXT_SCALE, 1.85 / maxf(wide, 1.0))
	for team in 2:
		var bar: MeshInstance3D = _board[team]
		var k := maxf(ratios[team], 0.01)
		bar.scale.x = k
		bar.position = bar.get_meta("pivot") + Vector3((0.5 if team == 0 else -0.5) * BAR * k, 0, 0)
