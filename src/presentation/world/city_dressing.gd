class_name CityDressing
extends RefCounted
## Decides where props, trees and wires go. Keeps points and walks clear.

const INK := Color("3b313d")
## Street names in the order of CityLayout.ROADS.
const NAMES: Array[String] = ["HILL AVE.", "TIDE AVE.", "WEST ST.", "VIADUCT ST.", "WORKSHOP ST.", "EAST ST.", "LIGHTHOUSE ST."]

## Places to sit on each piece of furniture: [local spot, pose].
const SEATS := {
	"bench": [[Vector3(-0.45, 0.05, 0.02), "sit"], [Vector3(0.42, 0.05, 0.02), "sit"]],
	"tiers": [[Vector3(-0.95, 0.35, 0.02), "perch"], [Vector3(0.0, 0.35, 0.02), "perch"], [Vector3(0.9, 0.65, 0.57), "perch"], [Vector3(-0.35, 0.65, 0.57), "perch"]],
}

var _layout: CityLayout
var _props: CityProps
var _city: CityBuilder
var _rng := RandomNumberGenerator.new()
var _taken: Array[Vector3] = []


## Street doors of the buildings, by cell of 8 m, each with the way it faces: clutter keeps off their steps.
var _doors := {}
## Sheds and the like behind the houses: where they stand (x, z) and which of the three each one is.
var _stores: Array[Vector3] = []
## How many places of the kerb round the stadium are filled.
var _gate_turn := 0


func _init(layout: CityLayout, props: CityProps, city: CityBuilder) -> void:
	_layout = layout
	_props = props
	_city = city
	_rng.seed = CityLayout.SEED


func dress() -> void:
	# Entrances that must stay open: shrine stairs, stadium gate, ped bridge heads.
	for keep: Vector3 in [Vector3(20, -72, 4.5), Vector3(84, -8, 6.0), Vector3(15, 30, 2.5), Vector3(-7, 30, 2.5),
			Vector3(79, 4.6, 1.6), Vector3(82.5, 4.6, 1.6), Vector3(86, 4.6, 1.6), Vector3(89.5, 4.6, 1.6)]:
		_taken.append(keep)
	for b in CityGround.outskirts():
		_taken.append(Vector3(b.at.x, b.at.y, b.size.x * 0.5))
	for door in CityBuildings.doors:
		var cell := Vector2i(floori(door.x / 8.0), floori(door.y / 8.0))
		if not _doors.has(cell):
			_doors[cell] = []
		_doors[cell].append(door)
	# The stair up the cable-car station keeps its ground, and a pace before its first step.
	var stair_x := CityLayout.CABLE[0].x + CityLandmarks.STAIR_IN + CityLandmarks.STAIR_W * 0.5
	var z := CityLayout.CABLE[0].z + CityLandmarks.STAIR_FOOT - 1.6
	while z < CityLayout.CABLE[0].z + CityLandmarks.STAIR_TOP + CityLandmarks.STAIR_HEAD + 0.5:
		_taken.append(Vector3(stair_x, z, 1.4))
		z += 1.6
	# The viaduct is built first: its piers and the mouth of its tunnel keep their ground.
	for pier in CityRail.piers:
		_taken.append(Vector3(pier.x, pier.y, 1.6))
	_taken.append(Vector3(CityRail.LINE_X, -101.0, 15.0))
	# So do the pylons of the cable car: no tree bed or planter against their footings.
	for i in range(1, CityLayout.CABLE.size() - 1):
		_taken.append(Vector3(CityLayout.CABLE[i].x, CityLayout.CABLE[i].z, 2.0))
	_stadium_front()
	_forecourt()
	_plaza()
	_crossings()
	_canal_side()
	_streets()
	_shop_fronts()
	_park()
	_quay()
	_arcades()
	_hill()
	_yards()
	_back_lots()
	_meeting_spots()
	_arena_square()
	_shop_yards()
	_street_kit()
	CityWalls.fit(_city, _layout, _props)
	for window in CityShops.windows:
		window.hang(_city)
	CityShops.windows.clear()


## Free ground where people can stand in groups, taken after everything else is in place.
func _meeting_spots() -> void:
	for area: Array in [[Rect2(17, 30, 42, 29), 7], [Rect2(66, -8, 38, 4), 4], [Rect2(-62, 80, 40, 8), 3]]:
		var left: int = area[1]
		for attempt in 90:
			var box: Rect2 = area[0]
			var p := box.position + Vector2(_rng.randf(), _rng.randf()) * box.size
			if p.distance_to(CityLayout.RING) > 13.0 and left > 0 and _claim(p, 1.0):
				_city.meetings.append(Vector3(p.x, 0.05, p.y))
				left -= 1
	# Fixed corners: main street, canal walks (in the furniture strip) and the forecourt.
	for list: Array in [
			[Vector2(-28, 5.1), Vector2(12, 5.1), Vector2(24, -5.1)],
			[Vector2(80.4, 11), Vector2(83.6, 32.6), Vector2(103.0, 9.4), Vector2(86.5, 8.6), Vector2(99.5, 9.2), Vector2(82.6, 24.6), Vector2(89.0, 33.4)]]:
		for spot: Vector2 in list:
			_meet_near(spot, Vector2.RIGHT)
	for z: float in [-46.0, -12.0, 40.0]:
		for side: float in [-1.0, 1.0]:
			if (int(z) / 2 + int(side)) % 2:
				_meet_near(CityLayout.canal_offset(z, side * 7.3), Vector2.DOWN)


## Opens a group spot at `p`, or a few steps along the street when something stands there.
func _meet_near(p: Vector2, along: Vector2) -> void:
	for i in 21:
		var q := p + along * (0.5 * ((i + 1) / 2) * (1 if i % 2 else -1))
		if along == Vector2.DOWN:
			q = CityLayout.canal_offset(q.y, 7.3 * signf(CityLayout.canal_distance(p)))
		if _layout.ground_y(q) < 0.02 and _claim(q, 0.9):
			_city.meetings.append(Vector3(q.x, 0.05, q.y))
			return


## Hedges, seats and machines on both sides of the stadium doors.
func _stadium_front() -> void:
	for side: float in [-1.0, 1.0]:
		for n in 3:
			_hedge(Vector2(84 + side * (8.6 + n * 2.5), -8.2), 0.0)
		_put("bench", Vector2(84 + side * 9.9, -6.6), 0, 0.8)
		_put("vending", Vector2(84 + side * 15.6, -8.4), 0, 0.5, 1.0, Color("e8b0a0") if side > 0 else Color.WHITE)
		_put("bins", Vector2(84 + side * 16.9, -8.4), 0, 0.5)


## Square opposite the gate: ring, stepped seats on two sides, stalls and shade.
func _forecourt() -> void:
	var was := _rng.state
	var c := CityLayout.RING_2
	_taken.append(Vector3(c.x, c.y, 9.6))
	_taken.append(Vector3(CityLayout.GATE_X, 6.0, 3.0))
	for x: float in [-6.6, -3.3, 0.0, 3.3, 6.6]:
		_put("tiers", c + Vector2(x, 12.6), 0, 1.45)
	for z: float in [-5.0, 0.0, 5.0]:
		_put("tiers", c + Vector2(12.0, z), PI / 2, 1.3)
	for z: float in [26.6, 30.4]:
		_put("kiosk", Vector2(79.9, z), -PI / 2, 1.3)
	for z: float in [20.6, 21.9]:
		_put("vending", Vector2(79.3, z), -PI / 2, 0.5, 1.0, Color("e8b0a0") if z < 21 else Color.WHITE)
	_put("bins", Vector2(79.3, 23.3), -PI / 2, 0.5)
	_put("bins", Vector2(102.6, 31.8), 0, 0.5)
	for p: Vector2 in [Vector2(94.4, 7.5), Vector2(97.1, 7.5), Vector2(99.8, 7.5), Vector2(102.5, 7.5), Vector2(89.4, 7.5)]:
		_hedge(p, 0.0)
	for p: Vector2 in [Vector2(84.0, 35.2), Vector2(87.2, 35.2), Vector2(96.8, 35.2), Vector2(100.0, 35.2)]:
		_hedge(p, 0.0)
	for p: Vector2 in [Vector2(92.0, 34.9), Vector2(104.0, 34.4), Vector2(104.4, 11.2)]:
		_tree_bed(p, ["blossom", "tree_0", "blossom"])
	for p: Vector2 in [Vector2(79.2, 7.6), Vector2(79.2, 18.6), Vector2(104.6, 7.6), Vector2(104.6, 29.4)]:
		_put("lamp", p, 0, 0.3)
	_put("parasol", Vector2(82.4, 28.4), 0.4, 1.2)
	_put("charger", Vector2(79.3, 13.6), -PI / 2, 0.6)
	_holo(Vector2(87.6, 6.9), 0)
	_holo(Vector2(103.4, 27.6), 3, PI / 2)
	_rng.state = was


