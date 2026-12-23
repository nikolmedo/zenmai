class_name CityLandmarks
extends RefCounted
## One-off structures: lighthouse clock, fan stadium, shrine, cable car, arcade, bridges, cranes.

const INK := Color("1f2440")
const CREAM := Color("fdf3dc")
const BRASS := Color("d9a854")
const STONE := Color("b4b3c6")
const WOOD := Color("7a4f38")
const VERMILION := Color("e2543b")
const INDIGO := Color("34508c")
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
				k.quad2(w * Vector3(0.45, 0.2, -0.27), w * Vector3(-0.45, 0.2, -0.27), w * Vector3(-0.45, 2.0, -0.27), w * Vector3(0.45, 2.0, -0.27), CityBuildings.GLASS_LOW, CityBuildings.GLASS_HIGH)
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


## Bowl with a pleated half-open fan rising behind it, readable as a seashell.
static func stadium(k: CityMesh) -> void:
	var t := Transform3D(Basis(), CityLayout.STADIUM)
	var r := CityLayout.STADIUM_R
	var n := 32
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var pa := Vector3(cos(a), 0, sin(a))
		var pb := Vector3(cos(b), 0, sin(b))
		var up := Vector3(0, 7.0, 0)
		var wall := Color("f8e6c6") if i % 2 else Color("f2d5b0")
		k.quad2(t * (pb * r), t * (pa * r), t * (pa * (r + 1.2) + up), t * (pb * (r + 1.2) + up), CityMesh.shade(wall, -0.2), wall)
		# Arched openings with coloured glass, one per pleat.
		var m := (pa + pb).normalized()
		var f := t * Transform3D(Basis(Vector3.UP, atan2(-m.x, -m.z)), m * (r + 0.02))
		if absf(m.x) > 0.2 or m.z < 0:
			k.box(f, 0, 1.0, -0.2, 2.6, 3.9, 0.5, CREAM)
			k.quad2(f * Vector3(1.05, 1.3, -0.5), f * Vector3(-1.05, 1.3, -0.5), f * Vector3(-1.05, 4.5, -0.5), f * Vector3(1.05, 4.5, -0.5), Color("2f6f92"), Color("8fdbe0"))
			k.box(f, 0, 2.9, -0.52, 2.2, 0.14, 0.12, CREAM)
			k.box(f, 0, 1.3, -0.52, 0.14, 3.2, 0.12, CREAM)
			k.beam(f * Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 5.35, -1.0)), Vector3(2.7, 0.1, 1.4), Color("f58f6c") if i % 2 else TEAL)
		for s in 2:
			k.quad(t * (pb * (r + 1.2) + up + Vector3(0, s * 0.45, 0)), t * (pa * (r + 1.2) + up + Vector3(0, s * 0.45, 0)),
				t * (pa * (r + 1.4) + up + Vector3(0, s * 0.45 + 0.45, 0)), t * (pb * (r + 1.4) + up + Vector3(0, s * 0.45 + 0.45, 0)), INDIGO if s == 0 else BRASS)
		# Seating steps down into the bowl.
		for s in 6:
			var ra := r + 1.4 - s * 2.0
			var y := 7.9 - s * 1.15
			var seat := [Color("f58f6c"), CREAM, TEAL][(i / 4 + s) % 3] as Color
			k.quad(t * (pb * (ra - 2.0) + Vector3(0, y, 0)), t * (pb * ra + Vector3(0, y, 0)), t * (pa * ra + Vector3(0, y, 0)), t * (pa * (ra - 2.0) + Vector3(0, y, 0)), seat)
			k.quad(t * (pa * (ra - 2.0) + Vector3(0, y - 1.15, 0)), t * (pb * (ra - 2.0) + Vector3(0, y - 1.15, 0)), t * (pb * (ra - 2.0) + Vector3(0, y, 0)), t * (pa * (ra - 2.0) + Vector3(0, y, 0)), CityMesh.shade(seat, -0.25))
		k.tri(t * Vector3(0, 1.0, 0), t * (pb * 11.5 + Vector3(0, 1, 0)), t * (pa * 11.5 + Vector3(0, 1, 0)), Color("e8c79a") if i % 2 else Color("e0b98a"))
	# The fan: pleats radiate from a pivot low on the north side, leaning over the bowl.
	var fan := t * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 5.5, -17.5))
	var pleats := 30
	var from := deg_to_rad(4.0)
	var to := deg_to_rad(176.0)
	var bands: Array[Array] = [[5.0, 15.0, CREAM], [15.0, 21.0, Color("ffd9a8")], [21.0, 27.0, Color("f58f6c")], [27.0, 29.0, CREAM], [29.0, 33.0, TEAL]]
	for i in pleats:
		var a := lerpf(from, to, float(i) / pleats)
		var b := lerpf(from, to, float(i + 1) / pleats)
		var za := 0.0 if i % 2 == 0 else 1.0
		var zb := 1.0 - za
		var bulge := func(rr: float) -> float: return pow(rr / 33.0, 2.0) * 5.0
		for band in bands:
			var r0: float = band[0]
			var r1: float = band[1]
			var c := CityMesh.shade(band[2], 0.0 if i % 2 else -0.1)
			var p0 := fan * Vector3(cos(a) * r0, sin(a) * r0, bulge.call(r0) + za * r0 * 0.06)
			var p1 := fan * Vector3(cos(b) * r0, sin(b) * r0, bulge.call(r0) + zb * r0 * 0.06)
			var p2 := fan * Vector3(cos(b) * r1, sin(b) * r1, bulge.call(r1) + zb * r1 * 0.06)
			var p3 := fan * Vector3(cos(a) * r1, sin(a) * r1, bulge.call(r1) + za * r1 * 0.06)
			k.quad(p0, p3, p2, p1, c)
			k.quad(p0, p1, p2, p3, CityMesh.shade(c, -0.12))
			if r1 > 32.0:
				var mid := (a + b) / 2
				var tip := fan * Vector3(cos(mid) * 34.6, sin(mid) * 34.6, bulge.call(34.0) + 1.0)
				k.tri(p2, p3, tip, CREAM)
				k.tri(p3, p2, tip, CREAM)
		if i % 2 == 0:
			var last := fan * Vector3(cos(a) * 3.0, sin(a) * 3.0, 0)
			for s in range(1, 7):
				var rr := 3.0 + s * 5.0
				var p := fan * Vector3(cos(a) * rr, sin(a) * rr, bulge.call(rr) - 0.12)
				k.strut(last, p, 0.4, 0.4, WOOD, fan.basis.z)
				last = p
	k.gear(fan.translated_local(Vector3(0, 0, 0.9)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), 5.6, 12, 1.4, BRASS, CREAM)
	# South gate, facing the main avenue.
	var gate := t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, r + 0.4))
	k.box(gate, 0, 0, 0, 12.0, 8.6, 3.0, CREAM)
	k.box(gate, 0, 8.6, 0, 13.4, 0.6, 4.0, INDIGO)
	k.box(gate, 0, 9.2, 0, 10.0, 0.5, 3.0, BRASS)
	for x: float in [-3.4, 0.0, 3.4]:
		k.box(gate, x, 0.05, -1.5, 2.8, 4.6, 0.3, INDIGO)
		k.quad2(gate * Vector3(x + 1.1, 0.2, -1.68), gate * Vector3(x - 1.1, 0.2, -1.68), gate * Vector3(x - 1.1, 4.3, -1.68), gate * Vector3(x + 1.1, 4.3, -1.68), Color("2f6f92"), Color("8fdbe0"))
		k.box(gate, x, 0.2, -1.74, 0.14, 4.1, 0.1, CREAM)
	k.box(gate, 0, 5.6, -1.7, 11.0, 2.0, 0.3, VERMILION)
	k.text(gate.translated_local(Vector3(0, 6.6, -1.9)), "COPA MAREA ALTA", 0.95, CREAM, 10.0)
	for s: float in [-1.0, 1.0]:
		k.cylinder(gate.translated_local(Vector3(s * 7.0, 0, -1.6)), 0.14, 0.1, 11.0, 6, INK)
		k.box(gate, s * 7.0 - s * 0.75, 6.4, -1.6, 1.3, 4.2, 0.06, TEAL if s > 0 else Color("f2b33d"))
		k.box(gate, s * 7.0 - s * 0.75, 7.6, -1.65, 0.7, 0.7, 0.06, CREAM)


