class_name CityLandmarks
extends RefCounted
## One-off structures: lighthouse clock, duel arena, shrine, cable car, arcade, bridges, cranes.

const INK := Color("2f2730")
const CREAM := Color("fdf3dc")
const BRASS := Color("d9a854")
const STONE := Color("c6c3c0")
const WOOD := Color("7a4f38")
const VERMILION := Color("e2543b")
const INDIGO := Color("3f5a78")
const TEAL := Color("2f8f98")
const PAVING := Color("a5a19a")


## Radius of the stone foot the clock tower stands on, and its stair: where each step begins, from the landing
## at the door down to the ground, and how much each one rises.
const LIGHTHOUSE_FOOT := 11.0
const LIGHTHOUSE_STEPS: Array[float] = [-8.0, -9.7, -10.08, -10.45, -10.8, -11.15]
const LIGHTHOUSE_RISE := 0.324
const SHRINE_STEPS := 60


## Clock tower head; `dials` receives the faces, drawn with a glowing material.
static func lighthouse(k: CityMesh, dials: CityMesh) -> void:
	var t := Transform3D(Basis(), CityLayout.LIGHTHOUSE)
	# The lower tier ends just under the third step, so the stair lies on it instead of drowning in it.
	k.cylinder(t, LIGHTHOUSE_FOOT, 10.2, 0.96, 24, CityMesh.shade(STONE, -0.1), true, STONE)
	k.cylinder(t.translated(Vector3(0, 0.96, 0)), 9.2, 8.8, 0.64, 24, STONE)
	for i in 5:
		var y := 1.6 + i * 6.0
		var r0 := 7.0 - i * 0.62
		var c := CREAM if i % 2 == 0 else TEAL
		k.cylinder(t.translated(Vector3(0, y, 0)), r0, r0 - 0.62, 6.0, 20, CityMesh.shade(c, -0.12), false, c)
		k.cylinder(t.translated(Vector3(0, y + 5.8, 0)), r0 - 0.4, r0 - 0.4, 0.35, 20, BRASS)
		k.under(t.translated(Vector3(0, y + 5.8, 0)), r0 - 0.4, BRASS, 20)
		if i > 0:
			for q in 4:
				var a := PI / 4 + q * PI / 2 + i * 0.4
				# The top row sits lower and leaves the wall above it to the clockwork.
				var w := t * Transform3D(Basis(Vector3.UP, a), Vector3(-sin(a), 0, -cos(a)) * (r0 - 0.2) + Vector3(0, y + (0.6 if i == 4 else 2.0), 0))
				k.box(w, 0, 0, 0, 1.3, 2.3, 0.5, INK)
				k.glass(w * Vector3(0.45, 0.2, -0.27), w * Vector3(-0.45, 0.2, -0.27), w * Vector3(-0.45, 2.0, -0.27), w * Vector3(0.45, 2.0, -0.27))
	# Entrance porch facing the town (north).
	var door := t.translated(Vector3(0, 1.6, -6.9))
	k.box(door, 0, 0, 0, 4.4, 4.6, 2.2, CREAM)
	k.box(door, 0, 4.6, 0, 5.2, 0.4, 3.0, INDIGO)
	k.box(door, 0, 5.0, 0, 3.6, 0.4, 2.2, INDIGO)
	k.box(door, 0, 0.2, -1.1, 2.6, 3.4, 0.2, WOOD)
	k.box(door, 0, 0.2, -1.22, 0.1, 3.3, 0.1, INK)
	k.gear(door.translated(Vector3(0, 2.2, -1.35)), 0.85, 8, 0.12, BRASS, CREAM)
	k.box(door, 0, 0, -1.35, 3.0, 0.2, 0.5, STONE)
	# Five even steps up to a landing before the sill, each one further out than the slope of the plinth.
	var pale := CityMesh.shade(STONE, 0.1)
	var fronts := LIGHTHOUSE_STEPS
	for i in 5:
		k.box(t, 0, 0, (fronts[i] + fronts[i + 1]) * 0.5, 5.0, (5 - i) * LIGHTHOUSE_RISE, fronts[i] - fronts[i + 1], pale)
	# Sloped cheeks close both ends of the stair.
	for s: float in [-1.0, 1.0]:
		var a := s * 2.48
		var b := s * 2.86
		var rim: Array[Vector2] = [Vector2(-9.0, 1.9), Vector2(-9.7, 1.9), Vector2(-11.25, 0.55), Vector2(-11.25, 0.0)] # z, y
		for x: float in [a, b]:
			var out := Vector3(signf(x) * (1.0 if x == b else -1.0), 0, 0)
			_face(k, t * Vector3(x, 0, -9.0), t * Vector3(x, 0, -9.7), t * Vector3(x, 1.9, -9.7), t * Vector3(x, 1.9, -9.0), out, pale)
			_face(k, t * Vector3(x, 0, -9.7), t * Vector3(x, 0, -11.25), t * Vector3(x, 0.55, -11.25), t * Vector3(x, 1.9, -9.7), out, pale)
		for i in 3:
			var p := rim[i]
			var q := rim[i + 1]
			_face(k, t * Vector3(a, p.y, p.x), t * Vector3(b, p.y, p.x), t * Vector3(b, q.y, q.x), t * Vector3(a, q.y, q.x), Vector3(0, 1, -1), CityMesh.shade(STONE, 0.2))
		_face(k, t * Vector3(a, 0, -9.0), t * Vector3(b, 0, -9.0), t * Vector3(b, 1.9, -9.0), t * Vector3(a, 1.9, -9.0), Vector3.BACK, pale)
	_lighthouse_finish(k, t)
	# Clock house with one dial per side and exposed clockwork below.
	var top := t.translated(Vector3(0, 31.4, 0)) * Transform3D(Basis(Vector3.UP, PI / 4), Vector3.ZERO)
	k.box(top, 0, 0, 0, 13.4, 0.8, 13.4, WOOD)
	k.box(top, 0, 0.8, 0, 12.4, 12.6, 12.4, CREAM)
	for x: float in [-6.2, 6.2]:
		for z: float in [-6.2, 6.2]:
			k.box(top, x, 0.4, z, 1.1, 13.4, 1.1, INDIGO)
	k.box(top, 0, 13.4, 0, 14.4, 0.7, 14.4, INDIGO)
	k.box(top, 0, 14.1, 0, 12.6, 0.5, 12.6, BRASS)
	for q in 4:
		var face := top * Transform3D(Basis(Vector3.UP, q * PI / 2), Vector3.ZERO)
		_dial(k, dials, face.translated_local(Vector3(0, 7.1, -6.25)), 5.5)
		_clockwork(k, face)
	# Lantern room and roof.
	var lamp := t.translated(Vector3(0, 46.0, 0))
	k.cylinder(lamp, 4.6, 4.6, 0.4, 16, INK)
	k.cylinder(lamp.translated(Vector3(0, 0.4, 0)), 3.0, 3.0, 4.2, 12, Color("ffd97a"), true, Color("fff3c2"))
	for i in 12:
		var a := TAU * i / 12
		var p := Vector3(cos(a), 0, sin(a))
		k.strut(lamp * (p * 3.05), lamp * (p * 3.05 + Vector3(0, 4.7, 0)), 0.2, 0.2, INK)
		k.strut(lamp * (p * 4.4 + Vector3(0, 0.3, 0)), lamp * (p * 4.4 + Vector3(0, 1.5, 0)), 0.12, 0.12, INK)
		var b := TAU * (i + 1) / 12
		k.strut(lamp * (p * 4.4 + Vector3(0, 1.5, 0)), lamp * (Vector3(cos(b), 0, sin(b)) * 4.4 + Vector3(0, 1.5, 0)), 0.14, 0.14, BRASS)
	k.cylinder(lamp.translated(Vector3(0, 4.7, 0)), 4.3, 2.2, 1.9, 16, CityMesh.shade(VERMILION, -0.1), false, VERMILION)
	k.under(lamp.translated(Vector3(0, 4.7, 0)), 4.3, CityMesh.shade(VERMILION, -0.1), 16)
	k.cylinder(lamp.translated(Vector3(0, 6.6, 0)), 2.2, 0.3, 2.6, 16, VERMILION, true, Color("f58f6c"))
	k.wind_key(lamp.translated(Vector3(0, 9.0, 0)) * Transform3D(Basis(Vector3.UP, PI / 4), Vector3.ZERO), 5.6, BRASS)


## Three meshed gears under one side of the clock house, clear of its floor and of the windows below. Each turns
## on an axle let into the tower and carried by a hanger from the floor.
static func _clockwork(k: CityMesh, face: Transform3D) -> void:
	var at: Array[Vector2] = [Vector2(-2.05, -1.42), Vector2(0.05, -1.15), Vector2(2.01, -1.3)]
	var radius: Array[float] = [1.3, 0.95, 1.15]
	var teeth: Array[int] = [11, 8, 10]
	var tint: Array[Color] = [BRASS, CityMesh.shade(BRASS, -0.25), Color("c9774a")]
	var phase := 0.0
	for i in 3:
		if i > 0:
			# Turned so that a tooth of one gear faces a gap of the other.
			var toward := (at[i] - at[i - 1]).angle()
			phase = toward + PI - (1.0 - (toward - phase) * teeth[i - 1] / TAU) * TAU / teeth[i]
		var c := Vector3(at[i].x, at[i].y, 0)
		k.gear(face.translated_local(c + Vector3(0, 0, -5.0)), radius[i], teeth[i], 0.5, tint[i], CREAM, phase, phase + TAU)
		var axle := face * Transform3D(Basis(Vector3.RIGHT, -PI / 2), c)
		var hub := axle.translated_local(Vector3(0, 4.75, 0))
		for half: Transform3D in [hub, hub * Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO)]:
			k.cylinder(half, radius[i] * 0.47, radius[i] * 0.45, 0.33, 12, INDIGO)
		k.cylinder(axle.translated_local(Vector3(0, 3.0, 0)), 0.17, 0.17, 2.2, 8, INK)
		k.box(face, c.x, c.y - 0.24, -4.28, 0.36, 0.3 - c.y, 0.2, INDIGO)


## Dial stopped at 11:11. Clockwise from the viewer means towards local -X.
static func _dial(k: CityMesh, dials: CityMesh, t: Transform3D, r: float) -> void:
	var n := 36
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var pa := Vector3(-sin(a), cos(a), 0)
		var pb := Vector3(-sin(b), cos(b), 0)
		var z := Vector3(0, 0, -0.1)
		dials.tri(t * z, t * (pa * r * 0.92 + z), t * (pb * r * 0.92 + z), Color("fff6dc"))
		k.strut(t * (pa * r), t * (pb * r), 0.5, 0.7, BRASS, t.basis.z)
		k.strut(t * (pa * r * 0.87 + z * 1.7), t * (pb * r * 0.87 + z * 1.7), 0.05, 0.1, INDIGO, t.basis.z)
	for i in 60:
		var a := TAU * i / 60
		var p := Vector3(-sin(a), cos(a), 0)
		var big := i % 5 == 0
		k.strut(t * (p * r * (0.68 if big else 0.8) + Vector3(0, 0, -0.16)), t * (p * r * 0.86 + Vector3(0, 0, -0.16)), 0.08, 0.32 if big else 0.1, INK, t.basis.z)
	for hand: Array in [[deg_to_rad(335.5), 0.5, 0.52], [deg_to_rad(66.0), 0.8, 0.34]]:
		var p := Vector3(-sin(hand[0]), cos(hand[0]), 0)
		var z := Vector3(0, 0, -0.3 if hand[1] < 0.6 else -0.42)
		k.strut(t * (z - p * r * 0.16), t * (p * r * hand[1] + z), 0.1, hand[2], INK, t.basis.z)
		k.strut(t * (z + p * r * hand[1] * 0.55), t * (p * r * hand[1] * 0.8 + z), 0.14, hand[2] * 2.0, VERMILION, t.basis.z)
	k.gear(t.translated_local(Vector3(0, 0, -0.55)), 0.7, 8, 0.2, BRASS, CREAM)


## Radius of the lowest storey of the clock tower at a height above the grass.
static func _lighthouse_r(y: float) -> float:
	return 7.0 - 0.62 * (y - 1.6) / 6.0


## Everything a passer-by sees from close up. Nearly all of it is fine trim, which neither collides nor shows from afar,
## so the plain drums and boxes behind it stay the shape of the tower. Windows, hatch and pipes stand clear of the
## door and are drawn at any distance, or the wall would visibly lose them.
static func _lighthouse_finish(k: CityMesh, t: Transform3D) -> void:
	var f := k.fine()
	_lighthouse_foot(k, f, t)
	_lighthouse_courses(k, f, t)
	for i: int in [2, 7, 12, 17]:
		_lighthouse_window(k, _drum_face(t, 20, i, 3.55))
	_lighthouse_hatch(k, _drum_face(t, 20, 9, 1.62))
	_lighthouse_gear(k, f, t)
	_lighthouse_stair(k, f, t)
	_lighthouse_porch(k, f, t.translated(Vector3(0, 1.6, -6.9)))
	_lighthouse_door(k, f, t.translated(Vector3(0, 1.6, -6.9)))


## Part of side `i` of a drum, from `u0` to `u1` along it, shaded round like the drum itself.
static func _drum_stone(k: CityMesh, t: Transform3D, sides: int, i: int, u0: float, u1: float, low: Vector2, high: Vector2, col: Color, top: Color) -> void:
	var a := TAU * i / sides
	var b := TAU * (i + 1) / sides
	var da := Vector3(cos(a), 0, sin(a))
	var db := Vector3(cos(b), 0, sin(b))
	var p := da.lerp(db, u0)
	var q := da.lerp(db, u1)
	var lean := Vector3.UP * (low.x - high.x) / maxf(high.y - low.y, 0.01)
	var np := (t.basis * (p.normalized() + lean)).normalized()
	var nq := (t.basis * (q.normalized() + lean)).normalized()
	k.quad_n([t * (q * low.x + Vector3.UP * low.y), t * (p * low.x + Vector3.UP * low.y), t * (p * high.x + Vector3.UP * high.y), t * (q * high.x + Vector3.UP * high.y)],
		[nq, np, np, nq], [col, col, top, top], Vector2(p.distance_to(q) * low.x, Vector2(low.x, low.y).distance_to(high)))


## Level flagstone on side `i` of a drum, between two radii.
static func _drum_flag(k: CityMesh, t: Transform3D, sides: int, i: int, inner: float, outer: float, y: float, col: Color) -> void:
	var a := TAU * i / sides
	var b := TAU * (i + 1) / sides
	var da := Vector3(cos(a), 0, sin(a))
	var db := Vector3(cos(b), 0, sin(b))
	var up := Vector3.UP * y
	_face(k, t * (da * inner + up), t * (db * inner + up), t * (db * outer + up), t * (da * outer + up), Vector3.UP, col)


## Frame on the middle of side `i` of the lowest storey, leaning with the wall; it looks out along -Z.
static func _drum_face(t: Transform3D, sides: int, i: int, y: float) -> Transform3D:
	var a := TAU * (i + 0.5) / sides
	var out := Vector3(cos(a), 0, sin(a))
	var up := (Vector3.UP - out * 0.62 / 6.0).normalized()
	var back := up.cross(Vector3(-out.z, 0, out.x)).normalized()
	if back.dot(out) > 0.0:
		back = -back
	return t * Transform3D(Basis(up.cross(back), up, back), out * _lighthouse_r(y) * cos(PI / sides) + Vector3.UP * y)


## Tone of one stone among its neighbours: four steps, never the same twice in a row.
static func _stone_tone(i: int) -> float:
	return [-0.02, -0.13, 0.08, -0.07, 0.03, -0.17, -0.04][posmod(i * 5 + i / 7, 7)]


## Rain marks under something that sticks out of a wall.
static func _streak(k: CityMesh, f: Transform3D, x: float, y: float, w: float, h: float, z: float, amount := 0.45) -> void:
	k.drip(f * Vector3(x + w / 2, y - h, z), f * Vector3(x - w / 2, y - h, z), f * Vector3(x - w / 2, y, z), f * Vector3(x + w / 2, y, z), amount)


## Flat irregular patch of lichen on a stone.
static func _lichen(k: CityMesh, at: Vector3, right: Vector3, up: Vector3, r: float, seed_id: int, col: Color) -> void:
	var was := k.kind
	k.kind = CityMesh.PLAIN
	var rim: Array[Vector3] = []
	for i in 7:
		var a := TAU * i / 7
		var reach := r * (0.7 + 0.45 * absf(sin(seed_id * 2.3 + i * 1.9)))
		rim.append(at + right * cos(a) * reach * 1.35 + up * sin(a) * reach)
	for i in 7:
		k.tri(at, rim[i], rim[(i + 1) % 7], col)
	k.kind = was


## Ring of `n` flat-sided pieces, `w` thick, standing off a wall; the side towards the wall is left out.
static func _hoop(k: CityMesh, f: Transform3D, c: Vector3, r: float, w: float, n: int, cols: Array[Color]) -> void:
	var deep := Vector3(0, 0, w)
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var da := Vector3(cos(a), sin(a), 0)
		var db := Vector3(cos(b), sin(b), 0)
		var at := c - deep / 2
		var pa := at + da * (r - w / 2)
		var pb := at + db * (r - w / 2)
		var qa := at + da * (r + w / 2)
		var qb := at + db * (r + w / 2)
		var col := cols[i % cols.size()]
		# Inked along the rims only: with a stroke at every joint a thin ring falls to pieces.
		k.quad(f * pa, f * pb, f * qb, f * qa, col)
		k._rims_only()
		k.quad(f * qa, f * qb, f * (qb + deep), f * (qa + deep), col)
		k._rims_only()
		k.quad(f * pb, f * pa, f * (pa + deep), f * (pb + deep), col)
		k._rims_only()


