class_name CityGround
extends RefCounted
## Streets, paving, canal banks, quay, terrain and water surfaces.

const ASPHALT := Color("7f8083")
const PAVE := Color("bdb3a6")
const GRASS := Color("7fa866")
const STONE := Color("aaa69f")

var _layout: CityLayout
var _tiles := {}


func _init(layout: CityLayout) -> void:
	_layout = layout
	for v in 4:
		_tiles["pave%d" % v] = _paving(v, PAVE, 0.02)
		_tiles["lane%d" % v] = _paving(v + 10, Color("b3a090"), 0.02)
		_tiles["quay%d" % v] = _flat(Color("b5b0a8"), CityMesh.SLAB)
		_tiles["plaza%d" % v] = _paving(v + 20, Color("c3b7a7"), 0.02)
		_tiles["arcade%d" % v] = _checker(v)
		_tiles["yard%d" % v] = _flat(Color("a9a297"), CityMesh.SLAB)
		_tiles["road%d" % v] = _flat(CityMesh.shade(ASPHALT, (v - 1.5) * 0.008), CityMesh.ASPHALT)
		_tiles["grass%d" % v] = _flat(CityMesh.shade(GRASS, (v - 1.5) * 0.03), CityMesh.GRASS)


static func surface(p: Vector2, layout: CityLayout) -> String:
	if p.y > CityLayout.QUAY_Z or p.y < CityLayout.CANAL_START - 6.0:
		return ""
	if absf(CityLayout.canal_distance(p)) < 8.5 and p.y > CityLayout.CANAL_START:
		return ""
	if CityLayout.in_road(p):
		return "road"
	if CityLayout.QUAY.has_point(p):
		return "quay"
	if CityLayout.PLAZA.has_point(p) or CityLayout.FORECOURT.has_point(p):
		return "plaza"
	for a in CityLayout.ARCADES:
		if a.has_point(p):
			return "arcade"
	if CityLayout.LANE.has_point(p) or Rect2(-16, 26, 32, 8).has_point(p):
		return "lane"
	if CityLayout.PARK.has_point(p):
		var q := p - CityLayout.PARK.get_center()
		return "lane" if absf(q.x) < 2.0 or absf(q.y) < 2.0 or absf(q.length() - 9.0) < 1.6 else "grass"
	if CityLayout.in_road(p, 4.0) or absf(p.x - CityLayout.STAIR_X) < 7.0 and p.y < -70.0 or CityLayout.STATION.grow(3).has_point(p):
		return "pave"
	if p.distance_to(Vector2(CityLayout.STADIUM.x, CityLayout.STADIUM.z)) < 34.0 or layout.in_lot(p, 0.6):
		return "pave"
	if absf(CityLayout.canal_distance(p)) < 13.5 and p.y > CityLayout.CANAL_START:
		return "pave"
	# Back lots are paved; a few pocket gardens stay green.
	return "grass" if absi(hash(Vector2i((p / 9.0).floor()))) % 8 == 0 or absf(p.x) > 119.0 else "yard"


func build(city: CityBuilder) -> void:
	var half := int(CityLayout.HALF_CELLS)
	var raised := {}
	var kinds := {}
	for ix in range(-half, half):
		for iz in range(-half, half):
			var p := Vector2(ix + 0.5, iz + 0.5) * CityLayout.CELL
			var kind := surface(p, _layout)
			if kind == "":
				continue
			kinds[Vector2i(ix, iz)] = kind
			var y := 0.0 if kind == "road" else 0.05
			var v := absi(hash(Vector2i(ix, iz))) % 4
			var ground := city.at(p.x, p.y)
			ground.add(_tiles[kind + str(v)], Transform3D(Basis(), Vector3(p.x, y, p.y)))
			if kind == "road":
				_lane(ground, p)
	# Kerbs wherever a road cell touches anything else.
	for c: Vector2i in kinds:
		if kinds[c] == "road":
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if kinds.get(c + d, "road") != "road":
					var p := (Vector2(c) + Vector2(0.5, 0.5) + Vector2(d) * 0.5) * CityLayout.CELL
					var k := city.at(p.x, p.y)
					k.kind = CityMesh.STONE
					k.box(Transform3D.IDENTITY, p.x, -0.05, p.y, 0.24 if d.x != 0 else 2.0, 0.15, 0.24 if d.y != 0 else 2.0,
						Color("cdc7ba") if (c.x + c.y) % 2 else Color("c2bcb0"))
	_skin(city, CityMesh.PLAIN)
	_markings(city)
	_skin(city, CityMesh.PAINT)
	_canal(city)
	_quay(city)


