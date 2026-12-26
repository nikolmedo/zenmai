class_name CityStairs
extends RefCounted
## The outdoor stairs people climb, step by step: where each nose is and how high its tread lies, taken from the same
## measures the steps are drawn with. What carries the bodies is a ramp (see CityCollision); this is what the feet ask.

const MARGIN := 1.3 ## metres before the first nose and past the last one where feet already mind the steps
const HEEL := 0.1 ## a foothold keeps this far from the nose behind it
const EDGE := 0.06 ## and a shoe that lies along the nose


## One stair, bottom to top, rests included.
class Flight:
	var foot: Vector3 ## middle of the first nose, on the floor
	var way: Vector3 ## level, uphill
	var half := 1.0 ## half its width
	var noses: PackedFloat32Array ## how far along `way` each step starts
	var tops: PackedFloat32Array ## height of each tread over the foot
	var deep := 0.4 ## depth of an ordinary tread
	var rise := 0.2 ## height of an ordinary step
	var end := 0.0 ## where the floor above is no longer the stair's business
	## The even slope a body follows: through the middle of every tread, level on the rests.
	var line: PackedVector2Array

	func _init(at: Vector3, uphill: Vector3, width: float, starts: PackedFloat32Array, heights: PackedFloat32Array) -> void:
		foot = at
		way = uphill
		half = width / 2
		noses = starts
		tops = heights
		deep = noses[1] - noses[0]
		rise = tops[1] - tops[0]
		end = noses[-1] + MARGIN
		line.append(Vector2(noses[0] - deep / 2, 0.0))
		for i in noses.size():
			var next := noses[i + 1] if i + 1 < noses.size() else end
			if next - noses[i] > deep * 1.6:
				line.append(Vector2(noses[i] + deep / 2, tops[i]))
				line.append(Vector2(next - (deep / 2 if i + 1 < noses.size() else 0.0), tops[i]))
			else:
				line.append(Vector2((noses[i] + next) / 2, tops[i]))

	func along(p: Vector3) -> float:
		return (p.x - foot.x) * way.x + (p.z - foot.z) * way.z

	## How far from the middle, to the right of who goes up.
	func across(p: Vector3) -> float:
		return (p.z - foot.z) * way.x - (p.x - foot.x) * way.z

	func has(p: Vector3) -> bool:
		var s := along(p)
		return s > noses[0] - MARGIN and s < end and absf(across(p)) < half \
				and absf(p.y - foot.y - _on_line(s)) < 1.2

	func _step(s: float) -> int:
		return noses.bsearch(s, false) - 1

	## Room left before a shoe that was put down at `from` and is now at `p` comes to either edge of that tread.
	func room(from: Vector3, p: Vector3, shoe: Vector2) -> float:
		var i := _step(along(from))
		var s := along(p)
		return minf(s - shoe.y - (noses[i] if i >= 0 else -INF), (noses[i + 1] if i + 1 < noses.size() else INF) - s - shoe.x)

	## Height of the tread under a point.
	func tread(p: Vector3) -> float:
		var i := _step(along(p))
		return foot.y + (tops[i] if i >= 0 else 0.0)

	## Height of the even slope there.
	func slope(p: Vector3) -> float:
		return foot.y + _on_line(along(p))

	## How steep the way in front is, from 0 on the level to 1 on 45 degrees.
	func steep(p: Vector3) -> float:
		var s := along(p)
		return (_on_line(s + 0.3) - _on_line(s - 0.3)) / 0.6

	func _on_line(s: float) -> float:
		var last := line.size() - 1
		if s <= line[0].x or s >= line[last].x:
			return line[0].y if s <= line[0].x else line[last].y
		var i := clampi(_step(s), 0, last - 1)
		while line[i + 1].x < s:
			i += 1
		while line[i].x > s:
			i -= 1
		return remap(s, line[i].x, line[i + 1].x, line[i].y, line[i + 1].y)

	## The nearest place to put a foot down: the middle of a tread, or anywhere on a rest or on the floor that is clear
	## of the edges. `clear` is the room the shoe needs before the riser: where a tread is too short for it, the other
	## end is what stands over the edge. The less `square` to the steps somebody walks, the less a foot is drawn to the
	## middle: anywhere clear on the tread will do.
	func foothold(p: Vector3, clear: float, square := 1.0, heel := HEEL) -> Vector3:
		var s := along(p)
		var i := _step(s)
		var at := _tread_spot(i, s, clear, square, heel)
		# Near a riser at an angle, stepping onto the next tread can be closer than pulling back across the path.
		if square < 0.9 and i + 1 < noses.size() and s > noses[i + 1] - clear:
			var next := _tread_spot(i + 1, s, clear, square, heel)
			if absf(next - s) < absf(at - s):
				i += 1
				at = next
		var spot := p + way * (at - s)
		spot.y = foot.y + (tops[i] if i >= 0 else 0.0)
		return spot

	func _tread_spot(i: int, s: float, clear: float, square: float, heel: float) -> float:
		var from := noses[i] if i >= 0 else -INF
		var to := noses[i + 1] if i + 1 < noses.size() else INF
		var at := s
		if to - from < deep * 1.6:
			at = lerpf(clampf(s, from + heel, maxf(to - clear, from + heel)), (from + to) / 2, square)
		else:
			at = clampf(s, from + heel, to - clear)
		return minf(at, to - clear)

	## Where somebody over `p` stands with both feet on one tread, the nearest with room, clear of its edges: the point
	## between the feet, and in `w` how much of their stance fits on it. `spread` is how far each foot is from that point along `way`.
	func stand(p: Vector3, clear: float, spread: float, heel := HEEL) -> Vector4:
		var s := along(p)
		var here := _step(s)
		var best := Vector4.ZERO
		var least := INF
		for i: int in [here, here + 1, here - 1]:
			if i < -1 or i >= noses.size():
				continue
			var from := (noses[i] if i >= 0 else -INF) + heel
			var to := (noses[i + 1] if i + 1 < noses.size() else INF) - clear
			var fits := clampf((to - from) / 2 / maxf(spread, 0.001), 0.0, 1.0)
			var at := minf((from + to) / 2, to) if fits < 1.0 else clampf(s, from + spread, to - spread)
			var far := absf(at - s) + (0.0 if i == here else 0.06)
			if far < least:
				least = far
				var spot := p + way * (at - s)
				best = Vector4(spot.x, foot.y + (tops[i] if i >= 0 else 0.0), spot.z, fits)
		return best


