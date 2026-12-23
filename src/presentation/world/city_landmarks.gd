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


## Clock tower head; `dials` receives the faces, drawn with a glowing material.
static func lighthouse(k: CityMesh, dials: CityMesh) -> void:
	var t := Transform3D(Basis(), CityLayout.LIGHTHOUSE)
	k.cylinder(t, 11.0, 10.2, 1.0, 24, CityMesh.shade(STONE, -0.1), true, STONE)
	k.cylinder(t.translated(Vector3(0, 1, 0)), 9.2, 8.8, 0.6, 24, STONE)
	for i in 5:
		var y := 1.6 + i * 6.0
		var r0 := 7.0 - i * 0.62
		var c := CREAM if i % 2 == 0 else TEAL
		k.cylinder(t.translated(Vector3(0, y, 0)), r0, r0 - 0.62, 6.0, 20, CityMesh.shade(c, -0.12), false, c)
		k.cylinder(t.translated(Vector3(0, y + 5.8, 0)), r0 - 0.4, r0 - 0.4, 0.35, 20, BRASS)
		if i > 0:
			for q in 4:
				var a := PI / 4 + q * PI / 2 + i * 0.4
				var w := t * Transform3D(Basis(Vector3.UP, a), Vector3(-sin(a), 0, -cos(a)) * (r0 - 0.2) + Vector3(0, y + 2.0, 0))
				k.box(w, 0, 0, 0, 1.3, 2.3, 0.5, INK)
				k.glass(w * Vector3(0.45, 0.2, -0.27), w * Vector3(-0.45, 0.2, -0.27), w * Vector3(-0.45, 2.0, -0.27), w * Vector3(0.45, 2.0, -0.27))
	# Entrance porch facing the town (north).
	var door := t.translated(Vector3(0, 1.0, -6.9))
	k.box(door, 0, 0, 0, 4.4, 4.6, 2.2, CREAM)
	k.box(door, 0, 4.6, 0, 5.2, 0.4, 3.0, INDIGO)
	k.box(door, 0, 5.0, 0, 3.6, 0.4, 2.2, INDIGO)
	k.box(door, 0, 0.2, -1.1, 2.6, 3.4, 0.2, WOOD)
	k.box(door, 0, 0.2, -1.22, 0.1, 3.3, 0.1, INK)
	k.gear(door.translated(Vector3(0, 2.2, -1.35)), 0.85, 8, 0.12, BRASS, CREAM)
	for i in 4:
		k.box(t, 0, 0, -9.4 - i * 0.55, 5.0, 1.0 - i * 0.25, 0.6, CityMesh.shade(STONE, 0.1))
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
		k.gear(face.translated_local(Vector3(-2.6, -1.3, -5.0)), 1.7, 9, 0.5, BRASS, CREAM)
		k.gear(face.translated_local(Vector3(0.4, -1.9, -4.6)), 1.3, 8, 0.5, CityMesh.shade(BRASS, -0.25), CREAM)
		k.gear(face.translated_local(Vector3(3.1, -1.2, -5.0)), 1.5, 9, 0.5, Color("c9774a"), CREAM)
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