## Writes where the last tile lies in its lane, for wheel tracks and repairs (see ASPHALT in city.gdshader).
static func _lane(k: CityMesh, p: Vector2) -> void:
	var road := Rect2()
	for r in CityLayout.ROADS:
		if r.has_point(p):
			if road.size != Vector2.ZERO:
				return
			road = r
	var across := road.size.x < road.size.y
	var n := k.sizes.size() - 4
	for i in 4:
		var q: Vector2 = p + [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)][i] - road.get_center()
		k.sizes[n + i] = Vector2(200.0 + (q.x if across else q.y), 400.0 + (q.y if across else q.x))


func _skin(city: CityBuilder, kind: int) -> void:
	for k: CityMesh in city._chunks.values():
		k.kind = kind


func _markings(city: CityBuilder) -> void:
	var white := Color("f7f5ee")
	for r in CityLayout.ROADS:
		var horizontal := r.size.x > r.size.y
		var length := r.size.x if horizontal else r.size.y
		var c := r.get_center()
		var at := 3.0
		while at < length - 3.0:
			var p := Vector2(r.position.x + at, c.y) if horizontal else Vector2(c.x, r.position.y + at)
			at += 4.0
			if not _crossing(p, r) and absf(CityLayout.canal_distance(p)) > 11.5:
				var half := (r.size.y if horizontal else r.size.x) / 2 - 0.45
				for s: float in [-half, half]:
					var e := p + (Vector2(0, s) if horizontal else Vector2(s, 0))
					_paint(city, e, Vector2(4.0, 0.12) if horizontal else Vector2(0.12, 4.0), white)
				if int(at / 4.0) % 6 == 0:
					var hole := p + (Vector2(0, 1.7) if horizontal else Vector2(1.7, 0))
					city.at(hole.x, hole.y).cylinder(Transform3D(Basis(), Vector3(hole.x, 0.0, hole.y)), 0.42, 0.42, 0.012, 14, Color("5e5a57"))
					_paint(city, hole, Vector2(0.5, 0.06), Color("8b8580"), 0.016)
			if _crossing(p, r) or absf(CityLayout.canal_distance(p)) < 11.5:
				continue
			city.at(p.x, p.y).box(Transform3D.IDENTITY, p.x, 0.0, p.y, 1.8 if horizontal else 0.14, 0.012, 0.14 if horizontal else 1.8, white)
	for c in CityLayout.crossings():
		var axis: Vector2 = c.axis
		var across := axis.orthogonal()
		for i in 7:
			var q: Vector2 = c.at + across * (i - 3) * 1.07
			var size: Vector2 = axis * c.width + across.abs() * 0.55
			city.at(q.x, q.y).box(Transform3D.IDENTITY, q.x, 0.0, q.y, size.x, 0.014, size.y, white)
		# Traffic keeps left: each stop line covers the lane that arrives at the crossing.
		for s: float in c.from:
			var ahead := axis * -s
			var stop: Vector2 = c.at + axis * s * (c.width / 2 + 1.1) + Vector2(ahead.y, -ahead.x) * 1.9
			_paint(city, stop, axis * 0.4 + across.abs() * 3.2, white, 0.013)
		for s: float in [-1.0, 1.0]:
			# At corners the strip starts past the one of the other street.
			var shift: Vector2 = axis * c.from[0] * 0.4 if c.from.size() == 1 else Vector2.ZERO
			_tactile(city, c.at + across * s * 4.72 + shift, axis, c.width - (0.8 if c.from.size() == 1 else 0.0))


