class_name CityArena
extends RefCounted
## Tide Cup stadium: a round clad drum with stepped buttresses, a gate tower facing the street and
## a closed roof ring over the stands, with light masts on the buttresses. Angle 0 looks south, to the gate; it grows towards the east.

const WHITE := Color("eef2f6")
const PALE := Color("d3dbe6")
const STEEL := Color("b2ada6")
const DARK := Color("3b323e")
const PLASTER := Color("cfc8bd")
const TEAL := Color("2f8f98")
const CORAL := Color("f0805f")
const NAVY := Color("2f4a68")
const AMBER := Color("ffb83d")
const SIDES := 48


## `teal` and `coral` collect the light strips, drawn with glowing materials.
static func build(k: CityMesh, teal: CityMesh, coral: CityMesh) -> void:
	var t := Transform3D(Basis(), CityLayout.STADIUM)
	# Octagonal plinth matching the collision outline.
	var flat := t * Transform3D(Basis(Vector3.UP, PI / 8), Vector3.ZERO)
	var r := (CityLayout.STADIUM_R + 0.2) / cos(PI / 8)
	k.cylinder(flat, r, r, 0.45, 8, DARK, true, STEEL)
	k.cylinder(flat.translated(Vector3(0, 0.45, 0)), r - 0.35, r - 0.35, 0.1, 8, WHITE, true)
	_drum(k, teal, coral, t)
	_buttresses(k, teal, t)
	_roof(k, teal, t)
	_bowl(k, t)
	_gate(k, teal, coral, t)
	_flanks(k, teal, coral, t)
	_masts(k, teal, t)
	_crown(k, t)


static func _at(a: float, r: float, y: float) -> Vector3:
	return Vector3(sin(a) * r, y, cos(a) * r)


## Frame on the drum with -Z looking outwards.
static func _frame(t: Transform3D, a: float, r: float, y: float) -> Transform3D:
	return t * Transform3D(Basis(Vector3.UP, a + PI), _at(a, r, y))


## Ring of faces between two circles; `inward` turns them to the bowl.
static func _band(k: CityMesh, t: Transform3D, r0: float, y0: float, r1: float, y1: float, a: Color, b: Color, inward := false, n := SIDES) -> void:
	for i in n:
		# The gate tower stands in front of these faces.
		if not inward and n == SIDES and (i < 3 or i >= n - 3):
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


static func _drum(k: CityMesh, teal: CityMesh, coral: CityMesh, t: Transform3D) -> void:
	var stone := Color("8f8a88")
	_band(k, t, 20.5, 0.5, 20.3, 1.3, stone, CityMesh.shade(stone, 0.05))
	k.kind = CityMesh.GLASS
	_band(k, t, 20.0, 1.3, 20.0, 4.4, Color.WHITE, Color.WHITE)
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
		k.box(_frame(t, a, 20.2, 1.3), 0, 0, 0, 0.55, 3.1, 0.6, STEEL)
		k.strut(t * _at(a, 20.9, 5.1), t * _at(a, 21.75, 10.4), 0.22, 0.42, STEEL, _at(a, 1, 0))
		k.strut(t * _at(a, 20.9, 7.35), t * _at(a + TAU / SIDES, 21.0, 8.75), 0.14, 0.14, PALE)
		k.strut(t * _at(a, 22.85, 13.2), t * _at(a, 23.65, 16.0), 0.16, 0.3, STEEL, _at(a, 1, 0))
		if i % 2 == 0:
			k.strut(t * _at(a, 21.2, 10.4), t * _at(a, 22.6, 12.6), 0.3, 0.36, WHITE, _at(a, 1, 0))
			var vent := _frame(t, a + PI / SIDES, 20.95, 5.5)
			k.box(vent, 0, 0, -0.06, 1.7, 1.5, 0.24, STEEL)
			k.box(vent, 0, 0.15, -0.2, 1.4, 1.2, 0.1, NAVY)
			for n in 4:
				k.box(vent, 0, 0.24 + n * 0.29, -0.27, 1.4, 0.1, 0.1, PALE)


## Stepped piers that carry the cornice. They end flat, level with the parapet.
static func _buttresses(k: CityMesh, teal: CityMesh, t: Transform3D) -> void:
	for i in range(1, 7):
		var f := _frame(t, TAU * (i + 0.5) / 8, 20.4, 0.5)
		k.box(f, 0, 0, 0.1, 3.4, 1.0, 3.6, DARK)
		k.kind = CityMesh.CLAD
		k.box(f, 0, 1.0, 0.2, 2.9, 4.0, 3.2, PALE)
		k.box(f, 0, 5.0, -0.1, 2.4, 6.2, 3.4, WHITE)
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


