class_name CityArena
extends RefCounted
## Tide Cup stadium: a round clad drum with stepped buttresses under a ribbed shell. The shell ends in a cog
## around the open middle, where two arches carry the winding key that the whole town can see. A gate tower
## faces the street. Angle 0 looks south, to the gate; it grows towards the east.

const WHITE := Color("d8dde2")
const PALE := Color("bfc7d1")
const STEEL := Color("b2ada6")
const DARK := Color("3b323e")
const PLASTER := Color("cfc8bd")
const TEAL := Color("2f8f98")
const CORAL := Color("f0805f")
const NAVY := Color("2f4a68")
const AMBER := Color("ffb83d")
const BRASS := Color("d9a854")
const SIDES := 48
## Section of the shell, radius and height, from the cornice to the cog.
const SHELL: Array[Vector2] = [Vector2(24.0, 16.6), Vector2(23.4, 19.0), Vector2(21.4, 21.6), Vector2(18.2, 23.9), Vector2(14.6, 25.4), Vector2(12.6, 25.9)]
## What stands on the pavement at the foot of a side: eighth of the turn from the south, then x, z, width, height
## and depth in the frame of that side, with -Z towards the street. See CityCollision.
const STREET_SOLIDS: Array[Array] = [
	[2, 0.0, -0.1, 4.9, 3.3, 0.6], [3, 0.0, -0.1, 4.9, 3.3, 0.6], [4, 0.0, -0.1, 5.1, 3.3, 0.6], [5, 0.0, -0.1, 4.9, 3.3, 0.6], [6, 0.0, -0.1, 3.9, 3.3, 0.6],
	[3, 0.0, -0.7, 4.0, 1.05, 1.2], [3, 5.2, -1.3, 2.5, 0.75, 0.9], [3, -5.75, -0.6, 4.3, 0.6, 0.72],
	[4, 2.75, -0.75, 0.26, 0.95, 0.26], [4, -2.75, -0.75, 0.26, 0.95, 0.26], [4, 3.95, -0.3, 1.6, 0.3, 0.7],
	[4, -4.5, -0.75, 2.0, 1.23, 1.0], [4, 6.42, -0.68, 1.62, 1.38, 0.8],
	[5, 0.0, -0.7, 4.0, 1.05, 1.2], [5, 6.4, -0.6, 2.0, 0.6, 0.72], [5, 4.2, -0.5, 1.26, 1.06, 0.6], [5, -4.6, -0.2, 1.4, 1.6, 0.9],
]

## Sides whose gate opens on a hall that goes into the drum, and the inner half width of that opening.
const HALLS: Array[int] = [2, 3, 5]
const HALL_X := 2.02
## How far a hall goes in from the front of its gate.
const HALL_END := 5.8

static var _portraits := {}


## `teal` and `coral` collect the light strips, drawn with glowing materials.
static func build(k: CityMesh, teal: CityMesh, coral: CityMesh) -> void:
	var t := Transform3D(Basis(), CityLayout.STADIUM)
	_plinth(k, t)
	_drum(k, teal, coral, t)
	_buttresses(k, teal, t)
	_roof(k, teal, t)
	_bowl(k, t)
	_heart(k, t)
	_promenade(k, teal, t)
	_gate(k, teal, coral, t)
	_flanks(k, teal, coral, t)
	_masts(k, teal, t)
	_crown(k, t)
	_street(k, teal, coral, t)


## Octagonal plinth matching the collision outline, cut open where a hall goes in at street level.
static func _plinth(k: CityMesh, t: Transform3D) -> void:
	var reach := CityLayout.STADIUM_R + 0.2
	for side in 8:
		var f := _frame(t, TAU * side / 8, reach, 0.0)
		for course: Array in [[0.0, 0.0, 0.45, DARK, STEEL], [0.32, 0.45, 0.55, WHITE, WHITE]]:
			var z: float = course[0]
			var low: float = course[1]
			var top: float = course[2]
			var x := (reach - z) * tan(PI / 8)
			if side not in HALLS:
				k.quad2(f * Vector3(x, low, z), f * Vector3(-x, low, z), f * Vector3(-x, top, z), f * Vector3(x, top, z), course[3], course[4])
				k.tri(f * Vector3(0, top, reach), f * Vector3(x, top, z), f * Vector3(-x, top, z), course[4])
				continue
			# The drum hides the rest of the top, so it stops at the end of the hall.
			var cut := HALL_X + 0.1
			var back := (reach - HALL_END) * tan(PI / 8)
			k.quad2(f * Vector3(x, low, z), f * Vector3(cut, low, z), f * Vector3(cut, top, z), f * Vector3(x, top, z), course[3], course[4])
			k.quad2(f * Vector3(-cut, low, z), f * Vector3(-x, low, z), f * Vector3(-x, top, z), f * Vector3(-cut, top, z), course[3], course[4])
			k.quad(f * Vector3(x, top, z), f * Vector3(cut, top, z), f * Vector3(cut, top, HALL_END), f * Vector3(back, top, HALL_END), course[4])
			k.quad(f * Vector3(-cut, top, z), f * Vector3(-x, top, z), f * Vector3(-back, top, HALL_END), f * Vector3(-cut, top, HALL_END), course[4])


## True for the two faces of the drum behind the opening of a hall.
static func _behind_hall(i: int) -> bool:
	return i / 6 in HALLS and i % 6 == 0 or (i + 1) / 6 in HALLS and i % 6 == 5


static func _at(a: float, r: float, y: float) -> Vector3:
	return Vector3(sin(a) * r, y, cos(a) * r)


## Frame on the drum with -Z looking outwards.
static func _frame(t: Transform3D, a: float, r: float, y: float) -> Transform3D:
	return t * Transform3D(Basis(Vector3.UP, a + PI), _at(a, r, y))


## Ring of faces between two circles; `inward` turns them to the bowl and `street` leaves the halls open.
static func _band(k: CityMesh, t: Transform3D, r0: float, y0: float, r1: float, y1: float, a: Color, b: Color, inward := false, n := SIDES, whole := false, street := false) -> void:
	for i in n:
		# The gate tower stands in front of these faces.
		if not inward and not whole and n == SIDES and _behind_gate(i):
			continue
		if street and _behind_hall(i):
			continue
		var u := TAU * i / n
		var v := TAU * (i + 1) / n
		var p := t * _at(u, r0, y0)
		var q := t * _at(v, r0, y0)
		var pp := t * _at(u, r1, y1)
		var qq := t * _at(v, r1, y1)
		var c := a if i % 2 == 0 else b
		if inward:
			k.quad(q, p, pp, qq, c)
		else:
			k.quad(p, q, qq, pp, c)


static func _behind_gate(i: int) -> bool:
	return i < 3 or i >= SIDES - 3


static func _drum(k: CityMesh, teal: CityMesh, coral: CityMesh, t: Transform3D) -> void:
	var stone := Color("8f8a88")
	_band(k, t, 20.5, 0.5, 20.3, 1.3, stone, CityMesh.shade(stone, 0.05), false, SIDES, false, true)
	k.kind = CityMesh.GLASS
	_band(k, t, 20.0, 1.3, 20.0, 4.4, Color.WHITE, Color.WHITE, false, SIDES, false, true)
	for i in SIDES:
		if _behind_hall(i):
			var u := TAU * i / SIDES
			var v := TAU * (i + 1) / SIDES
			k.quad(t * _at(u, 20.0, 2.5), t * _at(v, 20.0, 2.5), t * _at(v, 20.0, 4.4), t * _at(u, 20.0, 4.4), Color.WHITE)
	k.kind = CityMesh.CLAD
	_band(k, t, 20.0, 4.4, 21.0, 4.4, DARK, DARK)
	_band(k, t, 21.0, 4.4, 21.0, 5.1, WHITE, WHITE)
	_band(teal, t, 21.06, 4.62, 21.06, 4.82, Color.WHITE, Color.WHITE)
	_band(k, t, 21.0, 5.1, 20.7, 5.1, STEEL, STEEL)
	# Two courses of plates with an open truss gallery between them.
	_band(k, t, 20.7, 5.1, 21.05, 7.3, WHITE, PALE)
	_band(k, t, 21.05, 7.3, 20.4, 7.3, STEEL, STEEL)
	k.kind = CityMesh.PAINT
	_band(k, t, 20.4, 7.3, 20.4, 8.8, Color("4a5868"), Color("41505f"))
	_band(k, t, 20.4, 8.8, 21.25, 8.8, DARK, DARK)
	_band(teal, t, 20.46, 8.5, 20.46, 8.62, Color.WHITE, Color.WHITE)
	k.kind = CityMesh.CLAD
	_band(k, t, 21.25, 8.8, 21.5, 10.2, PALE, WHITE)
	_band(k, t, 21.5, 10.2, 21.0, 10.2, STEEL, STEEL)
	k.kind = CityMesh.GLASS
	_band(k, t, 21.0, 10.2, 21.0, 12.2, Color.WHITE, Color.WHITE)
	k.kind = CityMesh.CLAD
	_band(k, t, 21.0, 12.2, 22.5, 12.6, DARK, DARK)
	_band(coral, t, 22.56, 12.7, 22.6, 12.95, Color.WHITE, Color.WHITE)
	_band(k, t, 22.5, 12.6, 22.7, 13.2, STEEL, STEEL)
	_band(k, t, 22.7, 13.2, 23.1, 14.5, PALE, WHITE)
	k.kind = CityMesh.PAINT
	_band(k, t, 23.1, 14.5, 23.2, 14.8, NAVY, NAVY)
	k.kind = CityMesh.CLAD
	_band(k, t, 23.2, 14.8, 23.5, 16.0, WHITE, PALE)
	k.kind = CityMesh.PAINT
	_band(k, t, 23.5, 16.0, 23.7, 16.5, DARK, DARK)
	for i in range(3, SIDES - 2):
		var a := TAU * i / SIDES
		# Pilasters below, fins over the cladding, brackets under the cornice.
		var low := 2.1 if i % 6 == 0 and i / 6 in HALLS else 0.0
		k.box(_frame(t, a, 20.2, 1.3), 0, low, 0, 0.55, 3.1 - low, 0.6, STEEL)
		k.strut(t * _at(a, 20.9, 5.1), t * _at(a, 21.75, 10.4), 0.22, 0.42, STEEL, _at(a, 1, 0))
		k.strut(t * _at(a, 20.9, 7.35), t * _at(a + TAU / SIDES, 21.0, 8.75), 0.14, 0.14, PALE)
		k.strut(t * _at(a, 22.85, 13.2), t * _at(a, 23.65, 16.0), 0.16, 0.3, STEEL, _at(a, 1, 0))
		if i % 2 == 0:
			k.strut(t * _at(a, 21.2, 10.4), t * _at(a, 22.6, 12.6), 0.3, 0.36, WHITE, _at(a, 1, 0))
			var vent := _frame(t, a + PI / SIDES, 20.95, 5.5)
			k.box(vent, 0, 0, -0.06, 1.7, 1.5, 0.24, STEEL)
			k.box(vent, 0, 0.15, -0.2, 1.4, 1.2, 0.1, NAVY)
			for n in 4:
				k.box(vent, 0, 0.24 + n * 0.29, -0.27, 1.38, 0.1, 0.1, PALE)


## Stepped piers that carry the cornice. They end flat, level with the parapet.
static func _buttresses(k: CityMesh, teal: CityMesh, t: Transform3D) -> void:
	for i in range(1, 7):
		var f := _frame(t, TAU * (i + 0.5) / 8, 20.4, 0.5)
		k.box(f, 0, 0, 0.1, 3.4, 1.0, 3.6, DARK)
		k.kind = CityMesh.CLAD
		k.box(f, 0, 1.0, 0.2, 2.9, 4.0, 3.2, PALE)
		k.box(f, 0, 5.01, -0.1, 2.4, 6.19, 3.4, WHITE)
		k.box(f, 0, 11.7, -0.9, 2.2, 4.6, 4.8, WHITE)
		k.kind = CityMesh.PAINT
		k.box(f, 0, 11.2, -0.8, 2.7, 0.5, 4.8, DARK)
		k.box(f, 0, 16.3, -0.9, 2.6, 0.5, 5.2, DARK)
		for s: float in [-1.0, 1.0]:
			k.box(f, s * 0.95, 5.3, -1.85, 0.3, 5.6, 0.2, STEEL)
			k.box(f, s * 0.85, 12.0, -3.35, 0.28, 3.9, 0.2, STEEL)
		k.kind = CityMesh.NEON
		k.box(f, 0, 5.5, -1.86, 0.42, 5.2, 0.12, AMBER)
		k.box(f, 0, 12.2, -3.36, 0.36, 3.5, 0.12, AMBER)
		k.kind = CityMesh.PAINT
		k.box(f, 0, 1.5, -1.5, 1.7, 2.6, 0.3, STEEL)
		teal.box(f, 0, 3.6, -1.68, 1.3, 0.12, 0.06, Color.WHITE)


