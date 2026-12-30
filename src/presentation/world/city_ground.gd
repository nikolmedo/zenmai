class_name CityGround
extends RefCounted
## Streets, paving, canal banks, quay, terrain and water surfaces.

const ASPHALT := Color("74767a")
const PAVE := Color("a5a19a")
const GRASS := Color("7fa866")
const STONE := Color("aaa69f")
const RANGE_PEAK := -1.93 ## heading of the highest summit inland, seen from the town

var _layout: CityLayout
var _tiles := {}


func _init(layout: CityLayout) -> void:
	_layout = layout
	for v in 4:
		_tiles["pave%d" % v] = _paving(v, PAVE, 0.02)
		_tiles["lane%d" % v] = _paving(v + 10, Color("a2978d"), 0.02)
		_tiles["quay%d" % v] = _flat(Color("aeaca7"), CityMesh.SLAB)
		_tiles["plaza%d" % v] = _banded(CityMesh.shade(Color("aba7a0"), (v - 1.5) * 0.015))
		_tiles["arcade%d" % v] = _checker(v)
		_tiles["yard%d" % v] = _flat(Color("a09d97"), CityMesh.SLAB)
		_tiles["road%d" % v] = _flat(CityMesh.shade(ASPHALT, (v - 1.5) * 0.008), CityMesh.ASPHALT)
		_tiles["grass%d" % v] = _flat(GRASS, CityMesh.GRASS) # one green: the shader mottles it across the tiles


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
			_layout.lay(Vector2i(ix, iz), y)
			var v := absi(hash(Vector2i(ix, iz))) % 4
			var ground := city.at(p.x, p.y)
			ground.add(_tiles[kind + str(v)], Transform3D(Basis(), Vector3(p.x, y, p.y)))
			if kind == "road":
				_lane(ground, p)
			elif kind == "pave":
				_guide(ground, p)
	# Kerbs wherever a road cell touches anything else.
	for c: Vector2i in kinds:
		if kinds[c] == "road":
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if kinds.get(c + d, "road") != "road":
					var p := (Vector2(c) + Vector2(0.5, 0.5) + Vector2(d) * 0.5) * CityLayout.CELL
					var k := city.at(p.x, p.y)
					k.kind = CityMesh.STONE
					var wide := CityLayout.KERB.x * 2.0
					k.box(Transform3D.IDENTITY, p.x, -0.05, p.y, wide if d.x != 0 else 2.0, CityLayout.KERB.y + 0.05, wide if d.y != 0 else 2.0,
						Color("b9b5ad") if (c.x + c.y) % 2 else Color("b0aca5"))
	_lawns(city, kinds)
	_skin(city, CityMesh.PLAIN)
	_markings(city)
	_skin(city, CityMesh.PAINT)
	_canal(city)
	_guide_joins(city)
	_quay(city)


## Every lawn ends in a low stone edging with grass leaning over it, and carries a clump here and there.
## The blades go to the fine trim, which is not drawn from far away.
func _lawns(city: CityBuilder, kinds: Dictionary) -> void:
	for c: Vector2i in kinds:
		if kinds[c] != "grass":
			continue
		var p := (Vector2(c) + Vector2(0.5, 0.5)) * CityLayout.CELL
		var k := city.at(p.x, p.y)
		var luck := absi(hash(c)) % 1000
		if luck % 2:
			_blades(k, p + Vector2(luck % 13 - 6, luck % 11 - 5) * 0.13, 6, 0.13 + luck % 7 * 0.008, luck)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if kinds.get(c + d, "grass") in ["grass", "road"]:
				continue
			var out := Vector2(d)
			var along := out.orthogonal().abs()
			# At an inner corner the strip along X runs on into the next cell to meet the one across it.
			var ends := Vector2.ZERO
			if d.y != 0:
				for s in [-1, 1]:
					var next := c + Vector2i(s, 0)
					if kinds.get(next, "") == "grass" and kinds.get(next + d, "") == "grass":
						ends += Vector2(0.16, 0.0) if s < 0 else Vector2(0.0, 0.16)
			_edging(k, p + out * (CityLayout.CELL / 2 - 0.08), along, ends)
			for i in 2:
				var slip := (absi(hash([c, d, i])) % 100 - 50) * 0.008
				_blades(k, p + out * (0.80 - absf(slip) * 0.3) + along * (i - 0.5 + slip), 3, 0.12 + absf(slip) * 0.16, luck + i)


func _blades(k: CityMesh, p: Vector2, count: int, high: float, turn: float) -> void:
	CityFlora.blades(k.fine(), _v(p, 0.05), count, high, turn, CityMesh.shade(GRASS, -0.12), CityMesh.shade(GRASS, 0.16))


## One length of edging, 16 cm wide. `ends`: how far it runs on past either end of its cell.
func _edging(k: CityMesh, p: Vector2, along: Vector2, ends: Vector2) -> void:
	var was := k.kind
	k.kind = CityMesh.STONE
	var half := Vector2(1.0, 0.08) if along.x > 0.5 else Vector2(0.08, 1.0)
	var top := 0.094 if along.x > 0.5 else 0.09
	var q: Array[Vector2] = [p + Vector2(-half.x - ends.x, half.y), p + half + Vector2(ends.y, 0), p + Vector2(half.x + ends.y, -half.y), p - half - Vector2(ends.x, 0)]
	var col := Color("b9b5ad")
	k.quad(_v(q[0], top), _v(q[1], top), _v(q[2], top), _v(q[3], top), col)
	for s: Vector2i in ([Vector2i(1, 2), Vector2i(3, 0)] if along.y > 0.5 else [Vector2i(0, 1), Vector2i(2, 3)]):
		k.quad(_v(q[s.x], 0.04), _v(q[s.y], 0.04), _v(q[s.y], top), _v(q[s.x], top), col)
	k.kind = was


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