## Closed ring over the stands: metal, a glazed course and an inner lip with floodlights.
static func _roof(k: CityMesh, teal: CityMesh, t: Transform3D) -> void:
	k.kind = CityMesh.CLAD
	_band(k, t, 23.7, 16.5, 20.6, 17.9, PALE, CityMesh.shade(PALE, 0.04))
	k.kind = CityMesh.GLASS
	_band(k, t, 20.6, 17.9, 17.0, 19.1, Color.WHITE, Color.WHITE)
	k.kind = CityMesh.PAINT
	_band(k, t, 17.0, 19.1, 14.0, 19.7, WHITE, WHITE)
	_band(k, t, 14.0, 18.2, 14.0, 19.7, STEEL, STEEL, true)
	_band(teal, t, 13.94, 18.7, 13.94, 19.1, Color.WHITE, Color.WHITE, true)
	_band(k, t, 21.4, 16.4, 14.0, 18.2, STEEL, CityMesh.shade(STEEL, -0.05), true)
	for i in 16:
		var a := TAU * (i + 0.5) / 16
		k.strut(t * _at(a, 23.4, 16.75), t * _at(a, 20.6, 18.05), 0.6, 0.34, STEEL)
		k.strut(t * _at(a, 20.6, 18.05), t * _at(a, 14.1, 19.95), 0.6, 0.34, STEEL)


## Stands and floor, visible from the cable car.
static func _bowl(k: CityMesh, t: Transform3D) -> void:
	_band(k, t, 20.4, 13.6, 21.4, 16.4, NAVY, CityMesh.shade(NAVY, 0.05), true)
	for s in 6:
		var ro := 20.4 - s * 1.8
		var y := 13.6 - s * 2.0
		var c: Color = [TEAL, WHITE, CORAL][s % 3]
		_band(k, t, ro, y, ro - 1.8, y, c, CityMesh.shade(c, -0.05), false, 24)
		_band(k, t, ro - 1.8, y - 2.0, ro - 1.8, y, STEEL, STEEL, true, 24)
	_band(k, t, 9.6, 1.6, 0.0, 1.6, Color("c9d2de"), Color("c9d2de"), false, 24)
	_band(k, t, 7.0, 1.66, 6.6, 1.66, NAVY, NAVY, false, 24)
	_band(k, t, 2.2, 1.66, 0.0, 1.66, CORAL, CORAL, false, 24)


## Tower over the doors: sign, duel screen and crown between two piers.
static func _gate(k: CityMesh, teal: CityMesh, coral: CityMesh, t: Transform3D) -> void:
	var g := t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, CityLayout.STADIUM_R + 0.4))
	k.kind = CityMesh.CLAD
	k.box(g, 0, 0, 2.6, 18.0, 20.4, 8.0, PLASTER)
	for x: float in [-9.6, 9.6]:
		k.box(g, x, 1.0, 1.6, 2.4, 9.0, 7.6, PALE)
		k.box(g, x, 10.5, 1.5, 2.4, 10.6, 7.8, WHITE)
	k.kind = CityMesh.PAINT
	k.box(g, 0, 0, 2.5, 18.1, 0.5, 8.1, DARK)
	k.box(g, 0, 20.4, 2.4, 18.8, 0.7, 8.8, DARK)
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
	k.kind = CityMesh.METAL
	k.box(g, 0, 5.35, -2.9, 16.4, 0.3, 2.9, WHITE)
	k.kind = CityMesh.NEON
	for n in 6:
		k.box(g, -6.5 + n * 2.6, 5.29, -3.0, 0.9, 0.06, 0.5, Color("ffe9b8"))
	k.kind = CityMesh.PAINT
	k.box(g, 0, 5.25, -4.36, 16.6, 0.5, 0.16, DARK)
	teal.box(g, 0, 5.42, -4.46, 16.2, 0.14, 0.06, Color.WHITE)
	for x: float in [-7.4, -2.4, 2.4, 7.4]:
		k.strut(g * Vector3(x, 7.2, -1.4), g * Vector3(x, 5.6, -4.1), 0.12, 0.12, DARK)
	k.box(g, 0, 7.3, -1.7, 16.2, 2.3, 0.6, NAVY)
	k.box(g, 0, 7.1, -1.8, 16.6, 0.2, 0.9, STEEL)
	k.text(g.translated_local(Vector3(0, 8.42, -2.04)), "COPA MAREA ALTA", 1.5, Color.WHITE, 14.4)
	_duel(k, teal, coral, g * Transform3D(Basis(), Vector3(0, 10.0, -1.7)))
	# Tide emblem in a cut plate over the screen.
	for n in 2:
		var w := 3.6 - n * 0.3
		var h := 1.35 - n * 0.16
		var z := -1.9 - n * 0.16
		_poly(k, g, [Vector2(w - 0.9, 19.6 - h), Vector2(0.9 - w, 19.6 - h), Vector2(-w, 19.6), Vector2(w, 19.6)], z, [DARK, NAVY][n])
		_poly(k, g, [Vector2(w, 19.6), Vector2(-w, 19.6), Vector2(0.9 - w, 19.6 + h), Vector2(w - 0.9, 19.6 + h)], z, [DARK, NAVY][n])
	_tide(k, g.translated_local(Vector3(0, 19.6, -2.12)), 1.0, AMBER)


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


