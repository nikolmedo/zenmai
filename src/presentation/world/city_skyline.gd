class_name CitySkyline
extends RefCounted
## How high the town stands over every square of its ground, for whatever flies over it: houses and what is
## on their roofs, landmarks, the viaduct with a train on it, trees, lamps and poles. Read off what was drawn,
## on the side, while the game already runs; until then nothing is known and `ready` is false.

const CELL := 1.5
const AREA := Rect2(-126.0, -80.0, 252.0, 216.0) ## the town, the quay and the promontory
const TRAIN := 4.6 ## what a train stands over its track
const NOWHERE := 999.0 ## beyond the survey: nothing flies there
const LOW := 0.45 ## no higher than a kerb: flown over as if it were not there

var ready := false

var _high := PackedFloat32Array()
var _wide := 0
var _deep := 0


## `drawn` are the chunks of the town, `viaduct` the railway, `stands` every prop as x, z, reach and top.
func survey(layout: CityLayout, drawn: Array, viaduct: CityMesh, stands: PackedFloat32Array) -> void:
	_wide = ceili(AREA.size.x / CELL)
	_deep = ceili(AREA.size.y / CELL)
	_high.resize(_wide * _deep)
	_high.fill(0.0)
	for k: CityMesh in drawn:
		_read(k.verts, 0.0, 0)
	# A track is two thin rails over a wide deck, and what runs on it is taller than either.
	_read(viaduct.verts, TRAIN, 1)
	for i in range(0, stands.size(), 4):
		_cover(Vector2(stands[i], stands[i + 1]), stands[i + 2], stands[i + 3])
	# A flat roof has its corners and nothing between them: the whole plot stands as high as its highest part,
	# and so does the step of ground before it, where signs, awnings and balconies hang.
	for lot in layout.lots:
		var c := lot.center()
		var half := Vector2(lot.width * 0.5 + 1.2, lot.depth * 0.5 + 1.2)
		var across := lot.facing.orthogonal()
		var reach := half.length()
		var cells := PackedInt32Array()
		var top := 0.0
		for z in range(_row(c.y - reach), _row(c.y + reach) + 1):
			for x in range(_column(c.x - reach), _column(c.x + reach) + 1):
				var to := _middle(x, z) - c
				if absf(to.dot(across)) < half.x and absf(to.dot(lot.facing)) < half.y:
					cells.append(z * _wide + x)
					top = maxf(top, _high[z * _wide + x])
		for i in cells:
			_high[i] = top
	# The bowl of the stadium is open ground between its stands.
	var bowl := Vector2(CityLayout.STADIUM.x, CityLayout.STADIUM.z)
	var rim := 0.0
	var inside := PackedInt32Array()
	for z in range(_row(bowl.y - CityLayout.STADIUM_R - 2.0), _row(bowl.y + CityLayout.STADIUM_R + 2.0) + 1):
		for x in range(_column(bowl.x - CityLayout.STADIUM_R - 2.0), _column(bowl.x + CityLayout.STADIUM_R + 2.0) + 1):
			if _middle(x, z).distance_to(bowl) < CityLayout.STADIUM_R + 2.0:
				inside.append(z * _wide + x)
				rim = maxf(rim, _high[z * _wide + x])
	for i in inside:
		_high[i] = rim
	for mast in CityLayout.CABLE:
		_cover(Vector2(mast.x, mast.z), 2.5, mast.y + 2.0)
	ready = true


## Top of what stands on the square of ground under `p`; `NOWHERE` beyond the survey or before it is done.
func top(p: Vector2) -> float:
	if not ready or not AREA.has_point(p):
		return NOWHERE
	return _high[_row(p.y) * _wide + _column(p.x)]


## The highest top within `reach` of `p`.
func top_near(p: Vector2, reach: float) -> float:
	if not ready or not AREA.grow(-reach).has_point(p):
		return NOWHERE
	var most := 0.0
	for z in range(_row(p.y - reach), _row(p.y + reach) + 1):
		for x in range(_column(p.x - reach), _column(p.x + reach) + 1):
			most = maxf(most, _high[z * _wide + x])
	return most


