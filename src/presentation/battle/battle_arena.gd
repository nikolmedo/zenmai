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

## Light of each place at its own hour. `sun` is pitch and yaw in degrees: it rakes across the ring, since a sun behind
## the camera flattens the robots and hides their shadows. Its colour stays near white, because it multiplies the team
## colours, and the hour shows in `shade`, the ambient colour. `air` is the haze that settles past the barriers, at most
## `veil` thick, and `dusk` multiplies the ground far from the ring.
const HOURS := {
	"plaza": {"sun": Vector2(-36, 64), "light": Color("ffe8c8"), "power": 1.14, "shade": Color("90a5da"), "fill": 0.60, "air": Color("bfdcea"), "veil": 0.55, "dusk": Color(0.60, 0.66, 0.84)},
	"dock": {"sun": Vector2(-30, -60), "light": Color("fff0da"), "power": 1.12, "shade": Color("86a8dc"), "fill": 0.62, "air": Color("b9dff0"), "veil": 0.60, "dusk": Color(0.56, 0.66, 0.84)},
	"shrine": {"sun": Vector2(-38, 58), "light": Color("ffe9c4"), "power": 1.14, "shade": Color("8fabc8"), "fill": 0.60, "air": Color("c2dfe2"), "veil": 0.58, "dusk": Color(0.60, 0.70, 0.76)},
	"lighthouse": {"sun": Vector2(-27, -66), "light": Color("ffe2b8"), "power": 1.12, "shade": Color("8c9bd2"), "fill": 0.58, "air": Color("b6d8ee"), "veil": 0.60, "dusk": Color(0.58, 0.60, 0.82)},
	"stadium": {"sun": Vector2(-50, 62), "light": Color("fff1da"), "power": 1.10, "shade": Color("8ea2d4"), "fill": 0.62, "air": Color("b9d9ec"), "veil": 0.55, "dusk": Color(0.62, 0.68, 0.86)},
}

static var _props: CityProps ## prop meshes are slow to build and never change

var _movers: Array[Callable] = [] ## called with the scene clock
var _clock := 0.0
var _board := {} ## texts and bars of the stadium's score screen
var _rng := RandomNumberGenerator.new()
var _scars := RandomNumberGenerator.new() ## wear and far roofs, apart so that they never move a tree or a spectator
var _houses := CityBuildings.new()
var _hour := {}
var _sunward := Vector3.BACK ## level direction towards the sun
var _base := CityMesh.new() ## the ring and the ground round it
var _far := CityMesh.new() ## unlit silhouettes: ridges, the town's roofs and landmarks
var _towers := CityMesh.new()
var _body := StaticBody3D.new() ## props bring colliders; a duel has no use for them


static func kind_for(rival_id: String) -> String:
	if rival_id.begins_with("cup_"):
		return "stadium"
	return {"silents_pier": "dock", "collector": "dock", "last_shift": "dock", "silents_shrine": "shrine",
		"seiran_true": "shrine", "kagami_true": "stadium", "lighthouse": "lighthouse", "aya": "lighthouse"}.get(rival_id, "plaza")


func build(kind: String) -> void:
	_rng.seed = 1111
	_scars.seed = 1111
	if _props == null:
		_props = CityProps.new()
	_daylight(HOURS.get(kind, HOURS.plaza))
	match kind:
		"stadium": _stadium()
		"dock": _dock()
		"shrine": _shrine()
		"lighthouse": _lighthouse()
		_: _plaza()
	if kind != "stadium":
		_add(_base, CityMaterials.variant(CityMaterials.PAVED))
	_add(_towers, CityMaterials.far_surface())
	_add(_far, CityMaterials.backdrop())
	_props.flush(self, _body)
	for window in CityShops.windows: # Seen from the ring, the plain figures are enough.
		window.hang(self, false)
	CityShops.windows.clear()
	for id: String in _props.kinds:
		_props.kinds[id].cells.clear()
	_add(_houses.holo, CityMaterials.barrier())
	_add(_houses.light)
	add_child(Atmosphere.for_arena(kind, CityMaterials.sun_dir()))
	_body.free()


func _daylight(hour: Dictionary) -> void:
	_hour = hour
	var sun := Toon.add_daylight(self)
	sun.rotation_degrees = Vector3(hour.sun.x, hour.sun.y, 0)
	sun.light_color = hour.light
	sun.light_energy = hour.power * 1.08
	sun.directional_shadow_max_distance = 52.0
	sun.shadow_blur = 2.5
	sun.shadow_normal_bias = 1.55
	var sdir := Toon.sun_direction(sun)
	_sunward = Vector3.BACK.rotated(Vector3.UP, deg_to_rad(hour.sun.y))
	for child in get_children():
		if child is WorldEnvironment:
			var env: Environment = child.environment
			CityBuilder.apply_sky(env, sdir)
			env.ambient_light_color = hour.shade
			env.ambient_light_energy = hour.fill * 0.62
			env.fog_mode = Environment.FOG_MODE_DEPTH
			env.fog_light_color = hour.air
			env.fog_density = hour.veil
			env.fog_depth_begin = 13.0
			env.fog_depth_end = 170.0
			env.fog_depth_curve = 0.8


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


## Paint of the ground at a spot: warm by the ring, then darker and cooler, so the fighters stand on the lit part.
func _lit(col: Color, at: Vector3) -> Color:
	var flat := Vector3(at.x, 0, at.z)
	var away := smoothstep(7.5, 32.0, flat.length() - flat.normalized().dot(_sunward) * 3.0)
	var tint := Color(1.03, 1.0, 0.95).lerp(_hour.dusk, away)
	return Color(col.r * tint.r, col.g * tint.g, col.b * tint.b)