## Shell over the stands: plates and glass between ribs, open in the middle. Over the gate it starts
## higher, on a glazed drum that stands on the tower.
static func _roof(k: CityMesh, teal: CityMesh, t: Transform3D) -> void:
	for row in SHELL.size() - 1:
		var p := SHELL[row]
		var q := SHELL[row + 1]
		k.kind = CityMesh.GLASS if row in [1, 3] else CityMesh.CLAD
		var c := Color.WHITE if row in [1, 3] else PALE
		_band(k, t, p.x, p.y, q.x, q.y, c, c if row in [1, 3] else WHITE, false, SIDES, row > 1)
	k.kind = CityMesh.GLASS
	for i: int in [SIDES - 3, SIDES - 2, SIDES - 1, 0, 1, 2]:
		var u := TAU * i / SIDES
		var v := TAU * (i + 1) / SIDES
		k.quad(t * _at(u, 20.6, 18.8), t * _at(v, 20.6, 18.8), t * _at(v, 20.6, 21.6), t * _at(u, 20.6, 21.6), Color.WHITE)
	k.kind = CityMesh.PAINT
	_band(k, t, 22.6, 16.6, 12.6, 24.4, STEEL, CityMesh.shade(STEEL, -0.05), true)
	_band(k, t, 12.6, 24.4, 12.6, 25.9, NAVY, NAVY, true)
	_band(teal, t, 12.54, 24.9, 12.54, 25.3, Color.WHITE, Color.WHITE, true)
	for i in 24:
		var a := TAU * (i + 0.5) / 24
		var gated := i < 2 or i >= 22
		var out := _at(a, 1, 0.8)
		var main := i % 2 == 0
		for row in range(2 if gated else 0, SHELL.size() - 1):
			var p := t * _at(a, SHELL[row].x + 0.1, SHELL[row].y + 0.1)
			var q := t * _at(a, SHELL[row + 1].x + 0.1, SHELL[row + 1].y + 0.1)
			k.strut(p, q, 0.95 if main else 0.45, 0.8 if main else 0.4, WHITE if main else STEEL, out)
	for ring: Array in [[2, 0.5, DARK], [4, 0.36, STEEL]]:
		for i in SIDES:
			var p: Vector2 = SHELL[ring[0]]
			k.strut(t * _at(TAU * i / SIDES, p.x + 0.1, p.y + 0.12), t * _at(TAU * (i + 1) / SIDES, p.x + 0.1, p.y + 0.12), 0.3, ring[1], ring[2])


## Cog around the opening and the winding key over the ring, on two trussed arches. Both chords of an arch
## spring from the cog, above the ring of light on the inside of the rim.
static func _heart(k: CityMesh, t: Transform3D) -> void:
	for i in 24:
		var f := _frame(t, TAU * i / 24, 12.9, 25.7)
		k.box(f, 0, 0, 0, 3.4, 0.7, 1.1, NAVY)
		if i % 2 == 0:
			k.kind = CityMesh.METAL
			k.box(f, 0, 0.1, -0.5, 1.7, 1.35, 1.7, BRASS)
			k.kind = CityMesh.PAINT
	for way: float in [PI / 4, -PI / 4]:
		for side: float in [-0.5, 0.5]:
			var last := Vector3.ZERO
			for i in 13:
				var u := lerpf(-1.0, 1.0, i / 12.0)
				var p := _at(way, u * 12.8, 27.5 + 3.3 * (1.0 - u * u)) + _at(way + PI / 2, side, 0)
				if i == 0 or i == 12:
					k.strut(t * (p - Vector3(0, 1.1, 0)), t * p, 0.22, 0.32, STEEL, _at(way, 1, 0))
				if i > 0:
					k.strut(t * last, t * p, 0.32, 0.4, WHITE)
					k.strut(t * (last - Vector3(0, 1.1, 0)), t * (p - Vector3(0, 1.1, 0)), 0.22, 0.22, STEEL)
					k.strut(t * (last - Vector3(0, 1.1 if i % 2 else 0.0, 0)), t * (p - Vector3(0, 0.0 if i % 2 else 1.1, 0)), 0.14, 0.14, STEEL)
				last = p
	k.cylinder(t.translated(Vector3(0, 29.4, 0)), 2.1, 1.7, 1.5, 12, NAVY, true, NAVY)
	k.under(t.translated(Vector3(0, 29.4, 0)), 2.1, NAVY, 12)
	k.cylinder(t.translated(Vector3(0, 30.9, 0)), 1.35, 1.2, 0.5, 12, BRASS)
	k.wind_key(t.translated(Vector3(0, 31.2, 0)), 9.0, BRASS)


## Open gallery around the drum, between the screens and the back of the building: a deck on brackets with a
## glazed balustrade, doors and food stalls in the wall, and pennants strung between the lamps.
static func _promenade(k: CityMesh, teal: CityMesh, t: Transform3D) -> void:
	var first := 9
	var last := SIDES - 9
	for i in range(first, last):
		var u := TAU * i / SIDES
		var v := TAU * (i + 1) / SIDES
		var mid := (u + v) * 0.5
		k.kind = CityMesh.CLAD
		k.quad(t * _at(u, 23.2, 5.25), t * _at(v, 23.2, 5.25), t * _at(v, 23.2, 5.75), t * _at(u, 23.2, 5.75), WHITE)
		k.kind = CityMesh.PAINT
		k.quad(t * _at(u, 23.2, 5.75), t * _at(v, 23.2, 5.75), t * _at(v, 20.7, 5.75), t * _at(u, 20.7, 5.75), STEEL)
		# A dark step under the edge holds the strip of light, then two courses of soffit panels.
		k.quad(t * _at(v, 23.2, 5.25), t * _at(u, 23.2, 5.25), t * _at(u, 22.9, 5.25), t * _at(v, 22.9, 5.25), DARK)
		k.quad(t * _at(u, 22.9, 4.95), t * _at(v, 22.9, 4.95), t * _at(v, 22.9, 5.25), t * _at(u, 22.9, 5.25), DARK)
		teal.quad(t * _at(u, 22.93, 5.05), t * _at(v, 22.93, 5.05), t * _at(v, 22.93, 5.17), t * _at(u, 22.93, 5.17), Color.WHITE)
		k.quad(t * _at(v, 22.9, 4.95), t * _at(u, 22.9, 4.95), t * _at(u, 21.9, 4.7), t * _at(v, 21.9, 4.7), PALE)
		k.quad(t * _at(v, 21.9, 4.7), t * _at(u, 21.9, 4.7), t * _at(u, 20.7, 4.4), t * _at(v, 20.7, 4.4), CityMesh.shade(STEEL, -0.2))
		k.strut(t * _at(mid, 20.7, 4.37), t * _at(mid, 22.85, 4.91), 0.14, 0.12, STEEL)
		k.kind = CityMesh.NEON
		k.box(_frame(t, mid, 21.9, 4.56), 0, 0, 0, 0.7, 0.1, 0.24, Color("ffe9b8"))
		k.kind = CityMesh.PAINT
		k.glass(t * _at(u, 23.1, 5.85), t * _at(v, 23.1, 5.85), t * _at(v, 23.1, 6.65), t * _at(u, 23.1, 6.65))
		k.glass(t * _at(v, 23.07, 5.85), t * _at(u, 23.07, 5.85), t * _at(u, 23.07, 6.65), t * _at(v, 23.07, 6.65))
		k.strut(t * _at(u, 23.1, 6.75), t * _at(v, 23.1, 6.75), 0.2, 0.14, DARK)
		k.dim(t * _at(u, 20.1, 2.9), t * _at(v, 20.1, 2.9), t * _at(v, 20.1, 4.4), t * _at(u, 20.1, 4.4), 0.0, 0.7)
		# Buttresses stand on every sixth axis from the first and carry the deck themselves.
		if i % 6 != 3:
			_corbel(k, _frame(t, u, 0, 0))
		# The cloths of the flanks hang over the outer bays, the vents of the drum fill the even ones.
		if i > 12 and i < SIDES - 13:
			if i % 6 == 1:
				_gallery_door(k, teal, _frame(t, mid, 20.9, 5.75))
			elif i % 6 == 5:
				_stall(k, _frame(t, mid, 20.9, 5.75), i / 6)
	for i in range(first, last + 1):
		k.box(_frame(t, TAU * i / SIDES, 23.14, 5.1), 0, 0, 0, 0.18, 1.62, 0.26, STEEL)
	for i: int in [first, last]:
		var a := TAU * i / SIDES
		k.strut(t * _at(a, 22.0, 5.95), t * _at(a, 23.2, 5.95), 0.14, 1.7, STEEL)
	for i in range(first + 1, last, 2):
		var f := _frame(t, TAU * i / SIDES, 23.1, 6.7)
		k.box(f, 0, 0, 0, 0.12, 1.6, 0.12, DARK)
		k.box(f, 0, 2.02, 0, 0.5, 0.12, 0.5, DARK)
		k.kind = CityMesh.NEON
		k.box(f, 0, 1.6, 0, 0.34, 0.42, 0.34, Color("ffe9b8"))
		k.kind = CityMesh.PAINT
		if i + 2 < last:
			_pennants(k, t, i)


## Tapered bracket under the deck. The frame stands on the axis of the drum.
static func _corbel(k: CityMesh, f: Transform3D) -> void:
	var p: Array[Vector2] = [Vector2(20.4, 3.3), Vector2(22.8, 4.7), Vector2(22.8, 5.0), Vector2(20.4, 4.5)]
	var near: Array[Vector3] = []
	var far: Array[Vector3] = []
	for c in p:
		near.append(f * Vector3(0.2, c.y, -c.x))
		far.append(f * Vector3(-0.2, c.y, -c.x))
	k.quad(near[0], near[1], near[2], near[3], STEEL)
	k.quad(far[1], far[0], far[3], far[2], STEEL)
	k.quad(near[0], far[0], far[1], near[1], CityMesh.shade(STEEL, -0.15))
	k.quad(near[1], far[1], far[2], near[2], WHITE)


## Cord over two bays, hung from the lamps at both ends, with cloths in the colours of the cup.
static func _pennants(k: CityMesh, t: Transform3D, i: int) -> void:
	for half in 2:
		var a := t * _at(TAU * (i + half) / SIDES, 23.1, 8.2 - half * 0.45)
		var b := t * _at(TAU * (i + half + 1) / SIDES, 23.1, 7.75 + half * 0.45)
		k.strut(a, b, 0.04, 0.04, DARK)
		var wide := (b - a) * 0.075
		for n in 4:
			var at := a.lerp(b, (n + 0.5) / 4.0)
			var tip := at - Vector3(0, 0.6, 0)
			var c: Color = [TEAL, WHITE, CORAL, AMBER][n]
			k.tri(at - wide, tip, at + wide, c)
			k.tri(at + wide, tip, at - wide, c)


## Glazed double door between the seats and the gallery.
static func _gallery_door(k: CityMesh, teal: CityMesh, f: Transform3D) -> void:
	k.box(f, 0, 0, -0.1, 2.2, 2.4, 0.6, WHITE)
	k.box(f, 0, 0, -0.4, 1.8, 2.1, 0.06, DARK)
	for x: float in [-0.43, 0.43]:
		k.glass(f * Vector3(x + 0.37, 0.1, -0.44), f * Vector3(x - 0.37, 0.1, -0.44), f * Vector3(x - 0.37, 1.95, -0.44), f * Vector3(x + 0.37, 1.95, -0.44))
	k.box(f, 0, 2.4, -0.45, 2.4, 0.14, 1.3, DARK)
	teal.box(f, 0, 2.42, -1.12, 2.2, 0.1, 0.06, Color.WHITE)


## Food stall: a lit hatch over a counter, under a striped awning.
static func _stall(k: CityMesh, f: Transform3D, pick: int) -> void:
	var cloth: Color = [CORAL, TEAL, AMBER][pick % 3]
	k.box(f, 0, 0, -0.1, 2.2, 2.4, 0.6, cloth)
	k.kind = CityMesh.NEON
	k.box(f, 0, 0.95, -0.4, 1.9, 1.1, 0.04, Color("ffe0a0"))
	k.kind = CityMesh.PAINT
	k.box(f, 0, 0.85, -0.6, 2.2, 0.1, 0.5, PALE)
	for x: float in [-0.6, -0.1, 0.55]:
		k.box(f, x, 0.95, -0.5, 0.26, 0.4 + absf(x) * 0.4, 0.12, NAVY)
	for n in 5:
		var x := 0.92 - n * 0.46
		var c := cloth if n % 2 == 0 else WHITE
		var p: Array[Vector3] = [f * Vector3(x + 0.23, 2.15, -1.5), f * Vector3(x - 0.23, 2.15, -1.5), f * Vector3(x - 0.23, 2.6, -0.4), f * Vector3(x + 0.23, 2.6, -0.4)]
		k.quad(p[0], p[1], p[2], p[3], c)
		k.quad(p[1], p[0], p[3], p[2], CityMesh.shade(c, -0.1))
		k.box(f, x, 1.93, -1.5, 0.46, 0.24, 0.04, c)