## Match-day trim, laid after everything else so nothing in the rest of the town moves: inlaid paving,
## bollards, ticket queue, pennants on masts and the bronze of the first champion.
func _arena_square() -> void:
	var gold := Color("b98a4a")
	var ring := CityLayout.RING_2
	for i in 48:
		var u := TAU * i / 48
		var v := TAU * (i + 1) / 48
		for band: Array in [[10.0, 10.5, Color("7c8f98")], [10.5, 11.3, Color("d8cdbb") if i % 2 else Color("b98f7c")]]:
			var p: Array[Vector2] = [ring + Vector2.from_angle(v) * band[0], ring + Vector2.from_angle(u) * band[0], ring + Vector2.from_angle(u) * band[1], ring + Vector2.from_angle(v) * band[1]]
			_inlay(p, band[2])
	# Waves of paving roll from the doors to the kerb.
	for row in 3:
		var z := -9.5 + row * 0.95
		for i in 22:
			var x := 73.0 + i
			var lift := 0.22 if i % 2 else -0.22
			_inlay([Vector2(x, z + lift + 0.42), Vector2(x + 1, z - lift + 0.42), Vector2(x + 1, z - lift), Vector2(x, z + lift)], [Color("5f8d94"), Color("d8cdbb"), Color("b98f7c")][row])
	for x: float in [65.0, 67.0, 69.0, 71.0, 73.0, 75.0, 77.0, 91.0, 93.0, 95.0, 97.0, 99.0, 101.0]:
		_put("bollard", Vector2(x, -4.5), 0, 0.2)
	# Ropes lead to the ticket windows.
	var hall := Transform3D(Basis(Vector3.UP, -PI / 4 + PI), Vector3(CityLayout.STADIUM.x, 0.05, CityLayout.STADIUM.z) + Vector3(-1, 0, 1).normalized() * 20.6)
	var k := _city.at(hall.origin.x, hall.origin.z)
	for n in 5:
		var x := 3.4 - n * 1.7
		for step in 3:
			var foot := hall * Vector3(x, 0, -2.6 - step * 1.5)
			k.cylinder(Transform3D(Basis(), foot), 0.2, 0.16, 0.06, 8, INK)
			k.cylinder(Transform3D(Basis(), foot), 0.05, 0.05, 0.95, 6, gold)
			k.bead(foot + Vector3(0, 0.98, 0), 0.08, gold, true)
			if step > 0:
				var back := hall * Vector3(x, 0.86, -1.1 - step * 1.5)
				var mid := hall * Vector3(x, 0.68, -1.85 - step * 1.5)
				k.strut(back, mid, 0.06, 0.06, Color("c2503f"))
				k.strut(mid, foot + Vector3(0, 0.86, 0), 0.06, 0.06, Color("c2503f"))
	for line: Array in PENNANT_LINES:
		var last := Vector3.INF
		for i in line.size():
			var p: Vector2 = line[i]
			if not _claim(p, 0.2):
				continue
			var mast := Vector3(p.x, 0.05, p.y)
			var m := _city.at(p.x, p.y)
			m.cylinder(Transform3D(Basis(), mast), 0.2, 0.14, 0.4, 8, INK)
			m.cylinder(Transform3D(Basis(), mast), 0.08, 0.06, 5.6, 6, Color("d3dbe6"))
			m.bead(mast + Vector3(0, 5.65, 0), 0.13, gold)
			_city.solid_box(mast + Vector3(0, 1.4, 0), Vector3(0.2, 2.8, 0.2))
			var top := mast + Vector3(0, 5.4, 0)
			if last != Vector3.INF:
				_pennants(last, top)
			last = top
	_champion(Vector2(101.8, -11.6), gold)
	_tree_bed(Vector2(63.4, -20.5), ["blossom"])
	_tree_bed(Vector2(104.8, -18.5), ["blossom"])


## Flat piece of coloured paving, corners from the south-west one counter-clockwise seen from above.
func _inlay(p: Array[Vector2], col: Color) -> void:
	var k := _city.at(p[0].x, p[0].y)
	k.kind = CityMesh.PAVE
	k.quad(Vector3(p[0].x, 0.066, p[0].y), Vector3(p[1].x, 0.066, p[1].y), Vector3(p[2].x, 0.066, p[2].y), Vector3(p[3].x, 0.066, p[3].y), col)
	k.kind = CityMesh.PAINT
	_layout.inlay(PackedVector2Array(p), 0.066) # whoever stands on it is shown on it, not in it


## Sagging cord with small triangles in the colours of the cup.
func _pennants(a: Vector3, b: Vector3) -> void:
	_wire(a, b, 0.55)
	var k := _city.at((a.x + b.x) / 2, (a.z + b.z) / 2)
	var side := (b - a).normalized() * 0.2
	var count := int(a.distance_to(b) / 0.62)
	for i in range(1, count):
		var u := float(i) / count
		var p := a.lerp(b, u) - Vector3.UP * sin(u * PI) * 0.55
		var c: Color = [Color("2f8f98"), Color("fdf3dc"), Color("f0805f"), Color("ffb83d")][i % 4]
		var tip := p - Vector3(0, 0.46, 0)
		k.tri(p - side, tip, p + side, c)
		k.tri(p + side, tip, p - side, CityMesh.shade(c, -0.12))


## Stepped plinth with a bronze gear riding a wave.
func _champion(p: Vector2, gold: Color) -> void:
	if not _claim(p, 1.7):
		return
	var k := _city.at(p.x, p.y)
	var t := Transform3D(Basis(), Vector3(p.x, 0.05, p.y))
	k.kind = CityMesh.STONE
	k.box(t, 0, 0, 0, 3.0, 0.3, 3.0, Color("b9b3a9"))
	k.box(t, 0, 0.3, 0, 2.4, 0.3, 2.4, Color("ccc6bb"))
	k.box(t, 0, 0.6, 0, 1.6, 1.2, 1.6, Color("d6d0c4"))
	k.kind = CityMesh.PAINT
	k.box(t, 0, 1.8, 0, 1.8, 0.14, 1.8, INK)
	k.box(t, 0, 0.95, -0.84, 0.9, 0.5, 0.06, gold)
	k.box(t, 0, 0.95, 0.84, 0.9, 0.5, 0.06, gold)
	for i in 5:
		var h := 0.35 + 0.28 * i
		k.box(t, -0.64 + i * 0.32, 1.94, 0, 0.3, h, 0.9 - i * 0.1, CityMesh.shade(Color("2f8f98"), 0.06 * i))
		k.box(t, -0.64 + i * 0.32, 1.94 + h, 0, 0.32, 0.1, 0.94 - i * 0.1, Color("e4f3f1"))
	k.gear(t.translated(Vector3(-0.1, 3.75, 0)), 0.85, 10, 0.3, gold, Color("8a6234"))
	_city.solid_box(Vector3(p.x, 0.95, p.y), Vector3(2.6, 1.9, 2.6))


## Signals, pedestrian lights and street names at the zebra crossings; their landings stay open.
func _crossings() -> void:
	for c in CityLayout.crossings():
		var axis: Vector2 = c.axis
		for s: float in c.from:
			var out := axis * s
			var left := Vector2(-out.y, out.x)
			var yaw := atan2(-out.x, -out.y)
			var edge: Vector2 = c.at + out * (c.width / 2 + 0.4)
			var near := _beside_sign(edge + left * 4.75, axis)
			var far := _beside_sign(edge - left * 4.75, axis)
			if near != Vector2.INF and _free_corner(near) and _put("signal", near, yaw, 0.2):
				_blade(near, yaw, NAMES[c.road])
			if far != Vector2.INF and _free_corner(far):
				_put("walk_light", far, yaw + PI, 0.2)
		for s: float in [-1.0, 1.0]:
			var e: Vector2 = c.at + axis.orthogonal() * s * 5.4
			_taken.append(Vector3(e.x, e.y, c.width * 0.5 + 0.1))


func _free_corner(p: Vector2) -> bool:
	return not CityLayout.in_road(p, 0.3) and absf(CityLayout.canal_distance(p)) > 11.0 and not CityRail.covers(p, -0.6)


## Street-name plate on a signal pole, lettered on both sides.
func _blade(p: Vector2, yaw: float, word: String) -> void:
	var k := _city.at(p.x, p.y)
	var t := Transform3D(Basis(Vector3.UP, yaw + PI / 2), Vector3(p.x, 3.25, p.y)) * Transform3D(Basis(), Vector3(0.98, 0, 0))
	k.box(t, 0, 0, 0, 1.75, 0.4, 0.05, Color("24606e"))
	for turn: float in [0.0, PI]:
		k.fine().text(t * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0.2, -0.035)), word, 0.24, Color("fdf6e4"), 1.55)


## True and reserved when nothing important is within `r` of `p`.
## True where a pylon of the cable car comes down: no lid in the paving under its footing.
static func _under_pylon(p: Vector2) -> bool:
	for i in range(1, CityLayout.CABLE.size() - 1):
		if Vector2(CityLayout.CABLE[i].x, CityLayout.CABLE[i].z).distance_to(p) < 1.6:
			return true
	return false


func _claim(p: Vector2, r: float, walk := 0.75) -> bool:
	if _layout.near_point(p, r + 1.7) or _layout.in_lot(p, r * 0.6):
		return false
	# Nothing stands on a bridge: its deck is arched and has to stay open.
	for b in _layout.bridges:
		if absf(p.y - b.z) < b.width * 0.5 + r + 0.4 and absf(p.x - CityLayout.canal_x(b.z)) < b.half_length + r + 0.4:
			return false
	for t in _taken:
		if Vector2(t.x, t.y).distance_squared_to(p) < (t.z + r) * (t.z + r):
			return false
	if walk > 0.0 and _layout.near_walk(p, walk + r * 0.5):
		return false
	_taken.append(Vector3(p.x, p.y, r))
	return true


## Clutter that gives way when something already stands where it would go. Lamps, poles, kiosks and the like
## are set pieces: those stay, and the audit lists them when they clash.
## Masts of the forecourt, in the order their cords of pennants join them.
const PENNANT_LINES: Array = [[Vector2(78.6, 17.2), Vector2(78.6, 24.8), Vector2(78.6, 34.9)], [Vector2(81.6, 35.7), Vector2(90.0, 35.7), Vector2(98.4, 35.7), Vector2(105.4, 35.7)], [Vector2(105.6, 9.0), Vector2(105.6, 16.0), Vector2(105.6, 23.5), Vector2(105.6, 33.0)]]
const LOOSE: Array[String] = ["pots", "bike", "board", "emitter", "bins", "crate", "barrel", "planter", "vending", "charger", "laundry",
	"net_pile", "fish_crates", "traps", "buoys", "hand_cart", "drying_rack", "dinghy", "rope_coil", "anchor", "bush", "bot"]


## True when clutter of that kind put there would stand on a doorstep or on the way out of the door.
## Pots may flank a door; a bike may not lie across it, nor at the kerb right in front of it. `more` widens
## the berth for a prop that stands turned, whose corner reaches further along the wall than its length says.
func _on_doorstep(kind: String, p: Vector2, scale: float, more := 0.0) -> bool:
	var box := CityProps.footprint(kind)
	var reach := 0.45 + maxf(box.size.x, box.size.z) * 0.5 * scale + more
	# A bike across the way out blocks it even from the kerb. Pots keep off the mat and the step beyond it;
	# a planter or a charger in the kerb row does not block anyone.
	return _before_door(p, reach, {"bike": 2.9, "pots": 2.2}.get(kind, 1.7))


## True where the prop would stand in the crates a shop sets out on its pavement.
func _in_stall(kind: String, p: Vector2, scale: float) -> bool:
	var box := CityProps.footprint(kind)
	var reach := 0.2 + maxf(box.size.x, box.size.z) * 0.5 * scale
	for row in CityBuildings.stalls:
		var a := Vector2(row.x, row.y)
		var b := Vector2(row.z, row.w)
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < reach:
			return true
	return false