## The one avenue whose pavement carries a guide strip at `p`, or an empty rectangle: corners, where two
## meet, and the canal walks stay plain.
static func _avenue(p: Vector2) -> Rect2:
	var road := Rect2()
	for r in CityLayout.ROADS:
		if r.grow(5.0).has_point(p):
			if road.size != Vector2.ZERO:
				return Rect2()
			road = r
	if absf(CityLayout.canal_distance(p)) < 11.0:
		return Rect2()
	return road


## Yellow guide strip along the middle of an avenue's pavement, painted by PAVE in city.gdshader: the last
## tile carries 100 plus the metres from its axis and the metres along it. Corners stay plain.
static func _guide(k: CityMesh, p: Vector2) -> void:
	var road := _avenue(p)
	if road.size == Vector2.ZERO:
		return
	var across := road.size.x < road.size.y
	# Past the end of its avenue the pavement goes a few steps on beside the quay: the strip ends with the avenue,
	# as the one across the road does.
	if not road.grow_individual(5.0 if across else 0.0, 0.0 if across else 5.0, 5.0 if across else 0.0, 0.0 if across else 5.0).has_point(p):
		return
	# The strip breaks off where a pylon of the cable car stands in its way, and with it the stub that
	# would be left between the pylon and the end of the strip.
	var along := Vector2(0, 1) if across else Vector2(1, 0)
	for i in range(1, CityLayout.CABLE.size() - 1):
		var from := p - Vector2(CityLayout.CABLE[i].x, CityLayout.CABLE[i].z)
		if from.length() < 2.0:
			return
		if absf(from.dot(along.orthogonal())) < 2.0 and absf(from.dot(along)) < 7.0:
			for n in [1, 2]:
				if _avenue(p + along * signf(from.dot(along)) * n * CityLayout.CELL) != road:
					return
	var away := p - road.get_center()
	var side := signf(away.x if across else away.y)
	var n := k.sizes.size() - 4
	for i in 4:
		var q: Vector2 = away + [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)][i]
		k.sizes[n + i] = Vector2(100.0 + (q.x if across else q.y) - side * 6.3, 400.0 + (q.y if across else q.x))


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
		k.box(t, x, 0, 0, 0.385, 0.022, 0.62, Color("c5a350") if i % 2 else Color("bd9b4a"))
		for r in 3:
			k.box(t, x, 0.02, (r - 1) * 0.2, 0.3, 0.014, 0.07, Color("d6b768"))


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
				var wide := (CityLayout.BANK_PAVING.y - CityLayout.BANK_PAVING.x) / 5.0
				var o0 := s * (CityLayout.BANK_PAVING.x + r * wide)
				var o1 := s * (CityLayout.BANK_PAVING.x + (r + 1) * wide)
				for h in 2:
					var za := lerpf(z, z1, h * 0.5)
					var zb := lerpf(z, z1, (h + 1) * 0.5)
					var c := Color("a49f97")
					if r == 0:
						c = Color("b9b7b3")
					var q: Array[Vector3] = [_v(CityLayout.canal_offset(za, o0), CityLayout.BANK_PAVING_Y), _v(CityLayout.canal_offset(za, o1), CityLayout.BANK_PAVING_Y), _v(CityLayout.canal_offset(zb, o1), CityLayout.BANK_PAVING_Y), _v(CityLayout.canal_offset(zb, o0), CityLayout.BANK_PAVING_Y)]
					if s > 0:
						k.quad(q[3], q[2], q[1], q[0], c)
					else:
						k.quad(q[0], q[1], q[2], q[3], c)
					# The guide strip runs the whole bank, past the end of every bridge: no deck comes out that far.
					if r == 2:
						var from := k.sizes.size() - 4
						for corner in 4:
							var along: float = [zb, zb, za, za][corner] if s > 0 else [za, za, zb, zb][corner]
							k.sizes[from + corner] = Vector2(100.0 + [-0.52, 0.52, 0.52, -0.52][corner], 400.0 + along)
			# Kerb and railing run into the pier of each bridge, and close with a post on the quay.
			var span := _clear_of_bridges(CityLayout.canal_offset(z, s * 6.2), CityLayout.canal_offset(z1, s * 6.2))
			if span.size() == 2:
				var a := _v(span[0], 0.0)
				var b := _v(span[1], 0.0)
				k.kind = CityMesh.STONE
				k.strut(a + Vector3(0, 0.14, 0), b + Vector3(0, 0.14, 0), 0.5, 0.3, Color("b5b1a9") if i % 2 else Color("bcb8b0"))
				k.kind = CityMesh.PAINT
				var posts: Array[Vector3] = []
				var roomy := _clear_of_bridges(CityLayout.canal_offset(z, s * 6.2), CityLayout.canal_offset(z1, s * 6.2), 0.8)
				if roomy.size() == 2 and roomy[0] == span[0]:
					posts.append(a)
				if z1 >= CityLayout.QUAY_Z:
					posts.append(b)
				for post in posts:
					k.box(Transform3D(Basis(), post), 0, 0.2, 0, 0.12, 0.85, 0.12, Color("3b4448"))
					k.bead(post + Vector3(0, 1.1, 0), 0.1, Color("d9a854"))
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
	# It stands square to the channel, not to the map: the banks and the water end on that line, and a wall
	# set straight would leave a wedge of nothing on one side and the railing through it on the other.
	var across := (CityLayout.canal_offset(-78.0, 1.0) - CityLayout.canal_offset(-78.0, 0.0)).normalized()
	var head := Transform3D(Basis(Vector3.UP, atan2(across.y, -across.x)), Vector3(CityLayout.canal_x(-78), 0, -78.0))
	var k := city.at(head.origin.x, -76)
	k.kind = CityMesh.STONE
	# East is the gate's own left. There the wall runs on into the side of the house that stands at the end of
	# the walk, and leaves no slit to see behind it.
	k.box(head, -0.8, -2.4, 0.4, 24.6, 5.6, 0.8, Color("bab6b2"))
	k.box(head, -0.55, 3.0, 0.2, 25.1, 0.5, 1.6, Color("d2d0ce"))
	k.kind = CityMesh.PAINT
	for x: float in [-3.4, 0.0, 3.4]:
		k.box(head, x, -2.0, -0.05, 2.6, 3.6, 0.2, Color("3d333f"))
		k.quad2(head * Vector3(x + 1.0, -1.5, -0.3), head * Vector3(x - 1.0, -1.5, -0.3), head * Vector3(x - 1.0, 1.0, -0.2), head * Vector3(x + 1.0, 1.0, -0.2), Color("e9fbf8"), Color("7fd6dc"))
	k.gear(head.translated_local(Vector3(0, 3.6, -0.5)), 1.5, 10, 0.4, Color("d9a854"), Color("fdf3dc"), 0.0, PI)


