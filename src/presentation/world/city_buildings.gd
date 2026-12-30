class_name CityBuildings
extends RefCounted
## Generates every ordinary building from its lot. Lot frame: facade at z = 0,
## street towards -Z, body towards +Z.

const GROUND_H := 3.5
const FLOOR_H := 3.05
## Panes of the windows of side walls and backs.
const SMALL := Vector2(0.95, 1.1)
const SASH := Vector2(1.15, 1.45)
const WALLS: Array[Color] = [
	Color("cfc8bc"), Color("bdb5a8"), Color("d9d2c4"), Color("b3b4b0"), Color("c4b39c"), Color("a9aca8"),
	Color("ddd8cd"), Color("b9a897"), Color("c2c5bd"), Color("a7b0ab"), Color("cbbda6"), Color("b2b79f")]
const BRICKS: Array[Color] = [Color("a5735f"), Color("946455"), Color("b18a70"), Color("8c6a60")]
const ROOFS: Array[Color] = [
	Color("4d5a66"), Color("5a6b74"), Color("96604c"), Color("565f68"), Color("4f6b6b"), Color("7a5146"), Color("66605f")]
const TRIMS: Array[Color] = [Color("5e4c41"), Color("d3cdc1"), Color("3f474e"), Color("475a55"), Color("48403f")]
const ACCENTS: Array[Color] = [Color("e2543b"), Color("2f9fa8"), Color("f2b33d"), Color("34508c"), Color("6fae58"), Color("f58f6c"), Color("b8568a")]
const SIGNS: Array[String] = ["BREAD", "FLOWERS", "BOOKS", "TEA", "PARTS", "ICE", "RADIO", "FABRICS", "SWEETS", "DRONES", "FRUIT",
	"CIRCUITS", "PAPER", "OPTICS", "COFFEE", "CLOCKS", "BATTERIES", "BIKES", "MOTORS", "WELDING"]
## Who sets produce out on the pavement.
const FRESH: Array[String] = ["FRUIT", "BREAD", "TEA", "FLOWERS", "SWEETS", "ICE", "COFFEE"]
const GLASS_LOW := Color("2c6d92")
const GLASS_HIGH := Color("a8e0ee")

## Hoardings: field, second field, accent and the karakuri shown.
const BOARDS: Array[Array] = [
	[Color("1f5f7d"), Color("174a63"), Color("7fe6ee"), {"head": "tsubame", "torso": "tsubame", "arm_r": "tsubame", "arm_l": "tsubame", "legs": "tsubame"}],
	[Color("c98a2e"), Color("b06a24"), Color("fff0c8"), {"head": "hanabi", "torso": "hanabi", "arm_r": "hanabi", "arm_l": "hanabi", "legs": "hanabi"}],
	[Color("2f7a63"), Color("246250"), Color("ffe08a"), {"head": "namazu", "torso": "namazu", "arm_r": "namazu", "arm_l": "namazu", "legs": "namazu"}],
	[Color("8a4468"), Color("6d3557"), Color("ffc9d6"), {"head": "shirasagi", "torso": "shirasagi", "arm_r": "shirasagi", "arm_l": "shirasagi", "legs": "shirasagi"}],
	[Color("b4553c"), Color("8f3f33"), Color("ffe3b8"), {"head": "komainu", "torso": "komainu", "arm_r": "komainu", "arm_l": "komainu", "legs": "komainu"}],
]

## Way out of every street door: its middle on the ground (world x, z) and the way it faces, so the street
## dressing keeps doorsteps free. A doorway wider than a leaf is noted every metre or so.
static var doors: Array[Vector4] = []
## Rows of crates that shops set out on the pavement: both ends on the ground (world x, z, x, z).
static var stalls: Array[Vector4] = []
## Flanks that carry an escape stair: their middle on the ground (world x, z) and how long they are.
static var escapes: Array[Vector3] = []

var _last_board := -1
var _last_roof := -1
var _stamps := {}
## Shared translucent buffer for holographic signs.
var holo := CityMesh.new() ## panels of light
var light := CityMesh.new() ## the symbols on them: kept out of the walls, so nothing takes them for something solid
## Every plot of the town. Whoever builds it may hand them over; otherwise they are laid out on first use.
var lots: Array = []
## What the front being built already carries (facade x, y), so later fittings look for bare wall.
var _front: Array[Rect2] = []
## Wall units still to be hung on that front: wanted x and first floor to try.
var _units: Array[Vector2] = []
## Plots touching the one being built: three depths on its -X side, then three on its +X side.
var _beside: Array = []
## Side walls of the building, -X first, and its back: they keep note of what hangs on them.
var _sides: Array[CityWalls.Wall] = []
## Plots around the one being built.
var _near: Array = []
var _hoarding := false
## What climbs a flank of the building: 0 a duct, 1 pipes, 2 an escape stair, -1 nothing. `_run_flank` is
## the flank it is on (+1 the +X one). An escape stair owns the front bay of that flank: no window there.
var _run := -1
var _run_flank := 1.0
var _run_sign := 1.0
## Middle of every flank that already carries an escape stair, so two never share an alley.
var _stairs: Array[Vector3] = []
## Lot id -> whether its roof is flat, and the windows that wait for the roof next door to be known.
var _flat := {}
var _waiting := {}


static func _note_door(t: Transform3D, x: float, wide := 1.0) -> void:
	var out := t.basis * Vector3.FORWARD
	var n := maxi(1, roundi(wide))
	for i in n:
		var at := t * Vector3(x + (i - (n - 1) * 0.5) * wide / n, 0, 0)
		doors.append(Vector4(at.x, at.z, out.x, out.z))


## Starts the bookkeeping of a building: an empty front, and the plots its flanks run against.
func _survey(lot: CityLayout.Lot) -> void:
	if lots.is_empty():
		lots = CityLayout.new().lots
	_front.clear()
	_units.clear()
	_hoarding = false
	_run = -1
	var t := lot.transform()
	var c := lot.center()
	_near = lots.filter(func(o: CityLayout.Lot) -> bool: return o.id != lot.id and o.center().distance_squared_to(c) < 260.0)
	_beside = []
	for s: float in [-1.0, 1.0]:
		for z: float in [0.3, 0.5, 0.72]:
			var p := t * Vector3(s * (lot.width / 2 + 0.45), 0, lot.depth * z)
			var found: CityLayout.Lot = null
			for o: CityLayout.Lot in _near:
				var local := Vector2(p.x, p.z) - o.center()
				if absf(local.dot(o.facing)) < o.depth / 2 and absf(local.dot(o.facing.orthogonal())) < o.width / 2:
					found = o
			_beside.append(found)


## True when no plot stands within `reach` metres of flank `s`, along its whole depth.
func _open_flank(lot: CityLayout.Lot, s: float, reach: float) -> bool:
	var t := lot.transform()
	for z: float in [0.08, 0.3, 0.5, 0.72, 0.92]:
		for out: float in [0.45, reach * 0.6, reach]:
			var p := t * Vector3(s * (lot.width / 2 + out), 0, lot.depth * z)
			for o: CityLayout.Lot in _near:
				var local := Vector2(p.x, p.z) - o.center()
				if absf(local.dot(o.facing)) < o.depth / 2 and absf(local.dot(o.facing.orthogonal())) < o.width / 2:
					return false
	return true


## Plot against flank `s` at depth 0 front, 1 middle or 2 back, or null.
func _neighbour(s: float, depth: int) -> CityLayout.Lot:
	return _beside[(3 if s > 0 else 0) + depth]


## Room a gable has past its two flanks: `reach` where a building at least as tall stands against it.
func _ends(floors: int, reach: float) -> Vector2:
	var out := Vector2(INF, INF)
	for i in 6:
		if _beside[i] and _beside[i].floors >= floors:
			out[int(i / 3)] = reach
	return out


## Flank window, unless the house next door covers its height. Over a low neighbour it depends on
## the roof there: when that one is still to be built, the window waits for it.
func _flank_window(k: CityMesh, at: Transform3D, stamp: CityMesh, y: float, by: CityLayout.Lot, wall: CityWalls.Wall) -> void:
	if by:
		var over := y - 0.2 - (GROUND_H + (by.floors - 1) * FLOOR_H)
		if over < 0.6:
			return
		if over < 1.9 and by.floors < 4 and by.kind in ["store", "house"]:
			if not _flat.has(by.id):
				_waiting.get_or_add(by.id, []).append([k, stamp, at, wall])
				return
			if not _flat[by.id]:
				return
	k.add(stamp, at)
	wall.window(at.origin, SMALL)


func _roof_known(lot: CityLayout.Lot, flat: bool) -> void:
	_flat[lot.id] = flat
	if flat:
		for wait: Array in _waiting.get(lot.id, []):
			(wait[0] as CityMesh).add(wait[1], wait[2])
			(wait[3] as CityWalls.Wall).window((wait[2] as Transform3D).origin, SMALL)
	_waiting.erase(lot.id)


## Where the door of the house in hand stands along its front.
var _door_x := 0.0


## Marks a part of the front as taken: middle x, base y, width and height.
func _claim(x: float, y: float, w: float, h: float) -> void:
	_front.append(Rect2(x - w / 2, y, w, h))


## Middle x nearest to `x` where a fitting covers nothing on the front, within `limit` of its axis; NAN if none.
func _bare(x: float, y: float, w: float, h: float, limit: float, reach := INF) -> float:
	for n in int(minf(reach, limit * 2) / 0.1) + 1:
		for s: float in [1.0, -1.0]:
			var at := x + s * n * 0.1
			var spot := Rect2(at - w / 2, y, w, h)
			if absf(at) <= limit and not _front.any(func(r: Rect2) -> bool: return r.intersects(spot)):
				return at
	return NAN


## Hangs the wall units last, each on the first floor from the wanted one up with bare wall under the sills.
func _hang_units(k: CityMesh, t: Transform3D, w: float, floors: int) -> void:
	for unit in _units:
		for f in range(int(unit.y), floors):
			var y := GROUND_H + (f - 1) * FLOOR_H - 0.18
			var x := _bare(unit.x, y - 0.08, 0.92, 0.7, w / 2 - 0.85)
			if not is_nan(x):
				_ac_unit(k, t.translated_local(Vector3(x, y, 0)))
				_claim(x, y - 0.08, 0.92, 0.7)
				break


func build(k: CityMesh, lot: CityLayout.Lot) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([CityLayout.SEED, lot.front, lot.width])
	_survey(lot)
	if lot.kind == "warehouse":
		_warehouse(k, lot, rng)
		return
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := GROUND_H + (lot.floors - 1) * FLOOR_H
	var style := rng.randi() % 4
	var wall := WALLS[rng.randi() % WALLS.size()]
	if style == 2:
		wall = BRICKS[rng.randi() % 4]
	var trim := TRIMS[rng.randi() % TRIMS.size()]
	if style == 0:
		trim = Color("504354")
	var accent := ACCENTS[rng.randi() % ACCENTS.size()]
	var roof := ROOFS[rng.randi() % ROOFS.size()]

	# Doors, shutters and kick panels stay quiet; awnings and signs keep the full accent.
	var quiet := Color.from_hsv(accent.h, accent.s * 0.55, accent.v * 0.72)

	var shop := lot.kind == "store"
	var open := CityInteriors.opens(lot) if shop else 0
	body(k, t, w, d, h, wall, trim, style, lot.floors, w / 2 - 0.33 if open > 0 else 0.0)
	var skin := CityMesh.BRICK if style == 2 else (CityMesh.PANEL if style == 0 else CityMesh.PLASTER)
	_sides.clear()
	for s: float in [-1.0, 1.0]:
		_sides.append(CityWalls.note(t * Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * w / 2, 0, d / 2)), d, h, skin, wall))
	_sides.append(CityWalls.note(t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, d)), w, h, skin, wall))
	var word := SIGNS[rng.randi() % SIGNS.size()]
	# What climbs the flank is settled before the windows, so an escape stair gets a bay of its own.
	_plan_run(lot, _stains(k, t, w, h, lot, shop))
	# Arcade fronts stay clear above the board: the canopy springs from there.
	var covered := false
	for a in CityLayout.ARCADES:
		covered = covered or a.grow(0.5).has_point(lot.front)
	if shop:
		storefront(k, t, w, accent, trim, word, rng, open)
	else:
		_home_front(k, t, w, trim, quiet, rng)
	if lot.floors >= 5:
		_ribbons(k, t, w, d, lot.floors, wall, trim, style, rng, shop)
	else:
		# Name boards need the wall over the shop, and canopies the storey above that too.
		_openings(k, t, w, d, lot.floors, trim, quiet, style, rng, shop, 3 if covered else (2 if shop else 1))
	if (shop and not covered and rng.randf() < 0.45) or lot.floors >= 6:
		_holo_sign(k, t, w, h, lot.floors, rng)
	_services(k, t, w, h, lot.floors, shop, accent, rng, open > 0)
	var flat := lot.floors >= 4 or rng.randf() < 0.55
	_roof_known(lot, flat)
	if flat:
		_flat_roof(k, t, w, d, h, wall, trim, accent, rng, _ends(lot.floors, 0.115))
	else:
		gable_roof(k, t, w, d, h, 2.0, 0.45, roof, wall, trim, _ends(lot.floors, 0.03))
		if rng.randf() < 0.6:
			for s: float in [-1.0, 1.0]:
				var grade := atan2(2.0, d / 2)
				CityTech.solar(k, t * Transform3D(Basis(Vector3.RIGHT, s * grade), Vector3(0, h + 1.32, d / 2 + s * d * 0.23)), w * 0.6, d * 0.32)
	if shop and lot.floors > 1 and not covered:
		_blade_sign(k, t, w * (0.5 if rng.randf() < 0.5 else -0.5), accent, word)
	_hang_units(k, t, w, lot.floors)
	if not covered:
		_front_fittings(k, t, w, lot.floors, shop)
	_climb(k, t, w, h, lot, flat)
	if not shop:
		_foot_fittings(k, t, w)


## What a house keeps at the foot of its front, where the street reads it best: the bells by the door, a cellar
## light or a coal hatch in the plinth, a yard tap, bills pasted on. All of it lies flat against the wall, so the
## pavement stays as wide as it was, and it has dice of its own.
func _foot_fittings(k: CityMesh, t: Transform3D, w: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([CityLayout.SEED + 47, t.origin])
	var cellar: Array[String] = ["grate", "hatch"]
	CityWalls.shuffle(cellar, dice)
	var kit: Array[String] = [cellar[0], "tap", "bills"]
	CityWalls.shuffle(kit, dice)
	kit.insert(0, "bell")
	if w >= 9.0:
		kit.append(cellar[1])
	var left := 2 if w < 8.0 else 3
	for id in kit:
		if left == 0:
			break
		var size: Vector3 = CityWalls.KIT[id]
		var wish := _door_x + (1.25 if dice.randf() < 0.5 else -1.25) if id == "bell" else dice.randf_range(-0.42, 0.42) * w
		var x := _bare(wish, size.z, size.x + 0.12, size.y, w / 2 - 0.6, 1.2 if id == "bell" else INF)
		if is_nan(x) or (id == "bell" and dice.randf() < 0.25):
			continue
		left -= 1
		_claim(x, size.z, size.x, size.y)
		CityWalls.hang(k, "%s%d" % [id, dice.randi() % 3], t.translated_local(Vector3(x, size.z, 0)))


## Small things on the wall between the windows of a front, one or two to a storey, and a lamp near the door of a
## home. They have dice of their own, so the town keeps its plan.
func _front_fittings(k: CityMesh, t: Transform3D, w: float, floors: int, shop: bool) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([CityLayout.SEED + 31, t.origin])
	var last := ""
	for f in range(1 if shop else 0, mini(floors, 6)):
		var foot := GROUND_H + (f - 1) * FLOOR_H
		var kit: Array[String] = ["panel", "tie", "hood", "vent", "flue", "dish"]
		if f == 0:
			kit = ["lamp", "plate"]
			foot = 0.0
		elif f == 1 and shop:
			kit.erase("panel") # it would argue with the name board under it
		CityWalls.shuffle(kit, dice)
		var left := 1 if w < 7.0 else 2
		for id in kit:
			if left == 0:
				break
			var size: Vector3 = CityWalls.KIT[id] if f == 0 else CityWalls.UPPER[id]
			var x := _bare(dice.randf_range(-0.4, 0.4) * w, foot + size.z, size.x + 0.1, size.y, w / 2 - 0.75)
			if id == last or is_nan(x):
				continue
			last = id
			left -= 1
			_claim(x, foot + size.z, size.x, size.y)
			CityWalls.hang(k, "%s%d" % [id, dice.randi() % 3], t.translated_local(Vector3(x, foot + size.z, 0)))


## Rain marks on the walls. They draw from their own dice, so the town keeps its plan; the dice go on to
## settle what climbs the flank.
func _stains(k: CityMesh, t: Transform3D, w: float, h: float, lot: CityLayout.Lot, shop: bool) -> RandomNumberGenerator:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([CityLayout.SEED + 7, lot.front])
	var sides: Array[Transform3D] = [t, t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(w / 2, 0, lot.depth / 2)), t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-w / 2, 0, lot.depth / 2))]
	for i in 3:
		var wide := (w if i == 0 else lot.depth) - 1.4
		for n in 2 if i == 0 else 3:
			var x := dice.randf_range(-0.5, 0.5) * wide
			var top := h - 0.12 if n == 0 else GROUND_H + dice.randi_range(0, maxi(0, lot.floors - 2)) * FLOOR_H - 0.14
			if shop and i == 0 and top < GROUND_H + 1.0:
				continue
			var long := dice.randf_range(0.7, 1.2)
			var half := dice.randf_range(0.25, 0.6)
			k.drip(sides[i] * Vector3(x + half, top - long, -0.025), sides[i] * Vector3(x - half, top - long, -0.025), sides[i] * Vector3(x - half, top, -0.025), sides[i] * Vector3(x + half, top, -0.025), dice.randf_range(0.45, 0.7))
	return dice


## A duct, a pipe run or an escape stair climbs one of the side walls of a house of three floors or more.
## The stair stands a metre off the wall: it takes a flank with open air beside it, or gives way to pipes.
func _plan_run(lot: CityLayout.Lot, dice: RandomNumberGenerator) -> void:
	_run = -1
	if lot.floors < 3:
		return
	_run_flank = 1.0 if dice.randi() % 2 == 0 else -1.0
	_run_sign = 1.0 if dice.randf() < 0.5 else -1.0
	_run = dice.randi() % 3
	if _run == 2:
		if lot.depth >= 6.0 and not _stair_fits(lot, _run_flank) and _stair_fits(lot, -_run_flank):
			_run_flank = -_run_flank
		if lot.depth < 6.0 or not _stair_fits(lot, _run_flank):
			_run = 1
		else:
			var mid := lot.transform() * Vector3(_run_flank * lot.width / 2, 0, lot.depth / 2)
			_stairs.append(mid)
			escapes.append(Vector3(mid.x, mid.z, lot.depth))


## True when an escape stair has room on flank `s`: open air beside it, no other stair in the same alley
## and no arcade gate at its front corner.
func _stair_fits(lot: CityLayout.Lot, s: float) -> bool:
	var t := lot.transform()
	var mid := t * Vector3(s * lot.width / 2, 0, lot.depth / 2)
	var corner := t * Vector3(s * (lot.width / 2 + 0.6), 0, 0.5)
	for a in CityLayout.ARCADES:
		if a.grow(3.0).has_point(Vector2(corner.x, corner.z)):
			return false
	# 2.4 m of air: the landings reach 1.05 m out and the eaves of a house across a 1.85 m alley reach back.
	return _open_flank(lot, s, 2.4) and not _stairs.any(func(o: Vector3) -> bool: return o.distance_to(mid) < 4.0)