## Dressed stone over both tiers of the foot: a skirting, courses that break joint, a moulded edge and flags on top.
static func _lighthouse_foot(k: CityMesh, f: CityMesh, t: Transform3D) -> void:
	var damp := STONE.lerp(Color("77805f"), 0.34)
	for i in 24:
		if i == 17 or i == 18: # under the stair
			continue
		for tier: Array in [[Vector2(11.0, 0.0), Vector2(10.2, 0.96), 2, 0.2], [Vector2(9.2, 0.96), Vector2(8.8, 1.6), 1, 0.1]]:
			var low: Vector2 = tier[0]
			var high: Vector2 = tier[1]
			var rows: int = tier[2]
			var skirt: float = tier[3]
			var edge := 1.0 - 0.15 / (high.y - low.y)
			var proud := Vector2(0.03, 0.0)
			_drum_stone(f, t, 24, i, 0, 1, low + proud * 2.0, low.lerp(high, skirt) + proud * 2.0, CityMesh.shade(damp, -0.2), CityMesh.shade(damp, -0.08))
			for row in rows:
				var a := low.lerp(high, lerpf(skirt, edge, float(row) / rows)) + proud
				var b := low.lerp(high, lerpf(skirt, edge, float(row + 1) / rows)) + proud
				var cuts: Array[float] = [0.0, 0.5, 1.0]
				if (i + row) % 2:
					cuts = [0.0, 0.27, 0.76, 1.0]
				for s in cuts.size() - 1:
					var tone := CityMesh.shade(STONE, _stone_tone(i * 3 + row * 11 + s))
					_drum_stone(f, t, 24, i, cuts[s], cuts[s + 1], a, b, tone.lerp(damp, 0.45) if row == 0 else tone, tone)
			var lip := low.lerp(high, edge)
			_drum_stone(f, t, 24, i, 0, 1, Vector2(high.x + 0.1, lip.y), Vector2(high.x + 0.1, high.y + 0.012), CityMesh.shade(STONE, 0.12), CityMesh.shade(STONE, 0.3))
			# The moulding throws a short shade on the course under it.
			var under := low.lerp(high, edge - 0.16)
			var d0 := Vector3(cos(TAU * i / 24), 0, sin(TAU * i / 24))
			var d1 := Vector3(cos(TAU * (i + 1) / 24), 0, sin(TAU * (i + 1) / 24))
			k.dim(t * (d1 * (under.x + 0.045) + Vector3.UP * under.y), t * (d0 * (under.x + 0.045) + Vector3.UP * under.y), t * (d0 * (lip.x + 0.045) + Vector3.UP * lip.y), t * (d1 * (lip.x + 0.045) + Vector3.UP * lip.y), 0.05, 0.6)
		_drum_flag(f, t, 24, i, 9.2, 10.3, 0.972, CityMesh.shade(STONE, 0.1 + _stone_tone(i)))
		_drum_flag(f, t, 24, i, 7.9, 8.9, 1.612, CityMesh.shade(STONE, 0.1 + _stone_tone(i + 3)))
		_drum_flag(f, t, 24, i, 6.9, 7.9, 1.612, CityMesh.shade(STONE, _stone_tone(i + 5)))
		# Dust and damp sit in the corner of each ledge.
		for ledge: Vector3 in [Vector3(9.22, 9.6, 0.985), Vector3(7.0, 7.45, 1.625)]:
			var d0 := Vector3(cos(TAU * i / 24), 0, sin(TAU * i / 24))
			var d1 := Vector3(cos(TAU * (i + 1) / 24), 0, sin(TAU * (i + 1) / 24))
			var up := Vector3.UP * ledge.z
			k.dim(t * (d1 * ledge.y + up), t * (d0 * ledge.y + up), t * (d0 * ledge.x + up), t * (d1 * ledge.x + up), 0.0, 0.5)
	# Lichen on the side of the open sea, in clusters close to the tone of the stone.
	var tints: Array[Color] = [STONE.lerp(Color("8f8f5c"), 0.6), STONE.lerp(Color("7f8a64"), 0.65), STONE.lerp(Color("a8a070"), 0.6)]
	for i in 21:
		var side := 1 + (i / 3) * 5 / 3
		var a := TAU * (side + 0.2 + 0.4 * fposmod((i / 3) * 0.37, 1.0) + 0.09 * (i % 3)) / 24
		var mid := TAU * (side + 0.5) / 24
		var y := 0.26 + 0.3 * fposmod((i / 3) * 0.62, 1.0) + 0.1 * (i % 2)
		var normal := (Vector3(cos(mid), 0, sin(mid)) + Vector3.UP * 0.8 / 0.96).normalized()
		var right := Vector3.UP.cross(normal).normalized()
		# A flat side lies nearer to the axis than its corners.
		var reach := (11.0 - 0.8 * y / 0.96) * cos(PI / 24) / cos(a - mid)
		_lichen(f, t * (Vector3(cos(a), 0, sin(a)) * reach + Vector3.UP * y + normal * 0.036), right, normal.cross(right), [0.13, 0.08, 0.05][i % 3], i, tints[i % 3])


## The wall of the lowest storey: a stone dado with a moulding, limewashed blocks above it and a riveted iron band.
static func _lighthouse_courses(k: CityMesh, f: CityMesh, t: Transform3D) -> void:
	var rows := 6
	for i in 20:
		if i == 14 or i == 15: # behind the porch
			continue
		var cuts: Array[float] = [0.0, 0.5, 1.0]
		for s in 2:
			var tone := CityMesh.shade(STONE, _stone_tone(i * 2 + s) - 0.05)
			_drum_stone(f, t, 20, i, cuts[s], cuts[s + 1], Vector2(_lighthouse_r(1.6) + 0.09, 1.6), Vector2(_lighthouse_r(2.25) + 0.09, 2.25), CityMesh.shade(tone, -0.16), tone)
		var r := _lighthouse_r(2.25)
		_drum_stone(f, t, 20, i, 0, 1, Vector2(r + 0.15, 2.25), Vector2(r + 0.15, 2.36), STONE, CityMesh.shade(STONE, 0.15))
		_drum_stone(f, t, 20, i, 0, 1, Vector2(r + 0.15, 2.36), Vector2(r + 0.01, 2.43), CityMesh.shade(STONE, 0.25), CityMesh.shade(STONE, 0.25))
		for row in rows:
			var y0 := lerpf(2.4, 7.4, float(row) / rows)
			var y1 := lerpf(2.4, 7.4, float(row + 1) / rows)
			var split: Array[float] = [0.0, 1.0]
			if (i + row) % 2:
				split = [0.0, 0.5, 1.0]
			for s in split.size() - 1:
				var worn := _stone_tone(i * 3 + row * 5 + s) * 0.42
				var c := CityMesh.shade(CREAM, minf(worn, 0.0)).lerp(STONE, 0.24 * (1.0 - row / 5.0))
				_drum_stone(f, t, 20, i, split[s], split[s + 1], Vector2(_lighthouse_r(y0) + 0.02, y0), Vector2(_lighthouse_r(y1) + 0.02, y1), CityMesh.shade(c, -0.05), c)
		var face := _drum_face(t, 20, i, 7.4)
		_streak(k, face, 0, 0, 2.0, 0.5 + 0.7 * fposmod(i * 0.62, 1.0), -0.035, 0.3)
		if i == 9: # the hatch
			continue
		_drum_stone(f, t, 20, i, 0, 1, Vector2(_lighthouse_r(2.74) + 0.05, 2.74), Vector2(_lighthouse_r(2.9) + 0.05, 2.9), INDIGO, INDIGO)
		var band := _drum_face(t, 20, i, 2.74)
		for x: float in [-0.55, 0.55]:
			_plate(f, band, x - 0.04, x + 0.04, 0.04, 0.12, -0.06, BRASS, CityMesh.PAINT)
		_streak(k, band, 0, 0, 1.9, 0.24, -0.04, 0.4)


## Small window with a stone frame, a sill and a pair of louvred shutters laid back against the wall.
static func _lighthouse_window(k: CityMesh, w: Transform3D) -> void:
	var pale := CityMesh.shade(STONE, 0.16)
	k.glass(w * Vector3(0.4, 0, -0.05), w * Vector3(-0.4, 0, -0.05), w * Vector3(-0.4, 1.4, -0.05), w * Vector3(0.4, 1.4, -0.05))
	for s: float in [-1.0, 1.0]:
		k.trim_box(w, s * 0.48, 0, -0.1, 0.16, 1.4, 0.2, pale)
		k.trim_box(w, s * 0.8, -0.02, -0.06, 0.42, 1.46, 0.08, CityMesh.shade(TEAL, -0.12))
		for i in 4:
			_plate(k, w, s * 0.8 - 0.15, s * 0.8 + 0.15, 0.1 + i * 0.32, 0.3 + i * 0.32, -0.105, CityMesh.shade(TEAL, 0.12), CityMesh.PAINT)
	k.trim_box(w, 0, 0, -0.07, 0.05, 1.4, 0.06, CREAM)
	k.trim_box(w, 0, 0.88, -0.07, 0.8, 0.05, 0.06, CREAM)
	k.trim_box(w, 0, 1.4, -0.11, 1.2, 0.2, 0.22, pale)
	k.trim_box(w, 0, 1.38, -0.12, 0.2, 0.28, 0.24, CityMesh.shade(STONE, 0.32))
	k.trim_box(w, 0, -0.14, -0.12, 1.24, 0.14, 0.24, pale)
	# Shade of the lintel on the panes, and what the sill lets run down the wall.
	k.dim(w * Vector3(0.4, 0.95, -0.105), w * Vector3(-0.4, 0.95, -0.105), w * Vector3(-0.4, 1.4, -0.105), w * Vector3(0.4, 1.4, -0.105), 0.1, 0.7)
	_streak(k, w, 0, -0.14, 1.2, 0.5, -0.035)


## Iron service hatch with a hand wheel, on the side away from the door.
static func _lighthouse_hatch(k: CityMesh, w: Transform3D) -> void:
	var pale := CityMesh.shade(STONE, 0.1)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			k.trim_box(w, s * 0.68, i * 0.5, -0.1, 0.26 if i % 2 else 0.34, 0.5, 0.2, CityMesh.shade(pale, _stone_tone(i + int(s))))
	k.trim_box(w, 0, 2.0, -0.11, 1.7, 0.24, 0.22, pale)
	k.kind = CityMesh.METAL
	k.trim_box(w, 0, 0.1, -0.07, 1.04, 1.9, 0.12, INDIGO)
	k.kind = CityMesh.PAINT
	for y: float in [0.45, 1.6]:
		k.trim_box(w, -0.2, y, -0.145, 0.62, 0.09, 0.03, INK)
	for i in 3:
		for s: float in [-1.0, 1.0]:
			k.trim_box(w, s * 0.46, 0.22 + i * 0.8, -0.14, 0.05, 0.05, 0.03, BRASS)
	_hoop(k, w, Vector3(0.12, 1.12, -0.19), 0.2, 0.045, 8, [VERMILION])
	for a: float in [0.4, 0.4 + PI / 2]:
		var d := Vector3(cos(a), sin(a), 0) * 0.2
		k.strut(w * (Vector3(0.12, 1.12, -0.18) - d), w * (Vector3(0.12, 1.12, -0.18) + d), 0.04, 0.03, VERMILION, w.basis.z)
	_streak(k, w, 0, 2.0, 0.9, 0.5, -0.137, 0.4)


## What hangs on the wall: rain pipes, a life ring with its line, mooring rings and the board of the tides.
static func _lighthouse_gear(k: CityMesh, f: CityMesh, t: Transform3D) -> void:
	for corner: int in [11, 19]:
		var a := TAU * corner / 20
		var out := Vector3(cos(a), 0, sin(a))
		var head := t * (out * (_lighthouse_r(7.0) + 0.13) + Vector3.UP * 7.0)
		var foot := t * (out * (_lighthouse_r(1.9) + 0.18) + Vector3.UP * 1.9)
		var side := Vector3(-out.z, 0, out.x)
		k.strut(foot, head, 0.13, 0.13, CityMesh.shade(TEAL, -0.2), side)
		k.beam(Transform3D(Basis(side, Vector3.UP, -out), head + Vector3.UP * 0.1), Vector3(0.34, 0.3, 0.24), CityMesh.shade(TEAL, -0.1))
		k.strut(foot + Vector3.UP * 0.03, foot + out * 0.1 - Vector3.UP * 0.2, 0.14, 0.14, CityMesh.shade(TEAL, -0.2), side)
		for y: float in [2.6, 4.2, 5.8]:
			k.beam(Transform3D(Basis(side, Vector3.UP, -out), t * (out * (_lighthouse_r(y) + 0.12) + Vector3.UP * y)), Vector3(0.26, 0.07, 0.18), BRASS)
	for i: int in [4, 11, 18]:
		var w := _drum_face(t, 20, i, 1.95)
		f.trim_box(w, 0, 0.0, -0.11, 0.2, 0.2, 0.05, INK)
		_hoop(f, w, Vector3(0, -0.06, -0.17), 0.14, 0.04, 6, [Color("6f7378")])
		_streak(k, w, 0, -0.1, 0.3, 0.24, -0.1, 0.7)
	var ring := _drum_face(t, 20, 13, 3.75)
	f.trim_box(ring, 0, -0.62, -0.04, 1.1, 1.24, 0.06, CityMesh.shade(TEAL, -0.1))
	f.trim_box(ring, 0, 0.62, -0.08, 1.2, 0.08, 0.16, BRASS)
	_hoop(f, ring, Vector3(0, 0, -0.14), 0.36, 0.15, 12, [VERMILION, VERMILION, CREAM])
	var board := _drum_face(t, 20, 16, 3.2)
	f.trim_box(board, 0, 0, -0.05, 1.0, 1.3, 0.08, INDIGO)
	f.trim_box(board, 0, 1.3, -0.09, 1.12, 0.09, 0.18, BRASS)
	_plate(f, board, -0.42, 0.42, 0.08, 1.22, -0.095, CREAM)
	_plate(f, board, -0.42, 0.42, 1.0, 1.22, -0.1, TEAL)
	# Two weeks of tides, a column for each day against the mean level.
	for i in 12:
		var h := 0.2 * sin(i * 0.85)
		_plate(f, board, -0.37 + i * 0.064, -0.33 + i * 0.064, 0.7 + minf(h, 0.0), 0.71 + maxf(h, 0.0), -0.1, TEAL if h > 0.0 else VERMILION)
	for i in 3:
		_plate(f, board, -0.34, 0.2 - 0.12 * (i % 2), 0.17 + i * 0.09, 0.2 + i * 0.09, -0.1, INDIGO)


## Slabs and rounded noses on the steps, copings and brass rails on the cheeks, a mat before the door.
static func _lighthouse_stair(k: CityMesh, f: CityMesh, t: Transform3D) -> void:
	var fronts := LIGHTHOUSE_STEPS
	for i in 5:
		var top := (5 - i) * LIGHTHOUSE_RISE
		var front := fronts[i + 1]
		var back := fronts[i]
		var cuts: Array[float] = [-2.48, -0.95, 0.8, 2.48]
		if i % 2:
			cuts = [-2.48, -1.3, 0.35, 1.6, 2.48]
		for s in cuts.size() - 1:
			var tone := CityMesh.shade(STONE, 0.1 + _stone_tone(i * 4 + s) * 0.8)
			_face(f, t * Vector3(cuts[s], top - LIGHTHOUSE_RISE, front - 0.008), t * Vector3(cuts[s + 1], top - LIGHTHOUSE_RISE, front - 0.008), t * Vector3(cuts[s + 1], top - 0.07, front - 0.008), t * Vector3(cuts[s], top - 0.07, front - 0.008), Vector3.FORWARD, CityMesh.shade(tone, -0.08))
			if i > 0:
				_face(f, t * Vector3(cuts[s], top + 0.005, front), t * Vector3(cuts[s + 1], top + 0.005, front), t * Vector3(cuts[s + 1], top + 0.005, back), t * Vector3(cuts[s], top + 0.005, back), Vector3.UP, tone)
		# The nose is paler where feet have worn it, in the middle.
		for part: Vector3 in [Vector3(-1.79, 1.38, 0.12), Vector3(0, 2.2, 0.34), Vector3(1.79, 1.38, 0.12)]:
			f.trim_box(t, part.x, top - 0.07, front - 0.012, part.y, 0.078, 0.05, CityMesh.shade(STONE, part.z))
		k.dim(t * Vector3(2.48, top - 0.2, front - 0.014), t * Vector3(-2.48, top - 0.2, front - 0.014), t * Vector3(-2.48, top - 0.07, front - 0.014), t * Vector3(2.48, top - 0.07, front - 0.014), 0.0, 0.55)
	var deck := LIGHTHOUSE_RISE * 5
	for row in 2:
		for s in 4:
			var shift := 0.3 if row else 0.0
			var x0 := -2.48 if s == 0 else -2.48 + s * 1.24 - shift
			var x1 := 2.48 if s == 3 else -2.48 + (s + 1) * 1.24 - shift
			var z0 := -8.0 - row * 0.85
			_face(f, t * Vector3(x0, deck + 0.005, z0), t * Vector3(x1, deck + 0.005, z0), t * Vector3(x1, deck + 0.005, z0 - 0.85), t * Vector3(x0, deck + 0.005, z0 - 0.85), Vector3.UP, CityMesh.shade(STONE, 0.1 + _stone_tone(row * 4 + s) * 0.8))
	f.box(t, 0, deck, -8.95, 1.7, 0.02, 0.72, Color("5b4a4a"))
	for z: float in [-8.67, -9.23]:
		_face(f, t * Vector3(-0.78, deck + 0.023, z - 0.03), t * Vector3(0.78, deck + 0.023, z - 0.03), t * Vector3(0.78, deck + 0.023, z + 0.03), t * Vector3(-0.78, deck + 0.023, z + 0.03), Vector3.UP, BRASS)
	var mortar := CityMesh.shade(STONE, -0.42)
	var coping := CityMesh.shade(STONE, 0.24)
	for s: float in [-1.0, 1.0]:
		var x := s * 2.67
		f.strut(t * Vector3(x, 1.915, -8.96), t * Vector3(x, 1.915, -9.72), 0.48, 0.07, coping)
		f.strut(t * Vector3(x, 1.905, -9.7), t * Vector3(x, 0.555, -11.25), 0.48, 0.07, coping)
		f.box(t, x, 0, -11.27, 0.46, 0.1, 0.1, CityMesh.shade(STONE, -0.12))
		# Joints on the outer side of the cheek, each course ending where the slope cuts it.
		f.kind = CityMesh.PLAIN
		for y: float in [0.45, 0.9, 1.35]:
			var end := -9.7 - 1.55 * (1.9 - y) / 1.35 if y > 0.55 else -11.25
			var out := s * 2.866
			_face(f, t * Vector3(out, y, -9.0), t * Vector3(out, y, end), t * Vector3(out, y + 0.025, end), t * Vector3(out, y + 0.025, -9.0), Vector3(s, 0, 0), mortar)
			var z := -9.65 - 0.55 * fposmod(y * 3.3, 1.0)
			_face(f, t * Vector3(out, y - 0.45, z), t * Vector3(out, y - 0.45, z - 0.025), t * Vector3(out, y, z - 0.025), t * Vector3(out, y, z), Vector3(s, 0, 0), mortar)
		f.kind = CityMesh.PAINT
		var posts: Array[Vector2] = [Vector2(-9.15, 1.93), Vector2(-9.75, 1.88), Vector2(-10.45, 1.27), Vector2(-11.12, 0.69)] # z, y
		for i in 4:
			var p := posts[i]
			f.box(t, x, p.y, p.x, 0.07, 0.62, 0.07, INDIGO)
			if i < 3:
				f.strut(t * Vector3(x, p.y + 0.64, p.x), t * Vector3(x, posts[i + 1].y + 0.64, posts[i + 1].x), 0.09, 0.08, BRASS)
				f.strut(t * Vector3(x, p.y + 0.34, p.x), t * Vector3(x, posts[i + 1].y + 0.34, posts[i + 1].x), 0.04, 0.04, INDIGO)
		for end: int in [0, 3]:
			f.box(t, x, posts[end].y + 0.57, posts[end].x, 0.15, 0.15, 0.15, BRASS)


## Walls of the porch: the dado and blocks of the tower carried round it, brackets and brass edges on its cornice.
static func _lighthouse_porch(k: CityMesh, f: CityMesh, d: Transform3D) -> void:
	for s: float in [-1.0, 1.0]:
		var side := d * Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * 2.2, 0, 0))
		# x runs along the wall from the front corner; the front strip beside the door is narrower than the flank.
		f.trim_box(d, s * 1.93, 0, -1.14, 0.7, 0.66, 0.08, CityMesh.shade(STONE, -0.06))
		f.trim_box(d, s * 1.93, 0.66, -1.17, 0.74, 0.1, 0.14, CityMesh.shade(STONE, 0.18))
		f.trim_box(side, -s * 0.35, 0, -0.04, 1.5, 0.66, 0.08, CityMesh.shade(STONE, -0.1))
		f.trim_box(side, -s * 0.35, 0.66, -0.07, 1.6, 0.1, 0.14, CityMesh.shade(STONE, 0.18))
		for row in 5:
			var y := 0.76 + row * 0.768
			var tone := CityMesh.shade(CREAM, minf(_stone_tone(row * 3 + int(s)) * 0.42, 0.0)).lerp(STONE, 0.24 * (1.0 - row / 4.0))
			_plate(f, d, minf(s * 1.4, s * 2.2), maxf(s * 1.4, s * 2.2), y, y + 0.768, -1.115, tone, CityMesh.PAINT)
			var cut := 0.55 if row % 2 else -0.1
			for span: Vector2 in [Vector2(-1.1, -cut), Vector2(-cut, 0.6)]:
				# Both flanks share the pattern, mirrored about the door.
				_plate(f, side, span.x if s > 0 else -span.y, span.y if s > 0 else -span.x, y, y + 0.768, -0.015, CityMesh.shade(tone, -0.05 * (row % 2)), CityMesh.PAINT)
		for x: float in [1.42, 1.98]:
			f.trim_box(d, s * x, 4.28, -1.26, 0.17, 0.32, 0.3, INDIGO)
			f.trim_box(d, s * x, 4.2, -1.2, 0.17, 0.1, 0.18, BRASS)
		f.box(d, s * 2.61, 4.6, 0, 0.05, 0.08, 3.06, BRASS)
		_streak(k, side, -s * 0.2, 4.5, 1.5, 0.8, -0.03, 0.4)
	f.box(d, 0, 4.6, -1.51, 5.26, 0.08, 0.05, BRASS)
	k.dim(d * Vector3(2.2, 4.0, -1.13), d * Vector3(-2.2, 4.0, -1.13), d * Vector3(-2.2, 4.6, -1.13), d * Vector3(2.2, 4.6, -1.13), 0.0, 0.6)


