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
		k.strut(t * (pa * r * 0.87 + z * 1.6), t * (pb * r * 0.87 + z * 1.6), 0.05, 0.12, INDIGO, t.basis.z)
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
	var n := 60
	for i in n:
		var u := (i + 0.5) / n
		var z := lerpf(CityLayout.STAIR_Z0, CityLayout.STAIR_Z1, u)
		var h := y * float(i + 1) / n
		k.box(Transform3D.IDENTITY, CityLayout.STAIR_X, h - 0.35, z, 6.0, 0.35, 0.44, Color("c4beb1") if i % 2 else Color("b8b2a5"))
	for s: float in [-1.0, 1.0]:
		var x := CityLayout.STAIR_X + s * 3.4
		k.strut(Vector3(x, 0.2, CityLayout.STAIR_Z0), Vector3(x, y + 0.2, CityLayout.STAIR_Z1), 0.8, 1.4, Color("bab6b2"))
		k.strut(Vector3(x, 0.95, CityLayout.STAIR_Z0), Vector3(x, y + 0.95, CityLayout.STAIR_Z1), 0.95, 0.2, STONE)
		# Masonry under the flight, down into the slope: without it the stair is a ramp in the air.
		var face := CityLayout.STAIR_X + s * 3.74
		_face(k, Vector3(face, -0.4, CityLayout.STAIR_Z0), Vector3(face, -0.4, CityLayout.STAIR_Z1), Vector3(face, y, CityLayout.STAIR_Z1), Vector3(face, 0.0, CityLayout.STAIR_Z0),
			Vector3(s, 0, 0), Color("a9a5a1"))
	# The lanterns beside the stair stand on the grass, each on a plinth let into the slope.
	for at in stair_lanterns():
		k.box(Transform3D.IDENTITY, at.x, at.y - 1.3, at.z, 0.9, 1.22, 0.9, Color("bab6b2"))
		k.box(Transform3D.IDENTITY, at.x, at.y - 0.08, at.z, 1.0, 0.08, 1.0, STONE)
	for i in 3:
		var z := STAIR_GATE_Z - i * STAIR_GATE_GAP
		var foot := maxf(0.0, (z - CityLayout.STAIR_Z0) / (CityLayout.STAIR_Z1 - CityLayout.STAIR_Z0) * y)
		_gate(k, Vector3(CityLayout.STAIR_X, foot, z), 4.1, 5.6)
		# The posts stand outside the stair walls, so up the flight each gets a pier built out of the slope.
		for s: float in [-1.0, 1.0]:
			var x := CityLayout.STAIR_X + s * 4.1
			var low := CityLayout.hill_y(Vector2(x, z)) - 0.7
			if foot - low > 0.9:
				k.box(Transform3D.IDENTITY, x, low, z, 1.1, foot - low - 0.1, 1.1, Color("bab6b2"))
				k.box(Transform3D.IDENTITY, x, foot - 0.1, z, 1.26, 0.1, 1.26, STONE)
	_gate(k, Vector3(CityLayout.STAIR_X, y, -101.5), 4.6, 6.6)
	# Paved court inside a kerb of dressed stone, with a processional way of long slabs to the hall.
	var court := Rect2(6, -126, 28, 26)
	var top := y + 0.01
	k.kind = CityMesh.PAVE
	k.quad(Vector3(court.position.x, top, court.end.y), Vector3(court.end.x, top, court.end.y), Vector3(court.end.x, top, court.position.y), Vector3(court.position.x, top, court.position.y), PAVING)
	k.kind = CityMesh.PAINT
	for s: float in [-1.0, 1.0]:
		k.box(Transform3D.IDENTITY, court.get_center().x + s * court.size.x / 2, y - 0.3, court.get_center().y, 0.4, 0.36, court.size.y + 0.4, STONE)
		k.box(Transform3D.IDENTITY, court.get_center().x, y - 0.3, court.get_center().y + s * court.size.y / 2, court.size.x, 0.33, 0.4, STONE)
	for i in 6:
		for s: float in [-1.0, 1.0]:
			k.box(Transform3D.IDENTITY, 20 + s * 0.86, y - 0.3, -100.8 - i * 1.7, 1.68, 0.335, 1.66, CityMesh.shade(STONE, -0.24 if (i + int(s)) % 2 else -0.16))
	# Hall: stilted timber platform, deep curved roof, rope and bell.
	var t := Transform3D(Basis(Vector3.UP, PI), Vector3(20, y, -113.5))
	k.box(t, 0, 0, 4, 13, 0.9, 10, Color("aaa6a2"))
	for i in 3:
		k.box(t, 0, 0, -1.2 - i * 0.45, 5.0, 0.9 - (i + 1) * 0.22, 0.5, STONE)
	k.walls(t, 0, 0.9, 4.6, 9.6, 4.2, 6.6, Color("d9c4a2"), CREAM)
	# The deep eave keeps the wall, the doorway and the deck behind the columns in shade.
	k.dim(t * Vector3(4.8, 3.2, 1.26), t * Vector3(-4.8, 3.2, 1.26), t * Vector3(-4.8, 5.1, 1.26), t * Vector3(4.8, 5.1, 1.26), 0.0, 0.8)
	k.dim(t * Vector3(6.4, 0.92, -0.4), t * Vector3(-6.4, 0.92, -0.4), t * Vector3(-6.4, 0.92, 1.3), t * Vector3(6.4, 0.92, 1.3), 0.0, 0.75)
	for i in 5:
		var x := -5.6 + i * 2.8
		k.cylinder(t.translated_local(Vector3(x, 0.9, -0.4)), 0.24, 0.22, 4.4, 8, VERMILION)
		k.box(t, x, 5.0, -0.4, 0.8, 0.35, 0.9, WOOD)
	k.box(t, 0, 5.2, -0.4, 12.4, 0.35, 0.4, VERMILION)
	for x: float in [-3.4, 3.4]:
		for i in 8:
			k.box(t, x - 0.95 + i * 0.27, 1.2, 1.22, 0.09, 3.2, 0.08, WOOD)
		k.box(t, x, 2.7, 1.2, 2.2, 0.12, 0.1, WOOD)
	k.box(t, 0, 0.95, 1.22, 2.8, 3.6, 0.1, INDIGO)
	k.wind_key(t.translated_local(Vector3(0, 1.4, 1.1)), 2.5, BRASS)
	var roof := CityBuildings.new()
	roof.hip_roof(k, t.translated_local(Vector3(0, 0, -1.4)), 12.4, 11.0, 5.5, 3.6, 1.6, Color("3f7f86"))
	k.box(t, 0, 9.3, 4.1, 3.6, 0.5, 0.7, BRASS)
	for s: float in [-1.0, 1.0]:
		k.beam(t * Transform3D(Basis(Vector3.BACK, s * 0.9), Vector3(s * 1.9, 9.9, 4.1)), Vector3(1.8, 0.24, 0.3), BRASS)
	k.box(t, 0, 0.68, -1.2, 1.8, 0.9, 0.46, WOOD) # the offering box, on the top step
	k.cylinder(t.translated_local(Vector3(0, 1.9, -0.9)), 0.09, 0.09, 3.0, 6, CREAM)
	k.ball(t.translated_local(Vector3(0, 4.9, -0.9)), Vector3.ONE * 0.34, 10, 6, BRASS, CityMesh.shade(BRASS, 0.4))