func _climb(k: CityMesh, t: Transform3D, w: float, h: float, lot: CityLayout.Lot, flat: bool) -> void:
	if _run < 0:
		return
	var side := t * Transform3D(Basis(Vector3.UP, -_run_flank * PI / 2), Vector3(_run_flank * w / 2, 0, lot.depth / 2))
	# Along the flank, the way to the street.
	var fwd := -_run_flank
	var x := 0.0
	var steel := Color("a9aeb0")
	var run := _run
	var wall := _sides[1 if _run_flank > 0.0 else 0]
	if lot.floors >= 5 and run < 2:
		# Window bands fill these walls, so pipes keep to the strip beside them.
		run = 1
		x = _run_sign * (lot.depth / 2 - 0.36)
	elif run < 2:
		# Windows stand at 0.3, 0.5 and 0.72 of the depth: the bare strip is between the first and the front corner.
		x = (lot.depth / 2 - (lot.depth * 0.3 - 0.555) / 2) * fwd
		if run == 0 and _neighbour(_run_flank, 0):
			run = 1 # only flat pipes fit in the gap between two houses
	match run:
		0:
			# Over a parapet the duct bends down to the roof; under a gable it ends below the eave, in the wall.
			var top := h + 0.8 if flat else h - 0.5
			wall.mark(side * Vector3(x, 0, 0), 0.7, 2.5, h)
			k.kind = CityMesh.METAL
			k.trim_box(side, x, 2.6, -0.2, 0.46, top - 2.6, 0.4, steel)
			if flat:
				k.box(side, x, h + 0.76, 0.1, 0.46, 0.4, 1.0, steel)
				k.box(side, x, h, 0.37, 0.46, 0.8, 0.46, steel)
			k.kind = CityMesh.PAINT
			for n in int((top - 3.2) / 1.5) + 1:
				k.trim_box(side, x, 3.2 + n * 1.5, -0.22, 0.54, 0.07, 0.46, Color("7e8386"))
			k.dim(side * Vector3(x + 0.55, 2.6, -0.02), side * Vector3(x + 0.2, 2.6, -0.02), side * Vector3(x + 0.2, h - 0.2, -0.02), side * Vector3(x + 0.55, h - 0.2, -0.02), 0.4, 0.4)
		1:
			wall.mark(side * Vector3(x, 0, 0), 0.55, 0.2, h)
			for n in 3:
				# Each pipe enters the wall through a collar, all of them below the eave.
				var tint: Color = [Color("b9774f"), Color("d0a245"), steel][n]
				var high := h - 0.4 - n * 0.35
				k.trim_box(side, x + (n - 1) * 0.12, 0.3, -0.075, 0.08, high - 0.3, 0.06, tint)
				k.trim_box(side, x + (n - 1) * 0.12, high - 0.1, -0.06, 0.11, 0.12, 0.11, Color("5d5a60"))
			for n in int((h - 1.6) / 1.6):
				k.trim_box(side, x, 0.9 + n * 1.6, -0.08, 0.42, 0.06, 0.09, Color("5d5a60"))
		2:
			# Escape stair. Every landing runs from the window people climb out of to the bay the stair owns,
			# between that window and the front corner; there the flights climb through a well in the grating.
			var tall := lot.floors >= 5
			x = fwd * (lot.depth / 2 - 1.15 if tall else 1.6)
			var ends := [fwd * (lot.depth / 2 - 3.4 if tall else -0.7), fwd * (lot.depth / 2 - 0.2 if tall else 2.5)]
			var lo: float = ends.min()
			var hi: float = ends.max()
			var iron := Color("565a5e")
			wall.mark(side * Vector3((lo + hi) / 2, 0, 0), hi - lo + 0.3, GROUND_H - 1.1, h)
			for n in lot.floors - 1:
				var y := GROUND_H + n * FLOOR_H - 0.1
				k.box(side, (lo + hi) / 2, y, -0.3, hi - lo, 0.1, 0.5, iron)
				# The outer half is open over the flight that comes up from the landing below.
				var open: Array[Vector2] = [Vector2(lo, hi)]
				if n > 0:
					open = [Vector2(lo, x - 0.75), Vector2(x + 0.55, hi)]
				for part in open:
					k.box(side, (part.x + part.y) / 2, y, -0.8, part.y - part.x, 0.1, 0.5, iron)
				k.box(side, (lo + hi) / 2, y + 1.0, -1.02, hi - lo, 0.06, 0.06, iron)
				for end: float in [lo + 0.03, hi - 0.03]:
					k.box(side, end, y + 1.0, -0.54, 0.06, 0.06, 0.96, iron)
				var posts := int((hi - lo) / 0.5)
				for q in posts + 1:
					k.fine().box(side, lo + 0.03 + q * (hi - lo - 0.06) / posts, y, -1.02, 0.04, 1.0, 0.04, iron)
				k.dim(side * Vector3(hi + 0.1, y - 1.2, -0.02), side * Vector3(lo - 0.1, y - 1.2, -0.02), side * Vector3(lo - 0.1, y, -0.02), side * Vector3(hi + 0.1, y, -0.02), 0.0, 0.7)
				if n > 0:
					var foot := Vector3(x + 0.6, y - FLOOR_H + 0.1, -0.8)
					var head := Vector3(x - 0.6, y, -0.8)
					for q: float in [-0.19, 0.19]:
						k.strut(side * (foot + Vector3(0, 0, q)), side * (head + Vector3(0, 0, q)), 0.05, 0.12, iron)
					for q in range(1, 9):
						var tread := foot.lerp(head, q / 9.0)
						k.fine().box(side, tread.x, tread.y, tread.z, 0.2, 0.03, 0.34, iron)


## Hoarding on a steel frame over the parapet: a karakuri of the season or the mark of a house, lit from above.
func _billboard(k: CityMesh, t: Transform3D, w: float, y: float, dice: RandomNumberGenerator) -> void:
	var wide := minf(w * 0.72, 6.4)
	var high := wide * 0.5
	var at := t.translated_local(Vector3(0, y + 1.3, 0.7))
	for i in 4:
		var x := (i - 1.5) * wide * 0.29
		k.strut(at * Vector3(x, -1.3, 0.2), at * Vector3(x, high, 0.2), 0.12, 0.12, Color("4a4d52"))
		k.strut(at * Vector3(x, -1.2, 2.0), at * Vector3(x, high * 0.75, 0.25), 0.1, 0.1, Color("4a4d52"))
	k.box(at, 0, -0.55, 0.2, wide, 0.1, 0.1, Color("4a4d52"))
	k.box(at, 0, 0, 0.05, wide + 0.3, high + 0.3, 0.2, Color("3b323e"))
	# Seen from behind: pale sheet between the rails of the frame.
	k.kind = CityMesh.METAL
	k.quad(at * Vector3(-wide / 2, 0.15, 0.17), at * Vector3(wide / 2, 0.15, 0.17), at * Vector3(wide / 2, high + 0.15, 0.17), at * Vector3(-wide / 2, high + 0.15, 0.17), Color("8f9496"))
	k.kind = CityMesh.PAINT
	for n in 3:
		k.box(at, 0, 0.3 + n * high * 0.42, 0.27, wide, 0.09, 0.05, Color("5d6266"))
	var pick := _last_board
	while pick == _last_board:
		pick = dice.randi() % BOARDS.size()
	_last_board = pick
	var art: Array = BOARDS[pick]
	var face := at.translated_local(Vector3(0, 0.15, -0.07))
	var a := wide / 2
	k.kind = CityMesh.NEON
	k.quad(face * Vector3(a, 0, 0), face * Vector3(-a, 0, 0), face * Vector3(-a, high, 0), face * Vector3(a, high, 0), art[0])
	# Slanted field and rays in the second colour of the house.
	k.quad(face * Vector3(a * 0.1, 0, -0.01), face * Vector3(-a, 0, -0.01), face * Vector3(-a, high, -0.01), face * Vector3(a * 0.4, high, -0.01), art[1])
	for n in 3:
		k.quad(face * Vector3(a * 0.92, high * (0.16 + n * 0.12), -0.02), face * Vector3(a * (0.42 - n * 0.02), high * (0.16 + n * 0.12), -0.02), face * Vector3(a * (0.44 - n * 0.02), high * (0.21 + n * 0.12), -0.02), face * Vector3(a * 0.92, high * (0.21 + n * 0.12), -0.02), art[2])
	CityArena._crest(k, face.translated_local(Vector3(a * 0.66, high * 0.72, -0.03)), high * 0.15, pick, art[2])
	k.kind = CityMesh.PAINT
	var tall := high * 1.55
	k.add(CityArena.portrait(art[3], art[2], -0.45, 0.42), face * Transform3D(Basis.from_scale(Vector3(tall, tall, 1)), Vector3(-a * 0.42, 0, -0.12)))
	for n in 3:
		var x := (n - 1) * wide * 0.33
		k.strut(at * Vector3(x, high + 0.25, 0), at * Vector3(x, high + 0.5, -0.8), 0.05, 0.05, Color("4a4d52"))
		k.box(at, x, high + 0.42, -0.85, 0.42, 0.1, 0.22, Color("d8d4cb"))


## Shell of a house. With `gap` the ground floor of the front stands open that far to either side of its middle,
## and nothing solid fills the room behind it.
func body(k: CityMesh, t: Transform3D, w: float, d: float, h: float, wall: Color, trim: Color, style: int, floors: int, gap := 0.0) -> void:
	var skin := CityMesh.BRICK if style == 2 else (CityMesh.PANEL if style == 0 else CityMesh.PLASTER)
	if gap > 0.0:
		_cut_walls(k, t, w, d, h, gap, CityMesh.shade(wall, -0.10), wall, skin)
	else:
		k.walls(t, 0, 0, d / 2, w, h, d, CityMesh.shade(wall, -0.10), wall, skin)
	occlude(k, t, w, d, h, gap)
	for f in range(1, floors):
		_ring(k, t, w, d, 0.02, GROUND_H + (f - 1) * FLOOR_H - 0.6, GROUND_H + (f - 1) * FLOOR_H - 0.12, 0.0, 0.42)
	var plinth := _ends(1, 0.0)
	var p0 := -0.01 if plinth.x < 1.0 else 0.06
	var p1 := -0.01 if plinth.y < 1.0 else 0.06
	_around(k, t, w + p0 + p1, d, 0.06, 0.0, 0.55, gap, Color("a6a39f") if style != 0 else Color("807b74"), CityMesh.STONE, (p1 - p0) / 2)
	for f in range(1, floors):
		var y := GROUND_H + (f - 1) * FLOOR_H - 0.12
		var band := _ends(f, 0.0)
		var b0 := -0.02 if band.x < 1.0 else 0.08
		var b1 := -0.02 if band.y < 1.0 else 0.08
		k.box(t, (b1 - b0) / 2, y, d / 2, w + b0 + b1, 0.2, d + 0.16, trim if style != 3 else CityMesh.shade(wall, 0.35))
	var west := -w / 2 + (0.15 if plinth.x < 1.0 else 0.0)
	var east := w / 2 - (0.15 if plinth.y < 1.0 else 0.0)
	for x: float in [west, east]:
		k.box(t, x, 0, 0.0, 0.24, h, 0.24, trim)
		k.box(t, x, 0, d, 0.24, h, 0.24, trim)
	if style == 0:
		# Modern cladding: a steel wainscot, and a light line down the corner post, where nothing else is hung.
		var c0 := -0.015 if plinth.x < 1.0 else 0.04
		var c1 := -0.015 if plinth.y < 1.0 else 0.04
		_around(k, t, w + c0 + c1, d, -0.05, 0.55, 1.25, gap, Color("8c8680"), CityMesh.CLAD, (c1 - c0) / 2)
		k.box(t, west, 0.6, -0.13, 0.12, h - 1.0, 0.03, Color("8ff0ee"))
		_neon(k, t, west, 0.7, -0.165, 0.05, h - 1.2)


## The four walls of a house whose front is cut open below the head of a shop. The parts of the front keep the
## place and the size of the whole wall in their paint, so courses run through and no ink is drawn where they meet.
func _cut_walls(k: CityMesh, t: Transform3D, w: float, d: float, h: float, gap: float, low: Color, high: Color, skin: int) -> void:
	var was := k.kind
	k.kind = skin
	var out := t.basis * Vector3.FORWARD
	for r: Rect2 in [Rect2(-w / 2, 0, w / 2 - gap, h), Rect2(gap, 0, w / 2 - gap, h), Rect2(-gap, CityInteriors.HEAD, gap * 2, h - CityInteriors.HEAD)]:
		for c: Vector2 in [Vector2(r.end.x, r.position.y), r.position, Vector2(r.position.x, r.end.y), r.end]:
			k.verts.append(t * Vector3(c.x, c.y, 0))
			k.normals.append(out)
			k.colors.append(k._ink(low.lerp(high, c.y / h)))
			k.uvs.append(Vector2(0.5 - c.x / w, c.y / h))
			k.sizes.append(Vector2(w, h))
	var p: Array[Vector3] = [Vector3(w / 2, 0, 0), Vector3(w / 2, 0, d), Vector3(-w / 2, 0, d), Vector3(-w / 2, 0, 0)]
	var up := Vector3(0, h, 0)
	for i in 3:
		k.quad2(t * p[i + 1], t * p[i], t * (p[i] + up), t * (p[i + 1] + up), low, high)
	k.kind = was


## Band of another surface round the foot of a house, `wide` across and `out` past its front and back, from `y`
## up by `h`. With `gap` it leaves the room of an open shop free.
func _around(k: CityMesh, t: Transform3D, wide: float, d: float, out: float, y: float, h: float, gap: float, col: Color, skin: int, shift := 0.0) -> void:
	if gap <= 0.0:
		k.faced_box(t, shift, y, d / 2, wide, h, d + out * 2, col, skin)
		return
	var deep := CityInteriors.DEPTH + 0.05
	k.faced_box(t, shift, y, (deep + d + out) / 2, wide, h, d + out - deep, col, skin)
	var left := shift - wide / 2
	var right := shift + wide / 2
	k.faced_box(t, (left - gap) / 2, y, (deep - out) / 2, -gap - left, h, deep + out, col, skin)
	k.faced_box(t, (gap + right) / 2, y, (deep - out) / 2, right - gap, h, deep + out, col, skin)


## Painted corner shade: wall foot, under the eave and on the pavement around.
static func occlude(k: CityMesh, t: Transform3D, w: float, d: float, h: float, gap := 0.0) -> void:
	_ring(k, t, w, d, 0.075, 0.05, 1.3, 0.6, 0.0, gap)
	_ring(k, t, w, d, 0.02, h - 0.9, h, 0.0, 0.5)
	var o := 1.1
	var x := w / 2
	var y := 0.085
	var inner: Array[Vector3] = [Vector3(-x, y, 0), Vector3(x, y, 0), Vector3(x, y, d), Vector3(-x, y, d)]
	var outer: Array[Vector3] = [Vector3(-x - o, y, -o), Vector3(x + o, y, -o), Vector3(x + o, y, d + o), Vector3(-x - o, y, d + o)]
	for i in 4:
		var j := (i + 1) % 4
		k.dim(t * inner[j], t * inner[i], t * outer[i], t * outer[j], 0.7, 0.0)


static func _ring(k: CityMesh, t: Transform3D, w: float, d: float, out: float, y0: float, y1: float, low: float, high: float, gap := 0.0) -> void:
	var x := w / 2 + out
	var c: Array[Vector2] = [Vector2(x, -out), Vector2(-x, -out), Vector2(-x, d + out), Vector2(x, d + out)]
	for i in 4:
		var a := c[i]
		var b := c[(i + 1) % 4]
		if i == 0 and gap > 0.0:
			# Nothing darkens the view into an open shop.
			for s: float in [1.0, -1.0]:
				k.dim(t * Vector3(s * x, y0, a.y), t * Vector3(s * gap, y0, a.y), t * Vector3(s * gap, y1, a.y), t * Vector3(s * x, y1, a.y), low, high)
			continue
		k.dim(t * Vector3(a.x, y0, a.y), t * Vector3(b.x, y0, b.y), t * Vector3(b.x, y1, b.y), t * Vector3(a.x, y1, a.y), low, high)


func _face_dim(k: CityMesh, t: Transform3D, x: float, w: float, y0: float, y1: float, z: float, low: float, high: float) -> void:
	k.dim(t * Vector3(x + w / 2, y0, z), t * Vector3(x - w / 2, y0, z), t * Vector3(x - w / 2, y1, z), t * Vector3(x + w / 2, y1, z), low, high)


## Meter, conduits, vents, notices and lamps: the working side of every facade.
func _services(k: CityMesh, t: Transform3D, w: float, h: float, floors: int, shop: bool, accent: Color, rng: RandomNumberGenerator, open := false) -> void:
	var f := k.fine()
	var steel := Color("a9b4c2")
	var dark := Color("4d4151")
	var s := 1.0 if rng.randf() < 0.5 else -1.0
	# Conduit climbing beside the corner post, with clips and a junction box per storey.
	var x := s * (w / 2 - 0.2)
	_claim(x - s * 0.05, 2.0, 0.28, h)
	f.box(t, x, 2.0, -0.17, 0.05, h - 2.4, 0.05, dark)
	f.box(t, x - s * 0.08, 2.4, -0.17, 0.04, h - 3.4, 0.04, steel)
	for i in int(h / 1.1):
		f.box(t, x - s * 0.04, 2.2 + i * 1.1, -0.168, 0.2, 0.04, 0.064, dark)
	for i in range(1, floors):
		f.box(t, x - s * 0.05, GROUND_H + (i - 1) * FLOOR_H + 0.12, -0.2, 0.26, 0.34, 0.14, steel)
	# Sagging cables between the junction boxes.
	for i in range(1, floors):
		var y := GROUND_H + (i - 1) * FLOOR_H + 0.3
		var last := t * Vector3(-w / 2 + 0.3, y + 0.05, -0.12)
		for q in range(1, 7):
			var u := q / 6.0
			var next := t * Vector3(lerpf(-w / 2 + 0.3, w / 2 - 0.3, u), y + 0.05 - sin(u * PI) * 0.16, -0.12)
			f.strut(last, next, 0.025, 0.025, dark)
			last = next
		if rng.randf() < 0.75:
			var vx := rng.randf_range(-w * 0.35, w * 0.35)
			var vy := y + 2.32
			_claim(vx, vy, 0.36, 0.26)
			f.box(t, vx, vy, -0.05, 0.36, 0.26, 0.1, steel)
			for q in 3:
				f.box(t, vx, vy + 0.05 + q * 0.07, -0.11, 0.3, 0.025, 0.04, dark)
	if not shop:
		var mx := -s * (w / 2 - 0.45)
		# At reading height when there is bare wall near the corner, else low, under the window sill.
		var at := _bare(mx, 0.1, 0.38, 1.34, w / 2 - 0.4, 0.8)
		var my := 0.95
		if is_nan(at):
			at = _bare(mx, 0.1, 0.38, 0.72, w / 2 - 0.4)
			my = 0.34
		if not is_nan(at):
			_claim(at, 0.1, 0.38, my + 0.38)
			f.box(t, at, my, -0.1, 0.34, 0.46, 0.2, Color("dfe6ee"))
			f.box(t, at, my + 0.19, -0.21, 0.2, 0.18, 0.02, Color("2f4a7c"))
			f.box(t, at - 0.1, 0.1, -0.1, 0.05, my - 0.1, 0.05, steel)
			f.box(t, at + 0.1, 0.1, -0.1, 0.05, my - 0.1, 0.05, accent)
		for q in 2:
			var design := rng.randi()
			var py := 1.25 + rng.randf() * 0.25
			var px := _bare(mx + s * (0.5 + q * 0.42), py, 0.36, 0.48, w / 2 - 0.35, 1.5)
			if not is_nan(px): # notices go on bare wall or not at all
				_claim(px, py, 0.36, 0.48)
				f.add(CityWalls.notice(design), t * Transform3D(Basis(Vector3.BACK, (design % 5 - 2) * 0.02), Vector3(px, py, -0.065)))
	else:
		# Brackets and a front bar carry the awning; a lamp lights the board.
		for q: float in [-1.0, 1.0]:
			f.strut(t * Vector3(q * (w / 2 - 0.25), 2.2, -0.1), t * Vector3(q * (w / 2 - 0.25), 2.42, -1.32), 0.045, 0.045, dark)
			f.strut(t * Vector3(q * (w * 0.28), 3.95, -0.1), t * Vector3(q * (w * 0.28), 4.05, -0.6), 0.04, 0.04, dark)
			f.box(t, q * w * 0.28, 3.92, -0.62, 0.34, 0.12, 0.2, accent)
		f.box(t, 0, 2.36, -1.34, w - 0.4, 0.045, 0.045, dark)
		# Hanging tab at walking height, seen when looking along the street.
		var hx := -s * (w / 2 - 0.55)
		f.box(t, hx, 2.0, -0.78, 0.05, 0.5, 0.5, accent)
		f.box(t, hx, 2.08, -0.78, 0.07, 0.34, 0.34, Color("fff6e2"))
		for q: float in [-1.0, 1.0]:
			CityArena._crest(f, t * Transform3D(Basis(Vector3.UP, q * PI / 2), Vector3(hx - q * 0.042, 2.25, -0.78)), 0.1, int(w * 10.0), accent)
		for q in 2:
			# Card in the window: the mark of the house over two lines.
			var tint := rng.randi() % 3
			if open:
				continue # no glass to stick it on
			var card := t.translated_local(Vector3(-w * 0.3 + q * w * 0.62, 1.9, -0.18))
			CityProps._plate(f, card, 0, 0, 0, 0.3, 0.24, [Color("ffd98a"), Color("ff9d86"), Color("9fe3df")][tint])
			CityArena._crest(f, card.translated_local(Vector3(0.08, 0.13, -0.006)), 0.042, tint + q, dark)
			for n in 3:
				CityProps._plate(f, card, -0.05 if n < 2 else 0.0, 0.16 - n * 0.055, -0.006, 0.13 if n < 2 else 0.22, 0.02, dark)