## Robot-duel arena: hexagonal clad bowl under an open roof ring on straight V trusses.
## `teal` and `coral` collect the light strips, drawn with glowing materials.
static func stadium(k: CityMesh, teal: CityMesh, coral: CityMesh) -> void:
	var t := Transform3D(Basis(), CityLayout.STADIUM)
	var white := Color("eef2f6")
	var steel := Color("b2ada6")
	var dark := Color("3b323e")
	# Octagonal plinth matching the collision outline.
	var flat := t * Transform3D(Basis(Vector3.UP, PI / 8), Vector3.ZERO)
	var r := (CityLayout.STADIUM_R + 0.2) / cos(PI / 8)
	k.cylinder(flat, r, r, 0.45, 8, dark, true, steel)
	k.cylinder(flat.translated(Vector3(0, 0.45, 0)), r - 0.35, r - 0.35, 0.1, 8, white, true)
	# Shell courses: bottom radius and height, top radius and height.
	_hex_band(k, t, 19.0, 0.5, 19.8, 3.4, 6, dark, CityMesh.shade(dark, 0.08))
	_hex_band(teal, t, 20.1, 3.4, 20.1, 3.8, 1, Color.WHITE, Color.WHITE)
	_hex_band(k, t, 20.3, 3.8, 22.4, 8.0, 6, white, Color("d3dbe6"))
	_hex_band(coral, t, 22.1, 8.0, 22.1, 8.45, 1, Color.WHITE, Color.WHITE)
	_hex_band(k, t, 22.5, 8.45, 23.0, 10.6, 9, steel, CityMesh.shade(steel, 0.14))
	_hex_band(k, t, 19.8, 3.4, 20.3, 3.8, 1, dark, dark)
	_hex_band(k, t, 22.4, 8.0, 22.5, 8.45, 1, dark, dark, -0.5)
	_hex_lid(k, t, 21.0, 23.0, 10.6, white)
	for i in 6:
		for n in 6:
			# Offset armour plates and slot windows break up each face.
			var f := _hex_frame(t, i, (n + 0.5) / 6.0, 19.45, 1.2)
			if i != 1 and not (i in [0, 2] and n in [2, 3]):
				k.box(f, 0, 0, -0.1, 2.3, 1.3, 0.3, steel)
				k.glass(f * Vector3(1.0, 0.15, -0.27), f * Vector3(-1.0, 0.15, -0.27), f * Vector3(-1.0, 1.15, -0.27), f * Vector3(1.0, 1.15, -0.27))
			if n % 2 == 0:
				var p := _hex_frame(t, i, (n + 0.5) / 6.0, 21.45, 5.9) * Transform3D(Basis(Vector3.RIGHT, -0.46), Vector3.ZERO)
				k.beam(p, Vector3(2.7, 3.0, 0.5), steel)
				k.beam(p.translated_local(Vector3(0, 0, -0.3)), Vector3(2.1, 2.3, 0.16), white)
				k.beam(p.translated_local(Vector3(0, -0.7, -0.42)), Vector3(1.5, 0.16, 0.1), dark)
		var edge := _hex(i, 0.0, 1.0, 0.0)
		k.strut(t * (edge * 19.2 + Vector3(0, 0.5, 0)), t * (edge * 20.6 + Vector3(0, 3.8, 0)), 1.0, 1.0, steel)
		k.strut(t * (edge * 20.6 + Vector3(0, 3.8, 0)), t * (edge * 23.0 + Vector3(0, 10.6, 0)), 1.1, 1.1, dark)
	# Stands and floor, visible from the cable car.
	for s in 6:
		var ro := 21.0 - s * 1.9
		var y := 10.4 - s * 1.45
		_hex_lid(k, t, ro - 1.9, ro, y, [TEAL, white, Color("f0805f")][s % 3])
		_hex_band(k, t, ro - 1.9, y - 1.45, ro - 1.9, y, 1, steel, steel, 0.0, true)
	_hex_lid(k, t, 0.0, 9.6, 1.7, Color("c9d2de"))
	_hex_lid(k, t, 6.6, 7.0, 1.76, INDIGO)
	_hex_lid(k, t, 0.0, 2.2, 1.76, Color("f0805f"))
	_arena_roof(k, teal, coral, t, white, steel, dark)
	_arena_gate(k, teal, coral, t, white, steel, dark)


