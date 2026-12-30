class_name CityWalls
extends RefCounted
## The working side of the town: what hangs on side walls and backs, and the paper stuck on every wall.
## Builders note the walls and what they already carry; the dressing grows its ivy, then `fit` fills what is left bare.

const INK := Color("3f3a45")
const STEEL := Color("a9b4c2")
const PAPER := Color("f7efdc")
const TEAL := Color("2f8086")
const NOTICES := 6
## Height of the cable that runs along a side wall, under the first floor line.
const RUN_Y := 2.96
## Low things that need the ground before them: width, height, and foot above the ground.
const KIT := {
	"meters": Vector3(1.15, 1.0, 1.0), "junction": Vector3(0.56, 0.72, 1.15), "gas": Vector3(0.62, 1.7, 0.02), "lamp": Vector3(0.5, 0.6, 2.2),
	"vent": Vector3(0.8, 0.5, 2.2), "hood": Vector3(0.5, 0.56, 2.15), "plate": Vector3(0.6, 0.46, 1.6), "door": Vector3(1.3, 2.75, 0.02),
	"dish": Vector3(0.8, 0.8, 0.0), "board": Vector3(1.5, 1.05, 1.15),
	"grate": Vector3(0.9, 0.34, 0.12), "hatch": Vector3(0.76, 0.42, 0.12), "tap": Vector3(0.56, 1.25, 0.1), "bell": Vector3(0.26, 0.5, 1.15),
	"bills": Vector3(0.9, 0.6, 1.0),
}
## What hangs above the ground floor: width, height, and foot above the floor line. The first two give the storey
## its weight, the rest fill in.
const UPPER := {
	"cooler": Vector3(1.0, 0.84, 0.2), "balcony": Vector3(2.0, 2.56, 0.06), "vent": Vector3(0.8, 0.5, 1.3), "hood": Vector3(0.5, 0.56, 1.2),
	"dish": Vector3(0.8, 0.8, 1.1), "flue": Vector3(0.42, 1.5, 0.7), "patch": Vector3(1.5, 1.1, 0.5), "tie": Vector3(0.6, 0.6, 1.9),
	"panel": Vector3(0.86, 2.0, 0.4),
}


class Wall:
	var at: Transform3D ## middle of the foot of the wall, front towards -Z
	var half: float
	var top: float
	var skin: int
	var paint: Color
	var taken: Array[Rect2] = []
	## Windows a person could lean out of: middle x, sill, width and height of the panes.
	var windows: Array[Vector4] = []

	## Notes a thing whose foot is at `world`: how wide it is and how far it reaches below and above that point.
	func mark(world: Vector3, wide: float, low: float, high: float) -> void:
		var p := at.affine_inverse() * world
		taken.append(Rect2(p.x - wide / 2, p.y + low, wide, high - low))

	## Notes a window by the middle of its sill.
	func window(world: Vector3, pane: Vector2) -> void:
		var p := at.affine_inverse() * world
		windows.append(Vector4(p.x, p.y, pane.x, pane.y))
		mark(world, pane.x + 0.45, -0.25, pane.y + 0.3)

	func bare(spot: Rect2) -> bool:
		return not taken.any(func(r: Rect2) -> bool: return r.intersects(spot))


## Side walls and backs of the ordinary houses, in the order they were built.
static var all: Array[Wall] = []
static var _stamps := {}


## Forgets the walls of the last town, and the prints lettered in its language.
static func reset() -> void:
	all.clear()
	_stamps.clear()


static func note(at: Transform3D, length: float, top: float, skin: int, paint: Color) -> Wall:
	var wall := Wall.new()
	wall.at = at
	wall.half = length / 2
	wall.top = top
	wall.skin = skin
	wall.paint = paint
	all.append(wall)
	return wall


## Hangs meters, cables, machines, vents, lamps and posters wherever a wall is bare and somebody can see it. Each wall has
## dice of its own, so no two carry the same set and nothing else in town moves.
static func fit(city: CityBuilder, layout: CityLayout, props: CityProps) -> void:
	var house := Vector2i(-1, 0)
	for i in all.size():
		var wall := all[i]
		if i % 3 == 0:
			# The three walls of a house share its taste in windows, and no house copies the one before it.
			house = Vector2i(posmod(house.x + 1 + hash([CityLayout.SEED + 29, wall.at.origin]) % 4, 5), i / 3)
		var ahead := func(x: float, out: float) -> Vector2:
			var p := wall.at * Vector3(x, 0, -out)
			return Vector2(p.x, p.z)
		var mid: Vector2 = ahead.call(0.0, 0.5)
		if not CityLayout.TOWN.grow(-1.5).has_point(mid):
			continue
		var dice := RandomNumberGenerator.new()
		dice.seed = hash([CityLayout.SEED + 23, wall.at.origin])
		var clear := func(x: float) -> bool: return not layout.in_lot(ahead.call(x, 0.9)) and not layout.in_lot(ahead.call(x, 1.8))
		var seen := [1.5, 3.5, 6.0].any(func(out: float) -> bool: return _public(ahead.call(0.0, out)))
		var k := city.at(mid.x, mid.y)
		var f := k.fine()
		if seen and dice.randf() < 0.55:
			_mural(k, wall, clear, dice)
		_downpipe(f, wall, clear, 1.0 if dice.randf() < 0.5 else -1.0)
		var kit: Array[String] = ["meters", "junction", "gas", "lamp", "vent", "hood", "plate", "board", "papers", "door"]
		shuffle(kit, dice)
		var feeds: Array[Vector2] = []
		var left := int(wall.half * (1.2 if seen else 0.6))
		for id in kit:
			if left == 0:
				break
			var size: Vector3 = KIT.get(id, Vector3(1.3, 0.62, 1.3))
			var x := _bare(wall, dice.randf_range(-0.8, 0.8) * wall.half, size.z, size.x, size.y, clear)
			if is_nan(x):
				continue
			# A door wants a step of free ground; the rest only has to clear the sheds and crates that lean on the wall.
			var reach := 0.45 if id == "door" else 0.2
			if props.crowds_box(ahead.call(x, reach), Vector2(size.x / 2, reach), wall.at.basis.get_euler().y, size.z + 0.1, size.z + size.y):
				continue
			wall.taken.append(Rect2(x - size.x / 2, size.z, size.x, size.y))
			left -= 1
			if id == "papers":
				_papers(f, wall.at.translated_local(Vector3(x, size.z, 0)), 3, dice)
				continue
			hang(k, "%s%d" % [id, dice.randi() % 3], wall.at.translated_local(Vector3(x, size.z, 0)))
			if id in ["meters", "junction", "lamp"]:
				feeds.append(Vector2(x, size.z + size.y))
		var runs := _cable(f, wall, clear, RUN_Y)
		for feed in feeds:
			# Only what hangs under a cable is fed from it.
			var up := RUN_Y - feed.y
			if runs.any(func(r: Vector2) -> bool: return feed.x > r.x and feed.x < r.y) and wall.bare(Rect2(feed.x - 0.05, feed.y + 0.02, 0.1, up)):
				f.trim_box(wall.at, feed.x, feed.y - 0.04, -0.03, 0.05, up + 0.04, 0.05, INK)
		_storeys(k, wall, clear, seen, dice, house)