## The guide strip of an avenue stops where its pavement gives way to the walk of the canal, a few steps short of
## the strip that runs along the bank. Each one is led on, straight, until it meets that one on its outer edge.
func _guide_joins(city: CityBuilder) -> void:
	const HALF := 0.23 ## of the strip with the dark lines at its edges
	const BANK := 8.8 ## outer edge of the strip of the bank, out from the middle of the canal
	for road in CityLayout.ROADS:
		if road.size.x < road.size.y or absf(CityLayout.canal_distance(road.get_center())) > road.size.x:
			continue
		for side: float in [-1.0, 1.0]:
			var z := road.get_center().y + side * 6.3
			if z <= CityLayout.CANAL_START + 1.0:
				continue
			for s: float in [-1.0, 1.0]:
				# From the edge of the walk, out to the first tile of the pavement that carries the strip.
				var walk := CityLayout.bank_x(z, s * CityLayout.BANK_PAVING.y)
				var cell := Vector2(floorf(walk / CityLayout.CELL), floorf(z / CityLayout.CELL))
				var meets := INF
				for i in 5:
					var middle := (cell + Vector2(s * i + 0.5, 0.5)) * CityLayout.CELL
					if surface(middle, _layout) == "pave" and _avenue(middle) == road:
						meets = middle.x - s * CityLayout.CELL * 0.5
						break
				if meets == INF:
					continue
				var run: Array[Vector3] = []
				for edge: float in [HALF, -HALF]:
					run.append(_v(Vector2(CityLayout.bank_x(z + edge, s * BANK), z + edge), CityLayout.BANK_PAVING_Y + 0.008))
				for edge: float in [-HALF, HALF]:
					run.append(_v(Vector2(CityLayout.bank_x(z + edge, s * CityLayout.BANK_PAVING.y), z + edge), CityLayout.BANK_PAVING_Y + 0.008))
				_guide_run(city, run, road, z)
				if (meets - walk) * s > 0.05:
					var low := 0.058
					_guide_run(city, [Vector3(run[3].x, low, run[3].z), Vector3(run[2].x, low, run[2].z), Vector3(meets, low, z - HALF), Vector3(meets, low, z + HALF)], road, z)


## One length of guide strip laid over the paving, between four corners that go round it. It is painted as the
## strip of the avenue is, and from the same marks: the two run on as one.
func _guide_run(city: CityBuilder, corners: Array[Vector3], road: Rect2, z: float) -> void:
	# Seen from above the corners go round against the clock, whichever bank this is.
	var turn := (corners[1] - corners[0]).cross(corners[2] - corners[0]).y
	if turn < 0.0:
		corners.reverse()
	var k := city.at(corners[0].x, z)
	var was := k.kind
	k.kind = CityMesh.PAVE
	k.quad(corners[0], corners[1], corners[2], corners[3], Color("a49f97"))
	k.kind = was
	var from := k.sizes.size() - 4
	for i in 4:
		k.sizes[from + i] = Vector2(100.0 + corners[i].z - z, 400.0 + corners[i].x - road.get_center().x)


