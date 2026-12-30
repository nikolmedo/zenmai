class_name CityCollision
extends RefCounted
## Simple static shapes: one floor slab, ramps, building boxes and invisible limits.

const WALL_H := 8.0

var _layout: CityLayout
var _city: CityBuilder


const STEP := 0.4 ## width of the strips a front is read in

var _fronts: Array[Dictionary] = []


func _init(layout: CityLayout, city: CityBuilder) -> void:
	_layout = layout
	_city = city


const COUNTER_H := 1.3 ## the counter of an open shop: seen and spoken over, and a hand higher than a jump
const COUNTER_D := 0.7
const KEEPER_ROOM := 1.1 ## half the width of the place its keeper has behind it

func build(drawn: Array[CityMesh]) -> void:
	_city.solid_box(Vector3(0, -1, 6), Vector3(260, 2, 172))
	var p := CityLayout.PROMONTORY
	_city.solid_box(Vector3(p.get_center().x, -1, p.get_center().y), Vector3(p.size.x, 2, p.size.y))
	for pier in CityLayout.PIERS:
		_city.solid_box(Vector3(pier.get_center().x, -1, pier.get_center().y), Vector3(pier.size.x, 2.1, pier.size.y))
	for lot in _layout.lots:
		var c := lot.center()
		var h := CityBuildings.GROUND_H + (lot.floors - 1) * CityBuildings.FLOOR_H + 2.0
		if CityLayout.BRANCHES.has(lot.kind):
			# An open room is seen into, not walked into: its counter stops the feet, and the keeper has a place
			# of their own behind it. All the rest of the lot is as solid as any other.
			var t := lot.transform()
			var open: float = CityLayout.OPEN_DEPTH[lot.kind]
			var aside := lot.width * 0.5 - KEEPER_ROOM
			_city.solid_box(t * Vector3(0, h / 2, (open + lot.depth) / 2), Vector3(lot.width, h, lot.depth - open), t.basis)
			_city.solid_box(t * Vector3(0, COUNTER_H / 2, COUNTER_D / 2), Vector3(lot.width, COUNTER_H, COUNTER_D), t.basis)
			for side: float in [-1.0, 1.0]:
				_city.solid_box(t * Vector3(side * (KEEPER_ROOM + aside / 2), h / 2, open / 2), Vector3(aside, h, open), t.basis)
			continue
		_city.solid_box(Vector3(c.x, h / 2, c.y), Vector3(lot.width, h, lot.depth), lot.transform().basis)
		if lot.kind == "store":
			_city.solid_box(lot.transform() * Vector3(0, 2.68, -0.7), Vector3(lot.width - 0.3, 0.75, 1.4), lot.transform().basis)
	_landmarks()
	_bridges()
	_shrine()
	_limits()
	_match_drawn(drawn)
	_front_kit()