## True within `reach` metres to either side of the way out of a street door, up to `deep` metres ahead of it.
func _before_door(p: Vector2, reach: float, deep: float) -> bool:
	var cell := Vector2i(floori(p.x / 8.0), floori(p.y / 8.0))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for door: Vector4 in _doors.get(cell + Vector2i(dx, dz), []):
				var from := p - Vector2(door.x, door.y)
				var out := Vector2(door.z, door.w)
				var ahead := from.dot(out)
				if absf(from.dot(out.orthogonal())) < reach and ahead > -0.6 and ahead < deep:
					return true
	return false


func _put(kind: String, p: Vector2, yaw: float, r: float, scale := 1.0, tint := Color.WHITE) -> bool:
	var at := Vector3(p.x, 0.05, p.y)
	# The circle a caller reserves is a guess; the prop's own outline decides whether it fits.
	if kind in LOOSE and (_props.crowds(kind, at, yaw, scale) or _on_doorstep(kind, p, scale) or _in_stall(kind, p, scale)):
		return false
	if not _claim(p, r):
		return false
	_props.put(kind, at, yaw, scale, tint)
	# A model that reaches out to one side, like a charger with its pad, keeps that ground too.
	var stood := CityProps.stand(kind, at, yaw, scale)
	if not stood.is_empty() and (stood[0] as Vector2).distance_to(p) > 0.25:
		_taken.append(Vector3(stood[0].x, stood[0].y, minf(maxf(stood[1].x, stood[1].y), 0.8)))
	for seat: Array in SEATS.get(kind, []):
		_city.seats.append({"at": Transform3D(Basis(Vector3.UP, yaw), at).translated_local(seat[0]), "pose": seat[1]})
	return true


func _tree(p: Vector2, kinds: Array[String], low := 0.85, high := 1.25, r := 1.0, y := 0.05) -> bool:
	if not _claim(p, r):
		return false
	if _under_pennants(p):
		# The ground stays taken and the dice are still thrown, so the rest of the town falls as before.
		for i in 4:
			_rng.randf()
		return false
	var warm := _rng.randf()
	_props.tree(kinds[_rng.randi() % kinds.size()], Vector3(p.x, y, p.y), _rng.randf() * TAU, _rng.randf_range(low, high), Color(0.9 + warm * 0.15, 0.97 + warm * 0.05, 0.95 - warm * 0.1))
	return true


## True under the cords of pennants of the forecourt or the sign boards of an arcade, where a crown would
## grow through them.
func _under_pennants(p: Vector2) -> bool:
	for line: Array in PENNANT_LINES:
		for i in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < 2.7:
				return true
	for a: Rect2 in CityLayout.ARCADES:
		for x: float in [a.position.x - 0.2, a.end.x + 0.2]:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(x, a.position.y + 0.5), Vector2(x, a.end.y - 0.5))) < 3.0:
				return true
	return false


## `yaw` turns the bed with what it stands beside: square to the map, its corner would run into a kerb that is not.
## `wide` is its side, 1.7 m unless it has to fit a narrow walk.
func _tree_bed(p: Vector2, kinds: Array[String], size := 1.0, yaw := 0.0, wide := 1.7) -> void:
	if _tree(p, kinds, 0.85 * size, 1.25 * size):
		var k := _city.at(p.x, p.y)
		var fit := wide / 1.7
		var bed := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(fit, 1.0, fit)), Vector3(p.x, 0, p.y))
		for s: float in [-1.0, 1.0]:
			k.box(bed, 0, 0, s * 0.775, 1.7, 0.22, 0.15, Color("d6d4d3"))
			k.box(bed, s * 0.775, 0, 0, 0.15, 0.22, 1.4, Color("cbc9c9"))
		# Earth is tagged: brown paint without a tag turns into planks.
		k.kind = CityMesh.PLAIN
		var grated := (int(absf(p.x)) + int(absf(p.y))) % 2 == 1
		_flat(k, bed, Vector2.ZERO, Vector2(1.4, 1.4), 0.15, Color("35302f") if grated else Color("6d5549"))
		k.kind = CityMesh.PAINT
		if grated:
			_tree_grate(k.fine(), bed)
			return
		_loose_earth(k.fine(), bed)
		for i in 3:
			var a := i * 2.1 + p.x
			_props.put("tuft", Vector3(p.x + cos(a) * 0.45, 0.15, p.y + sin(a) * 0.45), a)


## Cast-iron grate over the bed: square rings of flat bar held by ribs, open round the trunk.
static func _tree_grate(f: CityMesh, bed: Transform3D) -> void:
	var iron := Color("6a7078")
	f.kind = CityMesh.PLAIN
	for ring: Vector2 in [Vector2(0.655, 0.09), Vector2(0.53, 0.07), Vector2(0.415, 0.07), Vector2(0.3, 0.07)]:
		for s: float in [-1.0, 1.0]:
			_flat(f, bed, Vector2(0, s * ring.x), Vector2(ring.x * 2 + ring.y, ring.y), 0.19, iron)
			_flat(f, bed, Vector2(s * ring.x, 0), Vector2(ring.y, ring.x * 2 - ring.y), 0.19, iron)
	for turn in 4:
		var quarter := bed * Transform3D(Basis(Vector3.UP, turn * PI / 2), Vector3.ZERO)
		_flat(f, quarter, Vector2(0, 0.48), Vector2(0.08, 0.36), 0.196, CityMesh.shade(iron, 0.12))
		_flat(f, quarter * Transform3D(Basis(Vector3.UP, PI / 4), Vector3.ZERO), Vector2(0, 0.64), Vector2(0.07, 0.52), 0.193, CityMesh.shade(iron, 0.12))
	f.kind = CityMesh.PAINT


## Raked earth: darker damp ground at the foot of the trunk, clods, pebbles and a few fallen leaves.
static func _loose_earth(f: CityMesh, bed: Transform3D) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(bed.origin)
	f.kind = CityMesh.PLAIN
	for n in 26:
		var a := n * 2.39996
		var r := 0.14 + 0.5 * sqrt((n + 0.5) / 26.0)
		var at := bed * Vector3(clampf(cos(a) * r * 1.15, -0.62, 0.62), 0.152 + n * 0.0004, clampf(sin(a) * r * 1.15, -0.62, 0.62))
		var tone: Color = [Color("594339"), Color("7f6555"), Color("594339"), Color("a79a8e"), Color("7f6555"), Color("8c9a4e")][n % 6]
		var size := dice.randf_range(0.05, 0.13) if n % 6 < 3 else dice.randf_range(0.03, 0.05)
		_flat(f, Transform3D(Basis(Vector3.UP, dice.randf() * TAU), at), Vector2.ZERO, Vector2(size * 1.7, size), 0.0, tone)
	f.kind = CityMesh.PAINT


## Face that lies on the ground, `size` across, its middle at `at`.
static func _flat(k: CityMesh, t: Transform3D, at: Vector2, size: Vector2, y: float, col: Color) -> void:
	var a := at - size / 2
	var b := at + size / 2
	k.quad(t * Vector3(a.x, y, b.y), t * Vector3(b.x, y, b.y), t * Vector3(b.x, y, a.y), t * Vector3(a.x, y, a.y), col)


func _hedge(p: Vector2, yaw: float) -> bool:
	if not _put("hedge_box", p, yaw, 1.15):
		return false
	_props.put("hedge", Vector3(p.x, 0.05, p.y), yaw)
	return true


## Tall slim things must not stand between a shop sign and the street.
func _hides_sign(p: Vector2) -> bool:
	for lot in _layout.lots:
		if lot.dressed_as() in ["house", "warehouse"]:
			continue
		var v := p - lot.front
		var out := v.dot(lot.facing)
		if out > 0.0 and out < 5.5 and absf(v.dot(lot.facing.orthogonal())) < lot.width * 0.5 - 0.75:
			return true
	return false


## Nearest spot along the kerb that leaves the signs free, or INF.
func _beside_sign(p: Vector2, along: Vector2) -> Vector2:
	for i in 13:
		var q := p + along * (0.4 * ((i + 1) / 2) * (1 if i % 2 else -1))
		# Nor does a post, a lamp or a trunk stand at the kerb straight ahead of a door.
		if not _hides_sign(q) and not _before_door(q, 1.3, 3.0):
			return q
	return Vector2.INF