## The part of a stretch of bank from `a` to `b` that no bridge stands on: two points, or none.
func _clear_of_bridges(a: Vector2, b: Vector2, apart := 0.15) -> PackedVector2Array:
	var from := a
	var to := b
	for bridge in _layout.bridges:
		var low := bridge.z - bridge.width * 0.5 - apart
		var high := bridge.z + bridge.width * 0.5 + apart
		if b.y <= low or a.y >= high:
			continue
		if a.y >= low and b.y <= high:
			return PackedVector2Array()
		if a.y < low:
			to = a.lerp(b, (low - a.y) / (b.y - a.y))
		else:
			from = a.lerp(b, (high - a.y) / (b.y - a.y))
	return PackedVector2Array([from, to]) if from.distance_to(to) > 0.05 else PackedVector2Array()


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
					# The course at the waterline stays wet and dark.
					k.quad2(_v(p, -2.4 + r * 0.8), _v(q, -2.4 + r * 0.8), _v(q, -1.6 + r * 0.8), _v(p, -1.6 + r * 0.8), c.lerp(Color("4c5a4a"), 0.7 if r < 2 else 0.0), c.lerp(Color("4c5a4a"), 0.7 if r == 0 else 0.0))
				if is_equal_approx(a.y, CityLayout.QUAY_Z) and is_equal_approx(b.y, CityLayout.QUAY_Z) and absf(p.x) < 117.0:
					_quay_fittings(k, (p.x + q.x) / 2, s)
				var ka := p
				var kb := q
				if absf(a.x - b.x) < 0.01:
					var dir := (b - a).normalized()
					if s == 0:
						ka += dir * 0.35
					if s == steps - 1:
						kb -= dir * 0.35
				k.strut(_v(ka, 0.15), _v(kb, 0.15), 0.7, 0.3, Color("dad9d8") if s % 2 else Color("f2b33d").lerp(Color.WHITE, 0.3))
				city.water.foam_quad([_v(p, -1.46), _v(p + out * 2.6, -1.46), _v(q + out * 2.6, -1.46), _v(q, -1.46)], [1, 0, 0, 1])
	# Promontory lawn with a path to the lighthouse door.
	var r := CityLayout.PROMONTORY
	for ix in int(r.size.x / 2):
		for iz in int(r.size.y / 2):
			var p := r.position + Vector2(ix * 2 + 1, iz * 2 + 1)
			var path := absf(p.x - CityLayout.LIGHTHOUSE.x) < 3.0 and p.y < 104
			city.at(p.x, p.y).add(_tiles[("lane" if path else "grass") + str((ix * 7 + iz * 3) % 4)], Transform3D(Basis(), Vector3(p.x, 0.05, p.y)))
			_layout.lay(Vector2i((p / CityLayout.CELL).floor()), 0.05)
	for i in 46:
		var a := hash([i, 3]) % 1000 / 1000.0
		var s := 0.8 + hash([i, 4]) % 100 / 60.0
		var on := i % 3
		var p := Vector2(lerpf(83, 119, a), 129.5) if on == 0 else Vector2(82.5 if on == 1 else 119.5, lerpf(94, 129, a))
		city.at(p.x, p.y).ball(Transform3D(Basis(Vector3.UP, i), Vector3(p.x, -1.5, p.y)), Vector3(1.4, 0.9, 1.1) * s, 6, 4, Color("9a958e"), Color("d0cecb"))
	for pier in CityLayout.PIERS:
		var k := city.at(pier.get_center().x, pier.get_center().y)
		k.kind = CityMesh.PAINT
		_pier(k, pier)
	# Open sea in four plates around the promontory.
	for sea: Rect2 in [Rect2(-900, 90, 984, 38), Rect2(118, 90, 782, 38), Rect2(-900, 128, 1800, 900)]:
		city.water.foam_quad([Vector3(sea.position.x, -1.5, sea.end.y), Vector3(sea.end.x, -1.5, sea.end.y), Vector3(sea.end.x, -1.5, sea.position.y), Vector3(sea.position.x, -1.5, sea.position.y)], [0, 0, 0, 0])


## Middle of each stone stair down to the water, clear of the piers and the moorings.
const QUAY_STAIRS: Array[float] = [-102.0, 15.0]


## What hangs on one two-metre step of the quay wall, before its face: the kerb overhangs it by 0.35 m.
func _quay_fittings(k: CityMesh, x: float, step: int) -> void:
	for pier in CityLayout.PIERS:
		if x > pier.position.x - 0.8 and x < pier.end.x + 0.8:
			return
	var z := CityLayout.QUAY_Z
	var t := Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0, z))
	for at in QUAY_STAIRS:
		if absf(x - at) < 1.0:
			_quay_stair(k, Transform3D(Basis(), Vector3(at, 0, z)))
		if absf(x - at) < 4.0:
			return
	var f := k.fine()
	var iron := Color("4a4650")
	k.kind = CityMesh.PAINT
	f.kind = CityMesh.PAINT
	k.trim_box(t, 0, -0.62, -0.1, 2.0, 0.2, 0.2, Color("7a5a44"))
	if step % 2 == 0:
		k.trim_box(t, 0, -1.9, -0.26, 0.3, 1.84, 0.24, Color("86624a"))
		k.trim_box(t, 0, -1.895, -0.27, 0.32, 0.715, 0.26, Color("48503f"))
		for y: float in [-0.95, -0.25]:
			f.trim_box(t, 0, y, -0.28, 0.36, 0.07, 0.26, iron)
	match step % 12:
		1, 7:
			_tyre(k, t.translated_local(Vector3(0, -0.75, -0.34)), 0.42)
			f.strut(t * Vector3(0, -0.36, -0.36), t * Vector3(0, -0.02, -0.33), 0.05, 0.05, Color("cdb488"))
		3, 9:
			_iron_ring(f, t.translated_local(Vector3(0, -0.22, -0.26)), 0.17, iron)
			f.trim_box(t, 0, -0.32, -0.12, 0.18, 0.18, 0.24, iron)
		5:
			_quay_ladder(k, t, 0.25)
	k.kind = CityMesh.STONE


