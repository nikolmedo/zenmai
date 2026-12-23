class_name CityRail
extends RefCounted
## Elevated twin-beam line: leaves the hills, crosses the avenue and runs out over the bay.

const TOP := 11.0
const GAUGE := 2.05
const CONCRETE := Color("b4afa7")
const AMBER := Color("e0a23c")

static var _curve: Curve3D


static func curve() -> Curve3D:
	if _curve == null:
		_curve = Curve3D.new()
		_curve.bake_interval = 1.0
		_curve.add_point(Vector3(56, TOP, -190))
		_curve.add_point(Vector3(56, TOP, -34), Vector3.ZERO, Vector3(0, 0, 22))
		_curve.add_point(Vector3(72, TOP, 16), Vector3(0, 0, -22), Vector3.ZERO)
		_curve.add_point(Vector3(72, TOP, 470))
	return _curve


static func at(s: float) -> Transform3D:
	return curve().sample_baked_with_rotation(clampf(s, 0.0, curve().get_baked_length()))


## True when the deck passes over `p`.
static func covers(p: Vector2, grow: float) -> bool:
	var near := curve().get_closest_point(Vector3(p.x, TOP, p.y))
	return Vector2(near.x, near.z).distance_to(p) < GAUGE + 1.4 + grow


static func build(city: CityBuilder, layout: CityLayout, far: CityMesh) -> void:
	var length := curve().get_baked_length()
	var s := 60.0
	while s < length - 1.0:
		var a := at(s)
		var step := 5.0 if a.origin.z < 30.0 else 10.0
		var b := at(minf(s + step, length))
		var k := far if a.origin.z > 130.0 else city.at(a.origin.x, a.origin.z)
		for side: float in [-GAUGE, GAUGE]:
			var p := a * Vector3(side, 0, 0)
			var q := b * Vector3(side, 0, 0)
			k.kind = CityMesh.STONE
			k.strut(p - Vector3(0, 0.62, 0), q - Vector3(0, 0.62, 0), 0.85, 1.25, CONCRETE)
			k.kind = CityMesh.PAINT
			var out := signf(side) * 0.62
			k.strut(a * Vector3(side + out, -0.75, 0), b * Vector3(side + out, -0.75, 0), 0.34, 0.16, Color("5b5f63"))
		k.kind = CityMesh.PAINT
		k.box(a, 0, -1.05, 0, GAUGE * 2, 0.42, 0.5, Color("8f8b85"))
		s += step
	s = 66.0
	while s < length:
		var over_sea := at(s).origin.z > 93.0
		for shift: float in [0.0, 1.5, -1.5, 3.0, -3.0, 4.5, -4.5, 6.0, -6.0]:
			if _pier(city, layout, far, at(s + shift)):
				break
		s += 30.0 if over_sea else 17.0
	_portal(far)
	_islet(far)


## Concrete mouth where the line leaves the hill. The dark plane stands for the tunnel.
static func _portal(k: CityMesh) -> void:
	var t := Transform3D(Basis(), Vector3(56, 0, -95.5))
	k.kind = CityMesh.STONE
	for s: float in [-1.0, 1.0]:
		k.box(t, s * 5.2, 2.0, -6.0, 1.8, 14.2, 14.0, CONCRETE)
		k.box(t, s * 8.6, 2.0, -7.0, 5.2, 11.6, 9.0, CityMesh.shade(CONCRETE, -0.08))
	k.box(t, 0, 15.6, -7.0, 13.4, 1.6, 16.6, CityMesh.shade(CONCRETE, 0.06))
	k.kind = CityMesh.PAINT
	k.box(t, 0, 15.0, 1.4, 12.2, 0.5, 0.3, AMBER)
	k.box(t, 0, 4.0, -4.0, 8.8, 11.8, 0.3, Color("23202a"))


## Wooded rock on the horizon that takes the far end of the viaduct.
static func _islet(k: CityMesh) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = CityLayout.SEED + 5
	k.kind = CityMesh.PAINT
	for b: Array in [[Vector3(72, -4, 492), Vector3(78, 34, 40)], [Vector3(24, -4, 500), Vector3(56, 20, 34)], [Vector3(122, -4, 498), Vector3(50, 25, 32)]]:
		k.ball(Transform3D(Basis(), b[0]), b[1], 18, 8, Color("5b7f5c"), Color("86ab6c"))
		k.ball(Transform3D(Basis(), b[0]), Vector3(b[1].x * 1.04, 7.5, b[1].z * 1.06), 18, 4, Color("9a948a"))
	for i in 40:
		var a := rng.randf_range(PI * 1.05, PI * 1.95)
		var r := rng.randf_range(0.25, 0.8)
		var at := Vector3(72 + cos(a) * 78 * r, -4 + 34 * sqrt(1.0 - r * r), 492 + sin(a) * 40 * r)
		k.ball(Transform3D(Basis(), at), Vector3(5, 5.5, 5) * rng.randf_range(0.7, 1.2), 7, 4, Color("3f6d4a"), Color("6f9c58"))