## The entrance: jambs and an arch of cut stone round a fanlight, iron-bound leaves, two lanterns, a plaque and a letter slot.
static func _lighthouse_door(k: CityMesh, f: CityMesh, d: Transform3D) -> void:
	var pale := CityMesh.shade(STONE, 0.16)
	for s: float in [-1.0, 1.0]:
		for i in 6:
			var w := 0.36 if i % 2 else 0.24
			f.trim_box(d, s * (1.3 + w / 2), i * 0.6, -1.22, w, 0.6, 0.24, CityMesh.shade(pale, _stone_tone(i + int(s) * 2) * 0.7))
	var n := 9
	for i in n:
		var a := PI * i / n
		var b := PI * (i + 1) / n
		var key := i == n / 2
		var rise := 0.95 if key else 0.86
		var z := -1.4 if key else -1.34
		var pa := Vector3(cos(a) * 1.3, 3.6 + sin(a) * 0.6, z)
		var pb := Vector3(cos(b) * 1.3, 3.6 + sin(b) * 0.6, z)
		var qa := Vector3(cos(a) * 1.58, 3.6 + sin(a) * rise, z)
		var qb := Vector3(cos(b) * 1.58, 3.6 + sin(b) * rise, z)
		var deep := Vector3(0, 0, -1.1 - z)
		var tone := CityMesh.shade(STONE, 0.34) if key else CityMesh.shade(pale, _stone_tone(i) * 0.7)
		var mid := Vector3(cos((a + b) / 2), sin((a + b) / 2), 0)
		_face(f, d * pa, d * pb, d * qb, d * qa, Vector3.FORWARD, tone)
		_face(f, d * qa, d * qb, d * (qb + deep), d * (qa + deep), mid, tone)
		_face(f, d * pa, d * pb, d * (pb + deep), d * (pa + deep), -mid, CityMesh.shade(tone, -0.25))
		if key:
			for edge: Array in [[pa, qa, 1.0], [pb, qb, -1.0]]:
				_face(f, d * edge[0], d * edge[1], d * (edge[1] + deep), d * (edge[0] + deep), Vector3(edge[2], 0, 0), tone)
		# Fanlight: a pane under each stone of the arch and a brass bar between them.
		f.glass(d * Vector3(pa.x, 3.6, -1.13), d * Vector3(pb.x, 3.6, -1.13), d * Vector3(pb.x, pb.y, -1.13), d * Vector3(pa.x, pa.y, -1.13))
		if i > 0:
			var across := Vector3(-pa.y + 3.6, pa.x, 0).normalized() * 0.03
			var foot := Vector3(0, 3.6, -1.15)
			var tip := Vector3(pa.x, pa.y, -1.15)
			_face(f, d * (foot - across), d * (tip - across), d * (tip + across), d * (foot + across), Vector3.FORWARD, BRASS)
	f.trim_box(d, 0, 3.56, -1.2, 2.6, 0.12, 0.2, INDIGO)
	for s: float in [-1.0, 1.0]:
		for x: float in [0.36, 0.67, 0.98]:
			_plate(f, d, s * x - 0.012, s * x + 0.012, 0.55, 3.5, -1.204, CityMesh.shade(WOOD, -0.6))
		f.trim_box(d, s * 0.68, 0.24, -1.215, 1.16, 0.3, 0.03, BRASS)
		for y: float in [0.86, 3.2]:
			f.trim_box(d, s * 0.8, y, -1.22, 0.96, 0.11, 0.04, INK)
			f.trim_box(d, s * 0.32, y - 0.04, -1.22, 0.1, 0.19, 0.04, INK)
			for i in 3:
				var bolt := s * (0.5 + i * 0.3)
				_plate(f, d, bolt - 0.028, bolt + 0.028, y + 0.027, y + 0.083, -1.244, BRASS)
		f.trim_box(d, s * 0.2, 1.0, -1.22, 0.14, 0.32, 0.04, BRASS)
		_hoop(f, d, Vector3(s * 0.2, 1.08, -1.27), 0.1, 0.03, 6, [BRASS])
		# Lantern on a bracket, clear of heads.
		var x := s * 1.93
		f.trim_box(d, x, 2.72, -1.13, 0.16, 0.6, 0.05, INK)
		f.box(d, x, 3.24, -1.24, 0.05, 0.05, 0.26, INK)
		f.box(d, x, 2.68, -1.27, 0.24, 0.06, 0.24, INK)
		f.box(d, x, 3.1, -1.27, 0.28, 0.07, 0.28, CityMesh.shade(TEAL, -0.2))
		f.box(d, x, 3.17, -1.27, 0.14, 0.08, 0.14, BRASS)
		f.kind = CityMesh.NEON
		f.box(d, x, 2.74, -1.27, 0.17, 0.36, 0.17, Color("ffe2a0"))
		f.kind = CityMesh.PAINT
		_streak(k, d, x, 2.68, 0.24, 0.5, -1.13, 0.5)
	# Plaque of the tower: a winding key that rises like a sun over two waves.
	f.trim_box(d, -1.93, 1.5, -1.14, 0.46, 0.66, 0.05, BRASS)
	_plate(f, d, -2.12, -1.74, 1.54, 2.12, -1.17, CityMesh.shade(TEAL, -0.25))
	_plate(f, d, -1.95, -1.91, 1.74, 1.95, -1.175, CREAM)
	for s: float in [-1.0, 1.0]:
		var bow := d * Transform3D(Basis(Vector3.BACK, PI / 4), Vector3(-1.93 + s * 0.08, 1.98, 0))
		_plate(f, bow, -0.058, 0.058, -0.058, 0.058, -1.175, CREAM)
		_plate(f, bow, -0.026, 0.026, -0.026, 0.026, -1.18, CityMesh.shade(TEAL, -0.25))
	for i in 6:
		var x := -2.09 + i * 0.053
		for y: float in [1.6, 1.67]:
			var up := 0.03 if i % 2 else 0.0
			f.kind = CityMesh.PLAIN
			_face(f, d * Vector3(x, y + up, -1.175), d * Vector3(x + 0.053, y + 0.03 - up, -1.175), d * Vector3(x + 0.053, y + 0.055 - up, -1.175), d * Vector3(x, y + up + 0.025, -1.175), Vector3.FORWARD, CREAM)
			f.kind = CityMesh.PAINT
	f.trim_box(d, 1.93, 1.35, -1.14, 0.42, 0.24, 0.05, BRASS)
	_plate(f, d, 1.79, 2.07, 1.44, 1.49, -1.17, INK)
	f.trim_box(d, 1.93, 1.5, -1.18, 0.32, 0.04, 0.05, CityMesh.shade(BRASS, 0.25))
	f.trim_box(d, 1.93, 1.78, -1.13, 0.14, 0.2, 0.04, INK)
	f.trim_box(d, 1.93, 1.85, -1.16, 0.06, 0.06, 0.04, VERMILION)


## Round stadium of the Tide Cup, see CityArena.
static func stadium(k: CityMesh, teal: CityMesh, coral: CityMesh) -> void:
	CityArena.build(k, teal, coral)


## The first gate over the shrine stair, and the run between one gate and the next.
const STAIR_GATE_Z := -74.6
const STAIR_GATE_GAP := 9.4


## Where the stone lanterns stand on either side of the shrine stair: clear of its walls, a step above the slope.
static func stair_lanterns() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for s: float in [-1.0, 1.0]:
		for i in 6:
			# Two between each pair of gates, clear of the piers the gate posts stand on.
			var p := Vector2(CityLayout.STAIR_X + s * 4.6, STAIR_GATE_Z - (i / 2) * STAIR_GATE_GAP - (3.1 if i % 2 == 0 else 6.3))
			out.append(Vector3(p.x, maxf(0.05, CityLayout.hill_y(p)) + 0.5, p.y))
	return out


static func shrine(k: CityMesh) -> void:
	var y := CityLayout.PLATEAU_Y
	# Steps and side walls.
	k.kind = CityMesh.STONE
	var n := SHRINE_STEPS
	for i in n:
		var u := (i + 0.5) / n
		var z := lerpf(CityLayout.STAIR_Z0, CityLayout.STAIR_Z1, u)
		var h := y * float(i + 1) / n
		# A hair of difference in depth and size gives each step its own joints, see STONE in city.gdshader.
		var odd := i % 7 * 0.004
		k.box(Transform3D.IDENTITY, CityLayout.STAIR_X, h - 0.35 - odd, z, 6.02 if i % 2 else 6.04, 0.35 + odd, 0.44 + odd, Color("c4beb1") if i % 2 else Color("b8b2a5"))
	for s: float in [-1.0, 1.0]:
		var x := CityLayout.STAIR_X + s * 3.4
		_course(k, Vector3(x, 0.2, CityLayout.STAIR_Z0), Vector3(x, y + 0.2, CityLayout.STAIR_Z1), 0.8, 1.4, Color("bab6b2"))
		_course(k, Vector3(x, 0.95, CityLayout.STAIR_Z0), Vector3(x, y + 0.95, CityLayout.STAIR_Z1), 0.95, 0.2, STONE)
		# Masonry under the flight, down into the slope: without it the stair is a ramp in the air.
		var face := CityLayout.STAIR_X + s * 3.74
		_face(k, Vector3(face, -0.4, CityLayout.STAIR_Z0), Vector3(face, -0.4, CityLayout.STAIR_Z1), Vector3(face, y, CityLayout.STAIR_Z1), Vector3(face, 0.0, CityLayout.STAIR_Z0),
			Vector3(s, 0, 0), Color("a9a5a1"))
		# No size: its courses run level instead of following the slant.
		for i in range(k.sizes.size() - 4, k.sizes.size()):
			k.sizes[i] = Vector2.ZERO
	# The lanterns beside the stair stand on the grass, each on a plinth let into the slope.
	for at in stair_lanterns():
		k.box(Transform3D.IDENTITY, at.x, at.y - 1.3, at.z, 0.9, 1.22, 0.9, Color("bab6b2"))
		k.box(Transform3D.IDENTITY, at.x, at.y - 0.08, at.z, 1.0, 0.08, 1.0, STONE)
	for i in 3:
		var z := STAIR_GATE_Z - i * STAIR_GATE_GAP
		var foot := maxf(0.0, (z - CityLayout.STAIR_Z0) / (CityLayout.STAIR_Z1 - CityLayout.STAIR_Z0) * y)
		k.kind = CityMesh.PAINT
		_gate(k, Vector3(CityLayout.STAIR_X, foot, z), 4.1, 5.6)
		k.kind = CityMesh.STONE
		# The posts stand outside the stair walls, so up the flight each gets a pier built out of the slope.
		for s: float in [-1.0, 1.0]:
			var x := CityLayout.STAIR_X + s * 4.1
			var low := CityLayout.hill_y(Vector2(x, z)) - 0.7
			if foot - low > 0.9:
				k.box(Transform3D.IDENTITY, x, low, z, 1.1, foot - low - 0.1, 1.1, Color("bab6b2"))
				k.box(Transform3D.IDENTITY, x, foot - 0.1, z, 1.26, 0.1, 1.26, STONE)
	k.kind = CityMesh.PAINT
	_gate(k, Vector3(CityLayout.STAIR_X, y, -101.5), 4.6, 6.6)
	# Paved court inside a kerb of dressed stone, with a processional way of long slabs to the hall.
	var court := Rect2(6, -126, 28, 26)
	var top := y + 0.01
	k.kind = CityMesh.PAVE
	k.quad(Vector3(court.position.x, top, court.end.y), Vector3(court.end.x, top, court.end.y), Vector3(court.end.x, top, court.position.y), Vector3(court.position.x, top, court.position.y), PAVING)
	k.kind = CityMesh.STONE
	for s: float in [-1.0, 1.0]:
		k.box(Transform3D.IDENTITY, court.get_center().x + s * court.size.x / 2, y - 0.3, court.get_center().y, 0.4, 0.36, court.size.y + 0.4, STONE)
		k.box(Transform3D.IDENTITY, court.get_center().x, y - 0.3, court.get_center().y + s * court.size.y / 2, court.size.x, 0.33, 0.4, STONE)
	for i in 6:
		for s: float in [-1.0, 1.0]:
			k.box(Transform3D.IDENTITY, 20 + s * 0.86, y - 0.3, -100.8 - i * 1.7, 1.68, 0.3 + CityLayout.SHRINE_WAY_Y, 1.66, CityMesh.shade(STONE, -0.24 if (i + int(s)) % 2 else -0.16))
	_hall(k, Transform3D(Basis(Vector3.UP, PI), Vector3(20, y, -113.5)))


## The hall of the shrine: a timber frame with white panels on a stone platform, under a deep curved roof. The way
## in, between the two middle posts, stays open from the steps to the doors.
static func _hall(k: CityMesh, t: Transform3D) -> void:
	var f := k.fine()
	var frame := Color("6e4636")
	var tip := Color("fbf3df")
	k.kind = CityMesh.STONE
	k.box(t, 0, 0, 4, 13, 0.9, 10, Color("aaa6a2"))
	for i in 3:
		k.box(t, 0, 0, -1.2 - i * 0.45, 5.0, 0.9 - (i + 1) * 0.22, 0.5, STONE)
	k.kind = CityMesh.PAINT
	k.walls(t, 0, 0.9, 4.6, 9.6, 4.2, 6.6, Color("efe6d2"), Color("fffaf0"), CityMesh.PAINT)
	# The deep eave keeps the top of the wall and the deck behind the columns in shade.
	k.dim(t * Vector3(4.8, 3.9, 1.26), t * Vector3(-4.8, 3.9, 1.26), t * Vector3(-4.8, 5.1, 1.26), t * Vector3(4.8, 5.1, 1.26), 0.0, 0.45)
	k.dim(t * Vector3(6.4, 0.92, -0.4), t * Vector3(-6.4, 0.92, -0.4), t * Vector3(-6.4, 0.92, 1.3), t * Vector3(6.4, 0.92, 1.3), 0.0, 0.6)
	# Deck boards between the kerb of the platform and the wall.
	k.kind = CityMesh.WOOD
	for n in 5:
		k.box(t, 0, 0.88, -0.62 + n * 0.4, 12.6, 0.06, 0.385, Color("b08a64") if n % 2 else Color("a57f5b"))
	# Frame: posts, a sill, a rail over the openings and a head beam, on the front and on both flanks.
	for turn: Array in [[t.translated_local(Vector3(0, 0, 1.3)), 9.6, [-4.7, -1.75, 1.75, 4.7]],
			[t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(4.8, 0, 4.6)), 6.6, [-3.2, -1.1, 1.1, 3.2]],
			[t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-4.8, 0, 4.6)), 6.6, [-3.2, -1.1, 1.1, 3.2]]]:
		var side: Transform3D = turn[0]
		for x: float in turn[2]:
			k.trim_box(side, x, 0.9, -0.08, 0.26, 4.2, 0.2, frame)
		k.trim_box(side, 0, 0.92, -0.07, turn[1] + 0.02, 0.2, 0.18, frame)
		k.trim_box(side, 0, 3.78, -0.07, turn[1] + 0.02, 0.2, 0.18, frame)
		k.trim_box(side, 0, 4.72, -0.09, turn[1] + 0.2, 0.3, 0.24, frame)
		for n in 3:
			if turn[1] > 9.0 and n == 1:
				continue
			f.trim_box(side, (turn[2][n] + turn[2][n + 1]) / 2, 3.98, -0.05, 0.12, 0.74, 0.1, frame)
	k.kind = CityMesh.PAINT
	var wall := t.translated_local(Vector3(0, 0, 1.3))
	for s: float in [-1.0, 1.0]:
		_paper_window(k, f, wall.translated_local(Vector3(s * 3.225, 1.12, 0)), frame)
	_hall_doors(k, f, wall)
	# Carving over the doors: the waves of the bay on either side of the kokoro of the town.
	k.trim_box(wall, 0, 3.98, -0.06, 3.2, 0.72, 0.08, TEAL.lerp(INDIGO, 0.4))
	for s: float in [-1.0, 1.0]:
		CityArena._crest(f, wall.translated_local(Vector3(s * 1.12, 4.32, -0.112)), 0.27, 1, tip)
		CityArena._crest(f, wall.translated_local(Vector3(s * 0.50, 4.24, -0.112)), 0.19, 1, Color("9fd3cf"))
	k.gear(wall.translated_local(Vector3(0, 4.34, -0.175)), 0.3, 8, 0.075, BRASS, VERMILION)
	# Columns with a stone foot, brass collars and brackets stepping out to the beam.
	for x: float in [-5.6, -2.45, 2.45, 5.6]:
		k.cylinder(t.translated_local(Vector3(x, 0.9, -0.4)), 0.36, 0.32, 0.16, 8, STONE)
		k.cylinder(t.translated_local(Vector3(x, 1.06, -0.4)), 0.24, 0.22, 3.5, 8, VERMILION)
		k.cylinder(t.translated_local(Vector3(x, 1.06, -0.4)), 0.265, 0.265, 0.16, 8, BRASS, false)
		k.cylinder(t.translated_local(Vector3(x, 4.1, -0.4)), 0.25, 0.25, 0.12, 8, BRASS, false)
		k.box(t, x, 4.5, -0.4, 0.5, 0.2, 0.5, frame)
		for n in 2:
			var long := 0.95 + n * 0.55
			k.box(t, x, 4.7 + n * 0.24, -0.4, long, 0.16, 0.24, VERMILION)
			k.box(t, x, 4.7 + n * 0.24, -0.4, 0.24, 0.16, long, VERMILION)
			for s: float in [-1.0, 1.0]:
				f.box(t, x + s * (long / 2 + 0.01), 4.71 + n * 0.24, -0.4, 0.03, 0.14, 0.2, tip)
			f.box(t, x, 4.71 + n * 0.24, -0.41 - long / 2, 0.2, 0.14, 0.03, tip)
	k.box(t, 0, 4.36, -0.4, 11.6, 0.2, 0.18, VERMILION)
	k.box(t, 0, 5.18, -0.4, 12.6, 0.24, 0.36, VERMILION)
	for s: float in [-1.0, 1.0]:
		f.box(t, s * 5.83, 4.34, -0.4, 0.06, 0.24, 0.22, BRASS)
	# Rafters under the eave, their ends painted white.
	for n in 25:
		var x := -6.6 + n * 0.55
		f.box(t, x, 5.2, -1.45, 0.14, 0.16, 2.6, Color("8a4a38"))
		f.box(t, x, 5.19, -2.77, 0.15, 0.18, 0.03, tip)
	_veranda(k, f, t)
	_hall_hangings(k, f, t)
	var roof := CityBuildings.new()
	roof.hip_roof(k, t.translated_local(Vector3(0, 0, -1.4)), 12.4, 11.0, 5.5, 3.6, 1.6, Color("3f7f86"))
	k.box(t, 0, 9.3, 4.1, 3.6, 0.5, 0.7, BRASS)
	for s: float in [-1.0, 1.0]:
		k.beam(t * Transform3D(Basis(Vector3.BACK, s * 0.9), Vector3(s * 1.9, 9.9, 4.1)), Vector3(1.8, 0.24, 0.3), BRASS)


## Sliding window of paper over a boarded foot: warm light behind a fine lattice.
static func _paper_window(k: CityMesh, f: CityMesh, t: Transform3D, frame: Color) -> void:
	k.kind = CityMesh.WOOD
	for n in 8:
		k.trim_box(t, -1.19 + n * 0.34, 0, -0.03, 0.325, 0.72, 0.06, Color("8f6048") if n % 2 else Color("9a694f"))
	k.trim_box(t, 0, 0.72, -0.07, 2.7, 0.12, 0.16, frame)
	k.kind = CityMesh.NEON
	CityProps._plate(k, t, 0, 0.84, -0.02, 2.66, 1.84, Color("c4a268"))
	k.kind = CityMesh.PAINT
	k.trim_box(t, 0, 0.84, -0.06, 0.12, 1.84, 0.1, frame)
	for n in 8:
		if n != 0 and n != 4:
			f.trim_box(t, -1.33 + n * 0.3325, 0.84, -0.045, 0.035, 1.84, 0.05, frame)
	for n in 5:
		f.trim_box(t, 0, 1.14 + n * 0.31, -0.045, 2.66, 0.035, 0.05, frame)