## Level ground in cells that shrink towards the ring, where its paint changes fastest.
func _floor(area: Rect2, y: float, skin: int, col: Color) -> void:
	const CUTS: Array[float] = [-70.0, -46.0, -32.0, -23.0, -16.5, -12.0, -8.0, -4.0, 0.0, 4.0, 8.0, 12.0, 16.5, 23.0, 32.0, 46.0, 70.0]
	_base.kind = skin
	var up: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
	for i in CUTS.size() - 1:
		for j in CUTS.size() - 1:
			var a := Vector2(CUTS[i], CUTS[j]).clamp(area.position, area.end)
			var b := Vector2(CUTS[i + 1], CUTS[j + 1]).clamp(area.position, area.end)
			if a.x == b.x or a.y == b.y:
				continue
			var p: Array[Vector3] = [Vector3(a.x, y, b.y), Vector3(b.x, y, b.y), Vector3(b.x, y, a.y), Vector3(a.x, y, a.y)]
			# The size only tells slabs that this is a square, with its courses of small pavers.
			_base.quad_n(p, up, [_lit(col, p[0]), _lit(col, p[1]), _lit(col, p[2]), _lit(col, p[3])], Vector2(10, 10))
	_base.kind = CityMesh.PAINT


## The plaza's holographic ring, worn by the duels it has seen.
func _ring() -> void:
	var k := CityMesh.new()
	var veil := CityMesh.new()
	CityLandmarks.duel_ring(k, veil, k)
	var offset := Vector3(-CityLayout.RING.x, -RING_TOP, -CityLayout.RING.y)
	_base.add(k, Transform3D(Basis(), offset))
	_weather(_base)
	_base.add(_ring_mark(), Transform3D.IDENTITY)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		_blot(_base, Vector3(cos(a) * 9.0, 0.014 - RING_TOP, sin(a) * 9.0), 0.62, 0.8)
		if i % 4 != 1:
			var mid := TAU * (i + 1) / 8.0
			_foot(_base, Transform3D(Basis(Vector3.UP, PI / 2 - mid), Vector3(cos(mid) * 8.31, 0.012 - RING_TOP, sin(mid) * 8.31)), 5.7, 0.6, 0.7, 0.75)
	_add(veil, CityMaterials.barrier()).position = offset


## Turns the clean plates of the ring into old ones: no two of the same tone, paint rubbed thin and the rim in the cool.
func _weather(k: CityMesh) -> void:
	for i in range(0, k.verts.size(), 4):
		var id := roundi(k.colors[i].a * 255.0)
		if id == CityMesh.NEON or k.normals[i].y < 0.9 or k.verts[i].y > 0.05:
			continue
		var middle := (k.verts[i] + k.verts[i + 1] + k.verts[i + 2] + k.verts[i + 3]) * 0.25
		var tone := _scars.randf_range(0.86, 1.07)
		var rubbed := pow(_scars.randf(), 2.0) * 0.62 if k.colors[i].g > 0.45 and k.colors[i].b > 0.4 else 0.0
		for n in range(i, i + 4):
			var c := k.colors[n].lerp(Color(0.16, 0.165, 0.18, k.colors[n].a), rubbed)
			var cool := smoothstep(3.0, 9.0, middle.length()) * 0.24
			k.colors[n] = Color(c.r * tone * (1.0 - cool), c.g * tone * (1.0 - cool * 0.85), c.b * tone * (1.0 - cool * 0.5), c.a)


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
	var bare := Color("7f7b77")
	for i in 34:
		_chip(k, _around(_scars.randf() * TAU, 1.57 if i % 2 else 1.73, 0.007), _scars.randf_range(0.03, 0.085), bare)
	for i in 16:
		var side := PI if i % 2 else 0.0
		_chip(k, _around(side + _scars.randf_range(-0.85, 0.85), 2.65 if i % 4 < 2 else 2.79, 0.007), _scars.randf_range(0.04, 0.09), bare)
	for i in 10:
		_chip(k, Vector3((1.0 if i % 2 else -1.0) * _scars.randf_range(1.75, 3.3), 0.008, _scars.randf_range(-0.05, 0.05)), _scars.randf_range(0.03, 0.07), bare)
	_wear(k, Color("9a9690"))
	return k


# --- Wear and contact: dark marks go in the shade layer the ground draws anyway, bare and scratched spots in its mesh ---

## Uneven pool of shade, deepest in its middle.
func _blot(k: CityMesh, at: Vector3, r: float, amount: float, uneven := 0.0) -> void:
	if k.shadow == null:
		k.shadow = CityMesh.new()
	const SIDES := 10
	var rim: Array[Vector3] = []
	for i in SIDES:
		rim.append(at + _around(TAU * i / SIDES, r * (1.0 + _scars.randf_range(-uneven, uneven))))
	for i in SIDES:
		k.shadow.quad2(rim[i], rim[(i + 1) % SIDES], at, at, CityMesh.tone(0.0), CityMesh.tone(amount))


## Drag mark that starts dark and thins out along a slight bend.
func _skid(k: CityMesh, from: Vector3, yaw: float, length: float, width: float, amount: float) -> void:
	const STEPS := 4
	var bend := _scars.randf_range(-0.35, 0.35) / STEPS
	var at := from
	for i in STEPS:
		var way := _around(yaw + bend * i, 1.0)
		var next := at + way * length / STEPS
		var a := way.cross(Vector3.UP) * width * 0.5 * (1.0 - 0.2 * i)
		var b := way.cross(Vector3.UP) * width * 0.5 * (1.0 - 0.2 * (i + 1))
		k.dim(at - a, at + a, next + b, next - b, amount * (1.0 - float(i) / STEPS), amount * (1.0 - float(i + 1) / STEPS))
		at = next


func _crack(k: CityMesh, from: Vector3, yaw: float, length: float) -> void:
	var at := from
	for i in 5:
		var way := _around(yaw + _scars.randf_range(-0.7, 0.7), length / 5.0)
		var side := way.normalized().cross(Vector3.UP) * 0.017 * (1.0 - i * 0.17)
		k.dim(at - side, at + side, at + way + side, at + way - side, 0.8, 0.8)
		at += way