## Raised yellow paving where the pavement meets a crossing.
func _tactile(city: CityBuilder, p: Vector2, axis: Vector2, width: float) -> void:
	if CityLayout.in_road(p) or absf(CityLayout.canal_distance(p)) < 11.0:
		return
	var k := city.at(p.x, p.y)
	var t := Transform3D(Basis(Vector3.UP, 0.0 if axis.x > 0.5 else PI / 2), _v(p, 0.05))
	var n := roundi(width / 0.4)
	for i in n:
		var x := (i - (n - 1) * 0.5) * 0.4
		k.box(t, x, 0, 0, 0.385, 0.022, 0.62, Color("e0b03e") if i % 2 else Color("d6a536"))
		for r in 3:
			k.box(t, x, 0.02, (r - 1) * 0.2, 0.3, 0.014, 0.07, Color("f3cb62"))


func _paint(city: CityBuilder, p: Vector2, size: Vector2, col: Color, y := 0.012) -> void:
	var a := size * 0.5
	city.at(p.x, p.y).quad(Vector3(p.x - a.x, y, p.y + a.y), Vector3(p.x + a.x, y, p.y + a.y), Vector3(p.x + a.x, y, p.y - a.y), Vector3(p.x - a.x, y, p.y - a.y), col)


func _crossing(p: Vector2, own: Rect2) -> bool:
	if own == CityLayout.ROADS[1] and absf(p.x - CityLayout.GATE_X) < 3.0:
		return true
	for r in CityLayout.ROADS:
		if r != own and r.grow(3.5).has_point(p):
			return true
	return false


func _canal(city: CityBuilder) -> void:
	var rows: Array[Color] = [Color("aba7a1"), Color("bab6b2"), Color("c8c5c2")]
	var z := CityLayout.CANAL_START
	var i := 0
	while z < CityLayout.QUAY_Z:
		var z1 := minf(z + 2.0, CityLayout.QUAY_Z)
		var k := city.at(CityLayout.canal_x(z), z)
		for s: float in [-1.0, 1.0]:
			# Bank wall in three courses.
			k.kind = CityMesh.STONE
			for r in 3:
				var y0 := -2.4 + r * 0.8
				var a := _v(CityLayout.canal_offset(z, s * 6.0), y0)
				var b := _v(CityLayout.canal_offset(z1, s * 6.0), y0)
				var up := Vector3(0, 0.8, 0)
				var c := CityMesh.shade(rows[r], 0.06 if (i + r) % 2 else -0.06)
				if s > 0:
					k.quad(a, b, b + up, a + up, c)
				else:
					k.quad(b, a, a + up, b + up, c)
			# Promenade paving follows the curve.
			k.kind = CityMesh.PAVE
			for r in 5:
				var o0 := s * (6.0 + r * 1.04)
				var o1 := s * (6.0 + (r + 1) * 1.04)
				for h in 2:
					var za := lerpf(z, z1, h * 0.5)
					var zb := lerpf(z, z1, (h + 1) * 0.5)
					var c := CityMesh.shade(Color("bcb2a5") if r != 2 else Color("a88a7c"), 0.05 if (i * 2 + h + r) % 2 else -0.05)
					if r == 0:
						c = Color("d4d3d1")
					var q: Array[Vector3] = [_v(CityLayout.canal_offset(za, o0), 0.07), _v(CityLayout.canal_offset(za, o1), 0.07), _v(CityLayout.canal_offset(zb, o1), 0.07), _v(CityLayout.canal_offset(zb, o0), 0.07)]
					if s > 0:
						k.quad(q[3], q[2], q[1], q[0], c)
					else:
						k.quad(q[0], q[1], q[2], q[3], c)
			if not _bridge_gap(CityLayout.canal_offset(z + 1.0, s * 6.2), 0.6):
				var a := _v(CityLayout.canal_offset(z, s * 6.2), 0.0)
				var b := _v(CityLayout.canal_offset(z1, s * 6.2), 0.0)
				k.kind = CityMesh.STONE
				k.strut(a + Vector3(0, 0.14, 0), b + Vector3(0, 0.14, 0), 0.5, 0.3, Color("c6c0b4") if i % 2 else Color("cec8bc"))
				k.kind = CityMesh.PAINT
				k.box(Transform3D(Basis(), a), 0, 0.2, 0, 0.12, 0.85, 0.12, Color("3b4448"))
				k.bead(a + Vector3(0, 1.1, 0), 0.1, Color("d9a854"))
				for y: float in [0.6, 0.98]:
					k.strut(a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.06, 0.06, Color("3b4448"))
		# Water strips: red channel fades from bank to middle.
		var w := city.water
		var steps: Array[float] = [-6.0, -4.4, 0.0, 4.4, 6.0]
		var foam: Array[float] = [1.0, 0.0, 0.0, 0.0, 1.0]
		for r in 4:
			var p: Array[Vector3] = [_v(CityLayout.canal_offset(z1, steps[r]), CityLayout.WATER_Y), _v(CityLayout.canal_offset(z1, steps[r + 1]), CityLayout.WATER_Y),
				_v(CityLayout.canal_offset(z, steps[r + 1]), CityLayout.WATER_Y), _v(CityLayout.canal_offset(z, steps[r]), CityLayout.WATER_Y)]
			w.foam_quad(p, [foam[r], foam[r + 1], foam[r + 1], foam[r]], 1.0)
		z = z1
		i += 1
	# Spring gate where the canal leaves the hill.
	var head := Transform3D(Basis(Vector3.UP, PI), Vector3(CityLayout.canal_x(-78), 0, -78.0))
	var k := city.at(head.origin.x, -76)
	k.box(head, 0, -2.4, 0.4, 17, 5.6, 0.8, Color("bab6b2"))
	k.box(head, 0, 3.0, 0.2, 18, 0.5, 1.6, Color("d2d0ce"))
	for x: float in [-3.4, 0.0, 3.4]:
		k.box(head, x, -2.0, -0.05, 2.6, 3.6, 0.2, Color("3d333f"))
		k.quad2(head * Vector3(x + 1.0, -1.5, -0.3), head * Vector3(x - 1.0, -1.5, -0.3), head * Vector3(x - 1.0, 1.0, -0.2), head * Vector3(x + 1.0, 1.0, -0.2), Color("e9fbf8"), Color("7fd6dc"))
	k.gear(head.translated_local(Vector3(0, 3.6, -0.5)), 1.5, 10, 0.4, Color("d9a854"), Color("fdf3dc"), 0.0, PI)