static var _flights: Array[Flight] = []


static func flights() -> Array[Flight]:
	if _flights.is_empty():
		_flights = [_shrine(), _lighthouse(), _station()]
	return _flights


## The stair somebody at `p` is on or about to step on, or null.
static func at(p: Vector3) -> Flight:
	for flight in flights():
		if flight.has(p):
			return flight
	return null


static func _shrine() -> Flight:
	var noses := PackedFloat32Array()
	var tops := PackedFloat32Array()
	var deep := (CityLayout.STAIR_Z0 - CityLayout.STAIR_Z1) / CityLandmarks.SHRINE_STEPS
	for i in CityLandmarks.SHRINE_STEPS:
		noses.append(deep * i - 0.02)
		tops.append(CityLayout.PLATEAU_Y * (i + 1) / CityLandmarks.SHRINE_STEPS)
	return Flight.new(Vector3(CityLayout.STAIR_X, 0, CityLayout.STAIR_Z0), Vector3.FORWARD, 6.0, noses, tops)


static func _lighthouse() -> Flight:
	var fronts := CityLandmarks.LIGHTHOUSE_STEPS
	var noses := PackedFloat32Array()
	var tops := PackedFloat32Array()
	for i in 5:
		noses.append(fronts[5 - i] - fronts[5] - 0.037) # from the lip of the step, which stands out over the riser
		tops.append(CityLandmarks.LIGHTHOUSE_RISE * (i + 1) + 0.005)
	return Flight.new(CityLayout.LIGHTHOUSE + Vector3(0, 0, fronts[5]), Vector3.BACK, 5.0, noses, tops)


static func _station() -> Flight:
	var run := (CityLandmarks.STAIR_TOP - CityLandmarks.STAIR_FOOT - CityLandmarks.STAIR_REST) / 2
	var noses := PackedFloat32Array()
	var tops := PackedFloat32Array()
	for flight in 2:
		for i in 16:
			noses.append(flight * (run + CityLandmarks.STAIR_REST) + run * i / 16)
			tops.append(CityLandmarks.DECK_Y / 2 * (flight + (i + 1) / 16.0))
	var foot: Vector3 = CityLayout.CABLE[0] * Vector3(1, 0, 1) + Vector3(CityLandmarks.STAIR_IN + CityLandmarks.STAIR_W / 2, 0, CityLandmarks.STAIR_FOOT)
	return Flight.new(foot, Vector3.BACK, CityLandmarks.STAIR_W, noses, tops)