func _home_front(k: CityMesh, t: Transform3D, w: float, trim: Color, accent: Color, rng: RandomNumberGenerator) -> void:
	var door_x := rng.randf_range(-w / 2 + 1.3, w / 2 - 1.3)
	_door_x = door_x
	k.add(_stamp("door", accent, trim), t.translated_local(Vector3(door_x, 0.06, 0)))
	_note_door(t, door_x)
	_claim(door_x, 0, 1.75, 2.45)
	_claim(door_x, 2.45, 2.15, 0.8)
	var x := -w / 2 + 1.25
	while x < w / 2 - 1.0:
		if absf(x - door_x) > 1.7:
			_claim(x, 0.86, 2.05, 1.65)
			k.add(_stamp("lattice" if rng.randf() < 0.45 else "wide", accent, trim), t.translated_local(Vector3(x, 1.0, 0)))
			x += 2.1
		else:
			x += 0.3
	# Small tiled canopy over the entrance.
	k.beam(t * Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(door_x, 2.95, -0.55)), Vector3(2.1, 0.1, 1.2), CityMesh.shade(trim, -0.1))
	_face_dim(k, t, door_x, 2.0, 1.5, 2.85, -0.19, 0.0, 0.75)
	# A slim brace under each end: a solid cheek reads as a blank board from along the street.
	for s: float in [-1.0, 1.0]:
		k.beam(t * Transform3D(Basis(Vector3.RIGHT, 0.555), Vector3(door_x + s * 0.95, 2.585, -0.42)), Vector3(0.07, 0.07, 0.9), trim)
	# Letter box beside the openings; where windows fill the wall it hangs under the sill.
	var ly := 1.2
	var lx := _bare(w / 2 - 0.6, ly, 0.49, 0.62, w / 2 - 0.6, 0.8)
	if is_nan(lx):
		ly = 0.2
		lx = _bare(w / 2 - 0.6, ly, 0.49, 0.62, w / 2 - 0.6)
	if not is_nan(lx):
		_claim(lx, ly, 0.49, 0.62)
		k.box(t, lx, ly, -0.12, 0.45, 0.6, 0.22, Color("b9c3cf"))
		var f := k.fine()
		var face := t.translated_local(Vector3(lx, ly, -0.236))
		CityProps._plate(f, face, 0, 0.42, 0, 0.33, 0.07, Color("3f3a45"))
		CityProps._plate(f, face, 0, 0.49, -0.004, 0.37, 0.02, Color("e6ebf0"))
		CityProps._plate(f, face, 0, 0.06, 0, 0.35, 0.28, Color("a3aebb"))
		CityProps._plate(f, face, 0.05, 0.22, -0.004, 0.18, 0.06, Color("fff6e2"))
		CityProps._plate(f, face, -0.12, 0.14, -0.004, 0.035, 0.06, Color("e3c274"))


func _openings(k: CityMesh, t: Transform3D, w: float, d: float, floors: int, trim: Color, accent: Color, style: int, rng: RandomNumberGenerator, shop: bool, unit_floor: int) -> void:
	var bays := maxi(2, int(w / 2.3))
	var step := (w - 0.8) / bays
	var kinds: Array[String] = ["sash", "shutter", "wide", "lattice"]
	for f in range(1, floors):
		var y := GROUND_H + (f - 1) * FLOOR_H
		var kind := kinds[(rng.randi() + style) % 4]
		var balcony := rng.randf() < 0.42 and not (shop and f <= 2)
		if balcony:
			_balcony(k, t.translated_local(Vector3(0, y - 0.06, 0)), w - 0.9, trim, accent, rng)
			_claim(0, y - 0.65, w - 0.9, 2.8)
			kind = "tall"
		for i in bays:
			var x := -w / 2 + 0.4 + step * (i + 0.5)
			k.add(_stamp(kind, accent, trim), t.translated_local(Vector3(x, y + (0.12 if balcony else 0.85), 0)))
			if not balcony:
				_claim(x, y + 0.6, {"sash": 1.6, "shutter": 2.15}.get(kind, 2.1), 1.9)
			if not balcony and rng.randf() < 0.22:
				_flower_box(k, t.translated_local(Vector3(x, y + 0.55, -0.32)), rng)
				_claim(x, y + 0.55, 1.2, 0.6)
			elif not balcony and rng.randf() < 0.18:
				_claim(x, y + 2.05, 1.65, 0.6)
				k.beam(t * Transform3D(Basis(Vector3.RIGHT, -0.55), Vector3(x, y + 2.35, -0.38)), Vector3(1.6, 0.05, 0.9), accent)
	# Side and rear walls get fewer, plainer windows plus services.
	for f in floors:
		var y := 1.2 if f == 0 else GROUND_H + (f - 1) * FLOOR_H + 0.85
		for s: float in [-1.0, 1.0]:
			var side := t * Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * w / 2, y, 0))
			var wall := _sides[1 if s > 0.0 else 0]
			# Beside an escape stair the front bay stays bare for its flights, and every landing has its window.
			var escape := _run == 2 and s == _run_flank and f > 0
			for z: float in [d * 0.3, d * 0.72]:
				if rng.randf() < 0.8 and not (escape and z < d * 0.5):
					_flank_window(k, side.translated_local(Vector3(s * z, 0, 0)), _stamp("small", accent, trim), y, _neighbour(s, 0 if z < d * 0.5 else 2), wall)
			var unit := rng.randf() < 0.35
			var by := _neighbour(s, 1)
			if escape:
				_flank_window(k, side.translated_local(Vector3(s * d * 0.5, 0, 0)), _stamp("small", accent, trim), y, by, wall)
			elif unit:
				# It stands out further than the gap to a house next door, so it stays above that roof.
				if by == null or by.floors < f:
					_ac_unit(k, side.translated_local(Vector3(s * d * 0.5, -0.4, 0)))
					wall.mark(side * Vector3(s * d * 0.5, -0.4, 0), 1.1, -0.15, 0.8)
			elif f > 0 and d >= 8.0: # a deep flank is a wall of its own: it gets a middle window
				_flank_window(k, side.translated_local(Vector3(s * d * 0.51, 0, 0)), _stamp("small", accent, trim), y, by, wall)
		var back := t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, y, d))
		for i in bays:
			if rng.randf() < 0.7:
				k.add(_stamp("small" if i % 2 else "sash", accent, trim), back.translated_local(Vector3(-w / 2 + 0.4 + step * (i + 0.5), 0, 0)))
				_sides[2].window(back * Vector3(-w / 2 + 0.4 + step * (i + 0.5), 0, 0), SMALL if i % 2 else SASH)
	var pipe := w / 2 - 0.28 if rng.randf() < 0.5 else -w / 2 + 0.28
	k.box(t, pipe, 0.1, -0.09, 0.11, GROUND_H + (floors - 1) * FLOOR_H, 0.11, Color("a39e97"))
	if floors > 2: # downpipes on the flanks, held by a clip at every floor
		for s: float in [-1.0, 1.0]:
			k.box(t, s * (w / 2 + 0.07), 0.1, d * 0.9, 0.1, GROUND_H + (floors - 1) * FLOOR_H - 0.1, 0.1, Color("a39e97"))
			_sides[1 if s > 0.0 else 0].mark(t * Vector3(s * w / 2, 0, d * 0.9), 0.3, 0.0, floors * GROUND_H)
			for f in range(1, floors):
				k.box(t, s * (w / 2 + 0.06), GROUND_H + (f - 1) * FLOOR_H + 0.3, d * 0.9, 0.14, 0.06, 0.16, Color("7d7873"))
	_claim(pipe, 0.1, 0.15, GROUND_H + (floors - 1) * FLOOR_H)
	if floors > 1 and rng.randf() < 0.4:
		_units.append(Vector2(-pipe * 0.86, unit_floor))


func _neon(k: CityMesh, t: Transform3D, x: float, y: float, z: float, w: float, h: float, col := Color("5fe0e6")) -> void:
	k.kind = CityMesh.NEON
	k.box(t, x, y, z, w, h, 0.05, col)
	k.kind = CityMesh.PAINT


## Mid-rise floors: long window bands on every side, one face each, with a sill and fins.
func _ribbons(k: CityMesh, t: Transform3D, w: float, d: float, floors: int, wall: Color, trim: Color, style: int, rng: RandomNumberGenerator, shop: bool) -> void:
	var faces: Array[Transform3D] = [t, t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, d)),
		t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(w / 2, 0, d / 2)), t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-w / 2, 0, d / 2))]
	var life := RandomNumberGenerator.new()
	life.seed = hash([CityLayout.SEED + 53, t.origin])
	for n in 4:
		var f := faces[n]
		var wide := (w if n < 2 else d) - 1.1
		# On the flank of an escape stair the band stops short of the front corner, where the flights climb.
		var shift := 0.0
		if _run == 2 and n > 1 and (n == 2) == (_run_flank > 0.0):
			wide -= 1.6
			shift = _run_flank * 0.8
		var parts := 1 if style % 2 == 0 or n > 1 else 2
		var span := wide / parts
		var by: CityLayout.Lot = _neighbour(1.0 if n == 2 else -1.0, 1) if n >= 2 else null
		for level in range(1, floors):
			if by and level < by.floors:
				continue
			var y := GROUND_H + (level - 1) * FLOOR_H + 0.95
			if n > 0:
				_sides[[2, 1, 0][n - 1]].mark(f * Vector3(shift, y, 0), wide + 0.3, -0.3, 1.75)
			else:
				_claim(shift, y - 0.2, wide + 0.3, 1.9)
			for i in parts:
				var x := shift - wide / 2 + span * (i + 0.5)
				var half := span / 2 - (0.0 if parts == 1 else 0.3)
				k.glass(f * Vector3(x + half, y, -0.03), f * Vector3(x - half, y, -0.03), f * Vector3(x - half, y + 1.5, -0.03), f * Vector3(x + half, y + 1.5, -0.03))
				k.trim_box(f, x, y - 0.14, -0.1, half * 2 + 0.16, 0.14, 0.2, trim)
				k.trim_box(f, x, y + 1.5, -0.08, half * 2 + 0.16, 0.1, 0.16, CityMesh.shade(wall, 0.02))
				if n == 0:
					_band_life(k, f, x, y, half * 2, life)
				_face_dim(k, f, x, half * 2, y + 1.12, y + 1.5, -0.045, 0.0, 0.7)
				_face_dim(k, f, x, half * 2, y - 0.5, y - 0.14, -0.022, 0.0, 0.5)
		if n == 0 and style == 3:
			# Over a shop the fins start clear of the name board and its light.
			var foot := GROUND_H + (0.42 if shop else 0.0)
			for i in 3:
				var x := -wide / 2 + wide * i / 2.0
				k.trim_box(f, x, foot, -0.14, 0.22, GROUND_H + (floors - 1) * FLOOR_H - foot, 0.28, CityMesh.shade(wall, 0.1))
				_claim(x, foot, 0.24, floors * FLOOR_H)
	for i in 1 + rng.randi() % 3:
		var ux := rng.randf_range(-0.3, 0.3) * w
		_units.append(Vector2(ux, 2 + rng.randi() % (floors - 2)))


## What shows behind one window band of a front, pane by pane as the bars divide it: a blind let down as far as
## whoever works there likes it, or a pair of curtains drawn back.
func _band_life(k: CityMesh, f: Transform3D, x: float, y: float, wide: float, dice: RandomNumberGenerator) -> void:
	var panes := int(wide / 1.25) if wide > 2.5 else 1
	var pane := wide / panes
	var fine := k.fine()
	for i in panes:
		var px := x - wide / 2 + pane * (i + 0.5)
		var roll := dice.randf()
		var cloth: Color = [Color("f4efe4"), Color("dfe3e4"), Color("e9dcc0"), Color("cfe0dc")][dice.randi() % 4]
		if roll < 0.4:
			var drop: float = [0.45, 0.45, 0.8, 1.15][dice.randi() % 4]
			CityProps._plate(k, f, px, y + 1.5 - drop, -0.05, pane - 0.2, drop, cloth)
			fine.kind = CityMesh.PLAIN
			CityProps._plate(fine, f, px, y + 1.5 - drop, -0.054, pane - 0.2, 0.035, CityMesh.shade(cloth, -0.3))
			if drop > 0.5:
				CityProps._plate(fine, f, px, y + 1.5 - drop * 0.5, -0.054, pane - 0.2, 0.012, CityMesh.shade(cloth, -0.14))
			fine.kind = CityMesh.PAINT
		elif roll < 0.52:
			var tint := ACCENTS[dice.randi() % ACCENTS.size()].lerp(cloth, 0.6)
			for s: float in [-1.0, 1.0]:
				CityProps._plate(k, f, px + s * (pane / 2 - 0.26), y + 0.02, -0.05, 0.3, 1.46, tint)


## Translucent panel with one of the town's own symbols: wave, wind key, spark or gears.
func _holo_sign(k: CityMesh, t: Transform3D, w: float, h: float, floors: int, rng: RandomNumberGenerator) -> void:
	var tint: Color = [Color("5fe0e6"), Color("5fe0e6"), Color("58a8ff"), Color("ffb83d")][rng.randi() % 4]
	var icon := rng.randi() % 4
	var at := t.translated_local(Vector3((w * 0.25) * (1 if rng.randf() < 0.5 else -1), GROUND_H + 2.0, -0.75))
	var size := Vector2(2.0, 1.4)
	if floors >= 5 and (floors + int(absf(t.origin.x) + absf(t.origin.z))) % 3 != 0:
		_billboard(k, t, w, h, rng_of(t))
		_hoarding = true
		return
	if floors >= 5:
		at = t.translated_local(Vector3(0, h + 2.1, 0.8))
		size = Vector2(3.6, 2.2)
		for s: float in [-1.4, 1.4]:
			k.box(at, s, -2.0, 0.1, 0.12, 2.0, 0.12, Color("4a4d52"))
	else:
		k.box(at, 0, -0.9, 0.4, 0.08, 0.08, 0.7, Color("4a4d52"))
		var mid := t.affine_inverse() * at.origin
		_claim(mid.x, mid.y - 1.0, 2.0, 1.8)
	holo_panel(light, holo, at, size, tint, icon)


static func rng_of(t: Transform3D) -> RandomNumberGenerator:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([CityLayout.SEED + 3, t.origin])
	return dice


static func holo_panel(k: CityMesh, veil: CityMesh, t: Transform3D, size: Vector2, tint: Color, icon: int) -> void:
	var a := size * 0.5
	veil.quad(t * Vector3(a.x, -a.y, 0), t * Vector3(-a.x, -a.y, 0), t * Vector3(-a.x, a.y, 0), t * Vector3(a.x, a.y, 0), tint)
	var u := size.y * 0.3
	var lines: Array[PackedVector2Array] = []
	match icon:
		0:
			for y: float in [-0.5, 0.35]:
				lines.append(PackedVector2Array([Vector2(-1.3, y), Vector2(-0.65, y + 0.5), Vector2(0, y), Vector2(0.65, y + 0.5), Vector2(1.3, y)]))
		1:
			lines.append(PackedVector2Array([Vector2(0, -1), Vector2(0, 0.1), Vector2(-0.9, 0.2), Vector2(-0.9, 0.9), Vector2(0, 0.1), Vector2(0.9, 0.9), Vector2(0.9, 0.2), Vector2(0, 0.1)]))
		2:
			lines.append(PackedVector2Array([Vector2(0.3, 1), Vector2(-0.5, -0.05), Vector2(0.4, 0.05), Vector2(-0.3, -1)]))
		3:
			for r: float in [0.95, 0.4]:
				var ring := PackedVector2Array()
				for i in 9:
					ring.append(Vector2.from_angle(TAU * i / 8.0 + 0.39) * r)
				lines.append(ring)
	k.kind = CityMesh.NEON
	for line in lines:
		for i in line.size() - 1:
			k.strut(t * Vector3(line[i].x * u, line[i].y * u, 0), t * Vector3(line[i + 1].x * u, line[i + 1].y * u, 0), 0.07, 0.07, tint.lerp(Color.WHITE, 0.25), t.basis.z)
	k.kind = CityMesh.PAINT


func _balcony(k: CityMesh, t: Transform3D, w: float, trim: Color, accent: Color, rng: RandomNumberGenerator) -> void:
	k.box(t, 0, 0, -0.55, w, 0.16, 1.1, CityMesh.shade(trim, 0.15))
	_face_dim(k, t, 0, w, -1.3, 0.0, -0.03, 0.0, 0.75)
	var props := maxi(2, int(w / 2.0))
	for i in props + 1:
		var bx := -w / 2 + 0.12 + (w - 0.24) * i / props
		k.fine().strut(t * Vector3(bx, -0.55, -0.04), t * Vector3(bx, -0.02, -0.8), 0.06, 0.06, trim)
	k.box(t, 0, 1.02, -1.05, w, 0.08, 0.1, trim)
	var solid := rng.randf() < 0.3
	if solid:
		k.box(t, 0, 0.2, -1.05, w, 0.75, 0.05, accent.lerp(Color.WHITE, 0.25))
	else:
		k.box(t, 0, 0.22, -1.05, w, 0.05, 0.05, trim)
		var n := int(w / 0.34)
		for i in n + 1:
			k.fine().box(t, -w / 2 + w * i / n, 0.16, -1.05, 0.045, 0.88, 0.045, trim)
	for x: float in [-w / 2, w / 2]:
		k.box(t, x, 0.16, -0.52, 0.05, 0.94, 0.96, trim)
	for i in rng.randi_range(1, 3):
		_pot(k, t.translated_local(Vector3(rng.randf_range(-w / 2 + 0.3, w / 2 - 0.3), 0.16, -0.8)), 0.8, rng)
	if rng.randf() < 0.45:
		# Laundry day: a pole with cloths of different lengths.
		k.box(t, 0, 2.05, -0.95, w * 0.9, 0.04, 0.04, Color("d8d2c4"))
		for s: float in [-1.0, 1.0]: # uprights with a fork, standing on the slab behind the rail
			k.box(t, s * w * 0.44, 0.16, -0.95, 0.05, 1.98, 0.05, trim)
		var x := -w * 0.38
		while x < w * 0.38:
			var cw := rng.randf_range(0.4, 0.75)
			var ch := rng.randf_range(0.5, 0.95)
			var c := Color("fdfaf0") if rng.randf() < 0.5 else ACCENTS[rng.randi() % ACCENTS.size()].lerp(Color.WHITE, 0.35)
			k.box(t, x + cw / 2, 2.06 - ch, -0.95, cw, ch, 0.03, c)
			x += cw + rng.randf_range(0.08, 0.3)