## Two tiers of seats around the court, visible from the cable car. Ink fades out at that distance, so rows,
## aisles and mouths are told apart by colour alone.
static func _bowl(k: CityMesh, t: Transform3D) -> void:
	_court(k, t)
	_tier(k, t, 13.2, 8.2, 8, 0.525, 0.525)
	_tier(k, t, 18.2, 15.3, 7, 0.557, 0.7)
	# Walk between the tiers, with the parapet of the upper one and its ribbon screen above.
	var walk := CityMesh.shade(STEEL, 0.25)
	_band(k, t, 14.3, 8.215, 13.2, 8.215, walk, walk, false, SIDES, true)
	_band(k, t, 14.3, 8.215, 14.3, 10.1, STEEL, STEEL, true)
	_band(k, t, 14.3, 10.1, 14.3, 11.0, NAVY, NAVY, true)
	_band(k, t, 14.5, 11.0, 14.25, 11.0, WHITE, WHITE, false, SIDES, true)
	k.kind = CityMesh.NEON
	_band(k, t, 14.24, 10.3, 14.24, 10.75, Color("5fe0e6"), Color("2fa8c0"), true)
	k.kind = CityMesh.PAINT
	# Back wall in front of the feet of the buttresses, glazed under the shell.
	_band(k, t, 18.6, 15.315, 18.2, 15.315, walk, walk, false, SIDES, true)
	_band(k, t, 18.6, 15.315, 18.6, 19.9, NAVY, CityMesh.shade(NAVY, 0.05), true)
	k.kind = CityMesh.GLASS
	_band(k, t, 18.54, 17.2, 18.54, 18.8, Color.WHITE, Color.WHITE, true)
	k.kind = CityMesh.PAINT
	for i in 16:
		var f := _frame(t, TAU * i / 16, 0, 0)
		if _in_tower(TAU * i / 16, 14.3):
			continue
		k.box(f, 0, 15.3, -18.4, 0.5, 4.4, 0.4, WHITE)
		_mouth(k, f, 14.27, 8.2, 1.3, 1.6)
		if i % 2 == 1:
			# Covered stairs that come up between the seats.
			k.box(f, 0, 11.4, -16.6, 1.9, 2.7, 2.4, WHITE)
			_mouth(k, f, 15.38, 11.7, 1.3, 1.9)
	_press_box(k, t)


## True where the block of the gate tower fills the ring.
static func _in_tower(a: float, r: float) -> bool:
	return cos(a) * r > 14.0 and absf(sin(a) * r) < 9.0


## Dark opening that faces the court. The frame stands on the axis of the drum.
static func _mouth(k: CityMesh, f: Transform3D, r: float, y: float, w: float, h: float) -> void:
	var x := w * 0.5
	k.quad(f * Vector3(-x, y, -r), f * Vector3(x, y, -r), f * Vector3(x, y + h, -r), f * Vector3(-x, y + h, -r), DARK)


## Rows of seats going down from radius `r` and height `y`: a bare step, then a painted slope of seats. Aisles
## part them into sixteen sections; east and west wear the two corners and a stepped wave of navy seats.
static func _tier(k: CityMesh, t: Transform3D, r: float, y: float, rows: int, deep: float, high: float) -> void:
	var gap := 0.6 / r
	var step := (TAU / 16 - gap * 2.0) / 3.0
	for row in rows:
		var back := r - row * deep
		var seat := back - deep * 0.4
		var front := back - deep
		var top := y - row * high
		for i in 16:
			var a := TAU * i / 16
			if not _in_tower(a, front):
				var stair := WHITE if row % 2 else PALE
				k.quad(t * _at(a - gap, back, top), t * _at(a + gap, back, top), t * _at(a + gap, front, top - high), t * _at(a - gap, front, top - high), stair)
			for n in 3:
				var u := a + gap + step * n
				var v := u + step
				if _in_tower((u + v) * 0.5, front):
					continue
				var hue := TEAL if i < 8 else CORAL
				var wave := absi((i * 3 + n) % 8 - 4)
				var c := NAVY if row == wave + 1 else CityMesh.shade(hue, -0.12 if i % 2 else 0.06)
				k.quad(t * _at(u, back, top), t * _at(v, back, top), t * _at(v, seat, top), t * _at(u, seat, top), CityMesh.shade(STEEL, -0.35))
				k.quad(t * _at(u, seat, top), t * _at(v, seat, top), t * _at(v, front, top - high), t * _at(u, front, top - high), c)


## Raised ring in the middle: a half for each corner, starting marks, and a tunnel behind each of them.
static func _court(k: CityMesh, t: Transform3D) -> void:
	var floor_col := Color("55708a")
	_band(k, t, 9.0, 3.0, 6.6, 3.0, floor_col, floor_col, false, 24)
	_band(k, t, 9.0, 3.0, 9.0, 4.0, NAVY, NAVY, true)
	_band(k, t, 9.0, 4.0, 8.8, 4.0, AMBER, AMBER, false, SIDES, true)
	# Handrail, a flat hoop in front of the first row.
	_band(k, t, 8.9, 4.75, 8.9, 4.9, WHITE, WHITE, true)
	_band(k, t, 8.98, 4.9, 8.82, 4.9, WHITE, WHITE, false, SIDES, true)
	_band(k, t, 6.6, 3.0, 6.6, 3.5, DARK, DARK, false, 24)
	_band(k, t, 6.6, 3.5, 6.2, 3.5, WHITE, WHITE, false, 24)
	for i in 24:
		var u := TAU * i / 24
		var v := TAU * (i + 1) / 24
		var hue := TEAL if i < 12 else CORAL
		for ring: Array in [[6.2, 4.9, hue], [4.9, 4.6, WHITE], [4.6, 0.0, CityMesh.shade(hue, 0.55)]]:
			k.quad(t * _at(u, ring[0], 3.5), t * _at(v, ring[0], 3.5), t * _at(v, ring[1], 3.5), t * _at(u, ring[1], 3.5), ring[2])
	k.box(t, 0, 3.5, 0, 0.22, 0.03, 9.2, NAVY)
	k.gear(t * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 3.56, 0)), 2.5, 8, 0.05, NAVY, NAVY)
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 3.5, 3.5, 0, 0.35, 0.04, 2.2, NAVY)
		var f := _frame(t, s * PI / 2, 0, 0)
		k.box(f, 0, 3.0, -10.4, 3.4, 2.8, 3.6, TEAL if s > 0.0 else CORAL)
		_mouth(k, f, 8.58, 3.0, 2.4, 2.2)
		k.kind = CityMesh.NEON
		k.box(f, 0, 5.35, -8.56, 3.0, 0.25, 0.1, Color("5ff2dc") if s > 0.0 else Color("ff8a5c"))
		k.kind = CityMesh.PAINT


## The back of the gate tower closes the south stand: glazed boxes under a screen.
static func _press_box(k: CityMesh, t: Transform3D) -> void:
	var f := t.translated_local(Vector3(0, 0, 14.25))
	for n in 5:
		var x := 6.8 - n * 3.4
		k.glass(f * Vector3(x + 1.5, 9.6, -0.1), f * Vector3(x - 1.5, 9.6, -0.1), f * Vector3(x - 1.5, 11.6, -0.1), f * Vector3(x + 1.5, 11.6, -0.1))
	k.box(f, 0, 9.0, -0.5, 17.6, 0.5, 1.0, WHITE)
	k.box(f, 0, 11.7, -0.6, 17.6, 0.3, 1.2, DARK)
	var s := f.translated_local(Vector3(0, 12.4, -0.6))
	_screen(k, s, 10.0, 4.6, Color("14506e"))
	_tide(k, s.translated_local(Vector3(0, 2.7, -0.45)), 1.3, Color("5fe0e6"))
	for x: float in [-7.4, 7.4]:
		k.box(f, x, 12.4, -0.1, 2.0, 5.4, 0.1, TEAL if x > 0.0 else CORAL)


## Tower over the doors: sign, duel screen and crown between two piers.
static func _gate(k: CityMesh, teal: CityMesh, coral: CityMesh, t: Transform3D) -> void:
	var g := t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, CityLayout.STADIUM_R + 0.4))
	k.kind = CityMesh.CLAD
	k.box(g, 0, 0, 2.6, 18.0, 18.5, 8.0, PLASTER)
	for x: float in [-9.6, 9.6]:
		k.box(g, x, 1.0, 1.6, 2.4, 9.0, 7.6, PALE)
		k.box(g, x, 10.5, 1.5, 2.4, 10.6, 7.8, WHITE)
	k.kind = CityMesh.PAINT
	k.box(g, 0, 0, 2.5, 18.1, 0.5, 8.1, DARK)
	k.box(g, 0, 18.5, 2.4, 17.0, 0.6, 8.6, DARK)
	# Hood over the screen, lit from below.
	k.box(g, 0, 18.35, -2.7, 16.6, 0.4, 2.2, WHITE)
	k.box(g, 0, 18.2, -3.84, 16.8, 0.6, 0.14, DARK)
	teal.box(g, 0, 18.42, -3.94, 16.4, 0.14, 0.06, Color.WHITE)
	for x: float in [-9.6, 9.6]:
		k.box(g, x, 0, 1.6, 2.6, 1.0, 7.8, DARK)
		k.box(g, x, 10.0, 1.4, 2.7, 0.5, 8.2, DARK)
		k.box(g, x, 21.1, 1.5, 2.8, 0.6, 8.2, DARK)
		teal.box(g, x, 1.4, -2.28, 0.4, 8.2, 0.12, Color.WHITE)
		teal.box(g, x, 10.9, -2.48, 0.4, 9.7, 0.12, Color.WHITE)
		for s: float in [-0.85, 0.85]:
			k.box(g, x + s, 1.2, -2.3, 0.3, 8.6, 0.2, STEEL)
	# Doors in light frames, so the dark ink reads around them.
	for x: float in [-2.2, 2.2, -6.6, 6.6]:
		k.box(g, x, 0.5, -1.65, 0.6, 4.6, 0.5, STEEL)
		coral.box(g, x, 2.4, -1.94, 0.18, 1.7, 0.08, Color.WHITE)
	for x: float in [-4.4, 0.0, 4.4]:
		k.kind = CityMesh.METAL
		k.box(g, x, 0.05, -1.5, 3.8, 4.9, 0.3, PALE)
		k.kind = CityMesh.PAINT
		for s: float in [-1.0, 1.0]:
			k.glass(g * Vector3(x + s * 0.9 + 0.76, 0.35, -1.68), g * Vector3(x + s * 0.9 - 0.76, 0.35, -1.68), g * Vector3(x + s * 0.9 - 0.76, 3.6, -1.68), g * Vector3(x + s * 0.9 + 0.76, 3.6, -1.68))
			k.box(g, x + s * 0.24, 1.0, -1.8, 0.08, 1.5, 0.1, AMBER)
			k.kind = CityMesh.METAL
			k.box(g, x + s * 0.9, 0.05, -1.7, 1.6, 0.5, 0.08, NAVY)
			k.kind = CityMesh.PAINT
			# Push bar and a frosted tide stripe at eye level.
			k.box(g, x + s * 0.95, 1.12, -1.74, 1.2, 0.07, 0.07, PALE)
			k.box(g, x + s * 0.9, 2.05, -1.7, 1.5, 0.05, 0.03, Color("dff4f6"))
			k.box(g, x + s * 0.9, 2.17, -1.7, 1.5, 0.1, 0.03, Color("bfe6ea"))
		k.glass(g * Vector3(x + 1.66, 3.8, -1.68), g * Vector3(x - 1.66, 3.8, -1.68), g * Vector3(x - 1.66, 4.75, -1.68), g * Vector3(x + 1.66, 4.75, -1.68))
		coral.box(g, x, 5.0, -1.72, 3.4, 0.1, 0.06, Color.WHITE)
	_canopy(k, teal, g)
	k.box(g, 0, 7.3, -1.7, 16.2, 2.3, 0.6, NAVY)
	k.box(g, 0, 7.1, -1.8, 16.6, 0.2, 0.9, STEEL)
	k.text(g.translated_local(Vector3(0, 8.42, -2.04)), "HIGH TIDE CUP", 1.5, Color.WHITE, 14.4)
	_duel(k, teal, coral, g * Transform3D(Basis(), Vector3(0, 10.0, -1.7)))
	# Cog rising behind the hood and, across it, the tide emblem in a cut plate.
	k.kind = CityMesh.METAL
	k.gear(g.translated_local(Vector3(0, 20.0, -3.0)), 3.5, 8, 0.7, BRASS, CityMesh.shade(BRASS, -0.25), 0.0, PI)
	k.kind = CityMesh.PAINT
	for n in 2:
		var w := 3.6 - n * 0.3
		var h := 1.35 - n * 0.16
		var z := -3.9 - n * 0.16
		_poly(k, g, [Vector2(w - 0.9, 20.0 - h), Vector2(0.9 - w, 20.0 - h), Vector2(-w, 20.0), Vector2(w, 20.0)], z, [DARK, NAVY][n])
		_poly(k, g, [Vector2(w, 20.0), Vector2(-w, 20.0), Vector2(0.9 - w, 20.0 + h), Vector2(w - 0.9, 20.0 + h)], z, [DARK, NAVY][n])
	_tide(k, g.translated_local(Vector3(0, 20.0, -4.12)), 1.0, AMBER)