## Reads triangles, three points each. A long beam or a flat roof has its points at its ends only, so what
## lies between them is walked too: along every edge, and across a slab.
func _read(verts: PackedVector3Array, over: float, spread: int) -> void:
	var x0 := AREA.position.x
	var z0 := AREA.position.y
	var x1 := AREA.end.x
	var z1 := AREA.end.y
	var per := 1.0 / CELL
	for t in range(0, verts.size() - 2, 3):
		var a := verts[t]
		var b := verts[t + 1]
		var c := verts[t + 2]
		var top := maxf(a.y, maxf(b.y, c.y)) + over
		# The ground and what lies flat on it is flown over anyway.
		if top <= LOW:
			continue
		if (a.x < x0 and b.x < x0 and c.x < x0) or (a.x > x1 and b.x > x1 and c.x > x1) or (a.z < z0 and b.z < z0 and c.z < z0) or (a.z > z1 and b.z > z1 and c.z > z1):
			continue
		var ax := floori((a.x - x0) * per)
		var az := floori((a.z - z0) * per)
		if ax == floori((b.x - x0) * per) and ax == floori((c.x - x0) * per) and az == floori((b.z - z0) * per) and az == floori((c.z - z0) * per):
			_mark(ax, az, top, spread)
			continue
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var ac := Vector2(c.x - a.x, c.z - a.z)
		_edge(a, b, ab.length(), over, spread)
		_edge(a, c, ac.length(), over, spread)
		_edge(b, c, (ac - ab).length(), over, spread)
		if absf(ab.cross(ac)) > 2.0:
			var n := ceili(maxf(ab.length(), ac.length()) * per * 2.0)
			for i in range(1, n):
				for j in range(1, n - i):
					var p := a + (b - a) * (float(i) / n) + (c - a) * (float(j) / n)
					_mark(floori((p.x - x0) * per), floori((p.z - z0) * per), p.y + over, spread)


func _edge(p: Vector3, q: Vector3, length: float, over: float, spread: int) -> void:
	var n := maxi(ceili(length / CELL * 2.0), 1)
	for i in n + 1:
		var s := p.lerp(q, float(i) / n)
		_mark(floori((s.x - AREA.position.x) / CELL), floori((s.z - AREA.position.y) / CELL), s.y + over, spread)


func _mark(x: int, z: int, y: float, spread: int) -> void:
	if x < spread or z < spread or x >= _wide - spread or z >= _deep - spread:
		return
	if spread == 0:
		if y > _high[z * _wide + x]:
			_high[z * _wide + x] = y
		return
	for dz in range(-spread, spread + 1):
		for dx in range(-spread, spread + 1):
			var i := (z + dz) * _wide + x + dx
			if y > _high[i]:
				_high[i] = y


## Whatever stands within `reach` of `centre` is `height` tall: every square that round reaches into.
func _cover(centre: Vector2, reach: float, height: float) -> void:
	for z in range(_row(centre.y - reach), _row(centre.y + reach) + 1):
		for x in range(_column(centre.x - reach), _column(centre.x + reach) + 1):
			var corner := AREA.position + Vector2(x, z) * CELL
			if centre.distance_to(centre.clamp(corner, corner + Vector2(CELL, CELL))) > reach:
				continue
			var i := z * _wide + x
			if height > _high[i]:
				_high[i] = height


func _column(x: float) -> int:
	return clampi(int((x - AREA.position.x) / CELL), 0, _wide - 1)


func _row(z: float) -> int:
	return clampi(int((z - AREA.position.y) / CELL), 0, _deep - 1)


func _middle(x: int, z: int) -> Vector2:
	return AREA.position + Vector2(x + 0.5, z + 0.5) * CELL