func _bridge_gap(p: Vector2, grow := 0.0) -> bool:
	for b in _layout.bridges:
		if absf(p.y - b.z) < b.width * 0.5 + grow and absf(CityLayout.canal_distance(p)) < 9.0:
			return true
	return false


func _quay(city: CityBuilder) -> void:
	var edge: Array[PackedVector2Array] = []
	var mouth := CityLayout.canal_x(CityLayout.QUAY_Z)
	edge.append(PackedVector2Array([Vector2(-130, 92), Vector2(mouth - 5.6, 92)]))
	edge.append(PackedVector2Array([Vector2(mouth + 5.6, 92), Vector2(84, 92), Vector2(84, 128), Vector2(118, 128), Vector2(118, 92), Vector2(130, 92)]))
	for line in edge:
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			var steps := int(a.distance_to(b) / 2.0)
			var out := (b - a).normalized().orthogonal() * -1.0
			for s in steps:
				var p := a.lerp(b, float(s) / steps)
				var q := a.lerp(b, float(s + 1) / steps)
				var k := city.at(p.x, p.y)
				k.kind = CityMesh.STONE
				for r in 3:
					var c := CityMesh.shade([Color("9e9994"), Color("b2aeaa"), Color("c4c1be")][r], 0.05 if (s + r) % 2 else -0.05)
					k.quad(_v(p, -2.4 + r * 0.8), _v(q, -2.4 + r * 0.8), _v(q, -1.6 + r * 0.8), _v(p, -1.6 + r * 0.8), c)
				k.strut(_v(p, 0.15), _v(q, 0.15), 0.7, 0.3, Color("dad9d8") if s % 2 else Color("f2b33d").lerp(Color.WHITE, 0.3))
				city.water.foam_quad([_v(p, -1.46), _v(p + out * 2.6, -1.46), _v(q + out * 2.6, -1.46), _v(q, -1.46)], [1, 0, 0, 1])
	# Promontory lawn with a path to the lighthouse door.
	var r := CityLayout.PROMONTORY
	for ix in int(r.size.x / 2):
		for iz in int(r.size.y / 2):
			var p := r.position + Vector2(ix * 2 + 1, iz * 2 + 1)
			var path := absf(p.x - CityLayout.LIGHTHOUSE.x) < 3.0 and p.y < 104
			city.at(p.x, p.y).add(_tiles[("lane" if path else "grass") + str((ix * 7 + iz * 3) % 4)], Transform3D(Basis(), Vector3(p.x, 0.05, p.y)))
	for i in 46:
		var a := hash([i, 3]) % 1000 / 1000.0
		var s := 0.8 + hash([i, 4]) % 100 / 60.0
		var on := i % 3
		var p := Vector2(lerpf(83, 119, a), 129.5) if on == 0 else Vector2(82.5 if on == 1 else 119.5, lerpf(94, 129, a))
		city.at(p.x, p.y).ball(Transform3D(Basis(Vector3.UP, i), Vector3(p.x, -1.5, p.y)), Vector3(1.4, 0.9, 1.1) * s, 6, 4, Color("9a958e"), Color("d0cecb"))
	for pier in CityLayout.PIERS:
		var k := city.at(pier.get_center().x, pier.get_center().y)
		k.kind = CityMesh.PAINT
		for i in int(pier.size.y / 0.5):
			k.box(Transform3D.IDENTITY, pier.get_center().x, -0.12, pier.position.y + i * 0.5 + 0.25, pier.size.x, 0.18, 0.46, Color("c08a5c") if i % 3 else Color("ad7a50"))
		for i in 7:
			for x: float in [pier.position.x + 0.2, pier.end.x - 0.2]:
				k.cylinder(Transform3D(Basis(), Vector3(x, -2.4, pier.position.y + 0.6 + i * 3.8)), 0.24, 0.22, 3.2, 7, Color("7a5240"), true)
	# Open sea in four plates around the promontory.
	for sea: Rect2 in [Rect2(-900, 90, 984, 38), Rect2(118, 90, 782, 38), Rect2(-900, 128, 1800, 900)]:
		city.water.foam_quad([Vector3(sea.position.x, -1.5, sea.end.y), Vector3(sea.end.x, -1.5, sea.end.y), Vector3(sea.end.x, -1.5, sea.position.y), Vector3(sea.position.x, -1.5, sea.position.y)], [0, 0, 0, 0])


