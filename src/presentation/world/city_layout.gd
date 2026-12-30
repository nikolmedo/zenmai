class_name CityLayout
extends RefCounted
## Single source of truth for Shiokaze's plan: x grows east, z grows south.
## Visuals, collisions, points, routes and the minimap are all derived from here.

const SEED := 1111
const CELL := 2.0
const HALF_CELLS := 65
const CANAL_HALF := 6.0
const PROMENADE := 11.0
const CANAL_START := -78.0
const QUAY_Z := 92.0
const MOUTH_Z := 87.6 ## where the canal starts squaring up to the quay
const WATER_Y := -1.5
const PLATEAU_Y := 12.0
const STAIR_X := 20.0
const STAIR_Z0 := -76.0
const STAIR_Z1 := -100.0
const TOWN := Rect2(-119, -73, 238, 165)
const PLAZA := Rect2(14, 26, 44, 34)
const RING := Vector2(38, 43)
## Open square across the street from the stadium gate, with its own ring.
const FORECOURT := Rect2(78, 4, 28, 32)
const GATE_X := 83.0 ## crossing on the axis of the stadium doors
const RING_2 := Vector2(92, 19)
const RINGS: Array[Vector2] = [RING, RING_2]
const PARK := Rect2(-100, -60, 34, 40)
const LANE := Rect2(-56, -34, 108, 4)
const ARCADES: Array[Rect2] = [Rect2(-106, 26, 42, 8), Rect2(-56, 26, 44, 8)]
const STATION := Rect2(80, 52, 24, 22)
## The five shops round the plaza.
const SHOPS: Array[String] = ["workshop", "bazaar", "boutique", "clinic", "ramen"]
## What other quarters have of their own: a lot near each of these places is given over to it. A spare-parts
## stall on the west street, fitters on the quay, a tuning pit north of the plaza and a tailor on the east street,
## between the cable car and the lighthouse; on the north road a teahouse near the park and a scrap shop behind the
## stadium, and a dyer in the lane.
const BRANCHES := {"tinker": Vector2(-84.0, 7.0), "drydock": Vector2(-35.2, 73.0), "pit": Vector2(49.0, -25.0), "tailor": Vector2(119.0, 61.1),
	"teahouse": Vector2(-71.25, -73.0), "salvage": Vector2(99.7, -73.0), "dyer": Vector2(13.25, -29.0)}
## How deep behind its front each of them stands open to the street: nothing of the building hides what is in there.
const KEEPER_IN := 1.25 ## metres behind the front line of a branch where its keeper stands
const OPEN_DEPTH := {"tinker": 3.2, "drydock": 5.0, "pit": 4.2, "tailor": 3.2, "teahouse": 3.2, "salvage": 4.2, "dyer": 4.2}
## Branches in a house of their own, lower than the block that was laid out there.
const BRANCH_FLOORS := {"teahouse": 2}
## Low roofs along this line leave the stadium in sight from the plaza.
const SIGHT: Array[Vector2] = [Vector2(56, -90), Vector2(56, -34), Vector2(58.5, -20), Vector2(64, -9), Vector2(69.5, 2), Vector2(72, 16), Vector2(72, 80)]
const STADIUM := Vector3(84, 0, -33)
const STADIUM_R := 20.5
const LIGHTHOUSE := Vector3(101, 0, 112)
const PROMONTORY := Rect2(84, 92, 34, 36)
const BANK_PAVING := Vector2(6.0, 11.2) ## paved strip along the canal: from and to, out from its middle
const BANK_PAVING_Y := 0.07
const RING_FLOOR := Vector2(7.5, 0.075) ## the paved disc of a duel ring: its radius and its height
const INLAY := 0.25
const SPAWN := Vector2(26, 33) ## where a new game begins
## The processional way of long slabs on the shrine's plateau, and how far over the plateau's floor they are drawn.
const SHRINE_WAY := Rect2(18.3, -110.13, 3.4, 10.16)
const SHRINE_WAY_Y := 0.035
const KERB := Vector2(0.12, 0.1) ## kerb stone between a road and what lies beside it: half its width, and its height
const PIERS: Array[Rect2] = [Rect2(-82, 92, 6, 24), Rect2(-34, 92, 6, 24)]
const ROADS: Array[Rect2] = [
	Rect2(-116, -70, 232, 8), Rect2(-116, -4, 232, 8),
	Rect2(-116, -70, 8, 146), Rect2(108, -70, 8, 146),
	Rect2(-64, -70, 8, 146), Rect2(52, -70, 8, 74), Rect2(68, -4, 8, 80),
]
const QUAY := Rect2(-118, 76, 236, 16)
## Cable car stops and pylons: x, cable height, z.
const CABLE: Array[Vector3] = [
	Vector3(92, 9, 66), Vector3(66.4, 31, 38), Vector3(17.6, 28, -15), Vector3(-34, 31, -73), Vector3(-66, 26, -106),
]

