class_name CityStairs
extends RefCounted
## The outdoor stairs people climb, step by step: where each nose is and how high its tread lies, taken from the same
## measures the steps are drawn with. What carries the bodies is a ramp (see CityCollision); this is what the feet ask.

const MARGIN := 1.3 ## metres before the first nose and past the last one where feet already mind the steps
const HEEL := 0.1 ## a foothold keeps this far from the nose behind it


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

	func has(p: Vector3) -> bool:
		var s := along(p)
		return s > noses[0] - MARGIN and s < end and absf((p.x - foot.x) * way.z - (p.z - foot.z) * way.x) < half + 0.35 \
				and absf(p.y - foot.y - _on_line(s)) < 1.2

	func _step(s: float) -> int:
		return noses.bsearch(s, false) - 1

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
	## of the edges. Somebody `standing` over a point keeps both feet on the tread below it, wherever they are clear on
	## it. `clear` is the room the shoe needs before the riser: where a tread is too short for it, the other end is what
	## stands over the edge.
	func foothold(p: Vector3, clear: float, standing := Vector3.INF) -> Vector3:
		var s := along(p)
		var still := standing != Vector3.INF
		var i := _step(along(standing) if still else s)
		var from := noses[i] if i >= 0 else -INF
		var to := noses[i + 1] if i + 1 < noses.size() else INF
		var at := (from + to) / 2 if to - from < (deep * 1.6 if not still else HEEL + clear) else clampf(s, from + HEEL, to - clear)
		at = minf(at, to - clear)
		var spot := p + way * (at - s)
		spot.y = foot.y + (tops[i] if i >= 0 else 0.0)
		return spot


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