func _plaza() -> void:
	var c := CityLayout.RING
	for i in 10:
		var a := TAU * (i + 0.5) / 10
		var p := c + Vector2(cos(a), sin(a)) * 11.6
		if i % 2 == 0:
			_put("bench", p, atan2(cos(a), sin(a)), 1.0)
		else:
			_hedge(p, atan2(cos(a), sin(a)))
	# Rooms around the ring: hedge walls, stepped seats, a kiosk and street furniture.
	for h: Vector3 in [Vector3(18.6, 41, PI / 2), Vector3(18.6, 44, PI / 2), Vector3(24.6, 45.5, PI / 2), Vector3(24.6, 42.5, PI / 2), Vector3(51.6, 47.4, PI / 2), Vector3(51.6, 50.2, PI / 2),
			Vector3(33.4, 59.0, 0), Vector3(36.2, 59.0, 0), Vector3(40.0, 59.0, 0), Vector3(43.0, 59.0, 0), Vector3(26.6, 58.9, 0), Vector3(52.0, 34.2, 0), Vector3(24.2, 36.6, 0)]:
		_hedge(Vector2(h.x, h.y), h.z)
	_put("tiers", Vector2(29.4, 55.2), 0, 1.5)
	_put("tiers", Vector2(47.0, 54.9), 0, 1.5)
	_put("kiosk", Vector2(50.6, 40.4), PI / 2, 1.3)
	_put("kiosk", Vector2(18.2, 56.6), -PI / 2, 1.3)
	# The machines by the canal back on to its railing, clear of the guide strip.
	for z: float in [48.4, 50.25]: # a machine is 1.56 wide with its key: this far apart the key clears the next one, and the capsules after them
		_put("vending", CityLayout.canal_offset(z, 7.15), -PI / 2, 0.5, 1.0, Color("e8b0a0") if z < 50 else Color.WHITE)
	_put("bins", CityLayout.canal_offset(45.1, 6.85), -PI / 2, 0.5) # beyond the pole of the wires
	for v: Vector3 in [Vector3(57.0, 56.4, PI / 2)]:
		_put("vending", Vector2(v.x, v.y), v.z, 0.5, 1.0, Color("e8b0a0") if v.y < 50 else Color.WHITE)
	for v: Vector3 in [Vector3(51.4, 53.0, 0.4), Vector3(31.6, 27.0, 0), Vector3(44.2, 27.0, 0)]:
		_put("bins", Vector2(v.x, v.y), v.z, 0.5)
	for i in 4:
		_put("bike", Vector2(22.6 + i * 0.9, 58.6), 0.1, 0.4, 1.0, [Color.WHITE, Color("e8a890"), Color("a8c8cc"), Color("e8d090")][i])
	for p: Vector2 in [Vector2(23, 55), Vector2(53, 55), Vector2(16.8, 38), Vector2(17.2, 46), Vector2(17.6, 54)]:
		_tree_bed(p, ["blossom", "tree_0", "tree_1"])
	for p: Vector2 in [Vector2(18.5, 34), Vector2(19, 50), Vector2(56.3, 41.8)]:
		_put("parasol", p, _rng.randf(), 1.3)
	# The lamps stand out in the square, a pace clear of the canopies and awnings along both fronts.
	for x: float in [18.9, 30.2, 42.75, 54.6]:
		_put("lamp", Vector2(x, 29.0), 0, 0.3)
		var south := _beside_sign(Vector2(x, 58.0), Vector2.RIGHT)
		if south != Vector2.INF:
			_put("lamp", south, 0, 0.3)
	for p: Vector2 in [Vector2(20.5, 41), Vector2(20.5, 43.5), Vector2(54.8, 44.8)]:
		_put("charger", p, PI / 2 if p.x < 30 else -PI / 2, 0.8)
	# Two delivery robots wait wherever the walks and the meeting points leave them room.
	for spot: Vector3 in [Vector3(27, 34, 0.8), Vector3(49.8, 56.4, -2.2)]:
		for step in 12:
			if _put("bot", Vector2(spot.x, spot.y) + Vector2.from_angle(step * 2.4) * (step * 0.5), spot.z, 0.5):
				break
	_holo(Vector2(30.6, 30.8), 1)
	_holo(Vector2(42.6, 31.0), 0)
	_holo(Vector2(54.6, 38.6), 2)
	_holo(Vector2(33, 57), 3)


func _holo(p: Vector2, icon: int, yaw := 0.0) -> bool:
	if not _put("emitter", p, yaw, 0.4):
		return false
	var tints: Array[Color] = [Color("2fd0e0"), Color("ff9a4a"), Color("7be06a"), Color("ff6f9a")]
	_props.put("holo_%d" % icon, Vector3(p.x, 0.1, p.y), yaw, 1.0, tints[icon])
	return true


func _light_string(a: Vector3, b: Vector3, count: int, sag := 1.1) -> void:
	var last := a
	for i in range(1, count + 1):
		var u := float(i) / count
		var p := a.lerp(b, u) - Vector3.UP * sin(u * PI) * sag
		_city.at(p.x, p.z).strut(last, p, 0.03, 0.03, INK)
		if i < count:
			_props.put("pendant", p - Vector3.UP * 0.6)
		last = p


func _canal_side() -> void:
	var z := -72.0
	var i := 0
	while z < 74.0:
		for s: float in [-1.0, 1.0]:
			var n := CityLayout.canal_normal(z)
			var yaw := atan2(-n.x * s, -n.y * s)
			var p := CityLayout.canal_offset(z, s * 7.4)
			var clear := true
			for b in _layout.bridges:
				clear = clear and absf(b.z - p.y) > b.width * 0.5 + 1.2
			if not clear:
				continue
			match (i + int(s)) % 5:
				# A sapling on the west walk leaves the mountain in sight from the bridge.
				# Between the kerb, whose edge is at 6.45 m, and the guide strip at 8.4 m: a quarter metre clear of each.
				0: _tree_bed(p, ["tree_0", "tree_2", "blossom"], 0.5 if s < 0 and absf(z - 16.4) < 1.0 else 1.0, yaw, 1.4)
				1: _put("lamp", CityLayout.canal_offset(z, s * 6.9), yaw + PI / 2, 0.3)
				2: _put("bench", CityLayout.canal_offset(z, s * 7.2), yaw + PI, 0.95)
				3:
					if i % 2:
						_hedge(CityLayout.canal_offset(z, s * 7.3), yaw)
					else:
						_put("planter", CityLayout.canal_offset(z, s * 7.0), yaw, 0.8)
				4: _bikes_on_rail(z, s, yaw)
		if i % 6 == 2:
			var side := 1.0 if i % 4 == 0 else -1.0
			var q := CityLayout.canal_offset(z, side * 4.6)
			var m := CityLayout.canal_normal(z)
			var ok := true
			for b in _layout.bridges:
				ok = ok and absf(b.z - q.y) > b.width * 0.5 + 3.5
			if ok:
				for id: String in ["punt", "rig_punt"]:
					_props.put(id, Vector3(q.x, CityLayout.WATER_Y, q.y), atan2(m.y, m.x) * -1.0, 1.0, [Color.WHITE, Color("a8e0e8"), Color("ffc9a8")][i % 3])
		for s: float in [-1.0, 1.0]:
			# Ivy spills over the canal walls in irregular patches.
			if sin(z * 0.31 + s * 1.7) > -0.25:
				var n := CityLayout.canal_normal(z)
				var clear := true
				for b in _layout.bridges:
					clear = clear and absf(b.z - z) > b.width * 0.5 + 2.0
				if clear:
					for step in 2:
						var q := CityLayout.canal_offset(z + step * 1.7, s * 5.98)
						var size := _rng.randf_range(1.0, 1.35)
						# The turn of the bank can carry a patch under a bridge, where the abutment and the pier stand.
						var open := true
						for bridge in _layout.bridges:
							open = open and absf(bridge.z - q.y) > bridge.width * 0.5 + 0.6
						if open:
							_props.put("ivy", Vector3(q.x, 0.02, q.y), atan2(-n.x * s, -n.y * s), size)
		z += 3.4
		i += 1


## Two bikes chained to the canal railing, nose to tail along it. Square to the rail a bike is longer than the
## strip between the kerb and the walking lane: it stood through the railing.
func _bikes_on_rail(z: float, s: float, yaw: float) -> void:
	for i in 2:
		var p := CityLayout.canal_offset(z + (i - 0.5) * 2.1, s * 6.8)
		var at := Vector3(p.x, 0.05, p.y)
		if not _props.crowds("bike", at, yaw + PI / 2) and _claim(p, 0.6):
			_props.put("bike", at, yaw + PI / 2 + (PI if i else 0.0), 1.0, [Color.WHITE, Color("ffc0a0"), Color("ffe49a"), Color("d8ffd0")][(i + absi(int(z))) % 4])


func _streets() -> void:
	var wires: Array[Array] = []
	for r in CityLayout.ROADS:
		var horizontal := r.size.x > r.size.y
		var length := r.size.x if horizontal else r.size.y
		var line: Array[Vector2] = []
		var at := 5.0
		var i := 0
		while at < length - 4.0:
			for s: float in [-1.0, 1.0]:
				var off := s * ((r.size.y if horizontal else r.size.x) / 2 + 0.65)
				var c := r.get_center()
				var p := Vector2(r.position.x + at, c.y + off) if horizontal else Vector2(c.x + off, r.position.y + at)
				var yaw := (0.0 if horizontal else PI / 2)
				var along := Vector2.RIGHT if horizontal else Vector2.DOWN
				if CityRail.covers(p, 0.3) and not horizontal and absf(p.x - r.get_center().x) < 1.0:
					continue
				if CityLayout.in_road(p, 0.3) or absf(CityLayout.canal_distance(p)) < 11.0 or CityLayout.QUAY.has_point(p):
					continue
				var slot := (i + (2 if s > 0 else 0)) % 6
				# The view from the forecourt to the stadium stays free of cables.
				if slot == 0 and CityLayout.FORECOURT.grow(3.0).has_point(p):
					slot = 5
				var tall := slot < 2 or (slot == 2 and s > 0)
				if tall:
					var q := _beside_sign(p, along)
					if q == Vector2.INF or CityLayout.in_road(q, 0.3):
						slot = 4
					else:
						p = q
				match slot:
					0:
						if s > 0 and _put("pole", p, yaw + PI / 2, 0.35):
							line.append(p)
						elif s < 0:
							_put("lamp", p, yaw + PI / 2, 0.3)
					# The side with the poles gets round trees kept low: the lowest wire sags to 6.2 m and a crown
					# of 6.9 m at 0.66 * 1.25 tops out at 5.7 m.
					1: _tree_bed(p + (Vector2(0, s * 0.3) if horizontal else Vector2(s * 0.3, 0)), ["tree_0", "tree_1", "tree_2", "tree_1" if s > 0 else "tall_0"], 0.66 if s > 0 else 1.0)
					2: _put("lamp" if s > 0 else "planter", p, yaw + (PI / 2 if s > 0 else 0.0), 0.5)
					3: _put("bike", p, yaw + PI / 2, 0.75, 1.0, [Color.WHITE, Color("ffb090"), Color("fff0a0")][i % 3])
					4:
						if i % 4 < 2:
							_hedge(p, yaw)
						else:
							_put("planter", p, yaw, 0.8)
					5:
						if i % 2:
							# Its pad lies along the kerb: across the pavement it hung over the gutter or covered the guide strip.
							_put("charger", p + (Vector2(0, s) if horizontal else Vector2(s, 0)) * 0.3, PI / 2 if horizontal else 0.0, 0.6)
						else:
							_put(["bollard", "post", "bot"][int(i / 2) % 3], p, yaw, 0.45)
			at += 4.0
			i += 1
		wires.append(line)
	# Wires over the canal side of the plaza frame the view to the shops.
	var gate: Array[Vector2] = []
	for p: Vector2 in [Vector2(14.6, 46.2), Vector2(14.6, 58.6)]:
		if _put("pole", p, 0.0, 0.35):
			gate.append(p)
	wires.append(gate)
	for line: Array[Vector2] in wires:
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			if a.distance_to(b) > 40.0 or CityLayout.FORECOURT.grow(3.0).has_point((a + b) / 2):
				continue
			var side := (b - a).normalized().orthogonal()
			for w: Vector2 in [Vector2(-0.9, 7.9), Vector2(-0.45, 7.9), Vector2(0.45, 7.9), Vector2(0.9, 7.9), Vector2(0.6, 6.95)]:
				_wire(Vector3(a.x + side.x * w.x, w.y, a.y + side.y * w.x), Vector3(b.x + side.x * w.x, w.y, b.y + side.y * w.x), 0.75)