## Iron rungs from just under `top` down into the water, facing local -Z.
func _quay_ladder(k: CityMesh, t: Transform3D, top: float) -> void:
	var f := k.fine()
	var iron := Color("c9803c")
	k.trim_box(t, 0, -1.9, -0.05, 0.86, 1.86, 0.1, Color("6c6a68"))
	for x: float in [-0.27, 0.27]:
		k.box(t, x, -1.9, -0.44, 0.07, 1.9 + top, 0.07, iron) # whole: the ones at a pier's end are seen from behind
		f.box(t, x, top - 0.06, -0.24, 0.06, 0.06, 0.46, iron)
	for n in 6:
		f.box(t, 0, -1.6 + n * 0.29, -0.44, 0.5, 0.045, 0.045, iron)


func _iron_ring(k: CityMesh, t: Transform3D, r: float, col: Color) -> void:
	for n in 7:
		var a := TAU * n / 7
		var b := TAU * (n + 1.1) / 7
		k.strut(t * Vector3(cos(a) * r, sin(a) * r - r, 0), t * Vector3(cos(b) * r, sin(b) * r - r, 0), 0.05, 0.05, col, t.basis.z)


## Old tyre hung flat against a wall behind it, tread outwards and its open side to local -Z.
func _tyre(k: CityMesh, t: Transform3D, r: float) -> void:
	var rubber := Color("3a363e")
	for n in 9:
		var a := TAU * n / 9
		var b := TAU * (n + 1) / 9
		var da := Vector3(cos(a), sin(a), 0)
		var db := Vector3(cos(b), sin(b), 0)
		var deep := Vector3(0, 0, 0.2)
		var lip := Vector3(0, 0, -0.05)
		k.quad(t * (da * r), t * (db * r), t * (db * r + deep), t * (da * r + deep), rubber)
		k.quad(t * (da * r * 0.78 + lip), t * (db * r * 0.78 + lip), t * (db * r), t * (da * r), CityMesh.shade(rubber, 0.12))
		k.quad(t * (da * r * 0.5), t * (db * r * 0.5), t * (db * r * 0.78 + lip), t * (da * r * 0.78 + lip), CityMesh.shade(rubber, 0.06))
		k.quad(t * (db * r * 0.5), t * (da * r * 0.5), t * (da * r * 0.5 + deep), t * (db * r * 0.5 + deep), CityMesh.shade(rubber, -0.3))


## Stone steps built out from the wall, going down towards +X with a parapet on the sea side.
func _quay_stair(k: CityMesh, t: Transform3D) -> void:
	k.kind = CityMesh.STONE
	var stone := Color("bdb9b3")
	k.box(t, -2.5, -2.4, 0.95, 1.4, 2.38, 1.9, stone)
	for n in 9:
		var top := -0.2 - n * 0.19
		k.box(t, -1.6 + n * 0.42, -2.4, 0.8, 0.42, 2.4 + top, 1.6, CityMesh.shade(stone, 0.05 if n % 2 else -0.04).lerp(Color("4c5a4a"), 0.55 if top < -1.15 else 0.0))
	k.box(t, 2.7, -2.4, 0.95, 1.0, 0.72, 1.9, stone.lerp(Color("4c5a4a"), 0.6))
	# Parapet on the sea side: a wall stepped up under the coping, which dies into a block at either end.
	for n in 9:
		k.box(t, -1.6 + n * 0.42, -2.4, 1.75, 0.42, 2.32 - n * 0.19, 0.3, CityMesh.shade(stone, -0.03 if n % 2 else 0.03).lerp(Color("4c5a4a"), 0.55 if n > 5 else 0.0))
	k.strut(t * Vector3(-1.9, -0.02, 1.75), t * Vector3(2.2, -1.75, 1.75), 0.34, 0.62, CityMesh.shade(stone, 0.12))
	k.box(t, -2.05, -0.02, 1.75, 0.4, 0.4, 0.36, CityMesh.shade(stone, 0.16))
	k.box(t, 2.3, -2.4, 1.75, 0.4, 1.08, 0.36, CityMesh.shade(stone, 0.1).lerp(Color("4c5a4a"), 0.4))
	k.kind = CityMesh.PAINT
	var f := k.fine()
	f.kind = CityMesh.PAINT
	for n in 3:
		f.box(t, -3.0 + n * 1.9, [0.0, -0.1, -0.9][n], 1.75, 0.06, [0.95, 0.95, 0.95][n], 0.06, Color("4a4650"))
	f.strut(t * Vector3(-3.0, 0.92, 1.75), t * Vector3(-1.1, 0.82, 1.75), 0.05, 0.05, Color("4a4650"))
	f.strut(t * Vector3(-1.1, 0.82, 1.75), t * Vector3(0.8, 0.02, 1.75), 0.05, 0.05, Color("4a4650"))
	k.kind = CityMesh.STONE


## Piles of a pier: how far the first stands from the quay, the gap to the next, how many to a side and how far
## in from the edge of the deck. Boats alongside make fast to them.
const PILE_FIRST := 0.6
const PILE_GAP := 3.8
const PILES := 7
const PILE_INSET := 0.2