func _flower_box(k: CityMesh, t: Transform3D, rng: RandomNumberGenerator) -> void:
	k.box(t, 0, 0, 0, 1.2, 0.24, 0.3, Color("9a6243"))
	greens(k.fine(), t.translated_local(Vector3(-0.3, 0.22, 0)), 0.3, 11, rng.randi() % 4)
	greens(k.fine(), t.translated_local(Vector3(0.3, 0.22, 0)), 0.3, 11, rng.randi() % 4)


func _pot(k: CityMesh, t: Transform3D, s: float, rng: RandomNumberGenerator) -> void:
	var c: Color = [Color("c9694a"), Color("3f7f96"), Color("e8dcc4")][rng.randi() % 3]
	k.cylinder(t, 0.11 * s, 0.17 * s, 0.3 * s, 8, c)
	greens(k.fine(), t.translated_local(Vector3(0, 0.28 * s, 0)), 0.3 * s, 14, rng.randi() % 6)


## Tuft of bent leaves around a point; blooms 0-3 also flower.
static func greens(k: CityMesh, t: Transform3D, r: float, n: int, bloom: int) -> void:
	k.add(CityFlora.sprig(n, bloom), t * Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3.ZERO))


func _ac_unit(k: CityMesh, t: Transform3D) -> void:
	k.box(t, 0, 0, -0.26, 0.86, 0.6, 0.36, Color("d3d7d9"))
	k.box(t, -0.14, 0.07, -0.45, 0.46, 0.46, 0.02, Color("5c6b80"))
	k.box(t, -0.14, 0.27, -0.465, 0.46, 0.05, 0.02, Color("c5ced6"))
	k.box(t, 0, -0.08, -0.22, 0.7, 0.08, 0.4, Color("88847f"))
	k.drip(t * Vector3(0.36, -1.0, -0.03), t * Vector3(-0.3, -1.0, -0.03), t * Vector3(-0.3, -0.06, -0.03), t * Vector3(0.36, -0.06, -0.03), 0.6)
	k.dim(t * Vector3(0.5, -0.4, -0.025), t * Vector3(-0.5, -0.4, -0.025), t * Vector3(-0.5, 0.02, -0.025), t * Vector3(0.5, 0.02, -0.025), 0.0, 0.7)


## The two leaves of a glazed shop door, `wide` across both, round the meeting bar and the pull the front already
## has: stiles, a head rail under the fanlight, kick plates, push bars, hinges, a closer and the card that says
## the shop is open. Nothing of it stands further out than the meeting bar, so the doorway is as wide as before.
func _shop_door(k: CityMesh, t: Transform3D, x: float, wide: float, trim: Color, paint: Color) -> void:
	var f := k.fine()
	var brass := Color("e3c274")
	var dark := CityMesh.shade(paint, -0.3)
	for s: float in [-1.0, 1.0]:
		k.trim_box(t, x + s * (wide / 2 - 0.05), 0.18, -0.09, 0.1, 1.96, 0.05, paint)
		f.trim_box(t, x + s * wide / 4, 1.02, -0.1, wide / 2 - 0.24, 0.04, 0.028, brass)
		for y: float in [0.6, 1.25, 1.9]:
			CityProps._plate(f, t, x + s * (wide / 2 - 0.05), y, -0.117, 0.035, 0.12, dark)
	k.trim_box(t, x - 0.12, 1.0, -0.097, 0.05, 0.4, 0.035, brass)
	k.trim_box(t, x, 0.18, -0.09, wide - 0.2, 0.3, 0.05, paint)
	k.trim_box(t, x, 2.14, -0.09, wide, 0.1, 0.05, paint)
	k.faced_box(t, x, 0.1, -0.06, wide + 0.06, 0.08, 0.12, Color("b9b6b1"), CityMesh.STONE)
	f.trim_box(t, x - wide / 4, 2.06, -0.1, 0.24, 0.06, 0.03, Color("5c6672"))
	var was := f.kind
	f.kind = CityMesh.PLAIN
	CityProps._plate(f, t, x, 0.2, -0.117, wide - 0.24, 0.02, brass)
	CityProps._plate(f, t, x, 0.18, -0.119, 0.012, 1.96, dark)
	# The card hangs inside the glass of one leaf, the hours are stuck on the other.
	var card := x - wide / 4
	CityProps._plate(f, t, card, 1.42, -0.083, 0.3, 0.2, Color("fdf6e4"))
	CityProps._plate(f, t, card, 1.53, -0.086, 0.3, 0.06, paint)
	CityProps._plate(f, t, card, 1.46, -0.086, 0.2, 0.02, Color("4a4d52"))
	CityProps._plate(f, t, card, 1.62, -0.083, 0.012, 0.12, Color("4a4d52"))
	CityProps._plate(f, t, x + wide / 4, 1.3, -0.083, 0.24, 0.17, Color("fdf6e4"))
	for n in 3:
		CityProps._plate(f, t, x + wide / 4 - 0.02 * n, 1.33 + n * 0.045, -0.086, 0.18 - n * 0.04, 0.018, Color("4a4d52") if n < 2 else paint)
	f.kind = was


## Glazed shop front with awning and lettered board. Reused by the arcade.
## `room` 1 leaves the front open, with its shutters up and the doors folded back, onto a stocked room; 2 does
## the same with a sparser room.
func storefront(k: CityMesh, t: Transform3D, w: float, accent: Color, trim: Color, word: String, rng: RandomNumberGenerator, room := 0) -> void:
	var inner := w - 0.7
	var door := rng.randi_range(0, 2)
	var pane := inner / 3.0
	if room > 0:
		CityInteriors.front(k, t, inner, door, CityMesh.shade(trim, -0.1), trim)
	else:
		k.box(t, 0, 0.1, 0.0, inner + 0.2, 2.75, 0.14, CityMesh.shade(trim, -0.1))
	for i in 3:
		var x := -inner / 2 + pane * (i + 0.5)
		var low := 0.18 if i == door else 0.75
		if room == 0:
			_glass(k, t.translated_local(Vector3(x, low, -0.08)), pane - 0.16, 2.7 - low)
		if i == door:
			_note_door(t, x)
			if room == 0:
				k.box(t, x, 0.18, -0.09, 0.07, 2.5, 0.05, trim)
				k.box(t, x + 0.12, 1.0, -0.12, 0.05, 0.4, 0.05, Color("e3c274"))
				_shop_door(k, t, x, pane - 0.16, trim, Color.from_hsv(accent.h, accent.s * 0.5, accent.v * 0.6))
			k.box(t, x, 2.5, -0.14, pane - 0.2, 0.12, 0.08, Color("9ff4f0"))
		else:
			k.box(t, x, 0.12, -0.1, pane - 0.1, 0.6, 0.1, Color.from_hsv(accent.h, accent.s * 0.5, accent.v * 0.6))
			_goods(k, t.translated_local(Vector3(x, 0.76, -0.1)), pane - 0.3, word, i, rng, room > 0)
	if room > 0:
		CityInteriors.room(k, t, inner, door, word, accent, room == 2)
		_face_dim(k, t, 0, inner, 2.2, 2.85, -0.2, 0.0, 0.5)
	else:
		_face_dim(k, t, 0, inner, 1.5, 2.85, -0.2, 0.0, 0.8)
	awning(k, t.translated_local(Vector3(0, 2.95, -0.05)), w - 0.3, 1.35, accent, Color("fff8e8"))
	var board := accent if rng.randf() < 0.5 else Color("fdf3dc")
	k.box(t, 0, 3.02, -0.12, w - 0.5, 0.78, 0.18, trim)
	k.box(t, 0, 3.1, -0.2, w - 0.7, 0.62, 0.08, board)
	if rng.randf() < 0.4:
		_neon(k, t, 0, 3.8, -0.24, w - 0.7, 0.05)
	_board_print(k, t.translated_local(Vector3(0, 3.1, -0.25)), w - 0.7, word, Color("fff8e8") if board == accent else Color("2f2730"), Color("fff8e8") if board == accent else accent)
	if rng.randf() < 0.6:
		var row := Vector2(INF, -INF)
		for i in 3:
			# From the corner, or from the far jamb when the door stands in that bay.
			var x := -w / 2 + 0.7 + i * 0.62 if door > 0 else pane - inner / 2 + 0.33 + i * 0.62
			# A crate that would reach into a middle door only draws its dice.
			var into := CityMesh.new() if door == 1 and x + 0.28 > 0.05 - pane / 2 else k
			if into == k:
				row = Vector2(minf(row.x, x - 0.28), maxf(row.y, x + 0.28))
			# Tight against the shop front: the guide strip of the avenues runs 0.47 m out. Only who sells food
			# sets out produce; the rest have a delivery standing there, and the crate draws its dice alone.
			var fresh := word in FRESH
			produce(into if fresh else CityMesh.new(), t.translated_local(Vector3(x, 0, -0.27)), 0.56, 0.42, 0.36, i + rng.randi() % 5, rng)
			if into == k and not fresh:
				_carton(k, t.translated_local(Vector3(x, 0, -0.27)), i)
		if row.x < row.y:
			var a := t * Vector3(row.x, 0, -0.27)
			var b := t * Vector3(row.y, 0, -0.27)
			stalls.append(Vector4(a.x, a.z, b.x, b.z))


## Print of a name board `w` wide, from end to end: the mark of the house at both, two lines, and the trade once
## in the middle. The same word twice on one board reads as a mistake.
func _board_print(k: CityMesh, t: Transform3D, w: float, word: String, ink: Color, mark: Color) -> void:
	var f := k.fine()
	for s: float in [-1.0, 1.0]:
		CityArena._crest(f, t.translated_local(Vector3(s * (w / 2 - 0.4), 0.31, -0.02)), 0.15, hash(word) % 4, mark)
	for y: float in [0.05, 0.545]:
		CityProps._plate(f, t, 0, y, -0.012, w - 0.12, 0.022, mark)
	CityWalls.lettering(k, t.translated_local(Vector3(0, 0.31, -0.02)), word, 0.42, ink, w - 1.5)


## Window display on the glass line, matched to the trade on the board. `w` is the clear width.
## Shapes and colours come from dice of their own, so changing a display leaves the rest of the house as it is.
func _goods(k: CityMesh, t: Transform3D, w: float, word: String, slot: int, rng: RandomNumberGenerator, open := false) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([t.origin, word, slot, rng.seed])
	var f := k.fine()
	var tone := func() -> Color: return ACCENTS[dice.randi() % ACCENTS.size()].lerp(Color.WHITE, 0.2)
	# Back panel in a deep tone, a stepped stand with a cloth and a lit sill: every trade shares the stage.
	var back: Color = [Color("4a5a66"), Color("5e4f4a"), Color("3f5a58"), Color("5a4a60")][dice.randi() % 4]
	if not open:
		k.quad(t * Vector3(w / 2, 0, -0.005), t * Vector3(-w / 2, 0, -0.005), t * Vector3(-w / 2, 1.42, -0.005), t * Vector3(w / 2, 1.42, -0.005), back)
		_face_dim(k, t, 0, w, 0.9, 1.42, -0.01, 0.0, 0.7)
	k.trim_box(t, 0, 0, -0.16, w, 0.1, 0.3, Color("e9dfca"))
	k.trim_box(t, 0, 0.1, -0.09, w * 0.94, 0.34, 0.16, Color("d8c9ac"))
	if not open:
		k.kind = CityMesh.NEON
		k.trim_box(t, 0, 1.4, -0.06, w * 0.94, 0.04, 0.1, Color("ffe9b8"))
		k.kind = CityMesh.PAINT
	# With the front open there is no back panel: nothing is hung, and what stood against it stands on the step.
	if not open and word not in ["FABRICS", "PAPER", "BOOKS", "CLOCKS", "OPTICS"]:
		# Crest of the house painted on the panel between two lines.
		CityArena._crest(f, t.translated_local(Vector3(0, 1.12, -0.012)), 0.13, hash(word) % 4, back.lerp(Color("f6e6c4"), 0.6))
		for q: float in [-1.0, 1.0]:
			f.trim_box(t, q * w * 0.29, 1.1, -0.008, w * 0.26, 0.025, 0.012, back.lerp(Color("f6e6c4"), 0.45))
	var low := t.translated_local(Vector3(0, 0.1, -0.22))
	var high := t.translated_local(Vector3(0, 0.44, -0.1))
	match word:
		"PARTS", "MOTORS", "DRONES", "CIRCUITS", "WELDING", "BATTERIES":
			for n in 3:
				CityTech.spare(f, high.translated_local(Vector3((n - 1) * w * 0.3, 0, 0)), (n + slot) % 4, tone.call(), 0.95)
			for n in 4:
				var at := low.translated_local(Vector3((n - 1.5) * w * 0.23, 0, 0))
				match word:
					"BATTERIES":
						f.add(_ware("battery", tone.call()), at)
					"CIRCUITS":
						f.box(at, 0, 0.02, 0, 0.26, 0.2, 0.02, Color("2f7a5c"))
						f.box(at, 0.03, 0.08, -0.02, 0.09, 0.08, 0.02, Color("2f2730"))
						f.box(at, -0.08, 0.05, -0.02, 0.03, 0.13, 0.01, Color("e3c274"))
					_:
						f.add(_ware("wheel", Color("c5a25c") if n % 2 else Color("a9b4c2")), at * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.13, 0.02)))
		"FABRICS":
			for n in 0 if open else 5:
				var x := (n - 2) * w * 0.19
				var long := dice.randf_range(0.5, 0.8)
				var c: Color = tone.call()
				# Cloth over a rail falls in two folds and shows a hem.
				for q: float in [-1.0, 1.0]:
					f.quad(t * Vector3(x + q * w * 0.04 + w * 0.045, 1.3 - long, -0.12 - q * 0.02), t * Vector3(x + q * w * 0.04 - w * 0.045, 1.3 - long, -0.12 + q * 0.02), t * Vector3(x + q * w * 0.04 - w * 0.045, 1.3, -0.12), t * Vector3(x + q * w * 0.04 + w * 0.045, 1.3, -0.12), CityMesh.shade(c, q * 0.07))
				f.box(t, x, 1.3 - long + 0.04, -0.15, w * 0.17, 0.05, 0.02, Color("fdf3dc"))
				_print_cloth(f, t.translated_local(Vector3(x, 1.3 - long + 0.1, -0.146)), w * 0.16, long - 0.14, (n + slot) % 3, c)
			if open:
				for n in 3:
					for fold in 2 + (n + slot) % 3:
						f.trim_box(high, (n - 1) * w * 0.3, fold * 0.055, 0, w * 0.22, 0.05, 0.14, tone.call())
			else:
				f.box(t, 0, 1.29, -0.11, w * 0.96, 0.035, 0.035, Color("e3c274"))
			for n in 4:
				# Bolts lying on the step, their rolled ends towards the street.
				var end := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3((n - 1.5) * w * 0.22, 0.19, 0))
				f.add(_ware("bolt", tone.call()), t * end)
		"PAPER", "BOOKS":
			for row in 1 if open else 2:
				var x := -w * 0.45
				while x < w * 0.42:
					var thick := dice.randf_range(0.05, 0.1)
					var tall := dice.randf_range(0.24, 0.36)
					var lean := 0.16 if dice.randf() < 0.14 else 0.0
					var c: Color = tone.call()
					var book := t * Transform3D(Basis(Vector3.BACK, lean), Vector3(x + thick / 2, 0.44 + row * 0.44, -0.1))
					f.trim_box(book, 0, 0, 0, thick * 0.9, tall, 0.14, c)
					# A band and the title down the spine, flat on the cloth.
					for bar: Vector3 in [Vector3(0.45, 0.72, 0.8), Vector3(0.45, 0.1, 0.13), Vector3(0.14, 0.24, 0.62)]:
						f.quad(book * Vector3(thick * bar.x, tall * bar.y, -0.142), book * Vector3(-thick * bar.x, tall * bar.y, -0.142), book * Vector3(-thick * bar.x, tall * bar.z, -0.142), book * Vector3(thick * bar.x, tall * bar.z, -0.142), Color("fdf3dc") if bar.x > 0.2 else CityMesh.shade(c, -0.45))
					x += thick + (0.05 if lean > 0.0 else 0.004)
				if row == 0 and not open:
					_shelf(k, t, w, 0.84)
			for n in 3:
				# Open volumes on the step, or fans of folded paper.
				for q: float in [-1.0, 1.0]:
					f.add(_ware("page" if word == "BOOKS" else "fold", Color("fdf6e4") if word == "BOOKS" else tone.call()), low * Transform3D(Basis(Vector3.UP, q * 0.35) * Basis(Vector3.RIGHT, 0.5), Vector3((n - 1) * w * 0.3 + q * 0.085, 0.12, 0)))
		"CLOCKS", "OPTICS":
			for n in 3 if open else 6:
				var at := Vector3((n % 3 - 1) * w * 0.3, 0.72 + (n / 3) * 0.42, -0.02)
				if open:
					# No panel to hang them on: each stands on a foot of its own.
					var slim := word == "OPTICS"
					at = Vector3(at.x, 0.6 if slim else 0.68, -0.03)
					f.trim_box(t, at.x, 0.44, -0.05 if slim else -0.07, 0.05 if slim else 0.16, 0.16 if slim else (0.05 if n % 2 else 0.09), 0.05 if slim else 0.1, Color("7a4f38"))
				if word == "CLOCKS":
					var r := 0.19 if n % 2 else 0.15
					var dial := t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), at)
					f.cylinder(dial, r, r, 0.08, 14, [Color("b0793f"), Color("2f6d78"), Color("8a3f3a")][n % 3], true, Color("fdf6e4"))
					for q in 8:
						# Hours painted on the dial, the quarters longer.
						var out := Vector3(sin(TAU * q / 8), cos(TAU * q / 8), 0)
						var wide := Vector3(out.y, -out.x, 0) * (0.008 if q % 2 else 0.011)
						var from := at + Vector3(0, 0, -0.083) + out * r * (0.8 if q % 2 else 0.7)
						var to := at + Vector3(0, 0, -0.083) + out * r * 0.9
						f.quad(t * (from + wide), t * (from - wide), t * (to - wide), t * (to + wide), Color("8a3f3a") if q == 0 else Color("4a4d52"))
					f.strut(t * (at + Vector3(0, 0, -0.09)), t * (at + Vector3(0.0, r * 0.7, -0.09)), 0.015, 0.02, Color("2f2730"), t.basis.z)
					f.strut(t * (at + Vector3(0, 0, -0.09)), t * (at + Vector3(-r * 0.5, -r * 0.15, -0.09)), 0.015, 0.025, Color("2f2730"), t.basis.z)
				else:
					for q: float in [-1.0, 1.0]:
						f.cylinder(t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), at + Vector3(q * 0.09, 0, -0.03)), 0.075, 0.075, 0.03, 9, tone.call(), true, Color("9fd6e4"))
					f.box(t, at.x, at.y + 0.01, -0.06, 0.06, 0.02, 0.02, Color("2f2730"))
			for n in 3:
				var at := low.translated_local(Vector3((n - 1) * w * 0.3, 0, 0))
				f.box(at, 0, 0, 0, 0.2, 0.04, 0.12, Color("7a4f38"))
				if word == "CLOCKS":
					f.wind_key(at.translated_local(Vector3(0, 0.04, 0)), 0.3, Color("d9a854"))
				else:
					f.strut(at * Vector3(0.1, 0.1, 0.02), at * Vector3(-0.12, 0.26, -0.02), 0.07, 0.07, Color("d9a854"))
		"RADIO":
			for n in 3:
				var at := high.translated_local(Vector3((n - 1) * w * 0.31, 0, 0))
				var c: Color = tone.call()
				f.box(at, 0, 0, 0, w * 0.25, 0.34, 0.16, c)
				f.box(at, w * 0.045, 0.06, -0.085, w * 0.12, 0.2, 0.02, Color("fdf3dc"))
				for q in 3:
					f.box(at, w * 0.045, 0.09 + q * 0.055, -0.1, w * 0.1, 0.02, 0.01, Color("4a4d52"))
				f.cylinder(at * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(-w * 0.07, 0.2, -0.08)), 0.05, 0.045, 0.03, 9, Color("e3c274"))
				f.strut(at * Vector3(0.1, 0.34, 0), at * Vector3(0.24, 0.72, 0), 0.015, 0.015, Color("c5ced6"))
				# A carrying handle, the needle on its scale and a small knob under the big one.
				f.trim_box(at, -w * 0.02, 0.38, 0, w * 0.13, 0.025, 0.03, Color("4a4d52"))
				for q: float in [-1.0, 1.0]:
					f.trim_box(at, -w * 0.02 + q * w * 0.058, 0.34, 0, 0.02, 0.04, 0.03, Color("4a4d52"))
				f.trim_box(at, w * 0.045 + (n - 1) * w * 0.025, 0.07, -0.101, 0.012, 0.18, 0.006, Color("c9402f"))
				f.trim_box(at, -w * 0.07, 0.06, -0.085, 0.05, 0.05, 0.02, Color("4a4d52"))
			for n in 4:
				f.box(low, (n - 1.5) * w * 0.22, 0, 0, w * 0.15, 0.13, 0.1, tone.call())
		"FLOWERS", "TEA", "FRUIT":
			if word == "FLOWERS":
				for n in 3:
					var at := high.translated_local(Vector3((n - 1) * w * 0.31, 0, -0.02))
					f.cylinder(at, 0.09, 0.13, 0.28, 8, [Color("a9b4c2"), Color("c9694a"), Color("e8dcc4")][n])
					greens(f, at.translated_local(Vector3(0, 0.26, 0)), 0.34, 11, (n + slot) % 4)
			elif word == "TEA":
				for n in 5:
					var at := high.translated_local(Vector3((n - 2) * w * 0.19, 0, 0))
					f.add(_ware("tin", tone.call()), at)
				_pot(k, high.translated_local(Vector3(0, 0.4, 0)), 0.9, dice)
			for n in 3 if word != "FLOWERS" else 0:
				var at := low.translated_local(Vector3((n - 1) * w * 0.31, 0, 0))
				if word == "TEA":
					# A pot in the middle of its set.
					var glaze: Color = tone.call()
					if n == 1:
						f.add(_ware("teapot", glaze), at)
					else:
						for q: float in [-0.5, 0.5]:
							f.add(_ware("cup", glaze.lerp(Color("fdf3dc"), 0.5)), at.translated_local(Vector3(q * w * 0.15, 0, (n - 1) * q * 0.04)))
				else:
					_heap(f, at, w * 0.13, n + slot, dice)
			if word == "FRUIT":
				for n in 3:
					_heap(f, high.translated_local(Vector3((n - 1) * w * 0.31, 0, 0)), w * 0.13, n + slot + 2, dice)
		"BREAD":
			for n in 5:
				var at := high.translated_local(Vector3((n - 2) * w * 0.19, 0.07, -0.02))
				var crust := Color("c98740") if n % 2 else Color("dda35c")
				f.ball(at, Vector3(w * 0.085, 0.085, 0.09), 9, 5, CityMesh.shade(crust, -0.2), crust)
				for q in 2:
					f.beam(at * Transform3D(Basis(Vector3.BACK, 0.5), Vector3((q - 0.5) * w * 0.06, 0.055, -0.06)), Vector3(0.015, 0.07, 0.03), Color("f6dcae"))
			for n in 4:
				# Long loaves standing in a basket at the back.
				f.beam(high * Transform3D(Basis(Vector3.BACK, (n - 1.5) * 0.12), Vector3((n - 1.5) * 0.1, 0.42, 0.04)), Vector3(0.075, 0.55, 0.07), Color("d99a55"))
			for n in 4:
				var ring := low.translated_local(Vector3((n - 1.5) * w * 0.23, 0.05, 0))
				f.cylinder(ring, 0.1, 0.075, 0.07, 9, Color("c17f3e"), true, Color("e8b878"))
				f.bead(ring * Vector3(0, 0.08, 0), 0.035, Color("e8543f") if n % 2 else Color("fff3e2"), true)
		"SWEETS", "ICE", "COFFEE":
			for n in 5:
				var at := high.translated_local(Vector3((n - 2) * w * 0.19, 0, 0))
				var c: Color = tone.call()
				if word == "ICE":
					# Each in the ring of a stand.
					f.trim_box(at, 0, 0, 0, 0.1, 0.05, 0.1, Color("e9dfca"))
					f.add(_ware("cone", c), at.translated_local(Vector3(0, 0.02, 0)))
				elif word == "COFFEE":
					# Set back so that the saucer comes no further forward than the shelf it stands on.
					f.add(_ware("cup", c if n % 2 else Color("fdf6e4")), Transform3D(at.basis.scaled(Vector3.ONE * 1.1), at * Vector3(0, 0, 0.06)))
				else:
					f.add(_ware("jar", c), at)
			for n in 3:
				# A round of cake on a footed plate.
				var at := low.translated_local(Vector3((n - 1) * w * 0.3, 0, 0))
				var c: Color = [Color("f4c9c4"), Color("6a4638"), Color("fdf3dc")][(n + slot) % 3]
				f.cylinder(at, 0.05, 0.03, 0.06, 7, Color("e9e4da"))
				f.add(_ware("cake", c), at.translated_local(Vector3(0, 0.06, 0)))
		"BIKES":
			_cycle(f, high.translated_local(Vector3(0, 0.0, -0.02)), minf(w * 0.8, 1.15), tone.call())
			for n in 3:
				f.add(_ware("helmet", tone.call()), low.translated_local(Vector3((n - 1) * w * 0.3, 0, 0.01)))
		_:
			for n in 3:
				f.box(high, (n - 1) * w * 0.3, 0, 0, w * 0.2, 0.3 + 0.12 * (n % 2), 0.14, tone.call())
				f.box(high, (n - 1) * w * 0.3, 0.1, -0.075, w * 0.13, 0.1, 0.01, Color("fdf3dc"))
				for q in 3:
					var line := (n - 1) * w * 0.3 - w * 0.01 * q
					f.quad(high * Vector3(line + w * 0.045, 0.118 + q * 0.026, -0.083), high * Vector3(line - w * 0.04, 0.118 + q * 0.026, -0.083), high * Vector3(line - w * 0.04, 0.13 + q * 0.026, -0.083), high * Vector3(line + w * 0.045, 0.13 + q * 0.026, -0.083), Color("c9402f") if q == 2 else Color("4a4d52"))
	# Price cards lean on the front step.
	for n in 2:
		var card := t * Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3((n - 0.5) * w * 0.52, 0.0, -0.33))
		f.trim_box(card, 0, 0, 0, 0.17, 0.12, 0.012, Color("fdf6e4"))
		f.trim_box(card, 0.02, 0.065, -0.008, 0.1, 0.022, 0.006, Color("c9402f"))
		f.trim_box(card, 0, 0.03, -0.008, 0.12, 0.012, 0.006, Color("4a4d52"))