## Bare spot where the paint of a marking has come off.
func _chip(k: CityMesh, at: Vector3, r: float, col: Color) -> void:
	var was := k.kind
	k.kind = CityMesh.PLAIN
	var p: Array[Vector3] = []
	var turn := _scars.randf() * TAU
	for i in 4:
		p.append(at + _around(turn - TAU * i / 4.0, r * _scars.randf_range(0.5, 1.3)))
	k.quad_n(p, [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [col, col, col, col])
	k.kind = was


## Pale parallel scratches of metal dragged over the floor.
func _scratch(k: CityMesh, from: Vector3, yaw: float, length: float, col: Color) -> void:
	var was := k.kind
	k.kind = CityMesh.PLAIN
	var way := _around(yaw, 1.0)
	var side := way.cross(Vector3.UP)
	for i in 3:
		var a := from + side * (i - 1) * _scars.randf_range(0.05, 0.075) + way * _scars.randf_range(0.0, 0.2) * length
		var b := a + way * length * _scars.randf_range(0.45, 0.85)
		var middle := a.lerp(b, 0.4)
		k.quad_n([a, middle + side * 0.011, b, middle - side * 0.011], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [col, col, col, col])
	k.kind = was


## What the duels leave: ground rubbed dark where robots stand, drag marks of both feet along the line of attack,
## scratches, scorched spots, oil and a few cracks. The seed is fixed, so every ring keeps its own marks.
func _wear(k: CityMesh, scratched: Color) -> void:
	const Y := 0.011
	for s: float in [-1.0, 1.0]:
		for x: float in [-1.75, 0.0, 1.75]:
			_blot(k, Vector3(x, Y, s * (1.75 - absf(x) * 0.17)), 1.0, 0.36, 0.25)
		for i in 9:
			var from := Vector3(_scars.randf_range(-2.1, 2.1), Y, s * _scars.randf_range(0.9, 2.7))
			var yaw := (0.0 if s > 0.0 else PI) + _scars.randf_range(-0.75, 0.75) + (PI if i % 3 == 0 else 0.0)
			var length := _scars.randf_range(0.45, 1.25)
			var apart := _around(yaw + PI / 2, _scars.randf_range(0.1, 0.17))
			for foot: float in [-1.0, 1.0]:
				_skid(k, from + apart * foot, yaw, length * _scars.randf_range(0.75, 1.0), 0.09, _scars.randf_range(0.55, 0.85))
	for i in 26:
		_scratch(k, _around(_scars.randf() * TAU, _scars.randf_range(1.7, 4.9), Y + 0.002), (PI if i % 2 else 0.0) + _scars.randf_range(-1.0, 1.0), _scars.randf_range(0.35, 1.0), scratched)
	for i in 7:
		var at := _around(_scars.randf() * TAU, _scars.randf_range(2.0, 5.2), Y)
		var r := _scars.randf_range(0.28, 0.62)
		_blot(k, at, r, _scars.randf_range(0.5, 0.76), 0.34)
		for n in 5: # soot thrown outwards
			var yaw := _scars.randf() * TAU
			_skid(k, at + _around(yaw, r * 0.6), yaw, r * _scars.randf_range(0.5, 1.0), 0.07, 0.55)
	for i in 14:
		_blot(k, _around(_scars.randf() * TAU, _scars.randf_range(1.0, 5.4), Y), _scars.randf_range(0.05, 0.16), 0.88, 0.3)
	for i in 9:
		_crack(k, _around(_scars.randf() * TAU, _scars.randf_range(1.8, 5.0), Y), _scars.randf() * TAU, _scars.randf_range(0.5, 1.3))


## Skirt of shade round something that stands on the ground on a `w` by `d` metre base.
func _foot(k: CityMesh, t: Transform3D, w: float, d: float, spread: float, amount: float) -> void:
	var inner: Array[Vector3] = []
	var outer: Array[Vector3] = []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		inner.append(t * Vector3(c.x * w * 0.5, 0, c.y * d * 0.5))
		outer.append(t * Vector3(c.x * (w * 0.5 + spread), 0, c.y * (d * 0.5 + spread)))
	for i in 4:
		var n := (i + 1) % 4
		k.dim(outer[i], outer[n], inner[n], inner[i], 0.0, amount)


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
	var k := _towers
	var tints: Array[Color] = [Color("bcc4c6"), Color("cdb8a6"), Color("a3b2ba"), Color("c2bab0")]
	for i in count:
		var a := lerpf(from, to, (i + _rng.randf_range(0.15, 0.85)) / count)
		var away := _rng.randf()
		var t := Transform3D(Basis(Vector3.UP, -roundf(a / 0.4) * 0.4), _around(a, lerpf(near, far, away), base))
		var h := _rng.randf_range(24.0, 52.0)
		var w := _rng.randf_range(9.0, 15.0)
		var c := tints[i % 4].lerp(_hour.air, 0.2 + 0.4 * away)
		var foot := c.lerp(_hour.air, 0.6)
		k.walls(t, 0, 0, 0, w, h, w * 0.8, foot, c, CityMesh.TOWER)
		k.kind = CityMesh.PAINT
		k.box(t, 0, h, 0, w + 0.5, 1.0, w * 0.8 + 0.5, c)
		if i % 2 == 0: # upper floors step back, like the towers seen from the town
			k.walls(t, 0, h + 1.0, 0, w * 0.68, h * 0.22, w * 0.54, c, c, CityMesh.TOWER)
			k.kind = CityMesh.PAINT
			k.box(t, 0, h * 1.22 + 1.0, 0, w * 0.74, 0.8, w * 0.6, c)
			k.box(t, 0, h * 1.22 + 1.8, 0, 0.45, 9, 0.45, Color("c98f8a").lerp(_hour.air, 0.4))
		else:
			k.box(t, w * 0.1, h + 1.0, 0, w * 0.45, 3.0, w * 0.4, CityMesh.shade(c, -0.1))
		if i % 3 == 0:
			k.walls(t, w * 0.62, 0, 0, w * 0.5, h * 0.66, w * 0.7, foot, c, CityMesh.TOWER)
			k.kind = CityMesh.PAINT
			k.box(t, w * 0.62, h * 0.66, 0, w * 0.5, 0.8, w * 0.7, c)


# --- Far silhouettes: flat, unlit and paler with every layer, so they cost next to nothing ---

## Frame of a flat shape at some distance that looks at the ring: x runs to the right and y up.
static func _facing(a: float, radius: float, base: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -a), _around(a, radius, base))