## Timber pier: planks on stringers and cross-braced bents. The deck stays clear; fittings keep to its rim,
## which the invisible walls hold out of reach.
func _pier(k: CityMesh, pier: Rect2) -> void:
	var f := k.fine()
	f.kind = CityMesh.PAINT
	var t := Transform3D(Basis(), Vector3(pier.get_center().x, 0, pier.position.y))
	var half := pier.size.x / 2
	var long := pier.size.y
	var timber := Color("7a5240")
	var wet := Color("434a3c")
	var iron := Color("4a4650")
	for i in int(long / 0.5):
		var tone := hash([i, int(pier.position.x)]) % 5
		k.box(t, 0, -0.12, i * 0.5 + 0.25, pier.size.x + (tone % 3) * 0.05, 0.18, 0.46, CityMesh.shade(Color("c08a5c"), (tone - 3) * 0.05))
	for x: float in [-half + 0.5, 0.0, half - 0.5]:
		k.box(t, x, -0.42, long / 2, 0.24, 0.3, long, CityMesh.shade(timber, -0.1))
	for i in PILES:
		var z := PILE_FIRST + i * PILE_GAP
		k.box(t, 0, -0.7, z, pier.size.x + 0.5, 0.28, 0.3, timber)
		k.cylinder(t.translated(Vector3(0, -2.4, z)), 0.2, 0.2, 1.7, 6, wet, false, timber)
		for s: float in [-1.0, 1.0]:
			var pile := t.translated(Vector3(s * (half - PILE_INSET), 0, z))
			k.cylinder(pile.translated(Vector3(0, -2.4, 0)), 0.27, 0.26, 1.3, 7, wet, false)
			k.cylinder(pile.translated(Vector3(0, -1.1, 0)), 0.24, 0.22, 1.86, 7, CityMesh.shade(timber, -0.15), false, timber)
			k.cylinder(pile.translated(Vector3(0, 0.76, 0)), 0.27, 0.0, 0.2, 7, Color("d8d2c4"))
			f.cylinder(pile.translated(Vector3(0, 0.56, 0)), 0.245, 0.245, 0.09, 7, iron, false)
			# Two turns of rope left on every other pile.
			if i % 2:
				for q in 2:
					f.cylinder(pile.translated(Vector3(0, 0.24 + q * 0.08, 0)), 0.27, 0.235, 0.08, 7, Color("cdb488"), false)
			k.strut(t * Vector3(-s * (half - 0.2), -2.2, z + s * 0.17), t * Vector3(s * (half - 0.2), -0.7, z + s * 0.17), 0.1, 0.18, CityMesh.shade(timber, 0.06))
			if i == PILES - 1:
				continue
			# A kerb timber, a fender pile and a tyre or cleat for every bay.
			k.box(t, s * (half - 0.12), 0.06, z + 1.9, 0.2, 0.22, 3.2, Color("a87750"))
			k.box(t, s * (half + 0.17), -2.2, z + 0.9, 0.2, 2.3, 0.2, CityMesh.shade(timber, 0.08))
			var out := t * Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * (half + 0.3), 0, z + 1.9))
			if i % 2 == 0:
				_tyre(k, out.translated_local(Vector3(0, -0.42, 0)), 0.38)
				f.strut(out * Vector3(0, -0.06, 0.02), out * Vector3(0, 0.26, 0.3), 0.05, 0.05, Color("cdb488"))
			else:
				f.box(t, s * (half - 0.12), 0.28, z + 1.9, 0.12, 0.1, 0.2, iron)
				f.box(t, s * (half - 0.12), 0.38, z + 1.9, 0.1, 0.07, 0.56, iron)
	# Head of the pier: kerb with a gap for the ladder, and two lanterns.
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 1.5, 0.06, long - 0.12, 2.0, 0.22, 0.2, Color("a87750"))
		var lamp := t.translated(Vector3(s * (half - 0.2), 0.9, 23.4))
		k.box(lamp, 0, 0, 0, 0.1, 0.5, 0.1, iron)
		k.box(lamp, 0, 0.5, 0, 0.3, 0.05, 0.3, iron)
		k.box(lamp, 0, 0.55, 0, 0.22, 0.26, 0.22, Color("ffe9b0"))
		k.cylinder(lamp.translated(Vector3(0, 0.81, 0)), 0.24, 0.05, 0.16, 6, Color("2f8086"))
		k.under(lamp.translated(Vector3(0, 0.81, 0)), 0.24, Color("2f8086"), 6)
	_quay_ladder(k, t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, long)), 0.75)


## Side of a facet of the hills, and the patch under the shrine that is cut finer: things stand on that slope,
## and a facet this wide strays half a metre from it. Both edges of the patch lie on the coarse grid.
const LAND_STEP := 7.0
const FINE_LAND := Rect2(-133, -110, 266, 28)


## Hills around the town with soft normals and painted height tones.
func terrain(k: CityMesh) -> void:
	k.kind = CityMesh.GRASS
	var step := LAND_STEP
	var x := -280.0
	while x < 280.0:
		var z := -250.0
		while z < 104.0:
			if absf(x + step / 2) < 124.0 and z > -86.0:
				z += step
				continue
			var cuts := 4 if FINE_LAND.has_point(Vector2(x, z) + Vector2.ONE * step * 0.5) else 1
			var side := step / cuts
			for i in cuts:
				for j in cuts:
					_facet(k, Vector2(x + i * side, z + j * side), side)
			z += step
		x += step