## The wall through `p` that looks towards `out`, or null where the house keeps no note of it.
static func along(p: Vector2, out: Vector2) -> Wall:
	for wall in all:
		var from := Vector2(wall.at.origin.x, wall.at.origin.z) - p
		var ahead := wall.at.basis * Vector3.FORWARD
		if from.length() < 0.3 and Vector2(ahead.x, ahead.z).dot(out) > 0.9:
			return wall
	return null


## Fittings go with the fine trim, and their rain marks with the shade of the block: fine trim draws none.
static func hang(k: CityMesh, id: String, t: Transform3D) -> void:
	var stamp := _stamp(id)
	k.fine().add(stamp, t)
	if stamp.shadow:
		k.shadow.add(stamp.shadow, t)


## True where people walk past: such a wall carries more, and may be painted.
static func _public(p: Vector2) -> bool:
	return CityLayout.in_road(p, 4.0) or absf(CityLayout.canal_distance(p)) < 13.5 or CityLayout.PARK.grow(4.0).has_point(p) or CityLayout.LANE.grow(1.0).has_point(p) \
		or CityLayout.PLAZA.has_point(p) or CityLayout.FORECOURT.has_point(p) or CityLayout.STATION.has_point(p)


## Middle nearest to `x` where a fitting stands on bare wall with open air before it; NAN if there is none.
static func _bare(wall: Wall, x: float, y: float, w: float, h: float, clear: Callable) -> float:
	var limit := wall.half - 0.25 - w / 2
	if limit < 0.0:
		return NAN
	for n in int(limit * 2 / 0.15) + 1:
		for s: float in [1.0, -1.0]:
			var at := x + s * n * 0.15
			if absf(at) <= limit and wall.bare(Rect2(at - w / 2 - 0.07, y, w + 0.14, h)) and clear.call(at):
				return at
	return NAN


## Rainwater pipe at one end of a wall that has none, with a hopper under the eave and a shoe over the pavement.
static func _downpipe(f: CityMesh, wall: Wall, clear: Callable, side: float) -> void:
	var zinc := Color("8f969a")
	for s: float in [side, -side]:
		var x := s * (wall.half - 0.34)
		if clear.call(x) and wall.bare(Rect2(x - 0.12, 0, 0.24, wall.top)):
			wall.taken.append(Rect2(x - 0.15, 0, 0.3, wall.top))
			f.trim_box(wall.at, x, 0.24, -0.11, 0.1, wall.top - 0.75, 0.1, zinc)
			f.trim_box(wall.at, x, wall.top - 0.55, -0.13, 0.28, 0.24, 0.22, CityMesh.shade(zinc, 0.08))
			f.strut(wall.at * Vector3(x, 0.28, -0.11), wall.at * Vector3(x, 0.12, -0.26), 0.1, 0.1, zinc)
			for n in int(wall.top / 2.6) + 1:
				f.trim_box(wall.at, x, 0.7 + n * 2.6, -0.1, 0.17, 0.06, 0.16, CityMesh.shade(zinc, -0.35))
			return


## Clipped cables along the wall. They stop at whatever climbs across them, and a stretch too short to lead
## anywhere is left out. Returns where each one starts and ends.
static func _cable(f: CityMesh, wall: Wall, clear: Callable, y: float) -> Array[Vector2]:
	var runs: Array[Vector2] = []
	var step := 0.8
	var from := -wall.half + 0.3
	var run := 0
	for n in int((wall.half * 2.0 - 0.5) / step) + 1:
		var x := from + run * step
		if x + step < wall.half - 0.2 and wall.bare(Rect2(x, y - 0.1, step, 0.14)) and clear.call(x + step / 2):
			run += 1
			continue
		if run >= 3:
			var wide := run * step
			runs.append(Vector2(from, from + wide))
			f.trim_box(wall.at, from + wide / 2, y, -0.05, wide, 0.03, 0.035, INK)
			f.trim_box(wall.at, from + wide / 2, y - 0.055, -0.045, wide, 0.022, 0.03, STEEL)
			for q in range(0, run + 1, 2):
				f.trim_box(wall.at, from + q * step, y - 0.075, -0.05, 0.05, 0.125, 0.06, CityMesh.shade(STEEL, -0.3))
			for end: float in [from, from + wide]:
				f.trim_box(wall.at, end, y - 0.12, -0.07, 0.18, 0.2, 0.12, STEEL)
		from += (run + 1) * step
		run = 0
	return runs


## Puts a list in the order the dice give it.
static func shuffle(kit: Array[String], dice: RandomNumberGenerator) -> void:
	for i in kit.size():
		var j := dice.randi_range(i, kit.size() - 1)
		var held := kit[i]
		kit[i] = kit[j]
		kit[j] = held


## Dresses a wall above the ground floor, storey by storey: first its windows, then the wall between them.
## `house` holds the taste of the house and its number.
static func _storeys(k: CityMesh, wall: Wall, clear: Callable, seen: bool, dice: RandomNumberGenerator, house: Vector2i) -> void:
	var f := k.fine()
	for pane in wall.windows:
		if pane.y > CityBuildings.GROUND_H and clear.call(pane.x) and dice.randf() < 0.55:
			_window(f, wall, pane, house, dice)
	var riser := _riser(f, wall, clear, dice)
	var kit: Array[String] = []
	var last := "hood"
	for storey in range(1, 9):
		var foot := CityBuildings.GROUND_H + (storey - 1) * CityBuildings.FLOOR_H
		if foot + 2.9 > wall.top:
			break
		if dice.randf() < 0.35:
			_cable(f, wall, clear, foot + 2.72)
		var left := maxi(1, roundi(wall.half * (0.5 if storey < 3 else 0.32))) # high up, less is read
		var turns := UPPER.size()
		var lead := true
		while left > 0 and turns > 0:
			turns -= 1
			if kit.is_empty():
				kit.assign(UPPER.keys())
				shuffle(kit, dice)
			var id: String = ["cooler", "cooler", "balcony"][dice.randi() % 3] if lead else kit.pop_back()
			lead = false
			if id == last or (id == "panel" and not seen) or (id == "patch" and wall.skin == CityMesh.BRICK):
				continue
			var size: Vector3 = UPPER[id]
			var y := foot + size.z
			var x := _bare(wall, dice.randf_range(-0.85, 0.85) * wall.half, y, size.x, size.y, clear)
			if is_nan(x) and id == "cooler":
				# No room between the windows: under a sill, across the floor line.
				y = foot - 0.24
				x = _bare(wall, dice.randf_range(-0.85, 0.85) * wall.half, y, size.x, size.y, clear)
			if is_nan(x):
				continue
			wall.taken.append(Rect2(x - size.x / 2, y, size.x, size.y))
			last = id
			left -= 1
			var t := wall.at.translated_local(Vector3(x, y, 0))
			if id == "patch":
				_patch(k, wall, t, dice)
				continue
			hang(k, "%s%d" % [id, (house.y + storey) % 3], t)
			if id == "cooler" and not is_nan(riser) and absf(riser - x) < 3.2:
				# Its line runs along the wall to the riser, where nothing is in between.
				var from := riser if riser < x else x + 0.45
				var to := x - 0.45 if riser < x else riser
				if to - from > 0.1 and wall.bare(Rect2(from + 0.12, y + 0.3, to - from - 0.14, 0.1)):
					f.trim_box(wall.at, (from + to) / 2, y + 0.32, -0.05, to - from, 0.05, 0.05, STEEL)