## Where people of the outer quarters stand, and the way they look: x, z, and both of a direction. They came after
## the town was dressed: kept apart from `points`, they move no prop and need no collision of their own.
const POSTS := {
	"npc_17": Vector4(-105.0, 62.5, -1, 0), "npc_18": Vector4(-37.5, 47.5, 0, 1), "npc_19": Vector4(17.0, -46.2, 1, 0),
	"npc_20": Vector4(100.0, -58.2, 0, -1), "npc_21": Vector4(-70.0, -56.0, 0, -1), "npc_22": Vector4(105.0, 41.0, 1, 0),
	"printer": Vector4(-41.0, -18.7, 0, -1), "warden": Vector4(-104.6, -19.5, -1, 0), "captain": Vector4(58.0, 84.5, 0, -1),
	"gardener": Vector4(-86.0, -53.5, 0, 1), "courtyard": Vector4(-24.0, 59.5, 0, -1), "stagehand": Vector4(72.0, -58.0, 0, -1),
	"luna": Vector4(13.75, 34.7, 0, 1), "mooring": Vector4(-19.4, 85.2, 0, 1),
}

class Lot:
	var id: int
	var front: Vector2
	var facing: Vector2
	var width: float
	var depth: float
	var floors: int
	var kind: String
	var was := "" ## what it was laid out as, when a branch took it over: the street outside is dressed as for that

	## The kind the street outside is dressed for.
	func dressed_as() -> String:
		return was if was != "" else kind

	func center() -> Vector2:
		return front - facing * depth * 0.5

	## Local frame: origin at the middle of the facade, -Z points to the street.
	func transform() -> Transform3D:
		return Transform3D(Basis(Vector3.UP, atan2(-facing.x, -facing.y)), Vector3(front.x, 0, front.y))

	func corners(grow := 0.0) -> PackedVector2Array:
		var side := facing.orthogonal() * (width * 0.5 + grow)
		var deep := facing * (depth * 0.5 + grow)
		var c := center()
		return PackedVector2Array([c - side - deep, c + side - deep, c + side + deep, c - side + deep])

## A deck over the winding canal, on an arch that springs square to each bank. Its two edges run straight along x,
## whichever way the canal turns; its ends are cut along the banks, each at the railing of its own. So the deck is a
## parallelogram that leans with the canal, and every line across it, from knot to knot, runs as the banks do.
class Bridge:
	const SPANS := 18
	const LAND := 6.6 ## where the deck comes down to the street, out from the middle of the canal: at the bank railing
	const SPRING := 5.8 ## the arch springs a hand in front of the bank wall
	const SPRING_Y := -0.6
	const RING := 0.5 ## from the deck down to the arch at the crown
	const PIER := Vector2(1.0, 0.5) ## the block at each corner, where parapet and bank railing meet: across the bank and along it
	const PIER_AT := 6.2 ## out from the middle of the canal: on the line of the bank railing and its kerb

	var z: float
	var width: float
	var half_length: float ## the ground kept free of props at each end, from the middle of the canal: longer than the deck
	var mid: float ## x of the middle of the deck, on its axis
	var half: float ## from there to either end, along x
	var skew: float ## how far east the deck stands for every metre south
	var rise: float
	var style: String

	## Along the deck at `p`: -1 where it leaves the west bank, 1 where it reaches the east one.
	func along(p: Vector2) -> float:
		return (p.x - mid - skew * (p.y - z)) / half

	func covers(p: Vector2) -> bool:
		return absf(p.y - z) <= width * 0.5 and absf(along(p)) < 1.0

	## Level at both ends, so the deck leaves the street without a kink.
	func profile(s: float) -> float:
		var t := 1.0 - s * s
		return rise * t * t

	func _knot(i: int) -> float:
		return lerpf(-1.0, 1.0, float(i) / SPANS)

	## Knot `i` of the deck, 0 to SPANS from west to east, on its axis or on the edge of `face` (-1 north, 1 south).
	func deck(i: int, face := 0.0) -> Vector3:
		var s := _knot(i)
		return Vector3(mid + face * skew * width * 0.5 + s * half, profile(s), z + face * width * 0.5)

	## Height of the deck at `p`: straight between its knots, as it is drawn and felt.
	func floor_y(p: Vector2) -> float:
		var at := clampf(along(p) * 0.5 + 0.5, 0.0, 1.0) * SPANS
		var i := mini(int(at), SPANS - 1)
		return lerpf(profile(_knot(i)), profile(_knot(i + 1)), at - i)

	func height(p: Vector2) -> float:
		return floor_y(p) if covers(p) else 0.0

	## Where the edge of the deck on `face` (-1 north, 1 south) crosses the canal at `offset` from its middle.
	func bank(face: float, offset: float) -> float:
		return CityLayout.bank_x(z + face * width * 0.5, offset)

	## Underside of the arch on one face, `u` from -1 on the west bank to 1 on the east.
	func soffit(face: float, u: float) -> Vector3:
		var crown := rise + 0.02 - RING
		return Vector3(lerpf(bank(face, -SPRING), bank(face, SPRING), u * 0.5 + 0.5), lerpf(crown, SPRING_Y, u * u), z + face * width * 0.5)

	## Middle of the pier at the corner of `face` and the bank of `side` (-1 west, 1 east), on the ground: where the
	## line of the bank railing crosses the line of the parapet.
	func pier(face: float, side: float) -> Vector2:
		return Vector2(bank(face, side * PIER_AT), z + face * width * 0.5)

	## The pier stands square to its bank, as the wall, the kerb and the railing that end on it.
	func pier_basis(face: float, side: float) -> Basis:
		var across := CityLayout.canal_normal(CityLayout.bank_t(z + face * width * 0.5, side * PIER_AT))
		return Basis(Vector3.UP, -atan2(across.y, across.x))