static func _duel(k: CityMesh, teal: CityMesh, coral: CityMesh, s: Transform3D) -> void:
	_screen(k, s, 15.2, 7.3, Color("1b6f96"))
	k.kind = CityMesh.NEON
	# Slanted split: each corner of the duel owns a colour field, with speed bars behind the fighters.
	_poly(k, s, [Vector2(-0.9, 0.45), Vector2(-7.6, 0.45), Vector2(-7.6, 7.75), Vector2(0.9, 7.75)], -0.42, Color("8a4a1c"))
	for n in 4:
		var y := 1.3 + n * 1.4
		_poly(k, s, [Vector2(7.6, y), Vector2(1.5 + n * 0.2, y), Vector2(1.7 + n * 0.2, y + 0.45), Vector2(7.6, y + 0.45)], -0.44, Color("2583a8"))
		_poly(k, s, [Vector2(-0.6 + n * 0.2, y), Vector2(-7.6, y), Vector2(-7.6, y + 0.45), Vector2(-0.5 + n * 0.2, y + 0.45)], -0.44, Color("a35c22"))
	_poly(k, s, [Vector2(-0.75, 0.45), Vector2(-1.05, 0.45), Vector2(0.75, 7.75), Vector2(1.05, 7.75)], -0.5, Color("fff6dc"))
	_robot(k, s, 4.4, 1.0, Color("e8f4f6"), Color("38c6d0"), Color("0d3550"))
	_robot(k, s, -4.4, -1.0, Color("ffeadb"), Color("ff7d5e"), Color("4a1822"))
	for x: float in [-1.0, 1.0]:
		k.box(s, x * 4.4, 7.0, -0.5, 5.6, 0.5, 0.06, Color("12283a"))
		for n in 7:
			if n < (6 if x > 0 else 5):
				k.box(s, x * (6.8 - n * 0.78), 7.1, -0.56, 0.66, 0.3, 0.06, Color("7dfff0") if x > 0 else Color("ffd35c"))
	k.kind = CityMesh.PAINT
	for x: float in [-8.0, 8.0]:
		(teal if x > 0 else coral).box(s, x, 0.6, -0.4, 0.16, 7.0, 0.1, Color.WHITE)