static func _arena_roof(k: CityMesh, teal: CityMesh, coral: CityMesh, t: Transform3D, white: Color, steel: Color, dark: Color) -> void:
	var y := 29.0
	_hex_lid(k, t, 15.0, 24.0, y + 2.2, white)
	_hex_lid(k, t, 15.0, 24.0, y, steel, true)
	_hex_band(k, t, 24.0, y, 24.0, y + 2.2, 8, white, Color("d3dbe6"))
	_hex_band(teal, t, 24.12, y + 0.5, 24.12, y + 1.6, 1, Color.WHITE, Color.WHITE)
	_hex_band(k, t, 15.0, y, 15.0, y + 2.2, 4, steel, dark, 0.0, true)
	_hex_band(coral, t, 14.9, y + 0.7, 14.9, y + 1.3, 1, Color.WHITE, Color.WHITE, 0.0, true)
	for i in 6:
		for n in 3:
			var p := _hex_frame(t, i, (n + 0.5) / 3.0, 16.9, y + 2.3)
			CityTech.solar(k, p, 5.0, 3.0)
		# Ribs and lamps give the underside some depth.
		for n in 5:
			var u := (n + 0.5) / 5.0
			k.strut(t * _hex(i, u, 15.2, y - 0.2), t * _hex(i, u, 23.8, y - 0.2), 0.4, 0.5, dark)
			teal.box(_hex_frame(t, i, u, 21.5, y - 0.55), 1.6, 0.3, 0, 1.8, 0.12, 0.35, Color.WHITE)
		# Straight lattice pairs lean inwards from the bowl rim to the ring.
		var foot := t * _hex(i, 0.0, 22.0, 10.6)
		for u: float in [0.3, -0.3]:
			var head := t * (_hex(i, u, 19.5, y) if u > 0 else _hex((i + 5) % 6, 1.0 + u, 19.5, y))
			var side := (head - foot).normalized().cross(foot - t.origin).normalized() * 0.55
			k.strut(foot - side, head - side, 0.34, 0.34, white)
			k.strut(foot + side, head + side, 0.34, 0.34, white)
			for n in 6:
				var s := 1.0 if n % 2 else -1.0
				k.strut(foot.lerp(head, n / 6.0) + side * s, foot.lerp(head, (n + 1) / 6.0) - side * s, 0.18, 0.18, dark)
		k.beam(Transform3D(Basis(), foot + Vector3(0, 0.2, 0)), Vector3(1.8, 1.0, 1.8), dark)
		# Light rig over the middle of each side.
		var rig := _hex_frame(t, i, 0.5, 18.4, y + 2.2)
		for x: float in [-2.6, 2.6]:
			k.box(rig, x, 0, 0, 0.3, 3.6, 0.3, dark)
		k.box(rig, 0, 2.2, 0, 7.4, 2.4, 0.4, dark)
		for n in 10:
			var x := -2.9 + (n % 5) * 1.45
			for z: float in [-0.25, 0.25]:
				k.box(rig, x, 2.4 + int(n / 5.0) * 1.05, z, 1.1, 0.8, 0.14, Color("fbffff"))