## The two leaves: lacquered panels in brass straps, the winding key across the seam and waves along the foot.
static func _hall_doors(k: CityMesh, f: CityMesh, t: Transform3D) -> void:
	var lacquer := Color("a83d2e")
	for s: float in [-1.0, 1.0]:
		k.trim_box(t, s * 0.8, 1.12, -0.07, 1.56, 2.66, 0.1, lacquer)
		k.trim_box(t, s * 0.8, 1.2, -0.13, 1.36, 0.74, 0.04, INDIGO)
		CityArena._crest(f, t.translated_local(Vector3(s * 0.8 + 0.3, 1.56, -0.158)), 0.24, 1, Color("9fd3cf"))
		CityArena._crest(f, t.translated_local(Vector3(s * 0.8 - 0.3, 1.56, -0.158)), 0.24, 1, CREAM)
		k.trim_box(t, s * 0.8, 2.08, -0.13, 1.36, 1.6, 0.04, CityMesh.shade(lacquer, 0.12))
		for y: float in [1.98, 3.7]:
			f.trim_box(t, s * 0.8, y, -0.15, 1.56, 0.08, 0.06, BRASS)
		for y: float in [1.14, 3.6]:
			f.trim_box(t, s * 1.44, y, -0.15, 0.26, 0.18, 0.07, BRASS)
		for n in 3:
			f.bead(t * Vector3(s * 1.42, 2.3 + n * 0.5, -0.16), 0.05, BRASS, true)
	k.wind_key(t.translated_local(Vector3(0, 1.98, -0.2)), 1.5, BRASS)


## Low rail along the edge of the deck, open at the steps, with brass caps on its posts.
static func _veranda(k: CityMesh, f: CityMesh, t: Transform3D) -> void:
	for s: float in [-1.0, 1.0]:
		for run: Array in [[Vector3(s * 2.75, 0.9, -0.84), Vector3(s * 6.36, 0.9, -0.84)], [Vector3(s * 6.36, 0.9, -0.84), Vector3(s * 6.36, 0.9, 7.6)]]:
			var a: Vector3 = run[0]
			var b: Vector3 = run[1]
			for y: float in [0.24, 0.44, 0.68]:
				k.strut(t * (a + Vector3(0, y, 0)), t * (b + Vector3(0, y, 0)), 0.09, 0.09 if y > 0.6 else 0.06, VERMILION)
			var posts := roundi(a.distance_to(b) / 1.2)
			for n in posts + 1:
				var p := a.lerp(b, float(n) / posts)
				k.box(t, p.x, p.y, p.z, 0.13, 0.8, 0.13, VERMILION)
				f.box(t, p.x, p.y + 0.8, p.z, 0.17, 0.07, 0.17, BRASS)
				f.bead(t * (p + Vector3(0, 0.93, 0)), 0.075, BRASS, true)


## What hangs under the beam, and the box for offerings: paper lanterns, plaques with wishes, the bell and its rope.
static func _hall_hangings(k: CityMesh, f: CityMesh, t: Transform3D) -> void:
	for s: float in [-1.0, 1.0]:
		for x: float in [3.35, 4.7]:
			var at := t.translated_local(Vector3(s * x, 3.0, -0.4))
			f.box(at, 0, 1.12, 0, 0.03, 0.28, 0.03, INK)
			for ring: Vector2 in [Vector2(0.0, 0.17), Vector2(1.05, 0.17)]:
				f.cylinder(at.translated_local(Vector3(0, ring.x, 0)), ring.y, ring.y, 0.09, 10, INK)
				f.under(at.translated_local(Vector3(0, ring.x, 0)), ring.y, INK, 10)
			f.kind = CityMesh.NEON
			for n in 4:
				var r: Array[float] = [0.2, 0.31, 0.34, 0.31, 0.2]
				f.cylinder(at.translated_local(Vector3(0, 0.09 + n * 0.24, 0)), r[n], r[n + 1], 0.24, 10, Color("d9b67c") if n % 2 else Color("c9a067"), false)
			f.kind = CityMesh.PAINT
			CityArena._crest(f, at.translated_local(Vector3(0, 0.57, -0.35)), 0.15, 0, VERMILION)
		# Wishes on little boards, hung in two rows from a rack at the end of the deck.
		var rack := t.translated_local(Vector3(s * 5.35, 0.94, 0.75))
		for x: float in [-0.7, 0.7]:
			k.box(rack, x, 0, 0, 0.09, 1.72, 0.09, WOOD)
		for y: float in [0.92, 1.56]:
			k.box(rack, 0, y, 0, 1.5, 0.07, 0.07, WOOD)
		k.beam(rack * Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 1.8, -0.06)), Vector3(1.8, 0.06, 0.5), Color("3f7f86"))
		for n in 10:
			var plaque := rack * Transform3D(Basis(Vector3.BACK, sin(n * 2.3 + s) * 0.09), Vector3(-0.54 + n % 5 * 0.27, 0.62 + n / 5 * 0.64, -0.06))
			f.box(plaque, 0, 0, 0, 0.22, 0.24, 0.02, Color("e0bd85") if n % 3 else Color("d0a66c"))
			CityArena._crest(f, plaque.translated_local(Vector3(0, 0.13, -0.014)), 0.06, n, [VERMILION, INDIGO, TEAL][n % 3])
	# The bell and the rope that rings it, in bands of red and white with a tassel.
	k.ball(t.translated_local(Vector3(0, 4.9, -0.9)), Vector3.ONE * 0.34, 10, 6, BRASS, CityMesh.shade(BRASS, 0.4))
	f.cylinder(t.translated_local(Vector3(0, 4.84, -0.9)), 0.36, 0.36, 0.07, 10, CityMesh.shade(BRASS, -0.3), false)
	for n in 9:
		k.cylinder(t.translated_local(Vector3(0, 2.36 + n * 0.25, -0.9)), 0.07, 0.085, 0.25, 6, VERMILION if n % 2 else CREAM, false)
	k.cylinder(t.translated_local(Vector3(0, 1.98, -0.9)), 0.15, 0.07, 0.4, 8, VERMILION)
	k.under(t.translated_local(Vector3(0, 1.98, -0.9)), 0.15, VERMILION, 8)
	f.cylinder(t.translated_local(Vector3(0, 2.34, -0.9)), 0.1, 0.1, 0.08, 8, BRASS)
	# Offering box on the top step: a slatted lid in a brass-bound chest.
	k.kind = CityMesh.WOOD
	k.box(t, 0, 0.68, -1.2, 1.76, 0.12, 0.46, CityMesh.shade(WOOD, -0.25))
	k.box(t, 0, 0.8, -1.2, 1.66, 0.62, 0.4, Color("8f5f45"))
	k.box(t, 0, 1.42, -1.2, 1.8, 0.1, 0.46, CityMesh.shade(WOOD, -0.25))
	k.kind = CityMesh.PAINT
	for n in 7:
		f.box(t, -0.72 + n * 0.24, 1.52, -1.2, 0.09, 0.05, 0.4, Color("a8765a"))
	for s: float in [-1.0, 1.0]:
		for y: float in [0.805, 1.27]:
			f.box(t, s * 0.76, y, -1.2, 0.17, 0.145, 0.43, BRASS)
	f.gear(t.translated_local(Vector3(0, 1.11, -1.43)), 0.2, 8, 0.03, BRASS, VERMILION)
	for s: float in [-1.0, 1.0]:
		CityArena._crest(f, t.translated_local(Vector3(s * 0.46, 1.1, -1.41)), 0.13, 1, CREAM)


## Sloping wall between two points that keeps its length, so its stones are cut along the slope.
static func _course(k: CityMesh, a: Vector3, b: Vector3, w: float, h: float, col: Color) -> void:
	var z := (b - a).normalized()
	var x := Vector3.UP.cross(z).normalized()
	k.beam(Transform3D(Basis(x, z.cross(x), z), (a + b) * 0.5), Vector3(w, h, a.distance_to(b)), col)


## Stepped gate of our own: twin posts, brass collars and a hanging glass heart.
static func _gate(k: CityMesh, at: Vector3, half: float, h: float) -> void:
	var t := Transform3D(Basis(), at)
	for s: float in [-1.0, 1.0]:
		k.cylinder(t.translated(Vector3(s * half, 0, 0)), 0.36, 0.28, h, 10, VERMILION)
		k.cylinder(t.translated(Vector3(s * half, 0, 0)), 0.5, 0.46, 0.7, 10, INK)
		k.cylinder(t.translated(Vector3(s * half, h * 0.72, 0)), 0.42, 0.42, 0.2, 10, BRASS)
		k.under(t.translated(Vector3(s * half, h * 0.72, 0)), 0.42, BRASS, 10)
		k.beam(t * Transform3D(Basis(Vector3.BACK, s * 0.14), Vector3(s * half * 0.75, h + 0.36, 0)), Vector3(half * 0.95, 0.3, 0.8), INK)
	k.box(t, 0, h * 0.78, 0, half * 2.3, 0.34, 0.34, VERMILION)
	k.box(t, 0, h - 0.1, 0, half * 2.4, 0.4, 0.55, VERMILION)
	k.box(t, 0, h + 0.25, 0, half * 1.3, 0.24, 0.8, INK)
	k.box(t, 0, h * 0.78 + 0.3, 0, 0.7, h * 0.22 - 0.3, 0.3, BRASS)
	for i in 6:
		var x := (i - 2.5) * half * 0.3
		k.box(t, x, h * 0.78 - 0.7, 0, 0.3, 0.7, 0.03, CREAM)


## Deck, parapets and the arch below them. The parapets run straight along x; the ends of the deck, its planks, the
## arch and its abutments run as the banks do, which the canal turns as it winds. Each parapet ends on a pier at
## its own corner of the bank wall, where the railing of the bank comes to meet it.
static func bridge(k: CityMesh, b: CityLayout.Bridge) -> void:
	var n := CityLayout.Bridge.SPANS
	var steel := b.style == "steel"
	var planks: Array[Color] = [Color("c2bcae"), Color("b6b0a3")]
	var rail := Color("f0743f") if steel else Color("bfbdba")
	var masonry := Color("bab6b2")
	var over := Vector3(0, 0.02, 0)
	var top := Vector3(0, 0.95, 0)
	# The parapet of each face runs from the middle of one pier to the middle of the other: the deck goes on a
	# little further, down under the paving of the bank.
	var ends: Array[Vector2] = [Vector2(b.pier(-1.0, -1.0).x, b.pier(-1.0, 1.0).x), Vector2(b.pier(1.0, -1.0).x, b.pier(1.0, 1.0).x)]
	for i in n:
		# North and south ends of the two lines across the deck that bound this span.
		var p: Array[Vector3] = [b.deck(i, -1.0) + over, b.deck(i, 1.0) + over]
		var q: Array[Vector3] = [b.deck(i + 1, -1.0) + over, b.deck(i + 1, 1.0) + over]
		if steel:
			for s in 3:
				var from := s / 3.0
				var to := (s + 0.94) / 3.0
				k.quad(p[1].lerp(q[1], from), p[1].lerp(q[1], to), p[0].lerp(q[0], to), p[0].lerp(q[0], from), planks[(i * 3 + s) % 2])
			# Closes the gaps between the planks.
			var under := Vector3(0, 0.015, 0)
			k.quad(p[1] - under, q[1] - under, q[0] - under, p[0] - under, Color("2b2f3a"))
		else:
			k.kind = CityMesh.PAVE
			k.quad(p[1], q[1], q[0], p[0], PAVING)
			k.kind = CityMesh.PAINT
		for face in 2:
			var a := p[face]
			var e := q[face]
			# Dust and shade gather against the parapet.
			var lift := Vector3(0, 0.03, 0)
			var inset := 0.6 / b.width
			k.dim(a + lift, e + lift, e.lerp(q[1 - face], inset) + lift, a.lerp(p[1 - face], inset) + lift, 0.55, 0.0)
			if e.x <= ends[face].x or a.x >= ends[face].y:
				continue
			var whole := a.x >= ends[face].x
			var from_a := a
			a = a.lerp(e, clampf(inverse_lerp(a.x, e.x, ends[face].x), 0.0, 1.0))
			e = from_a.lerp(e, clampf(inverse_lerp(from_a.x, e.x, ends[face].y), 0.0, 1.0))
			k.strut(a + top, e + top, 0.22, 0.16, rail)
			k.strut(a, e, 0.34, 0.2, CityMesh.shade(rail, -0.15))
			# Rails and posts are too slim for the shadow map as drawn, and the brass on the piers is not: without
			# these the bridge threw four dots on the paving and nothing else.
			k.cast_sheet(a + top - Vector3(0, 0.08, 0), e + top - Vector3(0, 0.08, 0), 0.16)
			k.cast_sheet(a - Vector3(0, 0.1, 0), e - Vector3(0, 0.1, 0), 0.2)
			if steel:
				k.strut(a + top * 0.5, e + top * 0.5, 0.05, 0.05, Color("8ff0ee"))
				if i % 2 == 0 and whole and a.x - ends[face].x > 0.5 and ends[face].y - a.x > 0.5:
					k.box(Transform3D(Basis(), a), 0, 0, 0, 0.16, 1.05, 0.16, rail)
					k.cast_box(Transform3D(Basis(), a), 0.16, 1.05, 0.16)
			else:
				for m in 2:
					var at := from_a.lerp(q[face], (m + 0.5) / 2.0)
					if at.x > ends[face].x + 0.4 and at.x < ends[face].y - 0.4:
						k.box(Transform3D(Basis(), at), 0, 0, 0, 0.16, 0.95, 0.18, CityMesh.shade(rail, 0.15))
						k.cast_box(Transform3D(Basis(), at), 0.16, 0.95, 0.18)
	if steel:
		_bridge_arch(k, b, CityMesh.PAINT, INDIGO, CityMesh.shade(INDIGO, -0.1), [])
	else:
		_bridge_arch(k, b, CityMesh.STONE, CityMesh.shade(rail, -0.12), CityMesh.shade(masonry, 0.2), [masonry, CityMesh.shade(masonry, 0.12)])
	k.kind = CityMesh.STONE
	var z := b.width / 2
	var low := Vector3(0, -2.4, 0)
	var spring := Vector3(0, CityLayout.Bridge.SPRING_Y, 0)
	# Under a slim post the block is a plinth, no longer than it takes to close the wall and the arch.
	var size := CityLayout.Bridge.PIER * (Vector2(0.84, 1.0) if steel else Vector2.ONE)
	for side: float in [-1.0, 1.0]:
		# Abutment: the wall the arch springs from, with its impost.
		var north := Vector3(b.bank(-1, side * CityLayout.Bridge.SPRING), 0, b.z - z)
		var south := Vector3(b.bank(1, side * CityLayout.Bridge.SPRING), 0, b.z + z)
		if side > 0:
			k.quad(north + low, south + low, south + spring, north + spring, masonry)
		else:
			k.quad(south + low, north + low, north + spring, south + spring, masonry)
		k.strut(north + spring * 1.1, south + spring * 1.1, 0.3, 0.18, CityMesh.shade(masonry, 0.1))
		for face: float in [-1.0, 1.0]:
			# A pier closes the bank wall, its kerb and its railing on one side and the parapet on the other: the
			# deck comes down to the street inside it. It goes down to the bed, and so casts a shadow of its own.
			var at := b.pier(face, side)
			var foot := Transform3D(b.pier_basis(face, side), Vector3(at.x, low.y, at.y))
			var tall := 0.3 if steel else 1.3
			k.box(foot, 0, 0, 0, size.x, tall - low.y, size.y, masonry)
			k.box(foot, 0, tall - low.y, 0, size.x + 0.12, 0.12, size.y + 0.12, CityMesh.shade(masonry, 0.1))
			tall += 0.12
			# The top of the block and of its cap are just under what `caster` keeps: the shadow of the pier
			# stopped short in a slant, and that of its brass lay beyond it by itself.
			k.cast_box(foot, size.x + 0.12, tall - low.y, size.y + 0.12)
			k.kind = CityMesh.PAINT
			var head := Transform3D(foot.basis, Vector3(at.x, tall, at.y))
			if steel:
				# The post takes the rails of the bridge and those of the bank in its middle.
				k.box(head, 0, 0, 0, 0.42, 0.9, 0.42, rail)
				# Too slim for the shadow map as it is drawn, and its ball is not: the ball's shadow lay alone.
				k.cast_box(head, 0.42, 0.9, 0.42)
				head.origin.y += 0.9
			k.ball(head.translated(Vector3(0, 0.24, 0)), Vector3(0.24, 0.3, 0.24), 12, 8, BRASS)
			k.kind = CityMesh.STONE
	k.kind = CityMesh.PAINT


## The barrel under the deck and the two faces that close it, in the planes of the edges of the deck. The `barrel` is
## painted lighter than it looks: only the shade reaches it. A `ring` of
## two colours is laid as arch stones along the foot of each face.
static func _bridge_arch(k: CityMesh, b: CityLayout.Bridge, skin: int, col: Color, barrel: Color, ring: Array[Color]) -> void:
	var n := CityLayout.Bridge.SPANS
	k.kind = skin
	for i in n:
		var u0 := lerpf(-1, 1, float(i) / n)
		var u1 := lerpf(-1, 1, float(i + 1) / n)
		k.quad(b.soffit(-1, u0), b.soffit(-1, u1), b.soffit(1, u1), b.soffit(1, u0), barrel)
		for face: float in [-1.0, 1.0]:
			# West to east on the south face and east to west on the north one: both are seen from outside.
			var a := b.soffit(face, u0 if face > 0 else u1)
			var e := b.soffit(face, u1 if face > 0 else u0)
			var a_top := Vector3(a.x, b.floor_y(Vector2(a.x, a.z)) + 0.02, a.z)
			var e_top := Vector3(e.x, b.floor_y(Vector2(e.x, e.z)) + 0.02, e.z)
			if not ring.is_empty():
				var a_ring := Vector3(a.x, minf(a.y + 0.32, a_top.y), a.z)
				var e_ring := Vector3(e.x, minf(e.y + 0.32, e_top.y), e.z)
				k.quad(a, e, e_ring, a_ring, ring[i % 2])
				a = a_ring
				e = e_ring
			if a_top.y - a.y > 0.01 or e_top.y - e.y > 0.01:
				k.quad(a, e, e_top, a_top, col)
	k.kind = CityMesh.PAINT