static var _wares := {}


## Small goods of a window with their print on, each kind built once for every colour it is sold in. They stand on
## their origin and show their front to -Z; bolts and wheels lie along Y and show the end that points up.
static func _ware(id: String, c: Color) -> CityMesh:
	var key := id + c.to_html(false)
	if _wares.has(key):
		return _wares[key]
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var cream := Color("fdf3dc")
	var dark := CityMesh.shade(c, -0.4)
	match id:
		"battery":
			# Turned so that a flat of the can faces the street and carries the print.
			var can := Transform3D(Basis(Vector3.UP, PI / 8), Vector3.ZERO)
			k.cylinder(can, 0.06, 0.06, 0.15, 8, CityMesh.shade(c, -0.45), false)
			k.cylinder(can.translated(Vector3(0, 0.15, 0)), 0.06, 0.06, 0.07, 8, c)
			k.cylinder(can.translated(Vector3(0, 0.22, 0)), 0.03, 0.03, 0.04, 6, Color("c5ced6"))
			_print(k, Rect2(-0.02, 0.071, 0.04, 0.013), -0.0575, cream)
			_print(k, Rect2(-0.0065, 0.0575, 0.013, 0.04), -0.0585, cream)
			_print(k, Rect2(-0.02, 0.175, 0.04, 0.014), -0.0575, dark)
		"wheel":
			k.cylinder(t, 0.13, 0.12, 0.04, 9, c)
			_disc(k, 0.042, 0.098, dark)
			_disc(k, 0.044, 0.078, CityMesh.shade(c, 0.12))
			for i in 5:
				var at := Vector3(cos(TAU * i / 5), 0, sin(TAU * i / 5)) * 0.064 + Vector3(0, 0.046, 0)
				k.quad(at + Vector3(-0.012, 0, 0), at + Vector3(0, 0, 0.012), at + Vector3(0.012, 0, 0), at + Vector3(0, 0, -0.012), Color("3b3f45"))
			k.cylinder(t, 0.05, 0.05, 0.07, 7, Color("4a4d52"))
			_disc(k, 0.072, 0.022, Color("c5ced6"))
		"bolt":
			# Cloth wound on a card tube: the turns show at the end, and a stripe runs round the roll.
			k.cylinder(t, 0.09, 0.09, 0.3, 9, c)
			for y: float in [0.2, 0.255]:
				k.cylinder(t.translated(Vector3(0, y, 0)), 0.092, 0.092, 0.018, 9, cream, false)
			for ring: Vector2 in [Vector2(0.076, 1), Vector2(0.063, 0), Vector2(0.05, 1), Vector2(0.036, 2), Vector2(0.024, 3)]:
				_disc(k, 0.302 + (0.09 - ring.x) * 0.06, ring.x, [CityMesh.shade(c, 0.25), dark, Color("c9a877"), Color("5a4038")][int(ring.y)])
		"page", "fold":
			k.beam(t, Vector3(0.17, 0.24, 0.015), c)
			if id == "page":
				for i in 6:
					_print(k, Rect2(-0.06, -0.09 + i * 0.022, 0.12 if i % 3 else 0.08, 0.007), -0.009, Color("8d8880"))
				_print(k, Rect2(-0.06, 0.045, 0.12, 0.055), -0.009, Color("7fb4c0"))
				_print(k, Rect2(-0.06, 0.045, 0.12, 0.02), -0.0105, Color("6fae6b"))
			else:
				for i in 3:
					_print(k, Rect2(-0.085, -0.085 + i * 0.07, 0.17, 0.016), -0.009, cream)
					_print(k, Rect2(-0.055 + i * 0.04, -0.055 + i * 0.07, 0.024, 0.024), -0.009, dark)
		"tin":
			k.cylinder(t, 0.095, 0.095, 0.24, 9, c)
			k.cylinder(t, 0.097, 0.097, 0.025, 9, dark, false)
			k.cylinder(t.translated(Vector3(0, 0.205, 0)), 0.097, 0.097, 0.012, 9, Color("e3c274"), false)
			k.cylinder(t.translated(Vector3(0, 0.24, 0)), 0.1, 0.08, 0.05, 9, CityMesh.shade(c, -0.3))
			k.box(t, 0, 0.05, -0.092, 0.11, 0.135, 0.012, cream)
			_print(k, Rect2(-0.045, 0.062, 0.09, 0.01), -0.1, dark)
			_print(k, Rect2(-0.03, 0.08, 0.06, 0.007), -0.1, Color("8d8880"))
			# Two leaves and a bud.
			for s: float in [-1.0, 1.0]:
				k.quad(Vector3(0.004, 0.1, -0.1), Vector3(minf(s * 0.034, 0.0) - 0.002, 0.128 - s * 0.004, -0.1), Vector3(s * 0.036, 0.158, -0.1), Vector3(maxf(s * 0.034, 0.0) + 0.002, 0.128 + s * 0.004, -0.1), Color("4f9a55") if s > 0.0 else Color("3a7a48"))
		"jar":
			k.cylinder(t, 0.085, 0.085, 0.2, 9, c, true, c.lerp(Color.WHITE, 0.3))
			for i in 27:
				# Sweets pressed against the glass.
				var a := TAU * (i % 9 + 0.5) / 9
				var out := Vector3(cos(a), 0, sin(a))
				var side := Vector3(-out.z, 0, out.x) * 0.019
				var at := out * 0.0825 + Vector3(0, 0.034 + int(i / 9) * 0.06 + (i % 2) * 0.02, 0)
				var sweet: Color = [cream, dark, c.lerp(Color.WHITE, 0.55), Color("ffd45c")][(i * 5 + int(i / 9)) % 4]
				k.quad(at + side, at - Vector3(0, 0.019, 0), at - side, at + Vector3(0, 0.019, 0), sweet)
			k.cylinder(t.translated(Vector3(0, 0.2, 0)), 0.083, 0.07, 0.08, 9, Color("dbe9ea"), false)
			k.cylinder(t.translated(Vector3(0, 0.28, 0)), 0.07, 0.07, 0.05, 9, Color("d9a854"))
			k.cylinder(t.translated(Vector3(0, 0.292, 0)), 0.072, 0.072, 0.012, 9, Color("8a6a34"), false)
			_print(k, Rect2(-0.036, 0.075, 0.072, 0.055), -0.089, cream)
			_print(k, Rect2(-0.026, 0.095, 0.052, 0.012), -0.091, Color("c9402f"))
		"cake":
			var icing := c.lerp(Color.WHITE, 0.35)
			k.cylinder(t, 0.13, 0.12, 0.1, 11, c, true, icing)
			k.cylinder(t.translated(Vector3(0, 0.03, 0)), 0.1285, 0.1265, 0.018, 11, cream if c.v < 0.7 else Color("c9805a"), false)
			for i in 11:
				# Icing that ran over the rim, and crumbs of sugar on top.
				var a := TAU * (i + 0.5) / 11
				var out := Vector3(cos(a), 0, sin(a))
				var side := Vector3(-out.z, 0, out.x) * 0.024
				var foot := out * 0.1235 + Vector3(0, 0.074 - 0.024 * fmod(i * 0.618, 1.0), 0)
				k.quad(foot + side * 0.5, foot - side * 0.5, out * 0.1195 - side + Vector3(0, 0.101, 0), out * 0.1195 + side + Vector3(0, 0.101, 0), icing.lerp(Color.WHITE, 0.4))
				var crumb := out * (0.05 + 0.04 * (i % 3) * 0.7) + Vector3(0, 0.102, 0)
				k.quad(crumb - side * 0.3, crumb + out * 0.007, crumb + side * 0.3, crumb - out * 0.007, [Color("e8543f"), Color("ffc94a"), Color("7a4f38")][i % 3])
			k.bead(Vector3(0, 0.12, 0), 0.03, Color("e8543f"), true)
			k.quad(Vector3(0.004, 0.145, -0.002), Vector3(-0.004, 0.145, -0.002), Vector3(0.012, 0.19, -0.002), Vector3(0.018, 0.187, -0.002), Color("3f8a4c"))
		"teapot":
			# Round belly with a band, a lid and its knob, the spout to one side and the handle to the other.
			k.ball(t.translated(Vector3(0, 0.1, 0)), Vector3(0.13, 0.1, 0.12), 7, 4, CityMesh.shade(c, -0.22), c)
			k.cylinder(t, 0.07, 0.085, 0.02, 7, dark, false)
			k.cylinder(t.translated(Vector3(0, 0.185, 0)), 0.075, 0.05, 0.025, 7, CityMesh.shade(c, 0.15))
			k.box(t, 0, 0.21, 0, 0.04, 0.035, 0.04, Color("e3c274"))
			_print(k, Rect2(-0.085, 0.105, 0.17, 0.018), -0.118, cream)
			_print(k, Rect2(-0.02, 0.07, 0.04, 0.03), -0.121, Color("e3c274"))
			for i in 3:
				# The spout climbs and narrows.
				var a := Vector3(0.1 + i * 0.045, 0.08 + i * 0.042, 0)
				var b := Vector3(0.145 + i * 0.045, 0.122 + i * 0.042, 0)
				k.strut(a, b, 0.05 - i * 0.011, 0.05 - i * 0.011, c, Vector3.BACK)
			for i in 4:
				var a := -PI * 0.42 + i * PI * 0.26
				var b := a + PI * 0.26
				k.strut(Vector3(-0.115 - cos(a) * 0.07, 0.105 + sin(a) * 0.07, 0), Vector3(-0.115 - cos(b) * 0.07, 0.105 + sin(b) * 0.07, 0), 0.022, 0.03, dark, Vector3.BACK)
		"cup":
			# On its saucer, with a band under the rim, the drink inside and an ear to hold it by.
			k.cylinder(t, 0.085, 0.1, 0.012, 9, cream, true, CityMesh.shade(cream, -0.06))
			k.cylinder(t.translated(Vector3(0, 0.012, 0)), 0.038, 0.066, 0.085, 9, CityMesh.shade(c, -0.12), false, c)
			k.cylinder(t.translated(Vector3(0, 0.074, 0)), 0.0635, 0.0675, 0.014, 9, dark if c.v > 0.8 else cream, false)
			_disc(k, 0.09, 0.058, Color("5a3a2c"))
			_disc(k, 0.092, 0.03, Color("8a6248"))
			for i in 4:
				var a := -PI * 0.4 + i * PI * 0.2
				var b := a + PI * 0.2
				k.strut(Vector3(0.062 + cos(a) * 0.03, 0.054 + sin(a) * 0.03, 0), Vector3(0.062 + cos(b) * 0.03, 0.054 + sin(b) * 0.03, 0), 0.014, 0.018, c, Vector3.BACK)
		"cone":
			# Wafer with its lattice, a paper sleeve, two scoops and a wafer stuck in the upper one.
			var wafer := Color("d9a45c")
			k.cylinder(t, 0.012, 0.07, 0.19, 6, CityMesh.shade(wafer, -0.2), false, wafer)
			k.cylinder(t.translated(Vector3(0, 0.05, 0)), 0.03, 0.05, 0.07, 6, cream, false)
			for i in 3:
				_print(k, Rect2(-0.045 + i * 0.012, 0.13 + i * 0.016, 0.09 - i * 0.024, 0.006), -0.062 + i * 0.004, CityMesh.shade(wafer, -0.35))
			k.cylinder(t.translated(Vector3(0, 0.19, 0)), 0.07, 0.078, 0.014, 6, wafer, false)
			k.ball(t.translated(Vector3(0, 0.225, 0)), Vector3(0.08, 0.06, 0.08), 6, 3, CityMesh.shade(c, -0.15), c)
			var top := c.lerp(Color.WHITE, 0.5)
			k.ball(t.translated(Vector3(0.008, 0.295, 0)), Vector3(0.062, 0.05, 0.062), 6, 3, CityMesh.shade(top, -0.12), top)
			k.beam(Transform3D(Basis(Vector3.BACK, -0.35), Vector3(0.04, 0.35, 0)), Vector3(0.012, 0.08, 0.04), wafer)
			k.box(t, -0.012, 0.335, -0.01, 0.028, 0.028, 0.028, Color("e8543f"))
		"helmet":
			# Shell with vents and a stripe over the crown, a peak and the strap hanging under it.
			k.ball(t.translated(Vector3(0, 0.07, 0)), Vector3(0.12, 0.1, 0.14), 8, 5, CityMesh.shade(c, -0.2), c)
			k.box(t, 0, 0.0, 0, 0.2, 0.03, 0.24, dark)
			k.box(t, 0, 0.045, -0.15, 0.17, 0.012, 0.06, dark)
			for i in 3:
				k.box(t, (i - 1) * 0.06, 0.1 + (0.058 if i == 1 else 0.04), -0.03, 0.022, 0.012, 0.12, cream if i == 1 else Color("2f2730"))
			_print(k, Rect2(-0.035, 0.06, 0.07, 0.018), -0.132, cream)
	_wares[key] = k
	return k