static func _arena_gate(k: CityMesh, teal: CityMesh, coral: CityMesh, t: Transform3D, white: Color, steel: Color, dark: Color) -> void:
	var gate := t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, CityLayout.STADIUM_R + 0.4))
	var plaster := Color("cfc8bd")
	k.box(gate, 0, 0, 1.6, 15.0, 7.0, 6.0, plaster)
	k.box(gate, 0, 0, 1.5, 15.1, 0.5, 6.1, dark)
	for x: float in [-2.2, 2.2, -6.5, 6.5]:
		k.box(gate, x, 0.5, -1.5, 0.5, 4.5, 0.3, steel)
		coral.box(gate, x, 2.4, -1.68, 0.16, 1.7, 0.06, Color.WHITE)
	# Clerestory of slot windows under a deep canopy with a lit edge.
	for n in 8:
		var x := -5.6 + n * 1.6
		k.box(gate, x, 5.85, -1.44, 1.3, 0.85, 0.1, dark)
		k.glass(gate * Vector3(x + 0.55, 5.95, -1.52), gate * Vector3(x - 0.55, 5.95, -1.52), gate * Vector3(x - 0.55, 6.6, -1.52), gate * Vector3(x + 0.55, 6.6, -1.52))
	k.box(gate, 0, 5.35, -2.9, 13.6, 0.24, 2.8, steel)
	k.box(gate, 0, 5.25, -4.28, 13.8, 0.42, 0.16, dark)
	teal.box(gate, 0, 5.4, -4.38, 13.4, 0.12, 0.06, Color.WHITE)
	for x: float in [-6.2, -2.1, 2.1, 6.2]:
		k.strut(gate * Vector3(x, 7.1, -1.5), gate * Vector3(x, 5.6, -4.1), 0.1, 0.1, dark)
	k.box(gate, 0, 7.0, 1.4, 16.2, 0.5, 7.0, dark)
	for x: float in [-7.4, 7.4]:
		k.box(gate, x, 0, -1.2, 1.2, 9.4, 1.4, steel)
		teal.box(gate, x, 0.6, -1.95, 0.3, 8.2, 0.1, Color.WHITE)
	for x: float in [-4.4, 0.0, 4.4]:
		k.box(gate, x, 0.05, -1.45, 3.7, 4.8, 0.3, dark)
		k.glass(gate * Vector3(x + 1.5, 0.2, -1.63), gate * Vector3(x - 1.5, 0.2, -1.63), gate * Vector3(x - 1.5, 4.5, -1.63), gate * Vector3(x + 1.5, 4.5, -1.63))
		k.box(gate, x, 0.2, -1.7, 0.16, 4.3, 0.1, white)
	k.box(gate, 0, 7.3, -1.7, 13.4, 1.9, 0.5, INDIGO)
	k.text(gate.translated_local(Vector3(0, 8.25, -2.0)), "COPA MAREA ALTA", 1.2, white, 11.4)
	# Duel screen: two robots face to face with their armour gauges.
	var screen := gate * Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, 10.4, -0.4))
	k.box(screen, 0, 0, 0, 18.0, 8.4, 0.9, dark)
	k.box(screen, 0, 0.35, -0.42, 17.2, 7.7, 0.12, Color("2f2730"))
	for x: float in [-7.0, 7.0]:
		k.strut(screen * Vector3(x, 0.4, 0.6), gate * Vector3(x, 7.4, 3.2), 0.4, 0.4, steel)
		k.strut(screen * Vector3(x, 7.6, 0.6), gate * Vector3(x, 10.6, 3.6), 0.3, 0.3, steel)
	for n in 3:
		var size := 2.7 - n * 0.9
		var c := Vector3(0, 4.3, -0.53 - n * 0.03)
		var ink: CityMesh = [teal, k, coral][n]
		ink.quad(screen * (c + Vector3(0, -size, 0)), screen * (c + Vector3(-size, 0, 0)), screen * (c + Vector3(0, size, 0)), screen * (c + Vector3(size, 0, 0)), Color("2f2730") if n == 1 else Color.WHITE)
	_fighter(teal, k, screen, 5.4, 1.0)
	_fighter(coral, k, screen, -5.4, -1.0)
	# Service gates for robots on the two front corners.
	for i: int in [0, 2]:
		var f := _hex_frame(t, i, 0.5, 19.5, 0.5)
		k.box(f, 0, 0, -0.2, 7.0, 5.2, 1.6, steel)
		k.box(f, 0, 0, -1.02, 5.6, 4.4, 0.1, dark)
		for n in 7:
			k.box(f, 0, 0.12 + n * 0.6, -1.1, 5.3, 0.5, 0.12, CityMesh.shade(white, -0.16 if n % 2 else -0.05))
		for n in 8:
			k.box(f, -2.62 + n * 0.75, 4.5, -1.06, 0.38, 0.4, 0.08, Color("f2b33d"))
		(teal if i == 0 else coral).box(f, 0, 4.98, -1.05, 6.4, 0.14, 0.12, Color.WHITE)
	# Banners hang flat on straight masts beside the entrance.
	for x: float in [-10.6, 10.6]:
		k.cylinder(gate.translated_local(Vector3(x, 0, 0.6)), 0.16, 0.12, 9.6, 6, dark)
		k.box(gate, x, 9.2, 0.35, 1.9, 0.14, 0.14, dark)
		k.box(gate, x, 3.4, 0.3, 1.7, 5.8, 0.06, TEAL if x > 0 else Color("f0805f"))
		k.box(gate, x, 4.2, 0.25, 1.7, 0.5, 0.05, white)
		k.box(gate, x, 5.1, 0.25, 1.7, 0.2, 0.05, white)