## Glass vault over each pair of doors, hung from the sign on stays.
static func _canopy(k: CityMesh, teal: CityMesh, g: Transform3D) -> void:
	var n := 8
	for bay: float in [-4.4, 0.0, 4.4]:
		for i in n:
			var x0 := bay + 2.2 - 4.4 * i / n
			var x1 := bay + 2.2 - 4.4 * (i + 1) / n
			var y0 := 5.3 + 1.15 * sin(PI * i / n)
			var y1 := 5.3 + 1.15 * sin(PI * (i + 1) / n)
			var front := -4.7
			k.kind = CityMesh.GLASS
			k.quad(g * Vector3(x0, y0, front), g * Vector3(x1, y1, front), g * Vector3(x1, y1, -1.4), g * Vector3(x0, y0, -1.4), Color.WHITE)
			k.quad(g * Vector3(x1, y1 - 0.04, front), g * Vector3(x0, y0 - 0.04, front), g * Vector3(x0, y0 - 0.04, -1.4), g * Vector3(x1, y1 - 0.04, -1.4), Color.WHITE)
			k.kind = CityMesh.PAINT
			for z: float in [front, -2.9]:
				k.strut(g * Vector3(x0, y0, z), g * Vector3(x1, y1, z), 0.3 if z == front else 0.14, 0.26 if z == front else 0.14, WHITE)
			teal.strut(g * Vector3(x0, y0 - 0.02, front - 0.17), g * Vector3(x1, y1 - 0.02, front - 0.17), 0.05, 0.1, Color.WHITE)
		# Fanlight behind the vault.
		k.kind = CityMesh.NEON
		k.box(g, bay, 5.32, -1.72, 3.2, 0.16, 0.08, Color("ffe9b8"))
		k.kind = CityMesh.PAINT
	for x: float in [-6.6, -2.2, 2.2, 6.6]:
		k.box(g, x, 5.1, -3.05, 0.34, 0.34, 3.5, DARK)
		k.strut(g * Vector3(x, 7.4, -1.9), g * Vector3(x, 5.5, -4.5), 0.1, 0.1, DARK)
		k.kind = CityMesh.NEON
		k.box(g, x, 5.02, -3.4, 0.2, 0.08, 1.2, Color("ffe9b8"))
		k.kind = CityMesh.PAINT
	# The vaults shade the doors and the paving in front of them.
	k.dim(g * Vector3(8.2, 3.0, -1.9), g * Vector3(-8.2, 3.0, -1.9), g * Vector3(-8.2, 5.2, -1.9), g * Vector3(8.2, 5.2, -1.9), 0.0, 0.75)


## Three stepped waves, the mark of the cup.
static func _tide(k: CityMesh, t: Transform3D, size: float, col: Color) -> void:
	k.kind = CityMesh.NEON
	for row in 3:
		var half := (3 - row) * 0.62 * size
		var y := (row * 0.5 - 0.62) * size
		var n := (3 - row) * 2
		for i in n:
			var x := -half + (i + 0.5) * half * 2.0 / n
			var w := half / n
			var up := 0.22 * size
			var lift := up if i % 2 == 0 else -up
			_poly(k, t, [Vector2(x + w, y - lift * 0.5), Vector2(x - w, y + lift * 0.5), Vector2(x - w, y + lift * 0.5 + 0.2 * size), Vector2(x + w, y - lift * 0.5 + 0.2 * size)], 0.0, col)
	k.kind = CityMesh.PAINT


## Flat four-sided plate in the XY plane facing -Z, counted from the lower corner at +X. `way` -1 mirrors it.
static func _poly(k: CityMesh, t: Transform3D, p: Array, z: float, col: Color, x := 0.0, way := 1.0) -> void:
	var v: Array[Vector3] = []
	for c: Vector2 in p:
		v.append(t * Vector3(x + c.x * way, c.y, z))
	if way > 0.0:
		k.quad(v[0], v[1], v[2], v[3], col)
	else:
		k.quad(v[1], v[0], v[3], v[2], col)


## Screen casing with a lit face of w x h metres; its lower edge rests on the origin.
static func _screen(k: CityMesh, s: Transform3D, w: float, h: float, back: Color) -> void:
	k.box(s, 0, 0, 0.2, w + 1.0, h + 0.9, 0.9, DARK)
	k.box(s, 0, 0.2, -0.28, w + 0.5, h + 0.5, 0.16, STEEL)
	k.kind = CityMesh.NEON
	k.box(s, 0, 0.45, -0.36, w, h, 0.08, back)
	k.kind = CityMesh.PAINT


## The match on the big screen: two karakuri in their corners, bars, rounds and the spark between them.
static func _duel(k: CityMesh, teal: CityMesh, coral: CityMesh, s: Transform3D) -> void:
	_screen(k, s, 15.2, 7.3, Color("17607f"))
	k.kind = CityMesh.NEON
	_poly(k, s, [Vector2(-0.9, 0.45), Vector2(-7.6, 0.45), Vector2(-7.6, 7.75), Vector2(0.9, 7.75)], -0.42, Color("8c3f24"))
	# Beams of the hall lights, the packed stand as two rows of heads, then the floor in perspective.
	for n in 4:
		_poly(k, s, [Vector2(5.9 - n * 1.3, 2.4), Vector2(4.7 - n * 1.1, 2.4), Vector2(6.0 - n * 1.5, 7.75), Vector2(6.5 - n * 1.5, 7.75)], -0.43, Color("1f7698"))
		_poly(k, s, [Vector2(-4.7 + n * 1.1, 2.4), Vector2(-5.9 + n * 1.3, 2.4), Vector2(-6.5 + n * 1.5, 7.75), Vector2(-6.0 + n * 1.5, 7.75)], -0.43, Color("a34e2c"))
	for row in 2:
		for n in 26:
			var x := 7.3 - n * 0.584 - row * 0.29
			var y := 3.0 - row * 0.34 + 0.1 * sin(n * 2.3 + row)
			var c := (Color("124a66") if x > 0.0 else Color("652a20")) if row == 0 else (Color("0f3a52") if x > 0.0 else Color("4e1f1b"))
			_disc(k, s.translated_local(Vector3(x, y, -0.44 - row * 0.005)), 0.27, 6, c)
	_poly(k, s, [Vector2(7.6, 0.45), Vector2(-7.6, 0.45), Vector2(-7.6, 2.5), Vector2(7.6, 2.5)], -0.46, Color("1d3b4c"))
	for n in 9:
		var x := (n - 4) * 1.0
		_poly(k, s, [Vector2(x * 2.1 + 0.05, 0.45), Vector2(x * 2.1 - 0.05, 0.45), Vector2(x * 1.3 - 0.03, 2.5), Vector2(x * 1.3 + 0.03, 2.5)] if absf(x) < 3.5 else [Vector2(0.01, 0.45), Vector2(0, 0.45), Vector2(0, 0.46), Vector2(0.01, 0.46)], -0.465, Color("2f6478"))
	for y: float in [0.95, 1.55, 2.05]:
		_poly(k, s, [Vector2(7.6, y), Vector2(-7.6, y), Vector2(-7.6, y + 0.06), Vector2(7.6, y + 0.06)], -0.465, Color("2f6478"))
	_oval(k, s.translated_local(Vector3(0, 1.35, -0.47)), Vector2(5.4, 0.78), 0.12, Color("5fe0e6"))
	for way: float in [1.0, -1.0]:
		_disc(k, s * Transform3D(Basis.from_scale(Vector3(1.5, 0.22, 1)), Vector3(way * 3.7, 1.25, -0.475)), 1.0, 12, Color("0c1e2a"))
	k.add(portrait({"head": "tsubame", "torso": "shirasagi", "arm_r": "tsubame", "arm_l": "hanabi", "legs": "kitsune"}, Color("58d8ff"), 0.65), s * Transform3D(Basis.from_scale(Vector3(5.5, 5.5, 1)), Vector3(3.7, 1.15, -0.5)))
	k.add(portrait({"head": "komainu", "torso": "hanabi", "arm_r": "kamado", "arm_l": "komainu", "legs": "kamado"}, Color("ffb35c"), -0.65), s * Transform3D(Basis.from_scale(Vector3(5.5, 5.5, 1)), Vector3(-3.7, 1.15, -0.5)))
	k.kind = CityMesh.NEON
	for way: float in [1.0, -1.0]:
		var hue := Color("5ff2dc") if way > 0.0 else Color("ffb83d")
		_poly(k, s, [Vector2(7.2, 6.75), Vector2(1.35, 6.75), Vector2(1.7, 7.45), Vector2(7.2, 7.45)], -0.74, Color("0f2231"), 0.0, way)
		var lost := 1 if way > 0.0 else 3
		for n in 8 - lost:
			var x := 7.05 - n * 0.66
			_poly(k, s, [Vector2(x, 6.87), Vector2(x - 0.56, 6.87), Vector2(x - 0.46, 7.33), Vector2(x + 0.1 if n > 0 else x, 7.33)], -0.76, hue, 0.0, way)
		# Rounds won.
		for n in 2:
			_disc(k, s.translated_local(Vector3(way * (6.9 - n * 0.5), 6.4, -0.74)), 0.18, 8, hue if n == 0 or way > 0.0 else Color("0f2231"))
	k.kind = CityMesh.PAINT
	_spark(k, s.translated_local(Vector3(0, 6.6, -0.8)), 0.95)
	for x: float in [-8.0, 8.0]:
		(teal if x > 0 else coral).box(s, x, 0.6, -0.4, 0.16, 7.0, 0.1, Color.WHITE)


## Versus mark of the duels: a spark inside a cog.
static func _spark(k: CityMesh, s: Transform3D, r: float) -> void:
	k.kind = CityMesh.NEON
	k.gear(s, r, 10, 0.05, Color("f4f0e4"), Color("f4f0e4"))
	_disc(k, s.translated_local(Vector3(0, 0, -0.02)), r * 0.72, 16, Color("142a3c"))
	_poly(k, s, [Vector2(0.02, -0.05), Vector2(-0.38, 0.1), Vector2(-0.12, 0.66), Vector2(0.12, 0.66)].map(func(p: Vector2) -> Vector2: return p * r), -0.05, AMBER)
	_poly(k, s, [Vector2(-0.12, -0.66), Vector2(-0.14, -0.64), Vector2(-0.02, 0.05), Vector2(0.38, -0.1)].map(func(p: Vector2) -> Vector2: return p * r), -0.05, AMBER)
	k.kind = CityMesh.PAINT


static func _disc(k: CityMesh, t: Transform3D, r: float, n: int, col: Color) -> void:
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var pa := t * Vector3(cos(a) * r, sin(a) * r, 0)
		var pb := t * Vector3(cos(b) * r, sin(b) * r, 0)
		k.quad(t.origin, pb, pb.lerp(pa, 0.5), pa, col)


static func _oval(k: CityMesh, t: Transform3D, r: Vector2, wide: float, col: Color) -> void:
	var inner := Vector2(r.x - wide * 2.0, r.y - wide)
	var n := 32 if r.x > 1.0 else 12
	for i in n:
		var u := Vector2.from_angle(TAU * i / n)
		var v := Vector2.from_angle(TAU * (i + 1) / n)
		k.quad(t * Vector3(u.x * inner.x, u.y * inner.y, 0), t * Vector3(v.x * inner.x, v.y * inner.y, 0), t * Vector3(v.x * r.x, v.y * r.y, 0), t * Vector3(u.x * r.x, u.y * r.y, 0), col)


## Drawn likeness of a karakuri for screens and posters, one metre tall and almost flat, soles on the origin and
## front towards -Z. Three hard tones and an ink edge are painted into the vertices, so it glows like the rest of
## the picture and costs no draw of its own. Parts below `from` (0-1) are left out, for busts.
static func portrait(families: Dictionary, kokoro: Color, yaw: float, from := 0.0) -> CityMesh:
	var id := "%s|%s|%.2f|%.2f" % [families, kokoro.to_html(), yaw, from]
	if _portraits.has(id):
		return _portraits[id]
	var out := CityMesh.new()
	var mesh := KarakuriModel.figure(families, kokoro)
	var data := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var paint: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var order: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var size := 1.0 / mesh.get_aabb().end.y
	var turn := Basis(Vector3.UP, yaw)
	var sun := Vector3(0.45, 0.75, -0.5).normalized()
	var ink := Color("1b1722").srgb_to_linear()
	for edge: bool in [true, false]:
		var i := 0
		while i < order.size():
			# Most faces are two triangles in a row that share an edge: one quad holds both.
			var corners: Array[int] = [order[i], order[i + 2], order[i + 1]]
			i += 3
			if i < order.size():
				var rest := [order[i], order[i + 2], order[i + 1]].filter(func(j: int) -> bool: return j not in corners)
				if rest.size() == 1:
					var next: Array[int] = [order[i], order[i + 2], order[i + 1]]
					var before := next[(next.find(rest[0]) + 2) % 3]
					corners.insert(corners.find(before) + 1, rest[0])
					i += 3
			var n := Vector3.ZERO
			var c := Color(0, 0, 0)
			var middle := 0.0
			for j in corners:
				n += turn * normals[j]
				c += paint[j] / corners.size()
				middle += points[j].y * size / corners.size()
			n = n.normalized()
			if n.z > 0.02 or middle < from:
				continue
			var light := n.dot(sun)
			var tone := Color(0.74, 0.74, 0.72) if light > 0.45 else (Color(0.46, 0.47, 0.52) if light > -0.05 else Color(0.22, 0.24, 0.34))
			c = ink if edge else c * tone
			c.a = CityMesh.NEON / 255.0
			var push := Vector3(n.x, n.y, 0) * 0.014 if edge else Vector3.ZERO
			for q in 4:
				var v := turn * points[corners[mini(q, corners.size() - 1)]] * size + push
				out.verts.append(Vector3(v.x, v.y - from, v.z * 0.3 + (0.06 if edge else 0.0)))
				out.normals.append(Vector3(0, 0, -1))
				out.colors.append(c)
				out.uvs.append(Vector2.ZERO)
				# Too small to cast a shadow or to stop a camera, see CityMesh.caster().
				out.sizes.append(Vector2(0.01, 0.01))
	_portraits[id] = out
	return out