## Quad of a silhouette between two heights; `low` and `high` hold its left and right ends.
func _card(t: Transform3D, low: Vector2, high: Vector2, y0: float, y1: float, foot: Color, head: Color, z := 0.0) -> void:
	_far.quad2(t * Vector3(low.x, y0, z), t * Vector3(low.y, y0, z), t * Vector3(high.y, y1, z), t * Vector3(high.x, y1, z), foot, head)


func _line(t: Transform3D, a: Vector2, b: Vector2, wide: float, col: Color, z := 0.0) -> void:
	var side := (b - a).normalized().orthogonal() * wide * 0.5
	_far.quad(t * Vector3(a.x - side.x, a.y - side.y, z), t * Vector3(b.x - side.x, b.y - side.y, z), t * Vector3(b.x + side.x, b.y + side.y, z), t * Vector3(a.x + side.x, a.y + side.y, z), col)


## Three layers of ridges that melt into the horizon. They sink on both sides of the angle `bay`, where the sea opens.
func _ridges(base: float, land := 1.0, bay := INF) -> void:
	for layer in 3:
		var far := 330.0 - layer * 42.0
		var tone: Color = [Color("a4d0e6"), Color("88bdd6"), Color("7db0b4")][layer]
		for i in 72:
			var h: Array[float] = []
			for a: float in [TAU * i / 72, TAU * (i + 1) / 72]:
				var open := 1.0 if bay == INF else smoothstep(0.35, 1.0, absf(angle_difference(a, bay)))
				h.append(base + ([40.0, 26.0, 15.0][layer] as float) * land * open * maxf(0.12, 0.55 + 0.28 * sin(a * (6.0 + layer) + layer * 2.1) + 0.16 * sin(a * 15.0 + layer)))
			var p := _around(TAU * i / 72, far)
			var q := _around(TAU * (i + 1) / 72, far)
			_far.quad2(p + Vector3.UP * (base - 8.0), q + Vector3.UP * (base - 8.0), q + Vector3.UP * h[1], p + Vector3.UP * h[0], CityMaterials.HAZE, tone)


## A street of the town seen over its roofs: `mist` 0 keeps the paint, 1 is all air.
func _roofs(from: float, to: float, radius: float, base: float, high: float, mist: float) -> void:
	const WALLS: Array[Color] = [Color("d8cbb4"), Color("b8a48e"), Color("a9b4b4"), Color("c79a80"), Color("e2dccb")]
	const TILES: Array[Color] = [Color("50687c"), Color("a8604c"), Color("3f7f86"), Color("6d6470")]
	var a := from
	var i := 0
	while a < to:
		var w := _scars.randf_range(8.0, 15.0)
		a += w * 0.5 / radius
		var t := _facing(a, radius + _scars.randf_range(-3.0, 3.0), base)
		var h := high * _scars.randf_range(0.55, 1.0)
		var wall := WALLS[_scars.randi() % 5].lerp(_hour.air, mist)
		var foot := wall.lerp(_hour.air, 0.55)
		var tile := TILES[_scars.randi() % 4].lerp(_hour.air, mist)
		var x := w * 0.5
		_card(t, Vector2(-x, x), Vector2(-x, x), 0, h, foot, wall)
		_card(t, Vector2(x * 0.45, x), Vector2(x * 0.45, x), 0, h, foot.lerp(tile, 0.15), wall.lerp(tile, 0.35), 0.1) # the side in the shade
		var glass := Color("4d6a80").lerp(_hour.air, mist + 0.1)
		for floor_y: float in [h - 2.6, h - 5.8]:
			for n in 3:
				var at := lerpf(-x + 1.4, x * 0.45 - 1.4, n / 2.0)
				_card(t, Vector2(at - 0.6, at + 0.6), Vector2(at - 0.6, at + 0.6), floor_y, floor_y + 1.5, glass, glass, 0.1)
		if i % 3 == 0: # flat roof with a tank
			_card(t, Vector2(-x - 0.3, x + 0.3), Vector2(-x - 0.3, x + 0.3), h, h + 0.7, tile, tile, 0.1)
			_card(t, Vector2(-x * 0.5, -x * 0.5 + 2.6), Vector2(-x * 0.5, -x * 0.5 + 2.6), h + 1.6, h + 4.2, wall, wall)
			_card(t, Vector2(-x * 0.5 - 0.2, -x * 0.5 + 2.8), Vector2(-x * 0.5 + 1.2, -x * 0.5 + 1.4), h + 4.2, h + 5.2, tile, tile)
		else:
			_card(t, Vector2(-x - 0.7, x + 0.7), Vector2(-x * 0.55, x * 0.55), h, h + w * 0.26, tile, tile.lightened(0.12), 0.1)
		a += w * 0.5 / radius + _scars.randf_range(0.0, 2.0) / radius
		i += 1