## Flat print on a face that looks towards -Z, `z` out from the origin.
static func _print(k: CityMesh, r: Rect2, z: float, col: Color) -> void:
	var was := k.kind
	k.kind = CityMesh.PLAIN
	k.quad(Vector3(r.end.x, r.position.y, z), Vector3(r.position.x, r.position.y, z), Vector3(r.position.x, r.end.y, z), Vector3(r.end.x, r.end.y, z), col)
	k.kind = was


## Flat round of eight sides that looks up from height `y`.
static func _disc(k: CityMesh, y: float, r: float, col: Color) -> void:
	var was := k.kind
	k.kind = CityMesh.PLAIN
	var rim := func(i: int) -> Vector3: return Vector3(cos(TAU * i / 8), 0, sin(TAU * i / 8)) * r + Vector3(0, y, 0)
	for i in [0, 2, 4, 6]:
		k.quad(Vector3(0, y, 0), rim.call(i + 2), rim.call(i + 1), rim.call(i), col)
	k.kind = was


## Woven or printed pattern on hanging cloth `w` wide and `h` high, standing on the origin of `t`: bands, lozenges or
## a chequer.
static func _print_cloth(k: CityMesh, t: Transform3D, w: float, h: float, pattern: int, c: Color) -> void:
	var was := k.kind
	k.kind = CityMesh.PLAIN
	var tint := c.lerp(Color("fdf3dc"), 0.55) if pattern != 1 else CityMesh.shade(c, -0.35)
	for i in 5:
		var y := h * (i + 0.5) / 5
		if pattern == 0:
			var thick := h * (0.045 if i % 2 else 0.018)
			k.quad(t * Vector3(w / 2, y - thick, 0), t * Vector3(-w / 2, y - thick, 0), t * Vector3(-w / 2, y + thick, 0), t * Vector3(w / 2, y + thick, 0), tint)
			continue
		for q: float in [-1.0, 1.0]:
			var x := w * 0.24 * q
			var s := w * (0.13 if pattern == 1 else 0.11)
			var lift := h * 0.05 * q
			if pattern == 1:
				k.quad(t * Vector3(x + s, y + lift, 0), t * Vector3(x, y + lift - s * 1.3, 0), t * Vector3(x - s, y + lift, 0), t * Vector3(x, y + lift + s * 1.3, 0), tint)
			else:
				k.quad(t * Vector3(x + s, y + lift - s, 0), t * Vector3(x - s, y + lift - s, 0), t * Vector3(x - s, y + lift + s, 0), t * Vector3(x + s, y + lift + s, 0), tint)
	k.kind = was


const CROPS: Array[Color] = [Color("e8543f"), Color("ffab3d"), Color("a7cf4f"), Color("8a5aa8"), Color("ffd95a")]
static var _fruits := {}


## Fruit one metre in radius, by crop: tomato, orange, lime, plum and yellow apple. `tone` 0 to 2 goes from ripe to
## pale. Painted with a dark belly, a glint, the marks of its kind and the calyx or stalk on top.
static func _fruit(crop: int, tone: int) -> CityMesh:
	var key := Vector2i(crop, tone)
	if _fruits.has(key):
		return _fruits[key]
	var base := CityMesh.shade(CROPS[crop], [-0.14, 0.0, 0.12][tone])
	var k := CityMesh.new()
	k.ball(Transform3D.IDENTITY, Vector3.ONE, 7, 4, base)
	for ring in 4:
		for i in 7:
			var c := CityMesh.shade(base, [-0.3, -0.12, 0.0, 0.08][ring])
			match crop:
				0, 2: c = CityMesh.shade(c, 0.1 if i % 2 else -0.05)
				3: c = c.lerp(Color("c3b4e2"), 0.35 if (i + ring) % 3 == 0 else 0.0)
				4: c = c.lerp(Color("ef6a45"), 0.5 if i in [0, 1] else (0.22 if i in [2, 6] else 0.0))
			if ring == 2 and i == (4 + tone) % 7:
				c = c.lerp(Color.WHITE, 0.5)
			var ink := k._ink(c)
			for n in 4:
				k.colors[(ring * 7 + i) * 4 + n] = ink
	# The underside always lies on the heap.
	k.verts = k.verts.slice(28)
	k.normals = k.normals.slice(28)
	k.colors = k.colors.slice(28)
	k.uvs = k.uvs.slice(28)
	k.sizes = k.sizes.slice(28)
	k.kind = CityMesh.PLAIN
	var green := Color("3f8a4c")
	# Star of sepals that lies on the shoulder of a tomato; on the rest a small dark dimple.
	var points := 5 if crop == 0 else 4
	var reach := 0.78 if crop == 0 else 0.3
	for i in points:
		var a := TAU * i / points
		var out := Vector3(cos(a), 0, sin(a)) * reach
		var side := Vector3(-out.z, 0, out.x) * 0.24
		var fall := Vector3(0, -0.414 * reach, 0)
		k.quad(Vector3(0, 1.08, 0), out * 0.45 + side + fall * 0.45 + Vector3(0, 1.08, 0), out + fall + Vector3(0, 1.08, 0), out * 0.45 - side + fall * 0.45 + Vector3(0, 1.08, 0), green if crop == 0 else CityMesh.shade(base, -0.4))
	if crop in [1, 2]:
		k.quad(Vector3(-0.1, 1.1, 0), Vector3(0, 1.1, 0.1), Vector3(0.1, 1.1, 0), Vector3(0, 1.1, -0.1), green)
	if crop > 2:
		for s: float in [-1.0, 1.0]:
			var w := Vector3(0.07 * s, 0, 0)
			k.quad(Vector3(0, 1.0, 0) + w, Vector3(0, 1.0, 0) - w, Vector3(0.12, 1.42, 0.05) - w, Vector3(0.12, 1.42, 0.05) + w, Color("5a4038"))
	_fruits[key] = k
	return k


## Shallow bowl heaped with fruit.
func _heap(k: CityMesh, t: Transform3D, r: float, crop: int, dice: RandomNumberGenerator) -> void:
	k.cylinder(t, r * 0.6, r, 0.07, 9, Color("c9a877"))
	k.cylinder(t.translated_local(Vector3(0, 0.045, 0)), r * 0.87, r * 0.96, 0.014, 9, Color("8a5a3c"), false)
	for n in 6:
		var a := TAU * n / 5.0
		var out := 0.0 if n == 5 else r * 0.55
		var turn := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.0 if n == 5 else 0.35)
		k.add(_fruit(crop % 5, dice.randi() % 3), t * Transform3D(turn.scaled(Vector3.ONE * r * 0.36), Vector3(cos(a) * out, 0.1 if n < 5 else 0.17, sin(a) * out)))


## Side view of a small bicycle for a window, `size` metres long.
static func _cycle(k: CityMesh, t: Transform3D, size: float, col: Color) -> void:
	var r := size * 0.21
	var hubs: Array[Vector3] = [Vector3(size * 0.29, r, 0), Vector3(-size * 0.29, r, 0)]
	for hub in hubs:
		for n in 12:
			var a := TAU * n / 12
			var b := TAU * (n + 1) / 12
			k.strut(t * (hub + Vector3(cos(a), sin(a), 0) * r), t * (hub + Vector3(cos(b), sin(b), 0) * r), 0.03, 0.03, Color("2f2730"), t.basis.z)
			if n % 3 == 0:
				k.strut(t * hub, t * (hub + Vector3(cos(a), sin(a), 0) * r), 0.008, 0.008, Color("c5ced6"), t.basis.z)
	var crank := Vector3(0.02, r * 0.9, 0)
	var seat := Vector3(size * 0.1, r * 2.3, 0)
	var head := Vector3(-size * 0.2, r * 2.4, 0)
	for bar: Array in [[crank, seat], [crank, head], [seat, head], [hubs[0], seat], [hubs[0], crank], [hubs[1], head]]:
		k.strut(t * bar[0], t * bar[1], 0.03, 0.03, col, t.basis.z)
	k.box(t, seat.x, seat.y + 0.02, 0, size * 0.14, 0.04, 0.08, Color("7a4f38"))
	k.strut(t * head, t * (head + Vector3(-size * 0.05, r * 0.35, 0)), 0.025, 0.025, Color("2f2730"), t.basis.z)


func _shelf(k: CityMesh, t: Transform3D, w: float, y: float) -> void:
	k.box(t, 0, y, -0.06, w, 0.04, 0.14, Color("d8cbb4"))


static var _crates := {}


## Sealed carton of a delivery, in the footprint of a crate of produce: tape over the flaps, a label, and now
## and then a smaller one on top. Its front is -Z.
static func _carton(k: CityMesh, t: Transform3D, n: int) -> void:
	var kraft: Color = [Color("c9a06a"), Color("b98d5a"), Color("d2ad7a")][n % 3]
	var tape := Color("ecdfc2")
	k.box(t, 0, 0, 0, 0.54, 0.4, 0.36, kraft)
	k.box(t, 0, 0.4, 0, 0.07, 0.004, 0.362, tape)
	k.box(t, 0, 0.24, -0.181, 0.07, 0.16, 0.004, tape)
	k.box(t, -0.15, 0.1, -0.181, 0.17, 0.12, 0.004, Color("f6f1e6"))
	for line in 2:
		k.box(t, -0.15, 0.135 + line * 0.04, -0.184, 0.12, 0.014, 0.002, Color("3a3c42"))
	if n % 2 == 0:
		var top := t * Transform3D(Basis(Vector3.UP, 0.25 - n * 0.2), Vector3(0.05, 0.404, 0.02))
		k.box(top, 0, 0, 0, 0.32, 0.22, 0.24, [Color("b98d5a"), Color("d2ad7a")][(n >> 1) % 2])
		k.box(top, 0, 0.22, 0, 0.05, 0.004, 0.242, tape)


## Slatted crate heaped with round fruit or leafy greens, with the grower's label on its front. `rng` belongs to the
## whole street, so each crate draws as many numbers as it always has; they pick one of three heaps.
static func produce(k: CityMesh, t: Transform3D, w: float, h: float, d: float, crop: int, rng: RandomNumberGenerator) -> void:
	var luck := 0.0
	for i in 48:
		luck += rng.randf_range(0.0, 1.0)
	var key := [crop % 5, int(luck * 10.0) % 3, w, h, d]
	if not _crates.has(key):
		_crates[key] = _crate_of(Vector3(w, h, d), key[0], key[1])
	k.add(_crates[key], t)


## One heaped crate of `size`, built once; `pick` is which of the three heaps of that crop it holds.
static func _crate_of(size: Vector3, crop: int, pick: int) -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var w := size.x
	var h := size.y
	var d := size.z
	var dice := RandomNumberGenerator.new()
	dice.seed = crop * 3 + pick
	var f := k.fine()
	var wood := Color("bd8a58")
	k.box(t, 0, 0.02, 0, w - 0.05, h - 0.1, d - 0.05, Color("7d5438"))
	for i in 3:
		var y := 0.03 + i * (h - 0.04) / 3
		for s: float in [-1.0, 1.0]:
			f.box(t, 0, y, s * d / 2, w, h / 3 - 0.045, 0.025, CityMesh.shade(wood, dice.randf_range(-0.1, 0.1)))
			f.box(t, s * w / 2, y, 0, 0.025, h / 3 - 0.045, d, CityMesh.shade(wood, dice.randf_range(-0.1, 0.1)))
	for a: float in [-1.0, 1.0]:
		for b: float in [-1.0, 1.0]:
			f.box(t, a * (w / 2 - 0.02), 0, b * (d / 2 - 0.02), 0.06, h + 0.03, 0.06, Color("93633f"))
	# Paper label: a band in the colour of the crop, the fruit itself and two lines of print.
	var z := -d / 2 - 0.015
	_print(f, Rect2(-0.13, h * 0.33, 0.26, 0.14), z, Color("fdf6e4"))
	_print(f, Rect2(-0.13, h * 0.33, 0.26, 0.03), z - 0.002, CityMesh.shade(CROPS[crop], -0.15))
	for ring: Vector2 in [Vector2(0.042, 0.0), Vector2(0.018, 0.0)]:
		var c := CROPS[crop] if ring.x > 0.03 else CROPS[crop].lerp(Color.WHITE, 0.5)
		var at := Vector3(0.07, h * 0.33 + 0.085, z - 0.002 - 0.02 * (0.042 - ring.x))
		for s: float in [-1.0, 1.0]:
			f.quad(at + Vector3(ring.x, s * ring.x * 0.4, 0), at + Vector3(ring.x * 0.4 * s, -ring.x, 0), at - Vector3(ring.x, s * ring.x * 0.4, 0), at + Vector3(-ring.x * 0.4 * s, ring.x, 0), c)
	for i in 2:
		_print(f, Rect2(-0.11, h * 0.33 + 0.055 + i * 0.035, 0.11 - i * 0.03, 0.014), z - 0.002, Color("4a4d52"))
	for i in 12:
		var p := Vector3((i % 4 - 1.5) * w * 0.22, h - 0.03 + (0.07 if i % 4 in [1, 2] else 0.0), (int(i / 4) - 1) * d * 0.28)
		p += Vector3(dice.randf_range(-0.02, 0.02), 0, dice.randf_range(-0.02, 0.02))
		var turn := Basis(Vector3.UP, dice.randf() * 1.6 - 0.8) * Basis(Vector3.RIGHT, dice.randf_range(-0.5, 0.3))
		f.add(_fruit(crop, dice.randi() % 3), Transform3D(turn.scaled(Vector3.ONE * w * 0.125), p))
		if i % 3 == 0:
			f.leaf(p + Vector3(0, w * 0.11, 0), Vector3(cos(i), 0.5, sin(i)), 0.11, 0.06, Color("3f8a4c"), Color("8fcf5c"))
	return k


func awning(k: CityMesh, t: Transform3D, w: float, out: float, a: Color, b: Color) -> void:
	var n := maxi(4, int(w / 0.5))
	var s := w / n
	for i in n:
		var c := a if i % 2 == 0 else b
		var x0 := -w / 2 + i * s
		var x1 := x0 + s
		var y := -out * 0.42
		k.quad(t * Vector3(x1, y, -out), t * Vector3(x0, y, -out), t * Vector3(x0, 0, 0), t * Vector3(x1, 0, 0), c)
		k.quad(t * Vector3(x0, y - 0.02, -out), t * Vector3(x1, y - 0.02, -out), t * Vector3(x1, -0.03, 0), t * Vector3(x0, -0.03, 0), CityMesh.shade(c, -0.3))
		k.quad(t * Vector3(x1, y - 0.26, -out), t * Vector3(x0, y - 0.26, -out), t * Vector3(x0, y, -out), t * Vector3(x1, y, -out), CityMesh.shade(c, -0.08))
		k.tri(t * Vector3(x1, y - 0.26, -out), t * Vector3((x0 + x1) / 2, y - 0.38, -out), t * Vector3(x0, y - 0.26, -out), CityMesh.shade(c, -0.08))


func _blade_sign(k: CityMesh, t: Transform3D, x: float, col: Color, word: String) -> void:
	var y := GROUND_H + 0.7
	var inset := x - signf(x) * 0.3
	# Long trades do not fit upright, so those shops hang a plain one.
	var letters := I18n.text(word)
	if letters.length() > 6:
		letters = I18n.text("WORKSHOP")
	var h := letters.length() * 0.44 + 0.3
	_claim(inset, y - 0.1, 0.24, h + 0.2)
	var side := t.translated_local(Vector3(inset, y, -0.62))
	k.box(side, 0, 0, 0, 0.16, h, 0.62, Color("fff6e2"))
	k.box(side, 0, -0.06, 0, 0.2, 0.08, 0.7, col)
	k.box(side, 0, h, 0, 0.2, 0.08, 0.7, col)
	k.box(side, 0, h * 0.75, 0.42, 0.06, 0.06, 0.4, Color("493d4c"))
	k.box(side, 0, h * 0.2, 0.42, 0.06, 0.06, 0.4, Color("493d4c"))
	for i in letters.length():
		for s: float in [-1.0, 1.0]:
			CityWalls.lettering(k.fine(), side * Transform3D(Basis(Vector3.UP, s * PI / 2), Vector3(-s * 0.09, h - 0.36 - i * 0.44, 0)), letters[i], 0.36, col, 0.5)


## Tiled gable, ridge parallel to the facade. Rows overlap like real tiles.
func gable_roof(k: CityMesh, t: Transform3D, w: float, d: float, y: float, rise: float, over: float, col: Color, wall: Color, trim: Color, ends := Vector2(INF, INF)) -> void:
	var half := d / 2
	var grade := rise / half
	# `ends` caps how far each part runs past the -X and +X flanks, where a neighbour stands.
	var low := Vector2(minf(over * 0.6, ends.x), minf(over * 0.6, ends.y))
	var wide := w + low.x + low.y
	var mid := (low.y - low.x) / 2
	for s: float in [-1.0, 1.0]:
		var run := half + over
		var dir := Vector3(0, -grade, s).normalized()
		var n := Vector3(0, 1, s * grade).normalized()
		var length := run * sqrt(1.0 + grade * grade)
		var frame := Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n))
		var ridge := Vector3(0, y + rise + 0.05, half)
		for i in 6:
			var c := CityMesh.shade(col, 0.06 if i % 2 else -0.05)
			var tilt := frame * Basis(Vector3.RIGHT, 0.045 * signf(frame.z.dot(dir)))
			k.beam(t * Transform3D(tilt, ridge + Vector3(mid, 0, 0) + dir * (length * (i + 0.5) / 6.0) + n * 0.05), Vector3(wide - (0.008 if i % 2 else 0.0), 0.13, length / 6.0 + 0.1), c)
		var ribs := int((w + over) / 0.75)
		for i in ribs + 1:
			var x := lerpf(-w / 2 - minf(over * 0.45, ends.x - 0.09), w / 2 + minf(over * 0.45, ends.y - 0.09), float(i) / ribs)
			k.beam(t * Transform3D(frame, ridge + Vector3(x, 0, 0) + dir * length * 0.5 + n * 0.14), Vector3(0.13, 0.1, length + 0.06), CityMesh.shade(col, 0.16))
		var eave := ridge + dir * length
		k.box(t, mid, eave.y - 0.16, eave.z - s * 0.06, wide, 0.16, 0.12, trim)
	k.box(t, mid, y + rise + 0.08, half, wide - 0.02, 0.26, 0.36, CityMesh.shade(col, -0.18))
	for s: float in [-1.0, 1.0]:
		var end := ends.y if s > 0 else ends.x
		k.box(t, s * (w / 2 + minf(over * 0.65, end - 0.08)), y + rise + 0.02, half, 0.16, 0.5, 0.5, CityMesh.shade(col, -0.3))
		var x := s * w / 2
		var a := t * Vector3(x, y - 0.01, 0)
		var b := t * Vector3(x, y - 0.01, d)
		var c := t * Vector3(x, y + rise, half)
		if s > 0:
			k.tri(b, a, c, wall)
		else:
			k.tri(a, b, c, wall)
		k.box(t, x, y + rise * 0.28, half, 0.12, 0.6, 0.6, trim)
	var band := Vector2(minf(0.15, ends.x), minf(0.15, ends.y))
	k.box(t, (band.y - band.x) / 2, y - 0.14, half, w + band.x + band.y, 0.2, d + 0.3, trim)