## What a building shows proud of its front stands in the way as a whole: the sill of a showcase, a counter of
## stock, a plinth with a robot on it, a bay window, the pilasters. Each stretch of it gets a box from the pavement
## to above the head, read off the drawn front itself, so nobody ends up among the goods or behind the glass line.
## The reading takes a while and touches nothing but the finished meshes: CityBuilder runs it on a worker thread
## while it makes them, and `build` then only sets the boxes down.
func measure_fronts(drawn: Array) -> void:
	# The town on a coarse grid: which fronts each square of it may show something of.
	const SQUARE := 2.0
	const ACROSS := 140
	var fronts := _fronts
	var seen := PackedByteArray()
	seen.resize(ACROSS * 130)
	var by_square := {}
	for lot in _layout.lots:
		if lot.kind != "ramen": # its counter is the stall itself, and people sit at it
			var t := lot.transform()
			var proud := PackedFloat32Array()
			proud.resize(ceili(lot.width / STEP))
			var half := lot.width * 0.5
			for along in range(-ceili(half) - 1, ceili(half) + 2):
				for out: float in [-1.9, -0.9, 0.1, 0.8]:
					var p := t * Vector3(clampf(along, -half - 0.8, half + 0.8), 0, out)
					var square := clampi(int((p.x + 140.0) / SQUARE), 0, ACROSS - 1) + clampi(int((p.z + 120.0) / SQUARE), 0, 129) * ACROSS
					if not by_square.has(square):
						by_square[square] = PackedInt32Array()
						seen[square] = 1
					if not fronts.size() in by_square[square]:
						by_square[square].append(fronts.size())
			fronts.append({"at": t, "back": t.affine_inverse(), "half": half, "proud": proud, "open": CityLayout.is_shop(lot.kind) and lot.kind != "ramen",
				"low": CityLayout.BRANCHES.has(lot.kind)})
	for k in drawn:
		for mesh: CityMesh in [k, k.fine_mesh]:
			if mesh == null:
				continue
			var verts := mesh.verts
			# Face by face: a long sill has corners at its ends only, and stands in the way all along.
			for q in range(0, verts.size() - 3, 4):
				var first := verts[q]
				if first.y > 2.4 or first.x < -139.0 or first.x > 139.0 or first.z < -119.0 or first.z > 139.0:
					continue
				var square := int((first.x + 140.0) / SQUARE) + int((first.z + 120.0) / SQUARE) * ACROSS
				if seen[square] == 0:
					continue
				for index: int in by_square[square]:
					var front := fronts[index]
					var low := Vector3(INF, INF, INF)
					var high := -low
					for c in 4:
						var at: Vector3 = front.back * verts[q + c]
						low = low.min(at)
						high = high.max(at)
					var half: float = front.half
					# Only what grows out of the wall: a rail or a kerb a step away leaves a way through.
					if high.y < 0.3 or low.y > 1.5 or low.z > -0.12 or low.z < -1.3 or high.z < -0.1 or high.x < -half or low.x > half:
						continue
					var proud: PackedFloat32Array = front.proud
					for i in range(maxi(int((low.x + half) / STEP), 0), mini(int((high.x + half) / STEP), proud.size() - 1) + 1):
						proud[i] = maxf(proud[i], -low.z)
					front.proud = proud
	for front in fronts:
		var half: float = front.half
		var proud: PackedFloat32Array = front.proud
		# The doorways of the shops stay as wide as they are drawn: whoever goes in walks up the middle. Nobody
		# goes into a house: its frame is felt, its step and its mat are walked over.
		var kept := 0.0 if front.open else 0.25
		for door in CityBuildings.doors:
			var at: Vector3 = front.back * Vector3(door.x, 0, door.y)
			if absf(at.z) < 2.0 and absf(at.x) < half + 1.0:
				for i in proud.size():
					if absf((i + 0.5) * STEP - half - at.x) < 0.95:
						proud[i] = minf(proud[i], kept)
		front.proud = proud


func _front_kit() -> void:
	for front in _fronts:
		var t: Transform3D = front.at
		var half: float = front.half
		var proud: PackedFloat32Array = front.proud
		var from := 0
		for i in range(1, proud.size() + 1):
			if i < proud.size() and absf(proud[i] - proud[from]) < 0.12:
				proud[from] = maxf(proud[from], proud[i])
				continue
			if proud[from] > 0.0:
				var deep := proud[from] + 0.3
				# What stands proud of an open room is its counter: it is seen and spoken over.
				var tall := COUNTER_H if front.low else 2.4
				_city.solid_box(t * Vector3((from + i) * STEP * 0.5 - half, tall / 2, 0.3 - deep * 0.5), Vector3((i - from) * STEP, tall, deep), t.basis)
			from = i