## Conduit that climbs from the cable over the ground floor to the eave, with a box at every floor. Returns its x.
static func _riser(f: CityMesh, wall: Wall, clear: Callable, dice: RandomNumberGenerator) -> float:
	var high := wall.top - RUN_Y - 0.5
	if high < 2.0:
		return NAN
	var x := _bare(wall, dice.randf_range(-0.9, 0.9) * wall.half, RUN_Y + 0.1, 0.24, high - 0.1, clear)
	if is_nan(x):
		return NAN
	wall.taken.append(Rect2(x - 0.12, RUN_Y + 0.1, 0.24, high - 0.1))
	f.trim_box(wall.at, x + 0.04, RUN_Y, -0.05, 0.05, high, 0.05, INK)
	f.trim_box(wall.at, x - 0.04, RUN_Y, -0.045, 0.04, high - 0.5, 0.04, STEEL)
	f.trim_box(wall.at, x, RUN_Y - 0.12, -0.07, 0.2, 0.22, 0.12, STEEL)
	for storey in range(1, 9):
		var y := CityBuildings.GROUND_H + (storey - 1) * CityBuildings.FLOOR_H
		if y + 1.0 > wall.top:
			break
		f.trim_box(wall.at, x, y + 0.2, -0.08, 0.24, 0.3, 0.13, STEEL)
		f.trim_box(wall.at, x, y + 1.6, -0.05, 0.2, 0.05, 0.07, CityMesh.shade(STEEL, -0.35))
	return x


## What a house hangs at its windows: shutters, an awning, a flower box, washing on a pole or a rail with pots.
static func _window(f: CityMesh, wall: Wall, pane: Vector4, house: Vector2i, dice: RandomNumberGenerator) -> void:
	var t := wall.at.translated_local(Vector3(pane.x, pane.y, 0))
	var cloth: Color = [Color("c26a52"), Color("3f7f86"), Color("d9a854"), Color("56704f"), Color("4d6790")][(house.x * 2 + house.y) % 5]
	var way := house.x if dice.randf() < 0.7 else dice.randi() % 5
	var edge := pane.z / 2 + 0.11
	if way == 0:
		var leaf := pane.z / 2 - 0.02
		var beside := [-1.0, 1.0].all(func(s: float) -> bool:
			var x := pane.x + s * (edge + leaf / 2 + 0.07)
			return absf(x) + leaf / 2 < wall.half - 0.15 and wall.bare(Rect2(x - leaf / 2 + 0.06, pane.y, leaf - 0.06, pane.w)))
		if beside:
			for s: float in [-1.0, 1.0]:
				var x := s * (edge + leaf / 2 + 0.03)
				wall.taken.append(Rect2(pane.x + x - leaf / 2, pane.y, leaf, pane.w))
				f.trim_box(t, x, 0.0, -0.05, leaf, pane.w, 0.06, cloth)
				for n in 4:
					CityProps._plate(f, t, x, 0.1 + n * (pane.w - 0.12) / 4, -0.086, leaf - 0.12, 0.05, CityMesh.shade(cloth, -0.28))
			return
		way = 1 + dice.randi() % 4
	if way == 3 and not wall.bare(Rect2(pane.x - pane.z / 2, pane.y - 0.8, pane.z, 0.5)):
		way = 2
	match way:
		1:
			var top := pane.w + 0.3
			var wide := pane.z + 0.42
			var low := top - 0.42
			f.quad(t * Vector3(wide / 2, low, -0.66), t * Vector3(-wide / 2, low, -0.66), t * Vector3(-wide / 2, top, -0.03), t * Vector3(wide / 2, top, -0.03), cloth)
			f.quad(t * Vector3(-wide / 2, low - 0.02, -0.65), t * Vector3(wide / 2, low - 0.02, -0.65), t * Vector3(wide / 2, top - 0.02, -0.03), t * Vector3(-wide / 2, top - 0.02, -0.03), CityMesh.shade(cloth, -0.35))
			for n in 5:
				var strip := wide / 5
				CityProps._plate(f, t, -wide / 2 + strip * (n + 0.5), low - 0.15, -0.66, strip, 0.15, PAPER if n % 2 else cloth)
			for s: float in [-1.0, 1.0]:
				f.strut(t * Vector3(s * (wide / 2 - 0.03), low - 0.25, -0.05), t * Vector3(s * (wide / 2 - 0.03), low, -0.63), 0.03, 0.03, INK)
		2:
			f.add(_stamp("flowers%d" % (dice.randi() % 3)), t)
		3:
			wall.taken.append(Rect2(pane.x - 0.6, pane.y - 0.85, 1.2, 0.6))
			f.add(_stamp("washing%d" % (dice.randi() % 3)), t)
		4:
			f.add(_stamp("rail%d" % (dice.randi() % 3)), t)


## Where render has come away, whole bricks show behind it, course by course, under the broken lip of the render.
static func _patch(k: CityMesh, wall: Wall, t: Transform3D, dice: RandomNumberGenerator) -> void:
	var was := k.kind
	var brick: Color = CityBuildings.BRICKS[dice.randi() % 4]
	var course := 0.2
	for n in 5:
		var reach: float = [0.3, 0.58, 0.68, 0.52, 0.26][n]
		var from := -reach + dice.randf_range(-0.12, 0.26)
		var to := reach + dice.randf_range(-0.26, 0.12)
		k.kind = CityMesh.BRICK
		k.quad(t * Vector3(to, n * course, -0.014), t * Vector3(from, n * course, -0.014), t * Vector3(from, (n + 1) * course, -0.014), t * Vector3(to, (n + 1) * course, -0.014), brick)
		CityProps._ink_last(k, 0, 0)
		k.kind = CityMesh.PLAIN
		for x: float in [from, to]:
			CityProps._plate(k, t, x, n * course, -0.018, 0.035, course, CityMesh.shade(wall.paint, -0.35))
			CityProps._ink_last(k, 0, 0)
	k.kind = was