## The town's lighthouse with its five striped drums, the clock and the lamp room.
func _far_lighthouse(a: float, radius: float, base: float, mist: float) -> void:
	var t := _facing(a, radius, base)
	var cream := CREAM.lerp(_hour.air, mist)
	var teal := Color("3f8f98").lerp(_hour.air, mist)
	var dark := Color("4a5a78").lerp(_hour.air, mist)
	_card(t, Vector2(-15, 15), Vector2(-10.5, 10.5), -4, 1.6, _hour.air, Color("9aa08e").lerp(_hour.air, mist))
	for i in 5:
		var y := 1.6 + i * 6.0
		var r0 := 7.0 - i * 0.62
		var r1 := r0 - 0.62
		var c := cream if i % 2 == 0 else teal
		_card(t, Vector2(-r0, r0), Vector2(-r1, r1), y, y + 6.0, c, c)
		_card(t, Vector2(r0 * 0.3, r0), Vector2(r1 * 0.3, r1), y, y + 6.0, c.lerp(dark, 0.3), c.lerp(dark, 0.3), 0.2)
	_card(t, Vector2(-5.6, 5.6), Vector2(-5.6, 5.6), 31.6, 32.6, dark, dark, 0.2)
	_card(t, Vector2(-2.6, 2.6), Vector2(-2.6, 2.6), 32.6, 36.4, Color("ffe9b0"), Color("fff6dc"))
	for x: float in [-2.6, 0.0, 2.6]:
		_card(t, Vector2(x - 0.2, x + 0.2), Vector2(x - 0.2, x + 0.2), 32.6, 36.4, dark, dark, 0.2)
	_card(t, Vector2(-3.4, 3.4), Vector2(-0.3, 0.3), 36.4, 39.4, teal, teal, 0.2)
	_disc(t, Vector2(0, 28.0), 2.9, BRASS.lerp(_hour.air, mist), 0.3)
	_disc(t, Vector2(0, 28.0), 2.4, Color("fff6dc"), 0.4)
	_line(t, Vector2(0, 28), Vector2(-0.7, 29.3), 0.35, dark, 0.5)
	_line(t, Vector2(0, 28), Vector2(1.6, 28.9), 0.3, dark, 0.5)


func _disc(t: Transform3D, at: Vector2, r: float, col: Color, z: float) -> void:
	for i in 6:
		var p: Array[Vector3] = []
		for n: float in [i, i + 0.5, i + 1.0]:
			var d := at + Vector2.from_angle(TAU * n / 6.0) * r
			p.append(t * Vector3(d.x, d.y, z))
		_far.quad(t * Vector3(at.x, at.y, z), p[0], p[1], p[2], col)


## Cable car line over the roofs: one straight run of pylons with its cabins, seen from the side.
func _cableway(a: float, radius: float, base: float, reach: float, high: float, climb: float, mist: float) -> void:
	var t := _facing(a, radius, base)
	var steel := Color("3f8f98").lerp(_hour.air, mist)
	var wire := INK.lerp(_hour.air, mist + 0.15)
	const SPANS := 3
	var tops: Array[Vector2] = []
	for i in SPANS + 1:
		var u := float(i) / SPANS
		tops.append(Vector2(lerpf(-reach, reach, u), high + climb * u))
	for top in tops:
		_card(t, Vector2(top.x - 1.0, top.x - 0.3), Vector2(top.x - 0.5, top.x), 0, top.y, steel.lerp(_hour.air, 0.5), steel)
		_card(t, Vector2(top.x + 0.3, top.x + 1.0), Vector2(top.x, top.x + 0.5), 0, top.y, steel.lerp(_hour.air, 0.5), steel)
		_card(t, Vector2(top.x - 2.6, top.x + 2.6), Vector2(top.x - 2.6, top.x + 2.6), top.y, top.y + 0.6, VERMILION.lerp(_hour.air, mist), VERMILION.lerp(_hour.air, mist), 0.1)
	for i in SPANS:
		var last := tops[i]
		for n in range(1, 9):
			var u := n / 8.0
			var p := tops[i].lerp(tops[i + 1], u) - Vector2(0, sin(u * PI) * reach * 0.035)
			_line(t, last, p, 0.17, wire)
			if n in [3, 6]:
				_cabin(t, p, mist)
			last = p


func _cabin(t: Transform3D, at: Vector2, mist: float) -> void:
	var red := VERMILION.lerp(_hour.air, mist * 0.8)
	var pane := Color("6fa3bd").lerp(_hour.air, mist)
	var cap := CREAM.lerp(_hour.air, mist * 0.6)
	_line(t, at, at - Vector2(0, 1.8), 0.22, INK.lerp(_hour.air, mist))
	for row: Array in [[4.3, 3.3, 0.95, 1.3, red], [3.3, 2.2, 1.25, 1.2, pane], [2.2, 1.7, 1.5, 0.4, cap], [3.45, 3.25, 1.4, 1.4, cap]]:
		_card(t, Vector2(at.x - row[2], at.x + row[2]), Vector2(at.x - row[3], at.x + row[3]), at.y - row[0], at.y - row[1], row[4], row[4], 0.1)


func _sea(area: Rect2, y: float) -> void:
	var k := CityMesh.new()
	var a := area.position
	var b := area.end
	var p: Array[Vector3] = [Vector3(a.x, y, b.y), Vector3(b.x, y, b.y), Vector3(b.x, y, a.y), Vector3(a.x, y, a.y)]
	k.foam_quad(p, [0.0, 0.0, 0.0, 0.0])
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/presentation/world/water.gdshader")
	mat.set_shader_parameter("grain", CityMaterials.grain())
	mat.set_shader_parameter("sun_dir", CityMaterials.sun_dir())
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
	_floor(Rect2(-60, -60, 120, 120), -RING_TOP, CityMesh.PAVE, Color("c3b3a2"))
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
	_skyline(-1.5, 1.5, 11, 120.0, 210.0)
	_skyline(2.0, 2.9, 4, 130.0, 210.0)
	_skyline(3.7, 4.4, 4, 130.0, 210.0)
	_ridges(-2.0)
	_roofs(-1.5, 1.5, 62.0, 0.0, 15.0, 0.38)
	_roofs(1.7, 4.6, 66.0, 0.0, 16.0, 0.4)
	_cableway(2.4, 80.0, 0.0, 70.0, 27.0, 7.0, 0.2)
	_far_lighthouse(3.34, 92.0, 0.0, 0.32)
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
	_floor(Rect2(-70, -12.5, 140, 80), -RING_TOP, CityMesh.SLAB, Color("bdb7ae"))
	for i in 9: # what the cranes and carts have leaked and dropped
		_blot(_base, Vector3(_scars.randf_range(-13, 13), 0.012 - RING_TOP, (_scars.randf_range(9.0, 15.0) if i % 3 else -10.6)), _scars.randf_range(0.4, 1.3), 0.62, 0.35)
	_foot(_base, _at(0, 0.014 - RING_TOP, -12.35), 140.0, 0.1, 0.9, 0.65)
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
		if item[1] == 0.0:
			_foot(_base, _at(item[0], 0.016 - RING_TOP, item[2], item[3]), 5.5, 2.2, 1.0, 0.85)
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
	_sea(Rect2(-330, -330, 660, 317.5), -1.5)
	_ridges(-2.0, 0.9)
	_bay_bridge()
	_skyline(-1.5, -0.75, 7, 180.0, 250.0)
	_skyline(1.05, 1.5, 4, 170.0, 240.0)
	_skyline(1.9, 4.4, 9, 130.0, 210.0)
	_roofs(-1.5, -0.42, 128.0, -2.0, 13.0, 0.5)
	_roofs(0.72, 1.5, 120.0, -2.0, 13.0, 0.48)
	_roofs(1.9, 4.4, 74.0, 0.0, 14.0, 0.5)
	_cableway(3.3, 84.0, 0.0, 70.0, 25.0, 6.0, 0.3)
	for item: Array in [[Vector3(-3.0, -1.5, -20), 1.75], [Vector3(6.5, -1.5, -27), 1.3], [Vector3(-22, -1.5, -26), 1.9], [Vector3(20, -1.5, -40), 1.45], [Vector3(-34, -1.5, -52), 1.6]]:
		_props.put("boat", item[0], item[1])
	for x: float in [-5.6, -1.6, 2.4, 6.4]:
		_props.put("bollard", Vector3(x, 0, -11.9))
	for item: Array in [["crate", -11.4, -5.6, 0.2], ["crate", -12.5, -5.2, 0.7], ["barrel", 11.0, -6.2, 0.0], ["barrel", 11.6, -5.4, 0.0], ["crate", 13.0, 8.6, 0.3], ["lamp", 9.2, -11.4, 0.0], ["lamp", -12.0, 12.6, 0.0], ["crate", -13.4, 7.4, 0.5], ["barrel", -12.4, 8.4, 0.0]]:
		_props.put(item[0], Vector3(item[1], -RING_TOP, item[2]), item[3])
	_onlookers([-1.05, 0.95, 1.12])