## Sparring robot in flat plates, about 6 m tall, looking towards the middle (`way` 1 stands at +X).
static func _robot(k: CityMesh, s: Transform3D, x: float, way: float, light: Color, main: Color, deep: Color) -> void:
	var parts: Array[Array] = [
		# Back arm, legs, hips, chest, shoulders, front arm and fist, head, visor, crest.
		[[Vector2(2.3, 2.7), Vector2(1.6, 2.5), Vector2(1.3, 4.0), Vector2(2.0, 4.3)], deep],
		[[Vector2(2.6, 1.6), Vector2(1.6, 1.6), Vector2(1.5, 2.8), Vector2(2.5, 2.8)], main],
		[[Vector2(1.8, 0.7), Vector2(0.4, 0.7), Vector2(0.5, 1.7), Vector2(1.5, 1.7)], light],
		[[Vector2(1.4, 1.7), Vector2(0.6, 1.7), Vector2(0.3, 2.7), Vector2(1.1, 2.7)], deep],
		[[Vector2(-0.4, 0.7), Vector2(-1.9, 0.7), Vector2(-1.5, 1.7), Vector2(-0.5, 1.7)], light],
		[[Vector2(-0.6, 1.7), Vector2(-1.4, 1.7), Vector2(-0.8, 2.7), Vector2(0.0, 2.7)], deep],
		[[Vector2(0.9, 2.4), Vector2(-0.7, 2.4), Vector2(-0.9, 3.0), Vector2(1.1, 3.0)], light],
		[[Vector2(1.0, 2.9), Vector2(-0.8, 2.9), Vector2(-1.4, 4.6), Vector2(1.5, 4.6)], main],
		[[Vector2(0.5, 3.5), Vector2(-0.5, 3.5), Vector2(-0.7, 4.2), Vector2(0.6, 4.2)], deep],
		[[Vector2(2.2, 3.8), Vector2(1.2, 3.7), Vector2(1.1, 4.9), Vector2(1.9, 5.0)], light],
		[[Vector2(-1.0, 3.7), Vector2(-2.0, 3.8), Vector2(-1.8, 4.9), Vector2(-0.9, 4.9)], light],
		[[Vector2(-1.4, 3.5), Vector2(-2.6, 3.3), Vector2(-2.7, 4.0), Vector2(-1.5, 4.2)], deep],
		[[Vector2(-2.4, 3.0), Vector2(-3.5, 3.1), Vector2(-3.6, 4.3), Vector2(-2.5, 4.4)], main],
		[[Vector2(0.7, 4.7), Vector2(-0.7, 4.7), Vector2(-1.0, 5.4), Vector2(1.0, 5.6)], light],
		[[Vector2(1.0, 5.4), Vector2(-1.0, 5.3), Vector2(-0.6, 6.2), Vector2(0.7, 6.3)], main],
		[[Vector2(0.3, 5.1), Vector2(-0.95, 5.0), Vector2(-0.95, 5.5), Vector2(0.4, 5.6)], deep],
		[[Vector2(-0.2, 5.2), Vector2(-0.7, 5.17), Vector2(-0.7, 5.36), Vector2(-0.2, 5.4)], Color("fffbe0")],
	]
	for i in parts.size():
		_poly(k, s, parts[i][0], -0.52 - i * 0.008, parts[i][1], x, way)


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
			_tide_chart(k, side)
		else:
			_next_duel(k, side)
		# Cloth on the wall between the piers, and a mast on the open side of the pavement.
		for n in 3:
			var w := _frame(t, s * (1.36 + n * 0.145), 21.9, 5.0)
			var cloth: Color = [TEAL, Color("fdf3dc"), CORAL][n]
			k.box(w, 0, 0.2, 0, 2.0, 6.6, 0.08, cloth)
			k.box(w, 0, 6.8, 0.05, 2.3, 0.18, 0.2, DARK)
			k.box(w, 0, 0.7, -0.06, 2.0, 0.5, 0.06, WHITE if n != 1 else NAVY)
			_tide(k, w.translated_local(Vector3(0, 4.4, -0.08)), 0.42, WHITE if n != 1 else TEAL)
		var m := t * Transform3D(Basis(Vector3.UP, PI), Vector3(s * 19.2, 0, 22.8))
		k.cylinder(m, 0.34, 0.3, 0.5, 8, DARK)
		k.cylinder(m, 0.15, 0.11, 9.8, 8, PALE)
		k.box(m, 0, 9.4, -0.1, 2.3, 0.14, 0.14, DARK)
		k.box(m, 0, 3.4, -0.2, 2.1, 6.0, 0.06, TEAL)
		k.box(m, 0, 3.9, -0.25, 2.1, 0.5, 0.05, WHITE)
		_tide(k, m.translated_local(Vector3(0, 7.4, -0.27)), 0.44, WHITE)
		_tide(k, m * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 7.4, -0.13)), 0.44, WHITE)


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


## Light racks over the stepped piers: their backs carry the mark of the cup towards the street.
static func _masts(k: CityMesh, teal: CityMesh, t: Transform3D) -> void:
	for i in range(1, 7):
		var f := _frame(t, TAU * (i + 0.5) / 8, 20.4, 0.5)
		for s: float in [-1.0, 1.0]:
			k.strut(f * Vector3(s * 0.75, 16.7, -1.6), f * Vector3(s * 0.55, 25.2, 0.5), 0.34, 0.42, PALE, f.basis.z)
			k.strut(f * Vector3(s * 0.6, 24.4, 0.4), f * Vector3(s * 0.75, 17.4, 4.2), 0.14, 0.14, DARK)
		for n in 5:
			var u := (n + 0.5) / 5.0
			var a := Vector3(0.72 - u * 0.18, 16.9 + u * 7.4, -1.5 + u * 1.85)
			k.strut(f * a, f * Vector3(-a.x + 0.05, a.y + 1.1, a.z + 0.27), 0.12, 0.12, STEEL)
		var rack := f * Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0, 23.3, 0.2))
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
		flag(k, g.translated_local(Vector3([-7.0, -4.8, 4.8, 7.0][n], 21.1, 0.6)), 4.6, [TEAL, CORAL, AMBER, TEAL][n], n)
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