func _wire(a: Vector3, b: Vector3, sag: float) -> void:
	var k := _city.at((a.x + b.x) / 2, (a.z + b.z) / 2)
	var last := a
	for i in range(1, 8):
		var u := i / 7.0
		var p := a.lerp(b, u) - Vector3.UP * sin(u * PI) * sag
		k.strut(last, p, 0.05, 0.05, INK)
		last = p


## True on the yellow guide strips of the avenues and the canal walks, which stay free to walk on.
func _on_guide(p: Vector2) -> bool:
	for r in CityLayout.ROADS:
		var c := r.get_center()
		if r.size.x > r.size.y and p.x > r.position.x and p.x < r.end.x and absf(absf(p.y - c.y) - 6.3) < 0.6:
			return true
	return absf(absf(CityLayout.canal_distance(p)) - 8.6) < 0.6


func _shop_fronts() -> void:
	for lot in _layout.lots:
		if lot.dressed_as() == "warehouse":
			continue
		var side := lot.facing.orthogonal()
		var yaw := atan2(-lot.facing.x, -lot.facing.y)
		var shop := lot.dressed_as() != "house"
		for s: float in [-1.0, 1.0]:
			var p := lot.front + lot.facing * 0.62 + side * s * (lot.width * 0.5 - 0.65)
			if CityLayout.in_road(p, 0.2):
				continue
			var by_wall := not _on_guide(p)
			if not by_wall:
				p = lot.front + lot.facing * 1.95 + side * s * (lot.width * 0.5 - 0.65)
			var roll := _rng.randf()
			if lot.kind in CityLayout.SHOPS:
				# Their pavement is laid out by hand; the second roll keeps the dice of the rest of the town in step.
				if roll < 0.85:
					_rng.randi()
				continue
			if shop and roll < 0.22:
				var tone := _rng.randi() % 4
				if lot.kind == "store" and CityInteriors.opens(lot) != 0:
					# A front that is seen into keeps nothing taller than its sill before it.
					_put("board", p + lot.facing * 0.3, yaw + (tone - 1.5) * 0.18, 0.35)
				else:
					# Its back stands clear of the sill of the shop window, which reaches 0.41 m out.
					_put("vending", p + lot.facing * (0.3 if by_wall else 0.0), yaw, 0.55, 1.0, [Color.WHITE, Color("ffb9a0"), Color("a5e0e4"), Color("ffe29a")][tone])
			elif shop and roll < 0.5:
				_put("board", p + lot.facing * 0.3, yaw + _rng.randf_range(-0.3, 0.3), 0.35)
			elif shop and roll < 0.62:
				_holo(p + lot.facing * 0.2, _rng.randi() % 4, yaw)
			elif roll < 0.85:
				# Turned a little, a corner of the set reaches back: before a shop it clears the sill as the machines do.
				var turned := yaw + _rng.randf_range(-0.2, 0.2)
				var stood := p + lot.facing * (0.3 if shop and by_wall else 0.0)
				if not _on_doorstep("pots", stood, 1.0, 0.2):
					_put("pots", stood, turned, 0.45)
			elif not shop:
				_put("bike", p + lot.facing * 0.1, yaw + PI / 2, 0.6)


func _park() -> void:
	var r := CityLayout.PARK
	var c := r.get_center()
	for i in 46:
		var p := r.position + Vector2(_rng.randf(), _rng.randf()) * r.size
		if CityGround.surface(p, _layout) == "grass":
			_tree(p, ["tree_0", "tree_1", "tree_2", "tall_1", "blossom"], 0.9, 1.5, 1.7)
	for i in 160:
		var p := r.position + Vector2(_rng.randf(), _rng.randf()) * r.size
		if CityGround.surface(p, _layout) == "grass":
			var turn := _rng.randf() * TAU
			var size := _rng.randf_range(0.8, 1.4)
			# Houses back on to the park: against their walls grass grows, not a bush two metres across.
			var bush := i % 5 == 0 and not _layout.near_point(p, 2.2) and not _layout.in_lot(p, 0.35 + size * 0.95)
			_props.put("bush" if bush else "tuft", Vector3(p.x, 0.05, p.y), turn, size)
	for i in 6:
		var a := TAU * i / 6 + 0.4
		_put("bench", c + Vector2(cos(a), sin(a)) * 7.0, atan2(-cos(a), -sin(a)) + PI, 0.9)
		_put("lamp", c + Vector2(cos(a + 0.5), sin(a + 0.5)) * 11.4, 0, 0.3)
	# Bell fountain in the middle.
	var k := _city.at(c.x, c.y)
	var t := Transform3D(Basis(), Vector3(c.x, 0.05, c.y))
	_fountain(k, t)
	_taken.append(Vector3(c.x, c.y, 3.4))
	_city.solid_box(Vector3(c.x, 1, c.y), Vector3(5.6, 2, 5.6))


## Stone basin of cut blocks under a bronze bowl. The bowl spills all round; the water below is darker towards the
## middle, breaks where the threads land and carries rings and glints of sky.
func _fountain(k: CityMesh, t: Transform3D) -> void:
	var f := k.fine()
	var blocks := 18
	var level := 0.44
	var foot := t.origin.y + level
	var stone := Color("c6c3c0")
	k.cylinder(t, 3.25, 3.22, 0.14, blocks, CityMesh.shade(stone, -0.2))
	for i in blocks:
		var u := Vector2.from_angle(TAU * i / blocks)
		var v := Vector2.from_angle(TAU * (i + 1) / blocks)
		var at := func(d: Vector2, r: float, y: float) -> Vector3: return t * Vector3(d.x * r, y, d.y * r)
		var tone := CityMesh.shade(stone, [0.0, -0.07, 0.05, -0.03, 0.08][i * 7 % 5])
		# Two courses, their joints staggered, then the coping with its nose and the wet inner face.
		var mid := (u + v).normalized() * cos(PI / blocks)
		k.quad(at.call(v, 3.08, 0.14), at.call(u, 3.08, 0.14), at.call(u, 3.06, 0.3), at.call(v, 3.06, 0.3), CityMesh.shade(tone, -0.06))
		k.quad(at.call(mid, 3.06, 0.3), at.call(u, 3.06, 0.3), at.call(u, 3.04, 0.46), at.call(mid, 3.04, 0.46), CityMesh.shade(tone, 0.02))
		k.quad(at.call(v, 3.06, 0.3), at.call(mid, 3.06, 0.3), at.call(mid, 3.04, 0.46), at.call(v, 3.04, 0.46), CityMesh.shade(tone, -0.1))
		k.quad(at.call(v, 3.16, 0.46), at.call(u, 3.16, 0.46), at.call(u, 3.16, 0.6), at.call(v, 3.16, 0.6), CityMesh.shade(tone, 0.06))
		k.quad(at.call(v, 3.16, 0.6), at.call(u, 3.16, 0.6), at.call(u, 2.62, 0.6), at.call(v, 2.62, 0.6), CityMesh.shade(tone, 0.12))
		k.quad(at.call(u, 2.62, 0.3), at.call(v, 2.62, 0.3), at.call(v, 2.62, 0.6), at.call(u, 2.62, 0.6), Color("8fa3a0"))
		if i % 3 != 1:
			k.drip(at.call(v, 3.1, 0.1), at.call(u, 3.1, 0.1), at.call(u, 3.075, 0.46), at.call(v, 3.075, 0.46), 0.45 + 0.2 * (i % 2))
		# The same water as the canal, so it moves; foam runs along the wall and where the threads fall.
		for ring: Array in [[0.0, 1.2, 0.3, 0.6], [1.2, 1.55, 0.95, 0.95], [1.55, 2.2, 0.3, 0.0], [2.2, 2.62, 0.0, 0.9]]:
			_city.water.foam_quad([at.call(v, ring[0], level), at.call(u, ring[0], level), at.call(u, ring[1], level), at.call(v, ring[1], level)], [ring[2], ring[2], ring[3], ring[3]])
	# Deep tone in the middle, broken rings spreading from it and slips of sky, all painted flat.
	f.kind = CityMesh.PLAIN
	for ring: Array in [[0.62, 0.05, 3, Color("d8f7f5")], [0.95, 0.04, 2, Color("8edfe2")], [1.78, 0.045, 3, Color("c4f1f0")], [2.12, 0.035, 2, Color("8edfe2")]]:
		for i in 24:
			if (i * 5 + int(ring[0] * 10.0)) % 7 < ring[2]:
				continue
			var a := Vector2.from_angle(TAU * i / 24.0)
			var b := Vector2.from_angle(TAU * (i + 1) / 24.0)
			var r: float = ring[0]
			var y := level + 0.012
			f.quad(t * Vector3(b.x * r, y, b.y * r), t * Vector3(a.x * r, y, a.y * r), t * Vector3(a.x * (r + ring[1]), y, a.y * (r + ring[1])), t * Vector3(b.x * (r + ring[1]), y, b.y * (r + ring[1])), ring[3])
	for n in 7:
		var a := n * 2.4 + 0.5
		_flat(f, t * Transform3D(Basis(Vector3.UP, 0.5), Vector3(cos(a) * 2.0, 0, sin(a) * 2.0)), Vector2.ZERO, Vector2(0.62 - 0.05 * n, 0.05), level + 0.016, Color("f4ffff"))
	f.kind = CityMesh.PAINT
	# Stem with its collars, and the bowl with a rolled lip.
	k.cylinder(t.translated(Vector3(0, 0.3, 0)), 0.62, 0.5, 0.35, 10, CityMesh.shade(stone, -0.1))
	k.cylinder(t.translated(Vector3(0, 0.65, 0)), 0.34, 0.26, 1.35, 10, Color("d2d0ce"))
	for y: float in [0.65, 1.3, 1.92]:
		k.cylinder(t.translated(Vector3(0, y, 0)), 0.4, 0.4, 0.09, 10, Color("b98a45"))
		k.under(t.translated(Vector3(0, y, 0)), 0.4, Color("b98a45"), 10)
	k.cylinder(t.translated(Vector3(0, 2.05, 0)), 0.3, 1.22, 0.38, 14, Color("d9a854"))
	k.cylinder(t.translated(Vector3(0, 2.43, 0)), 1.32, 1.32, 0.08, 14, Color("e8c071"))
	k.under(t.translated(Vector3(0, 2.43, 0)), 1.32, Color("e8c071"), 14)
	f.kind = CityMesh.PLAIN
	f.cylinder(t.translated(Vector3(0, 2.44, 0)), 1.16, 1.16, 0.078, 14, Color("7fd3d8"))
	f.cylinder(t.translated(Vector3(0, 2.45, 0)), 0.52, 0.52, 0.074, 10, Color("c9f2f1"))
	# Threads of water off the lip: they lean out, thin as they fall and end in a burst of foam.
	for i in 22:
		var u := Vector2.from_angle(TAU * (i + 0.3 * (i % 2)) / 22.0)
		var side := Vector3(-u.y, 0, u.x)
		var out := Vector3(u.x, 0, u.y)
		var wide := 0.022 + 0.02 * (i * 5 % 4)
		var last := t * (out * 1.3 + Vector3(0, 2.5, 0))
		for n in 3:
			var fall := (n + 1) / 3.0
			var next := t * (out * (1.3 + 0.12 * sqrt(fall)) + Vector3(0, lerpf(2.5, level, fall * fall), 0))
			var a := side * wide * (1.0 - n * 0.2)
			var b := side * wide * (0.8 - n * 0.2)
			var high: Color = [Color("d9f3f3"), Color("9fd6db"), Color("aadde0")][n]
			var low: Color = [Color("9fd6db"), Color("aadde0"), Color("e9fbfb")][n]
			f.quad2(next - b, next + b, last + a, last - a, low, high)
			CityProps._ink_last(f, 0, 0)
			f.quad2(next + b, next - b, last - a, last + a, low, high)
			CityProps._ink_last(f, 0, 0)
			last = next
		var splash := Transform3D(Basis(Vector3.UP, i * 0.9), Vector3(last.x, foot + 0.014, last.z))
		_flat(f, splash, Vector2.ZERO, Vector2(0.3, 0.2), 0.0, Color("f4ffff"))
		_flat(f, splash.rotated_local(Vector3.UP, 0.8), Vector2.ZERO, Vector2(0.28, 0.16), 0.004, Color("d8f7f5"))
	f.kind = CityMesh.PAINT
	k.wind_key(t.translated(Vector3(0, 2.4, 0)), 1.7, Color("d9a854"))