func hip_roof(k: CityMesh, t: Transform3D, w: float, d: float, y: float, rise: float, over: float, col: Color) -> void:
	var levels := 6
	for i in levels:
		var f0 := float(i) / levels
		var f1 := float(i + 1) / levels
		var y0 := y + rise * (f0 * 0.75 + 0.25 * f0 * f0) + 0.02
		var y1 := y + rise * (f1 * 0.75 + 0.25 * f1 * f1) + 0.12
		var ridge := maxf(w - d, 0.8)
		var a := Vector2(lerpf(w + over * 2, ridge, f0), lerpf(d + over * 2, 0.5, f0)) * 0.5
		var b := Vector2(lerpf(w + over * 2, ridge, f1), lerpf(d + over * 2, 0.5, f1)) * 0.5
		var c := CityMesh.shade(col, 0.07 if i % 2 else -0.04)
		var lo: Array[Vector3] = [Vector3(-a.x, y0, -a.y), Vector3(a.x, y0, -a.y), Vector3(a.x, y0, a.y), Vector3(-a.x, y0, a.y)]
		var hi: Array[Vector3] = [Vector3(-b.x, y1, -b.y), Vector3(b.x, y1, -b.y), Vector3(b.x, y1, b.y), Vector3(-b.x, y1, b.y)]
		for q in 4:
			var off := Vector3(0, 0, d / 2)
			var p := (q + 1) % 4
			k.quad(t * (lo[p] + off), t * (lo[q] + off), t * (hi[q] + off), t * (hi[p] + off), c)
			var drop := Vector3(0, -0.12, 0)
			k.quad(t * (lo[p] + off + drop), t * (lo[q] + off + drop), t * (lo[q] + off), t * (lo[p] + off), CityMesh.shade(col, -0.35))
			k.strut(t * (lo[q] + off), t * (hi[q] + off), 0.2, 0.2, CityMesh.shade(col, -0.15))
	k.box(t, 0, y + rise + 0.05, d / 2, maxf(w - d, 0.8) + 0.5, 0.3, 0.4, CityMesh.shade(col, -0.2))
	k.box(t, 0, y - 0.12, d / 2, w + over * 1.9, 0.14, d + over * 1.9, Color("6b4a38"))


## `ends` is the room the parapet has past the -X and the +X flank: where a house as tall stands against
## it, wall and coping keep to their own half of the gap between the two.
func _flat_roof(k: CityMesh, t: Transform3D, w: float, d: float, y: float, wall: Color, trim: Color, accent: Color, rng: RandomNumberGenerator, ends := Vector2(INF, INF)) -> void:
	k.box(t, 0, y - 0.05, d / 2, w - 0.04, 0.1, d - 0.04, Color("bdbab6"))
	for s: float in [-1.0, 1.0]:
		var past := Vector2(minf(ends.x, 0.15), minf(ends.y, 0.15))
		var cope := Vector2(minf(ends.x, 0.21), minf(ends.y, 0.21))
		var out := minf(ends.x if s < 0.0 else ends.y, 0.18)
		k.box(t, (past.y - past.x) / 2, y, d / 2 + s * d / 2, w + past.x + past.y, 0.65, 0.24, CityMesh.shade(wall, 0.04))
		k.box(t, s * w / 2, y, d / 2, 0.24, 0.65, d - 0.24, CityMesh.shade(wall, 0.04))
		k.box(t, (cope.y - cope.x) / 2, y + 0.65, d / 2 + s * d / 2, w + cope.x + cope.y, 0.12, 0.36, trim)
		k.box(t, s * (w / 2 + (out - 0.18) / 2), y + 0.65, d / 2, 0.18 + out, 0.12, d - 0.36, trim)
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var hut := Vector3(side * w * 0.24, 0, d * 0.7)
	k.walls(t, hut.x, y, hut.z, 2.4, 2.3, 2.4, CityMesh.shade(wall, -0.2), wall)
	k.box(t, hut.x, y + 2.3, hut.z, 2.8, 0.16, 2.8, trim)
	k.box(t, hut.x, y, hut.z - 1.22, 0.9, 1.9, 0.06, accent)
	# Water tank on legs, the town's typical skyline silhouette.
	var tx := -side * w * 0.22
	for a in 4:
		k.box(t, tx + (0.65 if a % 2 else -0.65), y, d * 0.65 + (0.65 if a < 2 else -0.65), 0.12, 1.3, 0.12, Color("534556"))
	var tank := Color("d9e3e4") if rng.randf() < 0.5 else accent.lerp(Color.WHITE, 0.3)
	k.cylinder(t.translated_local(Vector3(tx, y + 1.3, d * 0.65)), 1.0, 1.0, 1.7, 10, tank)
	k.under(t.translated_local(Vector3(tx, y + 1.3, d * 0.65)), 1.0, tank, 10)
	k.cylinder(t.translated_local(Vector3(tx, y + 3.0, d * 0.65)), 1.08, 0.15, 0.5, 10, CityMesh.shade(tank, -0.2))
	k.cylinder(t.translated_local(Vector3(tx, y + 1.9, d * 0.65)), 1.04, 1.04, 0.12, 10, CityMesh.shade(tank, -0.3), false)
	# From the front parapet back: a strip of green, the panels (behind the struts of a hoarding), then hut and tank.
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([CityLayout.SEED + 11, t.origin])
	var plant := _last_roof
	while plant == _last_roof:
		plant = dice.randi() % 4
	_last_roof = plant
	var rows := 0
	if rng.randf() < 0.65:
		var from := 2.85 if _hoarding else 1.3
		var room := minf(d * 0.7 - 1.3, d * 0.65 - 0.8)
		while rows < 2 and from + rows * 1.6 + 1.3 < room:
			CityTech.solar(k, t * Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(-side * w * 0.05, y + 0.65, from + 0.64 + rows * 1.6)), w * 0.5, 1.35, y + 0.05)
			rows += 1
	for i in 2:
		var px := rng.randf_range(-w * 0.34, w * 0.34)
		var pz := remap(rng.randf_range(0.7, 1.6), 0.7, 1.6, 0.46, 0.62)
		if plant == 3: # planters fill the middle of that strip
			px = (i * 2 - 1) * w * 0.41
		_pot(k, t.translated_local(Vector3(px, y + 0.05, pz)), 1.5, rng)
	if rng.randf() < 0.5:
		_ac_unit(k, t.translated_local(Vector3(side * w * 0.35 if rows else 0.0, y + 0.1, d * 0.4)))
	k.box(t, side * w * 0.4, y, 0.8, 0.06, 3.2, 0.06, Color("493d4c"))
	for i in 3:
		k.box(t, side * w * 0.4, y + 2.3 + i * 0.35, 0.8, 1.1 - i * 0.25, 0.04, 0.04, Color("493d4c"))
	_roof_plant(k, t, w, d, y, side, plant, rows > 0)


## Equipment of one roof: duct runs, a dish, vents, a rail or a garden. Never the same set next door.
func _roof_plant(k: CityMesh, t: Transform3D, w: float, d: float, y: float, side: float, pick: int, solar: bool) -> void:
	var steel := Color("a9aeb0")
	var ink := Color("4a4d52")
	k.dim(t * Vector3(w / 2 - 0.12, y + 0.07, 0.75), t * Vector3(-w / 2 + 0.12, y + 0.07, 0.75), t * Vector3(-w / 2 + 0.12, y + 0.07, 0.12), t * Vector3(w / 2 - 0.12, y + 0.07, 0.12), 0.0, 0.7)
	if (pick == 0 or pick == 2) and d > 6.0:
		# Air handler on skids behind the tank, clear of the stair hut; its duct turns down into the roof by the edge.
		var x := side * minf(w * 0.02, w * 0.24 - 2.25)
		var z := d - 0.95
		var out := x - side * 0.95
		var end := -side * (w / 2 - 0.62)
		k.kind = CityMesh.METAL
		k.box(t, x, y + 0.17, z, 1.9, 0.9, 1.2, steel)
		k.box(t, (out + end) / 2, y + 0.4, z, absf(end - out), 0.45, 0.5, CityMesh.shade(steel, -0.08))
		k.box(t, end, y, z, 0.56, 0.9, 0.56, steel)
		k.kind = CityMesh.PAINT
		k.box(t, end, y + 0.05, z, 0.72, 0.08, 0.72, ink)
		k.box(t, (out + end) / 2, y, z, 0.12, 0.42, 0.62, ink)
		for n in 2:
			k.box(t, x + (n - 0.5) * 1.3, y, z, 0.14, 0.17, 1.16, ink)
			k.cylinder(t.translated_local(Vector3(x + (n - 0.5) * 0.9, y + 1.07, z)), 0.36, 0.36, 0.13, 10, ink)
	if pick == 1 or pick == 2:
		# Dish and whip aerials on the stair head.
		var hut := t.translated_local(Vector3(side * w * 0.24, y + 2.46, d * 0.7))
		k.box(hut, 0.6, 0, 0.4, 0.08, 1.0, 0.08, ink)
		k.cylinder(hut * Transform3D(Basis(Vector3.RIGHT, -PI / 2 + 0.5), Vector3(0.6, 1.0, 0.3)), 0.12, 0.62, 0.22, 12, Color("cfd3d4"))
		k.box(hut, -0.8, 0, 0.6, 0.05, 3.4, 0.05, ink)
		k.box(hut, -0.5, 0, 0.8, 0.04, 2.3, 0.04, ink)
	if pick == 3:
		# Roof garden: planters, a slatted pergola and a line of washing.
		for n in 3:
			k.box(t, (n - 1) * w * 0.24, y + 0.05, 0.54, w * 0.2, 0.42, 0.6, Color("8a5f43"))
			for q in 2:
				greens(k, t.translated_local(Vector3((n - 1) * w * 0.24 + (q - 0.5) * w * 0.09, y + 0.45, 0.54)), 0.45, 7, 9)
		# The washing line moves behind the hut when panels take the open floor.
		var line := d * 0.93 if solar else d * 0.42
		for n: float in [-1.0, 1.0]:
			k.box(t, -side * w * 0.05 + n * 1.3, y, line, 0.1, 2.2, 0.1, Color("8a5f43"))
		k.box(t, -side * w * 0.05, y + 2.15, line, 2.9, 0.06, 0.06, ink)
		for n in 4:
			k.box(t, -side * w * 0.05 - 0.95 + n * 0.62, y + 1.25, line, 0.5, 0.9, 0.03, [Color("e4e0d6"), Color("9fc0c8"), Color("e4e0d6"), Color("d99a84")][n])
	# Handrail set back from the parapet.
	if pick % 2 == 0:
		k.box(t, 0, y + 1.25, 0.12, w, 0.06, 0.06, ink)
		for n in int(w / 1.5) + 1:
			k.box(t, -w / 2 + 0.1 + n * (w - 0.2) / int(w / 1.5), y + 0.7, 0.12, 0.05, 0.6, 0.05, ink)


## Harbour shed. Only the lot collides, so below head height nothing stands more than 0.6 m before the front.
func _warehouse(k: CityMesh, lot: CityLayout.Lot, rng: RandomNumberGenerator) -> void:
	var t := lot.transform()
	var w := lot.width
	var d := lot.depth
	var h := 6.2
	var wall: Color = [Color("b8634f"), Color("5d8fa3"), Color("d9b98a"), Color("7a9b86"), Color("c9745a")][rng.randi() % 5]
	var trim := Color("fbf1da")
	var door := Color("34508c") if rng.randf() < 0.5 else Color("2f8086")
	var roof: Color = [Color("4d6782"), Color("8a4a3f"), Color("3d6f98")][rng.randi() % 3]
	# Brick with a stepped gable, boards with a loft dormer, or lapped timber with a roof lantern.
	var form := lot.id % 3
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var number := lot.id % 90 + 1
	var ends := _ends(0, 0.11)
	var bay := (w / 2 + 2.6) / 2
	_shed_walls(k, t, w, d, h, wall, trim, wall if form == 0 else BRICKS[rng.randi() % 4], form, bay, ends)
	# Straight letters: a stencilled digit costs ten times as many triangles.
	_shed_door(k, t, door, trim, side, "AEFHKL"[lot.id % 6])
	_note_door(t, 0, 4.4)
	_note_door(t, side * (bay + 0.93), 1.0)
	k.box(t, 0, 4.5, -0.16, 2.7, 1.2, 0.12, CityMesh.shade(door, -0.25))
	k.box(t, 0, 4.57, -0.2, 2.56, 1.06, 0.06, trim)
	k.text(t.translated_local(Vector3(0, 5.1, -0.25)), "No. %d" % number, 0.62, Color("2f2730"), 2.2)
	_shed_office(k, t.translated_local(Vector3(side * bay, 0, 0)), side, door, wall, trim)
	_shed_dock(k, t.translated_local(Vector3(-side * bay, 0, 0)), side, door, trim)
	# Lapped boards stand proud of the wall, so their windows come forward with them.
	var proud := 0.06 if form == 2 else 0.0
	for s: float in [-1.0, 1.0]:
		k.add(_stamp("wide", wall, trim), t.translated_local(Vector3(s * bay, 4.42, -proud)))
		_shed_lamp(k, t.translated_local(Vector3(s * 0.85, 5.95, 0)))
		for z: float in [d * 0.27, d * 0.73] if _neighbour(s, 1) == null else []:
			k.add(_stamp("wide", wall, trim), t * Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * (w / 2 + proud), 3.4, z)))
	gable_roof(k, t, w, d, h, 2.6, 0.6, roof, wall, trim, ends)
	match form:
		0:
			_shed_gable(k, t, wall, trim, door)
			_shed_hoist(k, t.translated_local(Vector3(0, 6.55, -0.12)), 0.2)
			k.box(t, w * 0.25, h + 1.6, d * 0.5, 1.2, 2.2, 1.2, trim)
			k.box(t, w * 0.25, h + 3.8, d * 0.5, 1.5, 0.2, 1.5, Color("493d4c"))
			for n in 4:
				k.fine().trim_box(t, w * 0.25, h + 2.5 + n * 0.28, d * 0.5 - 0.63, 0.86, 0.1, 0.06, Color("8d8790"))
		1:
			_shed_dormer(k, t, wall, trim, roof, door)
			_shed_hoist(k, t.translated_local(Vector3(0, 8.02, -0.3)))
			for x: float in [-0.34, 0.0, 0.34]:
				_shed_cowl(k, t.translated_local(Vector3(x * w, h + 2.75, d / 2)))
		2:
			_shed_lantern(k, t, w * 0.66, d, h + 1.9, roof, trim)
			_shed_hoist(k, t.translated_local(Vector3(-side * bay, 3.42, -0.06)))
	for s: float in [-1.0, 1.0]:
		_shed_skylight(k, t, s * w * 0.31, 2.1, d, h)
	# Gutters stop at the gable or the dormer; each run has its own downpipe.
	var zinc := Color("8f9ba0")
	var from: float = [2.85, 1.65, 0.0][form]
	for s: float in [-1.0, 1.0]:
		var tip := w / 2 + minf(0.2, ends.y if s > 0 else ends.x)
		k.trim_box(t, s * (from + tip) / 2, 5.83, -0.7, tip - from, 0.15, 0.17, zinc)
		var x := s * (w / 2 - 0.12)
		k.strut(t * Vector3(x, 5.86, -0.68), t * Vector3(x, 5.4, -0.3), 0.11, 0.11, zinc)
		k.trim_box(t, x, 0.25, -0.3, 0.12, 5.2, 0.12, zinc)
		for n in 4:
			k.fine().trim_box(t, x, 0.4 + n * 1.5, -0.3, 0.2, 0.07, 0.16, CityMesh.shade(zinc, -0.3))


func _shed_walls(k: CityMesh, t: Transform3D, w: float, d: float, h: float, wall: Color, trim: Color, brick: Color, form: int, bay: float, ends: Vector2) -> void:
	var dado := 1.7
	var sides: Array[Transform3D] = [t, t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(w / 2, 0, d / 2)),
		t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-w / 2, 0, d / 2)), t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, d))]
	for i in 4:
		var f := sides[i]
		var a := (w if i % 3 == 0 else d) / 2
		k.kind = CityMesh.BRICK
		k.quad2(f * Vector3(a, 0, 0), f * Vector3(-a, 0, 0), f * Vector3(-a, dado, 0), f * Vector3(a, dado, 0), CityMesh.shade(brick, -0.25), brick)
		if form == 2:
			k.kind = CityMesh.PAINT
			for n in 10:
				var y := dado + n * (h - dado) / 10.0
				k.quad(f * Vector3(a, y, -0.07), f * Vector3(-a, y, -0.07), f * Vector3(-a, y + 0.45, -0.01), f * Vector3(a, y + 0.45, -0.01), CityMesh.shade(wall, 0.05 if n % 2 else -0.03))
			continue
		k.kind = CityMesh.BRICK if form == 0 else CityMesh.PLASTER
		k.quad2(f * Vector3(a, dado, 0), f * Vector3(-a, dado, 0), f * Vector3(-a, h, 0), f * Vector3(a, h, 0), CityMesh.shade(wall, -0.06), wall)
		k.kind = CityMesh.PAINT
		if form == 1 and i < 3:
			for n in int(a / 0.45):
				var x := -a + 0.45 + n * 0.9
				if i == 0 and absf(x) <= 1.4:
					continue
				# Windows sit at `bay` on the front and 0.23 of the depth off the middle on a flank: battens stop at sill and head.
				var cut := absf(absf(x) - (bay if i == 0 else d * 0.23)) < 1.08
				var sill := (4.42 if i == 0 else 3.4) - 0.14
				k.trim_box(f, x, dado, -0.03, 0.1, (sill if cut else h) - dado, 0.07, CityMesh.shade(wall, -0.18))
				if cut:
					k.trim_box(f, x, sill + 1.58, -0.03, 0.1, h - sill - 1.58, 0.07, CityMesh.shade(wall, -0.18))
	k.kind = CityMesh.PAINT
	occlude(k, t, w, d, h)
	k.faced_box(t, 0, 0, d / 2, w + 0.14, 0.7, d + 0.14, Color("989490"), CityMesh.STONE)
	k.box(t, 0, dado - 0.05, d / 2, w + 0.12, 0.16, d + 0.12, trim)
	var post := CityMesh.shade(wall, -0.14) if form == 0 else trim
	# Against a neighbour the corner posts step in, base and all, instead of standing inside each other.
	var west := -w / 2 + (0.18 if ends.x < 1.0 else 0.0)
	var east := w / 2 - (0.18 if ends.y < 1.0 else 0.0)
	for x: float in [west, -2.64, 2.64, east]:
		k.kind = CityMesh.BRICK if form == 0 else CityMesh.PAINT
		k.box(t, x, 0, 0, 0.45, h, 0.4, post)
		k.kind = CityMesh.PAINT
		k.trim_box(t, x, 0, -0.03, 0.58, 0.85, 0.46, Color("a9a5a0"))
		k.trim_box(t, x, 5.45, -0.03, 0.58, 0.2, 0.46, trim)
	for x: float in [west, east]:
		k.box(t, x, 0, d / 2, 0.2, h, 0.45, post)
		k.box(t, x, 0, d, 0.45, h, 0.45, post)
	if form == 0:
		for n in int(w / 0.9):
			k.fine().trim_box(t, -w / 2 + 0.6 + n * 0.9, 5.72, -0.08, 0.26, 0.3, 0.18, post)