## Boxes are coarse, so near each contract point the drawn faces collide as well:
## the camera arm then stops at portals, awnings and frames instead of entering them.
func _match_drawn(drawn: Array[CityMesh]) -> void:
	var boxes: Array[AABB] = []
	for k in drawn:
		boxes.append(k.bounds())
	var taken: Array[Dictionary] = []
	for k in drawn:
		taken.append({})
	for id: String in _layout.points:
		var p: Vector3 = _layout.points[id].origin
		var reach := 7.5
		var zone := AABB(p - Vector3(reach, 2, reach), Vector3(reach * 2, 9, reach * 2))
		var faces := PackedVector3Array()
		for i in drawn.size():
			if boxes[i].intersects(zone):
				faces.append_array(drawn[i].faces_near(p, reach, p.y + 0.35, p.y + 6.6, taken[i]))
		if faces.is_empty():
			continue
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		shape.backface_collision = true
		var node := CollisionShape3D.new()
		node.name = "Drawn_" + id
		node.shape = shape
		_city.body.add_child(node)


func _landmarks() -> void:
	# Projector plinths of the duel rings; the gaps on the north and south sides stay open.
	for i in 16:
		if i % 4 == 1:
			continue
		var c := CityLayout.RINGS[i / 8]
		var a := TAU * (i + 1) / 8
		var r := 9.0 * cos(PI / 8)
		_city.solid_box(Vector3(c.x + cos(a) * r, 0.28, c.y + sin(a) * r), Vector3(5.7, 0.46, 0.6), Basis(Vector3.UP, PI / 2 - a))
	var s := CityLayout.STADIUM
	for i in 8:
		var b := Basis(Vector3.UP, TAU * i / 8)
		_city.solid_box(s + b * Vector3(0, 8, -CityLayout.STADIUM_R / 2), Vector3(17.2, 16, CityLayout.STADIUM_R + 0.4), b)
	# Feet of the buttresses, piers of the gate and the banner mast stand outside the octagon.
	for i in range(1, 7):
		var a := TAU * (i + 0.5) / 8
		_city.solid_box(s + Vector3(sin(a) * 20.4, 5, cos(a) * 20.4), Vector3(3.4, 10, 3.6), Basis(Vector3.UP, a))
	for x: float in [-9.6, 9.6]:
		_city.solid_box(s + Vector3(x, 5, 20.0), Vector3(2.6, 10, 6.6))
	for x: float in [-19.2, 19.2]:
		_city.solid_box(s + Vector3(x, 2, 22.8), Vector3(0.6, 4, 0.6))
	# Gates and what else stands on the pavement around the drum.
	for row in CityArena.STREET_SOLIDS:
		var turn := Basis(Vector3.UP, TAU * row[0] / 8 + PI)
		_city.solid_box(s + turn * Vector3(row[1], row[4] / 2, row[2] - CityLayout.STADIUM_R - 0.2), Vector3(row[3], row[4], row[5]), turn)
	_lighthouse(CityLayout.LIGHTHOUSE)
	var c := CityLayout.CABLE[0]
	_station(Vector3(c.x, 0, c.z))
	for i in range(1, CityLayout.CABLE.size() - 1):
		_city.solid_box(Vector3(CityLayout.CABLE[i].x, 4, CityLayout.CABLE[i].z), Vector3(1.6, 8, 1.6))