## Road over the bay hung from two towers, far beyond the boats.
func _bay_bridge() -> void:
	var t := _facing(0.0, 150.0, -2.0)
	var pale := Color("a9bcc8").lerp(_hour.air, 0.45)
	var steel := Color("c98878").lerp(_hour.air, 0.4)
	_card(t, Vector2(-190, 190), Vector2(-190, 190), 11.0, 12.4, pale, pale)
	for x in range(-180, 181, 24):
		_card(t, Vector2(x - 1.0, x + 1.0), Vector2(x - 1.0, x + 1.0), 0, 11, _hour.air, pale)
	for x: float in [-44.0, 28.0]:
		for s: float in [-1.0, 1.0]:
			_card(t, Vector2(x + s * 3.4 - 0.8, x + s * 3.4 + 0.8), Vector2(x + s * 0.9 - 0.6, x + s * 0.9 + 0.6), 0, 38, steel.lerp(_hour.air, 0.5), steel, 0.3)
			for i in range(1, 7):
				_line(t, Vector2(x + s * 0.8, 37.0 - i * 2.4), Vector2(x + s * (36.0 - i * 5.2), 12.2), 0.28, pale, 0.2)
		_card(t, Vector2(x - 2.6, x + 2.6), Vector2(x - 2.6, x + 2.6), 14.0, 15.2, steel, steel, 0.3)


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
	var up: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
	for ix in range(-7, 8):
		for iz in range(-7, 8):
			# Old flags: each one of its own tone, a few green with moss, more of them near the lawn.
			var c := CityMesh.shade(Color("bfb9ab"), _scars.randf_range(-0.16, 0.05))
			if _scars.randf() < 0.08 + 0.05 * maxf(absi(ix), absi(iz)) - 0.2:
				c = c.lerp(Color("8c9c78"), 0.5)
			var p: Array[Vector3] = []
			var tones: Array[Color] = []
			for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				p.append(Vector3(ix * 2.0 + corner.x, -RING_TOP, iz * 2.0 + corner.y))
				tones.append(_lit(c, p[-1]))
			_base.quad_n(p, up, tones, Vector2(2, 2))
			if _scars.randf() < 0.2:
				_crack(_base, p[_scars.randi() % 4].lerp(p[_scars.randi() % 4], 0.5) + Vector3.UP * 0.012, _scars.randf() * TAU, 1.3)
	for i in 14:
		_blot(_base, _around(_scars.randf() * TAU, _scars.randf_range(9.5, 14.0), 0.012 - RING_TOP), _scars.randf_range(0.5, 1.4), 0.5, 0.35)
	_foot(_base, _at(0, 0.013 - RING_TOP, -14.0), 12.8, 1.0, 1.2, 0.8)
	_hall(k, _at(0, -RING_TOP, -17.5, PI))
	CityLandmarks._gate(k, Vector3(0, -RING_TOP, 15.8), 4.6, 6.4)
	for x: float in [-13.4, 13.4]:
		CityLandmarks._gate(k, Vector3(x, -RING_TOP, -13.4), 2.0, 4.2)
	k.kind = CityMesh.GRASS
	# Hillside around the court, rising towards the back and falling away towards the town.
	for i in 40:
		for ring in 5:
			var p: Array[Vector3] = []
			for c: Vector2i in [Vector2i(i, ring), Vector2i(i, ring + 1), Vector2i(i + 1, ring + 1), Vector2i(i + 1, ring)]:
				var a := TAU * c.x / 40.0
				var r: float = [15.2, 21.0, 30.0, 46.0, 74.0, 120.0][c.y]
				var lift: float = [-0.12, 0.5, 3.2, 7.5, 12.5, 14.0][c.y]
				p.append(_around(a, r * (1.0 + 0.05 * sin(a * 5.0)), lift * (0.55 + 0.45 * cos(a)) * (0.85 + 0.25 * sin(a * 3.0 + 1.0)) - 0.02 - _drop(a, r)))
			var n := (p[1] - p[3]).cross(p[0] - p[2]).normalized()
			var tones: Array[Color] = []
			for c: int in [3, 2, 1, 0]:
				tones.append(_lit(Color("93b377"), p[c]))
			k.quad_n([p[3], p[2], p[1], p[0]], [n, n, n, n], tones)
	k.kind = CityMesh.PAINT
	_add(k, null, true)
	for i in 34:
		var a := TAU * i / 34.0 + _rng.randf_range(-0.05, 0.05)
		if absf(sin(a)) < 0.42 and cos(a) < 0.0:
			continue
		var r := _rng.randf_range(20.0, 27.0) if absf(sin(a)) > 0.5 else _rng.randf_range(29.0, 36.0)
		var kinds: Array[String] = ["tree_0", "tree_1", "tall_0", "pine_0", "tree_2", "pine_1", "blossom"]
		_props.tree(kinds[_rng.randi() % 7], _around(a, r, 0.4 + maxf(0.0, cos(a)) * (r - 18.0) * 0.32 - _drop(a, r)), _rng.randf() * TAU, _rng.randf_range(1.0, 1.5))
	for item: Array in [["blossom", -11.8, -8.8, 1.1], ["blossom", 12.4, -7.6, 1.0], ["pine_0", -13.4, 6.6, 1.0], ["blossom", 13.0, 9.0, 1.0]]:
		_props.tree(item[0], Vector3(item[1], -RING_TOP, item[2]), item[3], item[3])
	for s: float in [-1.0, 1.0]:
		for z: float in [-10.4, 11.6]:
			_props.put("stone_lamp", Vector3(s * 4.6, -RING_TOP, z))
		_props.put("stone_lamp", Vector3(s * 11.2, -RING_TOP, 1.0))
	for i in 26:
		_props.put("bush", _around(TAU * i / 26.0, _rng.randf_range(15.6, 17.6), 0.0), _rng.randf() * TAU, _rng.randf_range(0.8, 1.3))
	_ridges(4.0, 1.0, PI)
	_skyline(-1.25, -0.35, 5, 150.0, 220.0, 4.0)
	_skyline(0.45, 1.3, 5, 150.0, 220.0, 4.0)
	# From the gate one looks down on the town, its lighthouse and the open sea.
	for i in 40:
		var a := lerpf(1.5, 4.78, i / 40.0)
		var b := lerpf(1.5, 4.78, (i + 1) / 40.0)
		var near := Color("4f9fb6").lerp(_hour.air, 0.25)
		_far.quad2(_around(a, 120.0, -24.0), _around(b, 120.0, -24.0), _around(b, 326.0, -6.0), _around(a, 326.0, -6.0), near, CityMaterials.HAZE)
	_roofs(2.0, 4.3, 84.0, -17.0, 16.0, 0.32)
	_roofs(1.9, 4.4, 114.0, -17.0, 19.0, 0.52)
	_skyline(1.75, 2.35, 4, 130.0, 170.0, -24.0)
	_skyline(3.9, 4.5, 4, 130.0, 170.0, -24.0)
	_far_lighthouse(2.86, 124.0, -16.0, 0.42)
	_cableway(3.5, 74.0, -26.0, 60.0, 30.0, 6.0, 0.22)
	_petals()