## Old trade sign painted straight on the wall: a faded field, the mark of the house and its trade in tall letters.
static func _mural(k: CityMesh, wall: Wall, clear: Callable, dice: RandomNumberGenerator) -> void:
	for size: Vector2 in [Vector2(4.2, 1.75), Vector2(3.2, 1.6)]:
		for y: float in [1.05, 4.15]:
			var x := _bare(wall, 0.0, y, size.x, size.y, clear) if y + size.y < wall.top - 0.6 else NAN
			if is_nan(x):
				continue
			wall.taken.append(Rect2(x - size.x / 2, y, size.x, size.y))
			var t := wall.at.translated_local(Vector3(x, y, -0.06))
			var coat: Color = [Color("2f6f78"), Color("a8503c"), Color("c08a3a"), Color("3f5580"), Color("5b7a52")][dice.randi() % 5]
			coat = coat.lerp(wall.paint, 0.22)
			var cream := Color("f1e6cb").lerp(wall.paint, 0.15)
			var a := size.x / 2
			# On brick the courses show through the paint.
			k.kind = CityMesh.BRICK if wall.skin == CityMesh.BRICK else CityMesh.PLAIN
			k.quad(t * Vector3(a, 0, 0), t * Vector3(-a, 0, 0), t * Vector3(-a, size.y, 0), t * Vector3(a, size.y, 0), coat)
			k.kind = CityMesh.PLAIN
			for low: float in [0.07, size.y - 0.12]:
				CityProps._plate(k, t, 0, low, -0.008, size.x - 0.16, 0.05, cream)
			for s: float in [-1.0, 1.0]:
				CityProps._plate(k, t, s * (a - 0.105), 0.07, -0.008, 0.05, size.y - 0.14, cream)
			k.kind = CityMesh.PAINT
			var f := k.fine()
			CityArena._crest(f, t.translated_local(Vector3(a - 0.72, size.y * 0.56, -0.016)), 0.3, dice.randi(), cream)
			var word: String = CityBuildings.SIGNS[dice.randi() % CityBuildings.SIGNS.size()]
			lettering(f, t.translated_local(Vector3(-0.42, size.y * 0.58, -0.016)), word, 0.62, cream, size.x - 1.75, false)
			for n in 3:
				CityProps._plate(f, t, -0.42 - n * 0.12, 0.44 - n * 0.09, -0.012, size.x - 2.1 - n * 0.24, 0.04, cream)
			# Paint has flaked off along the edges, and rain has run over what is left.
			for n in 7:
				var p := Vector2(dice.randf_range(-a, a), 0.0 if n % 2 else size.y)
				var r := dice.randf_range(0.12, 0.3)
				var into := 1.0 if n % 2 else -1.0
				f.kind = wall.skin if wall.skin == CityMesh.BRICK else CityMesh.PLAIN
				var chip: Array[Vector3] = [t * Vector3(clampf(p.x + r, -a, a), p.y, -0.02), t * Vector3(clampf(p.x - r, -a, a), p.y, -0.02), t * Vector3(clampf(p.x - r * 0.4, -a, a), p.y + into * r * 0.7, -0.02), t * Vector3(clampf(p.x + r * 0.6, -a, a), p.y + into * r * 0.45, -0.02)]
				if into > 0.0:
					f.quad(chip[0], chip[1], chip[2], chip[3], wall.paint)
				else:
					f.quad(chip[3], chip[2], chip[1], chip[0], wall.paint)
				CityProps._ink_last(f, 0, 0)
			f.kind = CityMesh.PAINT
			for n in 2:
				var q := dice.randf_range(-0.7, 0.7) * a
				k.drip(t * Vector3(q + 0.4, size.y * 0.35, -0.03), t * Vector3(q - 0.4, size.y * 0.35, -0.03), t * Vector3(q - 0.4, size.y, -0.03), t * Vector3(q + 0.4, size.y, -0.03), 0.5)
			return


## A row of notices, no two alike side by side, each stuck up a little crooked.
static func _papers(f: CityMesh, t: Transform3D, count: int, dice: RandomNumberGenerator) -> void:
	var first := dice.randi()
	for n in count:
		var tilt := Basis(Vector3.BACK, dice.randf_range(-0.06, 0.06))
		f.add(notice(first + n * (1 + first % 2 * 4)), t * Transform3D(tilt, Vector3((n - (count - 1) * 0.5) * 0.42, dice.randf_range(0.02, 0.1), -0.06)))


## Printed sheet 0.34 m wide and 0.46 m high standing on the origin, front towards -Z. Six designs.
static func notice(design: int) -> CityMesh:
	design = posmod(design, NOTICES)
	var key := "notice%d" % design
	if _stamps.has(key):
		return _stamps[key]
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var paper: Color = [Color("235f70"), Color("f0a24a"), PAPER, Color("fbf6ea"), Color("e4eee6"), Color("c9503c")][design]
	# The sheet, one corner of it torn and turned over.
	var tear := 0.05 + 0.02 * (design % 3)
	var s := 1.0 if design % 2 else -1.0
	k.quad(Vector3(0.17, 0, 0), Vector3(-0.17, 0, 0), Vector3(-0.17, 0.46 - tear, 0), Vector3(0.17, 0.46 - tear, 0), paper)
	CityProps._ink_last(k, 1, 0)
	var high: Array[float] = [0.17 - (tear if s > 0.0 else 0.0), -0.17 + (tear if s < 0.0 else 0.0)]
	k.quad(Vector3(0.17, 0.46 - tear, 0), Vector3(-0.17, 0.46 - tear, 0), Vector3(high[1], 0.46, 0), Vector3(high[0], 0.46, 0), paper)
	CityProps._ink_last(k, 1, 0)
	k.kind = CityMesh.PLAIN
	var fold: Array[Vector3] = [Vector3(s * 0.17, 0.46 - tear, -0.012), Vector3(s * (0.17 - tear), 0.46 - tear * 1.1, -0.02), Vector3(s * (0.17 - tear), 0.46, -0.012)]
	if s > 0.0:
		k.tri(fold[0], fold[1], fold[2], CityMesh.shade(paper, -0.3))
	else:
		k.tri(fold[2], fold[1], fold[0], CityMesh.shade(paper, -0.3))
	var bar := func(x: float, y: float, w: float, h: float, col: Color) -> void: CityProps._plate(k, t, x, y, -0.006, w, h, col)
	var dark := Color("3a3540")
	match design:
		0: # Duel night: two sparks clash over a gold band.
			bar.call(0.0, 0.2, 0.3, 0.2, Color("174552"))
			for q: float in [-1.0, 1.0]:
				CityArena._crest(k, Transform3D(Basis(Vector3.BACK, q * 0.35), Vector3(q * 0.07, 0.3, -0.012)), 0.062, 2, Color("ffc85a") if q > 0.0 else Color("f1705a"))
			bar.call(0.0, 0.1, 0.34, 0.085, Color("ffc85a"))
			lettering(k, Transform3D(Basis(), Vector3(0, 0.142, -0.012)), "DUEL", 0.06, dark, 0.28, false)
			for n in 3:
				bar.call(0.0, 0.068 - n * 0.022, 0.26 - n * 0.05, 0.01, Color("bfe2e0"))
		1: # Summer fair by the sea: a sun, three waves, the programme.
			k.kind = CityMesh.PLAIN
			CityArena._disc(k, Transform3D(Basis(), Vector3(0, 0.3, -0.006)), 0.085, 10, Color("fff0c4"))
			for n in 3:
				bar.call(0.0, 0.2 - n * 0.032, 0.34, 0.032, [Color("5fb6b8"), Color("2f8f98"), Color("1f5f7d")][n])
			CityArena._crest(k, Transform3D(Basis(), Vector3(0, 0.185, -0.012)), 0.07, 1, PAPER)
			for n in 4:
				bar.call(-0.03 + 0.02 * (n % 2), 0.1 - n * 0.025, 0.24 - 0.04 * (n % 2), 0.011, Color("7a3a2a"))
		2: # Notice of the ward with a red seal and slips to tear off, two of them gone.
			bar.call(0.0, 0.39, 0.26, 0.03, dark)
			for n in 7:
				bar.call(-0.01 - 0.02 * (n * n % 3), 0.35 - n * 0.026, 0.27 - 0.04 * (n * n % 3), 0.009, Color("8b8790"))
			CityArena._disc(k, Transform3D(Basis(), Vector3(0.095, 0.155, -0.012)), 0.036, 8, Color("cf4a3a"))
			bar.call(0.0, 0.098, 0.34, 0.005, dark)
			for n in 6:
				var x := -0.1417 + n * 0.0567
				if n in [1, 4]:
					bar.call(x, 0.0, 0.05, 0.095, Color("8d857c"))
				else:
					bar.call(x, 0.015, 0.012, 0.07, Color("9a96a0"))
				bar.call(x + 0.0283, 0.0, 0.004, 0.098, Color("b8b0a2"))
		3: # Somebody lost a winding key.
			bar.call(0.0, 0.17, 0.28, 0.17, Color("f3d98f"))
			CityArena._crest(k, Transform3D(Basis(Vector3.BACK, 0.5), Vector3(0, 0.255, -0.012)), 0.055, 3, Color("a8762c"))
			bar.call(0.0, 0.372, 0.28, 0.042, Color("cf4a3a"))
			bar.call(0.0, 0.356, 0.2, 0.008, Color("cf4a3a"))
			for n in 4:
				bar.call(-0.02 * (n % 2), 0.135 - n * 0.026, 0.27 - 0.05 * (n % 2), 0.01, Color("6f6a76"))
			bar.call(0.0, 0.02, 0.2, 0.022, dark)
		4: # Timetable of the boats.
			bar.call(0.0, 0.36, 0.34, 0.07, TEAL)
			CityArena._crest(k, Transform3D(Basis(), Vector3(0.11, 0.39, -0.012)), 0.024, 1, PAPER)
			CityProps._plate(k, t, -0.05, 0.387, -0.012, 0.17, 0.018, PAPER)
			for n in 8:
				var y := 0.315 - n * 0.037
				if n % 2 == 0:
					bar.call(0.0, y - 0.01, 0.31, 0.034, Color("c6dcd6"))
				for c in 3:
					CityProps._plate(k, t, 0.1 - c * 0.1, y, -0.011, 0.07 if c else 0.085, 0.012, Color("cf4a3a") if c == 2 and n == 3 else Color("4f6468"))
		5: # Fair price: a burst with the mark of the house.
			for n in 6:
				var ray := Transform3D(Basis(Vector3.BACK, n * PI / 6), Vector3(0, 0.26, -0.006 - n * 0.0006))
				CityProps._plate(k, ray, 0, -0.012, 0, 0.29, 0.024, Color("ffd76a"))
			CityArena._disc(k, Transform3D(Basis(), Vector3(0, 0.26, -0.012)), 0.105, 10, Color("ffd76a"))
			CityArena._crest(k, Transform3D(Basis(), Vector3(0, 0.26, -0.018)), 0.055, 2, Color("a83426"))
			bar.call(0.0, 0.4, 0.28, 0.024, PAPER)
			for n in 3:
				bar.call(0.0, 0.1 - n * 0.03, 0.26 - n * 0.05, 0.014, PAPER)
	# Tape at the top corner that held.
	CityProps._plate(k, Transform3D(Basis(Vector3.BACK, s * 0.6), Vector3(-s * 0.145, 0.435, -0.016)), 0, -0.012, 0, 0.075, 0.026, Color("e9dcae"))
	k.kind = CityMesh.PAINT
	_stamps[key] = k
	return k