func _quay() -> void:
	for at in CityLandmarks.CRANES:
		var x := at.x
		CityLandmarks.crane(_city.at(x, 84), at, PI + (x * 0.01), [Color("e2543b"), Color("f2b33d"), Color("2f8f98")][int(absf(x)) % 3])
		_taken.append(Vector3(x, 84.4, 3.2))
		for rail: Vector2 in [Vector2(-3.4, -2.2), Vector2(3.4, -2.2), Vector2(-3.4, 2.2), Vector2(3.4, 2.2)]:
			_taken.append(Vector3(x + rail.x, 84.4 + rail.y, 1.3)) # its rails run past the legs
		# Only the legs on their bogies stand in the way: people walk through between them.
		for side: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_city.solid_box(at + Vector3(side.x * 2.2, 0.4, side.y * 2.2), Vector3(1.24, 0.8, 0.56))
			_city.solid_box(at + Vector3(side.x * 2.08, 2.0, side.y * 2.08), Vector3(0.62, 4.0, 0.62))
	for i in 34:
		var p := Vector2(_rng.randf_range(-112, -20), _rng.randf_range(77.5, 90.5))
		if _claim(p, 0.8):
			for n in 1 + _rng.randi() % 3:
				_props.put("crate", Vector3(p.x + (n % 2) * 0.1, 0.05 + n * 0.97, p.y), _rng.randf() * 0.5, 1.0, [Color.WHITE, Color("c8f0f0"), Color("ffd0b0")][_rng.randi() % 3])
	for i in 22:
		var spot := Vector2(_rng.randf_range(-112, 60), _rng.randf_range(78, 90))
		# Not on the kerb of the canal mouth, which stands a step above the quay.
		if absf(spot.x - CityLayout.canal_x(spot.y)) > 8.0:
			_put("barrel", spot, 0, 0.45, 1.0, [Color.WHITE, Color("ffc0a0"), Color("b0e4ea")][i % 3])
	var bollards: Array[float] = []
	for x in range(-114, 82, 6):
		if absf(x - CityLayout.canal_x(91)) > 9.0 and _put("bollard", Vector2(x, 91.0), 0, 0.3):
			bollards.append(x)
	for x in range(18, 112, 9):
		_put("lamp", Vector2(x, 90.6), 0, 0.3)
		_put("bench", Vector2(x + 4.5, 89.8), 0, 0.95)
	for x in range(20, 80, 12):
		_tree_bed(Vector2(x, 78.6), ["pine_0", "tree_1", "pine_1"])
	var spots: Array[Vector3] = [Vector3(-85.6, 100, 0.1), Vector3(-72.2, 104, 3.1), Vector3(-37.4, 101, 0.0), Vector3(-24.5, 107, 3.2), Vector3(-52, 97, 1.6), Vector3(26, 97, 1.5), Vector3(45, 98, 1.7), Vector3(62, 97, -1.5), Vector3(10, 118, 0.8), Vector3(-60, 128, 2.2), Vector3(52, 126, 1.0)]
	var tints: Array[Color] = [Color.WHITE, Color("bfe8ee"), Color("ffd8b8"), Color("d6f0c8")]
	var fleet: Array[String] = ["boat", "boat", "boat_skiff", "boat", "boat", "boat_sail", "boat", "boat_skiff", "boat_sail", "boat", "boat_sail"]
	for i in spots.size():
		var at := Vector3(spots[i].x, CityLayout.WATER_Y, spots[i].y)
		var size := 1.0 + (i % 3) * 0.15
		_props.put(fleet[i], at, spots[i].z, size, tints[i % 4])
		_props.put("rig_" + fleet[i].trim_prefix("boat_"), at, spots[i].z, size, tints[i % 4])
		_moor(Transform3D(Basis(Vector3.UP, spots[i].z).scaled(Vector3.ONE * size), at), fleet[i], bollards)
	for i in 9:
		var a := i * 1.3
		var p := Vector2(CityLayout.LIGHTHOUSE.x, CityLayout.LIGHTHOUSE.z) + Vector2(cos(a), sin(a)) * 13.5
		if CityLayout.PROMONTORY.grow(-1.5).has_point(p) and p.y > 100:
			_tree(p, ["pine_0", "pine_1"], 0.8, 1.1)
	for i in 60:
		var p := CityLayout.PROMONTORY.position + Vector2(_rng.randf(), _rng.randf()) * CityLayout.PROMONTORY.size
		# Where somebody stands, the grass stays open; nothing grows out of the stone foot of the tower or of a pier, and a
		# bush keeps a pace from both.
		var foot := p.distance_to(Vector2(CityLayout.LIGHTHOUSE.x, CityLayout.LIGHTHOUSE.z)) - CityLandmarks.LIGHTHOUSE_FOOT
		for pier in CityRail.piers: # the viaduct lands on this grass too
			foot = minf(foot, p.distance_to(pier) - 1.4)
		if absf(p.x - CityLayout.LIGHTHOUSE.x) > 3.4 and not _layout.near_point(p, 2.2) and foot > 0.3:
			_props.put("tuft" if i % 4 or foot < 1.3 else "bush", Vector3(p.x, 0.05, p.y), i, 1.1)
	# Fish crates and nets strung on the piers' heads are kept low and off-centre.
	for pier in CityLayout.PIERS:
		for i in 4:
			_props.put("crate" if i % 2 else "barrel", Vector3(pier.position.x + 1.25, 0.07, pier.position.y + 5 + i * 5), i * 0.4, 0.9) # clear of the pile heads
		_props.put("rope_coil", Vector3(pier.end.x - 0.9, 0.07, pier.end.y - 1.0), 0.6)
		_props.put("traps", Vector3(pier.position.x + 1.1, 0.07, pier.end.y - 1.2), PI * 0.5)
	# Working gear: thick by the warehouses, only small things between the benches of the promenade.
	for item: Array in [
			["dinghy", -108, 79.2, 1.5, 1.7], ["traps", -104.4, 88.6, 0.2, 1.0], ["net_pile", -100.6, 88.7, 0.1, 1.15], ["rope_coil", -90.4, 90.0, 0.0, 0.5],
			["drying_rack", -89.5, 79.0, 0.06, 1.5], ["ring_post", -83.8, 90.4, 0.0, 0.4], ["fish_crates", -86.6, 88.6, 0.3, 0.8], ["hand_cart", -73.2, 87.6, 2.3, 1.2],
			["buoys", -73.6, 90.0, 0.4, 0.8], ["net_pile", -68.0, 88.8, -0.2, 1.15], ["traps", -57.4, 88.8, -0.3, 1.0], ["dinghy", -54.0, 79.2, 1.66, 1.7],
			["rope_coil", -50.4, 90.0, 0.8, 0.5], ["fish_crates", -47.6, 88.6, -0.2, 0.8], ["drying_rack", -44.0, 79.0, -0.05, 1.5], ["net_pile", -38.6, 88.6, 0.3, 1.15],
			["fish_crates", -36.0, 88.4, 1.4, 0.8], ["ring_post", -26.2, 90.4, 0.0, 0.4], ["buoys", -24.6, 89.0, 1.2, 0.8], ["hand_cart", -40.0, 80.6, 0.9, 1.2],
			["traps", -21.0, 89.0, 0.4, 1.0], ["anchor", 13.4, 88.4, 0.25, 1.0], ["ring_post", 15.6, 90.4, 0.0, 0.4], ["traps", 29.0, 89.4, 0.15, 1.0],
			["net_pile", 38.2, 89.2, 0.1, 1.15], ["buoys", 43.0, 89.6, 0.5, 0.8], ["fish_crates", 47.2, 89.4, 0.1, 0.8], ["hand_cart", 54.0, 87.6, 1.7, 1.6],
			["rope_coil", 60.8, 89.9, 0.3, 0.5], ["ring_post", 65.2, 90.4, 0.0, 0.4], ["drying_rack", 74.0, 88.8, 0.0, 1.4]]:
		# Crates may already stand there; the gear then settles a few steps along or further in.
		for step in 24:
			var shift := Vector2(ceilf((step % 8) * 0.5) * (1.3 if step % 2 else -1.3), (step / 8) * -1.5)
			if _put(item[0], Vector2(item[1], item[2]) + shift, item[3], item[4]):
				break