static func _pier(city: CityBuilder, layout: CityLayout, far: CityMesh, t: Transform3D) -> bool:
	var p := Vector2(t.origin.x, t.origin.z)
	var ground := CityLayout.hill_y(p) - 1.0 if p.y < -73.0 else (-5.0 if p.y > 91.0 else 0.0)
	if ground > TOP - 4.0:
		return true
	if absf(p.y) < 90.0 and (layout.in_lot(p, 1.0) or layout.near_walk(p, 1.7) or layout.near_point(p, 4.0)):
		return false
	var k := far if p.y > 130.0 else city.at(p.x, p.y)
	var base := Transform3D(t.basis, Vector3(p.x, ground, p.y))
	var h := TOP - 2.6 - ground
	k.kind = CityMesh.STONE
	k.box(base, 0, 0, 0, 1.5, h, 1.2, CONCRETE)
	k.box(base, 0, 0, 0, 2.1, 0.5, 1.8, CityMesh.shade(CONCRETE, -0.15))
	k.box(base, 0, h - 0.5, 0, 3.2, 0.7, 1.4, CONCRETE)
	k.box(base, 0, h + 0.1, 0, GAUGE * 2 + 1.7, 1.05, 1.6, CityMesh.shade(CONCRETE, 0.08))
	k.kind = CityMesh.PAINT
	if ground == 0.0:
		for i in 3:
			k.box(base, 0, 0.7 + i * 0.36, 0, 1.54, 0.18, 1.24, AMBER)
		k.box(base, 0, 2.6, 0, 0.5, h - 3.4, 1.26, Color("8d8a85"))
		city.solid_box(Vector3(p.x, 4.2, p.y), Vector3(1.6, 8.4, 1.3), t.basis)
	return true


## Lofted car body. `nose` closes the front (-Z) in a long rounded wedge.
static func car(nose: bool) -> CityMesh:
	var k := CityMesh.new()
	var cream := Color("eeeae0")
	var bands: Array[Color] = [Color("3a3f44"), Color("2f9fa0"), cream, Color("22303a"), cream, Color("cfd0cb")]
	var sections: Array[Vector3] = [Vector3(5.0, 1.0, 1.0)]
	if nose:
		for v: Vector3 in [Vector3(-1.2, 1.0, 1.0), Vector3(-2.8, 0.97, 0.94), Vector3(-4.2, 0.88, 0.80), Vector3(-5.3, 0.70, 0.60), Vector3(-6.0, 0.42, 0.42)]:
			sections.append(v)
	else:
		sections.append(Vector3(-5.0, 1.0, 1.0))
	var rings: Array[PackedVector3Array] = []
	for v in sections:
		var w := 1.28 * v.y
		var top := 3.0 * v.z
		var half := PackedVector2Array([Vector2(w * 0.8, -0.75), Vector2(w, -0.2), Vector2(w, 0.35), Vector2(w * 1.0, minf(1.15, top * 0.5)), Vector2(w * 0.96, minf(2.15, top * 0.82)), Vector2(w * 0.8, top - 0.22), Vector2(w * 0.45, top)])
		var ring := PackedVector3Array()
		for p in half:
			ring.append(Vector3(p.x, p.y, v.x))
		for i in range(half.size() - 1, -1, -1):
			ring.append(Vector3(-half[i].x, half[i].y, v.x))
		rings.append(ring)
	for r in rings.size() - 1:
		var back := rings[r]
		var front := rings[r + 1]
		for i in back.size() - 1:
			var band := mini(i, back.size() - 2 - i)
			k.quad(back[i], back[i + 1], front[i + 1], front[i], bands[mini(band, 5)] if band < 6 else bands[5])
	for cap: Array in [[rings[0], 1.0], [rings[-1], -1.0]]:
		var ring: PackedVector3Array = cap[0]
		for i in 6:
			var j := ring.size() - 1 - i
			var c := bands[mini(i, 5)] if cap[1] < 0 else Color("3a3f44")
			if cap[1] > 0:
				k.quad(ring[j], ring[i], ring[i + 1], ring[j - 1], c)
			else:
				k.quad(ring[i], ring[j], ring[j - 1], ring[i + 1], c)
	# Doors and window posts over the glazed band, plus a warm line at the waist.
	for s: float in [-1.0, 1.0]:
		for z: float in ([3.6, 1.2, -1.0] if nose else [3.6, 1.2, -1.2, -3.6]):
			k.box(Transform3D.IDENTITY, s * 1.245, 1.1, z, 0.06, 1.08, 0.2, cream)
		k.box(Transform3D.IDENTITY, s * 1.285, 0.42, 1.6 if nose else 0.0, 0.03, 0.12, 6.6 if nose else 9.8, AMBER)
		if nose:
			k.kind = CityMesh.NEON
			k.box(Transform3D.IDENTITY, s * 0.62, 0.35, -5.62, 0.3, 0.12, 0.2, Color("e8fbff"))
			k.kind = CityMesh.PAINT
	k.box(Transform3D.IDENTITY, 0, 2.95, 1.5, 1.3, 0.25, 3.2, Color("b9bbb8"))
	return k