static func shrine(k: CityMesh) -> void:
	var y := CityLayout.PLATEAU_Y
	# Steps and side walls.
	var n := 60
	for i in n:
		var u := (i + 0.5) / n
		var z := lerpf(CityLayout.STAIR_Z0, CityLayout.STAIR_Z1, u)
		var h := y * float(i + 1) / n
		k.box(Transform3D.IDENTITY, CityLayout.STAIR_X, h - 0.35, z, 6.0, 0.35, 0.44, Color("c6c5d4") if i % 2 else Color("b6b5c8"))
	for s: float in [-1.0, 1.0]:
		var x := CityLayout.STAIR_X + s * 3.4
		k.strut(Vector3(x, 0.2, CityLayout.STAIR_Z0), Vector3(x, y + 0.2, CityLayout.STAIR_Z1), 0.8, 1.4, Color("a3a2ba"))
		k.strut(Vector3(x, 0.95, CityLayout.STAIR_Z0), Vector3(x, y + 0.95, CityLayout.STAIR_Z1), 0.95, 0.2, STONE)
	for i in 3:
		var z := -74.6 - i * 9.4
		_gate(k, Vector3(CityLayout.STAIR_X, maxf(0.0, (z - CityLayout.STAIR_Z0) / (CityLayout.STAIR_Z1 - CityLayout.STAIR_Z0) * y), z), 4.1, 5.6)
	_gate(k, Vector3(CityLayout.STAIR_X, y, -101.5), 4.6, 6.6)
	# Paved court.
	for ix in 24:
		for iz in 13:
			var c := CityMesh.shade(Color("d5cfcf"), -0.1 if (ix + iz) % 2 else 0.05)
			var x := -4.0 + ix * 2.0
			var z := -126.0 + iz * 2.0
			if absf(x + 1 - 20) > 13:
				continue
			k.box(Transform3D.IDENTITY, x + 1, y - 0.3, z + 1, 1.97, 0.31, 1.97, c)
	# Hall: stilted timber platform, deep curved roof, rope and bell.
	var t := Transform3D(Basis(Vector3.UP, PI), Vector3(20, y, -113.5))
	k.box(t, 0, 0, 4, 13, 0.9, 10, Color("a3a2ba"))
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
	var deck: Array[Color] = [Color("e3e6ea"), Color("d3d8e0")]
	if not steel:
		deck = [Color("d8d2d2"), Color("cbc5ca")]
	var rail := Color("f0743f") if steel else Color("c9c5d2")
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
			k.ball(post.translated(Vector3(0, 1.45, 0)), Vector3(0.24, 0.3, 0.24), 8, 5, BRASS)