## Stepped gate of our own: twin posts, brass collars and a hanging glass heart.
static func _gate(k: CityMesh, at: Vector3, half: float, h: float) -> void:
	var t := Transform3D(Basis(), at)
	for s: float in [-1.0, 1.0]:
		k.cylinder(t.translated(Vector3(s * half, 0, 0)), 0.36, 0.28, h, 10, VERMILION)
		k.cylinder(t.translated(Vector3(s * half, 0, 0)), 0.5, 0.46, 0.7, 10, INK)
		k.cylinder(t.translated(Vector3(s * half, h * 0.72, 0)), 0.42, 0.42, 0.2, 10, BRASS)
		k.beam(t * Transform3D(Basis(Vector3.BACK, s * 0.14), Vector3(s * half * 0.75, h + 0.36, 0)), Vector3(half * 0.95, 0.3, 0.8), INK)
	k.box(t, 0, h * 0.78, 0, half * 2.3, 0.34, 0.34, VERMILION)
	k.box(t, 0, h - 0.1, 0, half * 2.4, 0.4, 0.55, VERMILION)
	k.box(t, 0, h + 0.25, 0, half * 1.3, 0.24, 0.8, INK)
	k.box(t, 0, h * 0.78 + 0.3, 0, 0.7, h * 0.22 - 0.3, 0.3, BRASS)
	for i in 6:
		var x := (i - 2.5) * half * 0.3
		k.box(t, x, h * 0.78 - 0.7, 0, 0.3, 0.7, 0.03, CREAM)