## The clock tower on the point: the shaft, both tiers of its stone foot and the stair up to the door, which is
## walked like any other. Each round is a ring of boxes with sixteen sides.
func _lighthouse(at: Vector3) -> void:
	for ring: Vector2 in [Vector2(6.9, 12.0), Vector2(8.7, 1.6), Vector2(10.1, 0.96)]: # how far each face is, how high
		for i in 8:
			_city.solid_box(at + Vector3(0, ring.y / 2, 0), Vector3(ring.x * 2 * tan(PI / 16), ring.y, ring.x * 2), Basis(Vector3.UP, TAU * i / 16))
	# The porch with its door, out to the front of the sill.
	_city.solid_box(at + Vector3(0, 4.3, -7.15), Vector3(4.4, 5.4, 2.7))
	var steps := CityLandmarks.LIGHTHOUSE_STEPS
	# Near the door the drawn faces collide too (see _match_drawn), the fronts of the steps among them: the ramp
	# lies on their noses, a finger above, and the landing takes it where it arrives.
	var top := CityLandmarks.LIGHTHOUSE_RISE * 5 + 0.03
	var a := at + Vector3(0, 0, steps[5] - 0.4)
	var b := at + Vector3(0, top, steps[1])
	var z := (b - a).normalized()
	var up := z.cross(Vector3.RIGHT)
	_city.solid_box((a + b) / 2 - up * 0.15, Vector3(5.0, 0.3, a.distance_to(b)), Basis(Vector3.RIGHT, up, z))
	# A hair under the end of the ramp: flush with it, its edge stopped whoever arrived there slowly.
	_city.solid_box(at + Vector3(0, top / 2 - 0.01, (steps[0] + steps[1]) / 2), Vector3(5.0, top - 0.02, steps[0] - steps[1]))
	# The cheeks at both ends of the stair, level beside the landing and sloping down with the steps.
	for s: float in [-1.0, 1.0]:
		_city.solid_box(at + Vector3(s * 2.67, 0.95, -9.35), Vector3(0.38, 1.9, 0.7))
		var c := at + Vector3(s * 2.67, 1.9, -9.7)
		var d := at + Vector3(s * 2.67, 0.55, -11.25)
		var along := (d - c).normalized()
		var over := Vector3.RIGHT.cross(along)
		_city.solid_box((c + d) / 2 - over * 0.5, Vector3(0.38, 1.0, c.distance_to(d)), Basis(Vector3.RIGHT, over, -along))


## The cable-car station: its hall, the slab of the deck, the stair up its flank and walls where the rails are.
## People reach the gallery on the east of the deck and no further: the cabins turn beyond its barrier.
func _station(at: Vector3) -> void:
	var deck := CityLandmarks.DECK_Y
	var foot := CityLandmarks.STAIR_FOOT
	var top := CityLandmarks.STAIR_TOP
	var end := top + CityLandmarks.STAIR_HEAD
	var run := (top - foot - CityLandmarks.STAIR_REST) / 2
	var x0 := CityLandmarks.STAIR_IN
	var x1 := x0 + CityLandmarks.STAIR_W
	var mid := (x0 + x1) / 2
	var bar := CityLandmarks.GALLERY_X
	_city.solid_box(at + Vector3(0, (deck - 0.4) / 2, 0), Vector3(15.2, deck - 0.4, 11.2))
	_city.solid_box(at + Vector3(0, deck - 0.2, 0), Vector3(16.4, 0.4, 12.6))
	_city.solid_box(at + Vector3(0, deck + 2.5, 0), Vector3(1.6, 5, 1.6))
	# Benches of the promenade front and of the gallery, and the ticket readers beside the gate.
	for x: float in [-4.8, 4.8]:
		_city.solid_box(at + Vector3(x, 0.46, 6.0), Vector3(1.9, 0.92, 0.6))
	var bench := CityLandmarks.GALLERY_BENCH
	_city.solid_box(at + Vector3(bench.x, deck + 0.46, bench.y), Vector3(0.6, 0.92, 1.9))
	for s: float in [-1.0, 1.0]:
		_city.solid_box(at + Vector3(bar + 0.18, deck + 1.85, s * 1.05), Vector3(0.3, 3.7, 0.36))
	# Each ramp runs through the middle of its treads, half a tread before the drawn flight.
	var tread := run / 16
	for flight: Vector2 in [Vector2(foot, 0), Vector2(top - run, deck / 2)]:
		var a := at + Vector3(mid, flight.y, flight.x - tread / 2)
		var b := a + Vector3(0, deck / 2, run)
		var z := (b - a).normalized()
		var up := z.cross(Vector3.RIGHT)
		_city.solid_box((a + b) / 2 - up * 0.15, Vector3(x1 - x0, 0.3, a.distance_to(b)), Basis(Vector3.RIGHT, up, z))
	_city.solid_box(at + Vector3(mid, deck / 2 - 0.15, foot + run + CityLandmarks.STAIR_REST / 2 - tread / 4), Vector3(x1 - x0, 0.3, CityLandmarks.STAIR_REST + tread / 2))
	_city.solid_box(at + Vector3(mid, deck - 0.15, (top + end) / 2 - tread / 4), Vector3(x1 - x0, 0.3, end - top + tread / 2))
	# Both parapets and the end wall, tall enough that nobody jumps them.
	var tall := deck + 3.7
	_city.solid_box(at + Vector3(x1 - 0.08, tall / 2, (foot + end) / 2), Vector3(0.16, tall, end - foot))
	_city.solid_box(at + Vector3(x0 + 0.08, tall / 2, (foot + top) / 2), Vector3(0.16, tall, top - foot))
	_city.solid_box(at + Vector3(mid, tall / 2, end - 0.08), Vector3(x1 - x0, tall, 0.16))
	# Rails of the gallery: east with its gap for the stair, both ends, and the barrier before the cabins.
	for wall: Array in [[Vector2(7.2, -5.2), Vector2(7.2, top)], [Vector2(7.2, top), Vector2(x0, top)], [Vector2(7.2, end), Vector2(x0, end)],
			[Vector2(bar, -5.2), Vector2(7.2, -5.2)], [Vector2(bar, 5.2), Vector2(7.2, 5.2)], [Vector2(bar, -5.2), Vector2(bar, 5.2)]]:
		var a: Vector2 = wall[0]
		var b: Vector2 = wall[1]
		var size := Vector3(absf(b.x - a.x) + 0.16, 3.7, absf(b.y - a.y) + 0.16)
		_city.solid_box(at + Vector3((a.x + b.x) / 2, deck + 1.85, (a.y + b.y) / 2), size)