var lots: Array[Lot] = []
var bridges: Array[Bridge] = []
var points := {}
var walks: Array[PackedVector3Array] = []
## Coarse buckets so proximity queries only look at neighbours.
var _lot_grid := {}
var _walk_grid := {}
var _lifts := PackedByteArray() ## one more than the centimetres of drawn ground over the floor in every cell, see lift()
var _inlays := {} ## height of the coloured paving laid over the ground, by square of INLAY metres


func _init() -> void:
	_bridge(-66, 8, 1.2, "stone")
	_bridge(-32, 4, 1.5, "steel")
	_bridge(0, 8, 1.2, "stone")
	_bridge(30, 5, 1.5, "steel")
	_bridge(84, 7, 1.2, "stone")
	_place_lots()
	_place_branches()
	_place_points()
	_place_walks()
	_index()


static func canal_x(z: float) -> float:
	return 14.0 * sin(z * 0.028) - 6.0


## Across the canal. Past the last bridge it turns square to the quay, so both banks end on its edge.
static func canal_normal(z: float) -> Vector2:
	var square := clampf((z - MOUTH_Z) / (QUAY_Z - MOUTH_Z), 0.0, 1.0)
	return Vector2(1.0, -14.0 * 0.028 * cos(z * 0.028) * (1.0 - square)).normalized()


static func canal_offset(z: float, offset: float) -> Vector2:
	return Vector2(canal_x(z), z) + canal_normal(z) * offset


## Where along the canal its line at `offset` from the middle passes the given z.
static func bank_t(z: float, offset: float) -> float:
	var low := z - 8.0
	var high := z + 8.0
	for i in 30:
		var mid := (low + high) * 0.5
		if canal_offset(mid, offset).y < z:
			low = mid
		else:
			high = mid
	return (low + high) * 0.5


static func bank_x(z: float, offset: float) -> float:
	return canal_offset(bank_t(z, offset), offset).x


## Signed distance to the canal axis (east positive), good enough near the banks.
static func canal_distance(p: Vector2) -> float:
	return (p.x - canal_x(p.y)) * canal_normal(p.y).x


static func in_road(p: Vector2, grow := 0.0) -> bool:
	for r in ROADS:
		if r.grow(grow).has_point(p):
			return true
	return false