static func bridge(k: CityMesh, b: CityLayout.Bridge) -> void:
	var c := Vector3(CityLayout.canal_x(b.z), 0, b.z)
	var n := 14
	var steel := b.style == "steel"
	var deck: Array[Color] = [Color("c2bcae"), Color("b6b0a3")]
	var rail := Color("f0743f") if steel else Color("bfbdba")
	var points: Array[Vector3] = []
	for i in n + 1:
		var s := lerpf(-1, 1, float(i) / n)
		points.append(c + Vector3(s * b.half_length, b.rise * (1.0 - s * s) + 0.02, 0))
	var z := Vector3(0, 0, b.width / 2)
	for i in n:
		var p := points[i]
		var q := points[i + 1]
		if steel:
			for s in 3:
				var a := p.lerp(q, s / 3.0)
				var e := p.lerp(q, (s + 0.94) / 3.0)
				k.quad(a + z, e + z, e - z, a - z, deck[(i * 3 + s) % 2])
		else:
			k.kind = CityMesh.PAVE
			k.quad(p + z, q + z, q - z, p - z, PAVING)
			k.kind = CityMesh.PAINT
		for s: float in [-1.0, 1.0]:
			var e := z * s
			# Dust and shade gather against the parapet.
			var lift := Vector3(0, 0.03, 0)
			var inner := e * (1.0 - 1.2 / b.width)
			k.dim(p + e + lift, q + e + lift, q + inner + lift, p + inner + lift, 0.55, 0.0)
			# Spandrel follows a lower arch so boats could pass.
			var u0 := lerpf(-1, 1, float(i) / n)
			var u1 := lerpf(-1, 1, float(i + 1) / n)
			var l0 := Vector3(p.x, lerpf(p.y - 0.5, -2.0, pow(absf(u0), 2.5)), 0)
			var l1 := Vector3(q.x, lerpf(q.y - 0.5, -2.0, pow(absf(u1), 2.5)), 0)
			l0.z = c.z
			l1.z = c.z
			var side := CityMesh.shade(rail, -0.12) if not steel else INDIGO
			if s > 0:
				k.quad(l0 + e, l1 + e, q + e, p + e, side)
			else:
				k.quad(l1 + e, l0 + e, p + e, q + e, side)
			var top := Vector3(0, 0.95, 0)
			k.strut(p + e + top, q + e + top, 0.22, 0.16, rail)
			k.strut(p + e, q + e, 0.34, 0.2, CityMesh.shade(rail, -0.15))
			if steel:
				k.strut(p + e + top * 0.5, q + e + top * 0.5, 0.05, 0.05, Color("8ff0ee"))
				if i % 2 == 0:
					k.box(Transform3D(Basis(), p + e), 0, 0, 0, 0.16, 1.05, 0.16, rail)
			else:
				for m in 3:
					k.box(Transform3D(Basis(), p.lerp(q, (m + 0.5) / 3.0) + e), 0, 0, 0, 0.16, 0.95, 0.18, CityMesh.shade(rail, 0.15))
	for sx: float in [0.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var post := Transform3D(Basis(), points[int(sx * n)] + z * s)
			# Sunk deep enough to count as a shadow caster, or the ball alone would drop a round shadow on the paving.
			k.box(post, 0, -0.45, 0, 0.42, 1.7, 0.42, rail)
			k.ball(post.translated(Vector3(0, 1.45, 0)), Vector3(0.24, 0.3, 0.24), 16, 10, BRASS)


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
		k.box(t, 0, 0.72, z * 2.2, 4.5, 0.3, 0.3, dark)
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
		k.box(side, 0, 8.02, -1.75, 4.3, 0.08, 0.8, Color("6f7378"))
		if i == 0:
			k.box(t, 0, 8.02, 0, 2.8, 0.08, 2.8, Color("6f7378"))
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
	k.cylinder(t.translated_local(Vector3(0, 8.44, 0)), 1.12, 1.12, top - 8.44, 14, CityMesh.shade(tint, -0.08))
	k.cylinder(t.translated_local(Vector3(0, top - 0.16, 0)), 1.2, 1.2, 0.16, 14, dark)
	for n in 14:
		f.box(t * Transform3D(Basis(Vector3.UP, TAU * n / 14), Vector3.ZERO), 0, 8.02, -1.34, 0.24, 0.2, 0.16, CityMesh.shade(BRASS, -0.2))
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
	k.box(house, 0, 0, 0, 2.56, 0.32, 2.56, tint)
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
			k.box(half * Transform3D(Basis(Vector3.UP, i * PI / 3), Vector3.ZERO), 0, 0.15, 0, 4.4, 0.07, 0.26, CityMesh.shade(BRASS, -0.25))
		k.cylinder(half.translated_local(Vector3(0, 0.15, 0)), 0.62, 0.55, 0.16, 12, CREAM)


static func _station(k: CityMesh) -> void:
	var c := CityLayout.CABLE[0]
	var t := Transform3D(Basis(), Vector3(c.x, 0, c.z))
	k.walls(t, 0, 0, 0, 15, 5.4, 11, Color("e4c79a"), CREAM)
	k.box(t, 0, 0, 0, 15.2, 0.8, 11.2, TEAL)
	k.box(t, 0, 5.4, 0, 16.4, 0.4, 12.6, INDIGO)
	for x: float in [-5.0, 5.0]:
		k.box(t, x, 1.2, -5.55, 3.4, 2.8, 0.2, Color.WHITE)
		k.glass(t * Vector3(x + 1.5, 1.35, -5.68), t * Vector3(x - 1.5, 1.35, -5.68), t * Vector3(x - 1.5, 3.85, -5.68), t * Vector3(x + 1.5, 3.85, -5.68))
		k.box(t, x, 1.35, -5.7, 0.12, 2.5, 0.1, Color.WHITE)
	k.box(t, 0, 0.05, -5.55, 3.6, 3.6, 0.3, TEAL)
	k.glass(t * Vector3(1.5, 0.2, -5.73), t * Vector3(-1.5, 0.2, -5.73), t * Vector3(-1.5, 3.4, -5.73), t * Vector3(1.5, 3.4, -5.73))
	k.box(t, 0, 0.2, -5.78, 0.1, 3.2, 0.1, Color.WHITE)
	k.box(t, 0, 4.15, -5.8, 11.0, 1.1, 0.3, VERMILION)
	k.text(t.translated_local(Vector3(0, 4.7, -6.0)), "CABLE CAR", 0.75, CREAM, 10.0)
	# Open boarding deck with a swooping double roof.
	# The corner the cabins leave through stays open: its post stands between both cables instead.
	for post: Vector3 in [Vector3(-7.2, 14.75, 5.2), Vector3(7.2, 14.75, 5.2), Vector3(7.2, 14.75, -5.2), Vector3(-7.2, 14.75, -0.8), Vector3(-4.83, 13.87, -5.2)]:
		k.box(t, post.x, 5.8, post.z, 0.4, post.y - 5.8, 0.4, INDIGO)
		k.box(t, post.x, 5.8, post.z, 0.6, 0.3, 0.6, INK)
	# Eaves beams under the raised wings and ties that carry the valley.
	for x: float in [-7.2, 7.2]:
		k.box(t, x, 14.32, 0, 0.3, 0.36, 10.8, INDIGO)
		k.strut(t * Vector3(x, 12.9, -0.8 if x < 0.0 else -5.1), t * Vector3(x, 14.4, -2.4 if x < 0.0 else -3.5), 0.22, 0.22, INDIGO)
		k.strut(t * Vector3(x, 12.9, 5.1), t * Vector3(x, 14.4, 3.5), 0.22, 0.22, INDIGO)
	k.box(t, 0, 12.86, 5.2, 14.4, 0.36, 0.26, INDIGO)
	k.box(t, 1.185, 12.86, -5.2, 12.03, 0.36, 0.26, INDIGO)
	for i in 7:
		k.box(t, -7.2 + i * 2.4, DECK_Y, 5.2, 0.1, 1.0, 0.1, INDIGO)
	k.box(t, 0, 6.8, 5.2, 14.4, 0.14, 0.14, BRASS)
	for s: float in [-1.0, 1.0]:
		for i in 5:
			var a := 0.1 + i * 0.1
			k.beam(t * Transform3D(Basis(Vector3.BACK, s * a), Vector3(s * (0.95 + i * 1.85), 13.3 + i * i * 0.13, 0)), Vector3(2.0, 0.22, 13.0), CityMesh.shade(Color("f58f6c"), 0.08 if i % 2 else -0.04))
	_bull_wheel(k, t, DECK_Y, c.y + CABLE_RISE)
	CityBuildings._note_door(t.translated_local(Vector3(0, 0, -5.7)), 0, 3.0)
	_station_stair(k, t)
	_station_rails(k, t)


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
	k.box(t, (7.5 + x0) / 2, 0, (end - 5.5) / 2, x0 - 7.5, 5.4, end + 5.5, wall)
	k.kind = was
	k.box(t, mid, DECK_Y + PARAPET, end - thick / 2, STAIR_W + 0.1, 0.08, 0.26, INDIGO)
	k.box(t, x1 + 0.02, 0, (STAIR_FOOT + end) / 2, 0.05, 0.8, end - STAIR_FOOT, TEAL)
	k.box(t, mid, 0, end + 0.02, STAIR_W + 0.1, 0.8, 0.05, TEAL)
	for x: float in [x0 + thick / 2, x1 - thick / 2]:
		k.box(t, x, 0, STAIR_FOOT - 0.06, 0.3, PARAPET + 0.25, 0.3, CREAM)
		k.box(t, x, PARAPET + 0.25, STAIR_FOOT - 0.06, 0.38, 0.08, 0.38, INDIGO)
		k.ball(t.translated_local(Vector3(x, PARAPET + 0.42, STAIR_FOOT - 0.06)), Vector3(0.2, 0.2, 0.2), 8, 5, BRASS)
	var step := Color("c9c4bb")
	for flight in 2:
		var from := line[flight * 2]
		for i in 16:
			k.box(t, mid, from.y + i * half / 16, from.x + (i + 0.5) * run / 16, STAIR_W - thick * 2, half / 16, run / 16, CityMesh.shade(step, -0.05 if i % 2 else 0.0))
	k.box(t, mid, half - 0.2, line[1].x + STAIR_REST / 2, STAIR_W - thick * 2, 0.2, STAIR_REST, step)
	k.box(t, mid - thick / 2, DECK_Y - 0.2, STAIR_TOP + STAIR_HEAD / 2 - thick / 2, STAIR_W - thick, 0.2, STAIR_HEAD - thick, step)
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
	for i in 6:
		var a := TAU * i / 6
		k.box(t, cos(a) * 1.22, -3.35, sin(a) * 1.22, 0.14, 1.2, 0.14, CREAM)
	k.cylinder(t.translated(Vector3(0, -3.4, 0)), 1.32, 1.32, 0.14, 12, BRASS)
	k.cylinder(t.translated(Vector3(0, -2.2, 0)), 1.45, 0.3, 0.6, 12, CREAM, true, Color.WHITE)
	return k


## Street-duel ring: inlaid disc with lit studs around it.
static func duel_ring(k: CityMesh, veil: CityMesh, center := CityLayout.RING) -> void:
	var t := Transform3D(Basis(), Vector3(center.x, 0.075, center.y))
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
		k.quad(t * (pb * 7.8 - Vector3(0, 0.07, 0)), t * (pa * 7.8 - Vector3(0, 0.07, 0)), t * (pa * 7.5), t * (pb * 7.5), CityMesh.shade(STONE, 0.1))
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
		CityBuildings.holo_panel(k, veil, face.translated_local(Vector3(0, 1.32, 0)), Vector2(wide - 0.1, 1.5), Color("5fe0e6"), i % 4)