## Ribs and striped canvas over the shopping street, open strips let light in.
## `posts` are the shop edges on each side, so no column ever stands before a sign.
## Returns where its free-standing columns come down, for whoever makes them solid.
static func arcade(k: CityMesh, area: Rect2, posts: Array[PackedFloat32Array]) -> Array[Vector3]:
	var standing: Array[Vector3] = []
	var z0 := area.position.y
	var z1 := area.end.y
	var mid := (z0 + z1) / 2
	var bays := int(area.size.x / 3.5)
	var step := area.size.x / bays
	var last_post: Array[float] = [area.position.x, area.position.x]
	for side in 2:
		for x in posts[side]:
			last_post[side] = maxf(last_post[side], x)
	var tints: Array[Color] = [Color("d8d2c4"), Color("c9a58e"), Color("d8d2c4"), Color("8fb0ac")]
	for i in bays + 1:
		var x := area.position.x + i * step
		var last := Vector3(x, 5.6, z0 + 0.3)
		for s in range(1, 9):
			var a := PI * s / 8
			var p := Vector3(x, 5.6 + sin(a) * 2.6, mid - cos(a) * (mid - z0 - 0.3))
			k.strut(last, p, 0.16, 0.22, INDIGO, Vector3.RIGHT)
			if i < bays and s != 2 and s != 7:
				var w := Vector3(step * 0.82, 0.1, 0)
				var o := Vector3(step * 0.09, 0.1, 0)
				var c := tints[i % 4]
				k.quad(last + o, p + o, p + w, last + w, CityMesh.shade(c, -0.06))
				k.quad(p + o, last + o, last + w, p + w, c)
			last = p
		for side: float in [-1.0, 1.0]:
			# Ribs spring from wall brackets above the sign band; past the last shop there is no wall to hold one.
			var z := mid + side * (mid - z0 - 0.3)
			if i == 0 or i == bays or x > last_post[0 if side < 0.0 else 1] + 0.1:
				continue
			k.strut(Vector3(x, 4.75, z + side * 0.3), Vector3(x, 5.55, z), 0.16, 0.16, INDIGO, Vector3.RIGHT)
		k.box(Transform3D.IDENTITY, x, 5.5, mid, 0.1, 0.1, z1 - z0 - 0.6, INDIGO)
		if i % 2 == 0 and i < bays:
			# Pennants in town colours.
			for f in 6:
				var c: Color = [VERMILION, CREAM, TEAL, Color("f2b33d")][(f + i / 2) % 4]
				var pz := z0 + 1.2 + f * 1.1
				k.tri(Vector3(x, 5.5, pz), Vector3(x, 5.5, pz + 0.9), Vector3(x, 4.7, pz + 0.45), c)
				k.tri(Vector3(x, 5.5, pz + 0.9), Vector3(x, 5.5, pz), Vector3(x, 4.7, pz + 0.45), c)
	for side in 2:
		var columns := posts[side].duplicate()
		# Where the shops stop early the roof gets a column under the last rib but one, clear of the kerb.
		var hold := last_post[side]
		if area.end.x - hold > step * 1.3:
			hold = area.end.x - step
			columns.append(hold)
			standing.append(Vector3(hold, 0, z0 + 0.22 if side == 0 else z1 - 0.22))
		# The outermost ribs hang over the pavement; braces from column and wall carry them.
		var beam := z0 + 0.3 if side == 0 else z1 - 0.3
		k.strut(Vector3(hold, 4.2, beam), Vector3(minf(hold + 1.5, area.end.x), 5.6, beam), 0.14, 0.16, INDIGO)
		k.strut(Vector3(area.position.x + step, 4.75, z0 if side == 0 else z1), Vector3(area.position.x + step - 1.5, 5.6, beam), 0.14, 0.16, INDIGO)
		for x in columns:
			var z := z0 + 0.22 if side == 0 else z1 - 0.22
			k.box(Transform3D.IDENTITY, x, 0, z, 0.18, 5.7, 0.18, INDIGO)
			k.box(Transform3D.IDENTITY, x, 0, z, 0.3, 0.6, 0.3, INK)
	for z: float in [z0 + 0.3, z1 - 0.3]:
		k.box(Transform3D.IDENTITY, area.get_center().x, 5.55, z, area.size.x, 0.2, 0.24, INDIGO)
	k.box(Transform3D.IDENTITY, area.get_center().x, 8.15, mid, area.size.x, 0.3, 0.5, BRASS)
	for s: float in [-1.0, 1.0]:
		var x := area.position.x - 0.2 if s < 0 else area.end.x + 0.2
		var t := Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(x, 0, mid))
		k.box(t, 0, 5.75, 0, 6.6, 1.2, 0.24, VERMILION)
		k.box(t, 0, 5.87, -0.1, 6.3, 0.96, 0.14, CREAM)
		k.text(t.translated_local(Vector3(0, 6.35, -0.2)), "TIDE PROMENADE", 0.5, INDIGO, 5.6)
		k.gear(t.translated_local(Vector3(0, 7.9, -0.05)), 0.95, 9, 0.2, BRASS, CREAM)
	return standing


## How far the slewing deck stands above the portal head, on its turret.
const CRANE_LIFT := 1.4
## Top of the mast, in the frame of the deck: ahead of the machinery house, so nothing runs through its roof.
const CRANE_APEX := Vector3(0, 13.0, -0.3)
const CRANES: Array[Vector3] = [Vector3(-96, 0, 84.4), Vector3(-62, 0, 84.4), Vector3(-14, 0, 84.4)]


## Quay crane. `yaw` points the jib, which reaches out over local -Z.
static func crane(k: CityMesh, at: Vector3, yaw: float, tint: Color) -> void:
	_crane_portal(k, Transform3D(Basis(), at), tint)
	var t := Transform3D(Basis(Vector3.UP, yaw), at)
	_crane_turret(k, t, tint)
	var deck := t.translated_local(Vector3(0, CRANE_LIFT, 0))
	_crane_house(k, deck, tint)
	_crane_jib(k, deck, tint)


## Four legs on rail bogies. They keep square to the quay, which runs along X; only what stands above them slews.
static func _crane_portal(k: CityMesh, t: Transform3D, tint: Color) -> void:
	var f := k.fine()
	var dark := CityMesh.shade(tint, -0.22)
	var foot := Vector3(2.2, 0.75, 2.2)
	var head := Vector3(1.35, 7.75, 1.35)
	for z: float in [-1.0, 1.0]:
		k.box(t, 0, 0.02, z * 2.2, 9.0, 0.045, 0.36, Color("6d6a70"))
		k.box(t, 0, 0.03, z * 2.2, 9.0, 0.065, 0.09, Color("b9b6b4"))
		k.box(t, 0, 2.62, z * 1.97, 4.0, 0.3, 0.3, dark) # high enough to walk under
		for x: float in [-1.0, 1.0]:
			var side := Vector3(x, 1, z)
			k.contact(t * Vector3(x * 2.2, 0.095, z * 2.2), 0.95)
			var a := t * (foot * side)
			var b := t * (head * side)
			# Full edges, unlike a strut: the legs are thick enough to throw a shadow.
			var up := (b - a).normalized()
			var right := up.cross(Vector3.BACK).normalized()
			k.beam(Transform3D(Basis(right, up, right.cross(up)), (a + b) * 0.5), Vector3(0.42, a.distance_to(b), 0.42), tint)
			k.box(t, x * 2.2, 0.36, z * 2.2, 1.24, 0.34, 0.42, INK)
			k.box(t, x * 2.2, 0.12, z * 2.05, 1.16, 0.3, 0.06, INK)
			for q: float in [-0.32, 0.32]:
				k.cylinder(t * Transform3D(Basis(Vector3.RIGHT, z * PI / 2), Vector3(x * 2.2 + q, 0.3, z * 2.06)), 0.24, 0.24, 0.28, 8, Color("8b878c"))
			for n in 4:
				k.quad(t * Vector3(x * 2.2 + z * (-0.62 + n * 0.31), 0.38, z * 2.415), t * Vector3(x * 2.2 + z * (-0.31 + n * 0.31), 0.38, z * 2.415),
					t * Vector3(x * 2.2 + z * (-0.31 + n * 0.31), 0.68, z * 2.415), t * Vector3(x * 2.2 + z * (-0.62 + n * 0.31), 0.68, z * 2.415), INK if n % 2 else Color("f2b33d"))
			k.box(t, x * 4.5, 0.03, z * 2.2, 0.16, 0.2, 0.36, VERMILION)
	# Ties and crossed braces fill the upper half of each side; the passage below stays open.
	var low := foot.lerp(head, 0.5)
	var high := foot.lerp(head, 0.97)
	for i in 4:
		var side := t * Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.ZERO)
		k.box(side, 0, low.y - 0.13, -low.z, low.x * 2, 0.26, 0.24, dark)
		k.box(side, 0, 7.6, -1.4, 3.1, 0.42, 0.3, dark)
		for s: float in [-1.0, 1.0]:
			_bar(k, side * Vector3(s * low.x, low.y, -low.z), side * Vector3(-s * high.x, high.y, -high.z), 0.14, CityMesh.shade(tint, 0.12))
			_bar(k, side * Vector3(s * (low.x + 0.18), low.y - 1.3, -low.z - 0.18), side * Vector3(s * 0.75, low.y - 0.05, -low.z), 0.15, dark)
		# Gallery round the portal head.
		k.box(side, 0, 8.02, -1.75, 4.3 if i % 2 == 0 else 2.7, 0.08, 0.8, Color("6f7378"))
		if i == 0:
			k.box(t, 0, 8.02, 0, 2.68, 0.08, 2.68, Color("6f7378"))
		for y: float in [8.55, 9.05]:
			if i == 0:
				# Open where the ladder lands.
				f.box(side, -0.74, y, -2.1, 2.72, 0.05, 0.05, CREAM)
				f.box(side, 1.74, y, -2.1, 0.72, 0.05, 0.05, CREAM)
			else:
				f.box(side, 0, y, -2.1, 4.2, 0.05, 0.05, CREAM)
		for x: float in ([-2.1, -1.05, 0.0, 0.62, 1.38] if i == 0 else [-2.1, -1.05, 0.0, 1.05]):
			f.box(side, x, 8.1, -2.1, 0.05, 1.0, 0.05, CREAM)
	# Ladder up the landward side, reaching the gallery.
	for x: float in [-0.24, 0.24]:
		f.strut(t * Vector3(1.55 + x, 0.9, -2.45), t * Vector3(1.0 + x, 9.07, -2.2), 0.05, 0.05, CREAM)
		# The stiles run on as handholds, tied to the gate posts.
		f.strut(t * Vector3(1.0 + x, 9.07, -2.2), t * Vector3(1.0 + signf(x) * 0.38, 9.07, -2.1), 0.05, 0.05, CREAM)
	for n in 14: # The last rung lies level with the gallery floor.
		var c := Vector3(1.55, 0.9, -2.45).lerp(Vector3(1.0, 9.0, -2.2), (n + 0.5) / 16.0)
		f.box(t, c.x, c.y, c.z, 0.46, 0.035, 0.035, CREAM)


## Toothed slewing ring on the portal head and the turret that carries the deck: everything above turns on it.
static func _crane_turret(k: CityMesh, t: Transform3D, tint: Color) -> void:
	var f := k.fine()
	var dark := CityMesh.shade(tint, -0.22)
	var top := 7.92 + CRANE_LIFT # underside of the deck girders
	# Upside down: its closed end is the one seen from the quay.
	k.cylinder(t * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 8.24, 0)), 1.3, 1.3, 0.24, 16, BRASS)
	k.cylinder(t.translated_local(Vector3(0, 8.24, 0)), 1.3, 1.12, 0.2, 14, INK)
	k.cylinder(t.translated_local(Vector3(0, 8.44, 0)), 1.12, 1.12, top - 8.44, 14, CityMesh.shade(tint, -0.08), false)
	k.cylinder(t.translated_local(Vector3(0, top - 0.16, 0)), 1.2, 1.2, 0.16, 14, dark)
	k.under(t.translated_local(Vector3(0, top - 0.16, 0)), 1.2, dark, 14)
	for n in 14:
		f.box(t * Transform3D(Basis(Vector3.UP, TAU * n / 14), Vector3.ZERO), 0, 8.025, -1.34, 0.24, 0.19, 0.16, CityMesh.shade(BRASS, -0.2))
	for n in 7:
		f.box(t * Transform3D(Basis(Vector3.UP, TAU * (n + 0.5) / 7), Vector3.ZERO), 0, 8.44, -1.15, 0.1, top - 8.6, 0.12, dark)
	# Rungs from the gallery up to the deck, on the side away from the cab.
	for z: float in [-0.95, -0.55]:
		f.strut(t * Vector3(-1.44, 8.1, z), t * Vector3(-1.44, top + 1.2, z), 0.05, 0.05, CREAM)
	for n in 7:
		f.box(t, -1.44, 8.3 + n * 0.3, -0.75, 0.035, 0.035, 0.4, CREAM)


## One face of a solid, wound so that it looks `out`.
static func _face(k: CityMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, col: Color) -> void:
	if (c - a).cross(d - b).dot(out) < 0.0:
		k.quad(a, d, c, b, col)
	else:
		k.quad(a, b, c, d, col)


## Girder under the deck along Z: deep where it sits on the turret, shallow at both ends.
static func _crane_girder(k: CityMesh, t: Transform3D, x: float, col: Color) -> void:
	var top := 8.4
	var low: Array[Vector2] = [Vector2(-1.9, 8.1), Vector2(-1.5, 7.92), Vector2(1.1, 7.92), Vector2(3.45, 8.22)] # z, y
	for i in 3:
		var a := low[i]
		var b := low[i + 1]
		for s: float in [-1.0, 1.0]:
			var px := x + s * 0.13
			_face(k, t * Vector3(px, a.y, a.x), t * Vector3(px, b.y, b.x), t * Vector3(px, top, b.x), t * Vector3(px, top, a.x), t.basis.x * s, col)
		_face(k, t * Vector3(x - 0.13, a.y, a.x), t * Vector3(x + 0.13, a.y, a.x), t * Vector3(x + 0.13, b.y, b.x), t * Vector3(x - 0.13, b.y, b.x), Vector3.DOWN, CityMesh.shade(col, -0.2))
	for end: Vector2 in [low[0], low[3]]:
		_face(k, t * Vector3(x - 0.13, end.y, end.x), t * Vector3(x + 0.13, end.y, end.x), t * Vector3(x + 0.13, top, end.x), t * Vector3(x - 0.13, top, end.x), t.basis.z * signf(end.x), col)


## Slewing deck on its girders, machinery house, driver's cab and the mast that holds the jib.
static func _crane_house(k: CityMesh, t: Transform3D, tint: Color) -> void:
	var f := k.fine()
	var steel := Color("6f7378")
	var dark := CityMesh.shade(tint, -0.22)
	# The house and the counterweight overhang the portal, so the frame that carries them has to show.
	for x: float in [-0.8, 0.8]:
		_crane_girder(k, t, x, CityMesh.shade(tint, -0.12))
	for z: float in [-1.75, -0.2, 1.5, 3.2]:
		k.box(t, 0, 8.2, z, 2.7, 0.18, 0.16, dark)
	k.box(t, 0, 8.36, 0.75, 2.7, 0.24, 5.3, dark)
	var house := t.translated_local(Vector3(0, 8.6, 1.35))
	k.box(house, 0, 0, 0, 2.5, 2.0, 2.5, CREAM)
	k.box(house, 0, 0.005, 0, 2.56, 0.315, 2.56, tint)
	k.box(house, 0, 2.0, 0, 2.9, 0.16, 2.9, tint)
	# Roof fittings keep clear of the stays that cross the roof.
	k.box(house, 0, 2.16, 0.45, 0.6, 0.34, 0.7, steel)
	k.cylinder(house.translated_local(Vector3(-1.0, 2.1, -0.9)), 0.14, 0.14, 0.7, 8, INK)
	for s: float in [-1.0, 1.0]:
		var wall := house * Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * 1.25, 0, 0))
		k.trim_box(wall, s * 0.45, 0.62, -0.03, 1.2, 0.95, 0.08, INK)
		for n in 5:
			f.trim_box(wall, s * 0.45, 0.68 + n * 0.18, -0.08, 1.1, 0.07, 0.08, Color("d8cfbc"))
		k.trim_box(wall, -s * 0.72, 0.1, -0.03, 0.72, 1.7, 0.08, CityMesh.shade(tint, -0.1))
		f.trim_box(wall, -s * 0.5, 0.9, -0.1, 0.06, 0.16, 0.08, BRASS)
	# Counterweight, and the great key that winds the slewing spring.
	k.box(t, 0, 8.5, 3.05, 2.5, 1.25, 0.9, INK)
	for n in 6:
		k.quad(t * Vector3(-1.2 + n * 0.4, 8.62, 3.515), t * Vector3(-0.8 + n * 0.4, 8.62, 3.515), t * Vector3(-0.8 + n * 0.4, 8.92, 3.515), t * Vector3(-1.2 + n * 0.4, 8.92, 3.515), INK if n % 2 else Color("f2b33d"))
	k.box(t, 0, 9.62, 3.35, 0.2, 0.2, 1.0, CityMesh.shade(BRASS, -0.15))
	for s: float in [-1.0, 1.0]:
		var bow := Vector3(s * 0.36, 9.72, 3.85)
		for n in 8:
			var a := TAU * n / 8
			var b := TAU * (n + 1.2) / 8
			k.strut(t * (bow + Vector3(cos(a), sin(a), 0) * 0.27), t * (bow + Vector3(cos(b), sin(b), 0) * 0.27), 0.14, 0.12, BRASS, t.basis.z)
	# Cab beside the jib, glazed on three sides.
	var cab := t.translated_local(Vector3(1.78, 8.5, -1.35))
	# It hangs off the corner of the deck, clear of the jib, on two outriggers with knee braces.
	for z: float in [-0.45, 0.6]:
		k.box(cab, -0.3, -0.3, z, 1.9, 0.18, 0.16, dark)
		k.strut(cab * Vector3(-0.86, -0.42 if z < 0.0 else -0.54, z), cab * Vector3(0.2, -0.24, z), 0.12, 0.12, dark)
	k.box(cab, 0, -0.12, 0, 1.36, 0.14, 1.7, steel)
	# Landing behind its door, reached from the deck.
	k.box(cab, -0.1, -0.12, 1.15, 1.56, 0.1, 0.6, steel)
	for x: float in [-0.1, 0.66]:
		f.box(cab, x, -0.02, 1.42, 0.05, 0.95, 0.05, CREAM)
	f.box(cab, 0.28, 0.9, 1.42, 0.82, 0.05, 0.05, CREAM)
	f.box(cab, 0.66, 0.9, 1.12, 0.05, 0.05, 0.6, CREAM)
	k.box(cab, 0, 0, 0, 1.24, 0.72, 1.5, tint)
	k.box(cab, 0, 0.72, 0, 1.12, 1.1, 1.38, Color("3a5566"))
	k.box(cab, 0, 1.82, -0.08, 1.44, 0.14, 1.86, CREAM)
	for i in 3:
		var wall := cab * Transform3D(Basis(Vector3.UP, (i - 1) * PI / 2), Vector3.ZERO)
		var out := 0.7 if i == 1 else 0.57
		var half := 0.5 if i == 1 else 0.62
		k.glass(wall * Vector3(half, 0.76, -out), wall * Vector3(-half, 0.76, -out), wall * Vector3(-half, 1.8, -out), wall * Vector3(half, 1.8, -out))
		for x: float in [-half, 0.0, half]:
			k.trim_box(wall, x, 0.7, -out - 0.02, 0.08, 1.14, 0.08, CREAM)
		k.trim_box(wall, 0, 0.7, -out - 0.03, half * 2, 0.09, 0.1, CREAM)
	k.box(cab, 0, 0.05, 0.76, 0.66, 1.68, 0.06, CREAM)
	k.box(cab, 0.3, 1.98, 0.3, 0.26, 0.2, 0.26, Color("f2b33d"))
	# Mast: two legs standing on the deck ahead of the house, tied back over its roof.
	var apex := CRANE_APEX
	for s: float in [-1.0, 1.0]:
		var base := Vector3(s * 0.8, 8.6, -0.5)
		k.box(t, base.x, 8.6, base.z, 0.36, 0.14, 0.36, INK)
		k.strut(t * base, t * (apex + Vector3(s * 0.18, 0, 0)), 0.18, 0.18, tint)
		k.strut(t * Vector3(s * 0.9, 10.7, 2.5), t * (apex + Vector3(s * 0.18, 0, 0)), 0.13, 0.13, tint)
		# Cheeks of the hinge the jib turns on.
		k.box(t, s * 0.66, 8.6, -0.82, 0.1, 0.66, 0.62, dark)
	var tie := Vector3(0, 11.0, lerpf(-0.5, apex.z, (11.0 - 8.6) / (apex.y - 8.6)))
	k.strut(t * (tie + Vector3(-0.46, 0, 0)), t * (tie + Vector3(0.46, 0, 0)), 0.12, 0.12, tint)
	k.cylinder(t * Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(-0.8, 9.0, -0.8)), 0.1, 0.1, 1.6, 8, BRASS)
	k.cylinder(t * Transform3D(Basis(Vector3.BACK, -PI / 2), apex + Vector3(-0.12, 0, 0)), 0.34, 0.34, 0.24, 12, BRASS)
	k.under(t * Transform3D(Basis(Vector3.BACK, -PI / 2), apex + Vector3(-0.12, 0, 0)), 0.34, BRASS, 12)