## Every boat is made fast: with two slack lines to the bollards that stand on the quay when it lies along it, to
## the piles of a pier within reach, and otherwise to a buoy of its own out in the bay.
func _moor(t: Transform3D, kind: String, bollards: Array[float]) -> void:
	var cleats := CityBoats.cleats(kind)
	if t.origin.z >= 99.0:
		for pier in CityLayout.PIERS:
			var off := t.origin.x - pier.get_center().x
			if t.origin.z < pier.end.y and absf(off) < pier.size.x / 2 + 9.0:
				_moor_to_pier(t, cleats, pier, signf(off))
				return
		_moor_to_buoy(t, cleats[0])
		return
	var free := bollards.duplicate()
	for cleat in cleats:
		var from := t * cleat
		var want := from.x + signf(from.x - t.origin.x) * 1.5
		var x: float = free[0]
		for bollard: float in free:
			if absf(bollard - want) < absf(x - want):
				x = bollard
		free.erase(x) # a bollard takes one line of a boat
		_city.fitted.append_array([from, Vector3(x, 0.4, 91.0)])
		# The line runs over the kerb through an iron fairlead before it reaches the bollard.
		var kerb := Vector3(lerpf(x, from.x, 0.22), 0.36, 92.0)
		var chunk := _city.at(x, 91)
		chunk.box(Transform3D(Basis(), kerb), 0, -0.07, 0, 0.42, 0.05, 0.24, CityBoats.INK)
		for side: float in [-1.0, 1.0]:
			chunk.ball(Transform3D(Basis(), kerb + Vector3(side * 0.12, 0.02, 0)), Vector3(0.05, 0.08, 0.08), 6, 4, CityBoats.INK)
		var k := chunk.fine()
		CityBoats.rope(k, from, kerb, 0.2, 6, 0.022, CityBoats.ROPE)
		CityBoats.rope(k, kerb, Vector3(x, 0.4, 91.0), 0.0, 1, 0.022, CityBoats.ROPE)


## Bow and stern lines to two piles of the pier's near side, each with a turn round its pile.
func _moor_to_pier(t: Transform3D, cleats: Array[Vector3], pier: Rect2, side: float) -> void:
	var k := _city.at(t.origin.x, t.origin.z).fine()
	var last := -1
	for cleat in cleats:
		var from := t * cleat
		var i := clampi(roundi((from.z - pier.position.y - CityGround.PILE_FIRST) / CityGround.PILE_GAP), 0, CityGround.PILES - 1)
		if i == last:
			i += 1 if i < CityGround.PILES - 1 else -1
		last = i
		var pile := Vector3(pier.get_center().x + side * (pier.size.x / 2 - CityGround.PILE_INSET), 0.44, pier.position.y + CityGround.PILE_FIRST + i * CityGround.PILE_GAP)
		k.cylinder(Transform3D(Basis(), pile), 0.275, 0.262, 0.11, 7, CityBoats.ROPE, false)
		_city.fitted.append(from)
		CityBoats.rope(k, from, pile + Vector3(side * 0.26, 0.05, 0), 0.24, 6, 0.022, CityBoats.ROPE)


## A mooring buoy off the bow, riding on the chain of a sinker nobody sees, and the line that holds the boat to it.
func _moor_to_buoy(t: Transform3D, cleat: Vector3) -> void:
	var bow := t * cleat
	_city.fitted.append(bow)
	var ahead := Vector3(bow.x - t.origin.x, 0, bow.z - t.origin.z).normalized()
	var at := Vector3(bow.x, CityLayout.WATER_Y, bow.z) + ahead * 3.2
	var k := _city.at(at.x, at.z)
	k.ball(Transform3D(Basis(), at + Vector3(0, 0.1, 0)), Vector3(0.48, 0.4, 0.48), 9, 6, CityMesh.shade(CityBoats.CORAL, -0.2), CityBoats.CORAL)
	k.cylinder(Transform3D(Basis(), at + Vector3(0, 0.12, 0)), 0.492, 0.47, 0.12, 9, CityBoats.CREAM, false)
	k.cylinder(Transform3D(Basis(), at + Vector3(0, 0.46, 0)), 0.09, 0.06, 0.16, 6, CityBoats.INK)
	var f := k.fine()
	CityBoats.rope(f, bow, at + Vector3(0, 0.58, 0), 0.22, 6, 0.022, CityBoats.ROPE)
	f.ball(Transform3D(Basis(), at + Vector3(0, 0.6, 0)), Vector3(0.07, 0.07, 0.07), 6, 4, CityBoats.ROPE)


func _arcades() -> void:
	for a in CityLayout.ARCADES:
		var posts: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
		for lot in _layout.lots:
			for side in 2:
				if absf(lot.front.y - (a.position.y if side == 0 else a.end.y)) < 0.1 and lot.front.x > a.position.x and lot.front.x < a.end.x:
					posts[side].append(lot.front.x + lot.width * 0.5 + 0.12)
		for column in CityLandmarks.arcade(_city.at(a.get_center().x, a.get_center().y), a, posts):
			_city.solid_box(column + Vector3(0, 1.5, 0), Vector3(0.34, 3.0, 0.34))
		var x := a.position.x + 5.0
		var i := 0
		while x < a.end.x - 2.0:
			_put(["planter", "bench"][i % 2], Vector2(x, 30.0), 0, 0.3)
			_light_string(Vector3(x, 5.4, a.position.y + 0.5), Vector3(x, 5.4, a.end.y - 0.5), 3, 0.25)
			x += 7.0
			i += 1
		for n in 3:
			_holo(Vector2(a.position.x + 8.5 + n * 14.0, 30.0), (n + 1) % 4, PI / 2)


func _hill() -> void:
	for i in 520:
		var p := Vector2(_rng.randf_range(-235, 235), _rng.randf_range(-190, 74))
		if absf(p.x) < 134 and p.y > -86:
			continue
		if p.y > -84 and absf(p.x) < 150 and i % 2:
			continue
		var y := CityLayout.hill_y(p)
		# A crown is several metres wide: none under the viaduct, where it would grow through the beams.
		if Rect2(3, -128, 34, 60).has_point(p) or Vector2(-66, -106).distance_to(p) < 9 or y < 0.3 or CityRail.covers(p, 4.0):
			continue
		var kinds: Array[String] = ["hill_0", "hill_1", "hill_2"]
		if _claim(p, 1.6, 0.0):
			# Crowns only: sink them so they rest on the slope.
			var size := _rng.randf_range(1.2, 2.1)
			_props.put(kinds[i % 3], Vector3(p.x, y - 2.3 * size, p.y), i, size)
	for at in CityLandmarks.stair_lanterns():
		_props.put("stone_lamp", at)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			_props.put("stone_lamp", Vector3(CityLayout.STAIR_X + s * 6.0, CityLayout.PLATEAU_Y, -103 - i * 3.6))
		for i in 4:
			_props.tree(["pine_0", "blossom", "pine_1", "tree_0"][i], Vector3(20 + s * (10.5 + (i % 2) * 1.4), CityLayout.PLATEAU_Y, -103.5 - i * 6.0), i * 1.7 + s, 1.15)
		_props.put("bench", Vector3(20 + s * 9.0, CityLayout.PLATEAU_Y, -105.5), -s * PI / 2)
	for i in 90:
		var p := Vector2(_rng.randf_range(4, 36), _rng.randf_range(-100, -84))
		if absf(p.x - 20) > 5.2:
			var kind := "bush" if i % 2 else "tuft"
			var at := Vector3(p.x, CityLayout.hill_y(p) - 0.05, p.y)
			var size := _rng.randf_range(1.0, 1.8)
			if not _props.crowds(kind, at, i, size):
				_props.put(kind, at, i, size)


func _yards() -> void:
	# Creepers climb some exposed side walls.
	for lot in _layout.lots:
		for s: float in [-1.0, 1.0]:
			var out := lot.facing.orthogonal() * s
			var wall := CityWalls.along(lot.center() + out * (lot.width * 0.5), out)
			var grown: Array[Rect2] = []
			for i in 3:
				var p := lot.center() + out * (lot.width * 0.5 + 0.02) + lot.facing * (lot.depth * (0.32 - i * 0.24))
				if _rng.randf() < 0.45 or _layout.in_lot(p + out * 0.8) or _layout.in_lot(p + out * 1.6):
					continue
				var top := _rng.randf_range(2.4, 5.4)
				# The wall behind an escape stair is kept clear, after the dice are thrown.
				if CityBuildings.escapes.any(func(e: Vector3) -> bool:
						var from := p - Vector2(e.x, e.y)
						return absf(from.dot(out)) < 0.3 and from.length() < e.z * 0.5 + 0.3):
					continue
				if wall:
					_creeper(wall, p, out, top + 0.6, grown)
			if wall:
				wall.taken.append_array(grown)
	for i in 420:
		var p := Vector2(_rng.randf_range(-106, 106), _rng.randf_range(-60, 74))
		if CityLayout.PARK.has_point(p) or CityGround.surface(p, _layout) != "grass" or _layout.in_lot(p, 1.0):
			continue
		if i % 3 == 0:
			_tree(p, ["tree_0", "tree_1", "tall_0", "tall_1"], 0.9, 1.3, 1.8)
		elif _claim(p, 0.6):
			# A bush is close to two metres across: the bigger it is, the further from a wall it grows.
			var size := _rng.randf_range(0.9, 1.6)
			if not _layout.in_lot(p, 0.35 + size * 0.95):
				_props.put("bush", Vector3(p.x, 0.05, p.y), i, size)


## Plants a creeper on a side wall near `p`, as tall as wanted or lower, where it covers no window, machine or pipe.
## Which plant it is and how large come from its place, so neighbours differ. Two may grow into each other, not on
## the same root.
func _creeper(wall: CityWalls.Wall, p: Vector2, out: Vector2, wanted: float, grown: Array[Rect2]) -> void:
	var near := (wall.at.affine_inverse() * Vector3(p.x, 0, p.y)).x
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([p, wanted])
	# Where no plant of full size fits between the windows, a slimmer one may.
	var kinds := CityFlora.CREEPERS.size()
	for i in kinds * 2:
		var n := kinds - 1 - i % kinds
		var size := dice.randf_range(0.86, 1.12) * (1.0 if i < kinds else 0.78)
		var high := CityFlora.CREEPERS[n] * size
		if high > minf(wanted + 0.7, wall.top - 0.3):
			continue
		var half := 1.2 * size
		for step in 24:
			var x := near + step * 0.15 * (1 if step % 2 else -1)
			var spot := Rect2(x - half, 0.0, half * 2.0, high)
			var ahead := wall.at * Vector3(x, 0, -1.6)
			if absf(x) + half > wall.half - 0.1 or _layout.in_lot(Vector2(ahead.x, ahead.z)) or not wall.bare(spot) or grown.any(func(r: Rect2) -> bool: return absf(r.get_center().x - x) < 1.3):
				continue
			grown.append(spot)
			_props.put("creeper_%d" % n, wall.at * Vector3(x, high + 0.04, -0.03), atan2(out.x, out.y), size)
			return