## Two sliding leaves on rollers, one with a wicket door, under a sheet canopy.
func _shed_door(k: CityMesh, t: Transform3D, door: Color, trim: Color, side: float, berth: String) -> void:
	var f := k.fine()
	var dark := Color("493d4c")
	var frame := CityMesh.shade(door, -0.24)
	k.trim_box(t, 0, 0.05, -0.06, 4.86, 4.05, 0.16, trim)
	k.trim_box(t, 0, 0.04, -0.3, 4.7, 0.09, 0.56, Color("a9a5a0"))
	for s: float in [-1.0, 1.0]:
		var leaf := t.translated_local(Vector3(s * 1.11, 0, 0))
		for n in 5:
			k.trim_box(leaf, -0.88 + n * 0.44, 0.13, -0.2, 0.44, 3.8, 0.1, CityMesh.shade(door, 0.05 if n % 2 else -0.04))
		for y: float in [0.13, 2.28, 3.7]:
			k.trim_box(leaf, 0, y, -0.28, 2.18, 0.22, 0.07, frame)
		for x: float in [-1.0, 1.0]:
			k.trim_box(leaf, x * 1.005, 0.13, -0.275, 0.21, 3.8, 0.07, frame)
		if s == side:
			k.trim_box(leaf, 0, 0.35, -0.28, 1.12, 1.95, 0.06, frame)
			k.trim_box(leaf, 0, 0.4, -0.31, 0.92, 1.82, 0.06, CityMesh.shade(door, 0.22))
			_glass(k, leaf.translated_local(Vector3(0, 1.45, -0.35)), 0.5, 0.55)
			f.trim_box(leaf, 0.34, 1.12, -0.38, 0.06, 0.22, 0.08, Color("e3c274"))
			for y: float in [0.62, 1.9]:
				f.trim_box(leaf, -0.4, y, -0.35, 0.3, 0.07, 0.03, dark)
			_glass(k, leaf.translated_local(Vector3(0, 2.72, -0.26)), 1.5, 0.76)
			for n in 4:
				f.trim_box(leaf, -0.75 + n * 0.5, 2.7, -0.28, 0.07, 0.8, 0.05, frame)
			for y: float in [2.68, 3.46]:
				f.trim_box(leaf, 0, y, -0.28, 1.6, 0.07, 0.06, frame)
		else:
			for q: float in [-1.0, 1.0]:
				k.strut(leaf * Vector3(q * 0.9, 0.35, -0.28), leaf * Vector3(-q * 0.9, 2.28, -0.28), 0.16, 0.05, CityMesh.shade(door, 0.32), t.basis.z)
			f.text(leaf.translated_local(Vector3(0, 3.1, -0.262)), berth, 0.95, Color("f3e6c8"), 1.5)
			f.trim_box(leaf, side * 0.94, 1.3, -0.35, 0.07, 0.5, 0.09, dark)
		for x: float in [-0.7, 0.7]:
			f.trim_box(leaf, x, 3.62, -0.33, 0.1, 0.62, 0.04, dark)
			f.cylinder(leaf * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(x, 4.27, -0.3)), 0.12, 0.12, 0.1, 6,Color("b9b2a8"))
	# The rail runs on past the loading side, where the leaves stack when open.
	k.trim_box(t, -side * 0.85, 4.12, -0.28, 7.2, 0.1, 0.14, dark)
	for n in 6:
		f.trim_box(t, -side * 0.85 - 3.4 + n * 1.36, 4.08, -0.16, 0.12, 0.24, 0.3, dark)
	var sheet := CityMesh.shade(door, 0.3)
	for n in 18:
		var x0 := -2.88 + n * 0.32
		var y0 := 0.05 * (n % 2)
		var y1 := 0.05 - y0
		var a := t * Vector3(x0, 4.46 + y0, -0.02)
		var b := t * Vector3(x0 + 0.32, 4.46 + y1, -0.02)
		var c := t * Vector3(x0 + 0.32, 4.3 + y1, -0.68)
		var e := t * Vector3(x0, 4.3 + y0, -0.68)
		k.quad(c, e, a, b, sheet)
		k.quad(e, c, b, a, CityMesh.shade(sheet, -0.4))
	k.trim_box(t, 0, 4.2, -0.68, 5.8, 0.12, 0.05, trim)
	for x: float in [-2.64, 2.64]:
		k.strut(t * Vector3(x, 3.72, -0.2), t * Vector3(x, 4.24, -0.64), 0.09, 0.09, dark)
		f.strut(t * Vector3(x, 5.2, -0.2), t * Vector3(x, 4.36, -0.64), 0.04, 0.04, dark)


## Clerk's bay: a glazed box half a metre deep with its own door and lead roof.
func _shed_office(k: CityMesh, t: Transform3D, side: float, door: Color, wall: Color, trim: Color) -> void:
	k.trim_box(t, 0, 0, -0.25, 2.86, 0.5, 0.52, Color("a9a5a0"))
	k.trim_box(t, 0, 0.5, -0.23, 2.76, 2.2, 0.46, trim)
	k.trim_box(t, 0, 2.62, -0.27, 2.94, 0.12, 0.56, CityMesh.shade(door, -0.2))
	k.quad(t * Vector3(1.5, 2.72, -0.58), t * Vector3(-1.5, 2.72, -0.58), t * Vector3(-1.5, 3.12, 0), t * Vector3(1.5, 3.12, 0), Color("5f6f78"))
	for s: float in [-1.0, 1.0]:
		k.tri(t * Vector3(s * 1.5, 2.72, -0.58 if s < 0 else 0.0), t * Vector3(s * 1.5, 2.72, 0.0 if s < 0 else -0.58), t * Vector3(s * 1.5, 3.12, 0), trim)
	var pane := t.translated_local(Vector3(-side * 0.42, 1.2, -0.46))
	k.add(_stamp("wide", wall, trim), pane)
	for n in 3:
		k.trim_box(pane, -0.56 + n * 0.56, -0.62, -0.02, 0.5, 0.44, 0.05, CityMesh.shade(door, 0.12))
	var way := t.translated_local(Vector3(side * 0.93, 0, -0.46))
	k.trim_box(way, 0, 0.12, -0.02, 0.84, 2.32, 0.06, CityMesh.shade(door, -0.24))
	k.trim_box(way, 0, 0.16, -0.05, 0.7, 2.2, 0.05, door)
	_glass(k, way.translated_local(Vector3(0, 1.35, -0.09)), 0.46, 0.7)
	k.trim_box(way, 0, 0, -0.06, 0.96, 0.14, 0.16, Color("c6c3c0"))
	k.fine().trim_box(way, -side * 0.26, 1.1, -0.1, 0.06, 0.18, 0.06, Color("e3c274"))
	k.fine().trim_box(way, 0, 0.35, -0.08, 0.46, 0.6, 0.03, CityMesh.shade(door, -0.16))


## Loading ledge with steps, rubber buffers and a goods hatch.
func _shed_dock(k: CityMesh, t: Transform3D, side: float, door: Color, trim: Color) -> void:
	var f := k.fine()
	var dark := Color("493d4c")
	var stone := Color("b3afa9")
	var hatch := t.translated_local(Vector3(-side * 0.36, 0, 0))
	k.trim_box(hatch, 0, 0, -0.24, 2.1, 0.84, 0.5, stone)
	for n in 2:
		k.trim_box(t, side * (0.86 + n * 0.34), 0, -0.24, 0.34, 0.56 - n * 0.28, 0.5, CityMesh.shade(stone, 0.08))
	for n in 7:
		k.trim_box(hatch, -0.9 + n * 0.3, 0.72, -0.49, 0.3, 0.13, 0.03, Color("3b3540") if n % 2 else Color("f2b33d"))
	for x: float in [-0.7, 0.7]:
		k.trim_box(hatch, x, 0.24, -0.53, 0.24, 0.4, 0.1, Color("3b3540"))
	k.trim_box(hatch, 0, 0.9, -0.05, 1.86, 2.0, 0.12, trim)
	for n in 4:
		k.trim_box(hatch, -0.6 + n * 0.4, 0.95, -0.12, 0.4, 1.84, 0.07, CityMesh.shade(door, 0.05 if n % 2 else -0.06))
	for y: float in [1.12, 2.45]:
		f.trim_box(hatch, 0, y, -0.17, 1.56, 0.12, 0.04, CityMesh.shade(door, -0.3))
	f.trim_box(hatch, 0, 1.7, -0.19, 0.5, 0.06, 0.06, dark)
	k.trim_box(hatch, 0, 2.92, -0.16, 2.06, 0.1, 0.34, CityMesh.shade(door, -0.24))
	# Handrail of the steps.
	f.box(t, side * 0.72, 0.84, -0.44, 0.05, 0.9, 0.05, dark)
	f.box(t, side * 1.38, 0.05, -0.44, 0.05, 1.0, 0.05, dark)
	f.strut(t * Vector3(side * 0.72, 1.72, -0.44), t * Vector3(side * 1.38, 1.03, -0.44), 0.05, 0.05, dark)
	_shed_lamp(k, t.translated_local(Vector3(side * 1.05, 3.1, 0)))


## Swan-neck lamp with an enamel shade.
func _shed_lamp(k: CityMesh, t: Transform3D) -> void:
	var f := k.fine()
	var dark := Color("493d4c")
	f.strut(t * Vector3(0, -0.12, -0.02), t * Vector3(0, 0.1, -0.3), 0.045, 0.045, dark)
	f.strut(t * Vector3(0, 0.1, -0.3), t * Vector3(0, 0.0, -0.52), 0.045, 0.045, dark)
	f.cylinder(t.translated_local(Vector3(0, -0.16, -0.52)), 0.2, 0.05, 0.17, 8, Color("2f8086"))
	f.under(t.translated_local(Vector3(0, -0.16, -0.52)), 0.2, Color("2f8086"), 8)
	f.box(t, 0, -0.2, -0.52, 0.14, 0.08, 0.14, Color("ffe9b0"))


## Cantilever beam with sheave, rope and hook. All its loose parts are trim, so none is left hanging far away.
func _shed_hoist(k: CityMesh, t: Transform3D, fall := 0.6) -> void:
	var f := k.fine()
	var dark := Color("493d4c")
	k.box(t, 0, 0, -0.42, 0.18, 0.22, 0.9, dark)
	k.strut(t * Vector3(0, -0.42, 0), t * Vector3(0, 0.02, -0.5), 0.1, 0.1, dark)
	for x: float in [-0.08, 0.08]:
		f.box(t, x, -0.24, -0.7, 0.03, 0.3, 0.2, dark)
	f.cylinder(t * Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(-0.05, -0.14, -0.7)), 0.15, 0.15, 0.1, 10, Color("d9a854"))
	f.under(t * Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(-0.05, -0.14, -0.7)), 0.15, Color("d9a854"), 10)
	f.box(t, 0, -0.12 - fall, -0.58, 0.035, fall, 0.035, Color("cdb488"))
	t = t.translated_local(Vector3(0, -0.12 - fall, 0))
	f.box(t, 0, -0.18, -0.58, 0.14, 0.2, 0.12, Color("f2b33d"))
	var bend: Array[Vector2] = [Vector2(0, -0.18), Vector2(0, -0.28), Vector2(0.09, -0.35), Vector2(0.06, -0.46), Vector2(-0.05, -0.47), Vector2(-0.09, -0.38)]
	for n in bend.size() - 1:
		f.strut(t * Vector3(bend[n].x, bend[n].y, -0.58), t * Vector3(bend[n + 1].x, bend[n + 1].y, -0.58), 0.045, 0.045, dark)


## Stepped brick gable over the door, with the town's wheel in it.
func _shed_gable(k: CityMesh, t: Transform3D, wall: Color, trim: Color, door: Color) -> void:
	var y := 5.95
	for n in 3:
		var wide := 5.5 - n * 1.6
		var high: float = [1.05, 0.95, 0.75][n]
		k.kind = CityMesh.BRICK
		k.box(t, 0, y, 0.02, wide, high, 0.4, wall)
		k.kind = CityMesh.PAINT
		y += high
		k.box(t, 0, y - 0.02, 0.02, wide + 0.16, 0.14, 0.54, trim)
	k.gear(t.translated_local(Vector3(0, 7.51, -0.38)), 0.39, 7, 0.1, CityMesh.shade(door, 0.1), Color("fdf3dc"))


## Loft dormer with a pair of hatch doors, its face a little ahead of the wall.
func _shed_dormer(k: CityMesh, t: Transform3D, wall: Color, trim: Color, roof: Color, door: Color) -> void:
	k.kind = CityMesh.PLASTER
	k.box(t, 0, 5.95, 1.7, 2.7, 1.8, 4.0, wall)
	k.tri(t * Vector3(1.35, 7.75, -0.3), t * Vector3(-1.35, 7.75, -0.3), t * Vector3(0, 8.75, -0.3), wall)
	k.kind = CityMesh.PAINT
	var slope := atan2(1.0, 1.35)
	for s: float in [-1.0, 1.0]:
		var tilt := Basis(Vector3.BACK, -s * slope)
		k.beam(t * Transform3D(tilt, Vector3(s * 0.8, 8.24, 2.2)), Vector3(2.0, 0.12, 5.7), CityMesh.shade(roof, 0.05 * s))
		k.beam(t * Transform3D(tilt, Vector3(s * 0.8, 8.16, -0.62)), Vector3(2.0, 0.2, 0.08), trim)
		k.trim_box(t, s * 1.28, 5.95, -0.3, 0.2, 1.82, 0.12, trim)
		k.trim_box(t, s * 0.36, 6.3, -0.34, 0.7, 1.34, 0.1, CityMesh.shade(door, 0.06 * s))
		for y: float in [6.5, 7.3]:
			k.fine().trim_box(t, s * 0.36, y, -0.4, 0.62, 0.1, 0.04, CityMesh.shade(door, -0.3))
		k.strut(t * Vector3(s * 1.1, 5.5, -0.05), t * Vector3(s * 1.1, 5.95, -0.28), 0.12, 0.12, trim)
	k.trim_box(t, 0, 6.18, -0.36, 1.7, 0.12, 0.2, trim)
	k.trim_box(t, 0, 7.64, -0.32, 1.7, 0.12, 0.14, trim)
	k.box(t, 0, 8.7, 2.2, 0.3, 0.16, 5.7, CityMesh.shade(roof, -0.18))


## Glazed lantern along the ridge.
func _shed_lantern(k: CityMesh, t: Transform3D, w: float, d: float, y: float, roof: Color, trim: Color) -> void:
	k.box(t, 0, y, d / 2, w, 1.5, 2.2, trim)
	for s: float in [-1.0, 1.0]:
		var f := t * Transform3D(Basis(Vector3.UP, 0.0 if s < 0 else PI), Vector3(0, y, d / 2 + s * 1.12))
		_glass(k, f.translated_local(Vector3(0, 0.66, -0.01)), w - 0.4, 0.66)
		for n in 9:
			k.fine().trim_box(f, (n / 8.0 - 0.5) * (w - 0.4), 0.62, -0.03, 0.09, 0.74, 0.07, trim)
		var tilt := Basis(Vector3.RIGHT, s * 0.36)
		k.beam(t * Transform3D(tilt, Vector3(0, y + 1.72, d / 2 + s * 0.7)), Vector3(w + 0.5, 0.12, 1.62), CityMesh.shade(roof, 0.04 * s))
	k.box(t, 0, y + 1.93, d / 2, w + 0.56, 0.16, 0.3, CityMesh.shade(roof, -0.18))


func _shed_cowl(k: CityMesh, t: Transform3D) -> void:
	var zinc := Color("a9b4b8")
	k.box(t, 0, -0.1, 0, 0.8, 0.3, 0.8, CityMesh.shade(zinc, -0.25))
	k.cylinder(t.translated_local(Vector3(0, 0.2, 0)), 0.26, 0.26, 0.5, 9, zinc, false)
	k.cylinder(t.translated_local(Vector3(0, 0.62, 0)), 0.46, 0.3, 0.34, 9, CityMesh.shade(zinc, 0.1), false)
	k.under(t.translated_local(Vector3(0, 0.62, 0)), 0.46, CityMesh.shade(zinc, 0.1), 9)
	k.cylinder(t.translated_local(Vector3(0, 0.96, 0)), 0.3, 0.05, 0.18, 9, zinc)
	k.under(t.translated_local(Vector3(0, 0.96, 0)), 0.3, zinc, 9)


## Rooflight lying on the front slope of the gable roof.
func _shed_skylight(k: CityMesh, t: Transform3D, x: float, z: float, d: float, h: float) -> void:
	var grade := 2.6 / (d / 2)
	var f := t * Transform3D(Basis(Vector3.RIGHT, -atan(grade)), Vector3(x, h + 2.65 + grade * (z - d / 2) + 0.2, z))
	k.box(f, 0, -0.1, 0, 1.9, 0.2, 1.5, Color("dcd6c8"))
	k.glass(f * Vector3(-0.85, 0.115, 0.65), f * Vector3(0.85, 0.115, 0.65), f * Vector3(0.85, 0.115, -0.65), f * Vector3(-0.85, 0.115, -0.65))
	for q: float in [-0.28, 0.28]:
		k.fine().box(f, q, 0.1, 0, 0.07, 0.05, 1.4, Color("dcd6c8"))


func _glass(k: CityMesh, t: Transform3D, w: float, h: float) -> void:
	var a := w / 2
	k.glass(t * Vector3(a, 0, 0), t * Vector3(-a, 0, 0), t * Vector3(-a, h, 0), t * Vector3(a, h, 0))


## Openings are baked once per colour pair, then stamped with native transforms.
func _stamp(kind: String, accent: Color, trim: Color) -> CityMesh:
	var key := [kind, accent, trim]
	if _stamps.has(key):
		return _stamps[key]
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var frame := trim if trim.get_luminance() > 0.5 else trim.lerp(Color("fbf5e6"), 0.12)
	match kind:
		"sash":
			_window(k, SASH.x, SASH.y, 2, 2, frame)
		"wide":
			_window(k, 1.65, 1.3, 3, 1, frame)
		"small":
			_window(k, SMALL.x, SMALL.y, 2, 1, frame)
		"shutter":
			_window(k, 1.0, 1.45, 2, 2, frame)
			for s: float in [-1.0, 1.0]:
				k.trim_box(t, s * 0.8, 0, -0.08, 0.5, 1.45, 0.08, accent)
				for i in 5:
					k.fine().trim_box(t, s * 0.8, 0.14 + i * 0.26, -0.13, 0.4, 0.07, 0.04, CityMesh.shade(accent, -0.2))
		"lattice":
			_window(k, 1.6, 1.35, 1, 1, frame)
			for i in 5:
				k.fine().trim_box(t, 0, 0.82 + i * 0.11, -0.13, 1.5, 0.05, 0.12, Color("dfe6ee"))
			k.trim_box(t, 0, 1.38, -0.2, 1.7, 0.08, 0.3, accent)
		"tall":
			_window(k, 1.35, 2.15, 2, 2, frame)
		"door":
			k.trim_box(t, 0, 0, -0.04, 1.4, 2.4, 0.14, frame)
			k.trim_box(t, 0, 0, -0.1, 1.12, 2.24, 0.1, accent)
			_glass(k, t.translated_local(Vector3(0, 1.25, -0.16)), 0.72, 0.75)
			k.trim_box(t, 0, 0.25, -0.16, 0.72, 0.75, 0.04, CityMesh.shade(accent, -0.18))
			k.trim_box(t, 0.44, 1.05, -0.19, 0.08, 0.2, 0.08, Color("e3c274"))
			k.trim_box(t, 0, -0.06, -0.4, 1.7, 0.12, 0.8, Color("c6c3c0"))
			k.trim_box(t, 0, 0.06, -0.55, 1.0, 0.03, 0.5, Color("b8674a"))
	_stamps[key] = k
	return k


func _window(k: CityMesh, w: float, h: float, cols: int, rows: int, frame: Color) -> void:
	var t := Transform3D.IDENTITY
	_glass(k, t.translated_local(Vector3(0, 0, -0.03)), w, h)
	# Curtain strips behind the mullions give life to the panes.
	for s: float in [-1.0, 1.0]:
		k.fine().trim_box(t, s * w * 0.41, 0.03, -0.035, w * 0.15, h - 0.06, 0.02, Color("fdf0d8"))
		k.trim_box(t, s * (w / 2 + 0.05), -0.02, -0.06, 0.12, h + 0.12, 0.16, frame)
	k.trim_box(t, 0, h, -0.08, w + 0.34, 0.14, 0.24, frame)
	k.trim_box(t, 0, -0.14, -0.13, w + 0.4, 0.14, 0.32, CityMesh.shade(frame, 0.2))
	_face_dim(k, t, 0, w, h * 0.55, h, -0.06, 0.0, 0.6)
	_face_dim(k, t, 0, w * 0.96, -0.85, -0.14, -0.02, 0.0, 0.5)
	k.fine().trim_box(t, 0, h - 0.07, -0.05, w, 0.07, 0.05, Color("4f4252"))
	for i in range(1, cols):
		k.fine().trim_box(t, -w / 2 + w * i / cols, 0, -0.066, 0.06, h - 0.07, 0.052, frame)
	for i in range(1, rows):
		k.fine().trim_box(t, 0, h * 0.62, -0.07, w, 0.06, 0.06, frame)