## Hills around the town with soft normals and painted height tones.
func terrain(k: CityMesh) -> void:
	k.kind = CityMesh.GRASS
	var step := 7.0
	var x := -280.0
	while x < 280.0:
		var z := -250.0
		while z < 104.0:
			if absf(x + step / 2) < 124.0 and z > -86.0:
				z += step
				continue
			var p: Array[Vector3] = []
			var n: Array[Vector3] = []
			var c: Array[Color] = []
			for o: Vector2 in [Vector2(0, step), Vector2(step, step), Vector2(step, 0), Vector2(0, 0)]:
				var q := Vector2(x, z) + o
				var y := CityLayout.hill_y(q) - 0.06
				p.append(_v(q, y))
				n.append(Vector3(CityLayout.hill_y(q - Vector2(2, 0)) - CityLayout.hill_y(q + Vector2(2, 0)), 4.0, CityLayout.hill_y(q - Vector2(0, 2)) - CityLayout.hill_y(q + Vector2(0, 2))).normalized())
				var tone := 0.5 + 0.5 * sin(q.x * 0.09 + sin(q.y * 0.07) * 2.0)
				c.append(Color("5fae4e").lerp(Color("a0d65e"), tone * 0.8) if y > -0.8 else Color("e8d6ac"))
			k.quad_n(p, n, c)
			z += step
		x += step


## Mid-rise blocks between the last street and the towers: position, size (x, height, z) and heading.
static func outskirts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = CityLayout.SEED + 33
	for i in 84:
		var a := lerpf(-PI - 0.42, 0.42, (i + rng.randf_range(0.2, 0.8)) / 84.0)
		var dir := Vector2(cos(a), sin(a))
		var rim := minf(141.0 / maxf(absf(dir.x), 0.01), 101.0 / maxf(absf(dir.y), 0.01))
		var p := dir * (rim + (i % 3) * 13.0 + rng.randf_range(0.0, 5.0))
		var size := Vector3(rng.randf_range(12.0, 19.0), rng.randi_range(6, 10) * 3.4, rng.randf_range(10.0, 14.0))
		var line := Geometry2D.get_closest_point_to_segment(p, Vector2(-34, -72), Vector2(-66, -106))
		if Rect2(-14, -140, 68, 80).has_point(p) or absf(p.x - CityRail.LINE_X) < 18.0 and p.y < -60.0 or line.distance_to(p) < 17.0 or p.y > 62.0:
			continue
		out.append({"at": p, "size": size, "yaw": 0.0 if absf(dir.y) > 0.6 else PI / 2, "tint": rng.randi() % 6})
	return out