## How far the hill of the shrine has fallen at a spot on its town side.
static func _drop(a: float, r: float) -> float:
	return minf(clampf(-cos(a) * 1.4, 0.0, 1.0) * pow(maxf(r - 23.0, 0.0), 1.25) * 0.24, 27.0)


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
		var tone := CityMesh.shade(Color("a88a6c"), [-0.06, 0.02, -0.02, 0.05][i % 4])
		for n in 8:
			var z0 := lerpf(half, -half, n / 8.0)
			var z1 := lerpf(half, -half, (n + 1) / 8.0)
			var p: Array[Vector3] = [Vector3(x, -RING_TOP, z0), Vector3(x + 1.17, -RING_TOP, z0), Vector3(x + 1.17, -RING_TOP, z1), Vector3(x, -RING_TOP, z1)]
			k.quad_n(p, [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [_lit(tone, p[0]), _lit(tone, p[1]), _lit(tone, p[2]), _lit(tone, p[3])], Vector2(1.17, 0)) # ink along the board only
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
	_bake(k, 7.6)
	# The walls cast nothing, so the bars of the windows on the sun's side are laid across the floor by hand.
	var slope := tan(deg_to_rad(-_hour.sun.x))
	for i in range(1, SIDES, 2):
		var wall := Transform3D(Basis(Vector3.UP, -TAU * i / SIDES), _around(TAU * i / SIDES, RADIUS, 0.012))
		if wall.origin.normalized().dot(_sunward) < 0.6:
			continue
		for x: float in [-wide * 0.47, 0.0, wide * 0.47]:
			_bar(k, wall * Vector3(x, 0, 0) - _sunward * 1.6 / slope, wall * Vector3(x, 0, 0) - _sunward * 7.0 / slope, 0.24)
		for y: float in [4.4, 6.9]:
			_bar(k, wall * Vector3(-wide * 0.5, 0, 0) - _sunward * y / slope, wall * Vector3(wide * 0.5, 0, 0) - _sunward * y / slope, 0.3)
	for i in SIDES:
		var a := TAU * i / SIDES
		_foot(k, Transform3D(Basis(Vector3.UP, -a), _around(a, RADIUS, 0.013 - RING_TOP)), wide, 0.5, 1.1, 0.75)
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
	_ridges(-14.0, 1.0)
	_skyline(2.0, 4.4, 16, 130.0, 210.0, -20.0)
	_skyline(-1.6, -0.9, 4, 150.0, 210.0, -27.0)
	_cableway(3.0, 72.0, -27.0, 60.0, 38.0, 8.0, 0.25)


## Even strip of shade on the floor.
func _bar(k: CityMesh, a: Vector3, b: Vector3, width: float) -> void:
	var side := (b - a).normalized().cross(Vector3.UP) * width * 0.5
	k.dim(a - side, a + side, b + side, b - side, 0.8, 0.8)


func _gear(at: Vector3, radius: float, teeth: int, speed: float, color: Color) -> void:
	var k := CityMesh.new()
	k.gear(Transform3D.IDENTITY, radius, teeth, 0.3, color, CityMesh.shade(color, -0.3))
	# Those between the sun and the ring would keep the fighters in the dark.
	var node := _add(k, null, at.dot(_sunward) < 5.0)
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
	_bake(k, 6.6)
	# The court itself is brightest in the middle, where the lamps meet.
	for i in k.verts.size():
		var out := Vector2(k.verts[i].x, k.verts[i].z).length()
		var c := k.colors[i]
		if out < 7.6 and k.normals[i].y > 0.9 and absf(k.verts[i].y) < 0.02 and roundi(c.a * 255.0) != CityMesh.NEON:
			var tint := Color(1.06, 1.03, 0.97).lerp(Color(0.62, 0.68, 0.84), smoothstep(2.4, 7.0, out))
			k.colors[i] = Color(c.r * tint.r, c.g * tint.g, c.b * tint.b, c.a)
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
	_skyline(0.0, TAU, 20, 125.0, 215.0)
	_cableway(-0.5, 84.0, 0.0, 74.0, 34.0, 8.0, 0.25)
	_cableway(2.7, 88.0, 0.0, 74.0, 38.0, 6.0, 0.3)
	_spectators()


## The open roof casts nothing, so the edge of its shadow is painted across the sun's side of the court.
func _roof_shadow(k: CityMesh) -> void:
	var court := PackedVector2Array()
	for i in 6:
		var corner := _around(TAU * (i + 0.5) / 6.0, 6.5 / cos(PI / 6.0))
		court.append(Vector2(corner.x, corner.z))
	var ahead := Vector2(_sunward.x, _sunward.z)
	var side := ahead.orthogonal()
	var under := PackedVector2Array([ahead * 3.9 + side * 2.6, ahead * 6.6 + side * 9.0, ahead * 12.0 + side * 9.0, ahead * 12.0 - side * 9.0, ahead * 6.0 - side * 9.0, ahead * 3.9 - side * 3.6])
	for piece in Geometry2D.intersect_polygons(court, under):
		for n in range(1, piece.size() - 1):
			var p: Array[Vector3] = []
			for v: Vector2 in [piece[0], piece[n], piece[n + 1]]:
				p.append(Vector3(v.x, 0.013, v.y))
			k.dim(p[0], p[1], p[2], p[2], 0.76, 0.76)


## Light painted into walls that cast no shadow: whatever stands farther than `from` metres from the middle turns cool
## on the side the sun comes over, stays warm across from it and darkens towards its foot.
func _bake(k: CityMesh, from: float) -> void:
	var cool := Color(0.64, 0.70, 0.90)
	var warm := Color(1.03, 0.99, 0.92)
	for i in k.verts.size():
		var id := roundi(k.colors[i].a * 255.0)
		var at := k.verts[i]
		var r := Vector2(at.x, at.z).length()
		if r < from or id == CityMesh.NEON or id == CityMesh.GLASS:
			continue
		var open := smoothstep(-0.75, 0.65, -(at.x * _sunward.x + at.z * _sunward.z) / r)
		var tint := cool.lerp(warm, open) * lerpf(0.84, 1.0, smoothstep(-0.4, 3.2, at.y))
		tint = Color.WHITE.lerp(tint, smoothstep(from, from + 1.2, r))
		var c := k.colors[i]
		k.colors[i] = Color(c.r * tint.r, c.g * tint.g, c.b * tint.b, c.a)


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
			var pale := CityMesh.shade(Color("a7aeb8") if (side + n) % 2 else Color("b3b9c1"), _scars.randf_range(-0.2, 0.02))
			_plate(k, side, u + 0.012, u + 0.655, 1.64, 3.28, 0, pale)
			_plate(k, side, u + 0.11, u + 0.557, 1.94, 2.98, 0.002, CityMesh.shade(pale, 0.05))
		# Middle ring: each duellist's side wears its colour.
		for n in 4:
			var u := -1.0 + n * 0.5
			var paint := CityMesh.shade(Color("9c9fa6") if (side + n) % 2 else Color("a6a9ae"), _scars.randf_range(-0.2, 0.0))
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
	_wear(k, Color("c3c6cc"))
	_roof_shadow(k)
	# Paint knocked off the markings that get stepped on.
	for i in 90:
		var a := _scars.randf() * TAU
		var turn := fposmod(a + PI / 6.0, PI / 3.0) - PI / 6.0
		var apothem: float = [3.46, 4.86, 6.34, 6.44, 6.4][i % 5]
		_chip(k, _around(a, apothem / cos(turn), 0.009), _scars.randf_range(0.035, 0.085), Color("83868d") if i % 5 < 2 else Color("6d737d"))
	for i in 26:
		_chip(k, Vector3((1.0 if i % 2 else -1.0) * _scars.randf_range(1.7, 6.1), 0.011, _scars.randf_range(-0.05, 0.05)), _scars.randf_range(0.03, 0.08), Color("83868d"))
	for i in 22:
		var s := 1.0 if i % 2 else -1.0
		_chip(k, Vector3(_scars.randf_range(-0.7, 0.7), 0.014, s * _scars.randf_range(3.75, 4.6)), _scars.randf_range(0.03, 0.09), CityMesh.shade(BLUE if s > 0.0 else RED, -0.05).lerp(Color("9c9fa6"), 0.5))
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
			# Wide-winged clockwork key with collar bar and notched drive foot.
			lines.append(PackedVector2Array([Vector2(0, -0.92), Vector2(0, 0.52)]))
			lines.append(PackedVector2Array([Vector2(-0.36, 0.04), Vector2(0.36, 0.04)]))
			lines.append(PackedVector2Array([Vector2(-0.34, -0.88), Vector2(0.34, -0.88)]))
			for s: float in [-1.0, 1.0]:
				lines.append(PackedVector2Array([Vector2(0, 0.16), Vector2(s * 0.58, 0.12), Vector2(s * 0.96, 0.42), Vector2(s * 0.62, 0.70), Vector2(0, 0.50)]))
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