func _facet(k: CityMesh, at: Vector2, side: float) -> void:
	var p: Array[Vector3] = []
	var n: Array[Vector3] = []
	var c: Array[Color] = []
	for o: Vector2 in [Vector2(0, side), Vector2(side, side), Vector2(side, 0), Vector2(0, 0)]:
		var q := at + o
		var y := land_y(q) - 0.06
		p.append(_v(q, y))
		n.append(Vector3(CityLayout.hill_y(q - Vector2(2, 0)) - CityLayout.hill_y(q + Vector2(2, 0)), 4.0, CityLayout.hill_y(q - Vector2(0, 2)) - CityLayout.hill_y(q + Vector2(0, 2))).normalized())
		var tone := 0.5 + 0.5 * sin(q.x * 0.09 + sin(q.y * 0.07) * 2.0)
		c.append(Color("5fae4e").lerp(Color("a0d65e"), tone * 0.8) if y > -0.8 else Color("e8d6ac"))
	k.quad_n(p, n, c)


## Height of a corner of the hills. On the rim of the fine patch it follows the straight edge of the wide facet
## next door, so no crack opens between the two.
static func land_y(q: Vector2) -> float:
	var r := FINE_LAND
	if r.grow(0.01).has_point(q):
		if absf(q.x - r.position.x) < 0.01 or absf(q.x - r.end.x) < 0.01:
			var a := -250.0 + floorf((q.y + 250.0) / LAND_STEP + 0.001) * LAND_STEP
			return lerpf(CityLayout.hill_y(Vector2(q.x, a)), CityLayout.hill_y(Vector2(q.x, a + LAND_STEP)), (q.y - a) / LAND_STEP)
		if absf(q.y - r.position.y) < 0.01 or absf(q.y - r.end.y) < 0.01:
			var a := -280.0 + floorf((q.x + 280.0) / LAND_STEP + 0.001) * LAND_STEP
			return lerpf(CityLayout.hill_y(Vector2(a, q.y)), CityLayout.hill_y(Vector2(a + LAND_STEP, q.y)), (q.x - a) / LAND_STEP)
	return CityLayout.hill_y(q)


## Air kept between two buildings of the skyline, so each reads as a building of its own.
const FAR_GAP := 3.0


## Whether two grounds, each a centre, a size and a heading, stand `FAR_GAP` clear of each other.
static func apart(a: Dictionary, b: Dictionary, gap := FAR_GAP) -> bool:
	for heading: float in [a.yaw, b.yaw]:
		for axis: Vector2 in [Vector2(cos(heading), -sin(heading)), Vector2(sin(heading), cos(heading))]:
			var reach := gap
			for g: Dictionary in [a, b]:
				reach += absf(axis.dot(Vector2(cos(g.yaw), -sin(g.yaw)))) * g.size.x / 2 + absf(axis.dot(Vector2(sin(g.yaw), cos(g.yaw)))) * g.size.y / 2
			if absf(axis.dot(b.at - a.at)) > reach:
				return true
	return false


## Ground every building of the skyline keeps, fins, bands and annexes included: centre, size and heading.
static func far_grounds() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b in outskirts():
		out.append(_block_ground(b))
	for t in towers():
		out.append(t.ground)
	return out


static func _block_ground(b: Dictionary) -> Dictionary:
	return {"at": b.at, "size": Vector2(b.size.x + 0.4, b.size.z + 0.8), "yaw": b.yaw}


## Mid-rise blocks between the last street and the towers: position, size (x, height, z) and heading.
## One that would share ground with an earlier block moves out along its heading until it stands clear.
static func outskirts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = CityLayout.SEED + 33
	for i in 84:
		var a := lerpf(-PI - 0.42, 0.42, (i + rng.randf_range(0.2, 0.8)) / 84.0)
		var dir := Vector2(cos(a), sin(a))
		var rim := minf(141.0 / maxf(absf(dir.x), 0.01), 101.0 / maxf(absf(dir.y), 0.01))
		var reach := rim + (i % 3) * 13.0 + rng.randf_range(0.0, 5.0)
		var size := Vector3(rng.randf_range(12.0, 19.0), rng.randi_range(6, 10) * 3.4, rng.randf_range(10.0, 14.0))
		if not _block_site(dir * reach):
			continue
		var block := {"at": dir * reach, "size": size, "yaw": 0.0 if absf(dir.y) > 0.6 else PI / 2, "tint": rng.randi() % 6}
		for back in 6:
			block.at = dir * (reach + back * 8.0)
			var ground := _block_ground(block)
			if _block_site(block.at) and out.all(func(other: Dictionary) -> bool: return apart(ground, _block_ground(other))):
				out.append(block)
				break
	return out


## The shrine hill, the viaduct, the cable line and the bay stay free of blocks.
static func _block_site(p: Vector2) -> bool:
	var line := Geometry2D.get_closest_point_to_segment(p, Vector2(-34, -72), Vector2(-66, -106))
	return not (Rect2(-14, -140, 68, 80).has_point(p) or absf(p.x - CityRail.LINE_X) < 18.0 and p.y < -60.0 or line.distance_to(p) < 17.0 or p.y > 62.0)