## Zebra crossings: centre, road axis, width along the road, and the sides traffic arrives from.
static func crossings() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"at": Vector2(GATE_X, 0), "axis": Vector2.RIGHT, "width": 4.0, "from": [1.0, -1.0], "road": 1}]
	for i in ROADS.size():
		var r := ROADS[i]
		var axis := Vector2.RIGHT if r.size.x > r.size.y else Vector2.DOWN
		for o in ROADS:
			if o == r or (o.size.x > o.size.y) == (axis == Vector2.RIGHT) or not r.intersects(o):
				continue
			for s: float in [-1.0, 1.0]:
				var q := r.get_center() * axis.orthogonal().abs() + o.get_center() * axis + axis * s * 5.6
				if r.has_point(q) and absf(canal_distance(q)) > 11.5 and q.distance_to(Vector2(GATE_X, 0)) > 8.0:
					out.append({"at": q, "axis": axis, "width": 2.4, "from": [s], "road": i})
	return out


static func hill_y(p: Vector2) -> float:
	var north := smoothstep(-83.0, -102.0, p.y) * PLATEAU_Y
	var plateau := Rect2(-6, -128, 52, 30)
	var away := clampf(p.distance_to(p.clamp(plateau.position, plateau.end)) / 26.0, 0.0, 1.0)
	var lumps := 0.5 + 0.5 * sin(p.x * 0.045 + 1.3) * cos(p.y * 0.05)
	north += away * smoothstep(-92.0, -190.0, p.y) * (20.0 + 26.0 * lumps)
	var side := smoothstep(126.0, 215.0, absf(p.x)) * (16.0 + 20.0 * lumps)
	return lerpf(maxf(north, side), -4.0, smoothstep(70.0, 104.0, p.y))


func ground_y(p: Vector2) -> float:
	if p.y < STAIR_Z0:
		return lerpf(0.0, PLATEAU_Y, clampf((p.y - STAIR_Z0) / (STAIR_Z1 - STAIR_Z0), 0, 1))
	for b in bridges:
		var y := b.height(p)
		if y > 0.0:
			return y
	return 0.0


func on_bridge(p: Vector2) -> bool:
	for b in bridges:
		if b.covers(p):
			return true
	return false


## Records how high over the floor the ground of one cell is drawn, as CityGround lays it.
func lay(cell: Vector2i, height: float) -> void:
	if _lifts.is_empty():
		_lifts.resize(4 * HALF_CELLS * HALF_CELLS)
	_lifts[(cell.y + HALF_CELLS) * 2 * HALF_CELLS + cell.x + HALF_CELLS] = 1 + roundi(height * 100.0)


## One more than the centimetres laid in a cell, so that a road is told from a cell where nothing was laid.
func _laid(cell: Vector2i) -> int:
	var at := cell + Vector2i(HALF_CELLS, HALF_CELLS)
	if _lifts.is_empty() or at.x < 0 or at.y < 0 or at.x >= 2 * HALF_CELLS or at.y >= 2 * HALF_CELLS:
		return 0
	return _lifts[at.y * 2 * HALF_CELLS + at.x]


## Records a flat piece of paving laid over the ground, by its corners in order.
func inlay(corners: PackedVector2Array, height: float) -> void:
	var box := Rect2(corners[0], Vector2.ZERO)
	for corner in corners:
		box = box.expand(corner)
	for x in range(floori(box.position.x / INLAY), ceili(box.end.x / INLAY)):
		for y in range(floori(box.position.y / INLAY), ceili(box.end.y / INLAY)):
			if Geometry2D.is_point_in_polygon((Vector2(x, y) + Vector2(0.5, 0.5)) * INLAY, corners):
				_inlays[Vector2i(x, y)] = height


## Height of the drawn ground over the floor that carries everybody. The floor is one slab at the level of the
## roads, and pavements, yards and lawns are drawn a kerb above it: whoever stands there is shown that much higher,
## or their soles would be under the paving. Without `kerbs` the stones between road and pavement are left out, for
## whoever walks over them: a stride is longer than a stone, and the whole body would hop.
func lift(p: Vector2, kerbs := true) -> float:
	if p.y > CANAL_START and p.y < QUAY_Z:
		var bank := absf(canal_distance(p))
		if bank < BANK_PAVING.x:
			return 0.0
		if bank < BANK_PAVING.y:
			return BANK_PAVING_Y
	var laid: Variant = _inlays.get(Vector2i((p / INLAY).floor()))
	if laid != null:
		return laid
	for ring: Vector2 in RINGS:
		if p.distance_squared_to(ring) < RING_FLOOR.x * RING_FLOOR.x:
			return RING_FLOOR.y
	var cell := Vector2i((p / CELL).floor())
	var here := _laid(cell)
	if here == 0:
		return 0.0
	if not kerbs:
		return (here - 1) * 0.01
	# A kerb stone lies on every edge between a road and a cell that is not one.
	var within := p / CELL - Vector2(cell)
	for side: Vector2i in [Vector2i(-1 if within.x < 0.5 else 1, 0), Vector2i(0, -1 if within.y < 0.5 else 1)]:
		var to_edge := minf(within.x, 1.0 - within.x) if side.x != 0 else minf(within.y, 1.0 - within.y)
		var there := _laid(cell + side)
		if to_edge * CELL < KERB.x and there != 0 and (here == 1) != (there == 1):
			return KERB.y
	return (here - 1) * 0.01