## Lettering at the cost of what it needs: a text stamp holds three shifted copies of every glyph; print takes the
## middle one, and a painted sign the outer two, which are as bold together as all three.
static func lettering(k: CityMesh, t: Transform3D, word: String, height: float, col: Color, wide: float, bold := true) -> void:
	var full := CityMesh.text_stamp(I18n.text(word))
	var key := "text%d%s" % [int(bold), I18n.text(word)]
	if not _stamps.has(key):
		var some := CityMesh.new()
		for copy: int in [0, 8] if bold else [4]:
			for i in range(copy, full.verts.size(), 12):
				some.verts.append_array(full.verts.slice(i, i + 4))
				some.normals.append_array(full.normals.slice(i, i + 4))
				some.uvs.append_array(full.uvs.slice(i, i + 4))
				some.sizes.append_array(full.sizes.slice(i, i + 4))
		_stamps[key] = some
	var box := full.bounds()
	height = minf(height, wide / box.size.x)
	var drop := CityMesh.accent_fit(box)
	height *= drop.x
	var was := k.kind
	k.kind = CityMesh.PLAIN
	k.add_tinted(_stamps[key], t * Transform3D(Basis.from_scale(Vector3(height, height, 1)), Vector3(0, drop.y * height, 0)), col)
	k.kind = was