## Towers on the slopes and mid-rise blocks before them: they close the street axes and fade into haze.
func uptown(k: CityMesh) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = CityLayout.SEED + 21
	var tints: Array[Color] = [Color("bcc4c6"), Color("cdc6ba"), Color("a3b2ba"), Color("c2bab0")]
	var deep: Array[Color] = [Color("7d95a6"), Color("a98d78"), Color("6f8c9c"), Color("8d8f9c")]
	var signs: Array[Color] = [Color("ff7a5c"), Color("35c6cf"), Color("ffb83d"), Color("f2f6f4"), Color("d9608f")]
	for i in 46:
		var a := lerpf(-PI - 0.32, 0.32, (i + rng.randf_range(0.1, 0.9)) / 46.0)
		var far := rng.randf_range(185.0, 285.0)
		var p := Vector2(cos(a) * far * 1.05, sin(a) * far)
		# The shrine hill and the line keep a clear sky behind them.
		if p.y < -60.0 and (absf(p.x - 20.0) < 30.0 or absf(p.x - CityRail.LINE_X) < 16.0):
			continue
		var h := rng.randf_range(42.0, 84.0)
		var w := rng.randf_range(13.0, 22.0)
		var d := w * 0.8
		var y := CityLayout.hill_y(p) - 5.0
		var t := Transform3D(Basis(Vector3.UP, roundf(a / 0.4) * 0.4), Vector3(p.x, y, p.y))
		var c := tints[i % 4]
		var dark := deep[(i + i / 4) % 4]
		k.walls(t, 0, 0, 0, w, h, d, c, c, CityMesh.TOWER)
		k.kind = CityMesh.PAINT
		k.box(t, 0, h, 0, w + 0.5, 1.2, d + 0.5, dark)
		# Second tone: a solid core up one side, or bands every few floors.
		match i % 3:
			0:
				for s: float in [-1.0, 1.0]:
					k.box(t, w * 0.28 * s, 0, 0, w * 0.2, h + 3.0, d + 1.4, dark)
			1:
				k.box(t, 0, 0, 0, w * 0.24, h + 2.4, d + 1.2, dark)
				k.box(t, 0, 0, 0, w + 1.2, h + 2.4, d * 0.24, dark)
			2:
				for n in range(1, int(h / 17.0) + 1):
					k.box(t, 0, n * 17.0 - 0.6, 0, w + 0.7, 1.9, d + 0.7, dark)
		# Stepped crown.
		var top := h + 1.2
		var steps: int = [1, 3, 0, 2, 1][(i + i / 5) % 5]
		for n in steps:
			var f := 0.74 - n * 0.22
			k.walls(t, 0, top, 0, w * f, 5.2, d * f, c, c, CityMesh.TOWER)
			k.kind = CityMesh.PAINT
			k.box(t, 0, top + 5.2, 0, w * f + 0.4, 0.7, d * f + 0.4, dark)
			top += 5.9
		if i % 4 != 2:
			k.box(t, 0, top, 0, 0.7, 9.0, 0.7, Color("8c9296"))
			k.box(t, 0, top + 9.0, 0, 0.35, 6.0, 0.35, Color("e2543b"))
			if i % 4 == 0:
				k.box(t, w * 0.14, top, 0, 0.4, 7.0, 0.4, Color("8c9296"))
		if i % 3 == 0:
			k.walls(t, w * 0.62, 0, 0, w * 0.5, h * 0.66, w * 0.7, dark, dark, CityMesh.TOWER)
			k.box(t, w * 0.62, h * 0.66, 0, w * 0.5, 0.8, w * 0.7, c)
		if i % 3 == 1:
			k.kind = CityMesh.NEON
			var tone: Color = signs[(i / 3) % 5] * 0.62
			k.box(t, 0, h - 5.4, 0, w + 0.9, 2.8, d + 0.9, tone)
			k.kind = CityMesh.PAINT
	var walls: Array[Color] = [Color("d8cfbf"), Color("b98a72"), Color("c3cbd0"), Color("cbb897"), Color("a7746a"), Color("b5bfae")]
	var blocks := outskirts()
	for i in blocks.size():
		var b := blocks[i]
		var s: Vector3 = b.size
		var t := Transform3D(Basis(Vector3.UP, b.yaw), Vector3(b.at.x, CityLayout.hill_y(b.at) - 4.0, b.at.y))
		var c := walls[b.tint]
		var h := s.y + 4.0
		k.walls(t, 0, 0, 0, s.x, h, s.z, c, c, CityMesh.TOWER)
		k.kind = CityMesh.PAINT
		k.box(t, 0, h, 0, s.x + 0.4, 0.9, s.z + 0.4, CityMesh.shade(c, -0.25))
		k.box(t, s.x * 0.2, h + 0.9, 0, s.x * 0.32, 2.8, s.z * 0.5, CityMesh.shade(c, -0.08))
		k.box(t, -s.x * 0.36, 0, 0, s.x * 0.12, h + 2.0, s.z + 0.8, CityMesh.shade(c, -0.18))
		if i % 3 == 0:
			k.cylinder(t.translated_local(Vector3(-s.x * 0.12, h + 0.9, 0)), 1.5, 1.5, 2.6, 8, Color("8fb0b4"))
		if i % 4 == 1:
			k.kind = CityMesh.NEON
			k.box(t, s.x * 0.12, h + 1.0, 0, s.x * 0.62, 3.0, 0.5, signs[i % 5] * 0.62)
			k.kind = CityMesh.PAINT
		if i % 5 == 2:
			k.box(t, s.x * 0.3, h + 3.7, 0, 0.25, 5.0, 0.25, Color("8c9296"))