## Everything beside the gate: two screens over robot gates, banners on the wall and on a mast.
static func _flanks(k: CityMesh, teal: CityMesh, coral: CityMesh, t: Transform3D) -> void:
	for s: float in [-1.0, 1.0]:
		var glow := teal if s > 0 else coral
		var f := _frame(t, s * PI / 4, 20.5, 0.5)
		k.kind = CityMesh.CLAD
		k.box(f, 0, 0, 0.3, 7.4, 4.3, 1.4, STEEL)
		k.kind = CityMesh.PAINT
		if s > 0:
			# Robot gate: ribbed shutter with a warning strip.
			k.box(f, 0, 0, -0.42, 5.8, 3.7, 0.1, DARK)
			k.kind = CityMesh.METAL
			for n in 6:
				k.box(f, 0, 0.1 + n * 0.58, -0.5, 5.5, 0.5, 0.12, CityMesh.shade(WHITE, -0.14 if n % 2 else -0.05))
			k.kind = CityMesh.PAINT
			for n in 8:
				k.box(f, -2.62 + n * 0.75, 3.62, -0.5, 0.38, 0.3, 0.1, AMBER)
		else:
			_tickets(k, f)
		glow.box(f, 0, 4.0, -0.45, 6.6, 0.14, 0.12, Color.WHITE)
		var side := _frame(t, s * PI / 4, 22.5, 5.3)
		for x: float in [-4.0, 4.0]:
			for y: float in [1.0, 5.4]:
				k.strut(side * Vector3(x, y, 0.5), side * Vector3(x * 0.92, y - 0.4, 2.4), 0.3, 0.3, DARK)
		_screen(k, side, 9.4, 5.6, Color("14506e") if s > 0 else Color("6e2c3a"))
		if s > 0:
			_bracket(k, side)
		else:
			_next_duel(k, side)
		# Cloth under the cornice between the piers, ending over the heads of the gallery below, and a mast
		# on the open side of the pavement.
		for n in 3:
			var w := _frame(t, s * (1.36 + n * 0.145), 21.9, 5.0)
			var cloth: Color = [TEAL, Color("fdf3dc"), CORAL][n]
			k.box(w, 0, 3.2, 0, 2.0, 3.6, 0.08, cloth)
			k.box(w, 0, 6.8, 0.05, 2.3, 0.18, 0.2, DARK)
			k.box(w, 0, 3.5, -0.06, 2.0, 0.4, 0.06, WHITE if n != 1 else NAVY)
			_tide(k, w.translated_local(Vector3(0, 5.3, -0.08)), 0.42, WHITE if n != 1 else TEAL)
		var m := t * Transform3D(Basis(Vector3.UP, PI), Vector3(s * 19.2, 0, 22.8))
		k.cylinder(m, 0.34, 0.3, 0.5, 8, DARK)
		k.cylinder(m, 0.15, 0.11, 9.8, 8, PALE)
		k.box(m, 0, 9.4, -0.1, 2.3, 0.14, 0.14, DARK)
		k.box(m, 0, 3.4, -0.2, 2.1, 6.0, 0.06, TEAL)
		k.box(m, 0, 3.9, -0.25, 2.1, 0.5, 0.05, WHITE)
		_tide(k, m.translated_local(Vector3(0, 7.4, -0.27)), 0.44, WHITE)
		_tide(k, m * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 7.4, -0.13)), 0.44, WHITE)


## Street level. The octagon has a role for each side: gates for the public on the corners with wide pavement,
## a closed gate under the viaduct, the yard at the back and the duellists' door in the west.
static func _street(k: CityMesh, teal: CityMesh, coral: CityMesh, t: Transform3D) -> void:
	# Frosted panes up to the height of the eyes, so nobody looks from the street into the halls.
	for i in range(3, SIDES - 3):
		if _behind_hall(i):
			continue
		var u := TAU * i / SIDES
		var v := TAU * (i + 1) / SIDES
		k.quad2(t * _at(u, 20.07, 1.3), t * _at(v, 20.07, 1.3), t * _at(v, 20.07, 2.45), t * _at(u, 20.07, 2.45), Color("7f97a3"), Color("a9bdc4"))
		k.quad(t * _at(u, 20.09, 2.45), t * _at(v, 20.09, 2.45), t * _at(v, 20.09, 2.58), t * _at(u, 20.09, 2.58), TEAL if i < SIDES / 2 else CORAL)
	for i in range(1, 7):
		_pier_paint(k, _frame(t, TAU * (i + 0.5) / 8, 20.4, 0.5), i)
	for side in range(2, 7):
		var f := _frame(t, TAU * side / 8, CityLayout.STADIUM_R + 0.2, 0.0)
		if side in HALLS:
			for s: float in [-1.0, 1.0]:
				k.box(f, s * 4.4, 0.45, 0.22, 4.4, 0.18, 0.42, STEEL)
		else:
			k.box(f, 0, 0.45, 0.22, 13.2, 0.18, 0.42, STEEL)
		for n in 7:
			if side in HALLS and absi(n - 3) < 2:
				continue
			k.fine().trim_box(f, 6.3 - n * 2.1, 0.02, 0.0, 0.03, 0.42, 0.03, DARK)
		var left := _frame(t, TAU * (side - 0.25) / 8, 20.2, 0.0)
		var right := _frame(t, TAU * (side + 0.25) / 8, 20.2, 0.0)
		match side:
			2:
				_portal(k, teal, f, 4.4, side)
				_hall(k, f, TEAL if side < 4 else CORAL)
				_folding_gate(k, f, 4.0)
				_poster(k, left, 0)
				_poster(k, right, 1)
			3:
				_portal(k, teal, f, 4.4, side)
				_hall(k, f, TEAL if side < 4 else CORAL)
				_turnstiles(k, f, 4.0)
				_poster(k, left, 2)
				_poster(k, right, 0)
				_bike_rack(k, f.translated_local(Vector3(5.2, 0, -1.3)))
				_planter(k, f.translated_local(Vector3(-4.6, 0, -0.6)), 0)
				_planter(k, f.translated_local(Vector3(-6.9, 0, -0.6)), 1)
			4:
				_portal(k, teal, f, 4.6, side, "DELIVERIES")
				_yard(k, f, left, right)
			5:
				_portal(k, coral, f, 4.4, side)
				_hall(k, f, TEAL if side < 4 else CORAL)
				_turnstiles(k, f, 4.0)
				_round_board(k, left)
				_poster(k, right, 3)
				_planter(k, f.translated_local(Vector3(6.4, 0, -0.6)), 2)
				_bins(k, f.translated_local(Vector3(4.2, 0, -0.5)))
				_fountain(k, f.translated_local(Vector3(-4.6, 0, -0.5)))
			6:
				_portal(k, coral, f, 3.4, side, "DUELLISTS")
				_duellists_door(k, f)
				_round_board(k, left)
				_poster(k, right, 1)


static func _words(k: CityMesh, t: Transform3D, words: String, height: float, col: Color, wide: float) -> void:
	k.fine().text(t, words, height, col, wide)


## Number of a gate on an amber tile, resting on `y`.
static func _number(k: CityMesh, f: Transform3D, x: float, y: float, z: float, size: float, n: int) -> void:
	k.box(f, x, y, z, size, size, 0.08, AMBER)
	k.fine().text(f.translated_local(Vector3(x, y + size * 0.5, z - 0.06)), str(n), size * 0.78, DARK)


## Foot of a pier: bumper stripes, a band in the colour of its half, and the gates to either side with arrows.
static func _pier_paint(k: CityMesh, f: Transform3D, i: int) -> void:
	var trim := k.fine()
	var tone := TEAL if i < 4 else CORAL
	k.box(f, 0, 1.005, 0.2, 2.96, 0.415, 3.26, tone)
	k.box(f, 0, 1.42, 0.2, 2.94, 0.08, 3.24, WHITE)
	if i in [3, 4]:
		for n in 6:
			var x := 1.36 - n * 0.56
			_poly(k, f, [Vector2(x + 0.14, 0.12), Vector2(x - 0.14, 0.12), Vector2(x + 0.1, 0.88), Vector2(x + 0.38, 0.88)] if n > 0 else [Vector2(x + 0.14, 0.12), Vector2(x - 0.14, 0.12), Vector2(x + 0.1, 0.88), Vector2(x + 0.3, 0.88)], -1.715, AMBER)
	else:
		for y: float in [0.24, 0.6]:
			k.box(f, 0, y, 0.1, 3.44, 0.16, 3.64, AMBER)
	# Joints of the slabs, on the front and round the corners.
	for y: float in [2.35, 3.75]:
		trim.box(f, 0, y, 0.2, 2.92, 0.03, 3.22, DARK)
	k.box(f, 0, 1.95, -1.655, 0.07, 1.4, 0.03, tone)
	for way: float in [1.0, -1.0]:
		var gate := i + 1 if way > 0.0 else i % 6 + 2 if i < 6 else 1
		trim.text(f.translated_local(Vector3(way * 0.46, 2.95, -1.67)), str(gate), 0.72, DARK)
		_poly(k, f, [Vector2(0.24, 2.0), Vector2(0.23, 2.0), Vector2(0.23, 2.36), Vector2(0.24, 2.36)], -1.66, tone, 0.0, way)
		_poly(k, f, [Vector2(0.72, 2.17), Vector2(0.46, 1.95), Vector2(0.46, 2.41), Vector2(0.72, 2.19)], -1.66, tone, 0.0, way)
		_poly(k, f, [Vector2(0.46, 2.11), Vector2(0.2, 2.11), Vector2(0.2, 2.25), Vector2(0.46, 2.25)], -1.66, tone, 0.0, way)


## Frame of a gate in front of the plinth: dark opening, or the mouth of a hall, two jambs and a lintel with its number and its name.
static func _portal(k: CityMesh, glow: CityMesh, f: Transform3D, w: float, side: int, words := "GATE") -> void:
	if side in HALLS:
		# Cheeks that close the drum on both sides of the hall.
		for s: float in [-1.0, 1.0]:
			k.box(f, s * 2.36, 0, 0.51, 0.6, 3.2, 0.4, STEEL)
	else:
		k.box(f, 0, 0, 0.35, w, 3.2, 0.72, DARK)
	k.kind = CityMesh.METAL
	for s: float in [-1.0, 1.0]:
		k.box(f, s * w * 0.5, 0, 0.1, 0.36, 2.5, 0.8, PALE)
	k.kind = CityMesh.PAINT
	for s: float in [-1.0, 1.0]:
		k.box(f, s * w * 0.5, 0, 0.1, 0.42, 0.34, 0.86, AMBER if side == 4 else TEAL if side < 4 else CORAL)
	k.box(f, 0, 2.5, 0.07, w + 0.5, 0.78, 0.86, NAVY)
	k.box(f, 0, 3.28, 0.04, w + 0.66, 0.1, 1.0, STEEL)
	glow.box(f, 0, 2.5, -0.37, w + 0.5, 0.06, 0.04, Color.WHITE)
	_number(k, f, w * 0.5 - 0.25, 2.6, -0.38, 0.58, side + 1)
	_words(k, f.translated_local(Vector3(-0.35, 2.9, -0.375)), words, 0.5, Color.WHITE, w - 1.5)
	k.kind = CityMesh.NEON
	for s: float in [-1.0, 1.0]:
		k.box(f, s * w * 0.24, 2.44, -0.16, 0.8, 0.06, 0.18, Color("ffe9b8"))
	k.kind = CityMesh.PAINT