## Square bar whose ends are buried in other steel, a third cheaper than a strut.
static func _bar(k: CityMesh, a: Vector3, b: Vector3, w: float, col: Color) -> void:
	var z := (b - a).normalized()
	var x := Vector3.UP.cross(z)
	if x.length_squared() < 0.001:
		x = Vector3.RIGHT.cross(z)
	x = x.normalized() * w * 0.5
	var y := z.cross(x)
	var c: Array[Vector3] = [-x - y, x - y, x + y, y - x]
	for i in 4:
		var e := c[(i + 1) % 4]
		k.quad(a + c[i], a + e, b + e, b + c[i], col)
		for n in range(k.sizes.size() - 4, k.sizes.size()):
			k.sizes[n] = Vector2(w, 0)


## Lattice jib with its stays, sheaves, falls and hook block.
static func _crane_jib(k: CityMesh, t: Transform3D, tint: Color) -> void:
	var start := k.sizes.size()
	var foot := Vector3(0, 9.0, -0.8)
	var tip := Vector3(0, 18.4, -11.5)
	var along := (tip - foot).normalized()
	var up := Vector3.RIGHT.cross(along).normalized()
	if up.y < 0.0:
		up = -up
	var pale := CityMesh.shade(tint, 0.2)
	var bays := 8
	var rings: Array[Array] = []
	for n in bays + 1:
		var u := float(n) / bays
		# Deepest a third of the way out, pinched at both ends.
		var deep := lerpf(0.12, 0.55, minf(u / 0.3, 1.0)) if u < 0.3 else lerpf(0.55, 0.12, (u - 0.3) / 0.7)
		var wide := lerpf(0.55, 0.16, u)
		var c := foot.lerp(tip, u)
		rings.append([t * (c + Vector3(-wide, 0, 0) - up * deep), t * (c + Vector3(wide, 0, 0) - up * deep), t * (c + Vector3(wide, 0, 0) + up * deep), t * (c + Vector3(-wide, 0, 0) + up * deep)])
	for n in bays:
		for q in 4:
			var r := (q + 1) % 4
			_bar(k, rings[n][q], rings[n + 1][q], 0.13, tint)
			_bar(k, rings[n][q if n % 2 else r], rings[n + 1][r if n % 2 else q], 0.075, pale)
			if n > 0 and q % 2 == 0:
				_bar(k, rings[n][q], rings[n][r], 0.075, pale)
	# Head: cheeks, sheave, floodlight and beacon.
	for x: float in [-0.2, 0.2]:
		k.strut(t * (tip + Vector3(x, 0, 0) - along * 0.5), t * (tip + Vector3(x, 0, 0) + along * 0.4), 0.06, 0.5, CityMesh.shade(tint, -0.2))
	k.cylinder(t * Transform3D(Basis(Vector3.BACK, -PI / 2), tip + Vector3(-0.12, 0, 0)), 0.36, 0.36, 0.24, 12, BRASS)
	k.box(t, 0, tip.y + 0.3, tip.z, 0.1, 0.34, 0.1, INK)
	k.bead(t * (tip + Vector3(0, 0.74, 0)), 0.17, VERMILION, true)
	k.box(t, 0, tip.y - 0.75, tip.z + 0.75, 0.34, 0.24, 0.3, CREAM)
	for x: float in [-0.14, 0.14]:
		_bar(k, t * (CRANE_APEX + Vector3(x, 0.3, -0.05)), t * (tip + Vector3(x, 0.3, 0)), 0.06, INK)
		_bar(k, t * (CRANE_APEX + Vector3(x, 0.3, 0.05)), t * Vector3(x * 3.0, 10.8, 2.3), 0.06, INK)
		_bar(k, t * (tip + Vector3(x, 0, -0.34)), t * Vector3(x, 6.0, -11.84), 0.06, INK)
	# Hook block, striped like the bogies.
	var block := t.translated_local(Vector3(0, 5.2, -11.84))
	for n in 4:
		k.box(block, 0, n * 0.2, 0, 0.62, 0.2, 0.34, INK if n % 2 else Color("f2b33d"))
	k.cylinder(block * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.5, 0.21)), 0.24, 0.24, 0.42, 10, BRASS)
	k.under(block * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.5, 0.21)), 0.24, BRASS, 10)
	var bend: Array[Vector2] = [Vector2(0, 0.02), Vector2(0, -0.3), Vector2(0.24, -0.46), Vector2(0.2, -0.76), Vector2(-0.08, -0.84), Vector2(-0.26, -0.62)]
	for n in bend.size() - 1:
		k.strut(block * Vector3(bend[n].x, bend[n].y, 0), block * Vector3(bend[n + 1].x, bend[n + 1].y, 0), 0.12, 0.12, Color("55525a"))
	# The lattice is too thin to throw a shadow. Faces without a size always throw one, so beacon and sheaves
	# get a token size, or their round shadows would lie alone on the paving.
	for n in range(start, k.sizes.size()):
		if k.sizes[n] == Vector2.ZERO:
			k.sizes[n] = Vector2(0, 0.01)


static func cable_line(k: CityMesh) -> void:
	var stops := CityLayout.CABLE
	for i in range(1, stops.size() - 1):
		var c := stops[i]
		var along := (stops[i + 1] - stops[i - 1])
		var t := Transform3D(Basis(Vector3.UP, atan2(-along.x, -along.z)), Vector3(c.x, 0, c.z))
		# A round plinth takes the same room on the pavement whichever way the line runs.
		k.cylinder(t, 0.82, 0.74, 1.0, 10, STONE)
		k.cylinder(t, 0.86, 0.85, 0.16, 10, CityMesh.shade(STONE, -0.32), false)
		k.cylinder(t.translated_local(Vector3(0, 0.66, 0)), 0.775, 0.765, 0.14, 10, TEAL, false)
		_run_marks(k, t, 0.775, 0.81, 0.16, 0.66)
		for x: float in [-0.5, 0.5]:
			k.strut(t * Vector3(x, 0.9, 0), t * Vector3(x * 0.6, c.y - 0.2, 0), 0.34, 0.34, TEAL)
		for n in int(c.y / 2.4):
			var y := 1.2 + n * 2.4
			k.strut(t * Vector3(-0.5, y, 0), t * Vector3(0.5, y + 2.2, 0), 0.12, 0.12, CityMesh.shade(TEAL, 0.3))
			k.strut(t * Vector3(0.5, y, 0), t * Vector3(-0.5, y + 2.2, 0), 0.12, 0.12, CityMesh.shade(TEAL, 0.3))
		k.box(t, 0, c.y - 0.1, 0, 6.0, 0.4, 0.6, VERMILION)
		for x: float in [-2.5, 2.5]:
			k.box(t, x, c.y + 0.05, 0, 0.3, 0.3, 2.2, INK)
	for s in stops.size() - 1:
		for side: float in [-2.5, 2.5]:
			var last := cable_at(s, 0.0, side)
			for i in range(1, 13):
				var p := cable_at(s, i / 12.0, side)
				k.strut(last, p, 0.09, 0.09, INK)
				last = p
	for upper: bool in [false, true]:
		var last := cable_turn(upper, 0.0)
		for i in range(1, 17):
			var p := cable_turn(upper, i / 16.0)
			k.strut(last, p, 0.09, 0.09, INK)
			last = p
	_station(k)
	# Upper halt on the hill, seen from afar.
	var top := stops[-1]
	var u := Transform3D(Basis(Vector3.UP, atan2(top.x - stops[-2].x, top.z - stops[-2].z)), Vector3(top.x, 10, top.z))
	k.box(u, 0, 0, 0, 9, 13.5, 6, CREAM)
	# The deck reaches past the wheel, so cabins turn over it and not over the drop.
	k.box(u, 0, 13.3, -0.9, 10, 0.5, 10.4, TEAL)
	k.box(u, 0, 19.8, -0.9, 11, 0.5, 11.2, VERMILION)
	for x: float in [-4.5, 4.5]:
		k.box(u, x, 13.5, 3.4, 0.5, 6.4, 0.5, INDIGO)
		k.box(u, x, 13.5, -5.0, 0.5, 6.4, 0.5, INDIGO)
	_bull_wheel(k, u, 13.8, top.y + CABLE_RISE_TOP - 10.0)


## The cable runs onto the wheels this far above the stops of the layout, so a cabin floor clears both decks.
const CABLE_RISE := 1.35
const CABLE_RISE_TOP := 2.7
## Half the distance between both cables, which is also the radius they turn on.
const CABLE_SIDE := 2.5


## Position along span `s`, `side` metres off the axis, with natural sag.
static func cable_at(s: int, u: float, side: float) -> Vector3:
	var a := CityLayout.CABLE[s]
	var b := CityLayout.CABLE[s + 1]
	var flat := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var p := a.lerp(b, u) + flat.cross(Vector3.UP) * side
	p.y -= sin(u * PI) * a.distance_to(b) * 0.035
	if s == 0:
		# Fades fast: further out the cable has to pass below the canopy.
		p.y += CABLE_RISE * pow(1.0 - u, 4.0)
	if s == CityLayout.CABLE.size() - 2:
		p.y += CABLE_RISE_TOP * u
	return p


## Way round the wheel of a terminal, from the cable that arrives to the one that leaves.
static func cable_turn(upper: bool, v: float) -> Vector3:
	var stops := CityLayout.CABLE
	var end := stops[-1] if upper else stops[0]
	var out := end - (stops[-2] if upper else stops[1])
	out = Vector3(out.x, 0, out.z).normalized()
	return end + Vector3(0, CABLE_RISE_TOP if upper else CABLE_RISE, 0) + out.rotated(Vector3.UP, (v - 0.5) * PI) * CABLE_SIDE


## Bull wheel on its drive post. `floor_y` is the deck, `y` the height of the cable, which runs in the dark band.
static func _bull_wheel(k: CityMesh, t: Transform3D, floor_y: float, y: float) -> void:
	k.cylinder(t.translated_local(Vector3(0, floor_y, 0)), 0.8, 0.7, 0.35, 12, INDIGO)
	k.cylinder(t.translated_local(Vector3(0, floor_y + 0.35, 0)), 0.5, 0.4, y - floor_y - 0.5, 12, INK)
	var hub := t.translated_local(Vector3(0, y, 0))
	k.cylinder(hub.translated_local(Vector3(0, -0.06, 0)), CABLE_SIDE - 0.05, CABLE_SIDE - 0.05, 0.12, 24, INK, false)
	# Two halves back to back, so the wheel is closed from below as well.
	for half: Transform3D in [hub, hub * Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO)]:
		k.cylinder(half, CABLE_SIDE - 0.08, CABLE_SIDE - 0.08, 0.16, 24, BRASS)
		for i in 3:
			var spoke := half * Transform3D(Basis(Vector3.UP, i * PI / 3), Vector3.ZERO)
			for s: float in [-1.0, 1.0]:
				k.box(spoke, s * 1.38, 0.16, 0, 1.64, 0.06, 0.26, CityMesh.shade(BRASS, -0.25))
		k.cylinder(half.translated_local(Vector3(0, 0.16, 0)), 0.62, 0.55, 0.15, 12, CREAM)


static func _station(k: CityMesh) -> void:
	var c := CityLayout.CABLE[0]
	var t := Transform3D(Basis(), Vector3(c.x, 0, c.z))
	_station_hall(k, t)
	_station_canopy(k, t)
	_bull_wheel(k, t, DECK_Y, c.y + CABLE_RISE)
	_station_drive(k, t, c.y + CABLE_RISE)
	_station_saddles(k)
	_station_booth(k, t.translated_local(Vector3(-5.8, DECK_Y, 3.32)))
	_station_stair(k, t)
	_station_rails(k, t)
	_station_gallery(k, t)


## Flat plate on a front that looks towards -Z, without ink so that small signs stay clean.
static func _plate(k: CityMesh, f: Transform3D, x0: float, x1: float, y0: float, y1: float, z: float, col: Color, id := CityMesh.PLAIN) -> void:
	var was := k.kind
	k.kind = id
	k.quad(f * Vector3(x1, y0, z), f * Vector3(x0, y0, z), f * Vector3(x0, y1, z), f * Vector3(x1, y1, z), col)
	k.kind = was


## The sign of the line: a cabin on its hanger, `s` wide, standing on (x, y).
static func _cabin_mark(k: CityMesh, f: Transform3D, x: float, y: float, s: float, z: float, col: Color, pane: Color) -> void:
	_plate(k, f, x - s * 0.36, x + s * 0.36, y, y + s * 0.14, z, col)
	_plate(k, f, x - s * 0.5, x + s * 0.5, y + s * 0.14, y + s * 0.66, z, col)
	_plate(k, f, x - s * 0.36, x + s * 0.36, y + s * 0.66, y + s * 0.76, z, col)
	_plate(k, f, x - s * 0.05, x + s * 0.05, y + s * 0.76, y + s * 1.1, z, col)
	_plate(k, f, x - s * 0.6, x + s * 0.6, y + s * 1.1, y + s * 1.18, z, col)
	for side: float in [-1.0, 1.0]:
		_plate(k, f, x + side * s * 0.23 - s * 0.17, x + side * s * 0.23 + s * 0.17, y + s * 0.32, y + s * 0.58, z - 0.012, pane)


## Ground floor. Its fronts look at the avenue, the promenade and the back street; the stair covers the fourth side.
static func _station_hall(k: CityMesh, t: Transform3D) -> void:
	k.walls(t, 0, 0, 0, 15, 5.4, 11, Color("e4c79a"), CREAM)
	k.box(t, 0, 0, 0, 15.2, 0.8, 11.2, TEAL)
	k.faced_box(t, 0, 0, 0, 15.3, DADO_FOOT, 11.3, STONE, CityMesh.STONE)
	k.box(t, 0, 0.8, 0, 15.3, 0.1, 11.3, STONE)
	k.box(t, 0, 5.14, 0, 15.36, 0.26, 11.36, CityMesh.shade(CREAM, -0.1))
	k.faced_box(t, 0, 5.4, 0, 16.4, 0.4, 12.6, INDIGO, CityMesh.CLAD)
	k.box(t, 0, 5.5, 0, 16.48, 0.07, 12.68, BRASS)
	var south := t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 5.5))
	var west := t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-7.5, 0, 0))
	var north := t.translated_local(Vector3(0, 0, -5.5))
	for f: Transform3D in [south, north]:
		_station_dado(k, f.translated_local(Vector3(0, 0, -0.1)), -7.6, 7.6)
		_station_piers(k, f, [-7.3, -2.3, 2.3, 7.3])
		_station_door(k, f, 0, 3.0)
		_station_name(k, f, 0, 4.5, 8.4, 0.98)
		for x: float in [-4.8, 4.8]:
			_station_window(k, f, x, 1.3, 3.7, 2.4, 4)
	for x: float in [-4.8, 4.8]:
		_station_bench(k, south.translated_local(Vector3(x, 0, -0.5)))
	_station_dado(k, west.translated_local(Vector3(0, 0, -0.1)), -5.6, 5.6)
	_station_piers(k, west, [-5.3, -0.75, 5.3])
	_station_door(k, west, -3.0, 2.6)
	_station_name(k, west, 0, 4.5, 8.4, 0.98)
	_station_tickets(k, west, 1.75)
	_station_notice(k, west, 4.45, 1.25, 1.05, 1.9, true)


## Pilasters of a front, each with the bracket that carries the edge of the deck.
static func _station_piers(k: CityMesh, f: Transform3D, xs: Array[float]) -> void:
	for x in xs:
		k.trim_box(f, x, 0.9, -0.08, 0.4, 4.24, 0.16, CREAM)
		k.trim_box(f, x, 0, -0.12, 0.5, 0.94, 0.24, CityMesh.shade(TEAL, -0.18))
		_plate(k, f, x - 0.25, x + 0.25, 0.0, DADO_FOOT, -0.245, CityMesh.shade(STONE, -0.12), CityMesh.PAINT)
		_plate(k, f, x - 0.25, x + 0.25, 0.7, 0.75, -0.245, CREAM)
		k.trim_box(f, x, 4.86, -0.13, 0.5, 0.12, 0.26, BRASS)
		k.strut(f * Vector3(x, 4.98, -0.12), f * Vector3(x, 5.44, -0.6), 0.16, 0.16, INDIGO)


## Height of the stone course under the enamel of the station.
const DADO_FOOT := 0.2