func near_walk(p: Vector2, distance: float) -> bool:
	for s: PackedVector2Array in _walk_grid.get(_bucket(p), []):
		if Geometry2D.get_closest_point_to_segment(p, s[0], s[1]).distance_squared_to(p) < distance * distance:
			return true
	return false


func near_point(p: Vector2, distance: float) -> bool:
	for t: Transform3D in points.values():
		if Vector2(t.origin.x, t.origin.z).distance_squared_to(p) < distance * distance:
			return true
	return false


func in_lot(p: Vector2, grow := 0.0) -> bool:
	for lot: Lot in _lot_grid.get(_bucket(p), []):
		var local := p - lot.center()
		if absf(local.dot(lot.facing)) < lot.depth * 0.5 + grow and absf(local.dot(lot.facing.orthogonal())) < lot.width * 0.5 + grow:
			return true
	return false


static func _bucket(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / 8.0), floori(p.y / 8.0))


func _index() -> void:
	for lot in lots:
		var box := Rect2(lot.center(), Vector2.ZERO).grow(maxf(lot.width, lot.depth) * 0.75 + 2.0)
		_fill(_lot_grid, box, lot)
	for walk in walks:
		for i in walk.size():
			var a := Vector2(walk[i].x, walk[i].z)
			var next := walk[(i + 1) % walk.size()]
			var b := Vector2(next.x, next.z)
			_fill(_walk_grid, Rect2(a, Vector2.ZERO).expand(b).grow(2.0), PackedVector2Array([a, b]))


static func _fill(grid: Dictionary, box: Rect2, item: Variant) -> void:
	var from := _bucket(box.position)
	var to := _bucket(box.end)
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			var key := Vector2i(x, y)
			if not grid.has(key):
				grid[key] = []
			grid[key].append(item)


## Whether a lot of this kind is one of the shops or their branches, built by CityShops.
static func is_shop(kind: String) -> bool:
	return kind in SHOPS or BRANCHES.has(kind)


## Every lot was laid out before the branches were thought of, and the dice of the town depend on that order: a
## branch takes the store or warehouse that already stands nearest its place, and keeps its ground.
func _place_branches() -> void:
	for id: String in BRANCHES:
		var best: Lot = null
		for lot in lots:
			# A shop takes the place of a shop or a shed, or of the very house it is aimed at: the east has only houses.
			if (lot.kind in ["store", "warehouse"] or lot.front.distance_to(BRANCHES[id]) < 2.0) and (best == null or lot.front.distance_to(BRANCHES[id]) < best.front.distance_to(BRANCHES[id])):
				best = lot
		best.was = best.kind
		best.kind = id
		best.floors = mini(best.floors, BRANCH_FLOORS.get(id, best.floors))


func lot_of(kind: String) -> Lot:
	for lot in lots:
		if lot.kind == kind:
			return lot
	return null


func _bridge(z: float, width: float, rise: float, style: String) -> void:
	var b := Bridge.new()
	b.z = z
	b.width = width
	b.rise = rise
	b.style = style
	var n := canal_normal(z)
	b.half_length = (CANAL_HALF + 0.9) / n.x + width * 0.5 * absf(n.y / n.x) + 0.5
	# Each edge lands where it meets the line of the bank; one lean and one length serve both, so every span is flat.
	var west := Vector2(b.bank(-1, -Bridge.LAND), b.bank(1, -Bridge.LAND))
	var east := Vector2(b.bank(-1, Bridge.LAND), b.bank(1, Bridge.LAND))
	b.mid = (west.x + west.y + east.x + east.y) * 0.25
	b.half = (east.x + east.y - west.x - west.y) * 0.25
	b.skew = (west.y + east.y - west.x - east.x) * 0.5 / width
	bridges.append(b)