## Flat bust of a robot on the duel screen. `way` mirrors it so both look at the centre.
static func _fighter(ink: CityMesh, k: CityMesh, screen: Transform3D, x: float, way: float) -> void:
	var dark := Color("2f2730")
	ink.box(screen, x, 1.0, -0.52, 2.3, 1.7, 0.08, Color.WHITE)
	for side: float in [-1.0, 1.0]:
		ink.box(screen, x + side * 1.75, 1.5, -0.52, 0.95, 1.5, 0.08, Color.WHITE)
		ink.box(screen, x + side * 1.75, 1.0, -0.52, 0.6, 0.4, 0.08, Color.WHITE)
	ink.box(screen, x, 3.0, -0.52, 1.7, 1.75, 0.08, Color.WHITE)
	ink.box(screen, x - way * 0.95, 3.7, -0.52, 0.22, 1.7, 0.08, Color.WHITE)
	k.box(screen, x - way * 0.2, 3.7, -0.58, 1.3, 0.42, 0.06, dark)
	k.box(screen, x, 1.7, -0.58, 0.6, 0.6, 0.06, dark)
	for n in 6:
		ink.box(screen, x + way * (1.9 - n * 0.75), 6.5, -0.52, 0.6, 0.5, 0.08, Color.WHITE)


## Point on side `i` of a hexagon with flat faces north and south.
static func _hex(i: int, u: float, r: float, y: float) -> Vector3:
	var a := TAU * i / 6.0
	var b := TAU * (i + 1) / 6.0
	return Vector3(cos(a), 0, sin(a)).lerp(Vector3(cos(b), 0, sin(b)), u) * r + Vector3(0, y, 0)


## Frame on a hexagon side with -Z looking outwards.
static func _hex_frame(t: Transform3D, i: int, u: float, r: float, y: float) -> Transform3D:
	var m := _hex(i, 0.5, 1.0, 0.0)
	return t * Transform3D(Basis(Vector3.UP, atan2(-m.x, -m.z)), _hex(i, u, r, y))


static func _hex_band(k: CityMesh, t: Transform3D, r0: float, y0: float, r1: float, y1: float, panels: int, a: Color, b: Color, inset := 0.0, inward := false) -> void:
	for i in 6:
		for n in panels:
			var u := float(n) / panels
			var v := float(n + 1) / panels
			var p := t * _hex(i, u, r0 + inset, y0)
			var q := t * _hex(i, v, r0 + inset, y0)
			var pp := t * _hex(i, u, r1 + inset, y1)
			var qq := t * _hex(i, v, r1 + inset, y1)
			var c := a if (n + i) % 2 == 0 else b
			if inward:
				k.quad(p, q, qq, pp, c)
			else:
				k.quad(q, p, pp, qq, c)