## Unlit backdrop within the game camera's 700 m: hazy ridges.
func backdrop(k: CityMesh) -> void:
	var haze := CityMaterials.HAZE
	for layer in 3:
		var far := 555.0 - layer * 55.0
		var tone: Color = [Color("8fc4e2"), Color("7fb8cf"), Color("73b3a8")][layer]
		var peak := 100.0 - layer * 23.0
		for i in 90:
			# Open sea to the south keeps only a few low headlands.
			var h: Array[float] = []
			for a: float in [TAU * i / 90, TAU * (i + 1) / 90]:
				var land := clampf(0.55 - sin(a) * 1.2, 0.0, 1.0)
				var wave := 0.55 + 0.25 * sin(a * 7.0 + layer * 2.1) + 0.14 * sin(a * 17.0 + layer) + 0.06 * sin(a * 41.0)
				h.append(peak * wave * land - 4.0)
			var a := TAU * i / 90
			var b := TAU * (i + 1) / 90
			var p := Vector3(cos(a), 0, sin(a)) * far
			var q := Vector3(cos(b), 0, sin(b)) * far
			k.quad2(p + Vector3(0, -6, 0), q + Vector3(0, -6, 0), q + Vector3(0, h[1], 0), p + Vector3(0, h[0], 0), haze, tone)


func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


func _flat(c: Color, skin: int) -> CityMesh:
	var k := CityMesh.new()
	k.kind = skin
	k.quad(Vector3(-1, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1), c)
	return k


func _paving(v: int, c: Color, spread: float) -> CityMesh:
	return _flat(CityMesh.shade(c, (v % 4 - 1.5) * spread), CityMesh.PAVE)


func _checker(v: int) -> CityMesh:
	var k := CityMesh.new()
	k.kind = CityMesh.PAVE
	for i in 4:
		var x := -1.0 + (i % 2)
		var z := -1.0 + int(i / 2)
		var c := Color("cfc3b0") if (i % 2 + int(i / 2)) % 2 == 0 else Color("a98876")
		k.quad(Vector3(x, 0, z + 1), Vector3(x + 1, 0, z + 1), Vector3(x + 1, 0, z), Vector3(x, 0, z), CityMesh.shade(c, (v - 1.5) * 0.03))
	return k