func _place_lots() -> void:
	var south := Vector2(0, 1)
	var north := Vector2(0, -1)
	var east := Vector2(1, 0)
	var west := Vector2(-1, 0)
	_lot(Vector2(24.5, 26), south, 10, 10, 2, "workshop")
	_lot(Vector2(36.5, 26), south, 11, 10, 2, "bazaar")
	_lot(Vector2(48.5, 26), south, 10, 10, 2, "boutique")
	_lot(Vector2(58, 35), west, 11, 7.5, 2, "clinic")
	_lot(Vector2(58, 49), west, 10, 7.5, 1, "ramen")
	# Canal fronts get first pick so the promenade stays continuous.
	_canal_row(1)
	_canal_row(-1)
	for a in ARCADES:
		_row(Vector2(a.position.x, a.position.y), Vector2(a.end.x, a.position.y), south, 8, "store", 3, 5)
		_row(Vector2(a.position.x, a.end.y), Vector2(a.end.x, a.end.y), north, 8, "store", 3, 5)
	# Quay warehouses, then every block edge clockwise.
	_row(Vector2(-104, 73), Vector2(-66, 73), south, 11, "warehouse", 2, 2)
	_row(Vector2(-54, 73), Vector2(-14, 73), south, 11, "warehouse", 2, 2)
	_row(Vector2(16, 73), Vector2(66, 73), south, 6.5, "store", 2, 4)
	_row(Vector2(16, 60), Vector2(66, 60), north, 6.5, "store", 2, 3)
	_row(Vector2(6, 7), Vector2(66, 7), north, 8.5, "store", 5, 7)
	for z in [[7.0, 1.0], [-7.0, -1.0]]:
		var dir := south if z[1] < 0 else north
		_row(Vector2(-105, z[0]), Vector2(-67, z[0]), dir, 9, "store", 3, 7)
		_row(Vector2(-53, z[0]), Vector2(-14, z[0]), dir, 9, "house", 4, 7)
	_row(Vector2(2, -7), Vector2(50, -7), south, 9, "store", 5, 8)
	_row(Vector2(79, 7), Vector2(105, 7), north, 9, "store", 2, 4)
	_row(Vector2(-53, -59), Vector2(-30, -59), north, 9, "house", 2, 4)
	_row(Vector2(-8, -59), Vector2(50, -59), north, 9, "house", 2, 5)
	_row(Vector2(-105, 7), Vector2(-105, 73), west, 9, "house", 2, 4)
	_row(Vector2(-105, -58), Vector2(-105, -8), west, 5, "house", 2, 3)
	_row(Vector2(-67, 7), Vector2(-67, 73), east, 9, "house", 2, 4)
	_row(Vector2(-53, 7), Vector2(-53, 73), west, 9, "house", 2, 4)
	_row(Vector2(-53, -58), Vector2(-53, -8), west, 9, "house", 3, 5)
	_row(Vector2(49, -58), Vector2(49, -8), east, 9, "store", 4, 7)
	_row(Vector2(79, 7), Vector2(79, 73), west, 9, "house", 3, 5)
	_row(Vector2(105, 7), Vector2(105, 73), east, 9, "house", 4, 7)
	_row(Vector2(-52, -35), Vector2(-20, -35), south, 7, "house", 2, 3)
	_row(Vector2(4, -35), Vector2(40, -35), south, 8, "house", 2, 4)
	_row(Vector2(4, -29), Vector2(40, -29), north, 8, "house", 2, 3)
	_row(Vector2(-118, -73), Vector2(118, -73), south, 9, "house", 4, 7)
	_row(Vector2(-119, -72), Vector2(-119, 90), east, 9, "house", 5, 8)
	_row(Vector2(119, -72), Vector2(119, 90), west, 9, "house", 5, 8)
	# Lots leave the forecourt after the rows are laid, so every other building keeps its place.
	lots = lots.filter(func(lot: Lot) -> bool: return not FORECOURT.grow(0.4).intersects(_bounds(lot)))
	_open_sightlines()


static func _bounds(lot: Lot) -> Rect2:
	var box := Rect2(lot.center(), Vector2.ZERO)
	for p in lot.corners():
		box = box.expand(p)
	return box


## Keeps the stadium, the shrine hill and the lighthouse in sight, and roofs under the deck low.
func _open_sightlines() -> void:
	for lot in lots:
		var c := lot.center()
		var under := CityRail.covers(c, lot.width * 0.5) or _in_sight(c, lot.width * 0.5)
		for corner in lot.corners():
			under = under or CityRail.covers(corner, 2.0) or _in_sight(corner, 2.0)
		if under:
			lot.floors = mini(lot.floors, 2)
		elif Rect2(38, 5, 28, 12).has_point(c) or Rect2(4, -84, 32, 14).has_point(c):
			lot.floors = mini(lot.floors, 3)