## Enamel plates along the foot of a front, from `x0` to `x1` on the plane of `f`: joints and small shifts of tone, a
## cream line, damp that climbs from the stone course, paint knocked off the upper edge, and a vent or the mouth of
## a drain in some plates. All of it lies flat, so nothing stands out into the pavement.
static func _station_dado(k: CityMesh, f: Transform3D, x0: float, x1: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(f.origin.round())
	var n := maxi(1, roundi((x1 - x0) / 1.3))
	var wide := (x1 - x0) / n
	var damp := CityMesh.shade(TEAL, -0.4)
	var bare := Color("b9c4bd")
	var phase := dice.randf() * TAU
	# Height of the damp: long swells with a little unrest on top, the same on both sides of a joint.
	var climb := func(x: float) -> float: return DADO_FOOT + 0.1 + 0.05 * sin(x * 1.9 + phase) + 0.03 * sin(x * 4.7) + 0.012 * sin(x * 13.0 + phase)
	for i in n:
		var a := x0 + i * wide
		_plate(k, f, a, a + wide, DADO_FOOT, 0.8, -0.006, CityMesh.shade(TEAL, dice.randf_range(-0.13, 0.09)), CityMesh.PAINT)
		_plate(k, f, a, a + wide, 0.7, 0.75, -0.011, CREAM)
		var was := k.kind
		k.kind = CityMesh.PLAIN
		for m in 8:
			var from := a + wide * m / 8
			var to := a + wide * (m + 1) / 8
			k.quad(f * Vector3(to, DADO_FOOT, -0.011), f * Vector3(from, DADO_FOOT, -0.011), f * Vector3(from, climb.call(from), -0.011), f * Vector3(to, climb.call(to), -0.011), damp)
		for m in 2:
			var x := a + dice.randf_range(0.1, 0.9) * wide
			var chip := dice.randf_range(0.03, 0.1)
			k.quad(f * Vector3(x + chip, 0.8, -0.016), f * Vector3(x + chip * 0.4, 0.785 - chip * 0.35, -0.016), f * Vector3(x - chip * 0.7, 0.79 - chip * 0.2, -0.016), f * Vector3(x - chip, 0.8, -0.016), bare)
		k.kind = was
		var mid := a + wide / 2
		if i % 4 == 1:
			_plate(k, f, mid - 0.27, mid + 0.27, 0.38, 0.62, -0.015, CityMesh.shade(TEAL, -0.3), CityMesh.PAINT)
			for m in 4:
				_plate(k, f, mid - 0.23, mid + 0.23, 0.405 + m * 0.052, 0.425 + m * 0.052, -0.02, INK)
			_run_marks(k, f, -0.013, -0.013, 0.22, 0.38, mid)
		elif i % 4 == 3:
			# Mouth of a drain, with the lime it has left on the way down.
			_plate(k, f, mid - 0.05, mid + 0.06, DADO_FOOT, 0.4, -0.015, Color("9fb6ae"))
			_plate(k, f, mid - 0.09, mid + 0.09, 0.36, 0.52, -0.02, BRASS, CityMesh.PAINT)
			_plate(k, f, mid - 0.055, mid + 0.055, 0.39, 0.48, -0.024, INK)


## Dark runs of rain from `high` down to about `low`: round a pier when `mid` is left out, whose radius at the top and
## at the foot are `r1` and `r0`, or side by side about `mid` on the plane of a front.
static func _run_marks(k: CityMesh, t: Transform3D, r1: float, r0: float, low: float, high: float, mid := INF) -> void:
	var was := k.kind
	k.kind = CityMesh.PLAIN
	var col := CityMesh.shade(STONE if mid == INF else TEAL, -0.42)
	for i in 10 if mid == INF else 3:
		var end := lerpf(low, high, fmod(i * 0.618, 0.7))
		if mid != INF:
			var x := mid + (i - 1) * 0.17
			k.quad(t * Vector3(x + 0.012, end, r0), t * Vector3(x - 0.012, end, r0), t * Vector3(x - 0.035, high, r1), t * Vector3(x + 0.035, high, r1), col)
			continue
		# In the middle of each face of a ten-sided drum, whose flats lie inside its girth.
		var out := Vector3(cos(TAU * (i + 0.5) / 10), 0, sin(TAU * (i + 0.5) / 10))
		var side := Vector3(-out.z, 0, out.x) * 0.05
		var rim := out * (r1 * cos(PI / 10) + 0.012)
		var base := out * (lerpf(r0, r1, (end - low) / (high - low)) * cos(PI / 10) + 0.012)
		var shift := side * (fmod(i * 0.37, 1.0) - 0.5) * 4.0
		k.quad(t * (base + shift + side * 0.3 + Vector3(0, end, 0)), t * (base + shift - side * 0.3 + Vector3(0, end, 0)), t * (rim + shift - side + Vector3(0, high, 0)), t * (rim + shift + side + Vector3(0, high, 0)), col)
	k.kind = was


static func _station_door(k: CityMesh, f: Transform3D, x: float, w: float) -> void:
	var pale := Color.WHITE
	k.trim_box(f, x, 0, -0.12, w + 0.5, 3.45, 0.24, INDIGO)
	_plate(k, f, x - w / 2, x + w / 2, 0.06, 3.25, -0.245, pale, CityMesh.GLASS)
	for side: float in [-1.0, 1.0]:
		k.trim_box(f, x + side * w / 4, 0.06, -0.26, w / 2 - 0.06, 0.34, 0.04, BRASS)
		k.trim_box(f, x + side * (w / 2 - 0.05), 0.06, -0.27, 0.1, 3.2, 0.06, pale)
		k.trim_box(f, x + side * 0.06, 0.06, -0.27, 0.09, 2.44, 0.06, pale)
		k.box(f, x + side * 0.2, 0.95, -0.34, 0.05, 0.7, 0.05, BRASS)
	k.trim_box(f, x, 2.5, -0.28, w, 0.12, 0.08, pale)
	_cabin_mark(k, f, x, 2.68, 0.42, -0.262, CREAM, INDIGO)
	# Porch: a thin roof on two brackets, with a light under it.
	k.box(f, x, 3.5, -0.66, w + 1.0, 0.12, 1.3, VERMILION)
	k.box(f, x, 3.47, -1.3, w + 1.06, 0.2, 0.08, CREAM)
	for side: float in [-1.0, 1.0]:
		k.strut(f * Vector3(x + side * (w / 2 + 0.17), 2.9, -0.24), f * Vector3(x + side * (w / 2 + 0.17), 3.48, -1.0), 0.1, 0.1, INDIGO)
	_glow(k, f, x, 3.43, -0.7, w * 0.6, 0.16)
	k.box(f, x, 0.075, -0.75, w, 0.02, 0.9, Color("55525a"))
	CityBuildings._note_door(f, x, w)


## Strip light facing down.
static func _glow(k: CityMesh, f: Transform3D, x: float, y: float, z: float, w: float, d: float) -> void:
	var was := k.kind
	k.kind = CityMesh.NEON
	k.box(f, x, y, z, w, 0.07, d, Color("fff0c2"))
	k.kind = was


static func _station_window(k: CityMesh, f: Transform3D, x: float, y: float, w: float, h: float, panes: int) -> void:
	k.trim_box(f, x, y - 0.1, -0.06, w + 0.28, h + 0.22, 0.12, INDIGO)
	_plate(k, f, x - w / 2, x + w / 2, y, y + h, -0.125, Color.WHITE, CityMesh.GLASS)
	for i in range(1, panes):
		k.trim_box(f, x - w / 2 + w * i / panes, y, -0.14, 0.07, h, 0.06, CREAM)
	k.trim_box(f, x, y + h * 0.7, -0.15, w, 0.08, 0.06, CREAM)
	k.trim_box(f, x, y - 0.18, -0.15, w + 0.5, 0.12, 0.3, STONE)
	k.trim_box(f, x, y + h + 0.08, -0.12, w + 0.5, 0.14, 0.24, CREAM)


## Name board between two cabins, centred on (x, y).
static func _station_name(k: CityMesh, f: Transform3D, x: float, y: float, w: float, h: float) -> void:
	k.trim_box(f, x, y - h / 2, -0.12, w, h, 0.24, BRASS)
	k.trim_box(f, x, y - h / 2 + 0.07, -0.15, w - 0.14, h - 0.14, 0.26, VERMILION)
	k.text(f.translated_local(Vector3(x, y - h * 0.05, -0.31)), "CABLE CAR", h * 0.62, CREAM, w - h * 2.1)
	for side: float in [-1.0, 1.0]:
		_cabin_mark(k, f, x + side * (w / 2 - h * 0.62), y - h * 0.33, h * 0.56, -0.3, CREAM, VERMILION)


## Two ticket windows under one striped awning, over a shared counter.
static func _station_tickets(k: CityMesh, f: Transform3D, x: float) -> void:
	k.trim_box(f, x, 0.9, -0.1, 3.7, 2.3, 0.2, INDIGO)
	k.box(f, x, 1.02, -0.32, 3.8, 0.1, 0.5, Color("c99a63"))
	for side: float in [-1.0, 1.0]:
		var at := x + side * 0.9
		_plate(k, f, at - 0.75, at + 0.75, 1.14, 3.0, -0.205, Color.WHITE, CityMesh.GLASS)
		k.trim_box(f, at, 2.42, -0.22, 1.5, 0.07, 0.06, CREAM)
		# Speaking hole, and the hatch money goes through.
		k.cylinder(f * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(at, 1.85, -0.2)), 0.17, 0.17, 0.05, 10, BRASS)
		k.trim_box(f, at, 1.13, -0.22, 0.56, 0.2, 0.06, INK)
		k.strut(f * Vector3(x + side * 1.7, 0.45, -0.1), f * Vector3(x + side * 1.7, 1.02, -0.5), 0.08, 0.08, INK)
	_glow(k, f, x, 3.06, -0.26, 3.2, 0.12)
	var n := 10
	for i in n:
		var a := x - 2.0 + 4.0 * i / n
		var b := a + 4.0 / n
		var col := CREAM if i % 2 else TEAL
		_face(k, f * Vector3(a, 3.96, -0.05), f * Vector3(b, 3.96, -0.05), f * Vector3(b, 3.26, -1.0), f * Vector3(a, 3.26, -1.0), f.basis * Vector3(0, 1, -0.7), col)
		_face(k, f * Vector3(a, 3.94, -0.05), f * Vector3(b, 3.94, -0.05), f * Vector3(b, 3.24, -1.0), f * Vector3(a, 3.24, -1.0), f.basis * Vector3(0, -1, 0.7), CityMesh.shade(col, -0.3))
		_plate(k, f, a, b, 3.02, 3.26, -1.0, col, CityMesh.PAINT)


## Framed sheet on a wall: the timetable, or a poster of the ride over the hills.
static func _station_notice(k: CityMesh, f: Transform3D, x: float, y: float, w: float, h: float, times: bool) -> void:
	k.trim_box(f, x, y, -0.06, w, h, 0.12, INDIGO)
	k.trim_box(f, x, y + h, -0.1, w + 0.12, 0.08, 0.2, BRASS)
	var l := x - w / 2 + 0.07
	var r := x + w / 2 - 0.07
	if times:
		_plate(k, f, l, r, y + 0.07, y + h - 0.07, -0.125, CREAM)
		_plate(k, f, l, r, y + h - 0.5, y + h - 0.07, -0.135, VERMILION)
		_cabin_mark(k, f, x, y + h - 0.45, 0.28, -0.145, CREAM, VERMILION)
		for i in 6:
			var line := y + 0.18 + i * (h - 0.74) / 6
			_plate(k, f, r - 0.32, r - 0.08, line, line + 0.08, -0.135, TEAL)
			_plate(k, f, l + 0.08, r - 0.42, line, line + 0.08, -0.135, INDIGO)
		return
	_plate(k, f, l, r, y + 0.07, y + h - 0.07, -0.125, Color("8fd3e0"))
	_plate(k, f, l, r, y + 0.07, y + h * 0.3, -0.135, TEAL)
	k.tri(f * Vector3(r, y + h * 0.3, -0.135), f * Vector3(l, y + h * 0.3, -0.135), f * Vector3(lerpf(l, r, 0.7), y + h * 0.62, -0.135), Color("6fae6b"))
	_cabin_mark(k, f, lerpf(l, r, 0.56), y + h * 0.42, w * 0.36, -0.15, VERMILION, CREAM)


## Slatted bench that looks towards -Z.
static func _station_bench(k: CityMesh, f: Transform3D) -> void:
	for i in 3:
		k.box(f, 0, 0.42, -0.18 + i * 0.16, 1.9, 0.05, 0.13, Color("c98a58"))
	for y: float in [0.62, 0.8]:
		k.box(f, 0, y, 0.25, 1.9, 0.13, 0.05, Color("b97a4c"))
	for x: float in [-0.75, 0.75]:
		k.box(f, x, 0, 0.0, 0.08, 0.42, 0.44, INK)
		k.box(f, x, 0.42, 0.29, 0.08, 0.5, 0.05, INK)


## Height of the underside of the canopy, whose wings rise from a gutter over the axis.
static func _canopy_y(x: float) -> float:
	return 13.2 + 0.03 * x * x


## Butterfly roof on three trusses. The corner the cabins leave through stays open: its post stands between both
## cables instead.
static func _station_canopy(k: CityMesh, t: Transform3D) -> void:
	for post: Vector2 in [Vector2(-7.2, 5.2), Vector2(7.2, 5.2), Vector2(7.2, -5.2), Vector2(7.2, -0.8), Vector2(-7.2, -0.8), Vector2(-4.83, -5.2)]:
		k.box(t, post.x, DECK_Y + 0.3, post.y, 0.4, _canopy_y(post.x) - DECK_Y - 0.3, 0.4, INDIGO)
		k.box(t, post.x, DECK_Y, post.y, 0.6, 0.3, 0.6, INK)
		k.box(t, post.x, DECK_Y + 2.7, post.y, 0.48, 0.1, 0.48, BRASS)
		# The cabins brush past the middle post of the west side, so it carries no lamp.
		if post != Vector2(-7.2, -0.8):
			_post_lamp(k, t.translated_local(Vector3(post.x, DECK_Y + 3.1, post.y)), -signf(post.x))
	var knots: Array[float] = [0.0, 1.9, 3.75, 5.6, 7.45, 9.3]
	var coral := Color("f58f6c")
	var bays := 8
	var was := k.kind
	for s: float in [-1.0, 1.0]:
		for i in knots.size() - 1:
			var a := Vector3(s * knots[i], _canopy_y(knots[i]), 0)
			var b := Vector3(s * knots[i + 1], _canopy_y(knots[i + 1]), 0)
			var up := Vector3(0, 0.22, 0)
			for n in bays:
				var z0 := Vector3(0, 0, -6.5 + 13.0 * n / bays)
				var z1 := Vector3(0, 0, -6.5 + 13.0 * (n + 1) / bays)
				_face(k, t * (a + up + z0), t * (b + up + z0), t * (b + up + z1), t * (a + up + z1), Vector3.UP, CityMesh.shade(coral, 0.1 if n % 2 else -0.05))
			var end := Vector3(0, 0, 6.5)
			k.kind = CityMesh.WOOD
			_face(k, t * (a - end), t * (b - end), t * (b + end), t * (a + end), Vector3.DOWN, Color("f4c98f"))
			k.kind = was
			for z: float in [-6.5, 6.5]:
				k.strut(t * (a + up * 0.6 + Vector3(0, 0, z)), t * (b + up * 0.6 + Vector3(0, 0, z)), 0.14, 0.36, CREAM)
			if i > 0 and i < 4:
				_bar(k, t * (a - Vector3(0, 0.07, 6.4)), t * (a + Vector3(0, -0.07, 6.4)), 0.16, INDIGO)
		# Eaves: the beam over the posts and the gutter along the tip.
		k.box(t, s * 7.2, 14.38, 0, 0.3, 0.36, 12.6, INDIGO)
		k.box(t, s * 9.36, _canopy_y(9.3) - 0.04, 0, 0.2, 0.32, 13.2, INDIGO)
		k.strut(t * Vector3(s * 7.2, 12.9, 5.1), t * Vector3(s * 7.2, 14.4, 3.5), 0.2, 0.2, INDIGO)
		k.strut(t * Vector3(s * 7.2, 12.9, -0.9), t * Vector3(s * 7.2, 14.4, -2.4), 0.2, 0.2, INDIGO)
	k.box(t, 0, 13.36, 0, 0.6, 0.12, 13.2, CityMesh.shade(INDIGO, -0.2))
	for z: float in [-5.2, -0.8, 5.2]:
		_station_truss(k, t.translated_local(Vector3(0, 0, z)), knots, -4.83 if z < -5.0 else -7.2)
	# The gutter drains through a pipe along the south truss, down the corner post and the wall of the hall.
	var pipe: Array[Vector3] = [Vector3(0, 13.3, 5.46), Vector3(0, 12.66, 5.46), Vector3(-6.9, 12.56, 5.46), Vector3(-6.9, 5.8, 5.46)]
	for i in pipe.size() - 1:
		_bar(k, t * pipe[i], t * pipe[i + 1], 0.13, TEAL)
	_bar(k, t * Vector3(-6.9, 5.4, 5.62), t * Vector3(-6.9, 0.1, 5.62), 0.13, TEAL)
	for y: float in [1.4, 3.6]:
		k.box(t, -6.9, y, 5.6, 0.22, 0.07, 0.2, BRASS)
	_station_clock(k, t.translated_local(Vector3(0, 11.72, 5.2)), 0.85)
	# Blade sign on the corner of the avenue, read by whoever comes along it.
	var blade := t.translated_local(Vector3(-8.35, 7.0, 5.2))
	for y: float in [0.3, 2.2]:
		k.box(blade, 0.55, y, 0, 1.0, 0.1, 0.1, INK)
	k.box(blade, 0, 0, 0, 1.5, 2.6, 0.16, BRASS)
	k.box(blade, 0, 0.08, 0, 1.34, 2.44, 0.22, TEAL)
	for side: Transform3D in [blade, blade * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)]:
		_cabin_mark(k, side, 0, 0.95, 0.95, -0.125, CREAM, TEAL)
		_plate(k, side, -0.5, 0.5, 0.55, 0.65, -0.125, BRASS)
		_plate(k, side, -0.5, 0.5, 0.33, 0.43, -0.125, BRASS)


## Truss under the canopy: a level tie from `west` to the east post, and a rib that follows the roof to both tips.
static func _station_truss(k: CityMesh, t: Transform3D, knots: Array[float], west: float) -> void:
	k.box(t, (west + 7.2) / 2, 12.8, 0, 7.2 - west, 0.26, 0.24, INDIGO)
	for s: float in [-1.0, 1.0]:
		for i in range(1, knots.size() - 1):
			_bar(k, t * Vector3(s * knots[i], _canopy_y(knots[i]) - 0.12, 0), t * Vector3(s * knots[i + 1], _canopy_y(knots[i + 1]) - 0.12, 0), 0.2, INDIGO)
		if s * 7.2 < west:
			continue
		for i in [2, 3]:
			var x: float = knots[i]
			_bar(k, t * Vector3(s * x, 12.95, 0), t * Vector3(s * x, _canopy_y(x) - 0.1, 0), 0.12, INDIGO)
			_bar(k, t * Vector3(s * x, 12.95, 0), t * Vector3(s * minf(knots[i + 1], 7.2), _canopy_y(minf(knots[i + 1], 7.2)) - 0.15, 0), 0.12, INDIGO)
		k.strut(t * Vector3(s * 7.2, 13.3, 0), t * Vector3(s * 9.1, 15.5, 0), 0.18, 0.18, INDIGO)
		_glow(k, t, s * 3.0, 12.74, 0, 2.4, 0.14)


## Lamp on an arm that reaches over the deck.
static func _post_lamp(k: CityMesh, t: Transform3D, side: float) -> void:
	k.strut(t * Vector3(side * 0.18, 0, 0), t * Vector3(side * 0.85, 0.3, 0), 0.07, 0.07, INK)
	k.cylinder(t.translated_local(Vector3(side * 0.85, 0.06, 0)), 0.27, 0.07, 0.24, 8, TEAL)
	k.under(t.translated_local(Vector3(side * 0.85, 0.06, 0)), 0.27, TEAL, 8)
	_glow(k, t, side * 0.85, -0.02, 0, 0.24, 0.24)


## Clock with a dial on both sides, hung from the tie above it.
static func _station_clock(k: CityMesh, t: Transform3D, r: float) -> void:
	k.box(t, 0, r - 0.05, 0, 0.12, 0.35, 0.12, INK)
	for f: Transform3D in [t, t * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)]:
		var axle := f * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)
		k.cylinder(axle, r, r, 0.16, 16, BRASS)
		k.cylinder(axle.translated_local(Vector3(0, 0.16, 0)), r * 0.88, r * 0.88, 0.02, 16, CREAM)
		for i in 12:
			var spoke := f * Transform3D(Basis(Vector3.BACK, TAU * i / 12), Vector3.ZERO)
			_plate(k, spoke, -0.03, 0.03, r * (0.62 if i % 3 == 0 else 0.72), r * 0.82, -0.19, INDIGO)
		for hand: Vector2 in [Vector2(137.5, 0.45), Vector2(210.0, 0.7)]:
			_plate(k, f * Transform3D(Basis(Vector3.BACK, deg_to_rad(hand.x)), Vector3.ZERO), -0.04, 0.04, -0.1, r * hand.y, -0.2, INK)


## What turns the wheel: a slim gear case below it, inside the way of the cabins, and the motor that hangs over it.
static func _station_drive(k: CityMesh, t: Transform3D, y: float) -> void:
	k.cylinder(t.translated_local(Vector3(0, DECK_Y, 0)), 0.88, 0.84, 0.38, 12, Color("f2b33d"))
	k.cylinder(t.translated_local(Vector3(0, DECK_Y + 0.38, 0)), 0.72, 0.66, 2.22, 8, TEAL, false)
	k.cylinder(t.translated_local(Vector3(0, DECK_Y + 2.6, 0)), 0.76, 0.76, 0.12, 8, BRASS)
	k.under(t.translated_local(Vector3(0, DECK_Y + 2.6, 0)), 0.76, BRASS, 8)
	k.cylinder(t.translated_local(Vector3(0, y - 1.35, 0)), 0.38, 1.6, 0.55, 12, INDIGO, false)
	k.under(t.translated_local(Vector3(0, y - 1.35, 0)), 0.38, INDIGO, 12)
	k.cylinder(t.translated_local(Vector3(0, y - 0.8, 0)), 1.6, 1.6, 0.34, 12, TEAL)
	k.under(t.translated_local(Vector3(0, y - 0.8, 0)), 1.6, TEAL, 12)
	for i in 4:
		var f := t * Transform3D(Basis(Vector3.UP, PI / 8 + i * PI / 2), Vector3.ZERO)
		for n in 4:
			k.box(f, 0, DECK_Y + 1.5 + n * 0.2, -0.64, 0.36, 0.08, 0.08, INK)
	var motor := t.translated_local(Vector3(0, y + 0.3, 0))
	k.cylinder(motor, 0.42, 0.42, 0.95, 10, VERMILION)
	for n in 2:
		k.cylinder(motor.translated_local(Vector3(0, 0.2 + n * 0.35, 0)), 0.52, 0.52, 0.1, 10, CityMesh.shade(VERMILION, -0.2))
	k.box(motor, 0, 0.95, 0, 1.1, 0.14, 1.1, INDIGO)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_bar(k, motor * Vector3(corner.x * 0.48, 1.0, corner.y * 0.48), t * Vector3(corner.x * 1.9, 13.2, corner.y * 0.8), 0.1, INDIGO)


## Rollers that hold both cables down where they climb out, on an arm across the post that stands between them.
## They ride above the grip of a passing cabin.
static func _station_saddles(k: CityMesh) -> void:
	var u := 0.187
	var over := Vector3(0, 0.62, 0)
	k.strut(cable_at(0, u, -CABLE_SIDE - 0.2) + over, cable_at(0, u, CABLE_SIDE + 0.2) + over, 0.2, 0.12, INDIGO)
	for side: float in [-CABLE_SIDE, CABLE_SIDE]:
		var a := cable_at(0, u - 0.02, side)
		var b := cable_at(0, u + 0.02, side)
		k.strut(a + over * 0.9, b + over * 0.9, 0.22, 0.1, INK)
		for i in 3:
			k.strut(a.lerp(b, i * 0.5) + over * 0.78 - Vector3(0.16, 0, 0), a.lerp(b, i * 0.5) + over * 0.78 + Vector3(0.16, 0, 0), 0.12, 0.12, BRASS)