static func _hex_lid(k: CityMesh, t: Transform3D, r0: float, r1: float, y: float, c: Color, down := false) -> void:
	for i in 6:
		var p := t * _hex(i, 0, r1, y)
		var q := t * _hex(i, 1, r1, y)
		var pp := t * _hex(i, 0, r0, y)
		var qq := t * _hex(i, 1, r0, y)
		if down:
			k.quad(p, q, qq, pp, c)
		else:
			k.quad(q, p, pp, qq, c)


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
	for i in 3:
		var z := -74.6 - i * 9.4
		_gate(k, Vector3(CityLayout.STAIR_X, maxf(0.0, (z - CityLayout.STAIR_Z0) / (CityLayout.STAIR_Z1 - CityLayout.STAIR_Z0) * y), z), 4.1, 5.6)
	_gate(k, Vector3(CityLayout.STAIR_X, y, -101.5), 4.6, 6.6)
	# Paved court.
	for ix in 24:
		for iz in 13:
			var c := CityMesh.shade(Color("bfb9ab"), -0.1 if (ix + iz) % 2 else 0.05)
			var x := -4.0 + ix * 2.0
			var z := -126.0 + iz * 2.0
			if absf(x + 1 - 20) > 13:
				continue
			k.box(Transform3D.IDENTITY, x + 1, y - 0.3, z + 1, 1.97, 0.31, 1.97, c)
	# Hall: stilted timber platform, deep curved roof, rope and bell.
	var t := Transform3D(Basis(Vector3.UP, PI), Vector3(20, y, -113.5))
	k.box(t, 0, 0, 4, 13, 0.9, 10, Color("bab6b2"))
	for i in 3:
		k.box(t, 0, 0, -1.2 - i * 0.45, 5.0, 0.9 - (i + 1) * 0.22, 0.5, STONE)
	k.walls(t, 0, 0.9, 4.6, 9.6, 4.2, 6.6, Color("d9c4a2"), CREAM)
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
	k.box(t, 0, 0.9, -1.3, 1.8, 0.8, 0.7, WOOD)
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
	if not steel:
		deck = [Color("bdb7a9"), Color("b1ab9e")]
	var rail := Color("f0743f") if steel else Color("d2d0ce")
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
			for s in 4:
				var z0 := lerpf(-b.width / 2, b.width / 2, s / 4.0)
				var z1 := lerpf(-b.width / 2, b.width / 2, (s + 1) / 4.0)
				k.quad(p + Vector3(0, 0, z1), q + Vector3(0, 0, z1), q + Vector3(0, 0, z0), p + Vector3(0, 0, z0), deck[(i + s) % 2])
		for s: float in [-1.0, 1.0]:
			var e := z * s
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
			k.box(post, 0, -0.1, 0, 0.42, 1.35, 0.42, rail)
			k.ball(post.translated(Vector3(0, 1.45, 0)), Vector3(0.24, 0.3, 0.24), 16, 10, BRASS)


## Ribs and striped canvas over the shopping street, open strips let light in.
## `posts` are the shop edges on each side, so no column ever stands before a sign.
static func arcade(k: CityMesh, area: Rect2, posts: Array[PackedFloat32Array]) -> void:
	var z0 := area.position.y
	var z1 := area.end.y
	var mid := (z0 + z1) / 2
	var bays := int(area.size.x / 3.5)
	var step := area.size.x / bays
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
			# Ribs spring from wall brackets above the sign band.
			var z := mid + side * (mid - z0 - 0.3)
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
		for x in posts[side]:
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
		k.text(t.translated_local(Vector3(0, 6.35, -0.2)), "PASEO DE LA MAREA", 0.5, INDIGO, 5.6)
		k.gear(t.translated_local(Vector3(0, 7.9, -0.05)), 0.95, 9, 0.2, BRASS, CREAM)


static func crane(k: CityMesh, at: Vector3, yaw: float, tint: Color) -> void:
	var t := Transform3D(Basis(Vector3.UP, yaw), at)
	for x: float in [-2.2, 2.2]:
		for z: float in [-2.2, 2.2]:
			k.strut(t * Vector3(x, 0.3, z), t * Vector3(x * 0.6, 8, z * 0.6), 0.4, 0.4, tint)
			k.box(t, x, 0, z, 0.9, 0.5, 0.9, INK)
		k.strut(t * Vector3(x, 0.6, -2.1), t * Vector3(x * 0.65, 7.4, 1.4), 0.18, 0.18, tint)
	k.box(t, 0, 7.9, 0, 3.6, 0.4, 3.6, INK)
	k.box(t, 0, 8.3, 0.8, 2.6, 2.4, 3.0, CREAM)
	k.box(t, 0, 9.1, -0.75, 2.0, 1.1, 0.1, Color("5fa9c9"))
	k.box(t, 0, 10.7, 0.8, 3.0, 0.25, 3.4, tint)
	var foot := Vector3(0, 9.6, -0.6)
	var tip := Vector3(0, 18.5, -11.5)
	for x: float in [-0.6, 0.6]:
		k.strut(t * (foot + Vector3(x, 0, 0)), t * (tip + Vector3(x * 0.4, 0, 0)), 0.22, 0.22, tint)
		k.strut(t * (foot + Vector3(x, 1.4, 0.4)), t * (tip + Vector3(x * 0.4, 0.3, 0)), 0.2, 0.2, tint)
	for i in 10:
		var u := i / 10.0
		var v := (i + 1) / 10.0
		var s := 1.0 if i % 2 else -1.0
		k.strut(t * (foot.lerp(tip, u) + Vector3(0.6 * s * (1 - u * 0.6), 0, 0)), t * (foot.lerp(tip, v) + Vector3(-0.6 * s * (1 - v * 0.6), 1.2 * (1 - v), 0)), 0.12, 0.12, CityMesh.shade(tint, 0.2))
	k.strut(t * tip, t * Vector3(0, 11.2, 2.2), 0.08, 0.08, INK)
	k.strut(t * tip, t * Vector3(0, 6.0, -11.5), 0.07, 0.07, INK)
	k.box(t, 0, 5.2, -11.5, 0.7, 0.8, 0.4, Color("f2b33d"))