## Ribs and striped canvas over the shopping street, open strips let light in.
static func arcade(k: CityMesh, area: Rect2) -> void:
	var z0 := area.position.y
	var z1 := area.end.y
	var mid := (z0 + z1) / 2
	var bays := int(area.size.x / 3.5)
	var step := area.size.x / bays
	var tints: Array[Color] = [Color("fff0cf"), Color("f9b08c"), Color("fff0cf"), Color("8fd3cd")]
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
		for z: float in [z0 + 0.3, z1 - 0.3]:
			k.box(Transform3D.IDENTITY, x, 0, z, 0.2, 5.7, 0.2, INDIGO)
			k.box(Transform3D.IDENTITY, x, 0, z, 0.36, 0.6, 0.36, INK)
		k.box(Transform3D.IDENTITY, x, 5.5, mid, 0.1, 0.1, z1 - z0 - 0.6, INDIGO)
		if i % 2 == 0 and i < bays:
			# Pennants in town colours.
			for f in 6:
				var c: Color = [VERMILION, CREAM, TEAL, Color("f2b33d")][(f + i / 2) % 4]
				var pz := z0 + 1.2 + f * 1.1
				k.tri(Vector3(x, 5.5, pz), Vector3(x, 5.5, pz + 0.9), Vector3(x, 4.7, pz + 0.45), c)
				k.tri(Vector3(x, 5.5, pz + 0.9), Vector3(x, 5.5, pz), Vector3(x, 4.7, pz + 0.45), c)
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
		k.quad2(t * Vector3(x + 1.5, 1.35, -5.68), t * Vector3(x - 1.5, 1.35, -5.68), t * Vector3(x - 1.5, 3.85, -5.68), t * Vector3(x + 1.5, 3.85, -5.68), CityBuildings.GLASS_LOW, CityBuildings.GLASS_HIGH)
		k.box(t, x, 1.35, -5.7, 0.12, 2.5, 0.1, Color.WHITE)
	k.box(t, 0, 0.05, -5.55, 3.6, 3.6, 0.3, TEAL)
	k.quad2(t * Vector3(1.5, 0.2, -5.73), t * Vector3(-1.5, 0.2, -5.73), t * Vector3(-1.5, 3.4, -5.73), t * Vector3(1.5, 3.4, -5.73), CityBuildings.GLASS_LOW, CityBuildings.GLASS_HIGH)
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
static func duel_ring(k: CityMesh) -> void:
	var t := Transform3D(Basis(), Vector3(CityLayout.RING.x, 0.075, CityLayout.RING.y))
	var n := 48
	var bands: Array[Array] = [[0.0, 1.6, BRASS, BRASS], [1.6, 3.4, CREAM, Color("f3dfb8")], [3.4, 5.6, TEAL, Color("3da4a8")], [5.6, 6.0, BRASS, BRASS], [6.0, 7.1, INDIGO, Color("3d5c9c")], [7.1, 7.5, CREAM, CREAM]]
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var pa := Vector3(cos(a), 0, sin(a))
		var pb := Vector3(cos(b), 0, sin(b))
		for band in bands:
			var c: Color = band[2] if (i / 2) % 2 == 0 else band[3]
			k.quad(t * (pb * band[0]), t * (pb * band[1]), t * (pa * band[1]), t * (pa * band[0]), c)
		k.quad(t * (pb * 7.8 - Vector3(0, 0.07, 0)), t * (pa * 7.8 - Vector3(0, 0.07, 0)), t * (pa * 7.5), t * (pb * 7.5), CityMesh.shade(STONE, 0.1))
		if i % 6 == 0:
			for s in 5:
				var u := lerpf(3.5, 5.4, s / 5.0)
				var p := pa.rotated(Vector3.UP, s * 0.07)
				k.box(t * Transform3D(Basis(Vector3.UP, -a), p * u), 0, 0.005, 0, 0.34, 0.012, 0.5 - s * 0.08, CREAM)
	for i in 8:
		var a := TAU * (i + 0.5) / 8
		var p := t.translated(Vector3(cos(a) * 9.0, 0, sin(a) * 9.0))
		k.cylinder(p, 0.3, 0.2, 0.7, 8, INDIGO)
		k.ball(p.translated(Vector3(0, 0.86, 0)), Vector3.ONE * 0.24, 8, 5, Color("7fe9ea"), Color("e8ffff"))