## East screen: today's tide in stepped bars, with the high mark in amber.
static func _tide_chart(k: CityMesh, s: Transform3D) -> void:
	k.kind = CityMesh.NEON
	for n in 13:
		var h := 1.2 + 1.35 * (0.5 + 0.5 * sin(n * 0.62 - 1.2))
		var top := h > 2.4
		k.box(s, 4.0 - n * 0.67, 0.9, -0.44, 0.5, h, 0.08, Color("ffb83d") if top else Color("33b7c4"))
		k.box(s, 4.0 - n * 0.67, 0.9 + h + 0.1, -0.44, 0.5, 0.1, 0.08, Color("d8fbff"))
	k.box(s, 0, 3.95, -0.44, 8.8, 0.06, 0.06, Color("6fd9e4"))
	k.text(s.translated_local(Vector3(0, 5.1, -0.46)), "MAREA ALTA 21:40", 0.95, Color.WHITE, 8.4)
	k.kind = CityMesh.PAINT


## West screen: who fights next.
static func _next_duel(k: CityMesh, s: Transform3D) -> void:
	k.kind = CityMesh.NEON
	_poly(k, s, [Vector2(-1.2, 0.45), Vector2(-4.7, 0.45), Vector2(-4.7, 6.05), Vector2(0.4, 6.05)], -0.42, Color("a8482f"))
	var bust := s * Transform3D(Basis.from_scale(Vector3(1.05, 1.05, 1.0)), Vector3(0, -2.2, 0.05))
	_robot_bust(k, bust, -2.4)
	for n in 3:
		k.box(s, 2.3, 1.2 + n * 0.62, -0.44, 3.6 - n * 0.7, 0.36, 0.08, [Color("ffb83d"), Color("ff8a5c"), Color("ffe3b8")][n])
	k.text(s.translated_local(Vector3(2.2, 4.9, -0.46)), "PRÓXIMO", 0.8, Color.WHITE, 4.2)
	k.text(s.translated_local(Vector3(2.2, 3.9, -0.46)), "DUELO", 0.8, Color("ffd35c"), 4.2)
	k.kind = CityMesh.PAINT


static func _robot_bust(k: CityMesh, s: Transform3D, x: float) -> void:
	var light := Color("ffe9c4")
	var main := Color("e8503c")
	var deep := Color("3c1620")
	var parts: Array[Array] = [
		[[Vector2(1.3, 2.6), Vector2(-1.3, 2.6), Vector2(-1.7, 4.2), Vector2(1.7, 4.2)], main],
		[[Vector2(2.1, 2.9), Vector2(1.3, 2.7), Vector2(1.2, 4.4), Vector2(2.0, 4.5)], light],
		[[Vector2(-1.3, 2.7), Vector2(-2.1, 2.9), Vector2(-2.0, 4.5), Vector2(-1.2, 4.4)], light],
		[[Vector2(0.5, 3.0), Vector2(-0.5, 3.0), Vector2(-0.7, 3.7), Vector2(0.7, 3.7)], deep],
		[[Vector2(0.9, 4.3), Vector2(-0.9, 4.3), Vector2(-1.3, 5.3), Vector2(1.3, 5.3)], light],
		[[Vector2(1.3, 5.2), Vector2(-1.3, 5.2), Vector2(-0.8, 6.5), Vector2(0.8, 6.5)], main],
		[[Vector2(1.0, 5.0), Vector2(-1.0, 5.0), Vector2(-1.1, 5.6), Vector2(1.1, 5.6)], deep],
		[[Vector2(0.75, 5.18), Vector2(0.25, 5.18), Vector2(0.25, 5.42), Vector2(0.75, 5.42)], Color("8dfff2")],
		[[Vector2(-0.25, 5.18), Vector2(-0.75, 5.18), Vector2(-0.75, 5.42), Vector2(-0.25, 5.42)], Color("8dfff2")],
	]
	for i in parts.size():
		_poly(k, s, parts[i][0], -0.5 - i * 0.01, parts[i][1], x)