## Paved space behind the buildings: sheds, washing lines, bike stands and vegetable beds.
func _back_lots() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = CityLayout.SEED + 7
	for lot in _layout.lots:
		var side := lot.facing.orthogonal()
		var yaw := atan2(lot.facing.x, lot.facing.y)
		for s: float in [-0.25, 0.25]:
			var p := lot.front - lot.facing * (lot.depth + 1.0) + side * lot.width * s
			if CityGround.surface(p - lot.facing * 0.6, _layout) not in ["yard", "grass"] or _layout.in_lot(p, 0.8) or absf(p.x) > 118.0:
				continue
			match rng.randi() % 7:
				0: _store(p, yaw, rng.randi() % 3)
				1, 2: _put("laundry", p - lot.facing * 0.5, yaw, 1.3)
				3:
					for n in 3:
						_put("bike", p + side * (n - 1) * 0.75, yaw, 0.35, 1.0, [Color.WHITE, Color("ffb090"), Color("fff0a0")][n])
				4: _put("bed", p, yaw, 1.1)
				5: _put("planter", p, yaw, 0.8)
				6: _put("crate", p, rng.randf(), 0.7)
	for i in 360:
		var p := Vector2(rng.randf_range(-104, 104), rng.randf_range(-58, 72))
		if CityLayout.PARK.has_point(p) or CityGround.surface(p, _layout) != "yard" or _layout.in_lot(p, 1.6):
			continue
		if i % 4 == 0:
			_put("bed", p, PI / 2 * (i % 2), 1.2)
		elif i % 4 == 1:
			_tree_bed(p, ["tree_1", "tall_0", "blossom"])
		else:
			_put(["laundry", "planter"][i % 2], p, PI / 2 * (rng.randi() % 2), 1.3)


## What a house keeps behind it, taking turns by where the last ones stand: the old shed, a lean-to with firewood
## or a glasshouse. The two that are not the shed are baked, so they cost no draw.
func _store(p: Vector2, yaw: float, tint: int) -> void:
	var near := {}
	for at in _stores:
		near[at.z] = minf(near.get(at.z, INF), Vector2(at.x, at.y).distance_to(p))
	var kind := 0
	for n in 3:
		var turn := (tint + n) % 3
		if n == 0 or near.get(float(turn), INF) > near.get(float(kind), INF):
			kind = turn
	var stood := false
	if kind == 0:
		stood = _put("shed", p, yaw, 1.2, 1.0, [Color.WHITE, Color("c4d8d8"), Color("e6c8a8")][tint])
	elif _claim(p, 1.2):
		var size := Vector3(2.1, 1.9, 1.3)
		_bake(["", "lean_to", "glasshouse"][kind], p, yaw, size)
		_props.hold(p, Vector2(size.x, size.z) / 2, yaw, 0.05, 1.95)
		stood = true
	if stood:
		_stores.append(Vector3(p.x, p.y, kind))


## Street kit baked at `p`, the common pieces among the fine trim that is dropped far away; `size` is the footprint and height of its collision, zero for none.
func _bake(id: String, p: Vector2, yaw: float, size := Vector3.ZERO, y := 0.05) -> void:
	var k := _city.at(p.x, p.y)
	var t := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, y, p.y))
	(k if id in ["capsules", "tools", "cart", "lean_to", "glasshouse"] else k.fine()).add(CityProps.kit(id), t)
	if size != Vector3.ZERO:
		k.contact(Vector3(p.x, y + 0.02, p.y), maxf(size.x, size.z) * 0.62 + 0.12, 0.65)
		_city.solid_box(t.origin + Vector3(0, size.y / 2, 0), size, t.basis)


## What each named shop keeps on the pavement, away from its windows: [thing, local x, metres out, turn].
func _shop_yards() -> void:
	var yards := {
		"workshop": [["tools", 0.98, 0.55, 0.0], ["cart", -1.25, 0.6, 0.25]],
		"bazaar": [["capsules", 6.8, 2.0, 0.0], ["board", 1.9, 1.5, 0.2]],
		"boutique": [["pots", 1.3, 0.8, 0.0], ["pots", -1.3, 0.8, PI]],
		"clinic": [["planter", -3.9, 0.75, 0.0], ["pots", 4.6, 0.6, 0.0]],
		"ramen": [["board", -4.6, 2.3, 0.3], ["pots", 4.75, 1.5, 0.0]],
	}
	var sizes := {"tools": Vector3(0.8, 0.9, 0.5), "cart": Vector3(0.6, 1.1, 0.6), "capsules": Vector3(1.0, 1.5, 0.44)}
	for lot in _layout.lots:
		var t := lot.transform()
		for item: Array in yards.get(lot.kind, []):
			var at: Vector3 = t * Vector3(item[1], 0, -item[2])
			var p := Vector2(at.x, at.z)
			var yaw: float = t.basis.get_euler().y + item[3]
			if sizes.has(item[0]):
				if _claim(p, 0.25):
					_bake(item[0], p, yaw, sizes[item[0]])
			else:
				_put(item[0], p, yaw, 0.35)


## Last touches where they make sense: rails by the crossings, racks with bikes, boxes at the kerb, lids in the
## paving and banners on the lamps. Placed last with its own dice, so nothing else in town moves.
func _street_kit() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = CityLayout.SEED + 19
	for c in CityLayout.crossings():
		var axis: Vector2 = c.axis
		for s: float in c.from:
			for side: float in [-1.0, 1.0]:
				var across := axis.orthogonal() * side
				for n in 2:
					var p: Vector2 = c.at + axis * s * (c.width / 2 + 2.0 + n * 2.0) + across * 4.6
					# The circle it claims is shorter than the rail: its ends are held clear of what stands there.
					var yaw := atan2(-axis.y, axis.x)
					if _free_corner(p) and not _hides_sign(p) and not _props.crowds_box(p, Vector2(1.2, 0.25), yaw, 0.05, 1.0) and _claim(p, 0.75, 0.3):
						_bake("guard", p, yaw, Vector3(2.0, 0.95, 0.12))
	for r in CityLayout.ROADS:
		var across := r.size.x > r.size.y
		var length := r.size.x if across else r.size.y
		var half := (r.size.y if across else r.size.x) / 2
		var at := 3.0
		while at < length:
			for s: float in [-1.0, 1.0]:
				var out := Vector2(0, s) if across else Vector2(s, 0)
				var mid := Vector2(r.position.x + at, r.get_center().y) if across else Vector2(r.get_center().x, r.position.y + at)
				var p := mid + out * (half + 0.55)
				var yaw := atan2(-out.x, -out.y) + PI
				if not _free_corner(p) or CityLayout.QUAY.has_point(p) or _layout.ground_y(p) > 0.02:
					continue
				var roll := rng.randi() % 9
				match roll:
					0, 1:
						if _claim(p, 0.45):
							_bake("hydrant", p, yaw, Vector3(0.34, 0.75, 0.34))
					2, 3:
						if _claim(p, 0.6):
							_kerb_box(p, yaw + PI)
					4:
						if _claim(p, 0.4):
							_bake("papers", p, yaw + PI, Vector3(0.5, 1.1, 0.4))
					5, 6:
						var q := mid + out * (half + 1.35)
						if not CityLayout.in_road(q, 0.5) and not _layout.in_lot(q, 0.4) and not _by_crossing(q) and not _under_pylon(q):
							_bake("cover", q, 0.0, Vector3.ZERO, 0.052)
			at += 5.3
	for spot: Array in [[CityLayout.canal_offset(51.8, 6.85), -PI / 2], [Vector2(56.6, 58.2), PI / 2]]:
		if _claim(spot[0], 0.6):
			_bake("capsules", spot[0], spot[1], Vector3(1.0, 1.5, 0.44))
	for spot: Vector3 in [Vector3(22.6, 50.6, PI / 2), Vector3(37.8, 57.0, 0.0)]:
		_put("bench", Vector2(spot.x, spot.y), spot.z, 0.8)
	_banners()


## The box at the kerb: a junction box of the mains, except round the stadium, where each place in the row has
## a thing of its own and a cabinet comes back only once in seven.
func _kerb_box(p: Vector2, yaw: float) -> void:
	if p.distance_to(Vector2(CityLayout.STADIUM.x, CityLayout.STADIUM.z)) > CityLayout.STADIUM_R + 16.0:
		_bake("cabinet", p, yaw, Vector3(0.95, 1.2, 0.4))
		return
	var row: Array = [["ticket_post", Vector3(0.44, 1.2, 0.4)], ["tub", Vector3(0.95, 1.0, 0.95)], ["timetable", Vector3(0.9, 1.9, 0.24)], ["litter", Vector3(0.6, 1.1, 0.6)],
		["hoops", Vector3(1.4, 0.8, 0.6)], ["cabinet", Vector3(0.95, 1.2, 0.4)], ["papers", Vector3(0.5, 1.1, 0.4)]][_gate_turn % 7]
	_gate_turn += 1
	_bake(row[0], p, yaw, row[1])


func _by_crossing(p: Vector2) -> bool:
	for c in CityLayout.crossings():
		if p.distance_to(c.at) < 8.5:
			return true
	return false


## Cloths of the cup on the lamps of the plaza and of the main avenues.
func _banners() -> void:
	var lamps: CityProps.Kind = _props.kinds["lamp"]
	for cell: Vector2i in lamps.cells:
		for t: Transform3D in lamps.cells[cell][0]:
			var p := Vector2(t.origin.x, t.origin.z)
			if absf(p.y) < 7.0 or Rect2(14, 24, 46, 38).has_point(p):
				var k := _city.at(p.x, p.y).fine()
				k.add(CityProps.kit("banner"), t)
				_city.fitted.append(t.origin)
				k.add(CityProps.kit("banner"), t * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