static func _in_sight(p: Vector2, grow: float) -> bool:
	for i in SIGHT.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, SIGHT[i], SIGHT[i + 1]).distance_to(p) < 3.5 + grow:
			return true
	return false


func _row(a: Vector2, b: Vector2, facing: Vector2, depth: float, kind: String, low: int, high: int) -> void:
	var along := (b - a).normalized()
	var length := a.distance_to(b)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([SEED, a, b, facing])
	var at := 0.0
	while at < length - 5.0:
		var width := minf(snappedf(rng.randf_range(6.5, 10.5), 0.5), length - at)
		if kind == "warehouse":
			width = minf(12.5, length - at)
		if width >= 5.0 and _lot(a + along * (at + width * 0.5), facing, width - 0.25, depth, rng.randi_range(low, high), kind):
			at += width
			if rng.randf() < 0.12:
				at += 1.6
		else:
			at += 1.0


func _canal_row(side: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([SEED, "canal", side])
	var z := -58.0
	while z < 71.0:
		var width := snappedf(rng.randf_range(6.5, 9.5), 0.5)
		var mid := z + width * 0.5
		var kind := "store" if rng.randf() < 0.4 else "house"
		if _lot(canal_offset(mid, side * (PROMENADE + 0.6)), -canal_normal(mid) * side, width - 0.3, 8.5, rng.randi_range(2, 4), kind):
			z += width
		else:
			z += 0.75


func _lot(front: Vector2, facing: Vector2, width: float, depth: float, floors: int, kind: String) -> bool:
	var lot := Lot.new()
	lot.id = lots.size()
	lot.front = front
	lot.facing = facing
	lot.width = width
	lot.depth = depth
	lot.floors = floors
	lot.kind = kind
	var shape := lot.corners(-0.05)
	var special := kind in ["workshop", "bazaar", "boutique", "clinic", "ramen"]
	if not special:
		for p in shape:
			if p.y > CANAL_START - 6.0 and absf(canal_distance(p)) < PROMENADE + 0.2:
				return false
			if in_road(p, 2.0) or QUAY.grow(2.0).has_point(p) or p.distance_to(Vector2(STADIUM.x, STADIUM.z)) < STADIUM_R + 3.0:
				return false
		var blocked: Array[Rect2] = [PLAZA.grow(-0.1), PARK, LANE.grow(0.5), STATION, Rect2(-30, 26, 60, 8), Rect2(STAIR_X - 6, -110, 12, 40)]
		blocked.append_array(ARCADES)
		for r in blocked:
			var g := r.grow(-0.1)
			if _overlap(shape, PackedVector2Array([g.position, Vector2(g.end.x, g.position.y), g.end, Vector2(g.position.x, g.end.y)])):
				return false
		for c in CABLE:
			if Vector2(c.x, c.z).distance_to(lot.center()) < maxf(width, depth) * 0.5 + 1.8:
				return false
	for other in lots:
		if other.center().distance_squared_to(lot.center()) < 400.0 and _overlap(shape, other.corners(-0.05)):
			return false
	lots.append(lot)
	return true


## Separating axis test for two convex quads.
static func _overlap(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for poly: PackedVector2Array in [a, b]:
		for i in 2:
			var axis := (poly[i + 1] - poly[i]).orthogonal()
			var a0 := INF
			var a1 := -INF
			var b0 := INF
			var b1 := -INF
			for k in 4:
				a0 = minf(a0, axis.dot(a[k])); a1 = maxf(a1, axis.dot(a[k]))
				b0 = minf(b0, axis.dot(b[k])); b1 = maxf(b1, axis.dot(b[k]))
			if a1 <= b0 or b1 <= a0:
				return false
	return true


func _point(id: String, p: Vector2, facing: Vector2) -> void:
	points[id] = Transform3D(Basis(Vector3.UP, atan2(-facing.x, -facing.y)), Vector3(p.x, ground_y(p), p.y))


## A named point or one of the POSTS.
func place(id: String) -> Transform3D:
	if POSTS.has(id):
		var post: Vector4 = POSTS[id]
		return Transform3D(Basis(Vector3.UP, atan2(-post.z, -post.w)), Vector3(post.x, 0, post.y))
	return points.get(id, Transform3D.IDENTITY)


func _place_points() -> void:
	for id: String in SHOPS + BRANCHES.keys():
		var lot := lot_of(id)
		# A branch is called at across its counter, so its place is nearer the front than a plaza shop's.
		_point(id, lot.front + lot.facing * (3.4 if id == "ramen" else 1.5 if BRANCHES.has(id) else 2.6), lot.facing)
		# Whoever keeps a branch stands inside its open front, behind the counter.
		if BRANCHES.has(id):
			_point(id + "_counter", lot.front - lot.facing * KEEPER_IN, lot.facing)
	_point("spawn", SPAWN, Vector2(LIGHTHOUSE.x - SPAWN.x, LIGHTHOUSE.z - SPAWN.y).normalized())
	_point("plaza", Vector2(38, 51.5), Vector2(0, -1))
	_point("stadium", Vector2(STADIUM.x, -7), Vector2(0, 1))
	_point("pier", Vector2(-50, 86), Vector2(0, 1))
	_point("shrine", Vector2(STAIR_X, -105), Vector2(0, 1))
	_point("lighthouse", Vector2(LIGHTHOUSE.x, 97), Vector2(0, -1))
	_point("cable_car", Vector2(92, 54), Vector2(0, -1))
	var npcs: Array[Vector4] = [
		Vector4(28.8, 37, 1, 1), Vector4(47, 37, -1, 1), Vector4(28, 53, 1, -1), Vector4(50, 53, -1, -1),
		Vector4(0, 0, 0, 0), Vector4(0, 0, 0, 0), Vector4(-32, 31.6, 0, -1), Vector4(-82, 28.4, 0, 1),
		Vector4(-83, -30, 0, 1), Vector4(-73, 85, 0, 1), Vector4(22, 88, 0, 1), Vector4(28, -108, -1, 0.3),
		Vector4(73, -8, 1, 0.6), Vector4(86, 53, 0, -1), Vector4(94, 99, 0, -1), Vector4(-40, -32, 1, 0),
	]
	for i in npcs.size():
		var n := npcs[i]
		var p := Vector2(n.x, n.y)
		var look := Vector2(n.z, n.w).normalized()
		if i == 4:
			p = canal_offset(14, 8.95)
			look = -canal_normal(14)
		elif i == 5:
			p = canal_offset(-16, -8.95)
			look = canal_normal(-16)
		_point("npc_%02d" % (i + 1), p, look)


func _walk(corners: PackedVector2Array) -> void:
	# Resample so the path follows bridges and never cuts through an arch.
	var out := PackedVector3Array()
	for i in corners.size():
		var a := corners[i]
		var b := corners[(i + 1) % corners.size()]
		var steps := maxi(1, ceili(a.distance_to(b) / 3.0))
		for s in steps:
			var p := a.lerp(b, float(s) / steps)
			out.append(Vector3(p.x, ground_y(p), p.y))
	walks.append(out)


func _place_walks() -> void:
	_walk(PackedVector2Array([Vector2(21, 30.5), Vector2(55, 30.5), Vector2(55, 57), Vector2(21, 57)]))
	var loop := PackedVector2Array()
	for z in range(-56, 80, 4):
		# A step off the house fronts, clear of their bays and sills, and round the end posts of the middle bridge.
		loop.append(canal_offset(z, 10.35 if z != 0 else 11.3))
	loop.append_array([Vector2(16, 84), Vector2(-9, 84)])
	for z in range(76, -60, -4):
		loop.append(canal_offset(z, -10.35 if z != 0 else -11.3))
	loop.append_array([Vector2(-32, -66), Vector2(-7, -66)])
	_walk(loop)
	_walk(PackedVector2Array([Vector2(-104, 29), Vector2(-10, 29), Vector2(-10, 31), Vector2(-104, 31)]))
	_walk(PackedVector2Array([Vector2(62, -5.7), Vector2(106.3, -5.7), Vector2(106.3, -60.3), Vector2(61.7, -60.3)]))
	_walk(PackedVector2Array([Vector2(77.7, 5.7), Vector2(106.3, 5.7), Vector2(106.3, 78), Vector2(77.7, 78)]))
	_walk(PackedVector2Array([Vector2(-106, 80), Vector2(-22, 80), Vector2(-22, 88), Vector2(-106, 88)]))
	_walk(PackedVector2Array([Vector2(-106.3, -5.7), Vector2(-65.7, -5.7), Vector2(-65.7, -60.3), Vector2(-106.3, -60.3)]))