static func cable_line(k: CityMesh) -> void:
	var stops := CityLayout.CABLE
	for i in range(1, stops.size() - 1):
		var c := stops[i]
		var along := (stops[i + 1] - stops[i - 1])
		var t := Transform3D(Basis(Vector3.UP, atan2(-along.x, -along.z)), Vector3(c.x, 0, c.z))
		k.box(t, 0, 0, 0, 1.6, 1.0, 1.6, STONE)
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
	_station(k)
	# Upper halt on the hill, seen from afar.
	var top := stops[-1]
	var u := Transform3D(Basis(Vector3.UP, atan2(top.x - stops[-2].x, top.z - stops[-2].z)), Vector3(top.x, 10, top.z))
	k.box(u, 0, 0, 0, 9, 13.5, 6, CREAM)
	k.box(u, 0, 13.3, -1.6, 10, 0.5, 9, TEAL)
	k.box(u, 0, 19.0, -1.0, 11, 0.5, 10, VERMILION)
	for x: float in [-4.5, 4.5]:
		k.box(u, x, 13.5, 2.0, 0.5, 5.6, 0.5, INDIGO)
		k.box(u, x, 13.5, -5.0, 0.5, 5.6, 0.5, INDIGO)


## Position along span `s`, `side` metres off the axis, with natural sag.
static func cable_at(s: int, u: float, side: float) -> Vector3:
	var a := CityLayout.CABLE[s]
	var b := CityLayout.CABLE[s + 1]
	var flat := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var p := a.lerp(b, u) + flat.cross(Vector3.UP) * side
	p.y -= sin(u * PI) * a.distance_to(b) * 0.035
	return p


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
	k.text(t.translated_local(Vector3(0, 4.7, -6.0)), "TELEFÉRICO", 0.75, CREAM, 10.0)
	# Open boarding deck with a swooping double roof.
	for x: float in [-7.2, 7.2]:
		for z: float in [-5.2, 5.2]:
			k.box(t, x, 5.8, z, 0.4, 7.0, 0.4, INDIGO)
	for i in 7:
		k.box(t, -7.2 + i * 2.4, 5.8, 5.2, 0.1, 1.0, 0.1, INDIGO)
	k.box(t, 0, 6.8, 5.2, 14.4, 0.14, 0.14, BRASS)
	for s: float in [-1.0, 1.0]:
		for i in 5:
			var a := 0.1 + i * 0.1
			k.beam(t * Transform3D(Basis(Vector3.BACK, s * a), Vector3(s * (0.95 + i * 1.85), 12.7 + i * i * 0.13, 0)), Vector3(2.0, 0.22, 13.0), CityMesh.shade(Color("f58f6c"), 0.08 if i % 2 else -0.04))
	k.cylinder(t * Transform3D(Basis(Vector3.RIGHT, 0), Vector3(0, 9.4, 0)), 2.6, 2.6, 0.35, 18, BRASS)
	k.cylinder(t.translated(Vector3(0, 5.8, 0)), 0.5, 0.4, 3.6, 10, INK)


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
static func duel_ring(k: CityMesh, veil: CityMesh) -> void:
	var t := Transform3D(Basis(), Vector3(CityLayout.RING.x, 0.075, CityLayout.RING.y))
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