## Towers on the slopes: number in the row (it picks their dress), position, width, height, depth, heading and
## the ground they keep. One that would stand in a block of the outskirts or in an earlier tower moves further
## up the slope until it stands clear.
static func towers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var grounds: Array[Dictionary] = []
	for b in outskirts():
		grounds.append(_block_ground(b))
	var rng := RandomNumberGenerator.new()
	rng.seed = CityLayout.SEED + 21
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
		# A gap in the towers lets the summit close the canal's vista.
		if absf(a - RANGE_PEAK) < 0.13:
			continue
		var yaw := roundf(a / 0.4) * 0.4
		for back in 6:
			p = Vector2(cos(a) * 1.05, sin(a)) * (far + back * 12.0)
			# A third of them carry an annex on one side; the others only fins and bands a little proud of the walls.
			var ground := {"at": p, "size": Vector2(w + 1.2, d + 1.4), "yaw": yaw}
			if i % 3 == 0:
				ground = {"at": p + Vector2(cos(yaw), -sin(yaw)) * (w * 0.185 - 0.125), "size": Vector2(w * 1.37 + 0.25, d + 1.4), "yaw": yaw}
			if grounds.all(func(other: Dictionary) -> bool: return apart(ground, other)):
				grounds.append(ground)
				out.append({"i": i, "at": p, "w": w, "h": h, "d": d, "yaw": yaw, "ground": ground})
				break
	return out


## Towers on the slopes and mid-rise blocks before them: they close the street axes and fade into haze.
func uptown(k: CityMesh) -> void:
	var tints: Array[Color] = [Color("bcc4c6"), Color("cdc6ba"), Color("a3b2ba"), Color("c2bab0")]
	var deep: Array[Color] = [Color("7d95a6"), Color("a98d78"), Color("6f8c9c"), Color("8d8f9c")]
	var signs: Array[Color] = [Color("ff7a5c"), Color("35c6cf"), Color("ffb83d"), Color("f2f6f4"), Color("d9608f")]
	for tower in towers():
		var i: int = tower.i
		var w: float = tower.w
		var h: float = tower.h
		var d: float = tower.d
		var t := Transform3D(Basis(Vector3.UP, tower.yaw), Vector3(tower.at.x, CityLayout.hill_y(tower.at) - 5.0, tower.at.y))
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


## Height of the snowy range far inland, by heading. Its twin summit closes the canal's vista.
static func _range(a: float) -> float:
	var land := smoothstep(0.35, -0.25, sin(a))
	var h := 84.0 + 16.0 * sin(a * 5.0 + 0.6) + 9.0 * sin(a * 13.0 + 1.9)
	for peak: Vector3 in [Vector3(RANGE_PEAK, 0.36, 92.0), Vector3(RANGE_PEAK - 0.045, 0.12, 44.0), Vector3(RANGE_PEAK + 0.085, 0.085, 36.0), Vector3(-1.66, 0.15, 44.0), Vector3(-2.17, 0.16, 46.0), Vector3(-2.86, 0.24, 58.0), Vector3(-0.30, 0.24, 62.0), Vector3(-0.72, 0.15, 34.0)]:
		var off := absf(angle_difference(a, peak.x)) / peak.y
		h += peak.z * pow(maxf(1.0 - off, 0.0), 1.35)
	return (h + 3.5 * sin(a * 47.0) + 3.0 * sin(a * 131.0)) * land


## Unlit backdrop within the game camera's 700 m: a snowy range and hazy ridges before it.
func backdrop(k: CityMesh) -> void:
	var haze := CityMaterials.HAZE
	var steps := 400
	for i in steps:
		var a := TAU * i / steps
		var b := TAU * (i + 1) / steps
		var h0 := _range(a)
		var h1 := _range(b)
		if maxf(h0, h1) < 1.0:
			continue
		var p := Vector3(cos(a), 0, sin(a)) * 470.0
		var q := Vector3(cos(b), 0, sin(b)) * 470.0
		# Slopes that climb towards the sun stay pale, the others keep a flat blue shade.
		var bright := (h1 < h0) != (i % 7 == 2)
		var rock := Color("8ab8dc") if bright else Color("80b0d7")
		var snow := Color("eef7fc") if bright else Color("c6dff0")
		k.quad2(p, q, q + Vector3(0, h1, 0), p + Vector3(0, h0, 0), haze, rock)
		var s0 := 142.0 + 15.0 * absf(sin(i * 1.9)) + (6.0 if i % 3 == 0 else -5.0)
		var s1 := 142.0 + 15.0 * absf(sin((i + 1) * 1.9)) + (6.0 if (i + 1) % 3 == 0 else -5.0)
		if h0 > s0 or h1 > s1:
			var near := Vector3(0.997, 1.0, 0.997)
			k.quad(p * near + Vector3(0, minf(s0, h0), 0), q * near + Vector3(0, minf(s1, h1), 0), q * near + Vector3(0, h1, 0), p * near + Vector3(0, h0, 0), snow)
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


## Square of cut slabs divided by courses of small pavers: a tall face size tells SLAB to draw them.
func _banded(c: Color) -> CityMesh:
	var k := _flat(c, CityMesh.SLAB)
	for i in 4:
		k.sizes[i] = Vector2(2.0, 8.0)
	return k


func _checker(v: int) -> CityMesh:
	var k := CityMesh.new()
	k.kind = CityMesh.PAVE
	for i in 4:
		var x := -1.0 + (i % 2)
		var z := -1.0 + int(i / 2)
		var c := Color("c2bbb0") if (i % 2 + int(i / 2)) % 2 == 0 else Color("a08d82")
		k.quad(Vector3(x, 0, z + 1), Vector3(x + 1, 0, z + 1), Vector3(x + 1, 0, z), Vector3(x, 0, z), CityMesh.shade(c, (v - 1.5) * 0.03))
	return k