func _bridges() -> void:
	for b in _layout.bridges:
		# A span of the deck leans with the canal: no box fits it, a slab with its four corners does.
		var thick := Vector3(0, 0.5, 0)
		for i in CityLayout.Bridge.SPANS:
			var top: Array[Vector3] = [b.deck(i, -1.0), b.deck(i + 1, -1.0), b.deck(i + 1, 1.0), b.deck(i, 1.0)]
			var slab := PackedVector3Array(top)
			for corner in top:
				slab.append(corner - thick)
			_city.solid_hull(slab)
		for s: float in [-1.0, 1.0]:
			var edge := b.z + s * b.width / 2
			# The parapet is felt from pier to pier, as it is drawn: past them the way on to the deck is open.
			var west := b.pier(s, -1.0)
			var east := b.pier(s, 1.0)
			_city.solid_box(Vector3((west.x + east.x) / 2, 2.5, edge + s * 0.05), Vector3(east.x - west.x, 5, 0.25))
			for end: float in [-1.0, 1.0]:
				var pier := b.pier(s, end)
				_city.solid_box(Vector3(pier.x, 0.8, pier.y), Vector3(CityLayout.Bridge.PIER.x, 1.6, CityLayout.Bridge.PIER.y), b.pier_basis(s, end))


func _shrine() -> void:
	var y := CityLayout.PLATEAU_Y
	var x := CityLayout.STAIR_X
	var a := Vector3(x, 0, CityLayout.STAIR_Z0)
	var b := Vector3(x, y, CityLayout.STAIR_Z1)
	var z := (a - b).normalized()
	var up := z.cross(Vector3.RIGHT)
	_city.solid_box((a + b) / 2 - up * 0.5, Vector3(7, 1, a.distance_to(b)), Basis(Vector3.RIGHT, up, z))
	_city.solid_box(Vector3(x, 3, -83), Vector3(7, 0.2, 0.2))
	# The plateau starts where the ramp arrives: any further out and its edge stands over the ramp and stops the feet.
	var back := -128.1
	_city.solid_box(Vector3(x, y - 1, (b.z + back) / 2), Vector3(34, 2, b.z - back))
	_city.solid_box(Vector3(x, y + 3, -118.4), Vector3(13, 6, 11))
	for s: float in [-1.0, 1.0]:
		_wall(Vector2(x + s * 3.2, -73), Vector2(x + s * 3.2, -100), 26)
		_wall(Vector2(x + s * 3.2, -100), Vector2(x + s * 14, -100), 26)
		_wall(Vector2(x + s * 14, -100), Vector2(x + s * 14, -127), 26)
	_wall(Vector2(x - 14, -127), Vector2(x + 14, -127), 26)