## Lit hall behind a public gate: a flight of steps between two walls that climbs under a rising ceiling to a
## landing, with the far stand and the evening light at the end. `tone` is the colour of its half.
static func _hall(k: CityMesh, f: Transform3D, tone: Color) -> void:
	var x := HALL_X
	var steps := 12
	var rise := 0.18
	var tread := 0.32
	var foot := 0.9
	var top := steps * rise
	var head := foot + steps * tread
	for n in steps:
		var y := n * rise
		var z := foot + n * tread
		var deep := z + tread if n < steps - 1 else HALL_END
		k.quad(f * Vector3(x, y, z), f * Vector3(-x, y, z), f * Vector3(-x, y + rise, z), f * Vector3(x, y + rise, z), CityMesh.shade(STEEL, -0.55))
		k.quad(f * Vector3(x, y + rise, z), f * Vector3(-x, y + rise, z), f * Vector3(-x, y + rise, deep), f * Vector3(x, y + rise, deep), CityMesh.shade(STEEL, 0.1))
	# Section of the ceiling, depth and height: flat under the lintel, then up with the steps.
	var roof: Array[Vector2] = [Vector2(0.5, 2.5), Vector2(1.3, 2.5), Vector2(head, 4.6), Vector2(HALL_END, 4.6)]
	for n in 3:
		var p := roof[n]
		var q := roof[n + 1]
		k.quad(f * Vector3(-x, p.y, p.x), f * Vector3(x, p.y, p.x), f * Vector3(x, q.y, q.x), f * Vector3(-x, q.y, q.x), Color("6d5f60"))
		k.quad2(f * Vector3(x, 0, p.x), f * Vector3(x, 0, q.x), f * Vector3(x, q.y, q.x), f * Vector3(x, p.y, p.x), Color("8a7668"), Color("c9a988"))
		k.quad2(f * Vector3(-x, 0, q.x), f * Vector3(-x, 0, p.x), f * Vector3(-x, p.y, p.x), f * Vector3(-x, q.y, q.x), Color("8a7668"), Color("c9a988"))
		# Outer skin, which keeps the sun over the court from shining through.
		k.quad(f * Vector3(x, p.y, p.x), f * Vector3(-x, p.y, p.x), f * Vector3(-x, q.y, q.x), f * Vector3(x, q.y, q.x), DARK)
		k.quad(f * Vector3(x, 0, q.x), f * Vector3(x, 0, p.x), f * Vector3(x, p.y, p.x), f * Vector3(x, q.y, q.x), DARK)
		k.quad(f * Vector3(-x, 0, p.x), f * Vector3(-x, 0, q.x), f * Vector3(-x, q.y, q.x), f * Vector3(-x, p.y, p.x), DARK)
	k.quad(f * Vector3(-x, 0, HALL_END), f * Vector3(x, 0, HALL_END), f * Vector3(x, 4.6, HALL_END), f * Vector3(-x, 4.6, HALL_END), DARK)
	# A painted band and a handrail follow the flight on both walls.
	var up := Vector3(0, top, head - foot)
	for s: float in [-1.0, 1.0]:
		var at := f * Vector3(s * (x - 0.02), 0.5, foot)
		k.strut(at, at + f.basis * up, 0.03, 0.3, tone)
		var rail := f * Vector3(s * (x - 0.12), 1.0, foot)
		k.strut(rail, rail + f.basis * up, 0.06, 0.06, BRASS)
		for n in 4:
			var post := Vector3(s * (x - 0.06), 0.98, foot) + up * (n + 0.5) / 4.0
			k.fine().strut(f * post, f * (post - Vector3(s * 0.08, 0, 0)), 0.04, 0.04, DARK)
	k.kind = CityMesh.NEON
	k.quad2(f * Vector3(x, top, HALL_END), f * Vector3(-x, top, HALL_END), f * Vector3(-x, 4.6, HALL_END), f * Vector3(x, 4.6, HALL_END), Color("a87c4a"), Color("ffd9a0"))
	k.kind = CityMesh.PAINT
	# The far stand, seen over the last step.
	for n in 3:
		k.box(f, 0, top + n * 0.24, HALL_END - 0.12, x * 2.0 - n * 0.5, 0.2, 0.16, [TEAL, NAVY, CORAL][n])


## Scissor lattice drawn across a gate that opens only on the night of a final.
static func _folding_gate(k: CityMesh, f: Transform3D, w: float) -> void:
	var trim := k.fine()
	var n := 8
	var step := w / n
	for i in n + 1:
		k.box(f, w * 0.5 - i * step, 0.06, -0.17, 0.06, 2.3, 0.06, NAVY)
	for i in n:
		var x := w * 0.5 - i * step
		for y: float in [0.25, 1.25]:
			trim.strut(f * Vector3(x, y, -0.14), f * Vector3(x - step, y + 0.9, -0.14), 0.035, 0.035, PALE)
			trim.strut(f * Vector3(x, y + 0.9, -0.2), f * Vector3(x - step, y, -0.2), 0.035, 0.035, PALE)
	for y: float in [0.04, 2.36]:
		k.box(f, 0, y, -0.17, w, 0.07, 0.14, DARK)
	k.box(f, 0, 0.98, -0.24, 0.34, 0.44, 0.08, AMBER)


## Four lanes between cabinets, each with a three-armed wheel and a lamp.
static func _turnstiles(k: CityMesh, f: Transform3D, w: float) -> void:
	for i in 5:
		var x := w * 0.5 - 0.12 - i * (w - 0.24) / 4.0
		k.kind = CityMesh.METAL
		k.box(f, x, 0, -0.72, 0.26, 0.98, 1.1, TEAL if i % 2 else NAVY)
		k.kind = CityMesh.PAINT
		k.box(f, x, 0.98, -0.72, 0.32, 0.07, 1.16, PALE)
		k.kind = CityMesh.NEON
		k.box(f, x, 0.72, -1.29, 0.14, 0.14, 0.04, Color("6df2b4") if i != 2 else Color("ffb83d"))
		k.kind = CityMesh.PAINT
		if i == 4:
			continue
		var hub := Vector3(x - 0.13, 0.78, -0.85)
		k.strut(f * hub, f * (hub - Vector3(0.12, 0, 0)), 0.14, 0.14, DARK)
		for arm in 3:
			var a := TAU * arm / 3.0 + PI
			k.strut(f * (hub - Vector3(0.1, 0, 0)), f * (hub + Vector3(-0.72 if arm == 0 else -0.3, 0.0 if arm == 0 else -0.34, 0.0 if arm == 0 else sin(a) * 0.45)), 0.05, 0.05, WHITE)


## Cup poster between two pilasters: tide, cog, spark or the fighter of the day.
static func _poster(k: CityMesh, f: Transform3D, pick: int) -> void:
	k.box(f, 0, 1.42, -0.05, 1.5, 2.1, 0.12, DARK)
	k.box(f, 0, 1.49, -0.09, 1.36, 1.96, 0.08, [TEAL, Color("fdf3dc"), CORAL, NAVY][pick])
	var m := f.translated_local(Vector3(0, 2.62, -0.15))
	k.kind = CityMesh.PLAIN
	match pick:
		0:
			_plain_disc(k, m.translated_local(Vector3(0, 0.12, 0.01)), 0.46, 14, AMBER)
			_tide(k, m.translated_local(Vector3(0, -0.12, -0.01)), 0.3, WHITE)
		1:
			k.gear(m.translated_local(Vector3(0, 0.2, -0.05)), 0.42, 8, 0.05, NAVY, NAVY)
			_tide(k, m.translated_local(Vector3(0, -0.47, 0)), 0.14, CORAL)
		2:
			for n in 5:
				var a := 0.35 + n * 0.61
				var d := Vector2(cos(a), sin(a))
				_poly(k, m, [Vector2(0, -0.42), Vector2(-0.01, -0.42), Vector2(-d.y * 0.1, d.x * 0.1 - 0.42) + d * 0.66, Vector2(d.y * 0.1, -d.x * 0.1 - 0.42) + d * 0.66], 0.005, Color("ffd9a0"))
			_crest(k, m, 0.36, 2, WHITE)
		3:
			_plain_disc(k, m.translated_local(Vector3(0, 0.05, 0.01)), 0.52, 14, TEAL)
			_crest(k, m.translated_local(Vector3(0, 0.05, 0)), 0.38, 3, AMBER)
	k.kind = CityMesh.PAINT
	k.box(f, 0, 1.495, -0.1, 1.35, 0.415, 0.08, WHITE if pick != 1 else NAVY)
	for n in 2:
		k.fine().trim_box(f, 0.1 * n, 1.74 - n * 0.14, -0.145, 1.0 - n * 0.3, 0.07, 0.02, NAVY if pick != 1 else WHITE)


## Board with the duels of the day: crest against crest, the one being fought marked in amber.
static func _round_board(k: CityMesh, f: Transform3D) -> void:
	k.box(f, 0, 1.4, -0.06, 2.04, 2.0, 0.16, DARK)
	k.box(f, 0, 2.94, -0.12, 1.94, 0.4, 0.08, CORAL)
	_words(k, f.translated_local(Vector3(0, 3.14, -0.17)), "TODAY'S ROUND", 0.27, Color.WHITE, 1.78)
	var hues: Array[Color] = [Color("5ff2dc"), Color("ff8a5c"), Color("ffd35c"), Color("8fb8ff"), Color("ff7f9d"), Color("9be86a"), Color("f4f0e4"), Color("c79bff")]
	k.kind = CityMesh.NEON
	for row in 4:
		var y := 2.72 - row * 0.36
		_poly(k, f, [Vector2(0.95, y - 0.15), Vector2(-0.95, y - 0.15), Vector2(-0.95, y + 0.15), Vector2(0.95, y + 0.15)], -0.145, Color("c98a24") if row == 1 else Color("1d4258"))
		for way: float in [1.0, -1.0]:
			var n := row * 2 + (0 if way > 0.0 else 1)
			_crest(k, f.translated_local(Vector3(way * 0.76, y, -0.155)), 0.09, n + row, hues[n])
			_poly(k, f, [Vector2(0.56, y - 0.05), Vector2(0.16, y - 0.05), Vector2(0.16, y + 0.05), Vector2(0.56, y + 0.05)], -0.155, hues[n], 0.0, way)
		_poly(k, f, [Vector2(0.0, y - 0.07), Vector2(-0.07, y), Vector2(0.0, y + 0.07), Vector2(0.07, y)], -0.155, WHITE)
	k.kind = CityMesh.PAINT


## Back of the house: roller shutter, staff door, meters, pipes and what the carriers left.
static func _yard(k: CityMesh, f: Transform3D, left: Transform3D, right: Transform3D) -> void:
	k.kind = CityMesh.METAL
	for n in 6:
		k.box(f, 0, 0.06 + n * 0.4, -0.05, 4.2, 0.37, 0.1, CityMesh.shade(WHITE, -0.2 if n % 2 else -0.08))
	k.kind = CityMesh.PAINT
	k.box(f, 0, 0.3, -0.13, 0.7, 0.08, 0.08, DARK)
	for s: float in [-1.0, 1.0]:
		for n in 3:
			k.box(f, s * 2.3, 0.62 + n * 0.62, -0.31, 0.37, 0.3, 0.04, AMBER)
		k.cylinder(f.translated_local(Vector3(s * 2.75, 0, -0.75)), 0.13, 0.13, 0.95, 8, AMBER, true)
		k.cylinder(f.translated_local(Vector3(s * 2.75, 0.55, -0.75)), 0.135, 0.135, 0.2, 8, DARK, false)
	# Staff door with its lamp, two steps up.
	k.box(left, 0, 0.5, -0.12, 1.5, 2.6, 0.5, STEEL)
	k.kind = CityMesh.METAL
	k.box(left, 0, 0.62, -0.38, 1.1, 2.2, 0.08, CORAL)
	k.kind = CityMesh.PAINT
	k.box(left, 0, 2.05, -0.43, 0.5, 0.42, 0.04, NAVY)
	k.box(left, -0.4, 1.55, -0.45, 0.08, 0.26, 0.08, AMBER)
	k.box(left, 0, 3.1, -0.36, 1.7, 0.1, 0.9, DARK)
	k.kind = CityMesh.NEON
	k.box(left, 0, 2.92, -0.42, 0.5, 0.12, 0.16, Color("ffe9b8"))
	k.kind = CityMesh.PAINT
	var foot := f.translated_local(Vector3(3.95, 0, -0.3))
	k.box(foot, 0, 0, 0, 1.6, 0.3, 0.6, STEEL)
	k.box(foot, 0, 0, -0.45, 1.6, 0.15, 0.36, STEEL)
	# Meters, a louvre and the pipes that feed them.
	k.kind = CityMesh.METAL
	for n in 3:
		k.box(right, 0.72 - n * 0.52, 1.5, -0.14, 0.44, 0.66, 0.3, [PALE, TEAL, PALE][n])
	k.box(right, 0.2, 2.45, -0.1, 1.5, 0.75, 0.2, NAVY)
	k.kind = CityMesh.PAINT
	for n in 3:
		_plain_disc(k, right.translated_local(Vector3(0.72 - n * 0.52, 1.95, -0.3)), 0.13, 8, WHITE)
		k.box(right, 0.2, 2.53 + n * 0.22, -0.22, 1.4, 0.08, 0.08, PALE)
		k.cylinder(right.translated_local(Vector3(0.72 - n * 0.52, 0.55, -0.16)), 0.05, 0.05, 0.96, 6, BRASS, false)
	for x: float in [-0.92, -1.14]:
		k.cylinder(right.translated_local(Vector3(x, 0.5, -0.24)), 0.09, 0.09, 3.7, 8, STEEL if x > -1.0 else CORAL, false)
		for y: float in [1.2, 2.9]:
			k.fine().box(right, x, y, -0.2, 0.24, 0.08, 0.26, DARK)
	# Bin on wheels, and crates by the shutter.
	var bin := f.translated_local(Vector3(-4.5, 0, -0.75))
	k.kind = CityMesh.METAL
	k.box(bin, 0, 0.16, 0, 1.9, 0.95, 0.9, TEAL)
	k.box(bin, 0, 1.11, 0, 2.0, 0.12, 1.0, NAVY)
	k.kind = CityMesh.PAINT
	_tide(k, bin.translated_local(Vector3(0, 0.66, -0.47)), 0.18, WHITE)
	for x: float in [-0.75, 0.75]:
		k.box(bin, x, 0, 0, 0.12, 0.18, 0.7, DARK)
	for at: Vector3 in [Vector3(6.0, 0, -0.6), Vector3(6.85, 0, -0.75), Vector3(6.35, 0.7, -0.65)]:
		k.box(f, at.x, at.y, at.z, 0.76, 0.68, 0.7, Color("b07a4c"))
		k.box(f, at.x, at.y + 0.26, at.z, 0.79, 0.14, 0.73, Color("8a5c3a"))