## Fittings by name, the last letter is the colourway. They stand on their foot, front towards -Z.
static func _stamp(id: String) -> CityMesh:
	if _stamps.has(id):
		return _stamps[id]
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	var way := id.right(1).to_int()
	var coat: Color = [Color("6d958c"), Color("a9b4c2"), Color("b98a5a")][way]
	match id.left(-1):
		"meters":
			# Three dials on a board; pipes drop from them into the wall foot.
			k.trim_box(t, 0, 0.1, -0.03, 1.1, 0.78, 0.06, Color("7a5a45") if way == 2 else CityMesh.shade(coat, -0.25))
			for n in 3:
				var x := (n - 1) * 0.35
				var high := 0.4 + 0.05 * ((n + way) % 2)
				k.trim_box(t, x, 0.3, -0.13, 0.27, high, 0.16, Color("dfe6ee") if (n + way) % 3 else coat)
				CityProps._plate(k, t, x, 0.44, -0.215, 0.19, 0.17, Color("2f4a7c"))
				CityProps._plate(k, t, x + 0.02, 0.5, -0.22, 0.1, 0.035, Color("f4efe4"))
				CityProps._plate(k, t, x, 0.34, -0.215, 0.12, 0.04, Color("cf4a3a") if n == way else INK)
				k.trim_box(t, x, 0.0, -0.09, 0.045, 0.3, 0.045, Color("b9774f") if n == 1 else STEEL)
			k.trim_box(t, 0, 0.02, -0.09, 0.9, 0.05, 0.05, STEEL)
			k.trim_box(t, 0, 0.88, -0.09, 1.14, 0.05, 0.2, INK)
			k.trim_box(t, 0, 0.9, -0.03, 0.1, 0.1, 0.1, STEEL)
		"junction":
			k.kind = CityMesh.METAL
			k.trim_box(t, 0, 0.06, -0.1, 0.5, 0.6, 0.2, coat)
			k.kind = CityMesh.PAINT
			k.trim_box(t, 0, 0.66, -0.12, 0.56, 0.05, 0.26, CityMesh.shade(coat, -0.3))
			k.trim_box(t, 0.18, 0.3, -0.215, 0.035, 0.12, 0.03, INK)
			for n in 3:
				CityProps._plate(k, t, -0.06, 0.12 + n * 0.045, -0.207, 0.22, 0.018, CityMesh.shade(coat, -0.4))
			k.tri(Vector3(0.06, 0.34, -0.208), Vector3(-0.18, 0.34, -0.208), Vector3(-0.06, 0.55, -0.208), Color("ffc94a"))
			CityProps._plate(k, t, -0.06, 0.41, -0.214, 0.022, 0.08, INK)
			CityProps._plate(k, t, -0.06, 0.375, -0.214, 0.022, 0.02, INK)
			for x: float in [-0.14, 0.14]:
				k.trim_box(t, x, -0.12, -0.08, 0.05, 0.18, 0.05, INK)
		"gas":
			# Riser with its meter, a red wheel and the pipe going back into the house.
			var pipe: Color = [Color("d0a245"), Color("8f969a"), Color("b9774f")][way]
			k.trim_box(t, 0.2, 0, -0.1, 0.07, 1.25, 0.07, pipe)
			k.trim_box(t, -0.18, 0.85, -0.1, 0.07, 0.75, 0.07, pipe)
			k.trim_box(t, 0.01, 1.22, -0.1, 0.45, 0.07, 0.07, pipe)
			k.trim_box(t, -0.18, 1.55, -0.07, 0.13, 0.13, 0.14, INK)
			k.trim_box(t, -0.12, 0.45, -0.13, 0.36, 0.42, 0.22, Color("dfe6ee"))
			k.trim_box(t, -0.12, 0.62, -0.245, 0.2, 0.12, 0.012, INK)
			k.cylinder(t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0.2, 0.72, -0.13)), 0.1, 0.1, 0.03, 8, Color("cf4a3a"))
			for y: float in [0.25, 1.05]:
				k.trim_box(t, 0.2, y, -0.08, 0.14, 0.05, 0.12, INK)
		"lamp":
			k.trim_box(t, 0, 0.18, -0.03, 0.14, 0.3, 0.06, INK)
			k.strut(Vector3(0, 0.36, -0.05), Vector3(0, 0.5, -0.3), 0.045, 0.045, INK)
			k.strut(Vector3(0, 0.5, -0.3), Vector3(0, 0.4, -0.48), 0.045, 0.045, INK)
			k.cylinder(t.translated(Vector3(0, 0.22, -0.48)), 0.22, 0.05, 0.18, 8, [TEAL, Color("a8503c"), Color("d9b25a")][way])
			k.under(t.translated(Vector3(0, 0.22, -0.48)), 0.22, [TEAL, Color("a8503c"), Color("d9b25a")][way], 8)
			k.kind = CityMesh.NEON
			k.box(t, 0, 0.17, -0.48, 0.16, 0.07, 0.16, Color("ffe2a0"))
		"vent":
			k.trim_box(t, 0, 0, -0.04, 0.78, 0.48, 0.08, CityMesh.shade(STEEL, 0.1))
			CityProps._plate(k, t, 0, 0.05, -0.082, 0.68, 0.38, Color("34323c"))
			for n in 5:
				CityProps._plate(k, Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0, 0.07 + n * 0.075, -0.095)), 0, 0, 0, 0.68, 0.045, STEEL)
		"hood":
			# Extractor: a cowl turned down, with grease run out under it.
			k.trim_box(t, 0, 0.12, -0.06, 0.44, 0.4, 0.12, CityMesh.shade(STEEL, -0.15))
			k.cylinder(t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.33, -0.1)), 0.16, 0.16, 0.16, 8, STEEL)
			k.beam(Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0, 0.4, -0.3)), Vector3(0.4, 0.04, 0.34), CityMesh.shade(STEEL, 0.12))
			k.drip(Vector3(0.2, -0.75, -0.03), Vector3(-0.2, -0.75, -0.03), Vector3(-0.2, 0.12, -0.03), Vector3(0.2, 0.12, -0.03), 0.8)
		"plate":
			# Enamel plate of the ward: a mark over two lines, rust at the screws.
			var enamel: Color = [Color("2f5f86"), Color("f4efe4"), Color("2f7a63")][way]
			var mark := Color("a8503c") if way == 1 else Color("f4efe4")
			k.trim_box(t, 0, 0, -0.02, 0.56, 0.42, 0.04, enamel)
			CityArena._crest(k, Transform3D(Basis(), Vector3(0.14, 0.23, -0.048)), 0.08, way + 1, mark)
			for n in 3:
				CityProps._plate(k, t, -0.12, 0.27 - n * 0.08, -0.046, 0.2 - 0.04 * (n % 2), 0.032 if n == 0 else 0.018, mark)
			for x: float in [-0.24, 0.24]:
				CityProps._plate(k, t, x, 0.365, -0.046, 0.025, 0.025, Color("9a5a3a"))
				k.drip(Vector3(x + 0.05, -0.25, -0.03), Vector3(x - 0.05, -0.25, -0.03), Vector3(x - 0.05, 0.0, -0.03), Vector3(x + 0.05, 0.0, -0.03), 0.6)
		"board":
			# Notice board of the block under a small roof.
			k.trim_box(t, 0, 0.08, -0.03, 1.44, 0.84, 0.06, Color("7a5a45"))
			CityProps._plate(k, t, 0, 0.14, -0.064, 1.32, 0.72, [Color("4f6f5c"), Color("c0a070"), Color("55697c")][way])
			k.beam(Transform3D(Basis(Vector3.RIGHT, -0.4), Vector3(0, 0.97, -0.12)), Vector3(1.56, 0.05, 0.28), INK)
			for n in 3:
				k.add(notice(way * 2 + n * 2 + n / 2), Transform3D(Basis(Vector3.BACK, (n - 1) * 0.05), Vector3((n - 1) * 0.43, 0.22 + 0.06 * (n % 2), -0.075)))
		"door":
			# Service door: steel leaf with a grille, a step and its own light.
			var leaf: Color = [Color("4f7672"), Color("7d8894"), Color("8a5548")][way]
			k.trim_box(t, 0, 0, -0.18, 1.2, 0.13, 0.36, Color("b3afa9"))
			k.trim_box(t, 0, 0.13, -0.06, 1.16, 2.16, 0.12, CityMesh.shade(leaf, -0.35))
			k.kind = CityMesh.METAL
			k.trim_box(t, 0, 0.13, -0.1, 0.96, 2.05, 0.08, leaf)
			k.kind = CityMesh.PAINT
			for n in 4:
				CityProps._plate(k, t, 0, 0.36 + n * 0.07, -0.145, 0.56, 0.03, CityMesh.shade(leaf, -0.4))
			k.trim_box(t, 0.36, 1.08, -0.16, 0.05, 0.2, 0.06, Color("e3c274"))
			k.trim_box(t, -0.12, 1.5, -0.145, 0.34, 0.24, 0.012, PAPER)
			for n in 2:
				CityProps._plate(k, t, -0.12, 1.55 + n * 0.08, -0.158, 0.24, 0.035, Color("cf4a3a") if n else INK)
			k.beam(Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 2.52, -0.28)), Vector3(1.3, 0.05, 0.58), CityMesh.shade(leaf, -0.15))
			for x: float in [-0.55, 0.55]:
				k.strut(Vector3(x, 2.25, -0.04), Vector3(x, 2.46, -0.46), 0.035, 0.035, INK)
		"grate":
			# Cellar light in the plinth: a stone frame, the dark behind it and iron bars.
			var stone: Color = [Color("b9b6b1"), Color("a6a39f"), Color("c4bdb0")][way]
			var iron := Color("6b727c") if way == 0 else INK
			k.trim_box(t, 0, 0, -0.08, 0.9, 0.34, 0.04, stone)
			CityProps._plate(k, t, 0, 0.05, -0.102, 0.78, 0.24, Color("2a2730"))
			for n in 6:
				CityProps._plate(k, t, (n - 2.5) * 0.13, 0.05, -0.106, 0.03, 0.24, iron)
			CityProps._plate(k, t, 0, 0.16, -0.106, 0.78, 0.025, iron)
		"hatch":
			# Coal hatch: two iron leaves in a frame, strap hinges, ring pulls and a padlock.
			var iron: Color = [Color("4f5560"), Color("5a4a44"), Color("3f5a58")][way]
			k.trim_box(t, 0, 0, -0.075, 0.76, 0.42, 0.03, CityMesh.shade(iron, -0.3))
			for s: float in [-1.0, 1.0]:
				k.trim_box(t, s * 0.18, 0.03, -0.09, 0.33, 0.36, 0.02, iron)
				for y: float in [0.09, 0.3]:
					CityProps._plate(k, t, s * 0.24, y, -0.102, 0.2, 0.03, CityMesh.shade(iron, -0.4))
				CityProps._plate(k, t, s * 0.06, 0.18, -0.102, 0.04, 0.07, Color("d9b25a"))
			CityProps._plate(k, t, 0, 0.21, -0.105, 0.07, 0.08, STEEL)
		"tap":
			# Yard tap over a tiled splash back, its pipe up from the ground and the hose coiled on a hook.
			var tile: Color = [Color("dfe6ee"), Color("cfe3dc"), Color("f1e6cf")][way]
			var hose: Color = [Color("3f8a4c"), Color("c9a03a"), Color("3f7f96")][way]
			CityProps._plate(k, t, -0.1, 0.5, -0.012, 0.32, 0.42, tile)
			k.kind = CityMesh.PLAIN
			CityProps._plate(k, t, -0.1, 0.705, -0.015, 0.32, 0.012, CityMesh.shade(tile, -0.25))
			CityProps._plate(k, t, -0.1, 0.5, -0.015, 0.012, 0.42, CityMesh.shade(tile, -0.25))
			k.kind = CityMesh.PAINT
			k.trim_box(t, -0.1, 0.0, -0.085, 0.04, 0.78, 0.04, Color("b9774f"))
			k.trim_box(t, -0.1, 0.74, -0.08, 0.1, 0.05, 0.07, Color("d9b25a"))
			k.trim_box(t, -0.1, 0.66, -0.1, 0.035, 0.08, 0.03, Color("d9b25a"))
			CityProps._plate(k, t, -0.1, 0.8, -0.117, 0.12, 0.025, Color("cf4a3a"))
			k.trim_box(t, 0.14, 1.15, -0.055, 0.04, 0.04, 0.11, INK)
			CityProps._ring(k, Transform3D(Basis(), Vector3(0.14, 1.0, -0.06)), 0.17, 0.05, 0.0, 10, hose)
			CityProps._ring(k, Transform3D(Basis(), Vector3(0.14, 1.0, -0.064)), 0.11, 0.04, 0.0, 10, CityMesh.shade(hose, -0.18))
			k.trim_box(t, 0.26, 0.42, -0.05, 0.035, 0.5, 0.035, hose)
			k.trim_box(t, 0.26, 0.38, -0.05, 0.045, 0.05, 0.045, Color("d9b25a"))
		"bell":
			# Bell board beside a door: a brass plate with a name card and a push to every flat.
			var plate: Color = [Color("d9b25a"), STEEL, Color("3f3a45")][way]
			k.trim_box(t, 0, 0, -0.02, 0.24, 0.48, 0.04, plate)
			for n in 4:
				CityProps._plate(k, t, -0.03, 0.05 + n * 0.1, -0.044, 0.12, 0.06, PAPER)
				CityProps._plate(k, t, 0.075, 0.06 + n * 0.1, -0.044, 0.04, 0.04, Color("cf4a3a") if n == way else Color("2a2730"))
			CityProps._plate(k, t, 0, 0.44, -0.044, 0.16, 0.02, Color("2a2730"))
		"bills":
			# Bills pasted straight on the wall, one over the scraps of another.
			k.kind = CityMesh.PLAIN
			CityProps._plate(k, t, 0.12, 0.02, -0.012, 0.3, 0.2, CityMesh.shade(PAPER, -0.12))
			CityProps._plate(k, t, -0.3, 0.3, -0.012, 0.22, 0.26, CityMesh.shade(PAPER, -0.2))
			k.kind = CityMesh.PAINT
			for n in 2:
				k.add(notice(way * 2 + n * 3), Transform3D(Basis(Vector3.BACK, (n - 0.5) * 0.09), Vector3((n - 0.5) * 0.4, 0.06 + 0.07 * n, -0.016)))
		"cooler":
			# Outdoor unit on two brackets: ring and blades behind a grille, its line and the drip it leaves.
			var body: Color = [Color("dfe3e4"), Color("cfd3cf"), Color("e6dfcf")][way]
			for x: float in [-0.32, 0.32]:
				k.trim_box(t, x, 0.0, -0.24, 0.05, 0.05, 0.46, INK)
				k.strut(Vector3(x, 0.03, -0.44), Vector3(x, -0.2, -0.04), 0.035, 0.035, INK)
			k.trim_box(t, 0, 0.06, -0.26, 0.92, 0.66, 0.34, body)
			k.kind = CityMesh.PLAIN
			CityArena._disc(k, Transform3D(Basis(), Vector3(0.14, 0.39, -0.434)), 0.27, 10, Color("4b5563"))
			k.kind = CityMesh.PAINT
			for n in 3:
				CityProps._plate(k, Transform3D(Basis(Vector3.BACK, n * PI / 3 + way * 0.3), Vector3(0.14, 0.39, -0.44)), 0, -0.03, 0, 0.5, 0.06, Color("8b96a3"))
			for n in 4:
				CityProps._plate(k, t, 0.14, 0.2 + n * 0.12, -0.448, 0.56, 0.018, body)
			for n in 3:
				CityProps._plate(k, t, -0.32, 0.5 - n * 0.07, -0.434, 0.18, 0.03, CityMesh.shade(body, -0.3))
			k.trim_box(t, -0.42, 0.1, -0.065, 0.06, 0.9, 0.06, Color("f1ede2"))
			k.drip(Vector3(-0.1, -1.0, -0.03), Vector3(-0.45, -1.0, -0.03), Vector3(-0.45, 0.02, -0.03), Vector3(-0.1, 0.02, -0.03), 0.7)
			k.dim(Vector3(0.5, -0.35, -0.025), Vector3(-0.5, -0.35, -0.025), Vector3(-0.5, 0.08, -0.025), Vector3(0.5, 0.08, -0.025), 0.0, 0.7)
		"balcony":
			# Drying balcony with its own door; pots or a cloth over the rail.
			var iron: Color = [INK, Color("56704f"), Color("7a4f38")][way]
			k.glass(Vector3(0.36, 0.2, -0.05), Vector3(-0.36, 0.2, -0.05), Vector3(-0.36, 2.14, -0.05), Vector3(0.36, 2.14, -0.05))
			for x: float in [-0.42, 0.42]:
				k.trim_box(t, x, 0.14, -0.06, 0.12, 2.06, 0.12, Color("e9e2d2"))
			k.trim_box(t, 0, 2.16, -0.08, 1.02, 0.12, 0.16, Color("e9e2d2"))
			k.trim_box(t, 0, 0.95, -0.07, 0.74, 0.07, 0.06, Color("e9e2d2"))
			k.beam(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 2.4, -0.34)), Vector3(1.5, 0.07, 0.72), CityMesh.shade(iron, 0.1))
			for x: float in [-0.62, 0.62]:
				k.strut(Vector3(x, 2.0, -0.04), Vector3(x, 2.28, -0.58), 0.035, 0.035, iron)
			k.box(t, 0, 0, -0.46, 1.9, 0.12, 0.9, Color("b9b3a9"))
			for x: float in [-0.7, 0.7]:
				k.strut(Vector3(x, -0.4, -0.04), Vector3(x, 0.0, -0.72), 0.07, 0.07, iron)
			k.box(t, 0, 0.98, -0.88, 1.9, 0.06, 0.06, iron)
			for x: float in [-0.92, 0.92]:
				k.box(t, x, 0.98, -0.46, 0.05, 0.06, 0.86, iron)
				for z: float in [-0.88, -0.45]:
					k.box(t, x, 0.12, z, 0.05, 0.88, 0.05, iron)
			for n in 8:
				k.box(t, -0.72 + n * 0.206, 0.12, -0.88, 0.03, 0.86, 0.03, iron)
			if way == 1:
				k.box(t, 0.35, 0.42, -0.93, 0.8, 0.64, 0.03, Color("e9b9a0"))
				k.box(t, 0.35, 0.52, -0.95, 0.8, 0.07, 0.01, Color("fff6e2"))
			else:
				for x: float in [-0.6, 0.55]:
					k.cylinder(t.translated(Vector3(x, 0.12, -0.6)), 0.1, 0.15, 0.24, 6, Color("c9694a"))
					CityBuildings.greens(k, t.translated(Vector3(x, 0.34, -0.6)), 0.26, 7, way)
			k.dim(Vector3(1.0, -0.9, -0.025), Vector3(-1.0, -0.9, -0.025), Vector3(-1.0, 0.0, -0.025), Vector3(1.0, 0.0, -0.025), 0.0, 0.7)
		"flue":
			# Flue of a boiler: out of the wall, up in two lengths, a hat on top.
			var zinc := Color("a3a9ac")
			k.kind = CityMesh.METAL
			k.cylinder(t.translated(Vector3(0, 0.12, -0.2)), 0.09, 0.09, 1.16, 8, zinc, false)
			k.kind = CityMesh.PAINT
			k.cylinder(t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.16, 0)), 0.11, 0.11, 0.26, 8, CityMesh.shade(zinc, -0.15))
			k.trim_box(t, 0, 0.02, -0.02, 0.34, 0.3, 0.04, CityMesh.shade(zinc, -0.3))
			k.trim_box(t, 0, 0.78, -0.1, 0.24, 0.06, 0.2, INK)
			k.cylinder(t.translated(Vector3(0, 1.33, -0.2)), 0.18, 0.03, 0.12, 8, INK)
			k.under(t.translated(Vector3(0, 1.33, -0.2)), 0.18, INK, 8)
		"tie":
			# Iron plate that holds the floor beams, and the rust it weeps.
			CityArena._disc(k, Transform3D(Basis(), Vector3(0, 0.3, -0.05)), 0.21, 8, Color("5f5558"))
			CityArena._disc(k, Transform3D(Basis(), Vector3(0, 0.3, -0.055)), 0.13, 8, Color("77696a"))
			k.trim_box(t, 0, 0.245, -0.07, 0.11, 0.11, 0.08, Color("4a4044"))
			k.drip(Vector3(0.12, -0.6, -0.03), Vector3(-0.12, -0.6, -0.03), Vector3(-0.12, 0.25, -0.03), Vector3(0.12, 0.25, -0.03), 0.8)
		"panel":
			# Tall enamel sign of a trade, seen from the street: a mark over lines that nobody reads any more.
			var field: Color = [Color("2f6f78"), Color("b4553c"), Color("34508c")][way]
			k.trim_box(t, 0, 0, -0.07, 0.8, 1.96, 0.1, CityMesh.shade(field, -0.35))
			CityProps._plate(k, t, 0, 0.06, -0.126, 0.68, 1.84, field)
			CityArena._crest(k, Transform3D(Basis(), Vector3(0, 1.46, -0.134)), 0.2, way + 1, PAPER)
			CityProps._plate(k, t, 0, 1.06, -0.132, 0.52, 0.04, Color("ffc94a"))
			for n in 3:
				CityProps._plate(k, t, 0.18 - n * 0.18, 0.2, -0.132, 0.07, 0.74 - 0.14 * ((n + way) % 3), PAPER)
			for x: float in [-0.32, 0.32]:
				k.drip(Vector3(x + 0.06, -0.5, -0.03), Vector3(x - 0.06, -0.5, -0.03), Vector3(x - 0.06, 0.0, -0.03), Vector3(x + 0.06, 0.0, -0.03), 0.6)
		"flowers":
			k.trim_box(t, 0, -0.2, -0.42, 1.1, 0.22, 0.24, [Color("9a6243"), Color("5f7f86"), Color("b98a5a")][way])
			for x: float in [-0.27, 0.27]:
				CityBuildings.greens(k, t.translated(Vector3(x, 0.0, -0.42)), 0.26, 7, way)
				k.strut(Vector3(x * 1.4, -0.42, -0.04), Vector3(x * 1.4, -0.2, -0.36), 0.03, 0.03, INK)
		"washing":
			for x: float in [-0.56, 0.56]:
				k.strut(Vector3(x, -0.3, -0.04), Vector3(x, -0.2, -0.62), 0.03, 0.03, INK)
			k.box(t, 0, -0.22, -0.6, 1.3, 0.03, 0.03, Color("d8d2c4"))
			var x := -0.52
			for n in 3:
				var wide: float = [0.3, 0.42, 0.26][(n + way) % 3]
				k.box(t, x + wide / 2, -0.2 - [0.5, 0.62, 0.36][(n * 2 + way) % 3], -0.6, wide, [0.5, 0.62, 0.36][(n * 2 + way) % 3], 0.025, [Color("fdfaf0"), Color("8fc4c8"), Color("e8a08a"), Color("f0d489")][(n + way * 2) % 4])
				x += wide + 0.05
		"rail":
			for y: float in [0.02, 0.42]:
				k.box(t, 0, y, -0.44, 1.24, 0.035, 0.035, INK)
				for s: float in [-1.0, 1.0]:
					k.box(t, s * 0.62, y, -0.24, 0.035, 0.035, 0.42, INK)
			for n in 7:
				k.box(t, -0.6 + n * 0.2, 0.02, -0.44, 0.022, 0.42, 0.022, INK)
			k.box(t, 0, -0.01, -0.28, 1.2, 0.03, 0.34, CityMesh.shade(STEEL, -0.3))
			for n in 1 + way % 2:
				var x := 0.3 - n * 0.55
				k.cylinder(t.translated(Vector3(x, 0.02, -0.3)), 0.09, 0.13, 0.2, 6, [Color("c9694a"), Color("3f7f96"), Color("e8dcc4")][way])
				CityBuildings.greens(k, t.translated(Vector3(x, 0.2, -0.3)), 0.24, 7, way)
		"dish":
			k.trim_box(t, 0, 0.1, -0.03, 0.2, 0.2, 0.06, INK)
			k.strut(Vector3(0, 0.2, -0.05), Vector3(0, 0.36, -0.26), 0.04, 0.04, INK)
			k.cylinder(Transform3D(Basis(Vector3.UP, (way - 1) * 0.6) * Basis(Vector3.RIGHT, -PI / 2 + 0.45), Vector3(0, 0.4, -0.26)), 0.08, 0.34, 0.12, 10, Color("d6dadb"))
			k.strut(Vector3(0, 0.4, -0.3), Vector3((1 - way) * 0.12, 0.56, -0.62), 0.025, 0.025, INK)
	_stamps[id] = k
	return k