func _limits() -> void:
	# Perimeter with openings for the shrine stairs, piers and promontory.
	# The walls of the north, west and east edges run along the house fronts there: a shop among those houses is
	# called at across its counter, so the wall stops short of it. Its own counter and walls close the gap.
	var from_x := -119.0
	var breaks: Array[Vector2] = [Vector2(CityLayout.STAIR_X - 3.2, CityLayout.STAIR_X + 3.2)]
	for lot in _layout.lots:
		if CityLayout.BRANCHES.has(lot.kind) and absf(lot.front.y + 73.0) < 0.5 and absf(lot.facing.y) > 0.5:
			breaks.append(Vector2(lot.front.x - lot.width * 0.5, lot.front.x + lot.width * 0.5))
	breaks.sort()
	for gap in breaks:
		_wall(Vector2(from_x, -73), Vector2(gap.x, -73))
		from_x = gap.y
	_wall(Vector2(from_x, -73), Vector2(119, -73))
	for x: float in [-119.0, 119.0]:
		var from_z := -73.0
		var shops: Array = _layout.lots.filter(func(lot: CityLayout.Lot) -> bool:
			return CityLayout.BRANCHES.has(lot.kind) and absf(lot.front.x - x) < 0.5 and absf(lot.facing.x) > 0.5)
		shops.sort_custom(func(one: CityLayout.Lot, other: CityLayout.Lot) -> bool: return one.front.y < other.front.y)
		for lot: CityLayout.Lot in shops:
			_wall(Vector2(x, from_z), Vector2(x, lot.front.y - lot.width * 0.5))
			from_z = lot.front.y + lot.width * 0.5
		_wall(Vector2(x, from_z), Vector2(x, 92))
	var openings: Array[Rect2] = [CityLayout.PIERS[0], CityLayout.PIERS[1], CityLayout.PROMONTORY]
	var from := -119.0
	for o in openings:
		_wall(Vector2(from, 91.7), Vector2(o.position.x, 91.7))
		_wall(o.position, Vector2(o.position.x, o.end.y))
		_wall(Vector2(o.position.x, o.end.y), o.end)
		_wall(o.end, Vector2(o.end.x, o.position.y))
		from = o.end.x
	_wall(Vector2(from, 91.7), Vector2(119, 91.7))
	# Each bank is walled from one parapet to the next: the wall ends inside the parapet, not on the deck.
	for s: float in [-1.0, 1.0]:
		var open := CityLayout.CANAL_START
		var stops: Array[Vector2] = []
		for bridge in _layout.bridges:
			var edge := bridge.width * 0.5 + 0.125
			stops.append(Vector2(CityLayout.bank_t(bridge.z - edge, s * 6.3), CityLayout.bank_t(bridge.z + edge, s * 6.3)))
		stops.append(Vector2(CityLayout.QUAY_Z, CityLayout.QUAY_Z))
		for stop in stops:
			var pieces := ceili((stop.x - open) / 4.0)
			for i in pieces:
				_wall(CityLayout.canal_offset(lerpf(open, stop.x, float(i) / pieces), s * 6.3), CityLayout.canal_offset(lerpf(open, stop.x, float(i + 1) / pieces), s * 6.3))
			open = stop.y


func _wall(a: Vector2, b: Vector2, height := WALL_H) -> void:
	var along := b - a
	if along.length() < 0.05:
		return
	_city.limits.append([a, b])
	_city.solid_box(Vector3((a.x + b.x) / 2, height / 2, (a.y + b.y) / 2), Vector3(0.3, height, along.length() + 0.2), Basis(Vector3.UP, atan2(along.x, along.y)))