## Door of the fighters: two leaves in the colours of the corners, under their crests.
static func _duellists_door(k: CityMesh, f: Transform3D) -> void:
	for s: float in [-1.0, 1.0]:
		k.kind = CityMesh.METAL
		k.box(f, s * 0.77, 0.05, -0.06, 1.46, 2.38, 0.12, TEAL if s > 0.0 else CORAL)
		k.kind = CityMesh.PAINT
		k.box(f, s * 0.77, 0.05, -0.13, 1.46, 0.36, 0.04, PALE)
		k.box(f, s * 0.16, 0.95, -0.17, 0.07, 0.6, 0.1, BRASS)
		_plain_disc(k, f.translated_local(Vector3(s * 0.8, 1.72, -0.13)), 0.42, 14, WHITE)
		k.kind = CityMesh.PLAIN
		_crest(k, f.translated_local(Vector3(s * 0.8, 1.72, -0.14)), 0.24, 0 if s > 0.0 else 2, NAVY)
		k.kind = CityMesh.PAINT


## Disc without the ink that would cut it into slices.
static func _plain_disc(k: CityMesh, t: Transform3D, r: float, n: int, col: Color) -> void:
	var was := k.kind
	k.kind = CityMesh.PLAIN
	_disc(k, t, r, n, col)
	k.kind = was


static func _bike_rack(k: CityMesh, f: Transform3D) -> void:
	k.box(f, 0, 0, 0, 2.5, 0.05, 0.12, DARK)
	for n in 4:
		var x := 0.99 - n * 0.66
		for p: Array in [[Vector3(x, 0.03, 0.38), Vector3(x, 0.72, 0.38)], [Vector3(x, 0.72, 0.42), Vector3(x, 0.72, -0.42)], [Vector3(x, 0.72, -0.38), Vector3(x, 0.03, -0.38)]]:
			k.strut(f * p[0], f * p[1], 0.07, 0.07, TEAL, f.basis.x)


## Long box of greenery with the wave of the cup on its front.
static func _planter(k: CityMesh, f: Transform3D, pick: int) -> void:
	k.box(f, 0, 0, 0, 1.9, 0.52, 0.62, PALE)
	k.box(f, 0, 0.52, 0, 2.0, 0.09, 0.72, STEEL)
	k.box(f, 0, 0.58, 0, 1.76, 0.05, 0.5, Color("4b3a35"))
	_tide(k, f.translated_local(Vector3(0, 0.27, -0.32)), 0.13, TEAL if pick < 2 else CORAL)
	for n in 22:
		var a := n * 2.4 + pick
		var at := Vector3(0.78 - (n % 11) * 0.156, 0.62, -0.1 if n < 11 else 0.12)
		var d := f.basis * Vector3(cos(a) * 0.55, 1.0, sin(a) * 0.55).normalized()
		k.leaf(f * at, d, 0.44 + 0.1 * sin(n * 1.7), 0.2, Color("2f6b45"), Color("7cc05a"))


## Two bins for paper and cans under one lid.
static func _bins(k: CityMesh, f: Transform3D) -> void:
	k.kind = CityMesh.METAL
	for s: float in [-1.0, 1.0]:
		k.box(f, s * 0.31, 0.06, 0, 0.58, 0.9, 0.52, TEAL if s > 0.0 else AMBER)
	k.kind = CityMesh.PAINT
	k.box(f, 0, 0, 0, 1.16, 0.06, 0.48, DARK)
	k.box(f, 0, 0.96, 0, 1.26, 0.1, 0.6, NAVY)
	for s: float in [-1.0, 1.0]:
		k.box(f, s * 0.31, 0.7, -0.27, 0.34, 0.12, 0.03, DARK)


## Drinking fountain: a cog on the back plate, a basin on a pedestal and a step for the small ones.
static func _fountain(k: CityMesh, f: Transform3D) -> void:
	k.box(f, 0, 0, 0.25, 1.1, 1.55, 0.2, TEAL)
	k.box(f, 0, 1.55, 0.22, 1.24, 0.1, 0.34, WHITE)
	k.kind = CityMesh.PLAIN
	k.gear(f.translated_local(Vector3(0, 1.25, 0.09)), 0.22, 6, 0.03, BRASS, BRASS)
	k.kind = CityMesh.PAINT
	k.cylinder(f.translated_local(Vector3(0, 0, -0.12)), 0.24, 0.16, 0.78, 8, STEEL, false)
	k.cylinder(f.translated_local(Vector3(0, 0.76, -0.12)), 0.2, 0.42, 0.17, 10, PALE, true)
	_plain_disc(k, f * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.94, -0.12)), 0.33, 10, Color("7fd3e0"))
	k.strut(f * Vector3(0, 0.92, 0.16), f * Vector3(0, 1.1, 0.0), 0.06, 0.06, BRASS)
	k.box(f, 0.78, 0, -0.1, 0.44, 0.22, 0.44, STEEL)


## Four numbered ticket windows under a striped awning.
static func _tickets(k: CityMesh, f: Transform3D) -> void:
	k.box(f, 0, 0, -0.44, 7.0, 0.5, 0.16, DARK)
	for n in 4:
		var x := 2.55 - n * 1.7
		k.kind = CityMesh.METAL
		k.box(f, x, 0.5, -0.46, 1.6, 0.75, 0.16, TEAL if n % 2 else NAVY)
		k.box(f, x, 1.25, -0.6, 1.5, 0.08, 0.5, PALE)
		k.box(f, x, 1.33, -0.42, 1.56, 1.5, 0.12, PALE)
		k.kind = CityMesh.PAINT
		k.glass(f * Vector3(x + 0.62, 1.45, -0.5), f * Vector3(x - 0.62, 1.45, -0.5), f * Vector3(x - 0.62, 2.7, -0.5), f * Vector3(x + 0.62, 2.7, -0.5))
		k.box(f, x, 1.36, -0.52, 0.5, 0.2, 0.05, DARK)
		k.box(f, x, 2.9, -0.5, 0.5, 0.5, 0.1, AMBER)
		k.text(f.translated_local(Vector3(x, 3.15, -0.57)), str(n + 1), 0.4, DARK)
	for n in 10:
		var x := 3.33 - n * 0.74
		var c := TEAL if n % 2 else WHITE
		var cloth := [f * Vector3(x + 0.37, 3.45, -1.7), f * Vector3(x - 0.37, 3.45, -1.7), f * Vector3(x - 0.37, 3.95, -0.45), f * Vector3(x + 0.37, 3.95, -0.45)]
		k.quad(cloth[0], cloth[1], cloth[2], cloth[3], c)
		k.quad(cloth[1], cloth[0], cloth[3], cloth[2], CityMesh.shade(c, -0.1))
		k.box(f, x, 3.2, -1.7, 0.74, 0.26, 0.04, c)
	for n in 4:
		_ticket_window(k, k.fine(), f.translated_local(Vector3(2.55 - n * 1.7, 0, 0)), TEAL if n % 2 else NAVY, n)
	var trim := k.fine()
	for n in 5:
		var x := 3.4 - n * 1.7
		trim.strut(f * Vector3(x, 2.95, -0.4), f * Vector3(x, 3.44, -1.6), 0.05, 0.06, DARK, f.basis.x)
		if n % 4 == 0:
			continue
		# Between two windows: a cover strip, and the socket the rope of the queue hooks into.
		trim.trim_box(f, x, 1.33, -0.41, 0.06, 1.5, 0.02, DARK)
		trim.trim_box(f, x, 0.14, -0.528, 0.14, 0.24, 0.016, STEEL)
		trim.cylinder(f * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(x, 0.26, -0.536)), 0.05, 0.045, 0.03, 8, BRASS)
		CityLandmarks._plate(trim, f, x - 0.02, x + 0.02, 0.24, 0.28, -0.569, DARK)


## Joinery of one window: framed panel and kick plate below the counter, a coin tray on it, a speaking grille and a
## list of prices on the glass, and a lamp under the number.
static func _ticket_window(k: CityMesh, trim: CityMesh, f: Transform3D, paint: Color, pick: int) -> void:
	var pale := CityMesh.shade(paint, 0.16)
	for y: float in [0.5, 1.16]:
		trim.trim_box(f, 0, y, -0.5525, 1.6, 0.09, 0.025, pale)
	for x: float in [-0.755, 0.755]:
		trim.trim_box(f, x, 0.59, -0.5525, 0.09, 0.57, 0.025, pale)
		for y: float in [0.545, 1.205]:
			CityLandmarks._plate(trim, f, x - 0.016, x + 0.016, y - 0.016, y + 0.016, -0.569, BRASS)
	trim.trim_box(f, 0, 0.67, -0.547, 1.2, 0.41, 0.014, CityMesh.shade(paint, 0.07))
	k.dim(f * Vector3(0.8, 0.9, -0.572), f * Vector3(-0.8, 0.9, -0.572), f * Vector3(-0.8, 1.25, -0.572), f * Vector3(0.8, 1.25, -0.572), 0.0, 0.6)
	trim.kind = CityMesh.METAL
	trim.trim_box(f, 0, 0.1, -0.528, 1.46, 0.3, 0.016, STEEL)
	trim.kind = CityMesh.PAINT
	for x: float in [-0.68, 0.68]:
		for y: float in [0.15, 0.35]:
			CityLandmarks._plate(trim, f, x - 0.016, x + 0.016, y - 0.016, y + 0.016, -0.54, DARK)
	trim.trim_box(f, 0, 1.262, -0.857, 1.5, 0.05, 0.014, BRASS)
	trim.box(f, 0, 1.33, -0.68, 0.46, 0.012, 0.24, STEEL)
	trim.box(f, 0, 1.342, -0.68, 0.38, 0.004, 0.17, DARK)
	# Sash round the glass, in the paint of the panel.
	for y: float in [1.4, 2.68]:
		trim.trim_box(f, 0, y, -0.505, 1.36, 0.07, 0.05, paint)
	for x: float in [-0.645, 0.645]:
		trim.trim_box(f, x, 1.47, -0.505, 0.07, 1.21, 0.05, paint)
	trim.cylinder(f * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 1.78, -0.5)), 0.13, 0.12, 0.03, 10, BRASS)
	for n in 4:
		var half := 0.05 if n % 3 == 0 else 0.08
		CityLandmarks._plate(trim, f, -half, half, 1.72 + n * 0.035, 1.735 + n * 0.035, -0.534, DARK)
	# Prices: a bar for what it is and a short one for what it costs.
	CityLandmarks._plate(trim, f, 0.14, 0.57, 2.14, 2.62, -0.506, WHITE, CityMesh.PAINT)
	CityLandmarks._plate(trim, f, 0.16, 0.55, 2.52, 2.6, -0.51, CORAL)
	for n in 4:
		var y := 2.19 + n * 0.08
		CityLandmarks._plate(trim, f, 0.33 - ((n + pick) % 3) * 0.03, 0.53, y, y + 0.035, -0.51, NAVY)
		CityLandmarks._plate(trim, f, 0.18, 0.24, y, y + 0.035, -0.51, TEAL)
	trim.trim_box(f, 0, 2.8, -0.52, 1.1, 0.07, 0.24, DARK)
	trim.kind = CityMesh.NEON
	trim.trim_box(f, 0, 2.77, -0.53, 1.0, 0.03, 0.18, Color("fff3cf"))
	trim.kind = CityMesh.PAINT