## Cabin of the operator, in the corner of the deck the cabins never sweep.
static func _station_booth(k: CityMesh, t: Transform3D) -> void:
	k.box(t, 0, 0, 0, 2.3, 1.0, 3.2, CREAM)
	k.box(t, 0, 0.005, 0, 2.36, 0.215, 3.26, TEAL)
	k.box(t, 0, 1.0, 0, 2.4, 0.08, 3.3, BRASS)
	k.box(t, 0, 1.08, 0, 2.1, 1.3, 3.0, INDIGO)
	for i in 4:
		var wide := 2.3 if i % 2 == 0 else 3.2
		var out := 1.6 if i % 2 == 0 else 1.15
		var turn := Basis(Vector3.UP, i * PI / 2)
		var f := t * Transform3D(turn, turn * Vector3(0, 0, -out))
		_plate(k, f, -wide / 2 + 0.12, wide / 2 - 0.12, 1.08, 2.38, 0.02, Color.WHITE, CityMesh.GLASS)
		for x: float in [-wide / 2 + 0.07, 0.0]:
			k.box(f, x, 1.08, 0.06, 0.12, 1.3, 0.12, CREAM)
	k.box(t, 0, 2.38, 0, 2.8, 0.16, 3.6, VERMILION)
	k.box(t, 0, 2.54, 0, 2.0, 0.1, 2.8, CityMesh.shade(VERMILION, -0.15))
	k.strut(t * Vector3(0.7, 2.6, 1.0), t * Vector3(0.7, 3.9, 1.0), 0.05, 0.05, INK)


## Fittings where people wait: a bench, readers beside the gate, the edge of the platform and the turning circle.
static func _station_gallery(k: CityMesh, t: Transform3D) -> void:
	_station_bench(k, t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(GALLERY_BENCH.x, DECK_Y, GALLERY_BENCH.y)))
	k.box(t, GALLERY_X + 0.42, DECK_Y + 0.02, 0, 0.3, 0.02, 10.0, BRASS)
	for s: float in [-1.0, 1.0]:
		var reader := t.translated_local(Vector3(GALLERY_X + 0.18, DECK_Y, s * 1.05))
		k.box(reader, 0, 0, 0, 0.26, 1.05, 0.3, TEAL)
		k.box(reader, 0, 1.05, 0, 0.32, 0.08, 0.36, CREAM)
		k.box(reader, 0.14, 0.7, 0, 0.04, 0.2, 0.18, BRASS)
	# Switch cabinet, clear of the cabins on their way out.
	k.box(t, 3.1, DECK_Y, -4.75, 1.3, 1.5, 0.55, TEAL)
	k.box(t, 3.1, DECK_Y + 1.5, -4.75, 1.4, 0.08, 0.65, CREAM)
	for x: float in [2.8, 3.4]:
		k.box(t, x, DECK_Y + 0.15, -4.46, 0.54, 1.2, 0.04, CityMesh.shade(TEAL, 0.15))
	var n := 24
	for i in n:
		var a := Vector3(cos(TAU * i / n), 0, sin(TAU * i / n))
		var b := Vector3(cos(TAU * (i + 1) / n), 0, sin(TAU * (i + 1) / n))
		var up := Vector3(0, DECK_Y + 0.02, 0)
		k.quad(t * (b * 1.1 + up), t * (b * 3.95 + up), t * (a * 3.95 + up), t * (a * 1.1 + up), CityMesh.shade(INDIGO, 0.22 if i % 2 else 0.16))
		k.quad(t * (b * 3.95 + up), t * (b * 4.1 + up), t * (a * 4.1 + up), t * (a * 3.95 + up), Color("f2b33d"))


## Boarding deck of the cable-car station, and the stair up its east flank in the station's frame: the x of its
## inner edge, its width, where it starts and where it lands, and the length of the rest halfway up and of the
## landing at the top. People stay in the gallery east of `GALLERY_X`; the cabins turn west of it.
const DECK_Y := 5.8
const STAIR_IN := 8.2
const STAIR_W := 1.6
const STAIR_FOOT := -8.4
const STAIR_TOP := 3.3
const STAIR_REST := 1.4
const STAIR_HEAD := 1.8
const GALLERY_X := 4.4
## Bench of the gallery, as x and z in the same frame.
const GALLERY_BENCH := Vector2(6.72, -3.0)
## Height of a parapet over the treads.
const PARAPET := 0.95


## Masonry stair between two parapets, in two flights with a rest between them. A store fills the space below.
static func _station_stair(k: CityMesh, t: Transform3D) -> void:
	var run := (STAIR_TOP - STAIR_FOOT - STAIR_REST) / 2
	var half := DECK_Y / 2
	var x0 := STAIR_IN
	var x1 := STAIR_IN + STAIR_W
	var mid := (x0 + x1) / 2
	var end := STAIR_TOP + STAIR_HEAD
	var thick := 0.16
	var wall := Color("e4c79a")
	# The treads along the stair, as (z, y) knots.
	var line: Array[Vector2] = [Vector2(STAIR_FOOT, 0), Vector2(STAIR_FOOT + run, half), Vector2(STAIR_FOOT + run + STAIR_REST, half), Vector2(STAIR_TOP, DECK_Y), Vector2(end, DECK_Y)]
	var was := k.kind
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		# The inner parapet opens at the top, where people step over to the deck.
		for inner: bool in [false, true]:
			var rise := 0.0 if inner and i == 3 else PARAPET
			var west := x0 if inner else x1 - thick
			var east := west + thick
			k.kind = CityMesh.PLASTER
			k.quad2(t * Vector3(east, 0, b.x), t * Vector3(east, 0, a.x), t * Vector3(east, a.y + rise, a.x), t * Vector3(east, b.y + rise, b.x), wall, CREAM)
			k.quad2(t * Vector3(west, 0, a.x), t * Vector3(west, 0, b.x), t * Vector3(west, b.y + rise, b.x), t * Vector3(west, a.y + rise, a.x), wall, CREAM)
			k.kind = was
			if rise > 0.0:
				var x := west + thick / 2
				k.strut(t * Vector3(x, a.y + rise + 0.04, a.x), t * Vector3(x, b.y + rise + 0.04, b.x), 0.26, 0.08, INDIGO)
				k.strut(t * Vector3(x, a.y + rise + 0.14, a.x), t * Vector3(x, b.y + rise + 0.14, b.x), 0.06, 0.06, BRASS)
	k.kind = CityMesh.PLASTER
	k.box(t, mid, 0, end - thick / 2, STAIR_W, DECK_Y + PARAPET, thick, wall)
	# The stair is built against the hall: masonry fills the hand's breadth between them, under the eave of the deck.
	k.box(t, (7.5 + x0) / 2, 0, (end - 5.5) / 2, x0 - 7.5, 5.38, end + 5.5, wall)
	k.kind = was
	k.box(t, mid, DECK_Y + PARAPET, end - thick / 2, STAIR_W + 0.1, 0.08, 0.26, INDIGO)
	k.box(t, x1 + 0.02, 0, (STAIR_FOOT + end) / 2, 0.05, 0.8, end - STAIR_FOOT, TEAL)
	k.box(t, mid, 0, end + 0.02, STAIR_W + 0.1, 0.8, 0.05, TEAL)
	k.box(t, (7.5 + x0) / 2, 0, end + 0.02, x0 - 7.5, 0.8, 0.05, TEAL)
	k.faced_box(t, x1 + 0.035, 0, (STAIR_FOOT + end) / 2, 0.07, DADO_FOOT, end - STAIR_FOOT, STONE, CityMesh.STONE)
	k.faced_box(t, (7.5 + x1) / 2, 0, end + 0.035, x1 - 7.4, DADO_FOOT, 0.07, STONE, CityMesh.STONE)
	_station_dado(k, t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, end + 0.045)), -x1 - 0.05, -7.5)
	for x: float in [x0 + thick / 2, x1 - thick / 2]:
		k.box(t, x, 0, STAIR_FOOT - 0.06, 0.3, PARAPET + 0.25, 0.3, CREAM)
		k.box(t, x, PARAPET + 0.25, STAIR_FOOT - 0.06, 0.38, 0.08, 0.38, INDIGO)
		k.ball(t.translated_local(Vector3(x, PARAPET + 0.42, STAIR_FOOT - 0.06)), Vector3(0.2, 0.2, 0.2), 8, 5, BRASS)
	var step := Color("c9c4bb")
	for flight in 2:
		var from := line[flight * 2]
		for i in 16:
			# Riser and tread only: the parapets hide the rest of the block.
			var a := t * Vector3(x0 + thick, from.y + i * half / 16, from.x + i * run / 16)
			var across := t.basis * Vector3(STAIR_W - thick * 2, 0, 0)
			var rise := t.basis * Vector3(0, half / 16, 0)
			var tread := t.basis * Vector3(0, 0, run / 16)
			var col := CityMesh.shade(step, -0.05 if i % 2 else 0.0)
			_face(k, a, a + across, a + across + rise, a + rise, -tread, col)
			_face(k, a + rise, a + rise + across, a + rise + across + tread, a + rise + tread, rise, col)
	k.box(t, mid, half - 0.2, line[1].x + STAIR_REST / 2, STAIR_W - thick * 2, 0.2, STAIR_REST, step)
	k.box(t, mid - thick / 2, DECK_Y - 0.2, STAIR_TOP + STAIR_HEAD / 2 - thick / 2, STAIR_W - thick, 0.2, STAIR_HEAD - thick, step)
	# Outer face, towards the side street: piers, the name with the way to the first step, posters and store windows.
	var side := t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(x1, 0, 0))
	_station_dado(k, side.translated_local(Vector3(0, 0, -0.045)), STAIR_FOOT, end)
	for pier: Vector2 in [Vector2(-3.25, 3.72), Vector2(end - 0.2, 6.6)]:
		k.trim_box(side, pier.x, 0.8, -0.05, 0.36, pier.y - 0.8, 0.1, CREAM)
	_station_name(k, side, -1.15, 2.6, 3.4, 0.72)
	for i in 3:
		var tip := -2.4 + i * 0.32
		for s: float in [-1.0, 1.0]:
			k.strut(side * Vector3(tip, 1.8, -0.04), side * Vector3(tip + 0.24, 1.8 + s * 0.26, -0.04), 0.08, 0.1, VERMILION, side.basis.z)
	_station_notice(k, side, -4.7, 1.0, 0.95, 1.3, false)
	_station_notice(k, side, 3.6, 1.1, 1.05, 1.45, true)
	_station_notice(k, t * Transform3D(Basis(Vector3.UP, PI), Vector3(mid, 0, end)), 0, 1.2, 1.2, 1.7, false)
	for z: float in [1.7, 3.6]:
		_station_window(k, side, z, 3.3, 1.1, 0.9, 2)
	# Store under the upper flight: a ledged door with a lamp over it.
	k.box(t, x1 + 0.03, 0.8, 1.7, 0.06, 1.42, 1.14, INDIGO)
	k.box(t, x1 + 0.06, 0.8, 1.7, 0.04, 1.34, 0.98, CityMesh.shade(TEAL, -0.18))
	for y: float in [1.0, 1.84]:
		k.box(t, x1 + 0.09, y, 1.7, 0.03, 0.12, 0.98, CityMesh.shade(TEAL, -0.34))
	k.box(t, x1 + 0.1, 1.42, 2.05, 0.04, 0.16, 0.05, BRASS)
	k.box(t, x1 + 0.08, 2.5, 1.7, 0.14, 0.1, 0.3, INK)
	k.kind = CityMesh.NEON
	k.box(t, x1 + 0.1, 2.38, 1.7, 0.1, 0.12, 0.22, Color("fff0c2"))
	k.kind = was
	k.contact(t * Vector3(x1 + 0.3, 0.075, (STAIR_FOOT + end) / 2), 1.2, 0.4)


## Rails round the deck with a gap where the stair lands, and the barrier with its gate between the gallery
## and the cabins.
static func _station_rails(k: CityMesh, t: Transform3D) -> void:
	var end := STAIR_TOP + STAIR_HEAD
	var runs: Array[Array] = [
		[Vector2(7.2, -5.2), Vector2(7.2, STAIR_TOP)], [Vector2(7.2, STAIR_TOP), Vector2(STAIR_IN, STAIR_TOP)],
		[Vector2(7.2, end), Vector2(STAIR_IN, end)], [Vector2(-7.2, -5.2), Vector2(7.2, -5.2)], [Vector2(-7.2, -5.2), Vector2(-7.2, 5.2)],
		[Vector2(GALLERY_X, -5.2), Vector2(GALLERY_X, -0.7)], [Vector2(GALLERY_X, 0.7), Vector2(GALLERY_X, 5.2)]]
	for run: Array in runs:
		var a: Vector2 = run[0]
		var b: Vector2 = run[1]
		var n := maxi(1, ceili(a.distance_to(b) / 2.4))
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			k.box(t, p.x, DECK_Y, p.y, 0.1, 1.0, 0.1, INDIGO)
		k.strut(t * Vector3(a.x, DECK_Y + 1.07, a.y), t * Vector3(b.x, DECK_Y + 1.07, b.y), 0.14, 0.14, BRASS)
		k.strut(t * Vector3(a.x, DECK_Y + 0.55, a.y), t * Vector3(b.x, DECK_Y + 0.55, b.y), 0.06, 0.06, INDIGO)
	# Gate to the cabins: two taller posts and a pair of leaves, kept shut until a cabin stops.
	for s: float in [-1.0, 1.0]:
		k.box(t, GALLERY_X, DECK_Y, s * 0.7, 0.16, 1.3, 0.16, INDIGO)
		k.box(t, GALLERY_X, DECK_Y + 1.3, s * 0.7, 0.22, 0.06, 0.22, INK)
		k.box(t, GALLERY_X, DECK_Y + 0.2, s * 0.33, 0.05, 0.8, 0.6, VERMILION)
		k.box(t, GALLERY_X - 0.03, DECK_Y + 0.72, s * 0.33, 0.03, 0.12, 0.5, CREAM)
	# Lighter boards where people walk from the stair to the gate.
	k.box(t, (GALLERY_X + 7.2) / 2, DECK_Y, 0, 7.2 - GALLERY_X - 0.3, 0.02, 10.0, CityMesh.shade(INDIGO, 0.12))


static func gondola() -> CityMesh:
	var k := CityMesh.new()
	var t := Transform3D.IDENTITY
	k.box(t, 0, -1.6, 0, 0.12, 1.6, 0.12, INK)
	k.box(t, 0, -0.1, 0, 0.3, 0.3, 0.8, INK)
	k.cylinder(t.translated(Vector3(0, -4.2, 0)), 0.9, 1.25, 0.9, 12, CityMesh.shade(VERMILION, -0.15), false, VERMILION)
	k.cylinder(t.translated(Vector3(0, -3.3, 0)), 1.25, 1.2, 1.1, 12, CityBuildings.GLASS_LOW, false, CityBuildings.GLASS_HIGH)
	k.cylinder(t.translated(Vector3(0, -4.35, 0)), 0.7, 0.9, 0.15, 12, INK)
	# The floor seen from the street: a lid turned over. Without it the cabin was a shell open below, and from
	# under the cable one looked into the back of its own walls.
	k.cylinder(Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -4.34, 0)), 0.7, 0.7, 0.01, 12, CityMesh.shade(VERMILION, -0.45))
	for i in 6:
		var a := TAU * i / 6
		k.box(t, cos(a) * 1.22, -3.35, sin(a) * 1.22, 0.14, 1.2, 0.14, CREAM)
	k.cylinder(t.translated(Vector3(0, -3.4, 0)), 1.32, 1.32, 0.14, 12, BRASS)
	k.cylinder(t.translated(Vector3(0, -2.2, 0)), 1.45, 0.3, 0.6, 12, CREAM, true, Color.WHITE)
	k.under(t.translated(Vector3(0, -2.2, 0)), 1.45, CityMesh.shade(CREAM, -0.25))
	return k


## Street-duel ring: inlaid disc with lit studs around it. The panels of light go to `veil` and their symbols to `light`.
static func duel_ring(k: CityMesh, veil: CityMesh, light: CityMesh, center := CityLayout.RING) -> void:
	var t := Transform3D(Basis(), Vector3(center.x, CityLayout.RING_FLOOR.y, center.y))
	var n := 48
	k.kind = CityMesh.PAVE
	var bands: Array[Array] = [[0.0, 1.6, BRASS, BRASS], [1.6, 3.4, Color("8d8b88"), Color("807e7c")], [3.4, 5.6, Color("5c6266"), Color("525a5e")], [5.6, 5.95, CREAM, CREAM], [6.0, 7.1, Color("454c52"), Color("3e464c")], [7.1, 7.5, CREAM, CREAM]]
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var pa := Vector3(cos(a), 0, sin(a))
		var pb := Vector3(cos(b), 0, sin(b))
		for band in bands:
			var c: Color = band[2] if int(i / 8.0) % 2 == 0 else band[3]
			k.quad(t * (pb * band[0]), t * (pb * band[1]), t * (pa * band[1]), t * (pa * band[0]), c)
		k.quad(t * (pb * 7.8 - Vector3(0, 0.07, 0)), t * (pa * 7.8 - Vector3(0, 0.07, 0)), t * (pa * CityLayout.RING_FLOOR.x), t * (pb * CityLayout.RING_FLOOR.x), CityMesh.shade(STONE, 0.1))
		if i % 6 == 0:
			for s in 5:
				var u := lerpf(3.5, 5.4, s / 5.0)
				var p := pa.rotated(Vector3.UP, s * 0.07)
				k.box(t * Transform3D(Basis(Vector3.UP, -a), p * u), 0, 0.005, 0, 0.34, 0.012, 0.5 - s * 0.08, CREAM)
	# Light inlays, then projector bases with translucent panels. South and north stay open.
	k.kind = CityMesh.NEON
	for band: Vector2 in [Vector2(5.95, 6.05), Vector2(3.36, 3.44), Vector2(7.1, 7.16)]:
		for i in n:
			var pa := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / n) + Vector3(0, 0.006, 0)
			var pb := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / n) + Vector3(0, 0.006, 0)
			k.quad(t * Vector3(pa.x * band.x, 0.01, pa.z * band.x), t * Vector3(pa.x * band.y, 0.01, pa.z * band.y), t * Vector3(pb.x * band.y, 0.01, pb.z * band.y), t * Vector3(pb.x * band.x, 0.01, pb.z * band.x), Color("5fe0e6"))
	k.kind = CityMesh.PAINT
	for i in 8:
		var a := TAU * (i + 0.5) / 8
		var p := t.translated(Vector3(cos(a) * 9.0, 0, sin(a) * 9.0))
		k.cylinder(p, 0.32, 0.24, 0.28, 8, INK)
		k.cylinder(p.translated(Vector3(0, 0.28, 0)), 0.15, 0.13, 0.75, 8, Color("d8d4cb"))
		k.kind = CityMesh.NEON
		k.cylinder(p.translated(Vector3(0, 1.03, 0)), 0.16, 0.16, 0.1, 8, Color("5fe0e6"))
		k.kind = CityMesh.PAINT
		if i % 4 == 1:
			continue
		var mid := TAU * (i + 1) / 8
		var wide := 2.0 * 9.0 * sin(PI / 8) - 1.5
		var face := t * Transform3D(Basis(Vector3.UP, PI / 2 - mid), Vector3(cos(mid), 0, sin(mid)) * 9.0 * cos(PI / 8))
		k.box(face, 0, 0, 0, wide + 0.3, 0.3, 0.6, Color("5a5f66"))
		k.box(face, 0, 0.3, 0, wide, 0.12, 0.34, INK)
		k.kind = CityMesh.NEON
		k.box(face, 0, 0.42, 0, wide - 0.2, 0.05, 0.12, Color("5fe0e6"))
		k.kind = CityMesh.PAINT
		CityBuildings.holo_panel(light, veil, face.translated_local(Vector3(0, 1.32, 0)), Vector2(wide - 0.1, 1.5), Color("5fe0e6"), i % 4)