## Light racks over the stepped piers: their backs carry the mark of the cup towards the street.
static func _masts(k: CityMesh, teal: CityMesh, t: Transform3D) -> void:
	for i in range(1, 7):
		var f := _frame(t, TAU * (i + 0.5) / 8, 20.4, 0.5)
		for s: float in [-1.0, 1.0]:
			# They end inside the foot rail of the rack, which leans back out of their way.
			k.strut(f * Vector3(s * 0.8, 16.7, -3.2), f * Vector3(s * 0.59, 25.5, -3.62), 0.36, 0.44, PALE, f.basis.z)
			k.strut(f * Vector3(s * 0.6, 25.4, -3.6), f * Vector3(s * 0.8, 21.4, -0.9), 0.16, 0.16, DARK)
		for n in 5:
			var u := (n + 0.5) / 6.0
			var a := Vector3(0.78 - u * 0.2, 16.9 + u * 9.2, -3.2 - u * 0.45)
			k.strut(f * a, f * Vector3(-a.x + 0.05, a.y + 1.2, a.z - 0.05), 0.12, 0.12, STEEL)
		var rack := f * Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0, 25.6, -3.7))
		k.kind = CityMesh.METAL
		k.box(rack, 0, 0, 0, 5.2, 3.3, 0.5, NAVY)
		k.kind = CityMesh.PAINT
		k.box(rack, 0, 3.3, 0, 5.5, 0.24, 0.8, DARK)
		k.box(rack, 0, -0.2, 0, 5.5, 0.24, 0.8, DARK)
		_tide(k, rack.translated_local(Vector3(0, 1.65, -0.29)), 0.72, AMBER)
		teal.box(rack, 0, -0.32, -0.3, 5.0, 0.1, 0.12, Color.WHITE)
		k.kind = CityMesh.NEON
		for x in 4:
			for y in 2:
				k.box(rack, -1.8 + x * 1.2, 0.3 + y * 1.45, 0.3, 0.95, 1.2, 0.12, Color("fff3cf"))
		k.kind = CityMesh.PAINT


## Flags over the gate and dressed side walls on its two piers.
static func _crown(k: CityMesh, t: Transform3D) -> void:
	var g := t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, CityLayout.STADIUM_R + 0.4))
	for n in 4:
		flag(k, g.translated_local(Vector3([-10.1, -8.9, 8.9, 10.1][n], 21.7, [-1.4, 1.6, 1.6, -1.4][n])), 4.4, [TEAL, CORAL, AMBER, TEAL][n], n)
	for s: float in [-1.0, 1.0]:
		var w := g * Transform3D(Basis(Vector3.UP, -s * PI / 2), Vector3(s * 10.8, 0, 1.6))
		for x: float in [-3.3, 3.3]:
			k.box(w, x, 1.0, -0.08, 0.36, 9.0, 0.2, STEEL)
			k.box(w, x, 10.5, -0.08, 0.36, 10.6, 0.2, STEEL)
		k.box(w, 0, 5.3, -0.08, 6.3, 0.26, 0.2, STEEL)
		for n in 2:
			k.box(w, 0, 1.9 + n * 4.1, -0.1, 3.0, 2.6, 0.2, DARK)
			k.glass(w * Vector3(1.3, 2.05 + n * 4.1, -0.22), w * Vector3(-1.3, 2.05 + n * 4.1, -0.22), w * Vector3(-1.3, 4.35 + n * 4.1, -0.22), w * Vector3(1.3, 4.35 + n * 4.1, -0.22))
		var cloth := TEAL if s > 0 else CORAL
		k.box(w, 0, 20.1, -0.3, 4.2, 0.18, 0.18, DARK)
		k.box(w, 0, 11.4, -0.26, 3.8, 8.7, 0.08, cloth)
		k.box(w, 0, 12.0, -0.32, 3.8, 0.5, 0.05, WHITE)
		k.box(w, 0, 12.8, -0.32, 3.8, 0.2, 0.05, AMBER)
		_tide(k, w.translated_local(Vector3(0, 16.6, -0.36)), 0.95, WHITE)


## Mast with a cloth caught mid-wave, drawn on both sides.
static func flag(k: CityMesh, t: Transform3D, h: float, col: Color, phase := 0) -> void:
	k.cylinder(t, 0.09, 0.06, h, 6, PALE)
	k.bead(t * Vector3(0, h, 0), 0.13, AMBER)
	var last := Vector3(0, h - 0.15, 0)
	for i in 4:
		var u := (i + 1) / 4.0
		var next := Vector3(-u * 2.2, h - 0.15 - u * 0.3, sin(u * 4.5 + phase) * 0.3 * u)
		var c := col if i != 1 else CityMesh.shade(col, 0.35)
		var drop := Vector3(0, -1.25, 0)
		k.quad(t * (last + drop), t * (next + drop), t * next, t * last, c)
		k.quad(t * (next + drop), t * (last + drop), t * last, t * next, CityMesh.shade(c, -0.08))
		last = next


## East screen: the draw of the cup. Eight entrants with their crests, the lit way of the winners and today's tide.
static func _bracket(k: CityMesh, s: Transform3D) -> void:
	k.kind = CityMesh.NEON
	for n in 9:
		_poly(k, s, [Vector2(4.7, 0.62 + n * 0.62), Vector2(-4.7, 0.62 + n * 0.62), Vector2(-4.7, 0.65 + n * 0.62), Vector2(4.7, 0.65 + n * 0.62)], -0.41, Color("1c6482"))
	var crests: Array[Color] = [Color("5ff2dc"), Color("ff8a5c"), Color("ffd35c"), Color("8fb8ff"), Color("ff7f9d"), Color("9be86a"), Color("f4f0e4"), Color("c79bff")]
	for way: float in [1.0, -1.0]:
		var dull := Color("3aa4b8") if way > 0.0 else Color("d06a62")
		var y := func(level: int, n: int) -> float: return 1.45 + (n + 0.5) * 3.3 / (4 >> level)
		for n in 4:
			var at: float = y.call(0, n)
			var crest := crests[n + (0 if way > 0.0 else 4)]
			_poly(k, s, [Vector2(4.4, at - 0.3), Vector2(3.05, at - 0.3), Vector2(2.95, at + 0.3), Vector2(4.4, at + 0.3)], -0.43, Color("0f2f44"), 0.0, way)
			_crest(k, s.translated_local(Vector3(way * 4.05, at, -0.45)), 0.2, n + (2 if way > 0.0 else 0), crest)
			_poly(k, s, [Vector2(3.75, at - 0.07), Vector2(3.2, at - 0.07), Vector2(3.2, at + 0.07), Vector2(3.75, at + 0.07)], -0.44, crest, 0.0, way)
		for level in 2:
			for n in 4 >> level:
				var from: float = y.call(level, n)
				var to: float = y.call(level + 1, n / 2)
				var x := 2.95 - level * 1.15
				var won: bool = n == ([1, 0][level] if way > 0.0 else [2, 1][level])
				var c := AMBER if won else dull
				var w := 0.055 if won else 0.035
				var z := -0.45 if won else -0.43
				_poly(k, s, [Vector2(x, from - w), Vector2(x - 0.6, from - w), Vector2(x - 0.6, from + w), Vector2(x, from + w)], z, c, 0.0, way)
				_poly(k, s, [Vector2(x - 0.6 + w, minf(from, to) - w), Vector2(x - 0.6 - w, minf(from, to) - w), Vector2(x - 0.6 - w, maxf(from, to) + w), Vector2(x - 0.6 + w, maxf(from, to) + w)], z, c, 0.0, way)
				_poly(k, s, [Vector2(x - 0.6, to - w), Vector2(x - 1.15, to - w), Vector2(x - 1.15, to + w), Vector2(x - 0.6, to + w)], z, c, 0.0, way)
	k.kind = CityMesh.PAINT
	_spark(k, s.translated_local(Vector3(0, 3.1, -0.5)), 0.68)
	k.text(s.translated_local(Vector3(0, 5.45, -0.46)), "HIGH TIDE CUP", 0.72, Color.WHITE, 7.6)
	k.text(s.translated_local(Vector3(0, 0.95, -0.46)), "HIGH TIDE 21:40", 0.42, Color("7fe6ee"), 5.0)
	k.kind = CityMesh.NEON
	_poly(k, s, [Vector2(4.2, 4.92), Vector2(-4.2, 4.92), Vector2(-4.2, 4.97), Vector2(4.2, 4.97)], -0.44, Color("5fe0e6"))
	k.kind = CityMesh.PAINT


## Small marks of the entrants: cog, wave, spark and key bow.
static func _crest(k: CityMesh, t: Transform3D, r: float, icon: int, col: Color) -> void:
	match icon % 4:
		0:
			_oval(k, t, Vector2(r, r), r * 0.3, col)
			for i in 4:
				_poly(k, t * Transform3D(Basis(Vector3.BACK, i * PI / 2), Vector3.ZERO), [Vector2(r * 0.25, r * 0.9), Vector2(-r * 0.25, r * 0.9), Vector2(-r * 0.2, r * 1.35), Vector2(r * 0.2, r * 1.35)], 0.0, col)
		1:
			for y: float in [-0.7, 0.2]:
				for n in 2:
					var x := r * (0.6 - n * 1.2)
					_poly(k, t, [Vector2(x + r * 0.6, r * y), Vector2(x, r * (y + 0.5)), Vector2(x, r * (y + 0.9)), Vector2(x + r * 0.6, r * (y + 0.4))], 0.0, col)
					_poly(k, t, [Vector2(x, r * (y + 0.5)), Vector2(x - r * 0.6, r * y), Vector2(x - r * 0.6, r * (y + 0.4)), Vector2(x, r * (y + 0.9))], 0.0, col)
		2:
			_poly(k, t, [Vector2(0.1, -0.1) * r, Vector2(-0.75, 0.1) * r, Vector2(-0.3, 1.2) * r, Vector2(0.2, 1.2) * r], 0.0, col)
			_poly(k, t, [Vector2(0.3, -1.2) * r, Vector2(0.2, -1.2) * r, Vector2(-0.1, 0.1) * r, Vector2(0.75, -0.1) * r], 0.0, col)
		3:
			# Wide butterfly-winged clockwork key with collar bar and notched drive foot.
			for s: float in [-1.0, 1.0]:
				var wing := t * Transform3D(Basis(Vector3.BACK, s * 0.18), Vector3(s * r * 0.62, r * 0.48, 0))
				_oval(k, wing, Vector2(r * 0.62, r * 0.36), r * 0.15, col)
			_poly(k, t, [Vector2(0.42, -0.02) * r, Vector2(-0.42, -0.02) * r, Vector2(-0.42, 0.20) * r, Vector2(0.42, 0.20) * r], 0.0, col)
			_poly(k, t, [Vector2(0.16, -1.05) * r, Vector2(-0.16, -1.05) * r, Vector2(-0.16, 0.56) * r, Vector2(0.16, 0.56) * r], 0.0, col)
			_poly(k, t, [Vector2(0.44, -1.05) * r, Vector2(-0.44, -1.05) * r, Vector2(-0.44, -0.82) * r, Vector2(0.44, -0.82) * r], 0.0, col)


## West screen: who fights next.
static func _next_duel(k: CityMesh, s: Transform3D) -> void:
	k.kind = CityMesh.NEON
	_poly(k, s, [Vector2(-1.0, 0.45), Vector2(-4.7, 0.45), Vector2(-4.7, 6.05), Vector2(0.6, 6.05)], -0.42, Color("a8482f"))
	# Rays behind the fighter.
	for n in 5:
		var a := 0.5 + n * 0.5
		var tip := Vector2(cos(a), sin(a)) * 3.0
		var side := Vector2(-sin(a), cos(a)) * 0.32
		var far := Vector2(-2.75, 2.6) + tip
		if far.x > -4.7 and far.y < 6.05 and far.x < 0.0:
			_poly(k, s, [Vector2(-2.75, 2.6), Vector2(-2.76, 2.6), far + side, far - side], -0.43, Color("c96a3c"))
	k.add(portrait({"head": "shirasagi", "torso": "namazu", "arm_r": "namazu", "arm_l": "shirasagi", "legs": "silent"}, Color("8dfff2"), -0.4, 0.4), s * Transform3D(Basis.from_scale(Vector3(7.6, 7.6, 1)), Vector3(-2.75, 0.5, -0.5)))
	_poly(k, s, [Vector2(4.7, 0.45), Vector2(-4.7, 0.45), Vector2(-4.7, 0.85), Vector2(4.7, 0.85)], -0.68, AMBER)
	for n in 3:
		var y := 1.35 + n * 0.55
		_crest(k, s.translated_local(Vector3(4.0, y + 0.18, -0.46)), 0.17, n, Color("ffe3b8"))
		k.box(s, 2.0, y + 0.06, -0.44, 2.9, 0.22, 0.06, Color("4a1b26"))
		k.box(s, 3.45 - (2.7 - n * 0.6) / 2.0, y + 0.09, -0.46, 2.7 - n * 0.6, 0.16, 0.08, [Color("ffb83d"), Color("ff8a5c"), Color("ffe3b8")][n])
	k.text(s.translated_local(Vector3(2.2, 5.0, -0.46)), "NEXT UP", 0.8, Color.WHITE, 4.2)
	k.text(s.translated_local(Vector3(2.2, 4.0, -0.46)), "DUEL", 0.8, Color("ffd35c"), 4.2)
	k.kind = CityMesh.PAINT
